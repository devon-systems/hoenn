{self, ...}: {
  flake.homeModules.opencode = {config, ...}: {
    imports = [
      self.homeModules.bun
      self.homeModules.mcp
      self.homeModules.sops
    ];

    programs.bun.packages = ["@opencode/cli@latest"];

    sops.secrets.openwebui = {
      key = "api_key";
      sopsFile = self.lib.repoFile "secrets/openwebui.yaml";
    };

    programs.opencode = {
      enable = true;
      enableMcpIntegration = true;
      package = null;

      settings.providers.kanto = {
        name = "Kanto";
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = "https://openwebui.narwhal-snapper.ts.net/api";
          apiKey = "{file:${config.sops.secrets.openwebui.path}}";
        };

        models = {
          "Qwen3.8-Flash-Next-Halogen" = {
            name = "Qwen 3.8 Flash Next (Halogen)";
            limit.context = 262144;
          };
          "Qwen3.8-27B-DFlash-GGUF" = {
            name = "Qwen 3.8 27B DFlash (Lemonade)";
            limit.context = 65536;
          };
          "Qwen3.6-35B-A3B-MTP-GGUF" = {
            name = "Qwen 3.6 35B A3B MTP (Lemonade)";
            limit.context = 65536;
          };
          "Muse-Glimmer-30B-GGUF" = {
            name = "Muse Glimmer 30B (Lemonade)";
            limit.context = 65536;
          };
        };
      };

      settings.providers.lavaridge = {
        name = "Lavaridge";
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = "http://lavaridge.narwhal-snapper.ts.net:13305/api/v1";
          # Lemonade over Tailscale takes no key; the provider still sends one.
          apiKey = "unused";
        };
        models = {
          "Qwen4-35B-A3B-Gufo" = {
            name = "Qwen 4 35B A3B (Gufo)";
            limit.context = 262144;
          };
          "Qwen3.8-Flash-Next-Strata" = {
            name = "Qwen 3.8 Flash Next (Strata)";
            limit.context = 65536;
          };
          "Qwen3.8-27B-DFlash-GGUF" = {
            name = "Qwen 3.8 27B DFlash (Lemonade)";
            limit.context = 262144;
          };
          "Muse-Glimmer-30B-GGUF" = {
            name = "Muse Glimmer 30B (Lemonade)";
            limit.context = 131072;
          };
        };
      };
    };
  };
}
