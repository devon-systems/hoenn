_: {
  perSystem = {pkgs, ...}: {
    packages.oldale-create = pkgs.writeShellApplication {
      name = "oldale-create";
      runtimeInputs = [pkgs.incus.client pkgs.coreutils];
      text = ''
        # Check access before interpreting an instance lookup failure as absence.
        incus query /1.0 >/dev/null
        if incus info oldale >/dev/null 2>&1; then
          echo 'Oldale already exists; refusing to replace it.' >&2
          exit 1
        fi
        incus init images:nixos/unstable oldale --vm --profile oldale
        incus start oldale
        for attempt in $(seq 1 60); do
          if incus exec oldale -- true 2>/dev/null; then
            break
          fi
          if [ "$attempt" -eq 60 ]; then
            echo 'Oldale guest agent did not become ready.' >&2
            exit 1
          fi
          sleep 2
        done
        echo 'Oldale is running NixOS. Enroll keys/root_oldale.pub and keys/aly_oldale.pub, then switch with:'
        echo '  sudo incus exec oldale -- nixos-rebuild switch --flake github:devon-systems/hoenn#oldale'
      '';
    };
  };
}
