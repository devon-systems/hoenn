{self, ...}: {
  flake = {
    homeModules.grokBot = {
      lib,
      pkgs,
      ...
    }: let
      feedArch = {
        aarch64-linux = "arm64";
        x86_64-linux = "x64";
      };
      inherit (pkgs.stdenv.hostPlatform) system;
    in {
      imports = [self.homeModules.appherder];

      # Name=Grok Bot in the AppImage desktop file, so the managed name is grok_bot.
      programs.appherder = lib.mkIf (builtins.hasAttr system feedArch) {
        enable = true;

        apps.grok_bot = {
          source = {
            type = "json";
            url = "https://api2.cursor.sh/updates/api/download/stable/linux-${feedArch.${system}}/sand";
            version_key = "version";
            url_key = "downloadUrl";
          };

          # The AppImage replaces itself unless this is set. Appherder owns updates.
          env.SAND_DISABLE_UPDATES = "1";
        };
      };
    };
  };
}
