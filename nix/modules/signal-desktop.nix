{
  flake = {
    homeModules.signalDesktop = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) pkgs.signal-desktop;
    };

    darwinModules.signalDesktop = {
      homebrew.casks = ["signal"];
    };
  };
}
