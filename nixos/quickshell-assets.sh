source_dir=$1
output_dir=$2
mkdir -p "$output_dir"

# The packaged and live shell use the same module tree. In-place writes preserve
# Quickshell's file watches and deliver notifications for edits through virtiofs.
rsync -rt --inplace --modify-window=-1 --delete --prune-empty-dirs --chmod=Du+w,Fu+w \
  --exclude='.*' --exclude='*~' --exclude='*.frag.qsb*' "$source_dir/" "$output_dir/"

shopt -s globstar nullglob
shaders_changed=false
failed=false
for shader in "$output_dir"/**/*.frag; do
  binary="$shader.qsb"
  checksum=$(sha256sum < "$shader")
  if [[ "$(cat "$binary.sha256" 2>/dev/null)" == "$checksum" ]]; then continue; fi
  echo "$checksum" > "$binary.sha256"
  # Keep the last working binary while the shader is being edited.
  if qsb --qt6 -o "$binary.tmp" "$shader" && [[ -s "$binary.tmp" ]]; then
    mv -- "$binary.tmp" "$binary"
    shaders_changed=true
  else
    rm -f -- "$binary.tmp"
    failed=true
  fi
done
for asset in "$output_dir"/**/*.frag.qsb*; do
  if [[ ! -f ${asset%.qsb*} ]]; then
    if [[ "$asset" == *.qsb ]]; then shaders_changed=true; fi
    rm -- "$asset"
  fi
done
if "$shaders_changed"; then echo shaders; fi
! "$failed"
