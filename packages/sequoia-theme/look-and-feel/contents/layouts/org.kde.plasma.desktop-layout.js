// Quickshell provides the panels. Plasma manages the desktop and its icons.
for (const desktop of desktopsForActivity(currentActivity())) {
    desktop.wallpaperPlugin = "org.kde.image";
}
