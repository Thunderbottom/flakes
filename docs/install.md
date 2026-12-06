# Install NixOS from this flake

Boot a [NixOS installer](https://nixos.org/download/#nixos-iso) in UEFI mode, connect to the network, and open a root shell (`sudo -i`). This guide assumes `/mnt` is the target root. Back up the target disk before partitioning or formatting it.

## 1. Prepare the checkout

```sh
git clone https://git.deku.moe/thunderbottom/flakes.git /tmp/nixos-config
cd /tmp/nixos-config
host=YOUR_HOST_NAME
```

If `git` is missing from the installer, run `nix --extra-experimental-features 'nix-command flakes' shell nixpkgs#git` first.

- **Reinstalling a listed host:** Use its existing configuration in [`modules/hosts/`](../modules/hosts). Review the disk and hardware settings, and have a backup of the host SSH key that decrypts its Agenix secrets.
- **Installing a new host:** Start with the [desktop](../templates/desktop) or [server](../templates/server) template under `modules/hosts/<host>/`. Set `configurations.nixos.<host>.module`, review shared [preferences](../modules/profile/preferences.nix) and SSH keys, and enable only the services you intend to run. Use hardware settings for the target machine, including a fresh `facter.json` if the host uses NixOS Facter.

For a new host or replacement key, register the new host public key in [`modules/profile/_ssh-keys.nix`](../modules/profile/_ssh-keys.nix) and update the rules in [`secrets/secrets.nix`](../secrets/secrets.nix). Create the `secrets/machines/<host>/password.age` and `root-password.age` files with password **hashes**, and provide the secrets required by the enabled services. Existing secrets can only be re-encrypted with access to an existing recipient key. Run Agenix from `secrets/` so it uses the repository's rules:

```sh
cd secrets
nix --extra-experimental-features 'nix-command flakes' run --inputs-from .. agenix -- \
  -e "machines/$host/password.age"
cd ..
```

Add new configuration files and encrypted `.age` files to Git. Never add private keys or plaintext secrets to the checkout.

## 2. Prepare the target disks

Choose **manual partitioning** or **Disko** based on how the host defines its filesystems. In both cases check `lsblk -o NAME,PATH,SIZE,MODEL,FSTYPE,MOUNTPOINTS` before running destructive commands.

### Manual: LUKS with Btrfs

Create a GPT partition table with an EFI System Partition (512 MiB) and a root partition. The example uses `/dev/nvme0n1p1` and `/dev/nvme0n1p2` and follows the laptop Btrfs layout. Substitute the correct devices and match the host's subvolumes and mounts before running the commands. For example, `bicboye` uses `@nixos-config` for `/etc/nixos` and has a separate media volume. **Formatting erases both partitions.**

```sh
esp=/dev/nvme0n1p1
root_partition=/dev/nvme0n1p2
mkfs.fat -F32 "$esp"
cryptsetup luksFormat "$root_partition"
cryptsetup open "$root_partition" cryptroot
mkfs.btrfs /dev/mapper/cryptroot

mount /dev/mapper/cryptroot /mnt
for subvol in @ @home @snapshots @log @cache @nix-config @nix-store; do
  btrfs subvolume create "/mnt/$subvol"
done
umount /mnt

mount -o subvol=@ /dev/mapper/cryptroot /mnt
mkdir -p /mnt/{home,.snapshots,var/log,var/cache,etc/nixos,nix,boot}
mount -o subvol=@home /dev/mapper/cryptroot /mnt/home
mount -o subvol=@snapshots /dev/mapper/cryptroot /mnt/.snapshots
mount -o subvol=@log /dev/mapper/cryptroot /mnt/var/log
mount -o subvol=@cache /dev/mapper/cryptroot /mnt/var/cache
mount -o subvol=@nix-config /dev/mapper/cryptroot /mnt/etc/nixos
mount -o subvol=@nix-store /dev/mapper/cryptroot /mnt/nix
mount "$esp" /mnt/boot
blkid "$esp" "$root_partition" /dev/mapper/cryptroot
```

In the host's `_hardware.nix`, use the **LUKS partition** UUID for `boot.initrd.luks.devices.cryptroot`, the **unlocked Btrfs filesystem** UUID for Btrfs mounts, and the **EFI partition** UUID for `/boot`. Hosts using [`btrfs-standard-layout`](../modules/hardware/btrfs-standard-layout.nix) set these as `profile.disk.luksUUID`, `rootUUID`, and `bootUUID` instead. Mount any extra filesystems required by the host before installing.

### Disko: declarative partitioning

Review the host's `_disk-config.nix` and confirm its target device and boot settings. See [`smolboye`'s configuration](../modules/hosts/smolboye/_disk-config.nix) for an example. The selected host must import this module. From the checkout, use the flake's pinned [Disko](https://github.com/nix-community/disko) input to **erase, format, and mount** the configured disk under `/mnt`:

```sh
nix --extra-experimental-features 'nix-command flakes' run --inputs-from . disko -- \
  --mode destroy,format,mount --flake ".#$host"
```

Use `findmnt -R /mnt` to verify the layout before proceeding. `nixos-install` does not partition or format the disks for you.

## 3. Install and reboot

1. Place the host's Agenix decryption identity under `/mnt/etc/ssh/` before first boot. For the default Ed25519 host key, the private key is `/mnt/etc/ssh/ssh_host_ed25519_key` (owned by root, mode `0600`). It must match a recipient of the selected host's encrypted secrets.
2. Copy the configured checkout, including its Git metadata, then install the selected host. Login passwords come from Agenix, so skip the installer's root password prompt.

   ```sh
   mkdir -p /mnt/etc/nixos
   cp -a /tmp/nixos-config/. /mnt/etc/nixos/
   nixos-install --flake "/mnt/etc/nixos#$host" --no-root-passwd
   ```

3. Reboot after installation succeeds. Remove the installation media and verify that the system boots and you can log in. For subsequent changes, use the [rebuild commands](../README.md#install-or-rebuild).
