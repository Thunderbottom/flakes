{ nixos, ... }:
{
  flake.modules.nixos.navidrome =
    { config, ... }:
    let
      cfg = config.profile.services.navidrome;
    in
    {
      imports = [
        nixos.proxy
      ];

      services.navidrome = {
        enable = true;
        group = "media";
        settings = {
          Address = "127.0.0.1";
          Port = cfg.port;
          MusicFolder = "/storage/media/music";
        };
      };

      proxy.navidrome = {
        inherit (cfg) domain;
        upstream = "http://localhost:${toString cfg.port}/";
        websockets = true;
      };
    };
}
