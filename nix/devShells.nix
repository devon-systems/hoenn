_: {
  perSystem = {
    inputs',
    pkgs,
    ...
  }: {
    devShells.default = pkgs.mkShell {
      packages = [
        inputs'.blzrd.packages.blzrd
        inputs'.dvnpkgs.packages.dvn-k8s
        inputs'.dvnpkgs.packages.dvn-sops
        pkgs.age
        pkgs.fluxcd
        pkgs.git
        pkgs.just
        pkgs.kubectl
        pkgs.kubernetes-helm
        pkgs.kustomize
        pkgs.nh
        pkgs.nixd
        pkgs.python3
        pkgs.sops
        pkgs.ssh-to-age
      ];

      shellHook = ''
        export FLAKE="." NH_FLAKE="."
        echo "👋 Welcome to the hoenn devShell!"
      '';
    };
  };
}
