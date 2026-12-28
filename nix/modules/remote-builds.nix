{
  lib,
  self,
  ...
}: let
  domain = self.lib.tailnetDomain;
  builders = [
    {
      name = "lavaridge";
      systems = ["x86_64-linux"];
      maxJobs = 12;
      speedFactor = 2;
      supportedFeatures = ["benchmark" "big-parallel" "kvm" "nixos-test"];
    }
    {
      name = "mossdeep";
      systems = ["aarch64-darwin"];
      maxJobs = 4;
      speedFactor = 2;
      supportedFeatures = ["benchmark" "big-parallel"];
    }
    {
      name = "fallarbor";
      systems = ["aarch64-darwin"];
      maxJobs = 2;
      speedFactor = 1;
      supportedFeatures = ["benchmark" "big-parallel"];
    }
  ];

  remoteBuilders = hostName: builtins.filter (builder: builder.name != hostName) builders;

  # Only Verdanturf offloads native Darwin builds.
  darwinRemoteBuilders = hostName:
    builtins.filter
    (builder: hostName == "verdanturf" || !(builtins.elem "aarch64-darwin" builder.systems))
    (remoteBuilders hostName);

  # Mossdeep's SSH pin is separate from the SOPS recipients in keys/.
  builderKeys.mossdeep = "nix/hosts/darwin/mossdeep/ssh_host_ed25519_key.pub";

  mkKnownHosts = remote:
    builtins.listToAttrs (map (builder: {
        name = "${builder.name}.${domain}";
        value.publicKeyFile = self.lib.repoFile (builderKeys.${builder.name} or "keys/root_${builder.name}.pub");
      })
      remote);

  formatMachineLine = builder:
    lib.concatStringsSep " " [
      "ssh-ng://aly@${builder.name}.${domain}"
      (lib.concatStringsSep "," builder.systems)
      "-"
      (toString builder.maxJobs)
      (toString builder.speedFactor)
      (lib.concatStringsSep "," builder.supportedFeatures)
      "-"
      "-"
    ];
in {
  flake = {
    nixosModules.remoteBuilds = {config, ...}: let
      remote = remoteBuilders config.networking.hostName;
    in {
      imports = [self.nixosModules.tailscale];

      nix.distributedBuilds = true;
      nix.settings.builders-use-substitutes = true;

      nix.buildMachines =
        map (builder:
          removeAttrs builder ["name"]
          // {
            hostName = "${builder.name}.${domain}";
            protocol = "ssh-ng";
            sshUser = "aly";
          })
        remote;

      # The Nix daemon connects as root, which cannot accept host keys interactively.
      programs.ssh.knownHosts = mkKnownHosts remote;
    };

    darwinModules.remoteBuilds = {config, ...}: let
      remote = darwinRemoteBuilders config.networking.hostName;
    in {
      imports = [
        self.darwinModules.nix
        self.darwinModules.tailscale
      ];

      # Determinate manages Nix on macOS (nix.enable = false), so write
      # /etc/nix/machines directly; Nix reads it via the default builders setting.
      environment.etc."nix/machines" = lib.mkIf (remote != []) {
        text = lib.concatMapStrings (builder: "${formatMachineLine builder}\n") remote;
      };

      # The Nix daemon connects as root, which cannot accept host keys interactively.
      programs.ssh.knownHosts = mkKnownHosts remote;
    };
  };
}
