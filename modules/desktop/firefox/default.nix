{
  flake.modules.homeManager.firefox =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:
    {
      config = {
        programs.firefox = {
          enable = true;
          configPath = ".mozilla/firefox";
          # Only offer Mesa's EGL. Otherwise Firefox loads NVIDIA's EGL vendor
          # library, opens /dev/nvidia0 and keeps the dGPU awake on hybrid laptops.
          package = pkgs.firefox.overrideAttrs (old: {
            makeWrapperArgs = old.makeWrapperArgs ++ [
              "--set"
              "__EGL_VENDOR_LIBRARY_FILENAMES"
              "/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json"
            ];
          });
          policies = import ./_policies.nix;
          profiles.ff = {
            extensions.packages = with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}; [
              bitwarden
              clearurls
              kagi-search
              reddit-enhancement-suite
              return-youtube-dislikes
              sponsorblock
              ublock-origin
            ];
            bookmarks = { };
            search = import ./_search.nix { inherit pkgs inputs; };
            settings = import ./_settings.nix;
          };
        };
      };
    };
}
