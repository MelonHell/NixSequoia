{
  lib,
  writeShellApplication,
  coreutils,
  vm,
}:

writeShellApplication {
  name = "plasma-preview";
  runtimeInputs = [ coreutils ];
  text = ''
    preview_runner="${lib.getExe vm}"
    if [[ "''${1:-}" == --fresh ]]; then
      shift
      preview_dir="$(mktemp -d)"
      trap 'rm -rf -- "$preview_dir"' EXIT
      export NIX_DISK_IMAGE="$preview_dir/desktop.qcow2"
      "$preview_runner" "$@"
      exit
    fi

    preview_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/plasma-preview"
    export NIX_DISK_IMAGE="''${NIX_DISK_IMAGE:-$preview_dir/sequoia-shell.qcow2}"
    mkdir -p "$(dirname -- "$NIX_DISK_IMAGE")"
    exec "$preview_runner" "$@"
  '';
}
