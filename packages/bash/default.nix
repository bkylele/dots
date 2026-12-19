{
  symlinkJoin,
  bash,
  makeWrapper,
  lib,
  fzf,
  zoxide,
  direnv,
}:
let
  initFile = "${./bash/.bashrc}";
in
symlinkJoin {
  name = "bash";
  paths = [ bash ];
  nativeBuildInputs = [ makeWrapper ];
  meta.mainProgram = "bash";
  passthru = { inherit initFile; };
  postBuild = ''
    wrapProgram "$out/bin/bash" \
      --prefix PATH : ${
        lib.makeBinPath [
          zoxide
          fzf
          direnv
        ]
      } \
      --add-flags "--init-file ${initFile}"
  '';
}
