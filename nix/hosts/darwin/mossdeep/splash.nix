{self, ...}: {
  flake.darwinModules.mossdeep = {
    lib,
    pkgs,
    ...
  }: let
    inherit (import ./_llama-api.nix) servedModelName contextSize port;

    splash = pkgs.callPackage ./_splash.nix {};

    targetRepo = "unsloth/Qwen4-35B-A3B-GGUF";
    targetRevision = "3260a77d6f04ad2a5b227b1915b6a1d148140fad";
    quant = "UD-IQ2_S";
    targetSlug = lib.replaceStrings ["/"] ["--"] targetRepo;

    draftRepo = "incoai/Qwen4-35B-A3B-DFlash2";
    draftRevision = "c57d1bbcaafd9d1f76926faeec721d46328d4272";
    draftSlug = lib.replaceStrings ["/"] ["--"] draftRepo;

    host = "127.0.0.1";
    tailnetHost = self.lib.tailnetHost "mossdeep";
  in {
    home-manager.users.aly = {config, ...}: let
      homeDir = config.home.homeDirectory;
      hfCacheDir = "${homeDir}/Library/Caches/llama.cpp/hf";
      splashHomeDir = "${homeDir}/Library/Caches/splash";
      kvCacheDir = "${splashHomeDir}/kv-cache";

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
          missingTarget=0
          for file in ${lib.escapeShellArgs targetFiles}; do
            if [ ! -f ${lib.escapeShellArg targetSnapshot}/"$file" ]; then
              missingTarget=1
              break
            fi
          done
          if [ "$missingTarget" -eq 1 ]; then
            hf download ${lib.escapeShellArg targetRepo} ${lib.escapeShellArgs targetFiles} \
              --revision ${lib.escapeShellArg targetRevision} \
              --cache-dir ${lib.escapeShellArg hfCacheDir}
          fi

          missingDraft=0
          for file in ${lib.escapeShellArgs draftFiles}; do
            if [ ! -f ${lib.escapeShellArg draftSnapshot}/"$file" ]; then
              missingDraft=1
              break
            fi
          done
          if [ "$missingDraft" -eq 1 ]; then
            hf download ${lib.escapeShellArg draftRepo} ${lib.escapeShellArgs draftFiles} \
              --revision ${lib.escapeShellArg draftRevision} \
              --cache-dir ${lib.escapeShellArg hfCacheDir}
          fi
        '';
      };

      # Tuned for Mossdeep's 36 GB M5 Max as a daily-driver desktop:
      # - UD-IQ2_S active weights + DFlash2 draft + INT8 KV + vision tower fit
      #   within the 20 GiB Metal cap with all routed experts resident in RAM.
      # - 10.7 GiB PLE n-gram table streams lazily from SSD.
      # - --idle-release 10m returns wired memory after 10 minutes idle while
      #   --persistent-cache preserves prefix KV and GDN states on disk.
      serveScript = pkgs.writeShellApplication {
        name = "splash-qwen4-serve";
        runtimeInputs = [
          downloadScript
          splash
          pkgs.coreutils
        ];
        text = ''
          export SPLASH_HOME=${lib.escapeShellArg splashHomeDir}
          mkdir -p ${lib.escapeShellArg splashHomeDir} ${lib.escapeShellArg kvCacheDir}
          splash-qwen4-download
          exec splash serve \
            --model local/Qwen4-35B-A3B \
            --served-model-name ${lib.escapeShellArg servedModelName} \
            --model-dir ${lib.escapeShellArg "${targetSnapshot}/${model}"} \
            --mmproj ${lib.escapeShellArg "${targetSnapshot}/${projector}"} \
            --draft-model ${lib.escapeShellArg draftSnapshot} \
            --offline \
            --host ${lib.escapeShellArg host} \
            --port ${toString port} \
            --allowed-host ${lib.escapeShellArg tailnetHost} \
            --allowed-host mossdeep \
            --no-webui \
            --max-memory 20G \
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
          EnvironmentVariables = {
            SPLASH_HOME = splashHomeDir;
          };
          KeepAlive = true;
          RunAtLoad = true;
          ProcessType = "Interactive";
          ThrottleInterval = 15;
          StandardOutPath = "${homeDir}/Library/Logs/splash-server.log";
          StandardErrorPath = "${homeDir}/Library/Logs/splash-server.log";
        };
      };
    };
  };
}
