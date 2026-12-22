_: {
  flake.nixosModules.lavaridge = {
    services.displayManager.gdm.autoSuspend = false;
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (action.id === "org.gnome.displaymanager.displayfactory.manage-user-displays" &&
            subject.user === "gnome-remote-desktop" &&
            subject.system_unit === "gnome-remote-desktop.service")
          return polkit.Result.YES;
      });
    '';

    systemd.services.gnome-remote-desktop = {
      after = ["tailscaled.service"];
      wantedBy = ["graphical.target"];
      serviceConfig.RestrictNetworkInterfaces = "lo tailscale0";
    };
  };
}
