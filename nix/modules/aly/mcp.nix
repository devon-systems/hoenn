{inputs, ...}: {
  flake.homeModules.aly = {
    lib,
    pkgs,
    ...
  }: {
    programs.mcp = {
      enable = true;

      servers = {
        fastmail.url = "https://api.fastmail.com/mcp";
        firecrawl.url = "https://mcp.firecrawl.dev/v2/mcp-oauth";
        linear.url = "https://mcp.linear.app/mcp";
        nixos.command = lib.getExe pkgs.mcp-nixos;
        tangled.command = lib.getExe inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tgmcp;
        todoist.url = "https://ai.todoist.net/mcp";
      };
    };
  };
}
