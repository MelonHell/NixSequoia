{
  cacert,
  lib,
  python3,
  stdenvNoCC,
}:

{
  id ? null,
  url ? null,
  hash,
}:

let
  ref =
    if id != null && url != null then
      throw "sequoia.icons.overrides.*.macosIcons: specify either 'id' or 'url', not both"
    else if id != null then
      id
    else if url != null then
      url
    else
      throw "sequoia.icons.overrides.*.macosIcons: one of 'id' or 'url' is required";
  safeName = lib.strings.sanitizeDerivationName "macosicon-${
    if id != null then id else baseNameOf url
  }";
in
stdenvNoCC.mkDerivation {
  name = safeName;
  nativeBuildInputs = [
    cacert
    python3
  ];
  dontUnpack = true;
  dontPatch = true;
  dontConfigure = true;
  dontFixup = true;

  outputHashMode = "flat";
  outputHashAlgo = "sha256";
  outputHash = hash;
  impureEnvVars = lib.fetchers.proxyImpureEnvVars;

  buildPhase = ''
    runHook preBuild
    export SSL_CERT_FILE="''${NIX_SSL_CERT_FILE:-${cacert}/etc/ssl/certs/ca-bundle.crt}"
    ${python3}/bin/python3 ${./fetch_macosicon.py} --quiet --output "$out" ${lib.escapeShellArg ref}
    runHook postBuild
  '';

  installPhase = "true";
}
