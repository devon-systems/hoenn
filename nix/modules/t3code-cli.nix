_: {
  flake = {
    homeModules.t3codeCli = {
      programs.bun.packages = ["t3@latest"];
    };

    nixosModules.t3codeCli = {pkgs, ...}: {
      programs.nix-ld.libraries = with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        dbus
        expat
        glib
        libgbm
        libx11
        libxcb
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxkbcommon
        libxrandr
        nspr
        nss
        systemd
      ];
    };
  };
}
