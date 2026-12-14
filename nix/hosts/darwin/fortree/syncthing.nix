_: {
  flake.darwinModules.fortree.home-manager.users.aly = {
    config,
    pkgs,
    ...
  }: {
    services.syncthing.package = import ./_local-daemon.nix {
      inherit pkgs;
      package = pkgs.syncthing;
      name = "syncthing";
      directory = "${config.home.homeDirectory}/Library/Application Support/Hoenn/Syncthing";
      beforeCopy = ''
        if [[ ''${1:-} != serve ]]; then
          exec ${pkgs.syncthing}/bin/syncthing "$@"
        fi
      '';
    };
  };
}
