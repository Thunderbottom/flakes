{ nixos, ... }:
{
  # Sends an ntfy message when a backup, scrub or other maintenance job fails, when
  # smartd sees a disk problem, and when a filesystem is nearly full.
  flake.modules.nixos.failure-alerts =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.failureAlerts;
      topic = "alerts";
      environmentFile = config.age.secrets.ntfy-alerts.path;
      units =
        map (name: "restic-backups-${name}") (lib.attrNames config.services.restic.backups)
        ++ lib.optional (config.services.restic.backups != { }) "restic-check"
        ++ lib.optional config.services.btrfs.autoScrub.enable "btrfs-scrub@"
        ++ [ "disk-space-check" ]
        ++ cfg.units;

      # send-alert TITLE, with the message on stdin and NTFY_ALERTS_TOKEN set.
      sendAlert = pkgs.writeShellScript "send-alert" ''
        ${lib.getExe pkgs.curl} --silent --show-error --fail --max-time 20 --retry 3 \
          --header @<(echo "Authorization: Bearer $NTFY_ALERTS_TOKEN") \
          --header "Title: $1" \
          --header "Priority: high" \
          --header "Tags: warning" \
          --data-binary @- \
          "http://${config.services.ntfy-sh.settings.listen-http}/${topic}" >/dev/null
      '';

      # Takes the place of sendmail for smartd, which runs as root. The mail holds the
      # warning followed by a full report; ntfy only needs the warning.
      smartdMailer = pkgs.writeShellScript "smartd-ntfy" ''
        NTFY_ALERTS_TOKEN=$(${lib.getExe pkgs.gnused} -n 's/^NTFY_ALERTS_TOKEN=//p' ${environmentFile} | ${pkgs.coreutils}/bin/tr -d "\"'")
        export NTFY_ALERTS_TOKEN
        ${pkgs.coreutils}/bin/head -c 1000 |
          ${sendAlert} "Disk problem on ${config.networking.hostName}"
      '';
    in
    {
      imports = [ nixos.ntfy-sh ];

      options.failureAlerts = {
        units = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Further services to report, without the .service suffix. Backups and scrubs are always included.";
        };
        diskSpace = {
          paths = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [
              "/"
              "/boot"
            ];
            description = "Mount points to check once a day.";
          };
          threshold = lib.mkOption {
            type = lib.types.ints.between 1 100;
            default = 90;
            description = "Percentage of used space that triggers an alert.";
          };
        };
      };

      config = {
        # Declares the write-only `alerts` user (NTFY_AUTH_*) and holds its token.
        age.secrets.ntfy-alerts.file = config.profile.secrets.services.ntfy-sh.alerts.file;
        services.ntfy-sh = { inherit environmentFile; };

        services.smartd.notifications.mail = {
          enable = true;
          mailer = "${smartdMailer}";
        };

        systemd.services = lib.mkMerge [
          (lib.genAttrs units (_: {
            onFailure = [ "failure-alert@%n.service" ];
          }))
          {
            "failure-alert@" = {
              description = "Report the failure of %i";
              serviceConfig = {
                Type = "oneshot";
                EnvironmentFile = environmentFile;
                DynamicUser = true;
              };
              scriptArgs = "%i";
              script = ''
                echo "See: journalctl -u '$1'" |
                  ${sendAlert} "$1 failed on ${config.networking.hostName}"
              '';
            };

            disk-space-check = {
              description = "Alert when a filesystem is nearly full";
              startAt = "09:00";
              serviceConfig = {
                Type = "oneshot";
                EnvironmentFile = environmentFile;
              };
              script = ''
                usage=$(df --output=pcent,target ${lib.escapeShellArgs cfg.diskSpace.paths})
                full=$(awk 'NR > 1 && $1 + 0 >= ${toString cfg.diskSpace.threshold} { print $2 " is " $1 " full" }' <<< "$usage")
                if [ -n "$full" ]; then
                  ${sendAlert} "Low disk space on ${config.networking.hostName}" <<< "$full"
                fi
              '';
              path = [ pkgs.gawk ];
            };
          }
        ];
      };
    };
}
