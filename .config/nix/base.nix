{ lib, pkgs, modulesPath, ... }:

let
  # NixOS' Limine module, its menu as NixOS, Windows (extraEntries), then the generations collapsed
  limineDir = modulesPath + "/system/boot/loader/limine";
  patch = file: pairs: builtins.toFile file (lib.foldl' (text: p:
    let new = builtins.replaceStrings [ (lib.head p) ] [ (lib.last p) ] text;
    in if new == text then throw "base.nix: the Limine patch no longer applies to ${file}" else new
  ) (builtins.readFile (limineDir + "/${file}")) pairs);
  limineInstall = patch "limine-install.py" [
    [ ''f"/+{config('distroName')} {group_name}\n"'' ''f"/{config('distroName')} {group_name}\n"'' ]
    [ "config_file = config_header + config_file" ''config_file = config_header + str(config("extraEntries")) + config_file'' ]
    [ ''config_file += str(config("extraEntries"))'' "" ]
  ];
  limineModule = patch "limine.nix" [ [ "./limine-install.py" "${limineInstall}" ] ];
  # Windows' wallpaper (sync repo), cropped to 16:9: a smaller file for Limine to decode
  wallpaper = /home/ben/Documents/sync/wp/active/haven/wallhaven-po5ykj.jpg;
in
{
  disabledModules = [ "system/boot/loader/limine/limine.nix" ];
  imports = [ limineModule ];

  boot = {
    loader = {
      timeout = lib.mkDefault 0;   # menu once anyway: systemctl reboot --boot-loader-menu=10
      efi.canTouchEfiVariables = true;
      limine = {
        enable = true;
        maxGenerations = 3;
        # Keys made at install in /var/lib/sbctl, enrolled by hand (install.txt). sbctl signs Limine;
        # Limine checks kernels and initrds against the hashes in its config, which is enrolled into it.
        secureBoot = { enable = true; autoGenerateKeys = true; };
        style = {
          # NixOS' grey one until sync is cloned (not on the install ISO)
          wallpapers = lib.mkIf (builtins.pathExists wallpaper) [
            (pkgs.runCommand "boot-wallpaper.jpg" { } ''
              ${pkgs.imagemagick}/bin/magick ${wallpaper} -resize 2560x1440^ -gravity center -extent 2560x1440 -quality 90 $out
            '')
          ];
          interface = { brandingColor = "F0A070"; helpColor = "E0A878"; helpColorBright = "FFD08A"; };
          graphicalTerminal = { foreground = "F3E3CF"; background = "80140A05"; font.scale = "2x2"; };
        };
      };
    };
    initrd.luks.devices.cryptroot.crypttabExtraOpts = [ "tpm2-device=auto" ];
    kernelPackages = pkgs.linuxPackages_latest; # RDNA4 needs a recent kernel

    plymouth.enable = true;
    initrd.kernelModules = [ "amdgpu" ];   # splash at native resolution
    consoleLogLevel = 3;
    kernelParams = [ "quiet" "udev.log_level=3" "systemd.show_status=auto" ];
  };

  # Once per machine: `sudo tailscale up --accept-routes`
  services.tailscale = { enable = true; useRoutingFeatures = "client"; openFirewall = true; };
  services.resolved.enable = true;   # else Tailscale takes over all DNS

  services.printing.enable = true;
  services.avahi = { enable = true; nssmdns4 = true; openFirewall = true; };

  time.timeZone = "Europe/Brussels";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings.LC_TIME = "en_GB.UTF-8";

  users.users.ben = {
    isNormalUser = true;
    description = "Ben";
    extraGroups = [ "networkmanager" "wheel" "video" "dialout" "kvm" ];
  };

  programs.git.enable = true;
  environment.variables.EDITOR = "hx";

  programs.fish.enable = true;
  # Build time on every update (CLAUDE.md, rb speed)
  programs.fish.generateCompletions = false;
  documentation.man.cache.enable = false;
  documentation.nixos.enable = false;
  documentation.doc.enable = false;   # share/doc only (Rust's HTML docs: ~600 MiB); man pages stay
  environment.localBinInPath = true;
  systemd.tmpfiles.rules = [ "L+ /bin/bash - - - - ${pkgs.bashInteractive}/bin/bash" ];

  zramSwap.enable = true;

  hardware = {
    graphics = { enable = true; enable32Bit = true; };
    enableRedistributableFirmware = true;
    cpu.amd.updateMicrocode = true;
  };

  services.fwupd.enable = true;   # Limine's module signs its EFI app with the sbctl keys

  # Gamakay NS68 keyboard config over WebHID (gearhub.top). 70-: uaccess must come before 73-seat-late
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-gamakay.rules" ''
      KERNEL=="hidraw*", ATTRS{idVendor}=="3151", ATTRS{idProduct}=="502f|5026", TAG+="uaccess"
    '')
  ];

  security.rtkit.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa = { enable = true; support32Bit = true; };
    pulse.enable = true;
    # Its X11 error handler segfaults PipeWire when Xwayland goes away (apps then lose the mic)
    extraConfig.pipewire."99-no-x11-bell"."context.properties"."module.x11.bell" = false;
  };

  nix = {
    settings.experimental-features = [ "nix-command" "flakes" ];
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 5d";
    };
    optimise.automatic = true;
    # GitHub token (from `gh auth token`) against API rate limits; skipped when missing
    extraOptions = "!include /home/ben/.config/nix/github-token.conf";
  };
  nixpkgs.config.allowUnfree = true;

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = [ pkgs.alsa-lib ];

  programs.appimage = {
    enable = true;
    binfmt = true;
    package = pkgs.appimage-run.override {
      extraPkgs = pkgs: [
        pkgs.mpv-unwrapped pkgs.webkitgtk_4_1   # Nuvio
      ];
    };
  };
  # AppImages that update themselves: drop them in ~/.local/share/appimages, the menu follows
  systemd.user.services.appimage-menu = {
    wantedBy = [ "default.target" ];
    unitConfig = { StartLimitIntervalSec = 0; ConditionUser = "!@system"; };   # not the greeter
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeShellApplication {
        name = "appimage-menu";
        runtimeInputs = with pkgs; [ coreutils gnused gnugrep findutils squashfsTools ];
        text = builtins.readFile ./appimage-menu.sh;
      }}/bin/appimage-menu";
    };
  };
  systemd.user.paths.appimage-menu = {
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = "!@system";
    pathConfig = { PathChanged = "%h/.local/share/appimages"; MakeDirectory = true; };
  };
  services.flatpak.enable = true;
  environment.systemPackages = [ pkgs.sbctl ];

  system.stateVersion = "26.05";
}
