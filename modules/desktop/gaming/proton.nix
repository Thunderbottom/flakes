{ nixos, ... }:
{
  flake.modules.nixos.proton =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ nixos.steam ];

      config = {
        programs.gamemode.enable = true;

        # Wine/Proton use /dev/ntsync for NT synchronisation primitives when present.
        boot.kernelModules = [ "ntsync" ];
        services.udev.extraRules = ''
          KERNEL=="ntsync", MODE="0666"
        '';

        environment.systemPackages = with pkgs; [
          bottles
          heroic
          mangohud
        ];
        users.users.${config.profile.username}.extraGroups = [ "gamemode" ];
      };
    };
}
