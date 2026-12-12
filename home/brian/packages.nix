{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  neovimPlugins = with pkgs.vimPlugins; [
    vim-fugitive
    vim-dispatch
    fzf-lua
    undotree
    nvim-lspconfig
    nvim-surround
    no-neck-pain-nvim
    luasnip
    vim-snippets
    oil-nvim

    # Linked straight into pack/start, so dependencies must be listed too.
    codecompanion-nvim
    plenary-nvim
    codecompanion-history-nvim
    codecompanion-spinner-nvim
    render-markdown-nvim

    # Language-specific plugins.
    typst-preview-nvim
    lean-nvim
    Coqtail
    vim-loves-dafny

  ];

  pythonWithPynvim = pkgs.python3.withPackages (pythonPackages: [
    pythonPackages.pynvim
  ]);
in
{
  users.users.brian.packages = with pkgs; [
    # Configured applications use their native XDG config paths. None of these
    # packages are wrapped to inject configuration or command-line arguments.
    bash
    kitty
    neovim-unwrapped

    jujutsu
    bc
    zoxide
    fzf
    htop
    ripgrep
    fd
    libnotify
    nodejs
    claude-code
    codex
    claude-agent-acp
    codex-acp
    pi-coding-agent
    wl-clipboard # Used by the Kakoune system-clipboard mapping.
    mpv
    # The explicitly selected KDE applications.
    kdePackages.dolphin
    kdePackages.kate
    kdePackages.spectacle
    vesktop
    slack
    xournalpp
    # zotero
    stremio-linux-shell
    catppuccin-cursors.mochaDark
    zoom-us
    vial
    kakoune
    android-tools

    # Neovim discovers this interpreter and its pynvim module from PATH.
    pythonWithPynvim

    emacs
  ];

  # Neovim searches XDG_DATA_DIRS, including the system profile's share/nvim/site.
  environment.systemPackages = [
    (pkgs.runCommand "dots-neovim-plugins" { } ''
      mkdir -p "$out/share/nvim/site/pack/dots/start"
      ${lib.concatMapStringsSep "\n" (plugin: ''
        ln -s ${plugin} "$out/share/nvim/site/pack/dots/start/${lib.getName plugin}"
      '') neovimPlugins}
    '')
  ];
  environment.pathsToLink = [ "/share/nvim" ];
}
