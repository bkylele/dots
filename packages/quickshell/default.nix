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
  adw-gtk3,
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
  # adw-gtk3 so the GTK 3 theme the light/dark sync selects
  # (appearance.gtkThemeLight/Dark) lands in share/themes of whatever
  # profile installs the shell.
  paths = [
    quickshell
    adw-gtk3
  ];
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
