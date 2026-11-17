# Herdi: herdr-remote's menu-bar app (agent status, notifications, approvals).
# Built from our fork (github.com/manuelgloeckler/herdr-remote, branch manug):
# grouped by project, remote ssh arguments quoted, self-updater off. The bundle
# metadata and icon come from the upstream release DMG (APFS, which undmg cannot
# read, so 7-Zip unpacks it).
{ swiftPackages, fetchurl, fetchFromGitHub, _7zz }:

let
  version = "0.8.1";
  release = fetchurl {
    url = "https://github.com/dcolinmorgan/herdr-remote/releases/download/v${version}/Herdi-${version}.dmg";
    hash = "sha256-IbFq8ECWEVjf3Fv3PTFIbiYWN6ynYvpfXtVYHQ4t+dU=";
  };
in
# Swift builds need the Swift stdenv: plain stdenv cannot link Package.swift.
swiftPackages.stdenv.mkDerivation {
  pname = "herdi";
  inherit version;
  src = fetchFromGitHub {
    owner = "manuelgloeckler";
    repo = "herdr-remote";
    rev = "666a9f385897c270a205d7b43ba552cc1927838e";
    hash = "sha256-S4GfrMdWtjmS361Ce0IGknAqxU7aHPMOSgY9vlk1lvg=";
  };
  sourceRoot = "source/herdi-mac";
  nativeBuildInputs = [ _7zz swiftPackages.swift swiftPackages.swiftpm ];

  installPhase = ''
    7zz x -snld -o"$TMPDIR/release" ${release} >/dev/null
    mkdir -p $out/Applications
    cp -R "$(find "$TMPDIR/release" -maxdepth 3 -name Herdi.app | head -1)" $out/Applications/
    chmod -R u+w $out/Applications/Herdi.app
    # The release's bundle signature no longer matches the new binary; the
    # linker's ad-hoc signature on the binary is enough to run locally.
    rm -rf $out/Applications/Herdi.app/Contents/_CodeSignature
    cp "$(swiftpmBinPath)/Herdi" $out/Applications/Herdi.app/Contents/MacOS/Herdi
  '';
}
