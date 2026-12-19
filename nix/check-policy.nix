{self, ...}: {
  perSystem = {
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
        ../policy/ast-grep
        (lib.fileset.fileFilter (file: file.hasExt "nix") ./.)
      ];
    };
  in {
    checks.sops-recipients =
      pkgs.runCommand "sops-recipients" {
        nativeBuildInputs = [pkgs.conftest pkgs.jq pkgs.ssh-to-age];
        activeHosts = builtins.toJSON activeHosts;
        passAsFile = ["activeHosts"];
      } ''
        cd ${sopsSource}
        conftest verify --policy policy/sops

        for key in keys/{aly,root}_*.pub; do
          ssh-to-age -i "$key"
        done > "$TMPDIR/hosts"
        ls -1 keys > "$TMPDIR/key-files"
        find secrets k8s/secrets -type f | sort > "$TMPDIR/secret-files"

        jq -n \
          --rawfile hosts "$TMPDIR/hosts" \
          --rawfile keyFiles "$TMPDIR/key-files" \
          --rawfile secretFiles "$TMPDIR/secret-files" \
          --arg flux "$(cat keys/flux_k8s.pub)" \
          --slurpfile active "$activeHostsPath" \
          '{
            sops: {
              host_recipients: ($hosts | split("\n") | map(select(length > 0))),
              flux_recipient: $flux,
              active_hosts: $active[0],
              key_files: ($keyFiles | split("\n") | map(select(length > 0))),
              secret_files: ($secretFiles | split("\n") | map(select(length > 0)))
            }
          }' > "$TMPDIR/keys.json"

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
        nativeBuildInputs = [pkgs.conftest pkgs.kubernetes-helm pkgs.kustomize pkgs.yq-go];
      } ''
        conftest verify --policy ${k8sPolicySource}/policy/k8s

        cd ${k8sPolicySource}
        mkdir -p "$TMPDIR/rendered"

        declare -A seen
        queue=("flux-system:./k8s/flux-system")

        while (( ''${#queue[@]} > 0 )); do
          entry="''${queue[0]}"
          queue=("''${queue[@]:1}")
          name="''${entry%%:*}"
          target_path="''${entry#*:}"

          if [[ -n "''${seen[$name]:-}" ]]; then
            if [[ "''${seen[$name]}" != "$target_path" ]]; then
              echo "Flux target $name has conflicting paths: ''${seen[$name]} vs $target_path" >&2
              exit 1
            fi
            continue
          fi
          seen[$name]="$target_path"

          out_file="$TMPDIR/rendered/$name.yaml"
          kustomize build "$target_path" > "$out_file"

          while IFS=$'\t' read -r child_name child_path; do
            [[ -n "$child_name" ]] || continue
            queue+=("$child_name:$child_path")
          done < <(yq -N -r 'select(((.apiVersion // "") | test("^kustomize\\.toolkit\\.fluxcd\\.io/")) and .kind == "Kustomization") | [.metadata.name, .spec.path] | @tsv' "$out_file")

          helm_idx=0
          while IFS=$'\t' read -r doc_index release_name target_ns chart_path; do
            [[ -n "$doc_index" ]] || continue
            values_file="$TMPDIR/values-$name-$helm_idx.yaml"
            rendered_chart="$TMPDIR/chart-$name-$helm_idx.yaml"
            helm_idx=$((helm_idx + 1))

            yq -N "select(di == $doc_index) | .spec.values // {}" "$out_file" > "$values_file"
            helm lint "$chart_path" --values "$values_file"
            helm template "$release_name" "$chart_path" \
              --namespace "$target_ns" \
              --values "$values_file" \
              --kube-version "${lib.versions.majorMinor pkgs.k3s.version}.0" \
              > "$rendered_chart"

            TARGET_NS="$target_ns" yq -i '(select(. != null and .kind != null and (.kind | test("^(APIService|ClusterIssuer|ClusterRole|ClusterRoleBinding|CustomResourceDefinition|IngressClass|MutatingWebhookConfiguration|Namespace|PersistentVolume|PriorityClass|StorageClass|ValidatingWebhookConfiguration)$") | not))) |= (.metadata.namespace = (.metadata.namespace // strenv(TARGET_NS)))' "$rendered_chart"

            printf '\n---\n' >> "$out_file"
            cat "$rendered_chart" >> "$out_file"
          done < <(yq -N -r 'select(.kind == "HelmRelease" and .spec.chart.spec.sourceRef.kind == "GitRepository") | [document_index, (.spec.releaseName // .metadata.name), (.spec.targetNamespace // .metadata.namespace // "default"), .spec.chart.spec.chart] | @tsv' "$out_file")
        done

        cd "$TMPDIR/rendered"
        conftest test --combine --policy ${k8sPolicySource}/policy/k8s *.yaml
        touch "$out"
      '';

    checks.ast-grep =
      pkgs.runCommand "ast-grep" {
        nativeBuildInputs = [pkgs.ast-grep];
      } ''
        cd ${astGrepSource}
        ast-grep test --config policy/ast-grep/sgconfig.yml --skip-snapshot-tests
        ast-grep scan --config policy/ast-grep/sgconfig.yml flake.nix nix
        touch "$out"
      '';
  };
}
