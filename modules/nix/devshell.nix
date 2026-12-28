{ inputs, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      devShells = {
        ci = pkgs.mkShellNoCC {
          packages = with pkgs; [
            curl
            gitMinimal
            jq
            nix-fast-build
            shellcheck
          ];
        };

        default = pkgs.mkShell {
          packages = [
            pkgs.nh
            inputs.deploy-rs.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        };
      };

      treefmt = import ./_treefmt.nix;
    };
}
