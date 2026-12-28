{ nixos, ... }:
{
  # Sends an ntfy message when a backup, scrub or other maintenance job fails.
  flake.modules.nixos.failure-alerts =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      topic = "alerts";
      environmentFile = config.age.secrets.ntfy-alerts.path;
      units =
        map (name: "restic-backups-${name}") (lib.attrNames config.services.restic.backups)
        ++ lib.optional config.services.btrfs.autoScrub.enable "btrfs-scrub@"
        ++ config.failureAlerts.units;
    in
    {
      imports = [ nixos.ntfy-sh ];

      options.failureAlerts.units = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Further services to report, without the .service suffix. Backups and scrubs are always included.";
      };

      config = {
        # Declares the write-only `alerts` user (NTFY_AUTH_*) and holds its token.
        age.secrets.ntfy-alerts.file = config.profile.secrets.services.ntfy-sh.alerts.file;
        services.ntfy-sh = { inherit environmentFile; };

        systemd.services =
          lib.genAttrs units (_: {
            onFailure = [ "failure-alert@%n.service" ];
          })
          // {
            "failure-alert@" = {
              description = "Report the failure of %i";
              serviceConfig = {
                Type = "oneshot";
                EnvironmentFile = environmentFile;
                DynamicUser = true;
              };
              scriptArgs = "%i";
              script = ''
                ${lib.getExe pkgs.curl} --silent --show-error --fail --max-time 20 --retry 3 \
                  --header @- \
                  --header "Title: $1 failed on ${config.networking.hostName}" \
                  --header "Priority: high" \
                  --header "Tags: warning" \
                  --data "See: journalctl -u '$1'" \
                  "http://${config.services.ntfy-sh.settings.listen-http}/${topic}" \
                  <<< "Authorization: Bearer $NTFY_ALERTS_TOKEN" >/dev/null
              '';
            };
          };
      };
    };
}
