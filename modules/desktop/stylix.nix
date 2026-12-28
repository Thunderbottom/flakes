{ inputs, ... }:
{
  # Stylix wiring shared by any theme. A theme module supplies the scheme, fonts,
  # cursor, icons and wallpaper; this module only decides which targets Stylix owns.
  flake.modules.nixos.stylix =
    { lib, ... }:
    {
      imports = [ inputs.stylix.nixosModules.stylix ];

      stylix = {
        enable = true;
        autoEnable = true;
        # Keep the firmware-logo (BGRT) splash from the plymouth module.
        targets.plymouth.enable = lib.mkDefault false;
      };

      home-manager.sharedModules = [
        (
          { osConfig, ... }:
          {
            stylix.targets = {
              # These install login autostarts that would also run in other sessions.
              gnome.enable = lib.mkDefault osConfig.services.desktopManager.gnome.enable;
              kde.enable = lib.mkDefault osConfig.services.desktopManager.plasma6.enable;
              gtk.flatpakSupport.enable = lib.mkDefault osConfig.services.flatpak.enable;
              # Written unconditionally, for software not installed here.
              blender.enable = lib.mkDefault false;
              forge.enable = lib.mkDefault false;
              gdu.enable = lib.mkDefault false;
              gedit.enable = lib.mkDefault false;
              vencord.enable = lib.mkDefault false;

              # Firefox follows the running desktop mode; themes can supply
              # mode-aware browser chrome without a fixed Stylix palette.
              firefox.enable = lib.mkDefault false;
              # The custom tmux status line uses terminal palette indices, so it already
              # follows the themed terminal.
              tmux.enable = lib.mkDefault false;
            };
          }
        )
      ];
    };
}
