{ inputs, ... }:
{
  flake.overlays.autofirma = final: _: {
    # Use our package set. Override Maven hashes here only if the upstream lock stops matching.
    autofirma = (inputs.autofirma-nix.lib.mkAutofirma final { }).autofirma;
  };

  perSystem =
    { pkgs, ... }:
    {
      packages.autofirma = (pkgs.extend inputs.self.overlays.autofirma).autofirma;
    };
}
