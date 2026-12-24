{
  inputs,
  self,
  ...
}: {
  perSystem = {
    pkgs,
    lib,
    system,
    ...
  }:
    lib.optionalAttrs (system == "x86_64-linux") {
      packages.hoenn-dashboard = let
        src = ../../../../../dashboard;
        deps = pkgs.stdenvNoCC.mkDerivation {
          name = "hoenn-dashboard-deps";
          src = lib.fileset.toSource {
            root = src;
            fileset = lib.fileset.unions [(src + "/package.json") (src + "/bun.lock")];
          };
          nativeBuildInputs = [pkgs.bun pkgs.cacert];
          buildCommand = ''
            export HOME=$TMPDIR
            cp $src/{package.json,bun.lock} .
            bun install --frozen-lockfile --ignore-scripts
            mv node_modules $out
          '';
          outputHashMode = "recursive";
          outputHash = "sha256-bjywr4C7o/PXWzUrsG6z9l8Db4A5JwAHKr3FZUBII5s=";
        };
      in
        pkgs.runCommand "hoenn-dashboard" {nativeBuildInputs = [pkgs.nodejs pkgs.bun];} ''
          cp -r ${src} app
          chmod -R u+w app
          cd app
          cp -r ${deps} node_modules
          chmod -R u+w node_modules
          patchShebangs node_modules
          bun run format:check
          bun run lint
          bun run typecheck
          bun run build
          mkdir $out
          cp -r dist server.ts $out/
        '';
    };
  flake.nixosModules.mauville = {pkgs, ...}: {
    systemd.services.hoenn-dashboard = {
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];
      environment.BIND_ADDRESS = inputs.wg-hoenn.lib.network.nodes.mauville.address;
      serviceConfig = {
        ExecStart = "${pkgs.bun}/bin/bun ${self.packages.x86_64-linux.hoenn-dashboard}/server.ts";
        Restart = "on-failure";
        RestartSec = 5;
        DynamicUser = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };
  };
}
