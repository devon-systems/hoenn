_: {
  flake = {
    homeModules.desktop = {
      config,
      lib,
      pkgs,
      ...
    }: let
      appImageArch = {
        aarch64-linux = "arm64";
        x86_64-linux = "x86_64";
      };
      inherit (pkgs.stdenv.hostPlatform) system;
    in {
      programs.appherder = lib.mkIf (builtins.hasAttr system appImageArch) {
        enable = true;

        apps.t3_code_beta = {
          source = {
            type = "github";
            owner = "pingdotgg";
            repo = "t3code";
            tag = "latest";
            pattern = "T3-Code-${appImageArch.${system}}.AppImage";
          };

          env.T3CODE_HOME = "${config.home.homeDirectory}/.t3-desktop";
        };
      };
    };
    darwinModules.desktop = {
      homebrew.casks = ["t3-code"];
    };
  };
}
