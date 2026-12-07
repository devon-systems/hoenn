_: let
  skillSource = import ../_lib.nix ./.;
in {
  flake.homeModules.aly = {
    home.file.".agents/skills/algo-qa".source = skillSource;
    home.file.".gemini/config/skills/algo-qa".source = skillSource;
    programs.codex.skills."algo-qa" = skillSource;
    programs.opencode.skills."algo-qa" = skillSource;
    programs.crush.skills."algo-qa" = skillSource;
    programs.claude-code.skills."algo-qa" = skillSource;
  };
}
