{
  flake.systemModules.zram = {pkgs, ...}: {
    environment.etc = {
      "systemd/system-generators/zram-generator".source = "${pkgs.zram-generator}/lib/systemd/system-generators/zram-generator";
      "systemd/system/systemd-zram-setup@.service".source = "${pkgs.zram-generator}/lib/systemd/system/systemd-zram-setup@.service";
      "systemd/zram-generator.conf".text = ''
        [zram0]
        zram-size = min(ram / 2, 4096)
        swap-priority = 100
      '';
    };
  };
}
