{
  symlinkJoin,
  makeWrapper,
  runCommandLocal,
  lib,
  neovim-unwrapped,
  vimPlugins,
  fzf,
  ripgrep,
  git,
  fd,
}:
let
  nvimPlugins = with vimPlugins; [
    vim-fugitive
    vim-dispatch
    undotree
    nvim-lspconfig
    nvim-surround
    oil-nvim
    no-neck-pain-nvim
    luasnip
    vim-snippets
    fzf-lua

    # language specific
    typst-preview-nvim
    lean-nvim
    render-markdown-nvim
  ];

  runtimeDeps = [
    git
    fzf
    ripgrep
    fd
  ];

  packpath = runCommandLocal "packpath" { } ''
    mkdir -p $out/pack/nvim/{start,opt}

    ${lib.concatMapStringsSep "\n" (
      plugin: "ln -vsfT ${plugin} $out/pack/nvim/start/${lib.getName plugin}"
    ) nvimPlugins}
  '';

  nvimConfigPath = runCommandLocal "nvim-config" { } ''
    mkdir -p $out/
    cp -r ${./nvim}/* $out/
  '';
in
symlinkJoin {
  name = "my-neovim";
  paths = [ neovim-unwrapped ];
  nativeBuildInputs = [ makeWrapper ];
  postBuild = ''
    wrapProgram $out/bin/nvim \
      --prefix PATH : ${lib.makeBinPath runtimeDeps} \
      --add-flags "--cmd 'set packpath^=${packpath}'" \
      --add-flags "--cmd 'set runtimepath^=${nvimConfigPath}'" \
      --add-flags "-u ${nvimConfigPath}/init.lua"
  '';
  meta.mainProgram = "nvim";
}
