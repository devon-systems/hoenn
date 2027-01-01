{
  inputs,
  self,
  ...
}: let
  lemonadeCatalog = self.lib.lemonade;
  inherit (lemonadeCatalog) models;
in {
  flake.nixosModules.lavaridge = {
    config,
    lib,
    pkgs,
    ...
  }: let
    modelRevision = "d96201194f103c906994f283f504209dc8d2a10c";
    modelCache = "/var/lib/lemonade/models/hf/hub";
    modelDirectory = "${modelCache}/models--unsloth--Qwen3.8-Flash-Next-GGUF/snapshots/${modelRevision}/UD-IQ1_M";

    qwen4Revision = "85a51187d937d87d799be9a10fa30732ee31432c";
    qwen4Snapshot = "${modelCache}/models--unsloth--Qwen4-35B-A3B-GGUF/snapshots/${qwen4Revision}";
    qwen4ModelDirectory = "${qwen4Snapshot}/UD-Q4_K_XL";
    qwen4Mmproj = "${qwen4Snapshot}/mmproj-BF16.gguf";

    amdAiPkgs = inputs.nix-amd-ai.overlays.default {} pkgs;

    gufoPkg = pkgs.callPackage ./_gufo.nix {};
    gufoLemondShim = gufoPkg.mkLemondShim {
      servedModelNames = [
        lemonadeCatalog.defaultModel
        models.${lemonadeCatalog.defaultModel}.recipeKey
        "Qwen4-35B-A3B"
      ];
    };
  in {
    # Import the module directly without nix-amd-ai's nixpkgs overlay so
    # lavaridge shares sharedPackageSets with the other NixOS hosts.
    imports = ["${inputs.nix-amd-ai}/modules/amd-npu.nix"];

    # Route Lemonade's unused llamacpp-vulkan slot to Gufo so Qwen4-35B-A3B
    # shares lemond's max_loaded_models = 1 exclusivity with Flash-Next while
    # keeping the ROCm GGUF models on GSQHalo.
    environment.etc."lemonade/backends/llamacpp-vulkan".source = "${gufoLemondShim}/bin/llama-server";

    hardware.amd-npu = {
      enable = true;
      enableNPU = false;
      enableFastFlowLM = false;
      enableImageGen = false;
      enableROCm = true;
      gpuTarget = "gfx1151";
      # Default is 31 GiB. 44 lets the expert cache grow while reserving
      # the remaining unified memory for Linux and the desktop.
      gpuMemory.ttmSizeGiB = 44;
      # GSQHalo's gfx1151 kernels beat stock ROCm and Vulkan on prompt
      # processing for the two dense GGUFs served below.
      llamaCppCpuPackage = amdAiPkgs.llama-cpp-cpu;
      llamaCppRocmPackage = amdAiPkgs.llama-cpp-rocm-gsqhalo;
      whisperCppCpuPackage = amdAiPkgs.whisper-cpp-cpu;

      lemonade = {
        package = amdAiPkgs.lemonade;
        user = "lemonade";
        cacheDir = "/var/lib/lemonade/models";
        desktopApp.enable = false;
        # The firewall only trusts Tailscale and Hoenn WireGuard, so this
        # stays off the LAN while other Hoenn hosts can reach the API.
        host = "0.0.0.0";
        inherit (lemonadeCatalog) port;

        models = [
          "Muse-Glimmer-30B-GGUF"
          models."Qwen3.8-27B-DFlash-GGUF".recipeKey
        ];
        customModels = {
          "Qwen3.8-27B-DFlash-GGUF" = {
            checkpoints = {
              main = "unsloth/Qwen3.8-27B-GGUF:Qwen3.8-27B-UD-Q4_K_XL.gguf";
              mmproj = "unsloth/Qwen3.8-27B-GGUF:mmproj-F16.gguf";
              draft = "ggml-org/Qwen3.8-27B-GGUF:dflash-Qwen3.8-27B-Q8_0.gguf";
            };
            recipe = "llamacpp";
            labels = ["chat" "reasoning" "vision" "tool-calling" "dflash"];
            recipe_options = {
              ctx_size = models."Qwen3.8-27B-DFlash-GGUF".contextSize;
              llamacpp_args = "--batch-size 4096 --ubatch-size 2048 --cache-type-k q8_0 --cache-type-v q8_0 --spec-draft-n-max 5";
            };
          };

          "Qwen4-35B-A3B-Gufo" = {
            checkpoints = {
              main = "${qwen4ModelDirectory}/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf";
              mmproj = qwen4Mmproj;
            };
            source = "local_path";
            recipe = "llamacpp";
            labels = ["chat" "reasoning" "vision" "tool-calling" "mtp"];
            size = 34.6;
            recipe_options = {
              ctx_size = models."Qwen4-35B-A3B-Gufo".contextSize;
              llamacpp_backend = "vulkan";
            };
          };
        };

        settings = {
          max_loaded_models = 1;
          # Global must stay false: it gates VRAM-pressure polling, and this
          # model's own resident footprint exceeds the 90% threshold.
          auto_evict = false;
          # Not an idle timer: this caps HTTP/inference/readiness requests.
          # 0 disables the cap so long agent runs survive (nix-amd-ai #1364).
          global_timeout = 0;
          auto_update_models = false;
          auto_check_model_updates = true;
          telemetry.enabled = false;
          llamacpp = {
            backend = "rocm";
            vulkan_bin = "/etc/lemonade/backends/llamacpp-vulkan";
          };
        };

        # Per-model true keeps idle eviction after an hour while the global
        # false above disables pressure polling. Reload is transparent — a
        # request that arrives mid-eviction interrupts it and is served.
        recipeOptions = {
          ${models."Muse-Glimmer-30B-GGUF".recipeKey} = {
            auto_evict = true;
            evict_idle_timeout = 3600;
            ctx_size = models."Muse-Glimmer-30B-GGUF".contextSize;
            llamacpp_args = "--batch-size 4096 --ubatch-size 2048 --cache-type-k q8_0 --cache-type-v q8_0 --spec-draft-n-max 3";
          };
          ${models."Qwen3.8-27B-DFlash-GGUF".recipeKey} = {
            auto_evict = true;
            evict_idle_timeout = 3600;
          };
          ${models."Qwen3.8-Flash-Next-Strata".recipeKey} = {
            auto_evict = true;
            evict_idle_timeout = 3600;
          };
          ${models."Qwen4-35B-A3B-Gufo".recipeKey} = {
            auto_evict = true;
            evict_idle_timeout = 3600;
          };
        };
      };

      strata = {
        enable = true;
        package = amdAiPkgs.strata;
        model = "${modelDirectory}/Qwen3.8-Flash-Next-UD-IQ1_M-00001-of-00003.gguf";
        profile = "fast";
        # The pinned engine cannot expand IQ2_XS's draft head in place to Q4_0.
        extraArgs = [
          "--mtp-q4"
          "proj"
          "--prompt-cache"
          "8"
          "--conversation-cache-mib"
          "2048"
          "--conversation-cache-slots"
          "4"
          "--conversation-cache-min-tokens"
          "512"
          "--conversation-cache-min-free-mib"
          "8192"
        ];
        contextSize = models."Qwen3.8-Flash-Next-Strata".contextSize;
        # 17700 budgets slightly more bytes than the full IQ1 expert set.
        # 14700 measured 20480 resident experts with healthy free RAM.
        expertCache = 17700;
        vision.enable = true;
      };
    };

    systemd.services.lemond.environment.STRATA_PREFILL_STREAM_MIN = "128";

    systemd.services.qwen4-model-download = {
      description = "Download the pinned Qwen4-35B-A3B UD-Q4_K_XL model";
      after = ["network-online.target"];
      wants = ["network-online.target"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "simple";
        User = "lemonade";
        Restart = "no";
        ExecStart = lib.getExe (pkgs.writeShellApplication {
          name = "qwen4-model-download";
          runtimeInputs = [pkgs.huggingface-cli];
          text = ''
            if test -f "${qwen4ModelDirectory}/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" &&
               test -f "${qwen4ModelDirectory}/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf" &&
               test -f "${qwen4Mmproj}"; then
              exit 0
            fi
            exec hf download unsloth/Qwen4-35B-A3B-GGUF \
              --revision ${qwen4Revision} --include 'UD-Q4_K_XL/*' --include 'mmproj-BF16.gguf' --cache-dir ${modelCache}
          '';
        });
      };
    };

    systemd.services.strata-model-download = {
      description = "Download the pinned Strata UD-IQ1_M model";
      after = ["network-online.target"];
      wants = ["network-online.target"];
      serviceConfig = {
        Type = "oneshot";
        User = "lemonade";
        RemainAfterExit = true;
        TimeoutStartSec = "infinity";
        ExecStart = lib.getExe (pkgs.writeShellApplication {
          name = "strata-model-download";
          runtimeInputs = [pkgs.huggingface-cli];
          text = ''
            if test -f "${modelDirectory}/Qwen3.8-Flash-Next-UD-IQ1_M-00001-of-00003.gguf" &&
               test -f "${modelDirectory}/Qwen3.8-Flash-Next-UD-IQ1_M-00002-of-00003.gguf" &&
               test -f "${modelDirectory}/Qwen3.8-Flash-Next-UD-IQ1_M-00003-of-00003.gguf"; then
              exit 0
            fi
            exec hf download unsloth/Qwen3.8-Flash-Next-GGUF \
              --revision ${modelRevision} --include 'UD-IQ1_M/*' --cache-dir ${modelCache}
          '';
        });
      };
    };

    systemd.services.strata-prepare = {
      requires = ["strata-model-download.service"];
      after = ["strata-model-download.service"];
    };

    users = {
      groups.lemonade = {};

      users.lemonade = {
        isSystemUser = true;
        group = "lemonade";
        extraGroups = ["render" "video"];
        home = "/var/lib/lemonade";
        createHome = true;
      };
    };

    systemd.tmpfiles.rules = [
      "d /var/lib/lemonade/models 0750 lemonade lemonade -"
      "d /var/lib/lemonade/models/hf 0750 lemonade lemonade -"
      "d /var/lib/lemonade/models/lemonade 0750 lemonade lemonade -"
    ];

    nix.settings = {
      extra-substituters = ["https://nix-amd-ai.cachix.org"];
      extra-trusted-public-keys = ["nix-amd-ai.cachix.org-1:F4OU4vw/lV2oiG6SBHZ+nqjl4EFJuqI4X9A7pvaBmhQ="];
    };

    systemd.services.model-gc = let
      modelGcConfig = pkgs.writeText "lavaridge-model-gc.json" (builtins.toJSON {
        hub_dir = modelCache;
        undeclared_max_age_days = 14;
        allowed_repos = {
          "models--unsloth--Qwen3.8-Flash-Next-GGUF" = {
            pinned_revisions = [modelRevision];
            allowed_subdirs = ["UD-IQ1_M"];
          };
          "models--unsloth--Qwen4-35B-A3B-GGUF" = {
            pinned_revisions = [qwen4Revision];
            allowed_subdirs = ["UD-Q4_K_XL"];
          };
          "models--unsloth--Qwen3.8-27B-GGUF" = {};
          "models--ggml-org--Qwen3.8-27B-GGUF" = {};
          "models--unsloth--Muse-Glimmer-30B-GGUF" = {};
        };
        ollama_port = config.services.ollama.port;
        ollama_allowed_models = config.services.ollama.loadModels;
      });
    in {
      description = "Prune superseded Hugging Face snapshots and stale undeclared models";
      serviceConfig = {
        Type = "oneshot";
        User = "lemonade";
        Nice = 10;
        IOSchedulingClass = "idle";
        ExecStart = "${pkgs.python3}/bin/python3 ${./_model-gc.py} --config ${modelGcConfig}";
      };
    };

    systemd.timers.model-gc = {
      description = "Weekly inference model cache garbage collection";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "weekly";
        Persistent = true;
        RandomizedDelaySec = "2h";
      };
    };
  };
}
