"""MikOS-Vorgaben lesen und die MikOS-Befehle anbieten.

Ein MikOS-System ist eines, auf dem /usr/share/mikos/defaults.conf lesbar ist.
Format und Regeln stehen in docs/VORGABEN.md im mikos-Repo. Kurz:

- eine Zuweisung SCHLUESSEL="Wert" pro Zeile, Kommentare mit #, Trennung am ersten "="
- unbekannte Schlüssel überlesen, fehlende mit eigenem Rückfallwert abfangen
- nichts überschreiben, was einem MikOS-Paket gehört; zurück zur Vorgabe nur über
  APPLY_COMMAND (Design) und LAYOUT_COMMAND (Leisten)
"""

import os
import shlex
import shutil
from pathlib import Path

from PySide6.QtCore import Property, QObject, Signal, Slot

from . import paths
from .runner import ScriptRunner

SUPPORTED_VERSION = 1


def read_defaults(path: Path | None = None) -> dict[str, str]:
    path = path or paths.MIKOS_DEFAULTS
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        return {}
    values: dict[str, str] = {}
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key, value = key.strip(), value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
            value = value[1:-1]
        if key:
            values[key] = value
    return values


def is_mikos() -> bool:
    return paths.MIKOS_DEFAULTS.is_file() and os.access(paths.MIKOS_DEFAULTS, os.R_OK)


def defaults() -> dict[str, str]:
    return read_defaults() if is_mikos() else {}


def wallpaper_image(package_dir: str, size: str = "5120x1440") -> Path | None:
    """Bilddatei eines Plasma-Wallpaper-Pakets: passende Größe, sonst die größte Datei."""
    images = Path(package_dir) / "contents" / "images"
    if not images.is_dir():
        return None
    files = [f for f in images.iterdir() if f.is_file()]
    for f in files:
        if f.stem == size:
            return f
    return max(files, key=lambda f: f.stat().st_size, default=None)


def _pretty_decoration(theme: str) -> str:
    return "Plastik" if "plastik" in theme.lower() else theme


class MikosBackend(QObject):
    changed = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self._runner = ScriptRunner(self)
        self._values: dict[str, str] = {}
        self.reload()

    # --- Eigenschaften -----------------------------------------------------------------
    def _get_active(self) -> bool:
        return bool(self._values)

    def _get(self, key: str, fallback: str = "") -> str:
        return self._values.get(key, fallback)

    def _get_runner(self) -> QObject:
        return self._runner

    def _get_rows(self) -> list:
        v = self._get
        widget = v("WIDGET_STYLE")
        if widget.lower() == "kvantum" and v("KVANTUM_THEME"):
            widget = f"Kvantum ({v('KVANTUM_THEME')})"
        splash = v("SPLASH")
        rows = [
            ("Globales Design", v("LOOK_AND_FEEL")),
            ("Farbschema", v("COLOR_SCHEME")),
            ("Plasma-Stil", v("PLASMA_THEME")),
            ("Anwendungsstil", widget),
            ("Fensterdekoration", _pretty_decoration(v("DECORATION_THEME"))),
            ("GTK", v("GTK_THEME")),
            ("Symbole", v("ICON_THEME")),
            ("Mauszeiger", v("CURSOR_THEME")),
            ("Startbild nach der Anmeldung", "keines" if splash.lower() == "none" else splash),
            ("Wallpaper", v("WALLPAPER_NAME")),
            ("Anmeldebildschirm", f"{v('SDDM_THEME')} (Preset {v('SDDM_PRESET')})" if v("SDDM_THEME") else ""),
        ]
        return [{"label": label, "value": value} for label, value in rows if value]

    def _get_version_ok(self) -> bool:
        try:
            return int(self._get("MIKOS_DEFAULTS_VERSION", "1")) <= SUPPORTED_VERSION
        except ValueError:
            return False

    active = Property(bool, _get_active, notify=changed)
    versionSupported = Property(bool, _get_version_ok, notify=changed)
    wallpaperName = Property(str, lambda self: self._get("WALLPAPER_NAME", "MikOS"), notify=changed)
    wallpaperPath = Property(str, lambda self: self._get("WALLPAPER_PATH"), notify=changed)
    accentColor = Property(str, lambda self: self._get("ACCENT_COLOR"), notify=changed)
    applyCommand = Property(str, lambda self: self._get("APPLY_COMMAND", "mikos-look"), notify=changed)
    layoutCommand = Property(str, lambda self: self._get("LAYOUT_COMMAND", "mikos-look --layout"), notify=changed)
    infoCommand = Property(str, lambda self: self._get("INFO_COMMAND", "mikos-info"), notify=changed)
    sddmChangeable = Property(bool, lambda self: self._get("SDDM_BACKGROUND_CHANGE", "no").lower() == "yes",
                              notify=changed)
    designRows = Property("QVariantList", _get_rows, notify=changed)
    runner = Property(QObject, _get_runner, constant=True)

    # --- Aktionen ------------------------------------------------------------------------
    @Slot()
    def reload(self) -> None:
        self._values = defaults()
        self.changed.emit()

    def _run(self, command_line: str) -> bool:
        parts = shlex.split(command_line)
        exe = shutil.which(parts[0]) if parts else None
        if not exe:
            self._runner.message(f"✘ Befehl nicht gefunden: {command_line}")
            return False
        return self._runner.start(Path(exe), parts[1:])

    @Slot(result=bool)
    def applyDesign(self) -> bool:
        return self._run(self.applyCommand)

    @Slot(result=bool)
    def showInfo(self) -> bool:
        return self._run(self.infoCommand)
