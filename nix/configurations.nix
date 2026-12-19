{lib, ...}: {
  options.flake.darwinModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = {};
  };

  options.flake.systemModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = {};
  };

  options.flake.systemConfigs = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.package;
    default = {};
  };

  options.flake.darwinConfigurations = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = {};
  };

  # Raw module lists for system-manager hosts so flake checks can inspect
  # evaluated config without triggering makeSystemConfig's returnIfNoAssertions.
  options.hoenn.systemConfigModules = lib.mkOption {
    type = lib.types.lazyAttrsOf (lib.types.listOf lib.types.raw);
    default = {};
    internal = true;
  };
}
