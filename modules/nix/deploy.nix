{
  config,
  inputs,
  lib,
  ...
}:
{
  flake = {
    deploy.nodes = lib.mapAttrs (hostName: _: {
      hostname = hostName;
      # Root cannot log in over SSH; activate through sudo, asking for its password.
      sshUser = config.flake.nixosConfigurations.${hostName}.config.profile.username;
      user = "root";
      interactiveSudo = true;
      profiles.system.path =
        inputs.deploy-rs.lib.x86_64-linux.activate.nixos
          config.flake.nixosConfigurations.${hostName};
    }) config.configurations.nixos;

    checks.x86_64-linux =
      inputs.deploy-rs.lib.x86_64-linux.deployChecks config.flake.deploy
      // lib.mapAttrs' (
        hostName: nixosConfig:
        lib.nameValuePair "nixos-${hostName}" nixosConfig.config.system.build.toplevel
      ) config.flake.nixosConfigurations;
  };
}
