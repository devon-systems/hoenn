{
  lib,
  self,
  ...
}: {
  flake.homeModules.opencodeBase = {
    key = "hoenn.homeModules.opencodeBase";
    imports = [
      self.homeModules.bun
      self.homeModules.mcp
      self.homeModules.sops
    ];

    programs.bun.packages = ["@opencode/cli@latest"];

    programs.opencode = {
      enable = true;
      enableMcpIntegration = true;
      package = null;

      settings.providers.mossdeep = let
        inherit (import ../hosts/darwin/mossdeep/_llama-api.nix) servedModelName contextSize port;
      in {
        name = "Mossdeep";
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = "http://${self.lib.tailnetHost "mossdeep"}:${toString port}/v1";
          apiKey = "unused";
        };
        models.${servedModelName} = {
          name = "${servedModelName} (mossdeep)";
          limit.context = contextSize;
          capabilities = {
            tools = true;
            input = ["text" "image" "pdf"];
            output = ["text"];
            reasoning = {
              supported = true;
              toggle = true;
              effort = ["none" "low" "high" "xhigh"];
            };
          };
        };
      };

      settings.providers.lavaridge = {
        name = "Lavaridge";
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = self.lib.lemonade.baseUrl;
          # Lemonade over Tailscale takes no key; the provider still sends one.
          apiKey = "unused";
        };
        models =
          lib.mapAttrs (_: model: {
            name = model.displayName;
            limit.context = model.contextSize;
          })
          self.lib.lemonade.models;
      };
    };
  };

  flake.homeModules.opencode = {config, ...}: {
    key = "hoenn.homeModules.opencode";
    imports = [self.homeModules.opencodeBase];

    sops.secrets.openwebui = {
      key = "api_key";
      sopsFile = self.lib.repoFile "secrets/openwebui.yaml";
    };

    programs.opencode.settings.providers.kanto = {
      name = "Kanto";
      package = "@opencode/ai/providers/openai-compatible";
      settings = {
        baseURL = "https://${self.lib.tailnetHost "openwebui"}/api";
        apiKey = "{file:${config.sops.secrets.openwebui.path}}";
      };

      models = {
        "Mistral-5-Nano-Gufo" = {
          name = "Mistral 5 Nano (Gufo)";
          limit.context = 262144;
          capabilities = {
            tools = true;
            input = ["text" "image"];
            output = ["text"];
            reasoning = {
              supported = true;
              toggle = true;
              effort = ["low" "high" "max"];
            };
          };
        };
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
  };
}
