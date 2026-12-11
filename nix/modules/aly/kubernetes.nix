{inputs, ...}: {
  flake.homeModules.aly = {
    config,
    pkgs,
    self,
    ...
  }: {
    imports = [inputs.sops-nix.homeManagerModules.sops];

    sops = {
      age.sshKeyPaths = ["${config.home.homeDirectory}/.ssh/id_ed25519"];

      secrets = {
        kube-hoenn = {
          key = "";
          sopsFile = self.lib.repoFile "secrets/kube-hoenn.yaml";
        };

        kube-sinnoh = {
          key = "";
          sopsFile = self.lib.repoFile "secrets/kube-sinnoh.yaml";
        };

        kube-johto = {
          key = "";
          sopsFile = self.lib.repoFile "secrets/kube-johto.yaml";
        };

        kube-kanto = {
          key = "";
          sopsFile = self.lib.repoFile "secrets/kube-kanto.yaml";
        };
      };
    };

    home.packages = [pkgs.kubectl];

    programs.kubeswitch = {
      enable = true;

      settings = {
        kind = "SwitchConfig";
        version = "v1alpha1";
        kubeconfigStores = [
          {
            kind = "filesystem";
            kubeconfigName = "*";
            showPrefix = false;
            paths = [
              config.sops.secrets.kube-hoenn.path
              config.sops.secrets.kube-sinnoh.path
              config.sops.secrets.kube-johto.path
              config.sops.secrets.kube-kanto.path
              "${config.home.homeDirectory}/.kube"
            ];
          }
        ];
      };
    };
  };
}
