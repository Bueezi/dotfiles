{ lib, pkgs, ... }:

let
  # Helix plugins (loaded in helix/init.scm): main, locked in noctalia/flake.lock until `rb -u`
  plugin = name: with (lib.importJSON ./noctalia/flake.lock).nodes."helix-${name}".locked; {
    inherit name;
    path = builtins.fetchTarball { url = "https://github.com/${owner}/${repo}/archive/${rev}.tar.gz"; sha256 = narHash; };
  };
in
{
  environment.systemPackages = with pkgs; [
    (makeDesktopItem {
      name = "helix"; desktopName = "Helix"; exec = "foot hx %F";
      mimeTypes = [ "text/plain" ]; categories = [ "Development" "TextEditor" ];
    })
    # A wrapper, not .override: that rebuilt all of VSCodium on every update
    (symlinkJoin {
      name = "vscodium"; paths = [ vscodium ]; nativeBuildInputs = [ makeWrapper ];
      postBuild = "wrapProgram $out/bin/codium --add-flags --password-store=gnome-libsecret";
    })
    # Helix with plugin support
    (symlinkJoin {
      name = "helix"; paths = [ steelix ]; nativeBuildInputs = [ makeWrapper ];
      postBuild = "wrapProgram $out/bin/hx --set STEEL_SEARCH_PATHS ${linkFarm "helix-plugins" (map plugin [ "oil" "notify" "smooth-scroll" "tmux-navigator" ])}";
    })
    nodejs typst rustc cargo lean4 lua ruby nim nimble podman-compose sqlite-interactive # nimlangserver crashes without nimble
    distrobox distroshelf
    android-tools
    (texliveBasic.withPackages (ps: with ps; [ collection-latex collection-latexrecommended collection-fontsrecommended collection-fontsextra collection-latexextra collection-langeuropean latexmk ])) gdb openssl
    lldb imhex dosfstools
    basedpyright clang-tools vscode-langservers-extracted typescript-language-server typescript
    tailwindcss-language-server emmet-language-server rust-analyzer bash-language-server shellcheck intelephense sqls nixd ruff
    texlab tinymist taplo yaml-language-server marksman lua-language-server ruby-lsp nimlangserver
    eslint
  ];

  environment.sessionVariables = {
    RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
  };

  virtualisation = {
    containers.enable = true;
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };
  };
}
