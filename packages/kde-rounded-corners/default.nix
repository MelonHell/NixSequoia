{ kde-rounded-corners }:

kde-rounded-corners.overrideAttrs (old: {
  # KWin already premultiplies outline colors. Apply their alpha only once.
  patchFlags = [
    "-p1"
    "-F0"
  ];
  patches = (old.patches or [ ]) ++ [ ./premultiplied-outline.patch ];
})
