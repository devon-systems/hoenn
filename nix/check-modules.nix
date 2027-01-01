{
  inputs,
  self,
  sharedPackageSets,
  ...
}: {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: {
    checks = inputs.dvnpkgs.lib.hygiene.mkModuleChecks {
      repoPrefix = "hoenn";
      inherit self inputs lib pkgs system sharedPackageSets;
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
      enableWireguardLanCheck = true;
      enableDarwinChecks = true;
      enableHomeChecks = true;
    };
  };
}
