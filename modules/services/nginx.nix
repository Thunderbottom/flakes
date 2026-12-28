{
  flake.modules.nixos.nginx =
    {
      config,
      lib,
      ...
    }:
    let
      cloudflare = import ./_cloudflare-ips.nix { inherit lib; };
    in
    {
      config = {

        security.acme.defaults.email = config.profile.email;
        networking.firewall.allowedTCPPorts = [
          80
          443
        ];
        services.nginx = {
          enable = true;
          recommendedProxySettings = true;
          recommendedOptimisation = true;
          recommendedGzipSettings = true;
          recommendedTlsSettings = true;

          # Refuse requests for unknown hosts.
          appendHttpConfig = ''
            # Strict Transport Security (HSTS): Yes
            add_header Strict-Transport-Security "max-age=31536000; includeSubdomains; preload";

            # Minimize information leaked to other domains
            add_header 'Referrer-Policy' 'strict-origin-when-cross-origin';

            # Disable embedding as a frame
            # add_header X-Frame-Options SAMEORIGIN;

            # Prevent injection of code in other mime types (XSS Attacks)
            add_header X-Content-Type-Options nosniff;

            server {
              listen 80 default_server;
              return 444;
            }

            # A client may reuse a connection to one of our domains for a name we do not
            # serve; 421 tells it to open a new one. The config check requires it.
            server {
              listen 443 ssl http2 default_server;
              ssl_reject_handshake on;
              return 421;
            }
          ''
          + ''
            ${lib.concatMapStringsSep "\n" (ip: "set_real_ip_from ${ip};") (cloudflare.v4 ++ cloudflare.v6)}
            real_ip_header CF-Connecting-IP;
          '';
        };
      };
    };
}
