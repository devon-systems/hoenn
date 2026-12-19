{
  inputs,
  self,
  ...
}: {
  flake.homeModules.albedo = let
    lavaridgeUrl = "http://lavaridge.narwhal-snapper.ts.net:13305/api/v1";
  in {
    imports = [
      inputs.albedo.homeModules.default
      self.homeModules.mcp
    ];

    programs.albedo.enable = true;

    services.albedo = {
      enable = true;
      enableMcpIntegration = true;
      web.enable = true;

      settings = {
        # Serves Qwen4-35B-A3B-Gufo by default; /model discovers Qwen3.8-Flash-Next-Strata
        # and the other Lemonade models from /api/v1/models automatically.
        config.providers.lavaridge = {
          extension = "openai";
          baseUrl = lavaridgeUrl;
          # Clear any stale pin from the old creds.json activation workaround.
          accountId = null;
          model = "Qwen4-35B-A3B-Gufo";
          protocol = "chat_completions";
        };

        extensions.mcp.servers.t3code = {
          type = "http";
          url = "https://prod-ae9e9b0aa849cd2b.t3coderelay.com/mcp";
        };
      };
    };
  };
}
