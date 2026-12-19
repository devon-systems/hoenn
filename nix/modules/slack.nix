{self, ...}: {
  flake = {
    homeModules.slack = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) pkgs.slack;
    };

    darwinModules.slack = {
      imports = [self.darwinModules.homebrew];
      homebrew.casks = ["slack"];
    };
  };
}
