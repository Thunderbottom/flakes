{
  flake.modules.nixos.plymouth =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = {
        boot = {
          plymouth = {
            enable = true;
            theme = "nixos-bgrt";
            themePackages = [ pkgs.nixos-bgrt-plymouth ];
          };

          # The NixOS plymouth module already adds "splash".
          kernelParams = [ "quiet" ];
          loader.timeout = 0;
        };
      };
    };
}
