{ lib, pkgs, isLaptop, ... }:

{
  config = lib.mkIf isLaptop {
    services.udev.extraRules = ''
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver"
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set balanced"
      # Panel ABM (0-4): dims the backlight, brightens the image
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${pkgs.bash}/bin/sh -c 'echo 2 > /sys/class/drm/card*-eDP-1/amdgpu/panel_power_savings'"
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="${pkgs.bash}/bin/sh -c 'echo 0 > /sys/class/drm/card*-eDP-1/amdgpu/panel_power_savings'"
    '';

    powerManagement.powertop.enable = true;

    hardware.bluetooth.powerOnBoot = true;

    services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
    systemd.sleep.settings.Sleep.HibernateDelaySec = "30min";
    # No boot.resumeDevice: systemd saves where it hibernated in an EFI variable and resumes from there
    swapDevices = [ { device = "/var/lib/swapfile"; size = 16 * 1024; } ];   # MiB, >= RAM; inside LUKS
  };
}
