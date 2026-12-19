{self, ...}: {
  flake.darwinModules.mCli = {
    imports = [self.darwinModules.homebrew];
    homebrew.brews = ["m-cli"];
  };
}
