_: {
  flake.nixosModules.headless = {lib, ...}: {
    documentation.man.cache = {
      # NixOS enables the man-db cache by default; skip it on headless hosts to save RAM and rebuild time.
      enable = lib.mkForce false;
      generateAtRuntime = false;
    };

    systemd.enableEmergencyMode = false;

    # gtk+3 (via tuned) and gtk4 (via ripgrep-all -> ffmpeg -> sdl3 -> zenity) are pulled transitively.
    system.forbiddenDependenciesRegexes = [
      "chromium"
      "electron"
      "firefox"
      "qtbase"
      "texlive"
      "webkitgtk"
    ];
  };
}
