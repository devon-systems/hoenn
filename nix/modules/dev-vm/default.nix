{inputs, ...}: {
  flake.nixosModules.devVm = {
    config,
    lib,
    pkgs,
    ...
  }: {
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
      zswap.enable = true;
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

    i18n = {
      defaultLocale = lib.mkDefault "en_US.UTF-8";

      extraLocaleSettings = {
        LC_ADDRESS = config.i18n.defaultLocale;
        LC_IDENTIFICATION = config.i18n.defaultLocale;
        LC_MEASUREMENT = config.i18n.defaultLocale;
        LC_MONETARY = config.i18n.defaultLocale;
        LC_NAME = config.i18n.defaultLocale;
        LC_NUMERIC = config.i18n.defaultLocale;
        LC_PAPER = config.i18n.defaultLocale;
        LC_TELEPHONE = config.i18n.defaultLocale;
        LC_TIME = config.i18n.defaultLocale;
      };
    };

    time.timeZone = "America/New_York";

    programs.nix-ld.enable = true;

    environment.systemPackages = with pkgs; [
      file
      gcc
      gnumake
      pkg-config
      rsync
    ];

    users.users.aly.linger = true;

    virtualisation.incus.agent.enable = true;

    services = {
      journald.settings.Journal = {
        Storage = "persistent";
        SystemMaxUse = "2G";
        SystemKeepFree = "1G";
        MaxRetentionSec = "30day";
      };

      # Enable hot-plugged vCPUs automatically.
      udev.extraRules = ''
        SUBSYSTEM=="cpu", CONST{arch}=="x86-64", TEST=="online", ATTR{online}=="0", ATTR{online}="1"
      '';
    };

    documentation.man.cache = {
      enable = lib.mkForce false;
      generateAtRuntime = false;
    };

    systemd.oomd.enableUserSlices = true;

    # Keep SSH, Tailscale, and the user session manager alive under heavy agent memory pressure
    # without pinning excess cold page cache, and keep background Comin deploys within VM RAM.
    systemd.services = {
      comin = {
        environment.NIX_CONFIG = "eval-cores = 1";
        serviceConfig = {
          IOSchedulingClass = "idle";
          MemoryHigh = "3G";
          Nice = 19;
        };
      };
      sshd.serviceConfig = {
        ManagedOOMPreference = "avoid";
        MemoryLow = "32M";
        OOMScoreAdjust = -900;
      };
      tailscaled.serviceConfig = {
        ManagedOOMPreference = "avoid";
        MemoryLow = "96M";
        OOMScoreAdjust = -900;
      };
    };

    systemd.slices.user.sliceConfig.MemoryLow = "1G";

    systemd.units = {
      "system.slice.d/90-t3code-protect.conf".text = ''
        [Slice]
        MemoryLow=192M
      '';
      "user-1000.slice.d/90-t3code-protect.conf".text = ''
        [Slice]
        MemoryLow=1G
      '';
      "user@1000.service.d/90-t3code-protect.conf".text = ''
        [Service]
        ManagedOOMPreference=avoid
        MemoryLow=1G
        OOMScoreAdjust=-900
      '';
    };

    home-manager.users.aly = {pkgs, ...}: {
      aly.neovim.package = inputs.eevee.packages.${pkgs.stdenv.hostPlatform.system}.leafeon;
    };
  };
}
