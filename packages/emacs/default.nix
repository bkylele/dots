{
  symlinkJoin,
  makeWrapper,
  lib,
  emacs-pgtk,
}:
let
  emacsWithPlugins = emacs-pgtk.pkgs.withPackages (
    epkgs: with epkgs; [
      evil
      evil-collection
      evil-surround
      evil-commentary
      avy
      undo-tree
      vertico
      marginalia
      consult
      embark-consult
      embark
      transient
      magit
      dashboard
      doom-modeline
      direnv

      # language specific
      nix-mode
    ]
  );
in
symlinkJoin {
  name = "my-emacs";
  paths = [ emacsWithPlugins ];
  nativeBuildInputs = [ makeWrapper ];
  postBuild = ''
    wrapProgram $out/bin/emacs \
      --add-flags "--init-directory=${./emacs}"
  '';
  meta.mainProgram = "emacs";
}
