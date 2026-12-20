{ lib, pkgs, isWsl, ... }:

let
  # Helix plugins (loaded in helix/init.scm): main, locked in noctalia/flake.lock until `rb -u`
  plugin = name: with (lib.importJSON ./noctalia/flake.lock).nodes."helix-${name}".locked; {
    inherit name;
    path = builtins.fetchTarball { url = "https://github.com/${owner}/${repo}/archive/${rev}.tar.gz"; sha256 = narHash; };
  };

  # Lean's goals as Markdown, for Zed (zed/settings.json). Latest release
  leanProxy = pkgs.rustPlatform.buildRustPackage rec {
    pname = "lean-proxy";
    version = (builtins.fromJSON (builtins.readFile
      (builtins.fetchurl "https://api.github.com/repos/reuixiy7/zed-lean4/releases/latest"))).tag_name;
    src = builtins.fetchTarball "https://github.com/reuixiy7/zed-lean4/archive/refs/tags/${version}.tar.gz";
    cargoLock.lockFile = "${src}/Cargo.lock";
    buildAndTestSubdir = "proxy";
  };
in
{
  environment.systemPackages = with pkgs; [
    # Helix with plugin support
    (symlinkJoin {
      name = "helix"; paths = [ steelix ]; nativeBuildInputs = [ makeWrapper ];
      # -v: info log in ~/.cache/helix/helix.log, to see what the editor loop did last before a freeze
      postBuild = "wrapProgram $out/bin/hx --add-flags -v --set STEEL_SEARCH_PATHS ${linkFarm "helix-plugins" (map plugin [ "oil" "notify" "smooth-scroll" "tmux-navigator" ])}";
    })
    nodejs typst rustc cargo lua ruby nim nimble podman-compose sqlite-interactive # nimlangserver crashes without nimble
    distrobox
    gdb openssl
    lldb dosfstools
    basedpyright clang-tools vscode-langservers-extracted typescript-language-server typescript
    tailwindcss-language-server emmet-language-server rust-analyzer bash-language-server shellcheck intelephense sqls nixd ruff
    texlab tinymist taplo yaml-language-server marksman lua-language-server ruby-lsp nimlangserver
    eslint
  ] ++ lib.optionals (!isWsl) [
    (makeDesktopItem {
      name = "helix"; desktopName = "Helix"; exec = "foot hx %F";
      mimeTypes = [ "text/plain" ]; categories = [ "Development" "TextEditor" ];
    })
    zed-editor leanProxy
    distroshelf android-tools imhex
    lean4 (texliveBasic.withPackages (ps: with ps; [ collection-latex collection-latexrecommended collection-fontsrecommended collection-fontsextra collection-latexextra collection-langeuropean latexmk ]))   # 5 GiB: not in WSL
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
