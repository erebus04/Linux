# Abgleich Desktop Studio ↔ MikOS

**Grundsatz:** Auf einem MikOS-System verbiegt Desktop Studio nichts. MikOS legt
die Grundeinstellungen fest; die App übernimmt sie als Vorgabe und ändert nur
das, was der Benutzer ausdrücklich für sich ändern will – und nie Dateien, die
zu einem MikOS-Paket gehören.

**Maßgeblich** sind die MikOS-Vorgaben:

```
/usr/share/mikos/defaults.conf      (Paket mikos-settings)
```

Format, Schlüssel und Regeln stehen in `docs/VORGABEN.md` im `mikos`-Repo. Desktop
Studio und die Skripte hier lesen diese Datei, statt MikOS-Werte fest einzubauen.
Ändert sich in MikOS ein Theme, die Fensterdekoration oder das Wallpaper, zieht die
App ohne Änderung mit.

## Aktuelle MikOS-Vorgaben (Fassung 1, Stand 08.12.2026)

Nur zur Übersicht – die App liest die Werte aus der Datei.

| Bereich | Wert |
|---|---|
| Globales Design | `org.mikos.desktop` |
| Farbschema | `ColloidDarkNord` |
| Plasma-Stil | `Colloid-dark-nord` |
| Anwendungsstil | Kvantum `ColloidNordDark` |
| Fensterdekoration | Plastik (`kwin4_decoration_qml_plastik`) |
| GTK / Symbole / Mauszeiger | `Colloid-Dark-Nord` / `Colloid-Nord-Dark` / `Colloid-cursors` |
| Startbild nach der Anmeldung | keines (`SPLASH="none"`) |
| Wallpaper | „MikOS Gipfel“, `/usr/share/wallpapers/MikOS` |
| Layout | über `mikos-look --layout` |
| Anmeldebildschirm | `silent`, Preset `mikos`, von außen nicht änderbar (`SDDM_BACKGROUND_CHANGE="no"`) |

## Umsetzung in Desktop Studio

**Erkennung:** MikOS ist, wo `/usr/share/mikos/defaults.conf` lesbar ist (App,
`ultrawide-wallpaper.sh`, `apply-layout.sh`, `colloid-nord-setup.sh`). Zum Testen
lässt sich der Pfad mit `DESKTOP_STUDIO_MIKOS_DEFAULTS` umlenken.

| Bereich | Verhalten auf MikOS | Schlüssel |
|---|---|---|
| Theme | Seite *Theme* zeigt die Vorgaben an; einziger Knopf zum Ändern ist „MikOS-Design wiederherstellen“ (ruft `APPLY_COMMAND`); „Stand anzeigen“ ruft `INFO_COMMAND`. `colloid-nord-setup.sh` bricht mit Hinweis ab – keine Theme-Kopien im Benutzerprofil, keine `zz-silent-theme.conf`, keine Flatpak-Freigaben | `COLOR_SCHEME` … `SPLASH`, `APPLY_COMMAND`, `INFO_COMMAND` |
| Anmeldebildschirm | Haken und Regler ausgeblendet; `ultrawide-wallpaper.sh` überspringt SDDM auch beim Aufruf von Hand. Nichts unter `/usr/share/sddm` oder `/etc/sddm.conf.d` | `SDDM_*` |
| Wallpaper | „mikos“ ist erster Eintrag und Vorauswahl; gesetzt wird das Wallpaper-Paket direkt (Plasma wählt die passende Größe), ohne Kopie. Andere Wallpaper sind Benutzerwahl und landen unter `~/.local/share/wallpapers/ultrawide` | `WALLPAPER_NAME`, `WALLPAPER_PATH` |
| Layout | „MikOS-Standard“ ist erster Eintrag und Vorauswahl und ruft `LAYOUT_COMMAND` auf (keine Kopie des Layouts). In den App-Layouts zeigt der Startknopf das MikOS-Logo. Sicherung wie immer vorher | `LAYOUT_COMMAND`, `START_ICON` |
| Fassung | Neuere `MIKOS_DEFAULTS_VERSION` als bekannt → Warnung auf der Seite *Theme*; unbekannte Schlüssel werden überlesen, fehlende mit Rückfallwerten abgefangen | `MIKOS_DEFAULTS_VERSION` |

## Gegenproben (aus `docs/VORGABEN.md` im mikos-Repo)

- [ ] App öffnen, nichts ändern, schließen → `mikos-look` meldet keine beiseitegelegten Dateien
- [ ] In der App Wallpaper und Layout ändern →
      `pacman -Qkk mikos-settings mikos-sddm mikos-theme-kde mikos-theme-gtk mikos-icons mikos-desktop`
      meldet keine veränderten Paketdateien
- [ ] `mikos-update` → die Benutzerwahl aus der App (z. B. eigenes Wallpaper) bleibt erhalten
- [ ] `ls /etc/sddm.conf.d/` → keine `zz-silent-theme.conf`

## Beim Freeze von MikOS-Release 1 noch einmal prüfen

- [ ] Neue Schlüssel in `defaults.conf`, die die App anzeigen oder beachten sollte
- [ ] Neue `MIKOS_DEFAULTS_VERSION` → Leser in `app/desktop_studio/mikos.py` anpassen
      und `SUPPORTED_VERSION` erhöhen
- [ ] Soll der Anmelde-Hintergrund einmal änderbar sein, bekommt MikOS dafür einen
      eigenen Ort und Schlüssel – erst dann darf die App dort etwas tun
