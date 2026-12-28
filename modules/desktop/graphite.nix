{ nixos, ... }:
{
  # Graphite design tokens. Stylix applies what doesn't change with light/dark mode:
  # fonts, cursor, console and fontconfig. Everything mode-dependent switches at
  # runtime: Ghostty follows the colour-scheme preference itself, and
  # noctalia-graphite.nix makes Noctalia the owner of the mode, GTK, Qt, Helix and
  # icons. Both variants come from _graphite-schemes.nix.
  flake.modules.nixos.graphite =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      schemes = import ./_graphite-schemes.nix;

      ghosttyTheme =
        variant:
        let
          c = lib.mapAttrs (_: value: "#${value}") (removeAttrs variant [ "ansi" ]);
        in
        {
          background = c.base00;
          foreground = c.base05;
          # The accent marks the cursor and tints the selection.
          cursor-color = c.base0D;
          cursor-text = c.base00;
          selection-background = c.selection;
          selection-foreground = c.base05;
          palette = lib.imap0 (index: colour: "${toString index}=${colour}") variant.ansi;
        };
    in
    {
      imports = [ nixos.stylix ];

      stylix = {
        # The default for anything Stylix renders statically (console, greeter-side
        # defaults); the running mode belongs to Noctalia.
        polarity = lib.mkDefault "light";
        base16Scheme =
          removeAttrs
            (schemes.${config.stylix.polarity}
              or (throw "graphite: set stylix.polarity to \"light\" or \"dark\"")
            )
            [
              "ansi"
              "faint"
              "selection"
            ];

        fonts = {
          # Plex's squared terminals and open apertures stay crisp at 11 pt.
          sansSerif = {
            package = pkgs.ibm-plex;
            name = "IBM Plex Sans";
          };
          serif = {
            package = pkgs.source-serif;
            name = "Source Serif 4";
          };
          monospace = {
            package = pkgs.nordwand-mono;
            name = "Nordwand Mono";
          };
          emoji = {
            package = pkgs.noto-fonts-color-emoji;
            name = "Noto Color Emoji";
          };
          sizes = {
            applications = 11;
            desktop = 10;
            popups = 10;
            terminal = 13;
          };
        };

        cursor = {
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Classic";
          size = 24;
        };

        # Window opacity is applied by the compositor. Don't double it in Ghostty.
        opacity = {
          terminal = 1.0;
          popups = 0.96;
        };

        targets = {
          # base16-fish rewrites the terminal palette with escape codes at every shell
          # start (overriding Ghostty, including its light/dark switch) and stores
          # colours as universal variables. Fish's default theme uses ANSI names, so it
          # follows the terminal palette instead. Stylix has NixOS and Home Manager
          # Fish targets; both are off.
          fish.enable = false;
          # Stylix renders one variant at build time; Qt colours switch through
          # Noctalia's qtct template instead.
          qt.enable = false;
        };
      };

      home-manager.users.${config.profile.username} =
        { config, ... }:
        {
          stylix.targets = {
            fish.enable = false;
            qt.enable = false;
            # These switch with the mode elsewhere (noctalia-graphite.nix).
            gtk.enable = false;
            helix.enable = false;
            # Without Stylix's fixed hex colours, both use ANSI colour names and follow
            # the terminal, so they switch with it.
            fzf.enable = false;
            starship.enable = false;
            # Ghostty gets Graphite's own palettes below; Stylix still sets its fonts and
            # opacity.
            ghostty.colors.enable = false;
          };

          # ANSI roles follow Ghostty's runtime palette; no per-mode shell reload.
          programs.fish.interactiveShellInit = lib.mkIf config.programs.fish.enable (
            lib.mkAfter ''
              set -g fish_color_comment brblack
              set -g fish_color_error red
              set -g fish_color_search_match --reverse
            ''
          );
          # Delta's own colours are fixed hex values for one background.
          programs.delta.options = lib.mkIf config.programs.delta.enable {
            syntax-theme = "ansi";
            minus-style = "red";
            minus-emph-style = "reverse red";
            plus-style = "green";
            plus-emph-style = "reverse green";
            line-numbers-zero-style = "brightblack";
            line-numbers-minus-style = "red";
            line-numbers-plus-style = "green";
            line-numbers-left-style = "brightblack";
            line-numbers-right-style = "brightblack";
          };
          programs.starship.settings.directory = lib.mkIf config.programs.starship.enable {
            style = "bold blue";
            format = "[$path]($style) ";
          };
          programs.tmux.extraConfig = lib.mkIf config.programs.tmux.enable (
            lib.mkAfter ''
              set -g status-style 'fg=default,bg=default'
              set -g status-interval 30
              set -g status-left '#[fg=colour8]#{session_name}  #[default]'
              set -g status-right '#[fg=colour8]%H:%M#[default]'
              set -g window-status-format ' #I #W '
              set -g window-status-current-format '#[fg=colour4,bold] #I #W #[default]'
            ''
          );

          programs.ghostty = {
            themes = {
              graphite-light = ghosttyTheme schemes.light;
              graphite-dark = ghosttyTheme schemes.dark;
            };
            settings = {
              theme = "light:graphite-light,dark:graphite-dark";
              # Follow the desktop's colour-scheme preference. The default ("auto") derives
              # it from the configured background, which locks the conditional theme to
              # whichever variant Ghostty starts with.
              window-theme = "system";
              # No palette can keep both white-on-default and black-on-accent text
              # legible; Ghostty lifts only the combinations that fall below 3:1.
              minimum-contrast = 3;
              window-padding-x = 12;
              window-padding-y = 10;
              window-padding-balance = true;
            };
          };
        };
    };
}
