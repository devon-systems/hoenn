{
  inputs,
  self,
  ...
}: {
  flake = {
    nixosModules.helium = {
      imports = [inputs.helium-browser.nixosModules.default];

      programs.helium.enable = true;
    };

    darwinModules.helium = {
      imports = [self.darwinModules.homebrew];
      homebrew.casks = ["helium-browser"];
    };
  };
}
