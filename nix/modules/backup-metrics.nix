{
  inputs,
  self,
  ...
}: let
  backupReporter = pkgs:
    inputs.dvnpkgs.packages.${pkgs.stdenv.hostPlatform.system}.backup-metrics;
in {
  flake.nixosModules.backupMetrics = {
    config,
    lib,
    pkgs,
    ...
  }: let
    directory = "/var/lib/hoenn-metrics/backups-system";
    jobs = builtins.attrNames config.services.restic.backups;
    reporter = backupReporter pkgs;
    command = "${lib.getExe reporter} --directory ${directory} --scope system --owner root --file-prefix backup-";
  in {
    imports = [self.nixosModules.alloy];

    systemd.services = lib.mkMerge [
      # Report after the complete unit, including Restic's cleanup commands.
      (lib.mapAttrs' (job: _:
          lib.nameValuePair "restic-backups-${job}" {
            wants = ["hoenn-backup-metrics-start-${job}.service"];
            after = ["hoenn-backup-metrics-start-${job}.service"];
            onSuccess = ["hoenn-backup-metrics-${job}.service"];
            onFailure = ["hoenn-backup-metrics-${job}.service"];
            unitConfig = {
              StartLimitBurst = 2;
              StartLimitIntervalSec = "6h";
            };
            serviceConfig = {
              Restart = "on-failure";
              RestartSec = "2m";
            };
          })
        config.services.restic.backups)
      (lib.listToAttrs (map (job:
          lib.nameValuePair "hoenn-backup-metrics-start-${job}" {
            description = "Record backup start for ${job}";
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "-${command} --start ${lib.escapeShellArg job}";
            };
          })
        jobs))
      (lib.listToAttrs (map (job:
          lib.nameValuePair "hoenn-backup-metrics-${job}" {
            description = "Publish completed backup result for ${job}";
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "${command} ${lib.escapeShellArg job}";
            };
          })
        jobs))
      {
        hoenn-backup-metrics-seed = {
          description = "Initialize backup job inventory";
          wantedBy = ["multi-user.target"];
          before = ["alloy.service"] ++ map (job: "restic-backups-${job}.service") jobs;
          serviceConfig = {
            Type = "oneshot";
            StateDirectory = "hoenn-metrics/backups-system";
            ExecStart = "${command} --seed ${lib.escapeShellArgs jobs}";
          };
        };
      }
    ];
  };

  flake.homeModules.backupMetrics = {
    config,
    lib,
    pkgs,
    ...
  }: let
    jobs = builtins.attrNames config.services.restic.backups;
    owner = config.home.username;
    directory = "/var/lib/hoenn-metrics/backups-user-${owner}";
    reporter = backupReporter pkgs;
    command = "${lib.getExe reporter} --directory ${directory} --scope user --owner ${lib.escapeShellArg owner} --file-prefix backup-";
  in
    lib.mkIf (config.services.restic.enable && jobs != []) {
      systemd.user.services = lib.mkMerge [
        (lib.mapAttrs' (job: _:
            lib.nameValuePair "restic-backups-${job}" {
              Unit = {
                Wants = ["hoenn-backup-metrics-start-${job}.service"];
                After = ["hoenn-backup-metrics-start-${job}.service"];
                OnSuccess = ["hoenn-backup-metrics-${job}.service"];
                OnFailure = ["hoenn-backup-metrics-${job}.service"];
                StartLimitBurst = 2;
                StartLimitIntervalSec = "6h";
              };
              Service = {
                Restart = "on-failure";
                RestartSec = "2m";
              };
            })
          config.services.restic.backups)
        (lib.listToAttrs (map (job:
            lib.nameValuePair "hoenn-backup-metrics-start-${job}" {
              Unit.Description = "Record backup start for ${job}";
              Service = {
                Type = "oneshot";
                ExecStart = "-${command} --start ${lib.escapeShellArg job}";
              };
            })
          jobs))
        (lib.listToAttrs (map (job:
            lib.nameValuePair "hoenn-backup-metrics-${job}" {
              Unit.Description = "Publish completed backup result for ${job}";
              Service = {
                Type = "oneshot";
                ExecStart = "${command} ${lib.escapeShellArg job}";
              };
            })
          jobs))
        {
          hoenn-backup-metrics-seed = {
            Unit = {
              Description = "Initialize user backup inventory";
              Before = map (job: "restic-backups-${job}.service") jobs;
            };
            Install.WantedBy = ["default.target"];
            Service = {
              Type = "oneshot";
              ExecStart = "${command} --seed ${lib.escapeShellArgs jobs}";
            };
          };
        }
      ];
    };
}
