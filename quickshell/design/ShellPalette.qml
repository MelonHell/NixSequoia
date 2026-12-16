import QtQuick

Palette {
    required property var tokens

    window: tokens.surface.window
    base: tokens.surface.content
    button: tokens.surface.control
    text: tokens.text.label
    windowText: tokens.text.label
    buttonText: tokens.text.label
    placeholderText: tokens.text.placeholder
    link: tokens.text.link
    linkVisited: tokens.text.visitedLink
    accent: tokens.control.accent
    highlight: tokens.selection.textBackground
    highlightedText: tokens.selection.foreground
    disabled.text: tokens.text.tertiaryLabel
    disabled.windowText: tokens.text.tertiaryLabel
    disabled.buttonText: tokens.text.tertiaryLabel
}
