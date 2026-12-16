_: let
  skillSource = import ../_lib.nix ./.;
in {
  flake.homeModules.aly = {
    home.file.".agents/skills/audit-agent-text".source = skillSource;
    programs.antigravity-cli.skills."audit-agent-text" = skillSource;
    programs.codex.skills."audit-agent-text" = skillSource;
    programs.opencode.skills."audit-agent-text" = skillSource;
    programs.claude-code.skills."audit-agent-text" = skillSource;
  };
}
