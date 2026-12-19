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
    isLinux = lib.hasSuffix "-linux" system;
    activeHosts = lib.sort builtins.lessThan (lib.unique (
      builtins.attrNames (self.nixosConfigurations or {})
      ++ builtins.attrNames (self.darwinConfigurations or {})
      ++ builtins.attrNames (self.systemConfigs or {})
    ));
    sopsSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../.sops.yaml
        ../keys
        ../policy/sops
        ../secrets
        ../k8s/secrets
      ];
    };
    fluxSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../k8s/alloy
        ../k8s/tailscale
        ../policy/flux.rego
      ];
    };
    ciHosts = {
      nixos = lib.sort builtins.lessThan (builtins.attrNames (self.nixosConfigurations or {}));
      darwin = lib.sort builtins.lessThan (builtins.attrNames (self.darwinConfigurations or {}));
      system-manager = lib.sort builtins.lessThan (builtins.attrNames (self.systemConfigs or {}));
    };
    ciPolicySource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../.github/workflows
        ../policy/ci
      ];
    };
    k8sPolicySource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../k8s
        ../policy/k8s
      ];
    };
    astGrepSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../flake.nix
        (lib.fileset.fileFilter (file: file.hasExt "nix") ./.)
      ];
    };
    scriptsSource = lib.fileset.toSource {
      root = ../.;
      fileset = ../scripts;
    };
  in {
    checks.sops-recipients =
      pkgs.runCommand "sops-recipients" {
        nativeBuildInputs = [inputs'.dvnpkgs.packages.dvn-sops pkgs.conftest];
        activeHosts = builtins.toJSON activeHosts;
        passAsFile = ["activeHosts"];
      } ''
        cd ${sopsSource}
        conftest verify --policy policy/sops
        dvn-sops recipients-data --flux --active-hosts-file "$activeHostsPath" --output "$TMPDIR/keys.json"

        shopt -s globstar nullglob
        conftest test --combine --policy policy/sops --data "$TMPDIR/keys.json" \
          .sops.yaml secrets/**/*.{yaml,yml} k8s/secrets/**/*.{yaml,yml}
        touch "$out"
      '';

    checks.flux-chart-refresh =
      pkgs.runCommand "flux-chart-refresh" {
        nativeBuildInputs = [pkgs.conftest pkgs.kustomize pkgs.yq-go];
      } ''
        cp -r ${fluxSource}/k8s k8s
        chmod -R u+w k8s
        for release in k8s/alloy/release.yaml k8s/tailscale/operator.yaml; do
          target=$(dirname "$release")
          kustomize build "$target" > rendered.yaml
          conftest test --combine --policy ${fluxSource}/policy/flux.rego rendered.yaml

          # A literal annotation may match the current pin. Exercise the next bump.
          yq -i '(select(.kind == "HelmRelease").spec.chart.spec.version) += "-policy-probe"' "$release"
          kustomize build "$target" > rendered.yaml
          conftest test --combine --policy ${fluxSource}/policy/flux.rego rendered.yaml
        done
        touch "$out"
      '';

    checks.ci-policy =
      pkgs.runCommand "ci-policy" {
        nativeBuildInputs =
          [pkgs.conftest]
          ++ lib.optional isLinux pkgs.zizmor;
        ciData = builtins.toJSON {ci = ciHosts;};
        passAsFile = ["ciData"];
      } ''
        cd ${ciPolicySource}
        cp "$ciDataPath" "$TMPDIR/ci.json"
        conftest verify --policy policy/ci
        conftest test --combine --policy policy/ci --data "$TMPDIR/ci.json" .github/workflows/*.yml
        ${lib.optionalString isLinux "zizmor --offline .github/workflows"}
        touch "$out"
      '';

    checks.k8s-policy =
      pkgs.runCommand "k8s-policy" {
        nativeBuildInputs = [inputs'.dvnpkgs.packages.check-k8s pkgs.conftest];
      } ''
        conftest verify --policy ${k8sPolicySource}/policy/k8s

        cd ${k8sPolicySource}
        check-k8s \
          --kubernetes-version "${lib.versions.majorMinor pkgs.k3s.version}.0" \
          --render-dir "$TMPDIR/rendered"

        cd "$TMPDIR/rendered"
        conftest test --combine --policy ${k8sPolicySource}/policy/k8s *.yaml
        touch "$out"
      '';

    checks.ast-grep = inputs.dvnpkgs.lib.hygiene.mkAstGrepCheck {
      inherit lib pkgs;
      src = astGrepSource;
      profiles = ["core" "secrets" "deployment"];
      extraRulesDir = ../policy/ast-grep/rules;
      extraTestsDir = ../policy/ast-grep/tests;
    };

    checks.scripts-typecheck = inputs.dvnpkgs.lib.hygiene.mkScriptsTypecheck {
      inherit lib pkgs;
      src = scriptsSource;
      python = pkgs.python3.withPackages (python: [python.pyyaml python.yamllint]);
    };
  };
}
