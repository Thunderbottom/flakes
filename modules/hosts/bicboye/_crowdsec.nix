{
  config,
  lib,
  pkgs,
  ...
}:
let
  engine = config.services.crowdsec;
  nginx = config.services.nginx;
  cloudflare = import ../../services/_cloudflare-ips.nix { inherit lib; };
  trusted = {
    v4 = [
      "127.0.0.0/8"
      "192.168.1.0/24"
    ];
    v6 = [
      "::1/128"
      "fe80::/10"
    ];
  };
  ingressPeers = lib.zipAttrsWith (_: lib.concatLists) [
    trusted
    cloudflare
  ];
  logDir = "/var/log/nginx-crowdsec";
  accessLog = "${logDir}/access.log";
  localApi = "http://${engine.settings.config.api.server.listen_uri}";
  webBouncer = "bicboye-nginx";
  webBouncerVersion = "1.2.5";
  webConfig = "/var/lib/crowdsec-nginx/bouncer.conf.local";
  webConfigName = "crowdsec-nginx/bouncer.conf";
  webDefaults = pkgs.writeText "crowdsec-nginx.conf" ''
    ENABLED=false
    API_URL=${localApi}
    MODE=stream
    BOUNCING_ON_TYPE=ban
    UPDATE_FREQUENCY=10
    RET_CODE=403
  '';
  webCode =
    pkgs.runCommand "crowdsec-openresty-bouncer-${webBouncerVersion}"
      {
        src = pkgs.fetchurl {
          url = "https://github.com/crowdsecurity/cs-openresty-bouncer/releases/download/v${webBouncerVersion}/crowdsec-openresty-bouncer.tgz";
          hash = "sha256-+/sipjHP6Gn4i5iR9hwOj+QVP/ZLpVJQhRj7Y9OnIG4=";
        };
      }
      ''
        mkdir -p "$out"
        tar -xf "$src" --strip-components=3 -C "$out" 'crowdsec-openresty-bouncer-v${webBouncerVersion}/lua/lib'
      '';
  journal = unit: labels: {
    source = "journalctl";
    journalctl_filter = [ "_SYSTEMD_UNIT=${unit}.service" ];
    labels = {
      type = "syslog";
    }
    // labels;
  };
  # Match the NixOS services' journal messages, not the container log wrappers
  # assumed by some Hub collections. Accept both IPv4 and IPv6, not hostnames.
  auth = {
    forgejo = {
      unit = "forgejo";
      patterns = [
        ''^.*(?:Failed authentication attempt|invalid credentials|Attempted access of unknown user).*? from \[?%{IP:source_ip}\]?(?::\d+)?(?:[ :].*)?$''
      ];
    };
    jellyfin = {
      unit = "jellyfin";
      patterns = [ ''^.*Authentication request for .* has been denied \(IP: "%{IP:source_ip}"\)\.$'' ];
    };
    seerr = {
      unit = "seerr";
      patterns = [
        ''^.*\[warn\]\[API\]: Failed sign-in attempt using invalid Overseerr password \{"ip":"(?:::ffff:)?%{IP:source_ip}","email":''
        ''^.*\[warn\]\[Auth\]: Failed login attempt from user with incorrect Jellyfin credentials \{"account":\{"ip":"(?:::ffff:)?%{IP:source_ip}","email":''
      ];
    };
    immich = {
      unit = "immich-server";
      patterns = [ "^.*Failed login attempt for user .* from ip address (?:::ffff:)?%{IP:source_ip}$" ];
    };
    miniflux = {
      unit = "miniflux";
      patterns = [
        ''^.*msg="(?:Incorrect|Invalid) username or password" (?:authentication_failed=true )?client_ip=%{IP:source_ip}(?: |$)''
      ];
    };
    paperless = {
      unit = "paperless-web";
      patterns = [ ''^.*Login failed for user `.*` from (?:private )?IP `%{IP:source_ip}`\.$'' ];
    };
  };
  nftTable = family: ip: table: set: {
    name = table;
    value = {
      family = ip;
      content = ''
        set ${set} {
          type ${if ip == "ip" then "ipv4_addr" else "ipv6_addr"}
          flags timeout
        }
        chain crowdsec-input {
          type filter hook input priority filter; policy accept;
          ${ip} saddr { ${lib.concatStringsSep ", " trusted.${family}} } return
          ${ip} saddr { ${lib.concatStringsSep ", " cloudflare.${family}} } tcp dport { 80, 443 } return
          ${ip} saddr @${set} drop
        }
      '';
    };
  };
in
{
  # Shared service modules still declare their jails on hosts using Fail2ban.
  services.fail2ban.enable = lib.mkForce false;

  services.crowdsec = {
    enable = true;
    autoUpdateService = true;
    readOnlyPaths = [ logDir ];
    hub = {
      collections = [
        "crowdsecurity/linux"
        "crowdsecurity/nginx"
      ];
      parsers = [ "crowdsecurity/whitelists" ];
    };
    settings = {
      # The current nftables bouncer installs individual addresses, not CIDRs.
      profiles = [
        {
          name = "default_ip_remediation";
          filters = [ "Alert.Remediation == true && Alert.GetScope() == 'Ip'" ];
          decisions = [
            {
              type = "ban";
              duration = "4h";
            }
          ];
          on_success = "break";
        }
      ];
      config = {
        api.server.listen_uri = "127.0.0.1:19840";
        # Enable Central API separately if we want community IPs and sharing.
        api.server.online_client.credentials_path = null;
        prometheus = {
          enabled = true;
          level = "full";
          listen_addr = "127.0.0.1";
          listen_port = 6060;
        };
      };
      acquisitions = [
        (journal "sshd" { })
        {
          filenames = [ accessLog ];
          labels.type = "nginx";
        }
      ]
      ++ lib.mapAttrsToList (app: source: journal source.unit { inherit app; }) auth;
      parsers.s01Parse = lib.mapAttrsToList (app: source: {
        name = "bicboye/${app}-auth";
        description = "Parse ${app} login failures from its systemd unit";
        filter = "evt.Line.Labels.app == '${app}'";
        onsuccess = "next_stage";
        nodes = map (pattern: {
          grok = {
            inherit pattern;
            apply_on = "message";
          };
        }) source.patterns;
        statics = [
          {
            meta = "source_ip";
            expression = "evt.Parsed.source_ip";
          }
          {
            meta = "log_type";
            value = "bicboye_failed_auth";
          }
          {
            meta = "service";
            value = app;
          }
        ];
      }) auth;
      parsers.s02Enrich = [
        {
          name = "bicboye/ingress-peers";
          description = "Do not flag trusted LAN clients or Cloudflare edge addresses";
          whitelist = {
            reason = "LAN and Cloudflare transport peers";
            cidr = ingressPeers.v4 ++ ingressPeers.v6;
          };
        }
      ];
      scenarios = [
        {
          name = "bicboye/app-bf";
          description = "Repeated failed application authentication from one IP";
          type = "leaky";
          filter = "evt.Meta.log_type == 'bicboye_failed_auth'";
          groupby = "evt.Meta.source_ip";
          capacity = 4;
          leakspeed = "5m";
          blackhole = "5m";
          labels = {
            remediation = true;
            service = "web";
            type = "bruteforce";
          };
        }
      ];
    };
  };

  services.crowdsec-firewall-bouncer = {
    enable = true;
    createRulesets = false;
    settings.nftables = {
      ipv4.chain = "crowdsec-input";
      ipv6.chain = "crowdsec-input";
    };
  };
  networking.nftables.tables = lib.listToAttrs [
    (nftTable "v4" "ip" "crowdsec" "crowdsec-blacklists")
    (nftTable "v6" "ip6" "crowdsec6" "crowdsec6-blacklists")
  ];

  services.nginx = {
    package = pkgs.openresty;
    appendHttpConfig = ''
      # Log the path for CrowdSec, without query strings or Referer (which may contain tokens).
      map $request_uri $crowdsec_path {
        ~^([^?]+) $1;
        default /;
      }
      log_format crowdsec '$host $remote_addr - - [$time_local] "$request_method $crowdsec_path $server_protocol" '
                          '$status $body_bytes_sent "-" "$http_user_agent"';
      access_log ${accessLog} crowdsec;

      # Real-IP processing runs before this. Do not pass client-supplied forwarding
      # chains to upstreams. NixOS's proxy settings populate XFF/X-Real-IP again.
      more_clear_input_headers 'Forwarded' 'X-Forwarded-For' 'X-Real-IP' 'CF-Connecting-IP';

      geo $crowdsec_trusted {
        default 0;
        ${lib.concatMapStringsSep "\n" (cidr: "${cidr} 1;") (ingressPeers.v4 ++ ingressPeers.v6)}
      }
      lua_package_path '${webCode}/?.lua;${webCode}/plugins/crowdsec/?.lua;;';
      lua_shared_dict crowdsec_cache 32m;
      init_by_lua_block {
        local cs = require "crowdsec"
        local ok, err = cs.init("/etc/${webConfigName}", "crowdsec-openresty-bouncer/v${webBouncerVersion}")
        if not ok then error(err) end
        crowdsec_web_enabled = ok ~= "Disabled"
      }
      init_worker_by_lua_block {
        if crowdsec_web_enabled then
          local cs = require "crowdsec"
          cs.SetupStream()
          if ngx.worker.id() == 0 then cs.SetupMetrics() end
        end
      }
      access_by_lua_block {
        if crowdsec_web_enabled and ngx.var.crowdsec_trusted == "0" then
          require("crowdsec").Allow(ngx.var.remote_addr)
        end
      }
    '';
  };

  environment.etc = {
    "${webConfigName}".source = webDefaults;
    "${webConfigName}.local".source = webConfig;
  };
  systemd.services.nginx.restartTriggers = [ webDefaults ];

  systemd.tmpfiles.rules = [
    "d ${logDir} 2750 ${nginx.user} ${engine.group} -"
    "f ${accessLog} 0640 ${nginx.user} ${engine.group} -"
    "d /var/lib/crowdsec-nginx 0750 root ${nginx.group} -"
  ];
  services.logrotate.settings.crowdsec-nginx = {
    files = [ accessLog ];
    frequency = "daily";
    rotate = 14;
    compress = true;
    delaycompress = true;
    missingok = true;
    notifempty = true;
    create = "0640 ${nginx.user} ${engine.group}";
    su = "${nginx.user} ${engine.group}";
    postrotate = "${lib.getExe' pkgs.systemd "systemctl"} kill -s USR1 --kill-whom=main nginx.service || true";
  };

  systemd.services.crowdsec-nginx-register = {
    description = "Register the nginx CrowdSec remediation component";
    wantedBy = [ "multi-user.target" ];
    wants = [
      "crowdsec.service"
      "nginx.service"
    ];
    after = [
      "crowdsec.service"
      "nginx.service"
    ];
    path = [
      engine.package
      pkgs.jq
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      UMask = "0077";
      Restart = "on-failure";
      RestartSec = "30s";
    };
    script = ''
      cscli() { runuser -u ${engine.user} -- ${lib.getExe' engine.package "cscli"} "$@"; }
      registered=$(cscli bouncers list -o json)
      if jq -e 'any(.[]; .name == "${webBouncer}")' <<< "$registered" >/dev/null; then
        if test -s ${webConfig}; then
          # Also retry the reload if the first reload failed after writing the key.
          systemctl try-reload-or-restart nginx.service
          exit 0
        fi
        cscli bouncers delete ${webBouncer}
      fi
      key=$(cscli bouncers add ${webBouncer} -o raw)
      test -n "$key"
      tmp=$(mktemp /var/lib/crowdsec-nginx/.bouncer.XXXXXX)
      trap 'rm -f "$tmp"' EXIT
      printf 'ENABLED=true\nAPI_KEY=%s\n' "$key" > "$tmp"
      chgrp ${nginx.group} "$tmp"
      chmod 0640 "$tmp"
      mv -f "$tmp" ${webConfig}
      systemctl try-reload-or-restart nginx.service
    '';
  };
}
