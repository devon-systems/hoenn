{self, ...}: {
  # Hash a single repository file into the Nix store so unrelated repo edits
  # do not invalidate host derivations.
  flake.lib.repoFile = path:
    builtins.path {
      path = self + "/${path}";
      name = baseNameOf path;
    };
}
