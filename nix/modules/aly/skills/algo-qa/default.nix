_: let
  skillSource = import ../_lib.nix ./.;
in {
  flake.homeModules.aly = {
    home.file.".agents/skills/algo-qa".source = skillSource;
    programs.antigravity-cli.skills."algo-qa" = skillSource;
    programs.codex.skills."algo-qa" = skillSource;
    programs.opencode.skills."algo-qa" = skillSource;
    programs.claude-code.skills."algo-qa" = skillSource;
  };
}
