"""Pfade zu Skripten, Layouts und Cache.

Im Repo liegt die App unter app/, die Skripte unter scripts/ und die Layouts unter layouts/.
Ein späteres Paket kann den Ort mit DESKTOP_STUDIO_ROOT (z. B. /usr/share/desktop-studio) festlegen.
"""

import os
from pathlib import Path

ROOT = Path(os.environ.get("DESKTOP_STUDIO_ROOT", Path(__file__).resolve().parents[2]))
SCRIPTS_DIR = ROOT / "scripts"
LAYOUTS_DIR = ROOT / "layouts"
QML_DIR = Path(__file__).resolve().parent / "qml"

CACHE_DIR = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "desktop-studio"

# Quelle der Arch-Wallpaper (Paket archlinux-wallpaper); zum Testen überschreibbar
WALLPAPER_SRC = Path(os.environ.get("DESKTOP_STUDIO_WALLPAPER_SRC", "/usr/share/backgrounds/archlinux"))

# MikOS-Vorgaben (Format und Regeln: docs/VORGABEN.md im mikos-Repo); zum Testen überschreibbar
MIKOS_DEFAULTS = Path(os.environ.get("DESKTOP_STUDIO_MIKOS_DEFAULTS", "/usr/share/mikos/defaults.conf"))
