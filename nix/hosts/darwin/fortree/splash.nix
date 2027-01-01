_: {
  flake.darwinModules.fortree = {
    lib,
    pkgs,
    ...
  }: let
    servedModelName = "Qwen4-35B-A3B";
    contextSize = 131072;
    port = 8080;

    splash = pkgs.callPackage ../_splash.nix {};

    targetRepo = "unsloth/Qwen4-35B-A3B-GGUF";
    targetRevision = "3260a77d6f04ad2a5b227b1915b6a1d148140fad";
    quant = "UD-Q4_K_M";
    targetSlug = lib.replaceStrings ["/"] ["--"] targetRepo;

    draftRepo = "incoai/Qwen4-35B-A3B-DFlash2";
    draftRevision = "c57d1bbcaafd9d1f76926faeec721d46328d4272";
    draftSlug = lib.replaceStrings ["/"] ["--"] draftRepo;

    host = "127.0.0.1";
  in {
    home-manager.users.aly = {config, ...}: let
      homeDir = config.home.homeDirectory;
      hfCacheDir = "${homeDir}/Library/Caches/llama.cpp/hf";
      kvCacheDir = "${homeDir}/Library/Caches/splash/kv-cache";

      targetSnapshot = "${hfCacheDir}/models--${targetSlug}/snapshots/${targetRevision}";
      model = "${quant}/Qwen4-35B-A3B-${quant}-00001-of-00002.gguf";
      projector = "mmproj-F16.gguf";
      targetFiles = [
        model
        "${quant}/Qwen4-35B-A3B-${quant}-00002-of-00002.gguf"
        projector
      ];

      draftSnapshot = "${hfCacheDir}/models--${draftSlug}/snapshots/${draftRevision}";
      draftFiles = [
        "config.json"
        "model.safetensors"
      ];

      downloadScript = pkgs.writeShellApplication {
        name = "splash-qwen4-download";
        runtimeInputs = [pkgs.huggingface-cli];
        text = ''
          ensure_snapshot() {
            local repo="$1"
            local revision="$2"
            local snapshot="$3"
            shift 3
            for file in "$@"; do
              if [ ! -f "$snapshot/$file" ]; then
                hf download "$repo" "$@" \
                  --revision "$revision" \
                  --cache-dir ${lib.escapeShellArg hfCacheDir}
                return
              fi
            done
          }

          ensure_snapshot \
            ${lib.escapeShellArg targetRepo} \
            ${lib.escapeShellArg targetRevision} \
            ${lib.escapeShellArg targetSnapshot} \
            ${lib.escapeShellArgs targetFiles}

          ensure_snapshot \
            ${lib.escapeShellArg draftRepo} \
            ${lib.escapeShellArg draftRevision} \
            ${lib.escapeShellArg draftSnapshot} \
            ${lib.escapeShellArgs draftFiles}
        '';
      };

      # Keep room for desktop apps on the 48 GiB M5 Pro. Splash streams
      # the PLE table and releases wired memory after ten minutes idle.
      serveScript = pkgs.writeShellApplication {
        name = "splash-qwen4-serve";
        runtimeInputs = [
          downloadScript
          splash
          pkgs.coreutils
        ];
        text = ''
          mkdir -p ${lib.escapeShellArg kvCacheDir}
          splash-qwen4-download
          exec splash serve \
            --model local/${servedModelName} \
            --served-model-name ${lib.escapeShellArg servedModelName} \
            --announce-served-name \
            --model-dir ${lib.escapeShellArg "${targetSnapshot}/${model}"} \
            --mmproj ${lib.escapeShellArg "${targetSnapshot}/${projector}"} \
            --draft-model ${lib.escapeShellArg draftSnapshot} \
            --offline \
            --host ${lib.escapeShellArg host} \
            --port ${toString port} \
            --no-webui \
            --max-memory 28G \
            --max-context ${toString contextSize} \
            --idle-release 10m \
            --persistent-cache \
            --cache-dir ${lib.escapeShellArg kvCacheDir} \
            "$@"
        '';
      };
    in {
      home.packages = [
        splash
        downloadScript
        serveScript
      ];

      launchd.agents.splash-server = {
        enable = true;

        config = {
          ProgramArguments = [(lib.getExe serveScript)];
          KeepAlive = true;
          RunAtLoad = true;
          ProcessType = "Interactive";
          ThrottleInterval = 15;
          StandardOutPath = "${homeDir}/Library/Logs/splash-server.log";
          StandardErrorPath = "${homeDir}/Library/Logs/splash-server.log";
        };
      };

      programs.opencode.settings.providers.fortree = {
        name = "fortree";
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = "http://${host}:${toString port}/v1";
          # Local Splash takes no key; the provider still sends one.
          apiKey = "unused";
        };
        models.${servedModelName} = {
          name = "${servedModelName} (fortree)";
          limit.context = contextSize;
        };
      };
    };
  };
}
