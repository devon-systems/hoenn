{
  inputs,
  self,
  ...
}: {
  flake.homeModules.antigravityCli = {pkgs, ...}: {
    imports = [self.homeModules.mcp];

    programs.antigravity-cli = {
      enable = true;
      enableMcpIntegration = true;
      mutableSettings = true;
      package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;

      settings = {
        toolPermission = "always-proceed";
      };
    };
  };
}
