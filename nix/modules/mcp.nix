{inputs, ...}: {
  flake.homeModules.mcp = {
    lib,
    pkgs,
    ...
  }: {
    key = "hoenn.homeModules.mcp";

    programs.mcp = {
      enable = true;

      servers = {
        fastmail.url = "https://api.fastmail.com/mcp";
        firecrawl.url = "https://mcp.firecrawl.dev/v2/mcp-oauth";
        nixos.command = lib.getExe pkgs.mcp-nixos;
        tangled.command = lib.getExe inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tgmcp;
        todoist.url = "https://ai.todoist.net/mcp";
      };
    };
  };
}
