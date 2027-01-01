_: {
  flake.nixosModules.mauville = _: let
    alert = {
      name,
      expr,
      duration,
      severity,
      summary,
      description,
    }: {
      alert = name;
      inherit expr;
      for = duration;
      labels = {
        cluster = "hoenn";
        inherit severity;
      };
      annotations = {inherit summary description;};
    };
    filesystems = ''job="node",fstype!~"tmpfs|ramfs|devtmpfs|overlay|squashfs|nsfs|fuse.*|autofs|devfs",mountpoint!~"/(run|var/lib/kubelet|dev)(/.*)?"'';
  in {
    # Sinnoh's Alertmanager on Canalave delivers alerts for every cluster.
    services.prometheus = {
      globalConfig.external_labels.cluster = "hoenn";
      alertmanagers = [{static_configs = [{targets = ["canalave.narwhal-snapper.ts.net:3040"];}];}];
      rules = [
        (builtins.toJSON {
          groups = [
            {
              name = "hoenn-disk";
              interval = "60s";
              rules = [
                (alert {
                  name = "NodeDiskSpaceLow";
                  expr = ''
                    (node_filesystem_avail_bytes{${filesystems}} / node_filesystem_size_bytes{${filesystems}} < 0.25)
                    and (node_filesystem_readonly{${filesystems}} == 0)
                  '';
                  duration = "15m";
                  severity = "warning";
                  summary = "A Hoenn filesystem is running low on space";
                  description = "{{ $labels.instance }} {{ $labels.mountpoint }} has less than 25% available space for 15 minutes. Check Nix GC roots, model caches, container images, and logs.";
                })
                (alert {
                  name = "NodeDiskSpaceCritical";
                  expr = ''
                    (node_filesystem_avail_bytes{${filesystems}} / node_filesystem_size_bytes{${filesystems}} < 0.18)
                    and (node_filesystem_readonly{${filesystems}} == 0)
                  '';
                  duration = "5m";
                  severity = "critical";
                  summary = "A Hoenn filesystem is critically low on space";
                  description = "{{ $labels.instance }} {{ $labels.mountpoint }} has less than 18% available space for five minutes. Free space before builds or pods fail.";
                })
                (alert {
                  name = "NodeDiskPressure";
                  expr = ''kube_node_status_condition{job="kube-state-metrics",condition="DiskPressure",status="true"} == 1'';
                  duration = "1m";
                  severity = "critical";
                  summary = "A Hoenn Kubernetes node is under disk pressure";
                  description = "Node {{ $labels.node }} has DiskPressure=True. Kubelet will evict pods and block scheduling until free disk space recovers.";
                })
              ];
            }
          ];
        })
      ];
    };
  };
}
