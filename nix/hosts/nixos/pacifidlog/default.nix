{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.pacifidlog = {
    networking = {
      hostName = "pacifidlog";
      useDHCP = false;
      interfaces.enp41s0 = {
        ipv4.addresses = [
          {
            address = "88.198.33.49";
            prefixLength = 27;
          }
        ];
        ipv6.addresses = [
          {
            address = "2a01:4f8:a0:330f::2";
            prefixLength = 64;
          }
        ];
      };
      defaultGateway = {
        address = "88.198.33.33";
        interface = "enp41s0";
      };
      defaultGateway6 = {
        address = "fe80::1";
        interface = "enp41s0";
      };
      nameservers = ["185.12.64.1" "185.12.64.2"];
    };
    boot = {
      loader.grub.enable = true;
      initrd.availableKernelModules = ["nvme" "xhci_pci" "ahci" "sd_mod"];
      kernelModules = ["kvm-amd"];
    };
    hardware.cpu.amd.updateMicrocode = true;
    hardware.enableRedistributableFirmware = true;
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = with self.homeModules; [
      antigravityCli
      astral
      bun
      cargo
      claudeCode
      codex
      homeManager
      direnv
      eza
      fd
      fish
      fonts
      fzf
      gh
      git
      go
      herdr
      htop
      sops
      kubernetes
      lazygit
      mcp
      neovimLight
      nixYourShell
      npm
      opencode
      petal
      rbw
      ripgrep
      shellTools
      skills
      starship
      t3codeCli
      tg
      tmux
      zoxide
      nh
    ];
  };

  flake.nixosConfigurations.pacifidlog = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = with self.nixosModules; [
      inputs.determinate.nixosModules.default
      nixpkgs
      authorizedKeys
      fish
      fonts
      t3codeCli
      aly
      comin
      smartctl
      alloy
      filesystemMetrics
      nh
      nix
      sudo
      sshd
      sops
      homeManager
      locale
      nixLd
      journald
      timezone
      zswap
      swap
      tailscale
      headless
      inputs.disko.nixosModules.disko
      btrfsScrub
      cBuildTools
      rsync
      remoteBuilds
      linger
      docker
      pacifidlog
    ];
  };

  blzrd.nodes.pacifidlog = {
    output = self.nixosConfigurations.pacifidlog.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
