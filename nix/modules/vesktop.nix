{self, ...}: {
  flake = {
    homeModules.vesktop = {
      lib,
      pkgs,
      ...
    }: {
      programs.vesktop = {
        enable = true;
        package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin null;
        mutableSettings = true;

        vencord = {
          mutableSettings = true;

          settings = {
            autoUpdate = true;
            autoUpdateNotification = false;
            disableMinSize = true;
            notifyAboutUpdates = false;

            plugins = {
              AlwaysTrust.enabled = true;
              BetterFolders.enabled = true;
              BlurNSFW.enabled = true;
              ClearURLs.enabled = true;
              FakeNitro.enabled = true;
              PinDMs.enabled = true;
              WebKeybinds.enabled = true;
              WebScreenShareFixes.enabled = true;
            };

            useQuickCss = true;
          };

          useSystem = true;
        };

        settings = {
          arRPC = true;
          checkUpdates = false;
          enableSplashScreen = false;
        };
      };
    };

    darwinModules.vesktop = {
      imports = [self.darwinModules.homebrew];
      homebrew.casks = ["vesktop"];
    };
  };
}
