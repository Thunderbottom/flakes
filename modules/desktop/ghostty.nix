{
  flake.modules.homeManager.ghostty =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = {
        programs.ghostty = {
          enable = true;

          settings = {
            # Defaults; a theme (e.g. Stylix) may replace look-and-feel settings.
            theme = lib.mkDefault "Ayu";
            # io_uring waits are accounted as iowait, which made idle IO pressure
            # read ~70%. Ghostty measures no performance difference with epoll.
            async-backend = "epoll";
            bold-is-bright = true;
            cursor-style = "bar";
            font-family = lib.mkDefault "Nordwand Mono";
            window-padding-x = lib.mkDefault 2;
            window-padding-y = lib.mkDefault 2;
            working-directory = "home";
            window-inherit-working-directory = false;
            shell-integration-features = [
              "sudo"
              "ssh-env"
              "ssh-terminfo"
            ];
          };
        };
      };
    };
}
