_: {
  flake.darwinModules.tailscale = {pkgs, ...}: let
    package = pkgs.tailscale;
    executable = "${package}/bin/.tailscaled-wrapped";
    directory = "/private/var/run/hoenn-tailscale";
    # Keep nixpkgs' PATH setup and argv[0] handling for the multicall binary.
    wrapper = pkgs.runCommand "tailscaled-wrapper" {} ''
      mkdir -p "$out/bin"
      substitute ${package}/bin/tailscaled "$out/bin/tailscaled" \
        --replace-fail "${executable}" "${directory}/tailscaled"
      chmod +x "$out/bin/tailscaled"
    '';
  in {
    key = "hoenn.darwinModules.tailscale.darwin";

    services.tailscale.package = import ../_darwin-local-daemon.nix {
      inherit pkgs package executable directory;
      name = "tailscaled";
      beforeCopy = ''
        if [[ ''${0##*/} == tailscale ]]; then
          exec ${package}/bin/tailscale "$@"
        fi
      '';
      launch = ''exec ${wrapper}/bin/tailscaled "$@"'';
    };
  };
}
