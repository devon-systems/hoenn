_: {
  flake.darwinModules.darwin = let
    cleanupEnv = {
      HOMEBREW_CLEANUP_MAX_AGE_DAYS = "30";
      HOMEBREW_CLEANUP_PERIODIC_FULL_DAYS = "14";
    };
  in {
    environment.variables = cleanupEnv;

    homebrew = {
      enable = true;
      global.autoUpdate = true;

      onActivation = {
        extraEnv = cleanupEnv;
        upgrade = true;
      };
    };
  };
}
