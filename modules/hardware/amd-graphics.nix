{
  flake.modules.nixos.amd-graphics =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = {
        hardware.amdgpu.initrd.enable = lib.mkDefault true;

        hardware.graphics = {
          enable = true;
          enable32Bit = true;
          extraPackages = with pkgs; [
            libva-vdpau-driver
            libvdpau-va-gl
          ];
          extraPackages32 = with pkgs.pkgsi686Linux; [
            libva-vdpau-driver
            libvdpau-va-gl
          ];
        };

        services.xserver.videoDrivers = [ "amdgpu" ];
        boot.initrd.kernelModules = [ "amdgpu" ];
      };
    };
}
