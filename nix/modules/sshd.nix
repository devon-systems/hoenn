_: {
  flake = {
    nixosModules.sshd = {
      key = "hoenn.nixosModules.sshd";

      services.openssh = {
        enable = true;
        settings = {
          KbdInteractiveAuthentication = false;
          PasswordAuthentication = false;
        };
      };
    };

    darwinModules.sshd = {
      key = "hoenn.darwinModules.sshd";
      services.openssh.enable = true;
    };
  };
}
