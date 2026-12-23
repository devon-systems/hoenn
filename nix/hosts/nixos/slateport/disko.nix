_: {
  flake.nixosModules.slateport = {
    disko.devices.disk.main = {
      device = "/dev/disk/by-id/nvme-eui.e8238fa6bf530001001b448b4802504d";
      type = "disk";

      content = {
        type = "gpt";

        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";

            content = {
              format = "vfat";
              mountOptions = ["umask=0077"];
              mountpoint = "/boot";
              type = "filesystem";
            };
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

                "@nix" = {
                  mountOptions = ["compress=zstd" "noatime"];
                  mountpoint = "/nix";
                };
              };
            };
          };
        };
      };
    };
  };
}
