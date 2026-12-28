# Imported by the /etc/nixos stub (~/.config/scripts/configuration.nix), which sets hostName and isLaptop
{ ... }:

{
  imports = [
    ./base.nix
    ./session.nix
    ./packages.nix
    ./dev.nix
    ./tools.nix
    ./laptop.nix
    ./desktop.nix
    ./gaming.nix
    ./optional.nix
    ./librewolf.nix
    ./webapps.nix
    ./noctalia.nix
  ] ++ (if builtins.pathExists /home/ben/Documents/phone-lockdown/pc then [ /home/ben/Documents/phone-lockdown/pc ] else [ ]);
  _module.args.isWsl = false;   # wsl.nix: the same modules, without the desktop
}
