_: {
  perSystem = {pkgs, ...}: {
    packages.dewford-create = pkgs.writeShellApplication {
      name = "dewford-create";
      runtimeInputs = [pkgs.incus.client pkgs.coreutils];
      text = ''
        # Check access before interpreting an instance lookup failure as absence.
        incus query /1.0 >/dev/null
        if incus info dewford >/dev/null 2>&1; then
          echo 'Dewford already exists; refusing to replace it.' >&2
          exit 1
        fi
        incus init images:nixos/unstable dewford --vm --profile dewford
        incus start dewford
        for attempt in $(seq 1 60); do
          if incus exec dewford -- true 2>/dev/null; then
            break
          fi
          if [ "$attempt" -eq 60 ]; then
            echo 'Dewford guest agent did not become ready.' >&2
            exit 1
          fi
          sleep 2
        done
        echo 'Dewford is running NixOS. Enroll keys/root_dewford.pub and keys/aly_dewford.pub, then switch with:'
        echo '  sudo incus exec dewford -- nixos-rebuild switch --flake github:devon-systems/hoenn#dewford'
      '';
    };
  };
}
