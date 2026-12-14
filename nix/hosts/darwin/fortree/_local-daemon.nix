# macOS may identify a hardlinked daemon by its /nix/store/.links path.
# Give the firewall a small directory to scan when it looks for bundle metadata.
{
  pkgs,
  package,
  name,
  directory,
  executable ? "${package}/bin/${name}",
  beforeCopy ? "",
  launch ? ''exec "$dir/${name}" "$@"'',
}: let
  launcher = pkgs.writeShellScript name ''
    set -eu
    ${beforeCopy}
    dir=${pkgs.lib.escapeShellArg directory}
    /bin/mkdir -p "$dir"
    tmp=$(/usr/bin/mktemp "$dir/.${name}.XXXXXX")
    trap '/bin/rm -f "$tmp"' EXIT
    /bin/cp "${executable}" "$tmp"
    /bin/chmod 755 "$tmp"
    /bin/mv -f "$tmp" "$dir/${name}"
    ${launch}
  '';
in
  pkgs.symlinkJoin {
    name = "${package.name}-local";
    paths = [package];
    postBuild = ''
      ln -sfn ${launcher} "$out/bin/${name}"
    '';
    inherit (package) meta;
  }
