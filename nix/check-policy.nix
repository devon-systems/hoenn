{
  inputs,
  self,
  ...
}: {
  perSystem = {
    inputs',
    lib,
    pkgs,
    system,
    ...
  }: let
    activeHosts = lib.sort builtins.lessThan (lib.unique (
      builtins.attrNames (self.nixosConfigurations or {})
      ++ builtins.attrNames (self.darwinConfigurations or {})
      ++ builtins.attrNames (self.systemConfigs or {})
    ));
    ciHosts = {
      nixos = lib.sort builtins.lessThan (builtins.attrNames (self.nixosConfigurations or {}));
      darwin = lib.sort builtins.lessThan (builtins.attrNames (self.darwinConfigurations or {}));
      system-manager = lib.sort builtins.lessThan (builtins.attrNames (self.systemConfigs or {}));
    };
    astGrepSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../flake.nix
        (lib.fileset.fileFilter (file: file.hasExt "nix") ./.)
      ];
    };
    pythonSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../scripts
        ./hosts/nixos/lavaridge/_gufo-lemond-shim.py
        ./modules/skills/algo-qa/scripts/check-lean
        ./modules/skills/babysit-pr/scripts/pr-wait
      ];
    };
  in {
    checks = {
      sops-recipients = inputs.dvnpkgs.lib.hygiene.mkSopsPolicyCheck {
        inherit lib pkgs self activeHosts;
        dvnSops = inputs'.dvnpkgs.packages.dvn-sops;
        root = ../.;
        flux = true;
        strictAlyKeys = true;
      };

      flux-chart-refresh = inputs.dvnpkgs.lib.hygiene.mkFluxRefreshCheck {
        inherit lib pkgs;
        root = ../.;
      };

      ci-policy = inputs.dvnpkgs.lib.hygiene.mkCiPolicyCheck {
        inherit lib pkgs system ciHosts;
        workflowsDir = ../.github/workflows;
      };

      k8s-policy = inputs.dvnpkgs.lib.hygiene.mkK8sPolicyCheck {
        inherit pkgs;
        checkK8s = inputs'.dvnpkgs.packages.check-k8s;
        k8sDir = ../k8s;
        kubernetesVersion = "${lib.versions.majorMinor pkgs.k3s.version}.0";
      };

      ast-grep = inputs.dvnpkgs.lib.hygiene.mkAstGrepCheck {
        inherit lib pkgs;
        src = astGrepSource;
        profiles = ["core" "secrets" "deployment"];
        extraRulesDir = ../policy/ast-grep/rules;
        extraTestsDir = ../policy/ast-grep/tests;
      };

      python-quality = inputs.dvnpkgs.lib.hygiene.mkPythonCheck {
        inherit lib pkgs;
        src = pythonSource;
        paths = [
          "scripts"
          "nix/hosts/nixos/lavaridge/_gufo-lemond-shim.py"
          "nix/modules/skills/algo-qa/scripts/check-lean"
          "nix/modules/skills/babysit-pr/scripts/pr-wait"
        ];
        python = pkgs.python3.withPackages (python: [python.pyyaml python.yamllint]);
      };

      renovate-config = inputs.dvnpkgs.lib.hygiene.mkRenovateCheck {
        inherit pkgs;
        renovateConfig = ../renovate.json;
      };

      host-readmes = inputs.dvnpkgs.lib.hygiene.mkHostReadmesCheck {
        inherit pkgs;
        generateHostReadmes = inputs'.dvnpkgs.packages.generate-host-readmes;
        root = ../.;
        repoName = "hoenn";
      };
    };
  };
}
