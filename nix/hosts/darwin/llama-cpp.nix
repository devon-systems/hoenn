_: {
  flake.darwinModules.llamaCpp = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (config.networking) hostName;
    repo = "unsloth/Qwen4-35B-A3B-GGUF";
    revision = "3260a77d6f04ad2a5b227b1915b6a1d148140fad";
    quant = "UD-IQ2_S";
    servedModelName = "Qwen4-35B-A3B";
    host = "127.0.0.1";
    port = 8080;
    contextSize = 131072;
    repoSlug = lib.replaceStrings ["/"] ["--"] repo;
  in {
    home-manager.users.aly = {config, ...}: let
      homeDir = config.home.homeDirectory;
      cacheDir = "${homeDir}/Library/Caches/llama.cpp/hf";
      modelDir = "${cacheDir}/models--${repoSlug}/snapshots/${revision}/${quant}";
      modelPart1 = "${modelDir}/Qwen4-35B-A3B-${quant}-00001-of-00002.gguf";
      modelPart2 = "${modelDir}/Qwen4-35B-A3B-${quant}-00002-of-00002.gguf";

      downloadScript = pkgs.writeShellApplication {
        name = "llama-qwen4-download";
        runtimeInputs = [pkgs.huggingface-cli];
        text = ''
          if [ -f ${lib.escapeShellArg modelPart1} ] && [ -f ${lib.escapeShellArg modelPart2} ]; then
            exit 0
          fi

          mkdir -p ${lib.escapeShellArg cacheDir}
          exec hf download ${lib.escapeShellArg repo} \
            --revision ${lib.escapeShellArg revision} \
            --include ${lib.escapeShellArg "${quant}/*"} \
            --cache-dir ${lib.escapeShellArg cacheDir}
        '';
      };

      # Tuned for Fortree's 24 GiB M5 Pro with desktop apps open:
      # - UD-IQ2_S active weights + built-in MTP head: ~13.1 GiB (mmap)
      # - 128K q4_0 KV cache (10 QSA layers): ~1.0 GiB
      # - Prompt/GDN checkpoint cache capped at 2 GiB (default is 8 GiB)
      # - 10.7 GiB PLE n-gram shard streams lazily from SSD on CPU
      # Router mode keeps 0 GiB loaded at login, loads on first request, and
      # sleeps/unloads completely after 10 minutes idle.
      modelsPreset = pkgs.writeText "${hostName}-llama-models.ini" ''
        version = 1

        [${servedModelName}]
        model = ${modelPart1}
        load-on-startup = false
        sleep-idle-seconds = 600

        ; Metal offload + lazy SSD streaming for the 20B PLE n-gram table
        n-gpu-layers = all
        fit = off
        load-mode = mmap
        lazy-mode = on
        override-tensor = per_layer_token_embd=CPU
        no-mmproj = true

        ; 128K context with 4-bit KV and bounded agentic checkpoint cache
        flash-attn = on
        cache-type-k = q4_0
        cache-type-v = q4_0
        ctx-size = ${toString contextSize}
        cache-ram = 2048
        parallel = 1
        batch-size = 1024
        ubatch-size = 256

        ; Built-in MTP speculative decoding + Qwen4 chat/thinking template
        spec-type = draft-mtp
        spec-draft-n-max = 3
        jinja = true
        reasoning-format = deepseek
      '';

      serveScript = pkgs.writeShellApplication {
        name = "llama-qwen4-serve";
        runtimeInputs = [downloadScript pkgs.llama-cpp];
        text = ''
          llama-qwen4-download
          exec llama-server \
            --host ${lib.escapeShellArg host} \
            --port ${toString port} \
            --models-preset ${lib.escapeShellArg modelsPreset} \
            --models-max 1 \
            "$@"
        '';
      };
    in {
      home.packages = [
        pkgs.llama-cpp
        downloadScript
        serveScript
      ];

      launchd.agents.llama-server = {
        enable = true;

        config = {
          ProgramArguments = [(lib.getExe serveScript)];
          KeepAlive = true;
          RunAtLoad = true;
          ProcessType = "Interactive";
          ThrottleInterval = 15;
          StandardOutPath = "${homeDir}/Library/Logs/llama-server.log";
          StandardErrorPath = "${homeDir}/Library/Logs/llama-server.log";
        };
      };

      programs.opencode.settings.providers.${hostName} = {
        name = hostName;
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = "http://${host}:${toString port}/v1";
          # Local llama-server takes no key; the provider still sends one.
          apiKey = "unused";
        };
        models.${servedModelName} = {
          name = "${servedModelName} (${hostName})";
          limit.context = contextSize;
        };
      };
    };
  };
}
