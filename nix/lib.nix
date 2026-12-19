{
  lib,
  self,
  ...
}: {
  flake.lib = {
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
