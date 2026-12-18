{inputs, ...}: {
  flake = {
    nixosModules.helium = {
      imports = [inputs.helium-browser.nixosModules.default];

      programs.helium.enable = true;
    };

    darwinModules.helium = {
      homebrew.casks = ["helium-browser"];
    };
  };
}
