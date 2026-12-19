{self, ...}: {
  flake.darwinModules.mas = {
    key = "hoenn.darwinModules.mas";
    imports = [self.darwinModules.homebrew];
    homebrew.brews = ["mas"];
  };
}
