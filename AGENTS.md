# Hoenn

Validate changes with `nix fmt`, `nix flake check`, and `just check-k8s` (for `k8s/`).

Comin reconciles NixOS hosts and Flux reconciles Kubernetes from `master`; never deploy, copy store paths, restart deployment services, or `kubectl apply` manually unless explicitly requested.

Nix-darwin and system-manager hosts must be manually deployed via blzrd if online.

Edit secrets with `just sops-edit` and rekey after `keys/` changes with `just sops-rekey`.
