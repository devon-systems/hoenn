{
  lib,
  self,
  ...
}: let
  keys = lib.pipe (builtins.readDir ../../keys) [
    builtins.attrNames
    (lib.filter (file: lib.hasPrefix "aly_" file && lib.hasSuffix ".pub" file))
    (map (file: self.lib.repoFile "keys/${file}"))
  ];
  module = sshdModule: {
    imports = [sshdModule];
    users.users = {
      aly.openssh.authorizedKeys.keyFiles = keys;
      root.openssh.authorizedKeys.keyFiles = keys;
    };
  };
in {
  flake = {
    nixosModules.authorizedKeys = module self.nixosModules.sshd;
    darwinModules.authorizedKeys = module self.darwinModules.sshd;
  };
}
