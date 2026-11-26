# affinity-cli: drive the Affinity app (com.canva.affinity) through its own
# local MCP server and JavaScript SDK. Talks only to [::1] on this Mac.
# Its SDK guide (docs/, examples/) is not in the npm files list, so it is
# copied to share/affinity-cli for the explicit-only `affinity` skill.
{ buildNpmPackage, fetchFromGitHub }:

buildNpmPackage {
  pname = "affinity-cli";
  version = "0.1.0-unstable-2026-06-17";
  src = fetchFromGitHub {
    owner = "johanvillalbab";
    repo = "affinity-cli";
    rev = "5fa4982a37d708876aaefa8a3353c5f0ef90426c";
    hash = "sha256-lEA74RY4OLP5m/YJfvYUztW91H5FDaN5awuobhKhZgc=";
  };
  npmDepsHash = "sha256-M1y3a2rydM3lQBEzlDf86jUZscD9Se76Ast8UjN8j8o=";
  dontNpmBuild = true;

  postInstall = ''
    mkdir -p $out/share/affinity-cli
    cp -R docs examples CLAUDE.md $out/share/affinity-cli/
  '';
}
