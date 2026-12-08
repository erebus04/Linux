"""Pfade zu Skripten, Layouts und Cache.

Im Repo liegt die App unter app/, die Skripte unter scripts/ und die Layouts unter layouts/.
Ein späteres Paket kann den Ort mit NORD_DESK_ROOT (z. B. /usr/share/nord-desk) festlegen.
"""

import os
from pathlib import Path

ROOT = Path(os.environ.get("NORD_DESK_ROOT", Path(__file__).resolve().parents[2]))
SCRIPTS_DIR = ROOT / "scripts"
LAYOUTS_DIR = ROOT / "layouts"
QML_DIR = Path(__file__).resolve().parent / "qml"

CACHE_DIR = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "nord-desk"

# Quelle der Arch-Wallpaper (Paket archlinux-wallpaper); zum Testen überschreibbar
WALLPAPER_SRC = Path(os.environ.get("NORD_DESK_WALLPAPER_SRC", "/usr/share/backgrounds/archlinux"))
