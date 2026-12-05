{inputs, ...}: {
  flake.homeModules.aly = {
    lib,
    pkgs,
    ...
  }: {
    imports = [inputs.albedo.homeModules.default];

    programs.albedo.enable = true;

    # Lemonade over Tailscale takes no key; Albedo's openai extension requires a
    # non-empty key, and an env: account avoids credential migration on rebuilds.
    # Keep it out of albedo's unit Environment= (albedo rejects extra unit keys).
    home.sessionVariables.LAVARIDGE_API_KEY = "unused";
    systemd.user.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      LAVARIDGE_API_KEY = "unused";
    };

    services.albedo = {
      enable = true;
      enableMcpIntegration = true;
      web.enable = true;

      # Serves Qwen4-35B-A3B-Gufo by default; /model discovers Qwen3.8-Flash-Next-Strata
      # and the other Lemonade models from /api/v1/models automatically.
      settings.config.providers.lavaridge = {
        extension = "openai";
        baseUrl = "http://lavaridge.narwhal-snapper.ts.net:13305/api/v1";
        accountId = "env:LAVARIDGE_API_KEY";
        model = "Qwen4-35B-A3B-Gufo";
        protocol = "chat_completions";
      };
    };
  };
}
