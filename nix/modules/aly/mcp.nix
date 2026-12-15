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
          secret=${lib.escapeShellArg config.sops.secrets.github-mcp.path}
          attempts=0
          # Home Manager updates MCP configs in linkGeneration before sops-nix
          # finishes decrypting secrets into ~/.config/sops-nix/secrets.
          while [[ ! (-r "$secret" && -s "$secret") && "$attempts" -lt 75 ]]; do
            ${lib.getExe' pkgs.coreutils "sleep"} 0.2
            attempts=$((attempts + 1))
          done
          GITHUB_PERSONAL_ACCESS_TOKEN=$(<"$secret")
          export GITHUB_PERSONAL_ACCESS_TOKEN
          exec ${lib.getExe pkgs.github-mcp-server} stdio
        '');
        linear.url = "https://mcp.linear.app/mcp";
        nixos.command = lib.getExe pkgs.mcp-nixos;
        tangled.command = lib.getExe inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tgmcp;
        todoist.url = "https://ai.todoist.net/mcp";
      };
    };
  };
}
