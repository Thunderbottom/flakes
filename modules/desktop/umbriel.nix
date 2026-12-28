{ nixos, ... }:
{
  flake.modules.nixos.umbriel =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      toml = pkgs.formats.toml { };
      noctalia =
        lib.getExe
          config.home-manager.users.${config.profile.username}.programs.noctalia.package;
      shell = command: "spawn ${noctalia} msg ${command}";
      unlockedMediaKey = command: {
        action = shell command;
        allow_when_locked = true;
      };
      # Baseline values are defaults, so themes and hosts can override single keys.
      # Lists (rules, includes) stay at normal priority so definitions concatenate.
      defaults =
        value:
        if lib.isAttrs value && !lib.isDerivation value then
          lib.mapAttrs (_: defaults) value
        else if lib.isList value then
          value
        else
          lib.mkDefault value;
      numberedWorkspaces = lib.listToAttrs (
        lib.concatMap (
          n:
          let
            number = toString n;
          in
          [
            (lib.nameValuePair "Mod+${number}" "workspace-switch ${number}")
            (lib.nameValuePair "Mod+Shift+${number}" "column-move-to-workspace ${number}")
          ]
        ) (lib.range 1 5)
      );
      settings = {
        include.optional.files = [ "noctalia.toml" ];
        # Noctalia runs as a systemd user service (see noctalia.nix), not an autostart.
        general = {
          focus_on_activate = true;
          show_cheatsheet = false;
        };
        # Let logind handle lid policy (including docked use). Noctalia locks before sleep.
        input = {
          keyboard.layout = "us";
          touchpad = {
            tap = true;
            disable_while_typing = true;
            natural_scroll = true;
          };
          mouse.accel_profile = "flat";
          cursor = {
            theme = "Bibata-Modern-Classic";
            size = 24;
          };
        };
        layout = {
          mode = "scrolling";
          gap = 12;
          extent_presets = [
            0.33333
            0.5
            0.66667
          ];
          scrolling = {
            default_extent_fraction = 0.5;
            center_focused = "on_overflow";
            center_underfull_strip = true;
          };
        };
        overview.zoom = 0.5;
        appearance = {
          prefer_no_csd = true;
          border_width = 2;
          corner_radius = 5;
          shadow = {
            enabled = true;
            softness = 30;
            offset_x = 0;
            offset_y = 6;
          };
          blur = {
            enabled = true;
            passes = 2;
            radius = 3;
            noise = 0.03;
          };
        };
        window_rule = [
          {
            match.app_id = "^dev\\.noctalia\\.Noctalia$";
            default_floating = true;
            default_floating_size_px = {
              width = 1080;
              height = 920;
            };
          }
        ];
        layer_rule = [
          {
            match.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
            blur = true;
            blur_ignore_alpha = 0.6;
            blur_optimized = false;
          }
        ];
        keybinds =
          numberedWorkspaces
          // lib.optionalAttrs (config.programs.luciole.enable or false) {
            "Mod+E" = "spawn ${lib.getExe config.programs.luciole.package}";
          }
          // {
            "Mod+Space" = shell "panel-toggle launcher";
            "Mod+S" = shell "panel-toggle control-center";
            "Mod+Shift+V" = shell "panel-toggle clipboard";
            "Mod+Comma" = shell "settings-toggle";
            "Mod+N" = shell "notification-dnd-toggle";
            "Mod+Shift+T" = shell "theme-mode-toggle";
            "Mod+Shift+A" = shell "annotate";
            "Mod+L" = shell "session lock";
            "Alt+Tab" = shell "window-switcher hold";
            "Alt+Shift+Tab" = shell "window-switcher hold reverse";
            XF86AudioRaiseVolume = unlockedMediaKey "volume-up";
            XF86AudioLowerVolume = unlockedMediaKey "volume-down";
            XF86AudioMute = (unlockedMediaKey "volume-mute") // {
              repeat = false;
            };
            XF86AudioMicMute = (unlockedMediaKey "mic-mute") // {
              repeat = false;
            };
            XF86AudioPlay = (unlockedMediaKey "media toggle") // {
              repeat = false;
            };
            XF86AudioNext = (unlockedMediaKey "media next") // {
              repeat = false;
            };
            XF86AudioPrev = (unlockedMediaKey "media previous") // {
              repeat = false;
            };
            XF86MonBrightnessUp = unlockedMediaKey "brightness-up";
            XF86MonBrightnessDown = unlockedMediaKey "brightness-down";
            XF86KbdBrightnessUp = unlockedMediaKey "keyboard-backlight-up";
            XF86KbdBrightnessDown = unlockedMediaKey "keyboard-backlight-down";

            "Mod+Return" = "spawn ${lib.getExe pkgs.ghostty}";
            "Mod+Q" = "window-close";
            "Mod+Shift+E" = "session-quit";
            "Mod+O" = "overview-toggle";
            "Mod+Left" = "window-focus-left";
            "Mod+Right" = "window-focus-right";
            "Mod+Up" = "window-focus-or-workspace-up";
            "Mod+Down" = "window-focus-or-workspace-down";
            "Mod+Shift+Left" = "column-move-left";
            "Mod+Shift+Right" = "column-move-right";
            "Mod+Shift+Up" = "window-move-or-workspace-up";
            "Mod+Shift+Down" = "window-move-or-workspace-down";
            "Mod+R" = "window-cycle-primary-extent";
            "Mod+F" = "window-toggle-maximize";
            "Mod+Shift+F" = "window-toggle-fullscreen";
            "Mod+V" = "window-toggle-floating";
            Print = shell "screenshot-region";
          };
      };
      generated = toml.generate "umbriel.toml" config.umbriel.settings;
      validated = pkgs.runCommand "umbriel-config.toml" { } ''
        ${lib.getExe config.programs.umbriel.package} config validate -c ${generated}
        cp ${generated} "$out"
      '';
    in
    {
      imports = [
        nixos.desktop
        nixos.noctalia
      ];

      options.umbriel.settings = lib.mkOption {
        inherit (toml) type;
        default = { };
        description = ''
          Umbriel configuration, rendered to {file}`~/.config/umbriel/config.toml` and
          validated at build time. See <https://docs.noctalia.dev/umbriel/>.
        '';
      };

      config.umbriel.settings = defaults settings;

      config.programs.umbriel.enable = true;
      # Keep Secret Service available when running without the Niri fallback.
      config.services.gnome.gnome-keyring.enable = lib.mkDefault true;
      config.home-manager.users.${config.profile.username} = {
        programs.noctalia.settings.theme.templates.builtin_ids = [ "umbriel" ];
        xdg.configFile."umbriel/config.toml".source = validated;
      };
    };
}
