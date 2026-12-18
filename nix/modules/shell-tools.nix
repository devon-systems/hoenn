{
  flake.homeModules.shellTools = {pkgs, ...}: {
    home.packages = with pkgs; [
      age
      duf
      dust
      jq
      just
      yq
    ];
  };
}
