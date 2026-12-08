_: {
  perSystem = {pkgs, ...}: {
    checks.sops-recipients =
      pkgs.runCommand "sops-recipients" {
        nativeBuildInputs = [pkgs.conftest pkgs.jq pkgs.ssh-to-age];
      } ''
        cd ${../.}
        for key in keys/{aly,root}_*.pub; do
          ssh-to-age -i "$key"
        done > "$TMPDIR/hosts"
        jq -Rn --arg flux "$(cat keys/flux_k8s.pub)" \
          '{host_recipients: [inputs], flux_recipient: $flux}' < "$TMPDIR/hosts" > "$TMPDIR/keys.json"

        shopt -s globstar nullglob
        conftest test --combine --policy policy/sops.rego --data "$TMPDIR/keys.json" \
          .sops.yaml secrets/**/*.{yaml,yml} k8s/secrets/**/*.{yaml,yml}
        touch "$out"
      '';

    checks.flux-chart-refresh =
      pkgs.runCommand "flux-chart-refresh" {
        nativeBuildInputs = [pkgs.conftest pkgs.kustomize pkgs.yq-go];
      } ''
        cp -r ${../k8s} k8s
        chmod -R u+w k8s
        for release in k8s/alloy/release.yaml k8s/tailscale/operator.yaml; do
          target=$(dirname "$release")
          kustomize build "$target" > rendered.yaml
          conftest test --combine --policy ${../policy/flux.rego} rendered.yaml

          # A literal annotation may match the current pin. Exercise the next bump.
          yq -i '(select(.kind == "HelmRelease").spec.chart.spec.version) += "-policy-probe"' "$release"
          kustomize build "$target" > rendered.yaml
          conftest test --combine --policy ${../policy/flux.rego} rendered.yaml
        done
        touch "$out"
      '';
  };
}
