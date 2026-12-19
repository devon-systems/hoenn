{self, ...}: {
  flake.darwinModules.podman = {
    imports = [self.darwinModules.homebrew];
    homebrew.brews = ["podman"];
  };
}
