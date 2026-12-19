{
  inputs,
  self,
  ...
}: {
  flake.homeModules.petal = {
    imports = [
      inputs.petal.homeManagerModules.default
      self.homeModules.mcp
    ];

    programs.petal = {
      enable = true;
      enableMcpIntegration = true;

      settings = {
        transparent_background = true;

        history.embeddings = {
          provider = "ollama";
          base_url = "http://lavaridge:11434";
          model = "embeddinggemma-2";
        };
      };
    };
  };
}
