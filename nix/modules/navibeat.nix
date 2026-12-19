{self, ...}: {
  flake.darwinModules.navibeat = {
    imports = [self.darwinModules.mas];
    homebrew.masApps.NaviBeat = 6763518834;
  };
}
