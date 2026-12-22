{self, ...}: let
  cleanupEnv = {
    HOMEBREW_CLEANUP_MAX_AGE_DAYS = "30";
    HOMEBREW_CLEANUP_PERIODIC_FULL_DAYS = "14";
  };
in {
  flake.darwinModules.homebrew = {
    key = "hoenn.darwinModules.homebrew";
    environment.variables = cleanupEnv;

    homebrew = {
      enable = true;
      greedyCasks = true;
      global.autoUpdate = true;

      onActivation = {
        extraEnv = cleanupEnv;
        upgrade = true;
      };
    };
  };

  flake.nixosModules.homebrew = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.hoenn.homebrew;
    brewPrefix = "/home/linuxbrew/.linuxbrew";
    brewReal = "${brewPrefix}/libexec/brew";
    brewUser = cfg.user;
    brewGroup = (config.users.users.${brewUser} or {}).group or "users";
    hasBundle = cfg.taps != [] || cfg.brews != [] || cfg.casks != [];

    brewEnv =
      cleanupEnv
      // {
        HOMEBREW_CURL_PATH = lib.getExe pkgs.curl;
        HOMEBREW_GIT_PATH = lib.getExe pkgs.git;
      };

    homebrewExec = pkgs.writeShellApplication {
      name = "homebrew-exec";
      text = ''
        if [ ! -x "${brewReal}" ]; then
          echo "Homebrew is not installed at ${brewPrefix}/Homebrew/bin/brew yet." >&2
          echo "Run: sudo systemctl start homebrew-bootstrap.service" >&2
          exit 1
        fi

        export HOMEBREW_IN_FHS=1
        if [ "''${1-}" != "shellenv" ]; then
          export PATH="${brewPrefix}/libexec:${brewPrefix}/bin:${brewPrefix}/sbin:$PATH"
        fi

        exec "${brewReal}" "$@"
      '';
    };

    # Run brew itself inside an FHS mount namespace so its shims (curl, git, make,
    # cc) see real static /usr/bin tools instead of looping back through envfs,
    # and glibc's ld.so.conf exposes host libstdc++ so formulae skip brewing gcc.
    homebrewFhs = pkgs.buildFHSEnv {
      name = "homebrew-fhs";
      targetPkgs = fhsPkgs:
        with fhsPkgs; [
          bash
          bzip2
          coreutils
          curl
          diffutils
          file
          findutils
          gawk
          gcc
          git
          glibc.bin
          gnugrep
          gnumake
          gnupatch
          gnused
          gnutar
          gzip
          pkg-config
          procps
          systemd
          unzip
          util-linux
          which
          xz
          zstd
        ];
      extraBwrapArgs = ["--ro-bind-try" "/etc/homebrew" "/etc/homebrew"];
      runScript = lib.getExe homebrewExec;
    };

    homebrewBrew = pkgs.writeShellApplication {
      name = "brew";
      text = ''
        if [ -n "''${HOMEBREW_IN_FHS:-}" ]; then
          exec "${brewReal}" "$@"
        fi

        exec "${lib.getExe homebrewFhs}" "$@"
      '';
    };

    brewfile = pkgs.writeText "Brewfile" (
      lib.concatStringsSep "\n" (
        map (tap: "tap ${builtins.toJSON tap}") cfg.taps
        ++ map (brew: "brew ${builtins.toJSON brew}") cfg.brews
        ++ map (cask: "cask ${builtins.toJSON cask}") cfg.casks
      )
      + "\n"
    );

    homebrewBootstrap = pkgs.writeShellApplication {
      name = "homebrew-bootstrap";
      runtimeInputs = [pkgs.coreutils pkgs.git];
      text = ''
        brew_prefix="${brewPrefix}"
        repo_dir="$brew_prefix/Homebrew"
        staging_dir="$brew_prefix/.Homebrew.bootstrap"

        mkdir -p \
          "$brew_prefix/Caskroom" \
          "$brew_prefix/Cellar" \
          "$brew_prefix/Frameworks" \
          "$brew_prefix/bin" \
          "$brew_prefix/etc" \
          "$brew_prefix/include" \
          "$brew_prefix/lib" \
          "$brew_prefix/libexec" \
          "$brew_prefix/opt" \
          "$brew_prefix/sbin" \
          "$brew_prefix/share" \
          "$brew_prefix/var"

        if [ ! -d "$repo_dir/.git" ]; then
          rm -rf "$staging_dir"
          git clone --filter=blob:none https://github.com/Homebrew/brew "$staging_dir"
          rm -rf "$repo_dir"
          mv "$staging_dir" "$repo_dir"
        fi

        ln -sfn ../Homebrew/bin/brew "$brew_prefix/libexec/brew"
        ln -sfn /run/current-system/sw/bin/brew "$brew_prefix/bin/brew"
      '';
    };

    homebrewBundle = pkgs.writeShellApplication {
      name = "homebrew-bundle";
      text = ''
        if [ ! -x "${brewReal}" ]; then
          exit 0
        fi
        exec "${lib.getExe homebrewFhs}" bundle --file="${brewfile}" --no-upgrade
      '';
    };

    homebrewUpgrade = pkgs.writeShellApplication {
      name = "homebrew-upgrade";
      text = ''
        if [ ! -x "${brewReal}" ]; then
          exit 0
        fi
        "${lib.getExe homebrewFhs}" update
        "${lib.getExe homebrewFhs}" upgrade
        "${lib.getExe homebrewFhs}" cleanup
      '';
    };
  in {
    key = "hoenn.nixosModules.homebrew";
    imports = [self.nixosModules.nixLd];

    options.hoenn.homebrew = {
      user = lib.mkOption {
        type = lib.types.str;
        default = "aly";
        description = "User who will own and run Homebrew.";
      };

      taps = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Homebrew taps to install declaratively via brew bundle.";
      };

      brews = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Homebrew formulae to install declaratively via brew bundle.";
      };

      casks = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Homebrew casks to install declaratively via brew bundle.";
      };

      autoUpgrade = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Periodically update, upgrade, and clean up Homebrew via a systemd timer.";
        };

        dates = lib.mkOption {
          type = lib.types.str;
          default = "daily";
          description = "systemd OnCalendar schedule for Homebrew updates and cleanup.";
        };
      };
    };

    config = {
      assertions = [
        {
          assertion = builtins.hasAttr brewUser config.users.users;
          message = "hoenn.homebrew.user must name an existing user.";
        }
      ];

      # Provide dynamic /usr/bin and /bin resolution for installed Homebrew scripts
      # running outside brew's FHS wrapper.
      services.envfs.enable = true;

      environment = {
        etc."homebrew/brew.env".text =
          lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "${name}=${value}") brewEnv)
          + "\n";

        sessionVariables = {
          HOMEBREW_PREFIX = brewPrefix;
          HOMEBREW_CELLAR = "${brewPrefix}/Cellar";
          HOMEBREW_REPOSITORY = "${brewPrefix}/Homebrew";
          XKB_CONFIG_ROOT = "/usr/share/X11/xkb";
        };

        systemPackages = [homebrewBrew];

        # Append Homebrew after NixOS and /run/wrappers/bin so brew formulae do not
        # shadow system packages or setuid wrappers.
        shellInit = ''
          if [ -d "${brewPrefix}/bin" ]; then
            case ":$PATH:" in
              *:"${brewPrefix}/bin":*) ;;
              *) export PATH="$PATH:${brewPrefix}/bin:${brewPrefix}/sbin" ;;
            esac
            case ":''${INFOPATH-}:" in
              *:"${brewPrefix}/share/info":*) ;;
              *) export INFOPATH="''${INFOPATH:+$INFOPATH:}${brewPrefix}/share/info" ;;
            esac
            case ":''${MANPATH-}:" in
              *:"${brewPrefix}/share/man":*) ;;
              *) export MANPATH="''${MANPATH-}:${brewPrefix}/share/man" ;;
            esac
          fi
        '';
      };

      programs.fish.shellInit = lib.mkIf config.programs.fish.enable ''
        if test -d "${brewPrefix}/bin"
          fish_add_path --global --append --path "${brewPrefix}/bin" "${brewPrefix}/sbin"
          if test -d "${brewPrefix}/share/fish/vendor_completions.d"
            contains -- "${brewPrefix}/share/fish/vendor_completions.d" $fish_complete_path
            or set --append fish_complete_path "${brewPrefix}/share/fish/vendor_completions.d"
          end
        end
      '';

      programs.nix-ld.libraries = with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        bash
        cairo
        cups
        curl
        dbus
        expat
        fontconfig
        freetype
        fuse3
        gdk-pixbuf
        glib
        gtk3
        icu
        libGL
        libappindicator-gtk3
        libdrm
        libgcrypt
        libglvnd
        libnotify
        libpulseaudio
        libsecret
        libunwind
        libusb1
        libuuid
        libx11
        libxcb
        libxcomposite
        libxcursor
        libxdamage
        libxext
        libxfixes
        libgbm
        libxi
        libxkbcommon
        libxkbfile
        libxrandr
        libxrender
        libxscrnsaver
        libxshmfence
        libxtst
        mesa
        nspr
        nss
        openssl
        pango
        pipewire
        stdenv.cc.cc
        systemd
        vulkan-loader
        wayland
        zlib
      ];

      systemd.tmpfiles.rules = [
        "d /home/linuxbrew 0755 ${brewUser} ${brewGroup} -"
        "d ${brewPrefix} 0755 ${brewUser} ${brewGroup} -"
        "d /usr/share/X11 0755 root root -"
        "L+ /usr/share/X11/xkb - - - - ${pkgs.xkeyboard-config}/share/X11/xkb"
      ];

      systemd.services =
        {
          homebrew-bootstrap = {
            description = "Bootstrap Homebrew prefix";
            after = ["network-online.target" "systemd-tmpfiles-setup.service"];
            wants = ["network-online.target"];
            wantedBy = ["multi-user.target"];
            unitConfig.ConditionPathExists = "!${brewReal}";
            serviceConfig = {
              Type = "oneshot";
              User = brewUser;
              Group = brewGroup;
              ExecStart = lib.getExe homebrewBootstrap;
            };
          };
        }
        // lib.optionalAttrs hasBundle {
          homebrew-bundle = {
            description = "Sync declarative Homebrew taps and formulae";
            after = ["network-online.target" "homebrew-bootstrap.service"];
            wants = ["network-online.target" "homebrew-bootstrap.service"];
            wantedBy = ["multi-user.target"];
            restartTriggers = [brewfile];
            unitConfig.ConditionPathExists = "${brewReal}";
            serviceConfig = {
              Type = "exec";
              User = brewUser;
              Group = brewGroup;
              ExecStart = lib.getExe homebrewBundle;
            };
          };
        }
        // lib.optionalAttrs cfg.autoUpgrade.enable {
          homebrew-upgrade = {
            description = "Update, upgrade, and clean up Homebrew";
            after = ["network-online.target" "homebrew-bootstrap.service"];
            wants = ["network-online.target"];
            unitConfig.ConditionPathExists = "${brewReal}";
            serviceConfig = {
              Type = "oneshot";
              User = brewUser;
              Group = brewGroup;
              ExecStart = lib.getExe homebrewUpgrade;
            };
          };
        };

      systemd.timers = lib.optionalAttrs cfg.autoUpgrade.enable {
        homebrew-upgrade = {
          description = "Periodically update, upgrade, and clean up Homebrew";
          wantedBy = ["timers.target"];
          timerConfig = {
            OnCalendar = cfg.autoUpgrade.dates;
            Persistent = true;
            RandomizedDelaySec = "30min";
          };
        };
      };
    };
  };
}
