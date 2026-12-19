{
  config,
  inputs,
  lib,
  self,
  sharedPackageSets,
  ...
}: let
  # Evaluate system-manager modules without makeSystemConfig's returnIfNoAssertions
  # wrapper so checks do not force unrelated Home Manager assertions (e.g. mcp).
  evalSystemConfig = modules:
    inputs.nixpkgs.lib.evalModules {
      specialArgs.nixosModulesPath = "${inputs.nixpkgs}/nixos/modules";
      modules =
        [
          "${inputs.system-manager}/nix/modules"
          (
            moduleArgs: {
              _module.args = {
                utils = import "${inputs.nixpkgs}/nixos/lib/utils.nix" {
                  inherit (moduleArgs) config lib pkgs;
                };
                system-manager = inputs.system-manager.packages.${moduleArgs.pkgs.stdenv.hostPlatform.system}.default;
                userborn = null;
              };
            }
          )
        ]
        ++ modules;
    };

  systemConfigEvals =
    lib.mapAttrs (
      hostName: host:
        if config.hoenn.systemConfigModules ? ${hostName}
        then evalSystemConfig config.hoenn.systemConfigModules.${hostName}
        else host
    )
    (self.systemConfigs or {});
in {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: {
    checks = inputs.dvnpkgs.lib.hygiene.mkModuleChecks {
      repoPrefix = "hoenn";
      inherit self inputs lib pkgs system sharedPackageSets evalSystemConfig systemConfigEvals;
      flakeNixPath = ../flake.nix;
      secretsDir = ../secrets;
      keysDir = ../keys;
      stubHostName = "lilycove";
      metricsDir = "/var/lib/hoenn-metrics";
      metricsScraper = "alloy";
      requireMetricsTmpfiles = false;
      clusterDnsSuffix = ".hoenn:";
      clusterWgInterface = "hoenn";
      hostScopedCaches = ["https://nix-amd-ai.cachix.org"];
      allowedOptionRoots = ["programs"];
      systemConfigModules = config.hoenn.systemConfigModules;
      enableWireguardLanCheck = true;
      enableDarwinChecks = true;
      enableHomeChecks = true;
    };
  };
}
