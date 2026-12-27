{
  lib,
  symlinkJoin,
  quickshell,
  makeWrapper,
  wtype,
  dotool,
  curl,
  dconf,
  coreutils,
  procps,
}:
let
  # Programs the shell runs: wtype and dotool (on-screen keyboard), curl (weather, sun
  # location), dconf (desktop light/dark sync), df/ps (resource monitor).
  runtimePath = lib.makeBinPath [
    wtype
    dotool
    curl
    dconf
    coreutils
    procps
  ];
in
symlinkJoin {
  name = "my-quickshell";
  paths = [ quickshell ];
  nativeBuildInputs = [ makeWrapper ];
  meta.mainProgram = "quickshell";
  postBuild = ''
    wrapProgram $out/bin/quickshell \
      --add-flags "--path ${./.}" \
      --suffix PATH : ${runtimePath}
    wrapProgram $out/bin/qs \
      --add-flags "--path ${./.}" \
      --suffix PATH : ${runtimePath}
  '';
}
