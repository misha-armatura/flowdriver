FlowDriver Ubuntu Beta
======================

This archive is the Ubuntu beta distribution.

Run from terminal:

  ./flowdriver

Optional desktop launcher install:

  mkdir -p ~/.local/share/applications ~/.local/share/icons/hicolor/scalable/apps
  cp flowdriver.desktop ~/.local/share/applications/
  cp icons/hicolor/scalable/apps/flowdriver.svg ~/.local/share/icons/hicolor/scalable/apps/
  update-desktop-database ~/.local/share/applications 2>/dev/null || true

Notes:
- Built and smoke-tested on Ubuntu 24.04.
- macOS and Windows builds are experimental manual CI targets for now.
