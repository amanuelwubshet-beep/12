#!/usr/bin/env bash
# Install Noetic (AppImage) into the current user's applications menu.
#
# Usage:
#   ./noetic-linux-installer.sh [path/to/Noetic.AppImage]
#
# If no AppImage is given, the script looks in, in order:
#   ./Noetic.AppImage, ../release/Noetic-*.AppImage, ~/Applications/Noetic*.AppImage
set -euo pipefail

APP_NAME="Noetic"
APP_ID="noetic"
APPIMAGE_NAME="Noetic.AppImage"
ICON_NAME="noetic.png"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Locate the AppImage -----------------------------------------------------
find_appimage() {
  if [[ $# -ge 1 && -f "$1" ]]; then
    printf '%s\n' "$1"
    return 0
  fi
  local candidate
  for candidate in \
    "$SCRIPT_DIR/$APPIMAGE_NAME" \
    "$SCRIPT_DIR"/../release/Noetic-*.AppImage \
    "$HOME/Applications"/Noetic*.AppImage \
    "$PWD"/Noetic*.AppImage
  do
    if [[ -f "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

if ! SRC_APPIMAGE="$(find_appimage "$@")"; then
  cat >&2 <<'EOF'
Error: could not find a Noetic AppImage.
Pass its path explicitly, e.g.:
  ./noetic-linux-installer.sh /path/to/Noetic-1.0.0.AppImage
Or build one with `npm run setup` first.
EOF
  exit 1
fi

SRC_ICON="$SCRIPT_DIR/$ICON_NAME"
[[ -f "$SRC_ICON" ]] || SRC_ICON="$SCRIPT_DIR/../build/icon.png"

# --- Install -----------------------------------------------------------------
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local}/share/$APP_ID"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/512x512/apps"

mkdir -p "$INSTALL_DIR" "$BIN_DIR" "$APPS_DIR" "$ICON_DIR"

cp -f "$SRC_APPIMAGE" "$INSTALL_DIR/$APPIMAGE_NAME"
chmod +x "$INSTALL_DIR/$APPIMAGE_NAME"

if [[ -f "$SRC_ICON" ]]; then
  cp -f "$SRC_ICON" "$ICON_DIR/$ICON_NAME"
fi

cat > "$BIN_DIR/$APP_ID" <<EOF
#!/usr/bin/env bash
exec "$INSTALL_DIR/$APPIMAGE_NAME" "\$@"
EOF
chmod +x "$BIN_DIR/$APP_ID"

cat > "$APPS_DIR/$APP_ID.desktop" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=$APP_NAME
GenericName=Flashcard Generator
Comment=Turn PDF textbooks into flashcards and questions
Exec=$INSTALL_DIR/$APPIMAGE_NAME %U
TryExec=$INSTALL_DIR/$APPIMAGE_NAME
Icon=$APP_ID
Terminal=false
Categories=Education;X-Study;
Keywords=flashcards;study;pdf;textbook;quiz;education;revision;
StartupNotify=true
StartupWMClass=$APP_ID
EOF

update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
gtk-update-icon-cache "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor" >/dev/null 2>&1 || true

echo "Installed $APP_NAME from: $SRC_APPIMAGE"
echo "Launcher: $APPS_DIR/$APP_ID.desktop"
echo "Command:  $BIN_DIR/$APP_ID"
echo "If it does not appear in the menu immediately, log out/in or run: update-desktop-database ~/.local/share/applications"
