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
    brewUser = cfg.user;
    brewGroup = (config.users.users.${brewUser} or {}).group or "users";
    hasBundle = cfg.taps != [] || cfg.brews != [];

    # Omit curl and git from the envfs fallback path: brew's select_tool prefers
    # /usr/bin/{curl,git} over HOMEBREW_{CURL,GIT}_PATH when present, and inside
    # Ruby PATH starts with shims/shared, causing envfs to resolve /usr/bin/{curl,git}
    # back to the shim itself and trip safe_exec's recursion guard.
    homebrewCompatPackages = with pkgs; [
      bash
      coreutils
      file
      findutils
      gawk
      gcc
      glibc.bin
      gnugrep
      gnumake
      gnused
      gnutar
      gzip
      procps
      util-linux
    ];

    compatibilityCommands = pkgs.buildEnv {
      name = "linuxbrew-compat";
      paths = homebrewCompatPackages;
      pathsToLink = ["/bin"];
    };

    brewEnv =
      cleanupEnv
      // {
        HOMEBREW_CURL_PATH = lib.getExe pkgs.curl;
        HOMEBREW_GIT_PATH = lib.getExe pkgs.git;
      };

    brewfile = pkgs.writeText "Brewfile" (
      lib.concatStringsSep "\n" (
        map (tap: "tap ${builtins.toJSON tap}") cfg.taps
        ++ map (brew: "brew ${builtins.toJSON brew}") cfg.brews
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

        ln -sfn ../Homebrew/bin/brew "$brew_prefix/bin/brew"
      '';
    };

    homebrewBundle = pkgs.writeShellApplication {
      name = "homebrew-bundle";
      text = ''
        if [ ! -x "${brewPrefix}/bin/brew" ]; then
          exit 0
        fi
        exec "${brewPrefix}/bin/brew" bundle --file="${brewfile}" --no-upgrade
      '';
    };

    homebrewUpgrade = pkgs.writeShellApplication {
      name = "homebrew-upgrade";
      text = ''
        if [ ! -x "${brewPrefix}/bin/brew" ]; then
          exit 0
        fi
        "${brewPrefix}/bin/brew" update
        "${brewPrefix}/bin/brew" upgrade
        "${brewPrefix}/bin/brew" cleanup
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

      services.envfs = {
        enable = true;
        # Brew sanitizes PATH to /usr/bin:/bin:/usr/sbin:/sbin before execing brew.sh,
        # so expose its required POSIX utilities in envfs's fallback path without
        # replacing NixOS's managed sh, env, or setuid-wrapped system tools.
        # Indirect through /etc/homebrew/compat so package updates take effect on
        # nixos-rebuild switch without remounting /usr/bin.
        extraFallbackPathCommands = ''
          for source in ${compatibilityCommands}/bin/*; do
            name="$(basename "$source")"
            case "$name" in
              chfn|chsh|env|login|mount|newgrp|sh|su|umount) continue ;;
            esac
            if [ ! -e "$out/$name" ] && [ ! -L "$out/$name" ]; then
              ln -s "/etc/homebrew/compat/$name" "$out/$name"
            fi
          done
        '';
      };

      environment = {
        etc = {
          "homebrew/brew.env".text =
            lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "${name}=${value}") brewEnv)
            + "\n";
          "homebrew/compat".source = "${compatibilityCommands}/bin";
        };

        sessionVariables = {
          HOMEBREW_PREFIX = brewPrefix;
          HOMEBREW_CELLAR = "${brewPrefix}/Cellar";
          HOMEBREW_REPOSITORY = "${brewPrefix}/Homebrew";
          XKB_CONFIG_ROOT = "/usr/share/X11/xkb";
        };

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
            unitConfig.ConditionPathExists = "!${brewPrefix}/bin/brew";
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
            unitConfig.ConditionPathExists = "${brewPrefix}/bin/brew";
            serviceConfig = {
              Type = "exec";
              User = brewUser;
              Group = brewGroup;
              Environment = ["NONINTERACTIVE=1"];
              ExecStart = lib.getExe homebrewBundle;
            };
          };
        }
        // lib.optionalAttrs cfg.autoUpgrade.enable {
          homebrew-upgrade = {
            description = "Update, upgrade, and clean up Homebrew";
            after = ["network-online.target" "homebrew-bootstrap.service"];
            wants = ["network-online.target"];
            unitConfig.ConditionPathExists = "${brewPrefix}/bin/brew";
            serviceConfig = {
              Type = "oneshot";
              User = brewUser;
              Group = brewGroup;
              Environment = ["NONINTERACTIVE=1"];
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
