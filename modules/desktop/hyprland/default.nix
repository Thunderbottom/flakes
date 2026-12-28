{ nixos, ... }:
{
  flake.modules.nixos.hyprland =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ nixos.desktop ];

      config = {
        programs.hyprland = {
          enable = true;
          package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
          portalPackage =
            inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
          xwayland.enable = true;
        };
        programs.hyprlock.enable = true;

        nix.settings = {
          extra-substituters = [ "https://hyprland.cachix.org" ];
          extra-trusted-public-keys = [
            "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
          ];
        };

        environment.sessionVariables.WLR_NO_HARDWARE_CURSORS = "1";
        environment.systemPackages = with pkgs; [
          bibata-cursors
          brightnessctl
          grim
          hyprpaper
          hyprpicker
          libnotify
          mako
          pamixer
          pavucontrol
          slurp
          swaynotificationcenter
          waybar
          wlr-randr
          wofi
        ];

        services.xserver.updateDbusEnvironment = true;

        security.polkit.enable = true;
        security.pam.services.hyprlock = {
          fprintAuth = false;
        };

        users.users.${config.profile.username}.extraGroups = [
          "audio"
          "input"
          "video"
        ];
      };
    };

  flake.modules.homeManager.hyprland =
    {
      config,
      lib,
      ...
    }:
    {
      imports = [
        ./_hypridle.nix
        ./_hyprlock.nix
        ./_hyprpaper.nix
      ];

      config = {
        wayland.windowManager.hyprland = {
          enable = true;
          xwayland.enable = true;

          package = null;
          portalPackage = null;

          systemd.variables = [ "--all" ];

          settings = {
            monitor = [ ",preferred,auto,1.25,bitdepth,10,cm,hdr" ];

            env = [
              "XCURSOR_SIZE,24"
              "HYPRCURSOR_SIZE,24"
              "HYPRCURSOR_THEME,Bibata-Modern-Classic"
              "XCURSOR_THEME,Bibata-Modern-Classic"
              "XDG_SESSION_TYPE,wayland"
              "WLR_NO_HARDWARE_CURSORS,1"
              "QT_QPA_PLATFORM,wayland;xcb"
            ];

            exec-once = [
              "swaync"
              "waybar"
              "hyprpaper"
              "hypridle"
              "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1"
            ];

            cursor = {
              no_hardware_cursors = false;
            };

            gesture = [ "3,horizontal,workspace" ];

            general = {
              allow_tearing = false;
              border_size = 2;
              gaps_in = 3;
              gaps_out = 3;
              layout = "dwindle";
              resize_on_border = false;

              "col.active_border" = "rgb(b7bdf8)";
              "col.inactive_border" = "rgba(595959aa)";
            };

            decoration = {
              rounding = 5;
              rounding_power = 2;
              active_opacity = 1.0;
              inactive_opacity = 0.95;
            };

            dwindle = {
              preserve_split = true;
            };

            master.new_status = "master";

            misc = {
              disable_hyprland_logo = true;
              force_default_wallpaper = 0;
              vrr = 0;
            };

            input = {
              kb_layout = "us";
              accel_profile = "flat";

              touchpad = {
                middle_button_emulation = false;
                natural_scroll = true;
                clickfinger_behavior = true;
              };
            };

            animations = {
              enabled = "yes";

              bezier = [
                "easeOutQuint,   0.23, 1,    0.32, 1"
                "easeInOutCubic, 0.65, 0.05, 0.36, 1"
                "linear,         0,    0,    1,    1"
                "almostLinear,   0.5,  0.5,  0.75, 1"
                "quick,          0.15, 0,    0.1,  1"
              ];

              animation = [
                "global,        1,     10,    default"
                "border,        1,     5.39,  easeOutQuint"
                "windows,       1,     4.79,  easeOutQuint"
                "windowsIn,     1,     4.1,   easeOutQuint, popin 87%"
                "windowsOut,    1,     1.49,  linear,       popin 87%"
                "fadeIn,        1,     1.73,  almostLinear"
                "fadeOut,       1,     1.46,  almostLinear"
                "fade,          1,     3.03,  quick"
                "layers,        1,     3.81,  easeOutQuint"
                "layersIn,      1,     4,     easeOutQuint, fade"
                "layersOut,     1,     1.5,   linear,       fade"
                "fadeLayersIn,  1,     1.79,  almostLinear"
                "fadeLayersOut, 1,     1.39,  almostLinear"
                "workspaces,    1,     1.94,  almostLinear, fade"
                "workspacesIn,  1,     1.21,  almostLinear, fade"
                "workspacesOut, 1,     1.94,  almostLinear, fade"
                "zoomFactor,    1,     7,     quick"
              ];
            };

            "$mainMod" = "SUPER";
            "$terminal" = "ghostty";
            "$fileManager" = "nautilus";
            "$menu" = "wofi --show drun";

            bind = [
              "$mainMod, return, exec, $terminal"
              "$mainMod, C, killactive,"
              "$mainMod, M, exit,"
              "$mainMod, E, exec, $fileManager"
              "$mainMod, V, togglefloating,"
              "$mainMod, R, exec, $menu"
              "$mainMod, P, pseudo, # dwindle"
              "$mainMod, J, layoutmsg, # dwindle"
              "$mainMod, L, exec, hyprlock"

              # Move focus with mainMod + arrow keys
              "$mainMod, left, movefocus, l"
              "$mainMod, right, movefocus, r"
              "$mainMod, up, movefocus, u"
              "$mainMod, down, movefocus, d"

              # Switch workspaces with mainMod + [0-9]
              "$mainMod, 1, workspace, 1"
              "$mainMod, 2, workspace, 2"
              "$mainMod, 3, workspace, 3"
              "$mainMod, 4, workspace, 4"
              "$mainMod, 5, workspace, 5"
              "$mainMod, 6, workspace, 6"
              "$mainMod, 7, workspace, 7"
              "$mainMod, 8, workspace, 8"
              "$mainMod, 9, workspace, 9"
              "$mainMod, 0, workspace, 10"

              # Move active window to a workspace with mainMod + SHIFT + [0-9]
              "$mainMod SHIFT, 1, movetoworkspace, 1"
              "$mainMod SHIFT, 2, movetoworkspace, 2"
              "$mainMod SHIFT, 3, movetoworkspace, 3"
              "$mainMod SHIFT, 4, movetoworkspace, 4"
              "$mainMod SHIFT, 5, movetoworkspace, 5"
              "$mainMod SHIFT, 6, movetoworkspace, 6"
              "$mainMod SHIFT, 7, movetoworkspace, 7"
              "$mainMod SHIFT, 8, movetoworkspace, 8"
              "$mainMod SHIFT, 9, movetoworkspace, 9"
              "$mainMod SHIFT, 0, movetoworkspace, 10"

              "$mainMod CTRL ALT, 1, movecurrentworkspacetomonitor, 1"
              "$mainMod CTRL ALT, 2, movecurrentworkspacetomonitor, 2"

              # Example special workspace (scratchpad)
              "$mainMod, S, togglespecialworkspace, magic"
              "$mainMod SHIFT, S, movetoworkspace, special:magic"

              # Scroll through existing workspaces with mainMod + scroll
              "$mainMod, mouse_down, workspace, e+1"
              "$mainMod, mouse_up, workspace, e-1"
            ];

            bindm = [
              "$mainMod, mouse:272, movewindow"
              "$mainMod, mouse:273, resizewindow"
            ];

            bindel = [
              ",XF86AudioRaiseVolume, exec, wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
              ",XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
              ",XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
              ",XF86AudioMicMute, exec, wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
              ",XF86MonBrightnessUp, exec, brightnessctl -n2 set 5%+ -d amdgpu_bl1"
              ",XF86MonBrightnessDown, exec, brightnessctl -n2 set 5%- -d amdgpu_bl1"
              ",XF86KbdBrightnessUp, exec, brightnessctl -d *::kbd_backlight set 1+"
              ",XF86KbdBrightnessDown, exec, brightnessctl -d *::kbd_backlight set 1-"
            ];

            windowrule = [
              "suppress_event maximize, match:class .*"
              "no_focus on, match:class ^$, match:title ^$, match:xwayland 1, match:float 1, match:fullscreen 0, match:pin 0"
            ];
          };
        };
      };
    };
}
