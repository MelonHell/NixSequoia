{
  kdePackages,
  replaceDirectDependencies,
}:

let
  placesKio = kdePackages.kio.overrideAttrs (old: {
    # Fuzz would silently shift a hunk after a Plasma update.
    patchFlags = [
      "-p1"
      "-F0"
    ];
    patches = (old.patches or [ ]) ++ [
      ./kio-places.patch
      ./kio-sequoia-chrome.patch
    ];
  });
in
# The Places styling uses Qt widget properties and leaves KIO's ABI intact.
# Replace the runtime dependency so KIO styling changes can reuse the Dolphin build.
(replaceDirectDependencies {
  drv = kdePackages.dolphin;
  replacements = [
    {
      oldDependency = kdePackages.kio;
      newDependency = placesKio;
    }
  ];
}).overrideAttrs
  (_: {
    inherit (kdePackages.dolphin) meta;
  })
