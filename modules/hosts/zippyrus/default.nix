{ nixos, ... }:
{
  configurations.nixos.zippyrus.module =
    { lib, pkgs, ... }:
    {
      imports = [
        nixos.laptop
        nixos.lanzaboote
        nixos.plymouth
        nixos.docker
        nixos.gnome
        nixos.niri
        nixos.proton
        nixos.autofirma
        nixos.yubico
        nixos.amd-graphics
        nixos.nvidia-graphics
        nixos.wifi-profiles
        nixos.asus
        nixos.btrfs-standard-layout
        ./_hardware.nix
      ];

      hardware = {
        facter = {
          enable = true;
          reportPath = ./facter.json;
          detected.graphics.enable = false;
        };
      };

      # Keep older boot generations accessible if the graphical prompt fails.
      boot.loader.timeout = lib.mkForce 5;

      boot.extraModprobeConfig = ''
        options cfg80211 ieee80211_regdom="ES"
      '';

      systemd.settings.Manager = {
        DefaultTimeoutStopSec = "10s";
      };

      # power-profiles-daemon and asusd already manage power. powertop --auto-tune
      # also autosuspends USB input devices and the audio codec, causing input lag
      # and audio pops.
      powerManagement.powertop.enable = false;

      # Start Docker on first use of its socket instead of on the boot path.
      virtualisation.docker.enableOnBoot = false;

      # boltd hits its watchdog and dumps core after every resume. It only
      # authorises Thunderbolt/USB4 PCIe tunnels; re-enable for a TB dock.
      services.hardware.bolt.enable = false;

      # The OLED panel's subpixel layout isn't RGB stripe, and at ~240 PPI
      # greyscale antialiasing with light hinting renders cleanest.
      fonts.fontconfig = {
        subpixel.rgba = "none";
        hinting.style = "slight";
      };

      # Leftover from supergfxd; nothing manages it any more.
      systemd.tmpfiles.rules = [ "r /etc/modprobe.d/supergfxd.conf" ];

      environment.systemPackages = with pkgs; [
        obsidian
        pi-coding-agent
        discord
      ];

      hardware.nvidia.prime = {
        amdgpuBusId = "PCI:101:0:0";
        nvidiaBusId = "PCI:1:0:0";
      };
    };
}
