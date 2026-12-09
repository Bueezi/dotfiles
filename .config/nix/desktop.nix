{ lib, pkgs, isLaptop, ... }:

let
  # Proton prefixes on NTFS break (Cyberpunk did): each library's compatdata lives on ext4
  compatdata = drive: {
    device = "/home/ben/.local/share/compatdata/${drive}";
    fsType = "none";
    options = [ "bind" "nofail" "x-systemd.after=systemd-tmpfiles-setup.service" ];
  };
  # Windows' drives
  ntfs = device: name: {
    inherit device;
    fsType = "ntfs3";
    options = [
      "nofail" "x-systemd.device-timeout=5s"
      "uid=1000" "gid=100" "umask=022"
      "x-gvfs-show" "x-gvfs-name=${name}"
    ];
  };
in
{
  config = lib.mkIf (!isLaptop) {
    fileSystems."/mnt/c" = ntfs "/dev/disk/by-partuuid/1df93d10-3f58-4813-93f9-d43e0120228f" "c";
    fileSystems."/mnt/nvme" = ntfs "/dev/disk/by-partuuid/40d0209f-4b9d-4481-9fa5-3fe66a26a2a3" "nvme";
    fileSystems."/mnt/hdd" = ntfs "/dev/disk/by-uuid/005AA8F65AA8EA1C" "hdd";
    fileSystems."/mnt/nvme/SteamLibrary/steamapps/compatdata" = compatdata "nvme";
    fileSystems."/mnt/hdd/SteamLibrary/steamapps/compatdata" = compatdata "hdd";
    systemd.tmpfiles.rules = [
      "d /home/ben/.local/share/compatdata 0755 ben users -"
      "d /home/ben/.local/share/compatdata/nvme 0755 ben users -"
      "d /home/ben/.local/share/compatdata/hdd 0755 ben users -"
    ];
    # Menu waits for a choice: no timeout
    boot.loader.timeout = null;
    # Windows' own boot manager, signed by Microsoft (enrolled with -m)
    boot.loader.limine.extraEntries = ''
      /Windows
        protocol: efi
        path: boot():/EFI/Microsoft/Boot/bootmgfw.efi
    '';
    boot.loader.limine.style.interface.resolution = "2560x1440";
    # Limine's Windows entry boots from its own ESP: copy Windows Boot Manager over from the NVMe's
    systemd.services.windows-boot-entry = {
      wantedBy = [ "multi-user.target" ];
      after = [ "boot.mount" ];
      path = with pkgs; [ util-linux gawk rsync ];
      serviceConfig.Type = "oneshot";
      script = ''
        own=$(findmnt -no SOURCE /boot)
        for dev in $(lsblk -rpno PATH,PARTTYPE | awk '$2 == "c12a7328-f81f-11d2-ba4b-00a0c93ec93b" { print $1 }'); do
          [ "$dev" = "$own" ] && continue
          mnt=$(mktemp -d)
          if mount -o ro "$dev" "$mnt"; then
            if [ -f "$mnt/EFI/Microsoft/Boot/bootmgfw.efi" ]; then
              rsync -rt --modify-window=1 --delete "$mnt/EFI/Microsoft/" /boot/EFI/Microsoft/
            fi
            umount "$mnt"
          fi
          rmdir "$mnt"
        done
      '';
    };
    boot.kernelModules = [ "i2c-dev" ];
    # Claims the RAM's SPD addresses, so OpenRGB skipped the sticks
    boot.blacklistedKernelModules = [ "spd5118" ];
    hardware.i2c.enable = true;
    services.displayManager.noctalia-greeter.settings.output.refresh_rate = "DP-2:180";   # else 60 Hz
    users.users.ben.extraGroups = [ "i2c" ];

    systemd.services.rgb-off = {
      description = "Turn off RGB lighting";
      wantedBy = [ "multi-user.target" "suspend.target" ];
      after = [ "systemd-modules-load.service" "suspend.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.openrgb}/bin/openrgb --noautoconnect -m off";
      };
    };

    services.lact.enable = true;

    environment.systemPackages = with pkgs; [
      openrgb
      rocmPackages.rocm-smi
      (lib.hiPrio (btop.override { rocmSupport = true; }))
      ddcutil
    ];
    services.udev.packages = [ pkgs.openrgb ];
  };
}
