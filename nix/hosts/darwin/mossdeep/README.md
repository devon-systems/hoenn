# Mossdeep

Mac Studio with an Apple M5 Max and 36 GB of unified memory. Mossdeep shares Fortree’s nix-darwin workstation profile and local Qwen server.

## Enrollment

- Capture the hardware report on Mossdeep with `nix run --inputs-from . dvnpkgs#generate-host-readmes -- --capture-darwin mossdeep`.
- Add Mossdeep’s user and host SSH public keys as `keys/aly_mossdeep.pub` and `keys/root_mossdeep.pub`, then run `just sops-rekey`. Switch from `opencodeBase` to `opencode` for Kanto and add `kubernetes` and `himalaya`.
- Register Mossdeep’s own Syncthing device and WireGuard peer and provision their secrets before enabling `syncthing` and `wireguardHoenn`.
