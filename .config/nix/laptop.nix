{ lib, pkgs, isLaptop, ... }:

let
  # Panel ABM (0-4): dims the backlight, brightens the image. 2 on battery, off on AC.
  abm = pkgs.writeShellScript "abm" ''
    level=2; [ "$(cat /sys/class/power_supply/ADP1/online)" = 1 ] && level=0
    for f in /sys/class/drm/card*-eDP-1/amdgpu/panel_power_savings; do echo $level > "$f"; done
  '';
in
{
  config = lib.mkIf isLaptop {
    services.udev.extraRules = ''
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver"
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set balanced"
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="${abm}"
    '';
    # udev's run at boot doesn't stick: set it again once the greeter is up, and after sleep
    systemd.services.abm = {
      wantedBy = [ "graphical.target" "post-resume.target" ];
      after = [ "display-manager.service" "post-resume.target" ];
      serviceConfig = { Type = "oneshot"; ExecStart = abm; };
    };

    powerManagement.powertop.enable = true;

    hardware.bluetooth.powerOnBoot = true;

    services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
    systemd.sleep.settings.Sleep.HibernateDelaySec = "30min";
    # No boot.resumeDevice: systemd saves where it hibernated in an EFI variable and resumes from there
    swapDevices = [ { device = "/var/lib/swapfile"; size = 16 * 1024; } ];   # MiB, >= RAM; inside LUKS
  };
}
