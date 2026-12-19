{sharedPackageSets, ...}: {
  flake = {
    nixosModules.nixpkgs.nixpkgs.pkgs = sharedPackageSets.x86_64-linux;

    darwinModules.nixpkgs.nixpkgs = {
      hostPlatform = "aarch64-darwin";
      pkgs = sharedPackageSets.aarch64-darwin;
    };

    systemModules.nixpkgs = {lib, ...}: {
      # Reuse sharedPackageSets instead of system-manager's own nixpkgs instantiation.
      _module.args.pkgs = lib.mkForce sharedPackageSets.x86_64-linux;
      nixpkgs.hostPlatform = "x86_64-linux";
    };
  };
}
