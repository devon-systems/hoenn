_: {
  flake.homeModules.herdr = {
    programs.herdr = {
      enable = true;
      mutableSettings = true;

      settings = {
        onboarding = false;
      };
    };
  };
}
