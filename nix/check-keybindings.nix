_: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: let
    keybindingsSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../scripts/_keybindings.py
        ../scripts/generate-hyprland-keybindings.py
        ../scripts/generate-niri-keybindings.py
        ../scripts/generate-sway-keybindings.py
        ./modules/hyprland/README.md
        ./modules/hyprland/config.lua
        ./modules/hyprland/noctalia.lua
        ./modules/niri/README-dux.md
        ./modules/niri/README.md
        ./modules/niri/config.kdl
        ./modules/niri/dux.kdl
        ./modules/niri/noctalia.kdl
        ./modules/sway/README.md
        ./modules/sway/config
      ];
    };
  in {
    checks.keybinding-docs =
      pkgs.runCommand "keybinding-docs" {
        nativeBuildInputs = [pkgs.python3];
      } ''
        cd ${keybindingsSource}
        python3 scripts/generate-niri-keybindings.py --check
        python3 scripts/generate-sway-keybindings.py --check
        python3 scripts/generate-hyprland-keybindings.py --check
        touch "$out"
      '';
  };
}
