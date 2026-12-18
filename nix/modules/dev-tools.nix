{
  flake.nixosModules.devTools = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      file
      gcc
      gnumake
      pkg-config
      rsync
    ];
  };
}
