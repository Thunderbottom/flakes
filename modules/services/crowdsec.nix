{ nixos, ... }:
{
  # Apps import only this registry; the host opts into the engine and bouncers.
  flake.modules.nixos.crowdsec-app-auth =
    { lib, ... }:
    {
      options.crowdsec.appAuth = lib.mkOption {
        default = { };
        description = "Application journal sources for CrowdSec login-failure detection.";
        type = lib.types.attrsOf (
          lib.types.submodule (
            { name, ... }:
            {
              options = {
                unit = lib.mkOption {
                  type = lib.types.nonEmptyStr;
                  default = name;
                  description = "Systemd unit name without the .service suffix.";
                };
                patterns = lib.mkOption {
                  type = lib.types.nonEmptyListOf lib.types.nonEmptyStr;
                  description = "Grok patterns for failed logins in the systemd journal. Each pattern must capture the client IP as source_ip.";
                };
              };
            }
          )
        );
      };
    };

  flake.modules.nixos.crowdsec =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      engine = config.services.crowdsec;
      nginx = config.services.nginx;
      hostname = config.networking.hostName;
      cloudflare = import ./_cloudflare-ips.nix { inherit lib; };
      trusted = {
        v4 = [ "127.0.0.0/8" ] ++ config.crowdsec.trustedIPv4;
        v6 = [
          "::1/128"
          "fe80::/10"
        ]
        ++ config.crowdsec.trustedIPv6;
      };
      ingressPeers = lib.zipAttrsWith (_: lib.concatLists) [
        trusted
        cloudflare
      ];
      logDir = "/var/log/nginx-crowdsec";
      accessLog = "${logDir}/access.log";
      localApi = "http://${engine.settings.config.api.server.listen_uri}";
      webBouncer = "${hostname}-nginx";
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
            # Never feed CrowdSec's own ban responses back into its scenarios.
            substituteInPlace "$out/plugins/crowdsec/ban.lua" \
              --replace-fail 'function M.apply(...)' $'function M.apply(...)\n    ngx.var.crowdsec_loggable = "0"'
          '';
      journal = unit: labels: {
        source = "journalctl";
        journalctl_filter = [ "_SYSTEMD_UNIT=${unit}.service" ];
        labels = {
          type = "syslog";
        }
        // labels;
      };
      auth = config.crowdsec.appAuth;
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
      imports = [
        nixos.nginx
        nixos.crowdsec-app-auth
      ];

      options.crowdsec = {
        trustedDomains = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "home.example.org" ];
          description = "DNS names whose current IPv4 address is never banned, for dynamic addresses.";
        };
      }
      // lib.genAttrs [ "trustedIPv4" "trustedIPv6" ] (
        option:
        lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Additional ${
            if option == "trustedIPv4" then "IPv4" else "IPv6"
          } management CIDRs exempt from CrowdSec detection and enforcement.";
        }
      );

      config = {
        networking.nftables.enable = true;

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
              prometheus = {
                enabled = true;
                level = "full";
                listen_addr = "127.0.0.1";
                listen_port = 6060;
              };
            };
            acquisitions =
              lib.optional config.services.openssh.enable (journal "sshd" { })
              ++ [
                {
                  filenames = [ accessLog ];
                  labels.type = "nginx";
                }
              ]
              ++ lib.mapAttrsToList (app: source: journal source.unit { inherit app; }) auth;
            parsers.s01Parse = lib.mapAttrsToList (app: source: {
              name = "${hostname}/${app}-auth";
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
                  value = "${hostname}_failed_auth";
                }
                {
                  meta = "service";
                  value = app;
                }
              ];
            }) auth;
            parsers.s02Enrich = [
              {
                name = "${hostname}/ingress-peers";
                description = "Do not flag trusted LAN clients or Cloudflare edge addresses";
                whitelist = {
                  reason = "LAN and Cloudflare transport peers";
                  cidr = ingressPeers.v4 ++ ingressPeers.v6;
                };
              }
            ];
            scenarios = lib.optional (auth != { }) {
              name = "${hostname}/app-bf";
              description = "Repeated failed application authentication from one IP";
              type = "leaky";
              filter = "evt.Meta.log_type == '${hostname}_failed_auth'";
              groupby = "evt.Meta.source_ip";
              capacity = 4;
              leakspeed = "5m";
              blackhole = "5m";
              labels = {
                remediation = true;
                service = "web";
                type = "bruteforce";
              };
            };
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
            # Nix asks the binary cache for every path it needs, so a client gets many
            # 404s in normal use. CrowdSec would read those as probing.
            map $host $crowdsec_loggable {
              default 1;
              ${lib.optionalString config.services.harmonia.cache.enable "${config.profile.services.harmonia.domain} 0;"}
            }
            log_format crowdsec '$host $remote_addr - - [$time_local] "$request_method $crowdsec_path $server_protocol" '
                                '$status $body_bytes_sent "-" "$http_user_agent"';
            access_log ${accessLog} crowdsec if=$crowdsec_loggable;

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
        systemd.services.nginx = {
          restartTriggers = [ webDefaults ];
          # The NixOS nginx unit uses ProtectSystem=strict. Keep the exception
          # scoped to the dedicated access-log directory.
          serviceConfig.ReadWritePaths = [ logDir ];
        };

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

        # Allowlisting an address also lifts any ban it already has.
        systemd.services.crowdsec-trusted-domains = lib.mkIf (config.crowdsec.trustedDomains != [ ]) {
          description = "Allowlist the current addresses of trusted domains in CrowdSec";
          after = [
            "crowdsec.service"
            "network-online.target"
          ];
          wants = [ "network-online.target" ];
          requisite = [ "crowdsec.service" ];
          startAt = "*:0/5";
          path = [
            pkgs.dnsutils
            pkgs.jq
            pkgs.util-linux
          ];
          serviceConfig.Type = "oneshot";
          script = ''
            cscli() { runuser -u ${engine.user} -- ${lib.getExe' engine.package "cscli"} "$@"; }
            list=trusted-domains

            # Ask a public resolver, as the LAN may answer with a local address. Keep the
            # current entries if any lookup fails.
            wanted=
            for domain in ${lib.escapeShellArgs config.crowdsec.trustedDomains}; do
              found=$(dig +short +time=3 +tries=2 A "$domain" @1.1.1.1 | grep -E '^[0-9]+(\.[0-9]+){3}$') || {
                echo "could not resolve $domain" >&2
                exit 1
              }
              wanted+="$found"$'\n'
            done

            if ! current=$(cscli allowlists inspect "$list" -o json 2>/dev/null); then
              cscli allowlists create "$list" -d "Addresses of crowdsec.trustedDomains"
              current='{"items":[]}'
            fi
            current=$(jq -r '.items[]?.value' <<< "$current")

            for ip in $wanted; do
              grep -qxF "$ip" <<< "$current" || cscli allowlists add "$list" "$ip"
            done
            for ip in $current; do
              grep -qxF "$ip" <<< "$wanted" || cscli allowlists remove "$list" "$ip"
            done
          '';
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
      };
    };
}
