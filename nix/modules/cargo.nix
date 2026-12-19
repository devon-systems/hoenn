_: {
  flake.homeModules.cargo = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cargo = config.programs.cargo;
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

      home = lib.mkIf (cargo.enable && cargo.packages != []) {
        sessionPath = lib.optional (lib.hasPrefix "/" installRoot) "${installRoot}/bin";

        activation.cargoPackages = lib.hm.dag.entryAfter ["linkGeneration"] ''
          (
            export CARGO_HOME=${lib.escapeShellArg cargoHome}
            ${lib.optionalString (config.home.sessionVariables ? CARGO_INSTALL_ROOT) "export CARGO_INSTALL_ROOT=${lib.escapeShellArg installRoot}"}
            export PATH=${lib.makeBinPath [pkgs.rustc pkgs.stdenv.cc]}:"$PATH"
            run ${lib.getExe (lib.defaultTo pkgs.cargo cargo.package)} install -- ${lib.escapeShellArgs (lib.unique cargo.packages)}
          )
        '';
      };
    };
  };
}
