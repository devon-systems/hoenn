{sharedPackageSets, ...}: {
  flake.nixosModules.dewford.nixpkgs.pkgs = sharedPackageSets.x86_64-linux;
}
