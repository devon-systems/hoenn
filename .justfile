# List all recipes
_default:
    @printf '\033[1;36mnixcfg recipes\033[0m\n\n'
    @printf '\033[1;33mUsage:\033[0m just <recipe> [args...]\n\n'
    @just --list --list-heading $'Available recipes:\n\n'

# Update flake inputs
[group('flake')]
update *inputs:
    nix flake update {{ inputs }} --commit-lock-file

# Derive a local age key from ~/.ssh/id_ed25519
# Its age recipient must already be in .sops.yaml.
[group('secrets')]
sops-bootstrap:
    dvn-sops bootstrap

# Regenerate SOPS recipients and re-encrypt host and Kubernetes secrets
[group('secrets')]
sops-rekey:
    dvn-sops rekey --flux

# Edit a SOPS secret, such as tailscale.yaml
[group('secrets')]
[positional-arguments]
sops-edit FILE:
    #!/usr/bin/env bash
    set -euo pipefail
    case "$1" in
        secrets/*|k8s/secrets/*) sops "$1" ;;
        *) sops "secrets/$1" ;;
    esac

cluster := "hoenn"

# Render and validate Flux targets and local Helm releases
[group('kubernetes')]
check-k8s:
    nix run .#check-k8s

# Reconcile a Flux Kustomization in this repository's cluster
[group('kubernetes')]
[positional-arguments]
reconcile name="flux-system":
    flux --context "{{cluster}}" reconcile kustomization "$1" --with-source

# Show reconciliation status in this repository's cluster
[group('kubernetes')]
flux-status:
    flux --context "{{cluster}}" get all --all-namespaces

# Fetch a server kubeconfig and name its context after this repository
[group('kubernetes')]
[positional-arguments]
kubeconfig host api_address:
    dvn-k8s kubeconfig --cluster "{{cluster}}" --host "$1" --api-address "$2"

# Bootstrap the checked-in Flux version with an age identity and Git SSH key
[group('kubernetes')]
[positional-arguments]
flux-bootstrap AGE_KEY_FILE SSH_KEY_FILE:
    dvn-k8s flux-bootstrap --cluster "{{cluster}}" --age-key "$1" --ssh-key "$2"

# Reset launchpad to force it to reindex Applications
[group('desktop')]
[macos]
reset-launchpad:
    defaults write com.apple.dock ResetLaunchPad -bool true
    killall Dock
