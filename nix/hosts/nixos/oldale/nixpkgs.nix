{sharedPackageSets, ...}: {
  flake.nixosModules.oldale.nixpkgs.pkgs = sharedPackageSets.x86_64-linux;
}
