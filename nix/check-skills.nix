_: {
  perSystem = {pkgs, ...}: {
    checks.skill-frontmatter =
      pkgs.runCommand "skill-frontmatter" {
        nativeBuildInputs = [(pkgs.python3.withPackages (python: [python.yamllint]))];
      } ''
        find ${./modules/aly/skills} -name SKILL.md -exec python3 ${../scripts/check-skill-frontmatter.py} {} +
        touch "$out"
      '';
  };
}
