{self, ...}: {
  flake = {
    homeModules.signalDesktop = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) pkgs.signal-desktop;
    };

    darwinModules.signalDesktop = {
      imports = [self.darwinModules.homebrew];
      homebrew.casks = ["signal"];
    };
  };
}
