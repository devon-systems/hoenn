{self, ...}: let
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

  mkBuildMachines = map (builder:
    removeAttrs builder ["name"]
    // {
      hostName = "${builder.name}.${domain}";
      protocol = "ssh-ng";
      sshUser = "aly";
    });

  mkKnownHosts = remote:
    builtins.listToAttrs (map (builder: {
        name = "${builder.name}.${domain}";
        value.publicKeyFile = self.lib.repoFile "keys/root_${builder.name}.pub";
      })
      remote);
in {
  flake = {
    nixosModules.remoteBuilds = {config, ...}: let
      remote = remoteBuilders config.networking.hostName;
    in {
      imports = [self.nixosModules.tailscale];

      nix.distributedBuilds = true;
      nix.settings.builders-use-substitutes = true;
      nix.buildMachines = mkBuildMachines remote;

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

      determinateNix = {
        distributedBuilds = true;
        buildMachines = mkBuildMachines remote;
        customSettings.builders-use-substitutes = true;
      };

      # The Nix daemon connects as root, which cannot accept host keys interactively.
      programs.ssh.knownHosts = mkKnownHosts remote;
    };
  };
}
