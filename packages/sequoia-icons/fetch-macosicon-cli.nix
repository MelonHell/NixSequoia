{
  cacert,
  lib,
  python3,
  writeShellApplication,
}:

writeShellApplication {
  name = "sequoia-fetch-macosicon";
  runtimeInputs = [ python3 ];
  text = ''
    export SSL_CERT_FILE="''${SSL_CERT_FILE:-${cacert}/etc/ssl/certs/ca-bundle.crt}"
    exec ${python3}/bin/python3 ${./fetch_macosicon.py} "$@"
  '';
  meta = {
    description = "Fetch an icon from macosicons.com and output its NixSequoia override snippet";
    platforms = lib.platforms.linux;
  };
}
