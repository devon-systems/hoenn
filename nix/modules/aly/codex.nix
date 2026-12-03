_: {
  flake.homeModules.aly = {
    programs.bun.packages = ["@openai/codex@latest"];

    programs.codex = {
      enable = true;
      enableMcpIntegration = true;
      mutableSettings = true;
      package = null;

      settings = {
        approval_policy = "never";
        default_permissions = ":danger-full-access";
        features.code_mode = true;
        # Avoid blocking startup on desktop keyring access in SSH sessions.
        mcp_oauth_credentials_store = "file";
      };
    };
  };
}
