{
  # Keeps the Graphite palette and Helix theme readable in both modes.
  perSystem =
    { pkgs, ... }:
    let
      schemes = import ../desktop/_graphite-schemes.nix;
      theme =
        name:
        (pkgs.formats.toml { }).generate "${name}.toml" (
          import ../desktop/_graphite-helix.nix schemes.${name}
        );
    in
    {
      checks.graphite-contrast = pkgs.runCommand "graphite-contrast" { } ''
        ${pkgs.python3.interpreter} ${./_check-contrast.py} \
          ${pkgs.writeText "schemes.json" (builtins.toJSON schemes)} \
          ${theme "light"} ${theme "dark"} | tee $out
      '';
    };
}
