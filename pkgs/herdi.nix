# Herdi: herdr-remote's menu-bar app (agent status, notifications, approvals).
# The DMG is APFS, which undmg cannot read, so unpack it with 7-Zip.
{ stdenvNoCC, fetchurl, _7zz }:

stdenvNoCC.mkDerivation rec {
  pname = "herdi";
  version = "0.8.1";
  src = fetchurl {
    url = "https://github.com/dcolinmorgan/herdr-remote/releases/download/v${version}/Herdi-${version}.dmg";
    hash = "sha256-IbFq8ECWEVjf3Fv3PTFIbiYWN6ynYvpfXtVYHQ4t+dU=";
  };
  nativeBuildInputs = [ _7zz ];
  unpackPhase = "7zz x -snld $src";
  installPhase = ''
    mkdir -p $out/Applications
    cp -R "$(find . -maxdepth 3 -name Herdi.app | head -1)" $out/Applications/
  '';
}
