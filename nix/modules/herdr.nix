_: {
  flake.homeModules.herdr = {
    lib,
    pkgs,
    ...
  }: let
    # Backport NixOS/nixpkgs@df2d8721f434 for Clang 23 on generated zig2.c.
    zigFlag = lib.cmakeFeature "CMAKE_C_FLAGS" "-Wno-error=incompatible-pointer-types";
    needsFix =
      pkgs.stdenv.hostPlatform.isDarwin
      && pkgs.zig_0_16.version == "0.16.0"
      && !(builtins.elem zigFlag pkgs.zig_0_16.cmakeFlags);
  in {
    programs.herdr = {
      enable = true;
      package = lib.mkIf needsFix (pkgs.herdr.override {
        zig_0_16 = pkgs.zig_0_16.overrideAttrs (old: {
          cmakeFlags = old.cmakeFlags ++ [zigFlag];
        });
      });
      mutableSettings = true;

      settings = {
        onboarding = false;
      };
    };
  };
}
