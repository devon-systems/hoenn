_: {
  flake.homeModules.aly = {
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
