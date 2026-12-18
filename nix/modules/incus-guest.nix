{inputs, ...}: {
  flake.nixosModules.incusGuest = {
    imports = [
      "${inputs.nixpkgs}/nixos/modules/profiles/qemu-guest.nix"
    ];

    boot = {
      growPartition = true;

      kernel.sysctl = {
        "vm.page-cluster" = 0;
        "vm.watermark_boost_factor" = 0;
      };

      kernelParams = [
        "console=tty1"
        "console=ttyS0"
      ];
      loader = {
        systemd-boot = {
          enable = true;
          configurationLimit = 10;
        };
        timeout = 1;
      };
    };

    fileSystems = {
      "/" = {
        device = "/dev/disk/by-label/nixos";
        fsType = "ext4";
        autoResize = true;
      };
      "/boot" = {
        device = "/dev/disk/by-label/ESP";
        fsType = "vfat";
      };
    };

    swapDevices = [
      {
        device = "/swapfile";
        size = 8192;
        priority = 10;
      }
    ];

    networking = {
      dhcpcd.enable = false;
      nftables.enable = true;
      useDHCP = false;
      useHostResolvConf = false;
    };

    services.resolved.enable = true;

    systemd.network = {
      enable = true;
      networks."50-enp" = {
        matchConfig.Name = "enp*";
        networkConfig = {
          DHCP = "ipv4";
          IPv6AcceptRA = true;
        };
        linkConfig.RequiredForOnline = "routable";
      };
    };

    virtualisation.incus.agent.enable = true;

    # Enable hot-plugged vCPUs automatically.
    services.udev.extraRules = ''
      SUBSYSTEM=="cpu", CONST{arch}=="x86-64", TEST=="online", ATTR{online}=="0", ATTR{online}="1"
    '';
  };
}
