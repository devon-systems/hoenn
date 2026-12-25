{inputs, ...}: {
  flake.nixosModules.mauville = {
    services.prometheus = {
      enable = true;
      port = 3020;
      retentionTime = "30d";
      extraFlags = [
        "--web.enable-remote-write-receiver"
        "--storage.tsdb.retention.size=20GB"
      ];
      globalConfig = {
        scrape_interval = "60s";
        evaluation_interval = "60s";
      };
      scrapeConfigs = map (scrape:
        scrape
        // {
          relabel_configs =
            (scrape.relabel_configs or [])
            ++ [
              {
                target_label = "cluster";
                replacement = "hoenn";
              }
            ];
        }) [
        {
          job_name = "node";
          scrape_interval = "15s";
          static_configs = [
            {
              targets = ["${inputs.wg-hoenn.lib.network.nodes.fallarbor.address}:9100"];
              labels = {
                instance = "fallarbor";
                host = "fallarbor";
                os = "darwin";
              };
            }
          ];
        }
        {
          job_name = "t3";
          scrape_interval = "30s";
          static_configs = [{targets = ["127.0.0.1:3041"];}];
        }
        {
          job_name = "prometheus";
          static_configs = [
            {
              targets = ["127.0.0.1:3020"];
              labels = {
                instance = "mauville";
                host = "mauville";
                os = "linux";
              };
            }
          ];
        }
        {
          job_name = "loki";
          static_configs = [
            {
              targets = ["127.0.0.1:3030"];
              labels = {
                instance = "mauville";
                host = "mauville";
                os = "linux";
              };
            }
          ];
        }
      ];
    };
  };
}
