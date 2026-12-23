{inputs, ...}: {
  perSystem = {
    lib,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
  in {
    treefmt.config = {
      settings.formatter = {
        ruff-check.options = ["--config" "${inputs.dvnpkgs.lib.hygiene.ruffConfig}"];
        ruff-format.options = ["--config" "${inputs.dvnpkgs.lib.hygiene.ruffConfig}"];
      };
      programs = {
        actionlint.enable = true;
        alejandra.enable = true;
        deadnix.enable = true;
        opa.enable = isLinux;
        prettier = {
          enable = true;
          settings.overrides = [
            {
              files = ["*.md" "*.mdx"];
              options = {
                printWidth = 1000;
                proseWrap = "never";
              };
            }
          ];
        };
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
