{lib, ...}: let
  isSkill = name: type: type == "directory" && builtins.pathExists (./. + "/${name}/SKILL.md");
  directories = lib.filterAttrs isSkill (builtins.readDir ./.);
  skills = lib.mapAttrs (name: _: builtins.path {path = ./. + "/${name}";}) directories;
in {
  flake.homeModules.skills = {
    home.file =
      lib.mapAttrs' (name: source:
        lib.nameValuePair ".agents/skills/${name}" {inherit source;})
      skills;

    programs = {
      antigravity-cli = {inherit skills;};
      claude-code = {inherit skills;};
      codex = {inherit skills;};
      opencode = {inherit skills;};
    };
  };
}
