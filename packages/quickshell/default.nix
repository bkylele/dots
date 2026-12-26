{
  lib,
  symlinkJoin,
  quickshell,
  makeWrapper,
  wtype,
}:
symlinkJoin {
  name = "my-quickshell";
  paths = [ quickshell ];
  nativeBuildInputs = [ makeWrapper ];
  meta.mainProgram = "quickshell";
  postBuild = ''
    wrapProgram $out/bin/quickshell \
      --add-flags "--path ${./.}" \
      --suffix PATH : ${lib.makeBinPath [ wtype ]}
    wrapProgram $out/bin/qs \
      --add-flags "--path ${./.}" \
      --suffix PATH : ${lib.makeBinPath [ wtype ]}
  '';
}
