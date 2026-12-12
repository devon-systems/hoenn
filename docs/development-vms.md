# Operate development VMs

Use this runbook for NixOS Incus guests managed with Home Manager. Replace
`<guest>`, `<hypervisor>`, and `<user>` with the names from the guest's README.
For [Dewford](../nix/hosts/nixos/dewford/README.md), these are `dewford`,
`petalburg`, and `aly`.

## Register a guest

Keep the guest's configuration under `nix/hosts/nixos/<guest>/`:

- Assemble `nixosConfigurations.<guest>` in `default.nix` using
  `self.nixosModules.devVm` and the host's modules.
- Attach Home Manager through `home-manager.users.<user>` in `home.nix` so one
  NixOS activation updates both system and user settings.
- Define the Incus resource profile in `incus.nix` with
  `security.secureboot = "false"` and import that module on the hypervisor.
- Keep the creation package (`<guest>-create`) in `provision.nix`.
- Record resources and configuration ownership in the host README and link to
  this runbook.

Configure shared Incus networking and storage on the hypervisor.

## Deploy the hypervisor configuration

Run from the Hoenn checkout before committing:

```sh
nix fmt
nix flake check
nix build '.#nixosConfigurations.<hypervisor>.config.system.build.toplevel'
nix build '.#nixosConfigurations.<guest>.config.system.build.toplevel' '.#<guest>-create'
```

Push the validated configuration to `master`. Let Comin reconcile the
hypervisor, then check its services:

```sh
ssh <hypervisor> 'systemctl status incus incus-preseed --no-pager'
```

Deploying the hypervisor creates the configured network, storage pool, and
resource profiles. Create each guest separately with its provisioning command.

## Create a guest

Run on the hypervisor after the hypervisor configuration activates:

```sh
sudo nix run 'github:devon-systems/hoenn#<guest>-create'
```

The command initializes the guest from `images:nixos/unstable`, starts the VM,
and waits for the Incus guest agent. It refuses to replace an existing instance.

## Enroll keys for secrets

Before switching the guest to Hoenn, enroll both the host SSH key and the user
SSH key for SOPS:

1. Copy `/etc/ssh/ssh_host_ed25519_key.pub` from the guest to
   `keys/root_<guest>.pub`.
2. Ensure `/home/<user>/.ssh/id_ed25519` exists inside the guest without a
   passphrase, and copy its public key to `keys/<user>_<guest>.pub`.
3. Run `nix develop -c just sops-rekey`, then review and push `.sops.yaml` and
   every re-encrypted secret together.

Never copy private keys into the repository.

## Bootstrap system and user configuration

After pushing the enrolled keys and re-encrypted secrets, switch the guest from
the hypervisor:

```sh
sudo incus exec <guest> -- nixos-rebuild switch --flake 'github:devon-systems/hoenn#<guest>'
```

The switch installs Determinate Nix, configures Home Manager for `<user>`,
enables user linger, and enrolls Tailscale using the decrypted auth key when
`/var/lib/tailscale/tailscaled.state` is not already present.

## Connect over Tailscale

Connect from another tailnet machine using the guest's Tailscale IP or MagicDNS
name:

```sh
ssh <user>@<guest>
```

Tailnet SSH policy must permit access to `<user>`. Private Incus addresses stay
local to the hypervisor's bridge unless routing is configured separately.

## Set up T3 Code manually

Home Manager installs the T3 CLI through the shared user profile. After
activation, run as `<user>` to let T3 install its own user service:

```sh
t3 up --lan --no-connect
t3 service status
systemctl --user status t3code
```

Authenticate agent providers as `<user>`, then run `t3 pair` to pair a client.
Dewford serves at `http://dewford:3773` and Oldale serves at
`http://oldale:3773`. `tailscale0` is a trusted firewall interface on each VM.

T3 owns its service and runtime updates. Manage them with `t3 service` and
`t3 update`, and do not define `t3code.service` in Home Manager.

## Update system and user configuration

While agent jobs are idle, deploy from a tailnet machine's Hoenn checkout:

```sh
nix develop -c blzrd switch <guest>
```

Each guest's `blzrd.nodes` entry builds `nixosConfigurations.<guest>`, copies
the closure, and activates both NixOS and Home Manager. Development VMs omit
Comin so scheduled activations do not interrupt running agent jobs.

## Snapshot and back up a guest

For a consistent disk snapshot, stop the guest first. Run on the hypervisor:

```sh
sudo incus stop <guest>
sudo incus snapshot create <guest> before-upgrade
sudo incus start <guest>
```

Snapshots stay on the hypervisor. Set up an off-host backup separately for data
that must survive loss of that machine. Stopping or updating the hypervisor
preserves guest disks, while deleting an instance destroys its state. Before
starting a cloned guest, give it a separate Tailscale identity and separate
credentials.
