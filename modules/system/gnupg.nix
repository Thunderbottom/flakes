{
  flake.modules.nixos.gnupg =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = {
        services.pcscd.enable = true;

        programs.gnupg.agent = {
          enable = true;
          settings = {
            default-cache-ttl = 86400;
            max-cache-ttl = 86400;
          };
        };

        environment.systemPackages = [ pkgs.gnupg ];
      };
    };
}
