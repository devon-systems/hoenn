---
name: nix
description: Use Nix over apt, dnf, or brew for installing packages, adding tools, dev environments, and missing binaries when nix is available.
---

# Nix

When `nix` is on `PATH`, prefer ephemeral Nix shells over `apt`, `dnf`, `brew`, global `pip`/`npm`/`cargo install`, or `curl | sh`. Nix provides runtimes and system tools; language package managers (`npm`, `uv`, `pip`, `cargo`) manage project dependencies inside that shell.

## Commands

Use the modern flake CLI (`nix shell`, `nix run`, `nix develop`, `nix build`, `nix profile add`), not legacy `nix-shell`, `nix-env`, or `nix-build`. If flakes are disabled, pass `--extra-experimental-features 'nix-command flakes'`.

Always pass `-c` (or `--command`) to `nix shell` and `nix develop` so they run non-interactively instead of hanging on an interactive shell. `-c` executes a command and its arguments directly; wrap shell pipelines or chained commands in `sh -c`.

```bash
nix run nixpkgs#ripgrep -- pattern src/
nix shell nixpkgs#jq -c jq . file.json
nix shell nixpkgs#nodejs -c sh -c 'npm ci && npm test'
nix develop -c just test
```

## Finding packages

Most tools match their binary name (`nixpkgs#jq`, `nixpkgs#ripgrep`, `nixpkgs#python3`, `nixpkgs#nodejs`, `nixpkgs#go`). Some differ (for example `git-delta` for `delta`, `yq-go` for `yq`, `procps` for `watch`, `awscli2` for `aws`, and `nixpkgs#cargo nixpkgs#rustc` for Rust).

When a package name is unclear or missing:

1. Search with the `nixos` MCP tools if available, or run `nix search nixpkgs <name>`.
2. Try an upstream flake (`nix run github:<owner>/<repo>`) or `github:NixOS/nixpkgs/nixos-unstable#<pkg>`.
3. As a last resort, run a language package manager inside `nix shell` (never `curl | sh`).

## Project environments and installs

Prefer ephemeral `nix shell` and `nix run` for one-off tools, and `nix develop -c <cmd>` when a `flake.nix` exists. Use `nix profile add nixpkgs#<pkg>` only when the user explicitly asks for a permanent install.
