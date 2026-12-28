_: {
  flake.homeModules.syncthing = {
    config,
    lib,
    ...
  }: let
    inherit (lib) mkEnableOption mkOption types;

    deviceType = types.submodule {
      options = {
        id = mkOption {
          type = types.nonEmptyStr;
          description = "Syncthing device ID.";
        };

        introducer = mkOption {
          type = types.bool;
          default = false;
          description = "Whether this device introduces other Syncthing peers.";
        };
      };
    };

    folderType = defaults:
      types.submodule ({name, ...}: {
        options = {
          enable = mkEnableOption "the ${name} Syncthing folder";

          path = mkOption {
            type = types.strMatching "(/|~/).*";
            default = defaults.path;
            description = "Absolute path or path relative to the home directory for this folder.";
          };

          id = mkOption {
            type = types.nonEmptyStr;
            default = defaults.id;
            description = "Syncthing folder ID, which must be identical on every peer.";
          };

          label = mkOption {
            type = types.nonEmptyStr;
            default = defaults.label or name;
            description = "Human-readable label for this folder in Syncthing.";
          };

          devices = mkOption {
            type = types.listOf types.nonEmptyStr;
            default = defaults.devices;
            description = "Names of the Syncthing devices that share this folder.";
          };

          ignorePatterns = mkOption {
            type = types.nullOr (types.listOf types.str);
            default = defaults.ignorePatterns or null;
            description = "Patterns for files Syncthing must ignore in this folder.";
          };

          versioning = mkOption {
            type = types.nullOr (types.submodule {
              options = {
                type = mkOption {
                  type = types.enum ["external" "simple" "staggered" "trashcan"];
                  description = "Syncthing versioning strategy.";
                };

                params = mkOption {
                  type = types.attrsOf types.str;
                  default = {};
                  description = "Parameters for the selected versioning strategy.";
                };
              };
            });
            default = defaults.versioning or null;
            description = "Optional versioning configuration for this folder.";
          };
        };
      });
  in {
    key = "hoenn.homeModules.syncthing.options";

    options.hoenn.syncthing = {
      enable = mkEnableOption "Syncthing with Hoenn's shared folders";

      cert = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Path to this host's Syncthing certificate.";
      };

      key = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Path to this host's Syncthing private key.";
      };

      devices = mkOption {
        type = types.attrsOf deviceType;
        default =
          (import ./_devices.nix)
          // lib.optionalAttrs config.hoenn.syncthing.folders.roms.enable {
            "Anbernic RG DS Plus".id = "LYRKKNL-3QWAL5J-TMFP23M-PRFMVRU-UWHHSGA-HYCCMQY-Q6RDNBE-M66LTQU";
            rp5.id = "5AKCXRS-XU7BBSS-RDPSSLG-4BDOZ4K-OXLFQZX-HJSM53W-4GLSOAC-RZ7APA7";
            rpduolite.id = "TS3NYPW-XEGIMEE-HPIEQZL-DSXRLKF-RTKDQAW-O3Q4QXG-YMJPJCJ-7OD5AAD";
          };
        description = "Syncthing peers available to the managed folders.";
      };

      folders = {
        sync = mkOption {
          type = folderType {
            path = "~/Sync";
            id = "default";
            devices = ["fallarbor" "fortree" "lavaridge" "lilycove" "mauville" "mossdeep" "petalburg" "rustboro" "verdanturf"];

            versioning = {
              type = "trashcan";
              params.cleanoutDays = "5";
            };
          };

          default = {};
          description = "Configuration for the shared Sync folder.";
        };

        roms = mkOption {
          type = folderType {
            path = "~/ROMs";
            id = "emudeck";
            devices = [
              "Anbernic RG DS Plus"
              "aynthor"
              "lavaridge"
              "rp5"
              "rpclassic"
              "rpduolite"
              "mauville"
            ];

            ignorePatterns = ["androidapps" "emulators"];
          };

          default = {};
          description = "Configuration for the shared ROMs folder.";
        };
      };
    };
  };
}
