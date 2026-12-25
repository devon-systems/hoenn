_: {
  flake.nixosModules.pacifidlog = {
    disko.devices.disk.main = {
      device = "/dev/disk/by-id/nvme-eui.002538b551b3143e";
      type = "disk";

      content = {
        type = "gpt";

        partitions = {
          bios = {
            size = "1M";
            type = "EF02";
          };

          root = {
            size = "100%";

            content = {
              extraArgs = ["-f"];
              type = "btrfs";

              subvolumes = {
                "@" = {
                  mountOptions = ["compress=zstd" "noatime"];
                  mountpoint = "/";
                };

                "@home" = {
                  mountOptions = ["compress=zstd" "noatime"];
                  mountpoint = "/home";
                };
              };
            };
          };
        };
      };
    };

    disko.devices.disk.nix = {
      device = "/dev/disk/by-id/nvme-eui.002538ba11b65479";
      type = "disk";
      content = {
        type = "gpt";
        partitions.store = {
          size = "100%";
          content = {
            type = "btrfs";
            subvolumes."@nix" = {
              mountOptions = ["compress=zstd" "noatime"];
              mountpoint = "/nix";
            };
          };
        };
      };
    };
  };
}
