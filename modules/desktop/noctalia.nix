{
  flake.modules.nixos.noctalia =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # Noctalia consumes these system D-Bus APIs; Home Manager only installs the shell.
      services.upower.enable = lib.mkDefault true;
      services.power-profiles-daemon.enable = lib.mkDefault true;

      home-manager.users.${config.profile.username}.programs.noctalia = {
        enable = true;
        # Started with graphical-session.target: restarted on crash, logged to the
        # journal, and restarted when its Nix-managed config or palettes change.
        systemd.enable = true;
        settings.theme.templates.enable_builtin_templates = true;
        # No plugin is enabled, so do not keep fetching updates for the catalogue.
        settings.plugins.auto_update = lib.mkDefault "none";
        settings.shell = {
          polkit_agent = lib.mkDefault true;
          # Launcher apps get their own lifetime and accounting instead of
          # being stopped with the shell when its config is rebuilt.
          launch_apps_as_systemd_services = lib.mkDefault true;
        };
        # Lock, blank the screen, then suspend, with a fade before each action.
        settings.idle = lib.mkDefault {
          behavior_order = [
            "lock"
            "screen-off"
            "suspend"
          ];
          pre_action_fade_seconds = 3.0;
          behavior = {
            lock = {
              timeout = 300;
              action = "lock";
              enabled = true;
            };
            screen-off = {
              timeout = 330;
              action = "screen_off";
              enabled = true;
            };
            suspend = {
              timeout = 900;
              action = "lock_and_suspend";
              enabled = true;
            };
          };
        };
      };
    };
}
