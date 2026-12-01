{ lib, pkgs, isLaptop, ... }:

let
  # Panel ABM (0-4): dims the backlight, brightens the image. 2 in power-saver, else off.
  abm = pkgs.writeShellScript "abm" ''
    level=0; grep -qx 'Profile=power-saver' /var/lib/power-profiles-daemon/state.ini && level=2
    for f in /sys/class/drm/card*-eDP-1/amdgpu/panel_power_savings; do echo $level > "$f"; done
  '';
in
{
  config = lib.mkIf isLaptop {
    services.udev.extraRules = ''
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver"
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set balanced"
    '';
    # power-profiles-daemon saves each profile change there; set again once the greeter is up, and after sleep
    systemd.paths.abm = {
      wantedBy = [ "multi-user.target" ];
      pathConfig.PathChanged = "/var/lib/power-profiles-daemon/state.ini";
    };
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
