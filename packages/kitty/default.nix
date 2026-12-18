{
  symlinkJoin,
  kitty,
  makeWrapper,
  bash,
}:
symlinkJoin {
  name = "kitty-custom";
  paths = [ kitty ];
  nativeBuildInputs = [ makeWrapper ];
  meta.mainProgram = "kitty";
  postBuild = ''
    wrapProgram "$out/bin/kitty" \
      --set KITTY_CONFIG_DIRECTORY ${./kitty} \
      --add-flags "-o shell=${bash}/bin/bash"
  '';
}
