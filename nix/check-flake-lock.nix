{inputs, ...}: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: {
    checks.flake-lock-hygiene = inputs.dvnpkgs.lib.hygiene.mkFlakeLockCheck {
      inherit inputs lib pkgs;
      flakeLockPath = ../flake.lock;
      standaloneCachedInputs = [
        "albedo"
        "determinate"
        "dvnpkgs"
        "lanzaboote"
        "llm-agents"
        "nix-amd-ai"
        "system-manager"
        "tg"
      ];
    };
  };
}
