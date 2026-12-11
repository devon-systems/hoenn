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
  in {
    checks.skill-frontmatter =
      pkgs.runCommand "skill-frontmatter" {
        nativeBuildInputs = [(pkgs.python3.withPackages (python: [python.yamllint]))];
      } ''
        find ${skillsSource} -name SKILL.md -exec python3 ${self.lib.repoFile "scripts/check-skill-frontmatter.py"} {} +
        touch "$out"
      '';
  };
}
