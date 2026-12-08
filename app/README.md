# Desktop Studio – App

Kleine Kirigami-App (Python + PySide6), die die Skripte aus `../scripts/` unter einer Oberfläche bündelt.

| Seite      | Stand        | Was sie tut                                                             |
|------------|--------------|-------------------------------------------------------------------------|
| Wallpaper  | funktioniert | Vorschau der Arch-Wallpaper in 32:9, eigenes Bild, Desktop + Sperrbildschirm + SDDM |
| Layout     | funktioniert | Layouts aus `../layouts/` anwenden, „Rückgängig“ spielt die letzte Sicherung zurück |
| Theme      | MikOS / Platzhalter | auf MikOS: Vorgaben anzeigen, MikOS-Design wiederherstellen; sonst folgt Schritt 6 mit Polkit-Helper |

## Starten

Ausführliche Testanleitung mit Checkliste: [../docs/TESTEN.md](../docs/TESTEN.md)

```bash
cd ~/Linux/app
./install-local.sh     # installiert fehlende Pakete und legt einen Starter im Menü an
./desktop-studio       # oder direkt aus dem Terminal starten
```

Benötigte Pakete (alle aus den Arch-Quellen): `pyside6`, `kirigami`, `qqc2-desktop-style`,
`ksshaskpass`, `imagemagick`.
Wichtig: PySide6 aus **pacman** verwenden, nicht aus pip – nur die Arch-Version findet die
Kirigami-Module des Systems.

## Wie es funktioniert

- Die Oberfläche (`desktop_studio/qml/`) ruft Python-Backends auf (`wallpaper.py`, `layout.py`).
- Die Backends starten die bekannten Skripte und zeigen deren Ausgabe im Protokoll an.
- Braucht ein Skript `sudo`, fragt **ksshaskpass** das Passwort im KDE-Dialog ab.
- Die Wallpaper-Auswahl kommt direkt aus dem `CATALOG` in `scripts/ultrawide-wallpaper.sh`:
  ein neuer Eintrag dort erscheint automatisch in der App.
- Vorschaubilder landen in `~/.cache/desktop-studio/thumbs/`.
- Auf MikOS liest die App `/usr/share/mikos/defaults.conf` und richtet sich danach (siehe `../docs/MIKOS-ABGLEICH.md`).

## Aufbau

```
app/
  desktop-studio       Starter (Python-Modul aus dem Repo)
  install-local.sh     Abhängigkeiten + Menüeintrag
  desktop_studio/
    main.py            Qt-Anwendung, lädt qml/Main.qml
    runner.py          führt Skripte aus, sudo über askpass
    wallpaper.py       Katalog, Vorschaubilder, Aufruf ultrawide-wallpaper.sh
    layout.py          Layout-Liste, Aufruf apply-layout.sh
    mikos.py           liest /usr/share/mikos/defaults.conf, MikOS-Befehle
    paths.py           Pfade (DESKTOP_STUDIO_ROOT für ein späteres Paket)
    qml/               Main, WallpaperPage, LayoutPage, ThemePage, LogView
```
