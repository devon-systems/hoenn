{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.flatpak = {
    imports = [
      inputs.nix-flatpak.nixosModules.nix-flatpak
      self.nixosModules.xdgPortal
    ];

    services.flatpak = {
      enable = true;

      update.auto.enable = true;
    };
  };
}
