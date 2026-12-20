# Hoenn

Validate changes with `nix fmt`, `nix flake check`, and `just check-k8s` (for `k8s/`).
Comin reconciles hosts and Flux reconciles Kubernetes from `master`; never deploy, copy store paths, restart deployment services, or `kubectl apply` manually unless explicitly requested.
Edit secrets with `just sops-edit` and rekey after `keys/` changes with `just sops-rekey`.
