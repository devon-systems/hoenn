_: {
  flake.nixosModules.lavaridge = {
    config,
    lib,
    self,
    ...
  }: let
    syncthingCert = config.sops.secrets.syncthing-cert.path;
    syncthingKey = config.sops.secrets.syncthing-key.path;
  in {
    sops.secrets = {
      syncthing-cert = {
        sopsFile = self + "/secrets/syncthing-lavaridge.yaml";
        key = "cert";
        owner = "aly";
      };

      syncthing-key = {
        sopsFile = self + "/secrets/syncthing-lavaridge.yaml";
        key = "key";
        owner = "aly";
      };
    };

    home-manager.users.aly = {
      imports = [self.homeModules.syncthing];

      services.syncthing.settings = let
        handheld = "Anbernic RG DS Plus";
        systems = {
          gb = {
            label = "Game Boy";
            extensions = ["gb"];
            exclude = ["/Dangan GB.gb" "/Hermano.gb" "/Thin Ice Rescue.gb"];
          };
          gbc = {
            label = "Game Boy Color";
            extensions = ["gbc" "gb"];
            exclude = ["/FlappyBird.gbc" "/Himes Quest.gbc" "/Tobu Tobu Girl Deluxe.gbc"];
          };
          gba = {
            label = "Game Boy Advance";
            extensions = ["gba"];
            exclude = ["/Apotris.zip" "/Goodboy Galaxy DEMO.zip" "/Inky And The Alien Aquarium DEMO.gba"];
          };
          snes = {
            label = "Super Nintendo";
            extensions = ["sfc" "smc"];
            exclude = ["/Dottie Flowers.zip" "/Supercooked!.zip"];
          };
          nds = {
            label = "Nintendo DS games";
            extensions = ["zip" "nds" "7z" "sav"];
            exclude = [];
          };
        };
      in {
        devices.${handheld}.id = "LYRKKNL-3QWAL5J-TMFP23M-PRFMVRU-UWHHSGA-HYCCMQY-Q6RDNBE-M66LTQU";
        folders = lib.mapAttrs' (system: spec: let
          path = "/home/aly/ROMs/roms/${system}";
          extensions = spec.extensions ++ lib.optionals (system != "nds") ["zip" "7z" "sav" "srm" "rtc"];
        in
          lib.nameValuePair path {
            inherit path;
            inherit (spec) label;
            id = "anbernic-${system}";
            devices = [handheld];
            type = "sendreceive";
            ignorePerms = true;
            ignorePatterns = spec.exclude ++ map (ext: "(?i)!*.${ext}") extensions ++ ["*"];
          })
        systems;
      };

      hoenn.syncthing = {
        enable = true;
        cert = syncthingCert;
        key = syncthingKey;

        folders = {
          roms.enable = true;
          sync.enable = true;
        };
      };
    };
  };
}
