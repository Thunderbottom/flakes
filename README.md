# NixOS Snowflake

Personal NixOS configurations for two laptops, a home server, and a VPS. The flake builds complete systems from shared modules for desktop environments, Home Manager, and self-hosted services. Hosts select the modules they need; `flake.lock` pins the inputs and Agenix manages encrypted secrets.

This is a working configuration for specific machines, not a generic NixOS installer. To use it on your own hardware, adapt a host or start from a template.

## Hosts

| Host                                 | Role                                                           |
| ------------------------------------ | -------------------------------------------------------------- |
| [`zippyrus`](modules/hosts/zippyrus) | Primary laptop                                                 |
| [`donkpad`](modules/hosts/donkpad)   | Secondary laptop                                               |
| [`bicboye`](modules/hosts/bicboye)   | Home server for media, Forgejo, and other self-hosted services |
| [`smolboye`](modules/hosts/smolboye) | VPS for mail and Vaultwarden                                   |

## Repository layout

| Path                                                                 | Contents                                                  |
| -------------------------------------------------------------------- | --------------------------------------------------------- |
| [`flake.nix`](flake.nix)                                             | Flake inputs and module loader                            |
| [`modules/hosts/`](modules/hosts)                                    | Per-machine configuration and hardware settings           |
| [`modules/`](modules)                                                | Shared system, desktop, Home Manager, and service modules |
| [`modules/profile/preferences.nix`](modules/profile/preferences.nix) | User, domain, and service defaults                        |
| [`packages/`](packages)                                              | Local package definitions                                 |
| [`secrets/`](secrets)                                                | Encrypted secrets and Agenix recipient rules              |
| [`templates/`](templates)                                            | Starting points for a desktop, server, or module          |

The flake uses [flake-parts](https://flake.parts/) and the [dendritic pattern](https://github.com/mightyiam/dendritic). It discovers `.nix` files under `modules/` automatically, except paths prefixed with `_`, which are imported explicitly. Add new files to Git before building from the checkout.

## Install or rebuild

- **Fresh install:** Follow the [installation guide](docs/install.md) to prepare the host and its secrets, set up disks manually or with Disko, and run `nixos-install`.
- **Existing NixOS installation:** From this checkout, build the matching configuration before activating it. Replace `HOST` with a host from the table (or your own configured host).

  ```sh
  nixos-rebuild build --flake .#HOST
  sudo nixos-rebuild switch --flake .#HOST
  ```

  For remote deployment with [deploy-rs](https://github.com/serokell/deploy-rs), run `deploy .#HOST` from the checkout. It logs in as the host's own user and asks for the sudo password.
