{self, ...}: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: let
    skillsSource = lib.fileset.toSource {
      root = ./modules/aly/skills;
      fileset = ./modules/aly/skills;
    };
    algoQaSource = lib.fileset.toSource {
      root = ./modules/aly/skills/algo-qa;
      fileset = lib.fileset.unions [
        ./modules/aly/skills/algo-qa/references/examples.md
        ./modules/aly/skills/algo-qa/scripts/check-lean
      ];
    };
  in {
    checks.skill-frontmatter =
      pkgs.runCommand "skill-frontmatter" {
        nativeBuildInputs = [(pkgs.python3.withPackages (python: [python.yamllint]))];
      } ''
        find ${skillsSource} -name SKILL.md -exec python3 ${self.lib.repoFile "scripts/check-skill-frontmatter.py"} {} +
        touch "$out"
      '';

    checks.algo-qa-lean-examples =
      pkgs.runCommand "algo-qa-lean-examples" {
        nativeBuildInputs = [pkgs.lean4 pkgs.python3];
      } ''
        python3 ${algoQaSource}/scripts/check-lean ${algoQaSource}/references/examples.md
        touch "$out"
      '';
  };
}
