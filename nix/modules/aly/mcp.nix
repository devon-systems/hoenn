{inputs, ...}: {
  flake.homeModules.aly = {
    config,
    lib,
    pkgs,
    self,
    ...
  }: {
    sops.secrets.github-mcp = {
      key = "token";
      sopsFile = self.lib.repoFile "secrets/github-mcp.yaml";
    };

    programs.mcp = {
      enable = true;

      servers = {
        fastmail.url = "https://api.fastmail.com/mcp";
        github.command = toString (pkgs.writeShellScript "github-mcp-stdio" ''
          set -eu
          GITHUB_PERSONAL_ACCESS_TOKEN=$(<${lib.escapeShellArg config.sops.secrets.github-mcp.path})
          export GITHUB_PERSONAL_ACCESS_TOKEN
          exec ${lib.getExe pkgs.github-mcp-server} stdio
        '');
        linear.url = "https://mcp.linear.app/mcp";
        nixos.command = lib.getExe pkgs.mcp-nixos;
        tangled.command = lib.getExe inputs.dvnpkgs.packages.${pkgs.stdenv.hostPlatform.system}.tgmcp;
        todoist.url = "https://ai.todoist.net/mcp";
      };
    };
  };
}
