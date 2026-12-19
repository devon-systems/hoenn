# Devon Systems style guide

This guide sets the repository layout and code architecture shared across `devon-systems` repositories. Sections on hosts, packages, or Kubernetes apply only to repositories that contain those layers.

## Repository layout

```text
nix/
├── hosts/<platform>/<host>/  Host config, hardware state, host README
├── modules/                  Feature modules
└── packages/<name>/          Exported packages
k8s/                          Flux Kustomizations, workloads, charts, cluster secrets
terraform/                    OpenTofu configuration
secrets/                      SOPS host and infrastructure secrets
keys/                         Public SSH and age recipient keys
policy/                       Conftest Rego policies
scripts/                      Maintenance and CI scripts
docs/                         Operational runbooks
```

- Name files and directories in `kebab-case`, and use `nixos`, `darwin`, or `system-manager` for `<platform>`.
- Prefix internal Nix helpers with `_`, such as `_config.nix` or `_package.nix`. `import-tree` skips `_`-prefixed files, so feature modules import them with relative paths.
- Keep repository boundaries separate. Shared packages live in `dvnpkgs`, shared network inventories live in dedicated modules repos like `wg-hoenn`, and shared buckets and Tailscale ACLs live in `infra`. Deployment repos own host configs, secrets, firewall rules, and workloads.

## Flake setup

Keep `flake.nix` limited to `inputs`, `nixConfig`, `sharedPackageSets`, and `flake-parts.lib.mkFlake` with `inputs.import-tree ./nix`. Put all modules, packages, shells, checks, and hosts under `nix/`.

- Build `sharedPackageSets` once for `x86_64-linux` and `aarch64-darwin` with `config.allowUnfree = true` and the repository overlay. Pass `sharedPackageSets` through `specialArgs` and reuse it in `perSystem` and each host's `nixpkgs.pkgs`.
- Follow root `nixpkgs`, `flake-parts`, `import-tree`, `home-manager`, and `treefmt-nix` on utility and module inputs when compatible. Keep standalone package flakes like `dvnpkgs` and `llm-agents` independent when their packages rely on their own lockfile.
- Declare custom flake module classes like `darwinModules` and `systemModules` in `nix/configurations.nix` as `lib.types.lazyAttrsOf lib.types.deferredModule`.
- Define `flake.lib.repoFile` in `nix/lib.nix` with `builtins.path` and load single files such as secrets and public keys through `repoFile`. Hashing one file at a time stops unrelated edits from invalidating host derivations.

## Nix modules

### File layout and naming

- Place single-file features at `nix/modules/<feature>.nix`. Use `nix/modules/<feature>/default.nix` with `_`-prefixed helpers when a feature needs patches, data files, or split files.
- Keep all platform variants of one feature together under matching `camelCase` exports across `nixosModules`, `darwinModules`, `homeModules`, and `systemModules`. For example, `nix/modules/signal-desktop.nix` exports `homeModules.signalDesktop` and `darwinModules.signalDesktop`.

### Explicit dependencies and module keys

Every module imports its direct feature dependencies. Never rely on a host to import a prerequisite alongside a feature.

- **Option and service providers.** Import any module that declares custom options, imports an external flake module, or supplies a required service, such as `bun`, `appherder`, `sops`, `neovim`, `homeManager`, `wireguardHoenn`, and `fish`.
- **Silent enablement providers.** Built-in options like `homebrew.casks`, `homebrew.brews`, `homebrew.masApps`, and `programs.nix-ld.libraries` evaluate without error when their parent service is off. Import `darwinModules.homebrew`, `darwinModules.mas`, and `nixosModules.nixLd` from modules that set those options.

Because `flake.*Modules` uses `lib.types.deferredModule`, flake-parts emits anonymous attrsets with no `key`. Duplicate imports fail on repeated option declarations or duplicate list values like `sops.age.sshKeyPaths` and `home.sessionPath`.

1. Set `key = "<repo>.<class>.<name>";` on every provider module that other modules import.
2. When one exported module spans multiple auto-imported files, give each file a distinct `key`, such as `"<repo>.homeModules.syncthing.options"` and `"<repo>.homeModules.syncthing.service"`. Shared keys across split files cause `lib.evalModules` to drop the second file.
3. Capture `self` from the outer flake-parts arguments rather than `specialArgs` or `extraSpecialArgs`.

```nix
# nix/modules/bun.nix
_: {
  flake.homeModules.bun = {lib, ...}: {
    key = "hoenn.homeModules.bun";
    options.programs.bun.packages = lib.mkOption {
      type = lib.types.listOf lib.types.nonEmptyStr;
      default = [];
    };
    config.programs.bun.enable = true;
  };
}

# nix/modules/claude-code.nix
{self, ...}: {
  flake.homeModules.claudeCode = {
    imports = [self.homeModules.bun];
    programs.bun.packages = ["@anthropic-ai/claude-code@latest"];
    programs.claude-code.enable = true;
  };
}
```

### Optional integrations

Guard optional reads from another module with `or false` instead of importing that module or assuming its options exist:

```nix
cominPort =
  if config.services.comin.enable or false
  then config.services.comin.exporter.port
  else null;
```

### Module boundaries

- **Keep OS and Home Manager modules separate.** OS modules do not auto-import undeclared `homeModules.*` modules. Each host declares both explicitly. The narrow exception is a host bridge that passes host-owned secrets into a user service. For example, `syncthing/host.nix` passes SOPS certificate paths into `homeModules.syncthing`.
- **Keep host contracts out of feature modules.** Primary user creation, swap devices, filesystems, and hostnames belong to the host. `zswap` requires any swap device from either `swap.nix` or `incus-guest.nix`, and `macosDefaults` relies on `system.primaryUser`. NixOS and nix-darwin assertions catch omissions loudly.
- **Keep custom options minimal.** Prefer direct feature modules over boilerplate `enable` options when importing the module already turns the feature on. Add custom options only for per-host parameters or shared lists, namespaced under `<repo>.*`.

## Host composition

Declare rather than lump. Do not create shared profile modules, `_module.args.features` lists, or catch-all user bundles.

- List every OS module and every Home Manager module flat in `nix/hosts/<platform>/<host>/default.nix` with `with self.<class>; [ ... ]`.
- Keep external flake modules like `inputs.determinate.nixosModules.default` and `inputs.disko.nixosModules.disko` inline in the host list.
- Place host-only files like `facter.json`, `facter.nix`, `system-profiler.json`, `disko.nix`, and host services beside `default.nix`, extending `flake.<class>.<host>`.

## Packages, checks, and Kubernetes layout

- Define exported packages in `nix/packages/<name>/default.nix` under `perSystem.packages`, guarded by `lib.optionalAttrs (lib.hasSuffix "-linux" system)` or `(lib.hasSuffix "-darwin" system)` so cross-platform evaluations do not force `pkgs`.
- Store upstream versions and hashes in `sources.json` alongside `_package.nix` and `_unwrapped.nix`.
- Wrap Nix-packaged shell tools with `pkgs.writeShellApplication` and explicit `runtimeInputs`.
- Keep flake checks in `perSystem.checks` and domain-focused `nix/check-*.nix` files. Put formatter and linter configuration in `nix/treefmt.nix` and Rego policies in `policy/`.
- Keep Flux Kustomizations in `k8s/flux-system/` and one workload per directory in `k8s/<app>/`. Leave `k8s/flux-system/gotk-components.yaml` unmodified.
- Comment why rather than what.
