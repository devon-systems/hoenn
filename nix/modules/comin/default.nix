{inputs, ...}: let
  cominPackage = pkgs: pkgs.comin or inputs.comin.packages.${pkgs.stdenv.hostPlatform.system}.comin;

  cominSettings = {
    enable = true;
    exporter.listen_address = "127.0.0.1";

    remotes = [
      {
        name = "origin";
        url = "https://github.com/devon-systems/hoenn.git";
        branches.main.name = "master";
        poller.period = 600;
      }
    ];
  };
in {
  flake = {
    nixosModules.comin = {
      lib,
      pkgs,
      ...
    }: {
      imports = [inputs.comin.nixosModules.comin];
      services.comin = cominSettings // {package = lib.mkDefault (cominPackage pkgs);};

      systemd.services.comin = {
        environment.NIX_CONFIG = lib.mkDefault "eval-cores = 0";
        serviceConfig = {
          IOSchedulingClass = lib.mkDefault "idle";
          MemoryHigh = lib.mkDefault "50%";
          Nice = lib.mkDefault 10;
        };
      };
    };

    darwinModules.comin = {
      lib,
      pkgs,
      ...
    }: {
      disabledModules = ["system/launchd.nix"];
      imports = [
        inputs.comin.darwinModules.comin
        (import ./_darwin-launchd.nix {inherit inputs;})
      ];

      launchd.daemons.comin.serviceConfig = {
        # Determinate Nix leaves nix-darwin's config.nix.package unavailable.
        EnvironmentVariables = lib.mkForce {
          NIX_CONFIG = "eval-cores = 2";
          PATH = "/nix/var/nix/profiles/default/bin:${lib.makeBinPath [
            pkgs.git
            pkgs.openssh
          ]}:/usr/bin:/bin:/usr/sbin:/sbin";
        };
        LowPriorityIO = true;
        Nice = 10;
        ProcessType = "Background";
      };

      services.comin =
        cominSettings
        // {
          package = (cominPackage pkgs).overrideAttrs (previous: {
            patches = (previous.patches or []) ++ [./_darwin-lifecycle.patch];
            doCheck = true;
            checkPhase = ''
              runHook preCheck
              go test -timeout 60s ./internal/executor ./internal/deployer ./internal/store
              runHook postCheck
            '';
          });
        };
    };
  };
}
