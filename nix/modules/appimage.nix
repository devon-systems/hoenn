{inputs, ...}: {
  flake.nixosModules.appimage = {
    lib,
    pkgs,
    ...
  }: {
    programs.appimage = {
      enable = true;
      binfmt = true;
      package = let
        upstreamAppimageRun = pkgs.appimage-run;
        uruntimeRunner = inputs.dvnpkgs.packages.${pkgs.stdenv.hostPlatform.system}.appimage-uruntime-run;
        anylinuxAwareAppimageRun =
          pkgs.runCommand "appimage-run" {
            nativeBuildInputs = [pkgs.makeBinaryWrapper];
          } ''
            mkdir -p "$out/bin"
            makeBinaryWrapper ${lib.getExe uruntimeRunner} "$out/bin/appimage-run" \
              --set UPSTREAM_APPIMAGE_RUN ${lib.escapeShellArg (lib.getExe upstreamAppimageRun)}
          '';
      in
        upstreamAppimageRun.overrideAttrs (previous: {
          extraInstallCommands =
            (previous.extraInstallCommands or "")
            + ''
              rm "$out/bin/appimage-run"
              ln --symbolic ${anylinuxAwareAppimageRun}/bin/appimage-run "$out/bin/appimage-run"
            '';
        });
    };
  };
}
