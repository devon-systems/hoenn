{sharedPackageSets, ...}: {
  flake = {
    nixosModules.nixpkgs.nixpkgs.pkgs = sharedPackageSets.x86_64-linux;

    darwinModules.nixpkgs.nixpkgs = {
      hostPlatform = "aarch64-darwin";
      pkgs = sharedPackageSets.aarch64-darwin;
    };
  };
}
