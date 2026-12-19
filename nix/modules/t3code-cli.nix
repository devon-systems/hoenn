{self, ...}: {
  flake = {
    homeModules.t3codeCli = {
      imports = [self.homeModules.bun];

      programs.bun.packages = ["t3@latest"];
    };

    nixosModules.t3codeCli = {pkgs, ...}: {
      imports = [self.nixosModules.nixLd];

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
