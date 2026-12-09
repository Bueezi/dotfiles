# WSL's counterpart of header.nix (NixOS-WSL on Windows): the CLI part of the PCs, no desktop.
# Its /etc/nixos stub and install: windows-builder's install-apps.ps1
{ lib, pkgs, ... }:

let
  win = "/mnt/c/Windows";
  winHome = "/mnt/c/Users/PC";   # the account windows-builder makes
  ps = "${win}/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -Command";
  # Windows' clipboard behind the wl-copy/wl-paste names Helix, tmux, yazi and `copy` call. No primary selection
  wl-copy = pkgs.writeShellScriptBin "wl-copy" ''
    while [ $# -gt 0 ]; do
      case $1 in
        -p|--primary) exec cat >/dev/null ;;
        -t|--type) shift ;;
        --) shift; break ;;
        -*) ;;
        *) break ;;
      esac
      shift
    done
    tmp=$(mktemp)
    if [ $# -gt 0 ]; then printf %s "$*"; else cat; fi >"$tmp"
    [ -s "$tmp" ] || { rm -f "$tmp"; exec ${win}/System32/clip.exe </dev/null; }
    # PowerShell (~0.6 s) in the background, like wl-copy's own fork. Not clip.exe: it garbles one-character
    # non-ASCII text without a BOM, and keeps the BOM
    setsid -f sh -c '${ps} "[Console]::InputEncoding = [Text.Encoding]::UTF8; Set-Clipboard -Value ([Console]::In.ReadToEnd())" <"$1"; rm -f "$1"' _ "$tmp" >/dev/null 2>&1
  '';
  wl-paste = pkgs.writeShellScriptBin "wl-paste" ''
    nl=1
    for a; do
      case $a in
        -p|--primary) exit 0 ;;
        -l|--list-types) echo text/plain; exit ;;
        -n|--no-newline) nl= ;;
      esac
    done
    ${ps} '[Console]::OutputEncoding = [Text.Encoding]::UTF8; [Console]::Out.Write((Get-Clipboard -Raw))' | tr -d '\r'
    [ -z "$nl" ] || echo
  '';
  # `open`, yazi: files and links open in their Windows app
  xdg-open = pkgs.writeShellScriptBin "xdg-open" ''
    for f; do
      [ -e "$f" ] && f=$(wslpath -w "$f")
      ${win}/explorer.exe "$f"
    done
    exit 0   # explorer.exe returns 1 when it worked
  '';
in
{
  imports = [ <nixos-wsl/modules> ./packages.nix ./dev.nix ./tools.nix ];
  _module.args.isWsl = true;

  wsl = { enable = true; defaultUser = "ben"; };
  networking.hostName = "wsl";

  # base.nix's shell, Nix and locale parts
  time.timeZone = "Europe/Brussels";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings.LC_TIME = "en_GB.UTF-8";
  programs.git.enable = true;
  environment.variables.EDITOR = "hx";
  programs.fish = { enable = true; generateCompletions = false; };
  documentation.man.cache.enable = false;
  documentation.nixos.enable = false;
  documentation.doc.enable = false;
  environment.localBinInPath = true;
  systemd.tmpfiles.rules = [ "L+ /bin/bash - - - - ${pkgs.bashInteractive}/bin/bash" ];
  nix = {
    settings.experimental-features = [ "nix-command" "flakes" ];
    gc = { automatic = true; dates = "daily"; options = "--delete-older-than 5d"; };
    optimise.automatic = true;
    extraOptions = "!include /home/ben/.config/nix/github-token.conf";
  };
  nixpkgs.config.allowUnfree = true;
  programs.nix-ld.enable = true;   # VS Code's WSL server, prebuilt binaries

  environment.systemPackages = map lib.hiPrio [ wl-copy wl-paste xdg-open ];
  # No Noctalia to render this template: one fixed palette
  environment.variables.STARSHIP_CONFIG = pkgs.writeText "starship.toml" (builtins.replaceStrings
    (map (c: "{{colors.${c}.default.hex}}") [ "primary" "secondary" "tertiary" "error" "outline" "on_surface_variant" ])
    [ "#fab79c" "#e2bfb2" "#d0c888" "#ffb4ab" "#9f8d87" "#d6c2bb" ]
    (builtins.readFile ../noctalia/templates/starship.toml));

  # LibreWolf on Windows reads its prefs here (the Noctalia part skips itself there: no Components),
  # and the black userChrome/userContent from each profile's chrome folder
  systemd.user.services.librewolf-prefs = {
    wantedBy = [ "default.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      lw=$HOME/.config/librewolf
      install -Dm644 $lw/prefs.js ${winHome}/.librewolf/librewolf.overrides.cfg
      for p in ${winHome}/AppData/Roaming/librewolf/Profiles/*/; do
        if [ -d "$p" ]; then install -Dm644 -t "$p/chrome" $lw/userChrome.css $lw/userContent.css; fi
      done
    '';
  };
  systemd.user.paths.librewolf-prefs = {
    wantedBy = [ "default.target" ];
    pathConfig.PathChanged = map (f: "%h/.config/librewolf/${f}") [ "prefs.js" "userChrome.css" "userContent.css" ];
  };

  system.stateVersion = "26.05";
}
