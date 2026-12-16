{
  lib,
  writeShellApplication,
  python3,
  vm,
}:

writeShellApplication {
  name = "plasma-preview-shot";
  text = ''
    exec ${lib.getExe (python3.withPackages (ps: [ ps.pillow ]))} ${./shot.py} ${lib.getExe vm} "$@"
  '';
}
