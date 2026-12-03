{ pkgs, ... }:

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
    helix nodejs rustc cargo lean4 lua ruby nim nimble podman-compose sqlite-interactive # nimlangserver crashes without nimble
    distrobox distroshelf
    android-tools
    (texliveBasic.withPackages (ps: with ps; [ collection-latex collection-latexrecommended collection-fontsrecommended collection-fontsextra collection-latexextra collection-langeuropean latexmk ])) gdb openssl
    lldb imhex dosfstools
    basedpyright clang-tools vscode-langservers-extracted typescript-language-server typescript
    tailwindcss-language-server emmet-language-server rust-analyzer bash-language-server shellcheck intelephense sqls nixd ruff
    texlab taplo yaml-language-server marksman lua-language-server ruby-lsp nimlangserver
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
