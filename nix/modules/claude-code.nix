{self, ...}: {
  flake.homeModules.claudeCode = {
    imports = [
      self.homeModules.bun
      self.homeModules.mcp
    ];

    programs.bun.packages = ["@anthropic-ai/claude-code@latest"];

    programs.claude-code = {
      enable = true;
      enableMcpIntegration = true;
      mutableSettings = true;
      package = null;

      settings = {
        attribution = {
          commit = "";
          pr = "";
          sessionUrl = false;
        };

        permissions.defaultMode = "bypassPermissions";
        sandbox.enabled = false;
      };
    };
  };
}
