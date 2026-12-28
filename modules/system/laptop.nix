{ homeManager, nixos, ... }:
{
  flake.modules.nixos.laptop =
    { config, lib, ... }:
    {
      imports = [ nixos.base ];

      networking.networkmanager = {
        enable = true;
        wifi.powersave = false;
      };
      # NetworkManager runs its own DHCP client. nixos-facter marks the Wi-Fi
      # interface useDHCP, which would otherwise start dhcpcd and add a second
      # lease and default route.
      networking.dhcpcd.enable = false;
      systemd.services.NetworkManager-wait-online.enable = false;
      services.resolved.enable = true;
      users.users.${config.profile.username}.extraGroups = [ "networkmanager" ];

      powerManagement.powertop.enable = lib.mkDefault true;

      # Keep the desktop responsive while the daemon builds in the background.
      nix.daemonCPUSchedPolicy = "idle";
      nix.daemonIOSchedClass = "idle";

      services.btrfs.autoScrub = {
        enable = true;
        interval = "monthly";
        fileSystems = [ "/" ];
      };

      home-manager.users.${config.profile.username}.imports = [ homeManager.chnmy ];
    };
}
