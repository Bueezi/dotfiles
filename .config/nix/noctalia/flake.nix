# Pins for what follows main (noctalia.nix, packages.nix, dev.nix); `rb -u` updates the lock
{
  inputs = {
    umbriel = { url = "github:noctalia-dev/umbriel";                    flake = false; };
    portal  = { url = "github:noctalia-dev/xdg-desktop-portal-umbriel"; flake = false; };
    claude-desktop = { url = "github:aaddrick/claude-desktop-debian";      flake = false; };
    fetch   = { url = "github:areofyl/fetch";                           flake = false; };
    helix-oil           = { url = "github:Ra77a3l3-jar/oil.hx";            flake = false; };
    helix-notify        = { url = "github:chuwy/notify.hx";                flake = false; };
    helix-tmux-navigator = { url = "github:piotrkwarcinski/hx-tmux-navigator"; flake = false; };
    helix-smooth-scroll = { url = "github:thomasschafer/smooth-scroll.hx"; flake = false; };
  };

  outputs = _: { };
}
