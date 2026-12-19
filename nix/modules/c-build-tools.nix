_: {
  flake.nixosModules.cBuildTools = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      file
      gcc
      gnumake
      pkg-config
    ];
  };
}
