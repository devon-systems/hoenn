_: {
  flake.homeModules.bun = {
    config,
    lib,
    pkgs,
    ...
  }: let
    bun = config.programs.bun;
  in {
    key = "hoenn.homeModules.bun";

    options.programs.bun.packages = lib.mkOption {
      type = lib.types.listOf lib.types.nonEmptyStr;
      default = [];
      example = ["prettier@latest"];
      description = "Package specs to install globally with bun add --trust on each Home Manager activation.";
    };

    config = {
      programs.bun.enable = true;
      home.sessionPath = ["${config.home.homeDirectory}/.bun/bin"];

      home.activation.bunPackages = lib.mkIf (bun.enable && bun.packages != []) (lib.hm.dag.entryAfter ["linkGeneration"] ''
        (
          export PATH=${lib.makeBinPath [pkgs.nodejs]}:"$PATH"
          run ${lib.getExe bun.package} add --global --trust -- ${lib.escapeShellArgs (lib.unique bun.packages)}
        )
      '');
    };
  };
}
