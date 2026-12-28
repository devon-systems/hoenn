_: {
  flake.nixosModules.mauville = {
    # Keep the former DynamicUser state directory and its SQLite WAL together.
    systemd.tmpfiles.rules = [
      "d /var/lib/private/hoenn-dashboard 0700 nobody nogroup -"
    ];
  };
}
