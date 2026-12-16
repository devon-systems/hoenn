_: let
  skillSource = import ../_lib.nix ./.;
in {
  flake.homeModules.aly = {
    home.file.".agents/skills/code-simplifier".source = skillSource;
    programs.antigravity-cli.skills."code-simplifier" = skillSource;
    programs.codex.skills."code-simplifier" = skillSource;
    programs.opencode.skills."code-simplifier" = skillSource;
    programs.claude-code.skills."code-simplifier" = skillSource;
  };
}
