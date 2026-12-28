{self, ...}: {
  flake.darwinModules.bitwarden = {
    imports = [self.darwinModules.homebrew];
    homebrew.casks = ["bitwarden"];
  };
}
