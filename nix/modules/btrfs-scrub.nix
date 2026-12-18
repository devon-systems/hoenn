_: {
  flake.nixosModules.btrfsScrub = {
    config,
    lib,
    ...
  }: {
    services.btrfs.autoScrub.enable = lib.any (fs: fs.fsType == "btrfs") (lib.attrValues config.fileSystems);
  };
}
