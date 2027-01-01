_: {
  flake.homeModules.direnv = {
    programs.direnv = {
      enable = true;

      config = {
        global = {
          log_filter = "^$";
          log_format = "-";
        };
      };

      silent = true;

      stdlib = ''
        : ''${XDG_CACHE_HOME:=$HOME/.cache}
        declare -A direnv_layout_dirs

        direnv_layout_dir() {
          local layout_dir origin_file origin_tmp
          layout_dir="''${direnv_layout_dirs[$PWD]:=$(
            echo -n "$XDG_CACHE_HOME"/direnv/layouts/
            echo -n "$PWD" | sha1sum | cut -d ' ' -f 1
          )}"
          origin_file="$layout_dir/.origin"
          if [[ ! -f "$origin_file" ]] || [[ "$(<"$origin_file")" != "$PWD" ]]; then
            mkdir -p "$layout_dir"
            origin_tmp="$origin_file.$$"
            printf '%s\n' "$PWD" > "$origin_tmp"
            mv -f "$origin_tmp" "$origin_file"
          fi
          echo "$layout_dir"
        }

        if [[ -f "$XDG_CONFIG_HOME/direnv/lib/hm-nix-direnv.sh" ]]; then
          source "$XDG_CONFIG_HOME/direnv/lib/hm-nix-direnv.sh"
        fi
      '';
    };
  };
}
