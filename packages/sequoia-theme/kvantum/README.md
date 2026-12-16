The build installs `Sequoia-Dark` with colors from
[`Appearance.mjs`](../../../quickshell/design/Appearance.mjs).
[`generate.py`](generate.py) draws surfaces, indicators, tab highlights,
selection, progress and slider tracks, and parts of the scrollbar thumb.
`Sequoia.kvconfig` defines the widget dimensions and state mappings.

[`macsequoia-compat.svg`](macsequoia-compat.svg) holds the remaining
MacSequoia-kde artwork and only the definitions it references. It keeps
the original coordinates and includes shadows, focus and control borders,
selected checkbox and radio marks, slider knobs, scrollbar ends and tab
close indicators. The generator can emit its artwork without this file.
[MacSequoia-kde source](https://github.com/vinceliuice/MacSequoia-kde/tree/9d689859b541deb49731c900ef168c4985589b10/Kvantum/MacSequoia) · [License](LICENSE)
