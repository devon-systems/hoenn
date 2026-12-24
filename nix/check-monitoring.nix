{
  inputs,
  self,
  ...
}: {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
    mauvilleCfg = self.nixosConfigurations.mauville.config;
    mauvilleAddress = inputs.wg-hoenn.lib.network.nodes.mauville.address;
    prometheusPort = mauvilleCfg.services.prometheus.port;
    lokiPort = mauvilleCfg.services.loki.configuration.server.http_listen_port;
    hostAlloyConfig = pkgs.writeText "mauville-config.alloy" mauvilleCfg.environment.etc."alloy/config.alloy".text;
  in {
    checks =
      (inputs.dvnpkgs.lib.hygiene.mkMonitoringChecks {
        inherit lib pkgs system self;
        alloyK8sConfig = self.lib.repoFile "k8s/alloy/config.alloy";
        prometheusQueryConfig = mauvilleCfg.services.prometheus;
      })
      // lib.optionalAttrs isLinux {
        monitoring-parity =
          pkgs.runCommand "monitoring-parity" {
            nativeBuildInputs = [(pkgs.python3.withPackages (python: [python.pyyaml]))];
          } ''
            python3 ${self.lib.repoFile "scripts/check-monitoring-parity.py"} \
              --k8s-alloy ${self.lib.repoFile "k8s/alloy/config.alloy"} \
              --host-alloy ${hostAlloyConfig} \
              --terrarium-release ${self.lib.repoFile "k8s/terrarium/release.yaml"} \
              --prometheus-url ${lib.escapeShellArg "http://${mauvilleAddress}:${toString prometheusPort}"} \
              --loki-url ${lib.escapeShellArg "http://${mauvilleAddress}:${toString lokiPort}"}
            touch "$out"
          '';
      };
  };
}
