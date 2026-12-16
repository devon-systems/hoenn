{inputs, ...}: {
  flake.homeModules.albedo = {
    config,
    lib,
    pkgs,
    ...
  }: let
    lavaridgeUrl = "http://lavaridge.narwhal-snapper.ts.net:13305/api/v1";
    albedoHome = "${config.home.homeDirectory}/.albedo";
    nativeActivation =
      if pkgs.stdenv.hostPlatform.isLinux
      then "reloadSystemd"
      else "setupLaunchAgents";
    lavaridgeAccount = builtins.toJSON {
      _albedo_account_id = "lavaridge";
      type = "key";
      # Lemonade over Tailscale takes no key; Albedo's openai extension requires a non-empty one.
      apiKey = "unused";
      endpoint = lavaridgeUrl;
      label = "Lavaridge";
    };
  in {
    imports = [inputs.albedo.homeModules.default];

    programs.albedo.enable = true;

    # Keep the placeholder key in creds.json instead of an env: account — Albedo's
    # service verifier rejects extra unit Environment= keys, and launchd/existing
    # systemd user sessions don't inherit shell sessionVariables.
    home.activation.albedoLavaridgeAccount = lib.hm.dag.entryBetween [nativeActivation] ["albedoHome"] ''
      creds=${lib.escapeShellArg "${albedoHome}/creds.json"}
      tmp="$creds.nix-lavaridge"
      if [ -f "$creds" ]; then
        src="$creds"
      else
        src=/dev/null
      fi
      if ${pkgs.jq}/bin/jq -n \
        --argjson account ${lib.escapeShellArg lavaridgeAccount} \
        --slurpfile doc "$src" '
        ($doc[0] // {})
        | .accounts = (.accounts // {})
        | .accounts.openai = (
            (.accounts.openai // [])
            | (if type == "array" then . else [.] end)
            | map(select((._albedo_account_id // "") != "lavaridge"))
            + [$account]
            | if length == 1 then .[0] else . end
          )
      ' > "$tmp"; then
        chmod 600 "$tmp"
        mv "$tmp" "$creds"
      else
        rm -f "$tmp"
      fi
    '';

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
          accountId = "lavaridge";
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
