{self, ...}: {
  flake = {
    homeModules.chatgpt = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) pkgs.chatgpt;
    };

    darwinModules.chatgpt = {
      imports = [self.darwinModules.homebrew];
      homebrew.casks = ["chatgpt"];
    };
  };
}
