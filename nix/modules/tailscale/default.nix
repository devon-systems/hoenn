{self, ...}: let
  tailscaleFlags = ["--ssh" "--accept-routes"];
in {
  flake = {
    darwinModules.tailscale = {
      config,
      lib,
      pkgs,
      ...
    }: let
      authKeyFile = config.sops.secrets.tailscale-auth-key.path;
      tailscaleAutoconnect = pkgs.writeShellApplication {
        name = "hoenn-tailscale-autoconnect";
        runtimeInputs = [
          config.services.tailscale.package
          pkgs.coreutils
          pkgs.jq
        ];
        text = ''
          state=""
          up_attempted=0
          for ((i = 0; i < 60; i++)); do
            if state=$(tailscale status --json --peers=false 2>/dev/null | jq -r '.BackendState // empty') && [[ -n "$state" ]]; then
              case "$state" in
                NeedsLogin | NeedsMachineAuth | Stopped)
                  if [[ "$up_attempted" -eq 0 && -r ${lib.escapeShellArg authKeyFile} ]]; then
                    tailscale up --timeout=60s --auth-key ${lib.escapeShellArg "file:${authKeyFile}"} ${lib.escapeShellArgs tailscaleFlags}
                    up_attempted=1
                  fi
                  ;;
                Running)
                  tailscale set ${lib.escapeShellArgs tailscaleFlags}
                  exit 0
                  ;;
              esac
            fi
            sleep 1
          done
          echo "Timed out waiting for tailscaled to reach Running state (last state: ''${state:-unknown})" >&2
          exit 1
        '';
      };
    in {
      key = "hoenn.darwinModules.tailscale.default";
      imports = [self.darwinModules.sops];

      networking = {
        knownNetworkServices = [
          "Wi-Fi"
          "Ethernet Adaptor"
          "Thunderbolt Ethernet"
        ];

        # Resolve short hostnames for Tailscale SSH.
        search = [self.lib.tailnetDomain];
      };

      sops.secrets.tailscale-auth-key.sopsFile = self.lib.repoFile "secrets/tailscale.yaml";

      services.tailscale.enable = true;

      # nix-darwin's services.tailscale only runs tailscaled; apply auth and flags explicitly.
      # Use command so nix-darwin wraps the store binary with /bin/wait4path /nix/store.
      # Pointing ProgramArguments directly at /nix/store fails with EX_CONFIG before /nix mounts
      # at boot and leaves launchd in a penalty box where kickstart hangs.
      launchd.daemons.tailscale-autoconnect = {
        command = lib.getExe tailscaleAutoconnect;
        serviceConfig = {
          RunAtLoad = true;
          StandardOutPath = "/var/log/hoenn-tailscale-autoconnect.log";
          StandardErrorPath = "/var/log/hoenn-tailscale-autoconnect.error.log";
        };
      };

      # Reapply Tailscale flags on switches even when the launchd plist did not change.
      # Bound kickstart so a wedged launchd job cannot stall activation.
      system.activationScripts.postActivation.text = lib.mkAfter ''
        ${lib.getExe' pkgs.coreutils "timeout"} 10 /bin/launchctl kickstart system/org.nixos.tailscale-autoconnect || true
      '';
    };

    nixosModules.tailscale = {
      config,
      lib,
      ...
    }: {
      key = "hoenn.nixosModules.tailscale";
      imports = [self.nixosModules.sops];

      networking.firewall = {
        allowedUDPPorts = [config.services.tailscale.port];
        trustedInterfaces = [config.services.tailscale.interfaceName];
      };

      sops.secrets.tailscale-auth-key.sopsFile = self.lib.repoFile "secrets/tailscale.yaml";

      # Tailscale SSH uses login's PAM stack without a login password.
      # Skip only the following keyring hook for remote sessions so a stuck
      # desktop keyring cannot block SSH. Keep local console unlocking.
      security.pam.services.login.rules.session.skip_remote_keyring = lib.mkIf config.security.pam.services.login.enableGnomeKeyring {
        order = config.security.pam.services.login.rules.session.gnome_keyring.order - 1;
        control = "[success=1 default=ignore]";
        modulePath = "${config.security.pam.package}/lib/security/pam_succeed_if.so";
        args = ["quiet" "rhost" "=~" "?*"];
      };

      services.tailscale = {
        authKeyFile = config.sops.secrets.tailscale-auth-key.path;
        enable = true;
        extraSetFlags = lib.mkDefault tailscaleFlags;
        extraUpFlags = lib.mkDefault tailscaleFlags;
        openFirewall = true;
        useRoutingFeatures = "both";
      };
    };
  };
}
