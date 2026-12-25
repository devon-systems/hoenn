{
  lib,
  self,
  ...
}: let
  tailnetDomain = "narwhal-snapper.ts.net";
  tailnetHost = host: "${host}.${tailnetDomain}";
  lemonadePort = 13305;
  lemonadeModels = {
    "Qwen4-35B-A3B-Gufo" = {
      displayName = "Qwen 4 35B A3B (Gufo)";
      contextSize = 262144;
      recipeKey = "user.Qwen4-35B-A3B-Gufo";
    };
    "Qwen3.8-Flash-Next-Strata" = {
      displayName = "Qwen 3.8 Flash Next (Strata)";
      contextSize = 65536;
      recipeKey = "user.Qwen3.8-Flash-Next-Strata";
    };
    "Qwen3.8-27B-DFlash-GGUF" = {
      displayName = "Qwen 3.8 27B DFlash (Lemonade)";
      contextSize = 262144;
      recipeKey = "user.Qwen3.8-27B-DFlash-GGUF";
    };
    "Muse-Glimmer-30B-GGUF" = {
      displayName = "Muse Glimmer 30B (Lemonade)";
      contextSize = 131072;
      recipeKey = "builtin.Muse-Glimmer-30B-GGUF";
    };
  };
in {
  flake.lib = {
    inherit tailnetDomain tailnetHost;
    t3MetricsAddress = "100.108.7.110";
    t3MetricsUrl = "http://${self.lib.t3MetricsAddress}:4318/v1/metrics";

    lemonade = {
      port = lemonadePort;
      baseUrl = "http://${tailnetHost "lavaridge"}:${toString lemonadePort}/api/v1";
      defaultModel = "Qwen4-35B-A3B-Gufo";
      models = lemonadeModels;
    };

    # Hash a single repository file into the Nix store so unrelated repo edits
    # do not invalidate host derivations.
    repoFile = path:
      builtins.path {
        path = self + "/${path}";
        name = baseNameOf path;
      };

    # Output paths for CI build planning in a single pure evaluation.
    ciTargets = {
      nixos = lib.mapAttrs (_: cfg: cfg.config.system.build.toplevel.outPath) (self.nixosConfigurations or {});
      darwin = lib.mapAttrs (_: cfg: cfg.config.system.build.toplevel.outPath) (self.darwinConfigurations or {});
      system-manager = lib.mapAttrs (_: cfg: cfg.outPath) (self.systemConfigs or {});
      devshell = {
        devshell = self.devShells.x86_64-linux.default.outPath;
      };
    };
  };
}
