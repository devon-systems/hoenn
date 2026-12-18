{
  flake = {
    homeModules.chatgpt = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) pkgs.chatgpt;
    };

    darwinModules.chatgpt = {
      homebrew.casks = ["chatgpt"];
    };
  };
}
