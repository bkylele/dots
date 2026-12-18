{
symlinkJoin,
makeWrapper,
lib,
emacs-pgtk,
}:
let
  emacsWithPlugins = emacs-pgtk.pkgs.withPackages (epkgs: with epkgs; [
    use-package
    evil
    evil-collection
    evil-escape
    evil-surround
    evil-commentary
    undo-tree
    avy
    magit
    consult
    embark-consult
    embark
    which-key
    transient
    nix-mode
  ]); 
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
