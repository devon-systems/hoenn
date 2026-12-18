_: {
  flake.nixosModules.mauville = {
    systemd.tmpfiles.rules = ["d /mnt/Storage/ROMs 0755 aly users -"];
    home-manager.users.aly.hoenn.syncthing.folders.roms = {
      enable = true;
      path = "/mnt/Storage/ROMs";
    };
  };
}
