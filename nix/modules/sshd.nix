_: {
  flake = {
    nixosModules.sshd = {
      services.openssh = {
        enable = true;
        settings = {
          KbdInteractiveAuthentication = false;
          PasswordAuthentication = false;
        };
      };
    };

    darwinModules.sshd = {
      services.openssh.enable = true;
    };
  };
}
