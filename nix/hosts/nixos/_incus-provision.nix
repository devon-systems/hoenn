{
  name,
  displayName,
}: {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
  in {
    packages = lib.optionalAttrs isLinux {
      "${name}-create" = pkgs.writeShellApplication {
        name = "${name}-create";
        runtimeInputs = [pkgs.incus.client pkgs.coreutils];
        text = ''
          # Check access before interpreting an instance lookup failure as absence.
          incus query /1.0 >/dev/null
          if incus info ${lib.escapeShellArg name} >/dev/null 2>&1; then
            echo ${lib.escapeShellArg "${displayName} already exists; refusing to replace it."} >&2
            exit 1
          fi
          incus init images:nixos/unstable ${lib.escapeShellArg name} --vm --profile ${lib.escapeShellArg name}
          incus start ${lib.escapeShellArg name}
          for attempt in $(seq 1 60); do
            if incus exec ${lib.escapeShellArg name} -- true 2>/dev/null; then
              break
            fi
            if [ "$attempt" -eq 60 ]; then
              echo ${lib.escapeShellArg "${displayName} guest agent did not become ready."} >&2
              exit 1
            fi
            sleep 2
          done
          echo ${lib.escapeShellArg "${displayName} is running NixOS. Enroll keys/root_${name}.pub and keys/aly_${name}.pub, then switch with:"}
          echo ${lib.escapeShellArg "  sudo incus exec ${name} -- nixos-rebuild switch --flake github:devon-systems/hoenn#${name}"}
        '';
      };
    };
  };
}
