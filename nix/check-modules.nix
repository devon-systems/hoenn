{
  config,
  inputs,
  lib,
  self,
  ...
}: let
  # Evaluate system-manager modules without makeSystemConfig's returnIfNoAssertions
  # wrapper so checks do not force unrelated Home Manager assertions (e.g. mcp).
  evalSystemConfig = modules:
    inputs.nixpkgs.lib.evalModules {
      specialArgs.nixosModulesPath = "${inputs.nixpkgs}/nixos/modules";
      modules =
        [
          "${inputs.system-manager}/nix/modules"
          (
            moduleArgs: {
              _module.args = {
                utils = import "${inputs.nixpkgs}/nixos/lib/utils.nix" {
                  inherit (moduleArgs) config lib pkgs;
                };
                system-manager = inputs.system-manager.packages.${moduleArgs.pkgs.stdenv.hostPlatform.system}.default;
                userborn = null;
              };
            }
          )
        ]
        ++ modules;
    };

  systemConfigEvals =
    lib.mapAttrs (
      hostName: host:
        if config.hoenn.systemConfigModules ? ${hostName}
        then evalSystemConfig config.hoenn.systemConfigModules.${hostName}
        else host
    )
    (self.systemConfigs or {});
in {
  perSystem = {
    lib,
    pkgs,
    ...
  }: let
    repoPrefix = "hoenn";
    selfPrefix = "${toString self}/";
    viaMarker = ", via option flake.";
    moduleClasses = [
      "nixosModules"
      "darwinModules"
      "homeModules"
      "systemModules"
    ];

    stubArgs = {
      config = {};
      inherit lib pkgs;
      options = {};
    };

    applyModule = module:
      if builtins.isFunction module
      then module stubArgs
      else module;

    # Unwrap flake-parts deferredModule containers until we hit file-tagged definitions.
    collectDefinitions = module:
      if builtins.isAttrs module && lib.hasInfix viaMarker (module._file or "")
      then [module]
      else if builtins.isAttrs module && (module ? imports)
      then lib.concatMap collectDefinitions module.imports
      else [];

    extractSelfTarget = module: let
      defs = collectDefinitions module;
      selfDefs = builtins.filter (def: lib.hasPrefix selfPrefix (def._file or "")) defs;
    in
      if selfDefs != []
      then lib.last (lib.splitString viaMarker (builtins.head selfDefs)._file)
      else null;

    homeManagerImportsOf = body: let
      homeManager = body.home-manager or (body.config.home-manager or {});
      users = homeManager.users or {};
      extractUserImports = user: let
        applied = applyModule user;
      in
        if builtins.isAttrs applied
        then applied.imports or []
        else [];
    in
      if builtins.isAttrs users
      then lib.concatMap extractUserImports (builtins.attrValues users)
      else [];

    # Stop at exported self modules, external flake modules, paths, and strings.
    # Recurse only into local helper modules defined inline within the same feature.
    collectSelfTargets = module: let
      target = extractSelfTarget module;
      defs = collectDefinitions module;
      isExternal =
        builtins.isPath module
        || builtins.isString module
        || defs != []
        || (builtins.isAttrs module && (module ? _file) && !(lib.hasPrefix selfPrefix (toString module._file)));
    in
      if target != null
      then [target]
      else if isExternal
      then []
      else let
        body = applyModule module;
      in
        if builtins.isAttrs body
        then lib.concatMap collectSelfTargets ((body.imports or []) ++ homeManagerImportsOf body)
        else [];

    inspectModule = class: name: module: let
      defs = collectDefinitions module;
      inspectDefinition = def: let
        file = lib.removePrefix selfPrefix (def._file or "<unknown>");
        bodies = map applyModule (def.imports or []);
        keys = builtins.filter (key: key != null) (map (body: body.key or null) bodies);
        targets = lib.unique (lib.concatMap (body:
            lib.concatMap collectSelfTargets ((body.imports or []) ++ homeManagerImportsOf body))
          bodies);
      in {
        inherit file keys targets;
      };
      inspected = map inspectDefinition defs;
    in {
      id = "${class}.${name}";
      defFiles = map (entry: entry.file) inspected;
      keys = lib.concatMap (entry: entry.keys) inspected;
      missingKeyFiles = map (entry: entry.file) (builtins.filter (entry: entry.keys == []) inspected);
      importedTargets = lib.unique (lib.concatMap (entry: entry.targets) inspected);
    };

    allModules =
      lib.concatMap (
        class: lib.mapAttrsToList (inspectModule class) (self.${class} or {})
      )
      moduleClasses;

    modulesById = builtins.listToAttrs (map (entry: lib.nameValuePair entry.id entry) allModules);

    featureModules =
      builtins.filter (
        entry: entry.defFiles != [] && lib.all (file: lib.hasPrefix "nix/modules/" file) entry.defFiles
      )
      allModules;

    importedTargets = lib.unique (lib.concatMap (entry: entry.importedTargets) featureModules);

    missingKeyFailures =
      lib.concatMap (
        target:
          map (file: "missing key on imported provider ${target} (${file})")
          (modulesById.${target}.missingKeyFiles or ["<unknown module>"])
      )
      importedTargets;

    allKeys =
      lib.concatMap (
        entry:
          map (key: {
            inherit (entry) id;
            inherit key;
          })
          entry.keys
      )
      featureModules;

    keyCounts =
      lib.foldl' (
        acc: entry: acc // {${entry.key} = (acc.${entry.key} or 0) + 1;}
      ) {}
      allKeys;

    duplicateKeyFailures = map (
      key: "duplicate module key: ${key}"
    ) (builtins.attrNames (lib.filterAttrs (_: count: count > 1) keyCounts));

    badFormatKeyFailures =
      map (
        entry: "invalid key format on ${entry.id}: ${entry.key} (expected ${repoPrefix}.${entry.id} or ${repoPrefix}.${entry.id}.*)"
      ) (builtins.filter (
          entry: !(entry.key == "${repoPrefix}.${entry.id}" || lib.hasPrefix "${repoPrefix}.${entry.id}." entry.key)
        )
        allKeys);

    moduleKeyFailures = missingKeyFailures ++ duplicateKeyFailures ++ badFormatKeyFailures;

    findDuplicates = list: let
      counts =
        lib.foldl' (
          acc: item: acc // {${item} = (acc.${item} or 0) + 1;}
        ) {}
        list;
    in
      builtins.attrNames (lib.filterAttrs (_: count: count > 1) counts);

    checkList = label: list: let
      dupes = findDuplicates list;
    in
      lib.optional (dupes != []) "${label}: duplicate entries (${lib.concatStringsSep ", " dupes})";

    checkHomeUsers = prefix: cfg:
      if cfg ? home-manager
      then
        lib.concatLists (lib.mapAttrsToList (user: userCfg:
            (lib.optionals (userCfg ? sops) (checkList "${prefix}.home-manager.users.${user}.sops.age.sshKeyPaths" userCfg.sops.age.sshKeyPaths))
            ++ checkList "${prefix}.home-manager.users.${user}.home.sessionPath" userCfg.home.sessionPath)
          cfg.home-manager.users)
      else [];

    nixosDedupFailures = lib.concatLists (lib.mapAttrsToList (hostName: host: let
        cfg = host.config;
        prefix = "nixosConfigurations.${hostName}";
      in
        (lib.optionals (cfg ? sops) (checkList "${prefix}.sops.age.sshKeyPaths" cfg.sops.age.sshKeyPaths))
        ++ (lib.optionals (cfg ? networking && cfg.networking ? firewall) (checkList "${prefix}.networking.firewall.trustedInterfaces" cfg.networking.firewall.trustedInterfaces))
        ++ checkHomeUsers prefix cfg)
      (self.nixosConfigurations or {}));

    darwinDedupFailures = lib.concatLists (lib.mapAttrsToList (hostName: host: let
        cfg = host.config;
        prefix = "darwinConfigurations.${hostName}";
      in
        (lib.optionals (cfg ? sops) (checkList "${prefix}.sops.age.sshKeyPaths" cfg.sops.age.sshKeyPaths))
        ++ (lib.optionals (cfg ? homebrew) (
          checkList "${prefix}.homebrew.brews" (map (brew: brew.name) cfg.homebrew.brews)
          ++ checkList "${prefix}.homebrew.casks" (map (cask: cask.name) cfg.homebrew.casks)
        ))
        ++ checkHomeUsers prefix cfg)
      (self.darwinConfigurations or {}));

    systemDedupFailures = lib.concatLists (lib.mapAttrsToList (hostName: host: let
        cfg = host.config;
        prefix = "systemConfigs.${hostName}";
      in
        checkHomeUsers prefix cfg)
      systemConfigEvals);

    hostDedupFailures = nixosDedupFailures ++ darwinDedupFailures ++ systemDedupFailures;

    wgNetwork = inputs.wg-hoenn.lib.network;
    wgLanHosts =
      lib.filterAttrs (
        _: host: let
          ifaces = host.config.networking.wireguard.interfaces or {};
        in
          ifaces ? hoenn && (ifaces.hoenn.listenPort or null) != null
      )
      (self.nixosConfigurations or {});

    wgHubPublicKey = wgNetwork.nodes.${wgNetwork.hub}.publicKey;
    wgDirectPeersOf = host:
      builtins.filter (peer: (peer.publicKey or null) != wgHubPublicKey)
      host.config.networking.wireguard.interfaces.hoenn.peers;

    wgPortCounts =
      lib.foldl' (
        acc: port: let
          key = toString port;
        in
          acc // {${key} = (acc.${key} or 0) + 1;}
      ) {}
      (lib.mapAttrsToList (_: host: host.config.networking.wireguard.interfaces.hoenn.listenPort) wgLanHosts);

    wgDuplicatePortFailures =
      map (port: "duplicate Hoenn WireGuard LAN listenPort: ${port}")
      (builtins.attrNames (lib.filterAttrs (_: count: count > 1) wgPortCounts));

    wgPeerEntries = lib.concatLists (lib.mapAttrsToList (hostName: host:
        map (peer: {
          source = hostName;
          target = peer.name or "";
          endpoint = peer.endpoint or null;
        })
        (wgDirectPeersOf host))
      wgLanHosts);

    wgPeerFailures =
      lib.concatMap (entry: let
        targetHost = wgLanHosts.${entry.target} or null;
        targetPort =
          if targetHost != null
          then targetHost.config.networking.wireguard.interfaces.hoenn.listenPort
          else null;
        targetPeerNames =
          if targetHost != null
          then map (peer: peer.name or "") (wgDirectPeersOf targetHost)
          else [];
        endpointParts =
          if entry.endpoint != null
          then lib.splitString ":" entry.endpoint
          else [];
        endpointPort =
          if endpointParts != []
          then lib.last endpointParts
          else null;
      in
        if targetHost == null
        then ["${entry.source}: direct WireGuard LAN peer ${entry.target} is not a LAN host"]
        else
          (lib.optional (!(builtins.elem entry.source targetPeerNames))
            "${entry.source}: direct WireGuard LAN peer ${entry.target} does not peer back")
          ++ (lib.optional (entry.endpoint != null && endpointPort != toString targetPort)
            "${entry.source}: WireGuard endpoint ${entry.endpoint} for ${entry.target} does not match listenPort ${toString targetPort}"))
      wgPeerEntries;

    wgEndpointsByTarget =
      lib.foldl' (
        acc: entry:
          if entry.endpoint == null
          then acc
          else acc // {${entry.target} = lib.unique ((acc.${entry.target} or []) ++ [entry.endpoint]);}
      ) {}
      wgPeerEntries;

    wgEndpointMismatchFailures =
      lib.mapAttrsToList (target: endpoints: "conflicting WireGuard LAN endpoints for ${target}: ${lib.concatStringsSep ", " endpoints}")
      (lib.filterAttrs (_: endpoints: builtins.length endpoints > 1) wgEndpointsByTarget);

    wireguardLanFailures = wgDuplicatePortFailures ++ wgPeerFailures ++ wgEndpointMismatchFailures;

    manualSecrets = [
      "flux-age.yaml"
    ];

    sopsFilesFromCfg = cfg: let
      ownFiles =
        if cfg ? sops && cfg.sops ? secrets
        then lib.mapAttrsToList (_: secret: secret.sopsFile or null) cfg.sops.secrets
        else [];
      homeFiles =
        if cfg ? home-manager && cfg.home-manager ? users
        then lib.concatLists (lib.mapAttrsToList (_: sopsFilesFromCfg) cfg.home-manager.users)
        else [];
    in
      map toString (builtins.filter (path: path != null) (ownFiles ++ homeFiles));

    referencedSopsFiles = lib.unique (lib.concatLists (
      lib.mapAttrsToList (_: host: sopsFilesFromCfg host.config) (self.nixosConfigurations or {})
      ++ lib.mapAttrsToList (_: host: sopsFilesFromCfg host.config) (self.darwinConfigurations or {})
      ++ lib.mapAttrsToList (_: host: sopsFilesFromCfg host.config) systemConfigEvals
      ++ lib.mapAttrsToList (_: home: sopsFilesFromCfg home.config) (self.homeConfigurations or {})
    ));

    secretEntries = builtins.attrNames (lib.filterAttrs (_: kind: kind == "regular") (builtins.readDir ../secrets));
    secretRefFailures =
      map (name: "secrets/${name}: not referenced by any host or Home Manager config") (
        builtins.filter (
          name:
            !(builtins.elem name manualSecrets)
            && !(builtins.elem (toString (self.lib.repoFile "secrets/${name}")) referencedSopsFiles)
        )
        secretEntries
      );

    nixosOverlayFailures = lib.concatLists (lib.mapAttrsToList (hostName: host: let
        count = builtins.length (host.config.nixpkgs.overlays or []);
      in
        lib.optional (count != 0)
        "nixosConfigurations.${hostName}: nixpkgs.overlays must be empty to share sharedPackageSets (found ${toString count})")
      (self.nixosConfigurations or {}));

    darwinOverlayFailures = lib.concatLists (lib.mapAttrsToList (hostName: host: let
        count = builtins.length (host.config.nixpkgs.overlays or []);
      in
        lib.optional (count != 0)
        "darwinConfigurations.${hostName}: nixpkgs.overlays must be empty to share sharedPackageSets (found ${toString count})")
      (self.darwinConfigurations or {}));

    systemConfigModuleFailures = lib.concatLists (map (
      hostName:
        lib.optional (!(config.hoenn.systemConfigModules ? ${hostName}))
        "systemConfigs.${hostName}: missing hoenn.systemConfigModules.${hostName} entry"
    ) (builtins.attrNames (self.systemConfigs or {})));

    hostEvalHygieneFailures = nixosOverlayFailures ++ darwinOverlayFailures ++ systemConfigModuleFailures;

    stripCacheUrl = url: lib.removeSuffix "/" (builtins.head (lib.splitString "?" url));
    extractCachePriority = url: let
      match = builtins.match ".*[?&]priority=([0-9]+).*" url;
    in
      if match == null
      then null
      else lib.toInt (builtins.head match);

    slowCaches = [
      "https://cache.numtide.com"
      "https://install.determinate.systems"
    ];
    hostScopedCaches = [
      "https://nix-amd-ai.cachix.org"
    ];

    flakeExtraSubstituters = ((import ../flake.nix).nixConfig or {}).extra-substituters or [];
    sharedFlakeCacheBases = builtins.filter (base: !(builtins.elem base hostScopedCaches)) (map stripCacheUrl flakeExtraSubstituters);

    checkSlowCachePriority = label: urls:
      lib.concatMap (url: let
        base = stripCacheUrl url;
        prio = extractCachePriority url;
      in
        lib.optional (builtins.elem base slowCaches && (prio == null || prio < 45))
        "${label}: slow cache ${url} must set ?priority=45 or higher")
      urls;

    flakeSubstituterFailures = checkSlowCachePriority "flake.nix nixConfig.extra-substituters" flakeExtraSubstituters;

    nixosSubstituterFailures = lib.concatLists (lib.mapAttrsToList (hostName: host: let
        settings = host.config.nix.settings or {};
        primarySubs = settings.substituters or [];
        extraSubs = settings.extra-substituters or [];
        extraBases = map stripCacheUrl extraSubs;
        prefix = "nixosConfigurations.${hostName}.nix.settings";
        primaryOk =
          builtins.length primarySubs
          == 1
          && stripCacheUrl (builtins.head primarySubs) == "https://cache.nixos.org"
          && (let
            prio = extractCachePriority (builtins.head primarySubs);
          in
            prio != null && prio < 39);
      in
        (lib.optional (!primaryOk)
          "${prefix}.substituters: expected only cache.nixos.org with ?priority<39, got ${lib.concatStringsSep ", " primarySubs}")
        ++ checkSlowCachePriority "${prefix}.extra-substituters" extraSubs
        ++ lib.concatMap (
          base:
            lib.optional (!(builtins.elem base extraBases))
            "${prefix}.extra-substituters: missing shared flake cache ${base}"
        )
        sharedFlakeCacheBases)
      (self.nixosConfigurations or {}));

    allHostExtraCacheBases = lib.unique (lib.concatLists (lib.mapAttrsToList (
        _: host: map stripCacheUrl (host.config.nix.settings.extra-substituters or [])
      )
      (self.nixosConfigurations or {})));

    unusedHostScopedCacheFailures =
      lib.concatMap (
        base:
          lib.optional (!(builtins.elem base allHostExtraCacheBases))
          "host-scoped cache ${base} is not configured on any NixOS host"
      )
      hostScopedCaches;

    substituterHygieneFailures =
      flakeSubstituterFailures
      ++ nixosSubstituterFailures
      ++ unusedHostScopedCacheFailures;

    mkAssertionCheck = name: failures:
      pkgs.runCommand name {} (
        if failures == []
        then ''touch "$out"''
        else ''
          printf '%s\n' ${lib.escapeShellArgs failures} >&2
          exit 1
        ''
      );
  in {
    checks = {
      module-keys = mkAssertionCheck "module-keys" moduleKeyFailures;
      host-dedup = mkAssertionCheck "host-dedup" hostDedupFailures;
      host-eval-hygiene = mkAssertionCheck "host-eval-hygiene" hostEvalHygieneFailures;
      substituter-hygiene = mkAssertionCheck "substituter-hygiene" substituterHygieneFailures;
      wireguard-lan = mkAssertionCheck "wireguard-lan" wireguardLanFailures;
      secret-refs = mkAssertionCheck "secret-refs" secretRefFailures;
    };
  };
}
