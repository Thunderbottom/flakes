{
  flake.modules.nixos.noctalia-greeter =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # Overrides the fallback DM chosen by the Niri module, without editing it.
      services.displayManager.gdm.enable = false;
      services.displayManager.noctalia-greeter = {
        enable = true;
        cursorTheme = {
          package = lib.mkDefault pkgs.bibata-cursors;
          name = lib.mkDefault "Bibata-Modern-Classic";
        };
        settings = {
          user.default = lib.mkDefault config.profile.username;
          cursor.size = lib.mkDefault 24;
          keyboard.layout = lib.mkDefault "us";
        };
      };

      # Discover registered sessions, including those outside the system profile.
      systemd.services.greetd.environment.XDG_DATA_DIRS =
        "${config.services.displayManager.sessionData.desktops}/share:/run/current-system/sw/share";
    };
}
