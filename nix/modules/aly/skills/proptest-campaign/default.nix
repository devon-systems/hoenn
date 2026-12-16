_: let
  skillSource = import ../_lib.nix ./.;
in {
  flake.homeModules.aly = {
    home.file.".agents/skills/proptest-campaign".source = skillSource;
    programs.antigravity-cli.skills."proptest-campaign" = skillSource;
    programs.codex.skills."proptest-campaign" = skillSource;
    programs.opencode.skills."proptest-campaign" = skillSource;
    programs.claude-code.skills."proptest-campaign" = skillSource;
  };
}
