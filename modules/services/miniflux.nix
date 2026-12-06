{ nixos, ... }:
{
  flake.modules.nixos.miniflux =
    {
      config,
      lib,
      ...
    }:
    {
      imports = [
        nixos.proxy
        nixos.crowdsec-app-auth
      ];

      config =
        let
          cfg = config.profile.services.miniflux;
        in
        {

          age.secrets.miniflux = {
            file = config.profile.secrets.services.miniflux.password.file;
            owner = "miniflux";
            group = "miniflux";
          };

          crowdsec.appAuth.miniflux =
            lib.mkIf (config.services.crowdsec.enable && config.services.miniflux.enable)
              {
                patterns = [
                  ''^.*msg="(?:Incorrect|Invalid) username or password" (?:authentication_failed=true )?client_ip=%{IP:source_ip}(?: |$)''
                ];
              };

          services.miniflux.enable = true;
          services.miniflux.adminCredentialsFile = config.age.secrets.miniflux.path;

          services.miniflux.config = {
            LISTEN_ADDR = "localhost:${toString cfg.port}";
            BASE_URL = "https://${cfg.domain}";
          };

          proxy.miniflux = {
            inherit (cfg) domain;
            upstream = "http://localhost:${toString cfg.port}";
            locationConfig = ''
              proxy_redirect off;
            '';
          };
        };
    };
}
