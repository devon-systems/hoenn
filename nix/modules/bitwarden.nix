{self, ...}: {
  flake.darwinModules.bitwarden = {
    imports = [self.darwinModules.mas];
    homebrew.masApps.Bitwarden = 1352778147;
  };
}
