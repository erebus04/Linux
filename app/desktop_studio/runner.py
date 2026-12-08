"""Führt die Shell-Skripte aus und reicht ihre Ausgabe an die Oberfläche weiter.

Die Skripte rufen bei Bedarf sudo auf. Ohne Terminal würde sudo scheitern, deshalb
legt der Runner ein kleines sudo-Hilfsskript vor den PATH, das sudo mit -A (askpass)
startet. Das Passwort fragt dann ksshaskpass in einem KDE-Dialog ab.
"""

import os
import re
import shutil
import tempfile
from pathlib import Path

from PySide6.QtCore import Property, QObject, QProcess, QProcessEnvironment, Signal, Slot

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def _shim_dir() -> Path | None:
    """Verzeichnis mit dem sudo-Hilfsskript, nur für den aktuellen Benutzer lesbar."""
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    base = Path(runtime) if runtime and Path(runtime).is_dir() else Path(tempfile.mkdtemp(prefix="desktop-studio-"))
    shim_dir = base / "desktop-studio-bin"
    shim_dir.mkdir(mode=0o700, exist_ok=True)
    if shim_dir.stat().st_uid != os.getuid():
        return None
    shim = shim_dir / "sudo"
    shim.write_text('#!/bin/sh\nexec /usr/bin/sudo -A "$@"\n')
    shim.chmod(0o700)
    return shim_dir


def askpass_available() -> bool:
    return bool(shutil.which("ksshaskpass") or shutil.which("ssh-askpass"))


def process_environment() -> QProcessEnvironment:
    env = QProcessEnvironment.systemEnvironment()
    askpass = shutil.which("ksshaskpass") or shutil.which("ssh-askpass")
    if askpass:
        shim_dir = _shim_dir()
        if shim_dir:
            env.insert("SUDO_ASKPASS", askpass)
            env.insert("PATH", f"{shim_dir}:{env.value('PATH')}")
    env.insert("TERM", "dumb")
    return env


class ScriptRunner(QObject):
    """Ein Skript zur Zeit; Ausgabe landet in `log`, Ende in `finished(code)`."""

    busyChanged = Signal()
    logChanged = Signal()
    finished = Signal(int)

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self._proc: QProcess | None = None
        self._log = ""

    def _get_busy(self) -> bool:
        return self._proc is not None

    def _get_log(self) -> str:
        return self._log

    busy = Property(bool, _get_busy, notify=busyChanged)
    log = Property(str, _get_log, notify=logChanged)

    @Slot()
    def clear(self) -> None:
        if not self._proc:
            self._log = ""
            self.logChanged.emit()

    def message(self, text: str) -> None:
        """Zeigt eine Meldung im Protokoll, ohne ein Skript zu starten."""
        if self._proc is None:
            self._log = text if text.endswith("\n") else text + "\n"
            self.logChanged.emit()

    def start(self, program: Path, args: list[str]) -> bool:
        if self._proc is not None:
            return False
        self._log = f"$ {program.name} {' '.join(args)}\n"
        if not askpass_available():
            self._log += ("Hinweis: ksshaskpass ist nicht installiert – Schritte, die sudo brauchen, "
                          "schlagen fehl (sudo pacman -S ksshaskpass).\n")
        self.logChanged.emit()

        proc = QProcess(self)
        proc.setProcessEnvironment(process_environment())
        proc.setProcessChannelMode(QProcess.ProcessChannelMode.MergedChannels)
        proc.setStandardInputFile(QProcess.nullDevice())
        proc.setWorkingDirectory(str(program.parent))
        proc.readyReadStandardOutput.connect(self._read)
        proc.finished.connect(self._done)
        proc.errorOccurred.connect(self._error)
        self._proc = proc
        self.busyChanged.emit()
        proc.start(str(program), args)
        return True

    def _append(self, text: str) -> None:
        self._log += text
        self.logChanged.emit()

    def _read(self) -> None:
        if self._proc is None:
            return
        data = bytes(self._proc.readAllStandardOutput().data()).decode(errors="replace")
        if data:
            self._append(ANSI.sub("", data))

    def _finish(self, code: int, note: str) -> None:
        self._append(note)
        proc, self._proc = self._proc, None
        if proc is not None:
            proc.deleteLater()
        self.busyChanged.emit()
        self.finished.emit(code)

    def _done(self, code: int, _status: QProcess.ExitStatus) -> None:
        self._read()
        self._finish(code, "\n✔ Fertig\n" if code == 0 else f"\n✘ Abgebrochen (Code {code})\n")

    def _error(self, error: QProcess.ProcessError) -> None:
        if error == QProcess.ProcessError.FailedToStart:
            self._finish(-1, "\n✘ Skript konnte nicht gestartet werden – ist es ausführbar?\n")
