_: {
  flake.homeModules.aly = {
    lib,
    pkgs,
    ...
  }: let
    directories = lib.filterAttrs (name: type:
      type == "directory" && builtins.pathExists (./. + "/${name}/SKILL.md"))
    (builtins.readDir ./.);
    skills = lib.mapAttrs (name: _: ./. + "/${name}") directories;
    sources = pkgs.linkFarm "agent-skills" skills;
  in {
    # Claude Code loads global skills only from ~/.claude/skills.
    # Albedo, Antigravity CLI, Codex, and OpenCode read ~/.agents/skills below,
    # where copied regular files satisfy Albedo's regular-file check and avoid
    # Antigravity's /nix/store read restrictions.
    programs.claude-code.skills = skills;

    # Only paths shipped by the previous generation are eligible for deletion.
    # Keep locally installed skills and extra files in shared directories.
    home.extraBuilderCommands = ''
      find -L ${sources} -mindepth 1 -printf 'risk /%P\n' > "$out/agent-skills.filter"
    '';

    home.activation.agentSkills = lib.hm.dag.entryAfter ["linkGeneration"] ''
      (
        previous=/dev/null
        if [[ -n "''${oldGenPath:-}" && -f "$oldGenPath/agent-skills.filter" ]]; then
          previous="$oldGenPath/agent-skills.filter"
        fi

        run mkdir -p "$HOME/.agents/skills"
        run ${lib.getExe pkgs.rsync} --recursive --copy-links --checksum --perms --chmod=u+w \
          --delete --filter="merge $previous" --filter='protect *' \
          ${sources}/ "$HOME/.agents/skills/"
      )
    '';
  };
}
