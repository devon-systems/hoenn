_: {
  flake.homeModules.astral = {pkgs, ...}: {
    home.packages = with pkgs; [
      python3
    ];

    programs = {
      ruff.enable = true;
      ty.enable = true;

      uv = {
        enable = true;

        python.versions = [
          "3.14"
          "3.15"
        ];
      };
    };
  };
}
