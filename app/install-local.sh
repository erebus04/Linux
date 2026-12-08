#!/usr/bin/env bash
# Legt einen Starter im Anwendungsmenü an, der Desktop Studio direkt aus diesem Repo startet.
# Entfernen: ./install-local.sh --remove
set -euo pipefail
here="$(dirname "$(readlink -f "$0")")"
target="${XDG_DATA_HOME:-$HOME/.local/share}/applications/io.github.erebus04.desktopstudio.desktop"

if [[ "${1:-}" == "--remove" ]]; then
  rm -f "$target" && echo "Starter entfernt: $target"
  exit 0
fi

missing=()
for pkg in pyside6 kirigami qqc2-desktop-style ksshaskpass imagemagick; do
  pacman -Qq "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done
if ((${#missing[@]})); then
  echo "Fehlende Pakete: ${missing[*]}"
  sudo pacman -S --needed "${missing[@]}"
fi

mkdir -p "$(dirname "$target")"
cat > "$target" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Desktop Studio
Comment=Wallpaper, Layout und Theme für KDE Plasma
Exec=${here}/desktop-studio
Icon=preferences-desktop-theme-global
Categories=Settings;DesktopSettings;Qt;KDE;
Terminal=false
DESKTOP
echo "Starter angelegt: $target"
