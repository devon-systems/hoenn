{inputs, ...}: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: let
    rootLock = builtins.fromJSON (builtins.readFile ../flake.lock);
    lockNodes = rootLock.nodes;
    rootInputs = lockNodes.root.inputs;

    scaffoldingInputs = [
      "flake-parts"
      "import-tree"
      "treefmt-nix"
    ];

    scaffoldingFailures = lib.concatLists (lib.mapAttrsToList (
        inputName: nodeId: let
          node = lockNodes.${nodeId};
          subInputs = node.inputs or {};
        in
          lib.concatMap (
            scaffolding:
              lib.optional (
                inputName
                != scaffolding
                && subInputs ? ${scaffolding}
                && subInputs.${scaffolding} != [scaffolding]
              )
              "flake.lock: ${inputName}.inputs.${scaffolding} must follow ${scaffolding}"
          )
          scaffoldingInputs
      )
      rootInputs);

    flakePartsNode = lockNodes.${rootInputs.flake-parts};
    nixpkgsLibFollowsFailures =
      lib.optional ((flakePartsNode.inputs.nixpkgs-lib or null) != ["nixpkgs"])
      "flake.lock: flake-parts.inputs.nixpkgs-lib must follow root nixpkgs";

    standaloneCachedInputs = [
      "albedo"
      "determinate"
      "dvnpkgs"
      "lanzaboote"
      "llm-agents"
      "nix-amd-ai"
      "system-manager"
      "tg"
    ];

    standaloneInputFailures =
      lib.concatMap (name: let
        nodeId = rootInputs.${name} or null;
        node =
          if nodeId != null
          then lockNodes.${nodeId}
          else null;
        npRef =
          if node != null
          then node.inputs.nixpkgs or null
          else null;
        childLock = builtins.fromJSON (builtins.readFile "${inputs.${name}}/flake.lock");
        childNpId = childLock.nodes.root.inputs.nixpkgs;
        childNpRev = childLock.nodes.${childNpId}.locked.rev or null;
        rootNpRev =
          if builtins.isString npRef
          then lockNodes.${npRef}.locked.rev or null
          else null;
      in
        if node == null
        then ["flake.lock: expected standalone input ${name} is missing"]
        else if builtins.isList npRef
        then ["flake.lock: ${name}.inputs.nixpkgs must not follow root nixpkgs (busts upstream binary cache)"]
        else if npRef == null
        then ["flake.lock: ${name}.inputs.nixpkgs is missing"]
        else
          lib.optional (childNpRev != null && rootNpRev != childNpRev)
          "flake.lock: ${name}.inputs.nixpkgs rev (${toString rootNpRev}) differs from upstream ${name}/flake.lock (${childNpRev})")
      standaloneCachedInputs;

    failures = scaffoldingFailures ++ nixpkgsLibFollowsFailures ++ standaloneInputFailures;
  in {
    checks.flake-lock-hygiene = pkgs.runCommand "flake-lock-hygiene" {} (
      if failures == []
      then ''touch "$out"''
      else ''
        printf '%s\n' ${lib.escapeShellArgs failures} >&2
        exit 1
      ''
    );
  };
}
