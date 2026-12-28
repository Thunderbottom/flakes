{ inputs, nixos, ... }:
{
  # Graphite on the Noctalia desktop: shell palette and bar, login screen, Umbriel
  # decorations and Luciole. Noctalia also owns light/dark mode: switching it
  # re-renders GTK, Qt, Helix and the icon theme for that mode, and syncs the
  # colour-scheme preference that libadwaita apps and Ghostty follow. Colours, fonts,
  # cursor and wallpaper all come from the tokens in graphite.nix.
  flake.modules.nixos.noctalia-graphite =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      schemes = import ./_graphite-schemes.nix;
      inherit (config.stylix) cursor fonts polarity;
      wallpaper = config.stylix.image;
      useLuciole = config.programs.luciole.enable or false;
      toml = pkgs.formats.toml { };
      radiusScale = 0.65;
      windowOpacity = 0.97;
      clockFormat = "{:%H:%M}";
      dateFormat = "%A, %d %B";
      authBackdrop = {
        blur = 0.24;
        tint = 0.22;
      };
      # The lock screen also has a dark variant. Over this mid-grey wallpaper its
      # light text needs a stronger tint than the always-light greeter.
      lockTint = 0.45;
      uiFont = "${fonts.sansSerif.name} ${toString fonts.sizes.desktop}";

      # Stylix's own base16-helix template, rendered for both variants. Without a
      # background colour, Helix inherits the terminal surface. Keep comments
      # readable without making the shared outline/indent-guide token heavier.
      # Use the terminal's dim-text colour for whitespace: Ghostty replaces
      # base03 with black or white when it falls below minimum-contrast.
      helixTheme =
        name: scheme:
        let
          rendered = (config.stylix.base16.mkSchemeAttrs (removeAttrs scheme [ "ansi" ])) {
            templateRepo = inputs.stylix.inputs.base16-helix;
            target = "base16";
          };
          dimText = builtins.elemAt scheme.ansi 8;
        in
        pkgs.runCommandLocal "graphite-${name}-helix.toml" { } ''
          sed -e 's/,\? bg = "base00"//g' \
              -e '/^"comment" = /s/"base03"/"base04"/' \
              -e '/^"ui\.virtual\.whitespace" = /s/"base03"/"${dimText}"/' <${rendered} >$out
        '';

      # Helix reloads its config and theme on SIGUSR1. Nixpkgs' wrapper runs it as
      # `.hx-wrapped`; match exact names, since SIGUSR1 kills processes without a handler.
      reloadHelix = pkgs.writeShellScript "graphite-reload-helix" ''
        ${lib.getExe' pkgs.procps "pkill"} -USR1 -x 'hx|\.hx-wrapped' || true
      '';

      icons = pkgs.papirus-icon-theme.override { color = "bluegrey"; };
      hmConfig = config.home-manager.users.${config.profile.username};
      configHome = hmConfig.xdg.configHome;
      qtTools = [
        "qt5ct"
        "qt6ct"
      ];
      qtct =
        tool: mode:
        (pkgs.formats.ini { }).generate "graphite-${tool}-${mode}.ini" {
          Appearance = {
            style = "Fusion";
            custom_palette = true;
            color_scheme_path = "${configHome}/${tool}/colors/noctalia.conf";
            icon_theme = iconThemes.${mode};
            standard_dialogs = "xdgdesktopportal";
          };
          Fonts = {
            fixed = ''"${fonts.monospace.name},${toString fonts.sizes.applications}"'';
            general = ''"${fonts.sansSerif.name},${toString fonts.sizes.applications}"'';
          };
        };
      iconThemes = {
        light = "Papirus-Light";
        dark = "Papirus-Dark";
      };
      # Run by Noctalia after each mode change.
      onModeChange = pkgs.writeShellScript "graphite-mode-changed" ''
        case "$1" in
          dark) theme=${iconThemes.dark} ;;
          *) theme=${iconThemes.light} ;;
        esac
        ${lib.getExe' pkgs.dconf "dconf"} write /org/gnome/desktop/interface/icon-theme "'$theme'"
      '';

      hex =
        scheme:
        lib.mapAttrs (_: value: "#${value}") (lib.filterAttrs (name: _: lib.hasPrefix "base" name) scheme);

      # Only Firefox's own browser window; leave web content, explicit Firefox
      # themes and high-contrast color handling alone.
      firefoxTokens =
        scheme: with hex scheme; ''
          --graphite-paper: ${base00};
          --graphite-raised: ${base01};
          --graphite-hover: ${base02};
          --graphite-text: ${base05};
          --graphite-focus: ${base0D};
        '';
      firefoxChrome = ''
        @-moz-document url("chrome://browser/content/browser.xhtml") {
          @media (forced-colors: none) and (prefers-contrast: no-preference) {
            :root:not([lwtheme]) {
              ${firefoxTokens schemes.light}
              @media (prefers-color-scheme: dark) {
                ${firefoxTokens schemes.dark}
              }
              --toolbox-background-color: var(--graphite-raised) !important;
              --toolbox-background-color-inactive: var(--graphite-raised) !important;
              --toolbox-text-color: var(--graphite-text) !important;
              --toolbox-text-color-inactive: var(--graphite-text) !important;
              --toolbar-background-color: var(--graphite-paper) !important;
              --sidebar-background-color: var(--graphite-raised) !important;
              --tab-background-color-selected: var(--graphite-paper) !important;
              --tab-background-color-hover: var(--graphite-hover) !important;
              --focus-outline-color: var(--graphite-focus) !important;
            }
          }
        }
      '';

      # Noctalia's roles from base16. Hover stays a quiet grey instead of an accent.
      roles =
        scheme: with hex scheme; {
          primary = base0D;
          on_primary = base00;
          secondary = base04;
          on_secondary = base00;
          tertiary = base0F;
          on_tertiary = base00;
          error = base08;
          on_error = base00;
          surface = base00;
          on_surface = base05;
          surface_container = base01;
          on_surface_variant = base04;
          outline_variant = base03;
          shadow = "#000000";
          hover = base02;
          on_hover = base05;
        };

      # The same terminal palette Ghostty uses (see _graphite-schemes.nix).
      terminal =
        scheme:
        with hex scheme;
        let
          slice =
            offset:
            lib.listToAttrs (
              lib.imap0 (i: name: lib.nameValuePair name (builtins.elemAt scheme.ansi (offset + i))) [
                "black"
                "red"
                "green"
                "yellow"
                "blue"
                "magenta"
                "cyan"
                "white"
              ]
            );
        in
        {
          foreground = base05;
          background = base00;
          cursor = base0D;
          cursor_text = base00;
          selection_fg = base05;
          selection_bg = base02;
          normal = slice 0;
          bright = slice 8;
        };

      variant = scheme: roles scheme // { terminal = terminal scheme; };
      active = roles schemes.${polarity};

    in
    {
      imports = [
        nixos.graphite
        nixos.noctalia
      ];

      config = lib.mkMerge [
        {
          # Sets QT_QPA_PLATFORMTHEME for every session, not just login shells.
          qt = {
            enable = true;
            platformTheme = "qt5ct";
          };

          services.displayManager.noctalia-greeter = {
            cursorTheme = { inherit (cursor) package name; };
            settings = {
              cursor.size = cursor.size;
              clock = {
                position = "above-panel";
                time_format = clockFormat;
                date_format = dateFormat;
                time_font_size = 48;
                date_font_size = 14;
              };
              appearance = {
                scheme = "Synced";
                theme_mode = polarity;
                font_family = fonts.sansSerif.name;
                corner_radius_scale = radiusScale;
                hide_logo = true;
                scheme_selector_position = "hidden";
                # Greeter 1.7 still uses the format-1 names for these two roles.
                palette =
                  removeAttrs active [
                    "surface_container"
                    "outline_variant"
                  ]
                  // {
                    surface_variant = active.surface_container;
                    outline = active.outline_variant;
                  };
              }
              // lib.optionalAttrs (wallpaper != null) {
                wallpaper = authBackdrop // {
                  path = toString wallpaper;
                  fill_mode = "crop";
                };
              };
            };
          };

          home-manager.users.${config.profile.username} = {
            # Stylix's target still sets Noctalia's font, wallpaper and light/dark
            # mode; the palette below replaces only its colour mapping.
            stylix.targets.noctalia.colors.enable = false;

            # Noctalia's GTK templates write noctalia.css and switch adw-gtk3 and
            # adw-gtk3-dark; Noctalia's hook switches the icon theme. Home Manager only
            # sets what doesn't change with the mode, so activation never resets it.
            gtk = {
              enable = true;
              font = {
                inherit (fonts.sansSerif) package name;
                size = fonts.sizes.applications;
              };
            };
            # No static icon theme: it would be written to dconf on every activation.
            gtk.iconTheme = null;
            home.pointerCursor.gtk.enable = true;
            home.packages = [
              pkgs.adw-gtk3
              # The shell invokes gsettings to notify the desktop of mode changes.
              (lib.getBin pkgs.glib)
              icons
            ];

            programs.firefox.profiles.ff.userChrome = lib.mkIf hmConfig.programs.firefox.enable firefoxChrome;

            # Qt uses Fusion with the palette Noctalia's qtct template writes.
            qt = {
              enable = true;
              platformTheme.name = "qtct";
            };

            programs.helix.settings.theme = "graphite";

            xdg.configFile = {
              # Match Umbriel's terminal opacity in the Niri fallback session.
              "niri/config.kdl" = lib.mkIf (config.programs.niri.enable or false) {
                text = lib.mkAfter ''
                  // Graphite: a translucent terminal; other windows stay opaque and sharp.
                  window-rule {
                      match app-id="^com\\.mitchellh\\.ghostty$"
                      opacity ${toString windowOpacity}
                      background-effect {
                          blur true
                          xray true
                      }
                  }
                '';
              };
              # Imports what Noctalia renders; managing it means the template hook never
              # has to rewrite it.
              "gtk-3.0/gtk.css" = {
                text = ''@import url("noctalia.css");'' + "\n";
                force = true;
              };
              "gtk-4.0/gtk.css" = {
                text = ''@import url("noctalia.css");'' + "\n";
                force = true;
              };
            }
            # Keep ownership of the standard qtct links in Home Manager. Runtime
            # output lives separately so reverting generations won't collide with it.
            // lib.listToAttrs (
              map (
                tool:
                lib.nameValuePair "${tool}/${tool}.conf" {
                  source = hmConfig.lib.file.mkOutOfStoreSymlink "${configHome}/graphite/${tool}.conf";
                }
              ) qtTools
            )
            // lib.optionalAttrs useLuciole {
              "luciole/config.toml".source = toml.generate "luciole-graphite.toml" {
                browser = {
                  color_scheme = "auto";
                  corner_radius_scale = radiusScale;
                  view_mode = "grid";
                  grid_icon_size = 80;
                  list_icon_size = 24;
                  date_format = "friendly";
                  show_preview = false;
                  always_show_status_bar = true;
                  operations_button = "busy";
                };
              };
            };

            programs.noctalia = {
              customPalettes.Graphite = {
                version = 2;
                light = variant schemes.light;
                dark = variant schemes.dark;
              };

              settings = {
                theme = {
                  source = "custom";
                  custom_palette = "Graphite";
                  templates = {
                    builtin_ids = [
                      "gtk3"
                      "gtk4"
                      "qt"
                    ]
                    ++ lib.optional useLuciole "luciole";
                    user = {
                      graphite-helix = {
                        input_path_modes = {
                          light = "${helixTheme "light" schemes.light}";
                          dark = "${helixTheme "dark" schemes.dark}";
                        };
                        output_path = "$XDG_CONFIG_HOME/helix/themes/graphite.toml";
                        post_hook = "${reloadHelix}";
                      };
                      graphite-mode = {
                        input_path = "${pkgs.writeText "graphite-mode" "{{ mode }}\n"}";
                        output_path = "$XDG_CONFIG_HOME/noctalia/graphite-mode";
                        post_hook = "${onModeChange} {{ mode }}";
                      };
                    }
                    // lib.genAttrs qtTools (tool: {
                      input_path_modes = lib.mapAttrs (mode: _: "${qtct tool mode}") iconThemes;
                      output_path = "$XDG_CONFIG_HOME/graphite/${tool}.conf";
                    });
                  };
                };
                shell = {
                  corner_radius_scale = radiusScale;
                  time_format = clockFormat;
                  date_format = dateFormat;
                  button_borders = false;
                  card_borders = false;
                  shadow.alpha = 0.32;
                  panel = {
                    transparency_mode = "soft";
                    floating_layer = "top";
                    clipboard_placement = "attached";
                    clipboard_position = "auto";
                    control_center_placement = "floating";
                    session_placement = "floating";
                    open_near_click_clipboard = true;
                    open_near_click_control_center = true;
                    open_near_click_session = true;
                  };
                  umbriel_audio_provider_enabled = true;
                  window_switcher = {
                    style = "compact";
                    mru = true;
                    show_all_outputs = false;
                    show_app_icon = false;
                  };
                  screenshot.confirm_region = true;
                  session.show_shortcuts = false;
                  # Typing in the overview searches apps.
                  umbriel_overview_type_to_launch_enabled = true;
                  # Super+Space: an app grid.
                  launcher = {
                    layout = "simple";
                    app_grid = true;
                    compact = true;
                    category_icons_only = true;
                  };
                };
                osd.follow_focused_output = true;
                notification.follow_focused_output = true;
                lockscreen = {
                  blur_intensity = authBackdrop.blur;
                  tint_intensity = lockTint;
                  tint_color = "surface";
                  transition = [ "fade" ];
                  transition_duration = 450;
                };
                backdrop = {
                  enabled = true;
                  tint_intensity = 0.0;
                };
                # Warmer after sunset at the location chosen in Noctalia's settings.
                nightlight = {
                  enabled = true;
                  temperature_night = 4000;
                };
                # The scrolling layout, overview and launcher cover what a dock would.
                dock.enabled = false;
                control_center = {
                  show_shortcut_labels = false;
                  show_session_button = false; # Session lives in the shortcut grid.
                  shortcuts = map (type: { inherit type; }) [
                    "wifi"
                    "dark_mode"
                    "caffeine"
                    "notification"
                    "power_profile"
                    "session"
                  ];
                };
                # A separate named bar avoids inheriting old GUI options from bar.default.
                bar.default.enabled = false;
                bar.graphite = {
                  enabled = true;
                  position = "top";
                  thickness = 34;
                  radius = 0;
                  margin_edge = 0;
                  margin_ends = 0;
                  concave_edge_corners = false;
                  shadow = false;
                  background_opacity = 1.0;
                  compositor_blur = false;
                  color = "on_surface";
                  padding = 14;
                  widget_spacing = 10;
                  font_family = fonts.sansSerif.name;
                  font_weight = 500;
                  start = [
                    "launcher"
                    "graphite-workspaces"
                    # Not next to the clock, which would shift as titles change.
                    "graphite-media"
                  ];
                  center = [ "graphite-clock" ];
                  end = [
                    "privacy"
                    "tray"
                    "notifications"
                    "volume"
                    "graphite-battery"
                    "control-center"
                  ];
                };
                widget = {
                  graphite-clock = {
                    type = "clock";
                    format = "{:%a %d %b  ·  %H:%M}";
                    tooltip_format = "{:%A, %d %B %Y}";
                    font_family = fonts.monospace.name;
                    font_weight = 600;
                    actions.left = "panel-toggle control-center calendar";
                  };
                  graphite-workspaces = {
                    type = "workspaces";
                    show_labels = true;
                    labels_only_when_occupied = true;
                    capsule_radius = 3.0;
                    pill_scale = 0.85;
                    active_pill_size = 1.65;
                    focused_color = "primary";
                    occupied_color = "secondary";
                    empty_color = "outline_variant";
                  };
                  graphite-media = {
                    type = "media";
                    hide_when_no_media = true;
                    max_length = 220;
                    actions.left = "media toggle";
                    actions.right = "panel-toggle control-center media";
                  };
                  graphite-battery = {
                    type = "battery";
                    show_label = true;
                    label_content = "percent";
                  };
                  privacy = {
                    hide_inactive = true;
                    active_color = "error";
                  };
                  control-center.glyph = "adjustments-horizontal";
                  tray.drawer = true;
                  notifications.hide_when_no_unread = true;
                  volume.show_label = false;
                };
              };
            };
          };
        }

        # Umbriel colours come from Noctalia's umbriel template; geometry and type live here.
        (lib.optionalAttrs (options ? umbriel) {
          umbriel.settings = {
            input.cursor = {
              theme = cursor.name;
              inherit (cursor) size;
            };
            appearance = {
              corner_radius = 9;
              shadow = {
                softness = 22;
                offset_y = 4;
              };
              blur = {
                radius = 4;
                noise = 0.012;
              };
              title_bar.font = uiFont;
              tab_bar = {
                font = uiFont;
                height = 28;
                corner_radius = 5;
                title_align = "left";
              };
            };
            window_rule = [
              {
                # Only the terminal: opacity fades text too, and a translucent window
                # makes the compositor draw everything behind it.
                match.app_id = "^com\\.mitchellh\\.ghostty$";
                opacity = windowOpacity;
                blur = true;
              }
            ];
          };
        })
      ];
    };
}
