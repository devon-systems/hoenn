{inputs, ...}: {
  flake.homeModules.cargo = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cargo = config.programs.cargo;
    mbx = inputs.mbx.packages.${pkgs.stdenv.hostPlatform.system}.mbx;
    shim = "${mbx}/libexec/mbx";
    configDir =
      if pkgs.stdenv.hostPlatform.isDarwin
      then "Library/Application Support"
      else config.xdg.configHome;
    cargoHome = config.home.sessionVariables.CARGO_HOME or "${config.home.homeDirectory}/.cargo";
    installRoot = config.home.sessionVariables.CARGO_INSTALL_ROOT or (cargo.settings.install.root or cargoHome);
  in {
    key = "hoenn.homeModules.cargo";

    options.programs.cargo.packages = lib.mkOption {
      type = lib.types.listOf lib.types.nonEmptyStr;
      default = [];
      example = ["cargo-edit"];
      description = "Binary crates to install with cargo install on each Home Manager activation. Use a crate name for the latest release or crate@version to pin it.";
    };

    config = {
      programs.cargo.enable = true;

      home = lib.mkIf cargo.enable {
        packages = [mbx];
        sessionPath = [shim] ++ lib.optional (cargo.packages != [] && lib.hasPrefix "/" installRoot) "${installRoot}/bin";

        # Match mbx setup even when the editor doesn't inherit the shell's PATH.
        file."${configDir}/rust-analyzer/rust-analyzer.toml".source =
          (pkgs.formats.toml {}).generate "rust-analyzer.toml" {
            check.overrideCommand = [
              "${shim}/cargo"
              "check"
              "--workspace"
              "--all-targets"
              "--target-dir"
              "target/rust-analyzer"
              "--message-format=json"
            ];
          };

        activation.cargoPackages = lib.mkIf (cargo.packages != []) (lib.hm.dag.entryAfter ["linkGeneration"] ''
          (
            export CARGO_HOME=${lib.escapeShellArg cargoHome}
            ${lib.optionalString (config.home.sessionVariables ? CARGO_INSTALL_ROOT) "export CARGO_INSTALL_ROOT=${lib.escapeShellArg installRoot}"}
            export PATH=${lib.makeBinPath [pkgs.rustc pkgs.stdenv.cc]}:"$PATH"
            run ${lib.getExe (lib.defaultTo pkgs.cargo cargo.package)} install -- ${lib.escapeShellArgs (lib.unique cargo.packages)}
          )
        '');
      };
    };
  };
}
