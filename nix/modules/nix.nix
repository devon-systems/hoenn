{
  inputs,
  lib,
  ...
}: let
  primarySubstituters = ["https://cache.nixos.org/?priority=35"];

  extraSubstituters = [
    "https://cache.numtide.com?priority=50"
    "https://albedo.cachix.org"
    "https://alyraffauf.cachix.org"
    "https://nix-community.cachix.org"
    "https://switchyard.cachix.org"
    "https://tg.cachix.org"
  ];

  sharedSettings = {
    connect-timeout = 5;
    download-buffer-size = 256 * 1024 * 1024;
    fallback = true;
    http-connections = 64;
    keep-outputs = lib.mkDefault true;
    max-substitution-jobs = 32;

    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "albedo.cachix.org-1:IS9j0mxv++EvWfedcgFRTQFBUBL+H/ahWy0LzK67qJ0="
      "alyraffauf.cachix.org-1:GQVrRGfjTtkPGS8M6y7Ik0z4zLt77O0N25ynv2gWzDM="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "switchyard.cachix.org-1:pXDS2Jt8ioyQjcyK4PCs9DFdiOU4POPjAfEvw4gWoxA="
      "tg.cachix.org-1:e2ux5xNOJcVN2s4iA0+Q1Ptc50scVTx63EDRr8S6B+Q="
    ];
  };
in {
  flake = {
    nixosModules.nix = {
      key = "hoenn.nixosModules.nix";

      nix.daemonCPUSchedPolicy = "idle";

      nix.settings =
        sharedSettings
        // {
          # Rank cache.nixos.org ahead of Determinate Nix's built-in priority-39
          # install.determinate.systems entry without duplicating cache.nixos.org.
          substituters = lib.mkForce primarySubstituters;
          extra-substituters = extraSubstituters;
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          max-free = 5 * 1024 * 1024 * 1024;
          min-free = 1024 * 1024 * 1024;
        };

      nix.gc = {
        automatic = true;
        options = lib.mkDefault "--delete-older-than 14d";
        persistent = true;
        randomizedDelaySec = "60min";
      };

      nix.optimise = {
        automatic = true;
        persistent = true;
        randomizedDelaySec = "60min";
      };
    };

    systemModules.nix = {
      nix.enable = false;

      systemd.services.hoenn-nix-maintenance = {
        description = "Collect Nix garbage and optimise the store";
        serviceConfig = {
          Type = "oneshot";
          Nice = 10;
          IOSchedulingClass = "idle";
          ExecStart = [
            "/nix/var/nix/profiles/default/bin/nix-collect-garbage --delete-older-than 3d"
            "/nix/var/nix/profiles/default/bin/nix-store --optimise"
          ];
        };
      };

      systemd.timers.hoenn-nix-maintenance = {
        description = "Daily Nix store maintenance";
        wantedBy = ["system-manager.target"];
        timerConfig = {
          OnCalendar = "*-*-* 03:00:00";
          RandomizedDelaySec = "60min";
          Persistent = true;
        };
      };
    };

    darwinModules.nix = {
      config,
      lib,
      pkgs,
      ...
    }: {
      key = "hoenn.darwinModules.nix";
      imports = [inputs.determinate.darwinModules.default];

      # Determinate disables nix-darwin's nix.gc service, so Hoenn owns the launchd job.
      options.hoenn.nix.gcMaxAge = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "14d";
        description = "Maximum age passed to nix-collect-garbage --delete-older-than.";
      };

      config = {
        determinateNix = {
          enable = true;
          shellCompletions.enable = false;
          customSettings =
            sharedSettings
            // {
              # Determinate serializes customSettings alphabetically, so extra-substituters
              # would appear before substituters and be discarded; list them together here.
              substituters = primarySubstituters ++ extraSubstituters;
              extra-trusted-users = ["aly"];
              builders-use-substitutes = true;
              min-free = 15 * 1024 * 1024 * 1024;
              max-free = 30 * 1024 * 1024 * 1024;
            };
        };

        launchd.daemons.nix-maintenance = let
          nixMaintenance = pkgs.writeShellApplication {
            name = "hoenn-nix-maintenance";
            text = ''
              export PATH=/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin
              printf '\nNix maintenance started: '
              date
              nix-collect-garbage --delete-older-than ${lib.escapeShellArg config.hoenn.nix.gcMaxAge}
              nix-store --optimise
              printf 'Nix maintenance completed: '
              date
            '';
          };
        in {
          serviceConfig = {
            ProgramArguments = [(lib.getExe nixMaintenance)];
            StartCalendarInterval = {
              Hour = 3;
              Minute = 0;
            };
            Nice = 10;
            ProcessType = "Background";
            LowPriorityIO = true;
            StandardOutPath = "/var/log/hoenn-nix-maintenance.log";
            StandardErrorPath = "/var/log/hoenn-nix-maintenance.error.log";
          };
        };
      };
    };
  };
}
