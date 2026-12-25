{self, ...}: {
  flake = {
    homeModules.t3codeCli = {
      imports = [self.homeModules.bun self.homeModules.t3Metrics];

      programs.bun.packages = ["t3@latest"];
      xdg.configFile."systemd/user/t3code.service.d/hoenn-metrics.conf".text = ''
        [Service]
        Environment=T3CODE_OTLP_METRICS_URL=${self.lib.t3MetricsUrl}
      '';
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
