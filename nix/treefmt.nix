_: {
  perSystem = {
    lib,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
  in {
    treefmt.config = {
      programs = {
        actionlint.enable = isLinux;
        alejandra.enable = true;
        deadnix.enable = true;
        opa.enable = isLinux;
        prettier.enable = true;
        ruff-check.enable = true;
        ruff-format.enable = true;
        shellcheck.enable = true;
        shfmt = {
          enable = true;
          indent_size = 2;
          simplify = true;
        };
        statix.enable = true;
        yamllint = {
          enable = true;
          settings.rules = {
            anchors = {forbid-undeclared-aliases = true;};
            key-duplicates = "enable";
          };
        };
        terraform.enable = true;
      };

      settings.excludes = [
        "k8s/charts/*/templates/**"
        "secrets/**"
        "k8s/flux-system/gotk-components.yaml"
        "**/facter.json"
      ];
    };
  };
}
