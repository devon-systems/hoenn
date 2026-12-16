_: let
  skillSource = import ../_lib.nix ./.;
in {
  flake.homeModules.aly = {
    home.file.".agents/skills/frontend-design".source = skillSource;
    programs.antigravity-cli.skills."frontend-design" = skillSource;
    programs.codex.skills."frontend-design" = skillSource;
    programs.opencode.skills."frontend-design" = skillSource;
    programs.claude-code.skills."frontend-design" = skillSource;
  };
}
