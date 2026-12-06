{ nixos, ... }:
{
  flake.modules.nixos.seerr =
    {
      config,
      lib,
      ...
    }:
    {
      imports = [
        nixos.proxy
        nixos.crowdsec-app-auth
        nixos.backup-registry
      ];

      config =
        let
          cfg = config.profile.services.seerr;
        in
        {

          services.seerr.enable = true;
          services.seerr.openFirewall = true;

          proxy.seerr = {
            inherit (cfg) domain;
            upstream = "http://localhost:${toString cfg.port}/";
          };

          crowdsec.appAuth.seerr =
            lib.mkIf (config.services.crowdsec.enable && config.services.seerr.enable)
              {
                patterns = [
                  ''^.*\[warn\]\[API\]: Failed sign-in attempt using invalid Overseerr password \{"ip":"(?:::ffff:)?%{IP:source_ip}","email":''
                  ''^.*\[warn\]\[Auth\]: Failed login attempt from user with incorrect Jellyfin credentials \{"account":\{"ip":"(?:::ffff:)?%{IP:source_ip}","email":''
                ];
              };

          backups.seerr.paths = [
            config.services.seerr.configDir
          ];
        };
    };
}
