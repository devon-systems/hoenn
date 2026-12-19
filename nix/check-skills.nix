{self, ...}: {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
    skillsSource = lib.fileset.toSource {
      root = ./modules/skills;
      fileset = ./modules/skills;
    };
    algoQaSource = lib.fileset.toSource {
      root = ./modules/skills/algo-qa;
      fileset = lib.fileset.unions [
        ./modules/skills/algo-qa/references/examples.md
        ./modules/skills/algo-qa/scripts/check-lean
      ];
    };
  in {
    checks =
      {
        skill-frontmatter =
          pkgs.runCommand "skill-frontmatter" {
            nativeBuildInputs = [(pkgs.python3.withPackages (python: [python.yamllint]))];
          } ''
            find ${skillsSource} -name SKILL.md -exec python3 ${self.lib.repoFile "scripts/check-skill-frontmatter.py"} {} +
            touch "$out"
          '';
      }
      // lib.optionalAttrs isLinux {
        algo-qa-lean-examples =
          pkgs.runCommand "algo-qa-lean-examples" {
            nativeBuildInputs = [pkgs.lean4 pkgs.python3];
          } ''
            python3 ${algoQaSource}/scripts/check-lean ${algoQaSource}/references/examples.md
            touch "$out"
          '';
      };
  };
}
