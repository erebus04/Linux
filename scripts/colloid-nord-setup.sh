#!/usr/bin/env bash
# =============================================================================
#  colloid-nord-setup.sh
#  CachyOS / Arch + KDE Plasma 6:
#    - Wechsel Plasma Login Manager -> SDDM
#    - SilentSDDM (Preset "nord") als Login-Theme
#    - Colloid (KDE, GTK, Icons in Nord, Cursor) als durchgängiges Desktop-Theme
#    - Anwenden der Einzelkomponenten ohne das Panel-/Desktop-Layout zu ändern
#
#  Aufruf (als normaler Benutzer, NICHT mit sudo):
#    ./colloid-nord-setup.sh                 # alles, Anwendungsstil Breeze
#    ./colloid-nord-setup.sh --kvantum       # alles, Anwendungsstil Kvantum
#    ./colloid-nord-setup.sh --skip-sddm     # nur Desktop-Theme
#    ./colloid-nord-setup.sh --skip-desktop  # nur SDDM + SilentSDDM
#    ./colloid-nord-setup.sh --help
#
#  Das Skript ist wiederholbar: Repos werden bei erneutem Lauf aktualisiert.
#  Auf MikOS bricht es ab: dort kommt das Design aus den MikOS-Paketen (mikos-look).
# =============================================================================
set -Eeuo pipefail

# ----------------------------------------------------------------------------
# Einstellungen
# ----------------------------------------------------------------------------
SRC_DIR="${HOME}/.local/src/theme-sources"   # hier landen die Git-Repos
SDDM_PRESET="nord"                           # SilentSDDM-Preset (configs/<name>.conf);
                                             # existiert nord-custom (ultrawide-wallpaper.sh), wird es bevorzugt
ICON_SCHEME="nord"                           # Colloid-Icons: default|nord|dracula|...
GTK_TWEAKS="nord"                            # Colloid-GTK: nord|dracula|...|rimless ...
USE_KVANTUM=0                                # 1 = Kvantum als Anwendungsstil
DO_SDDM=1
DO_DESKTOP=1
RUN_SDDM_TEST=1                              # SilentSDDM ./test.sh anbieten

# ----------------------------------------------------------------------------
# Hilfsfunktionen
# ----------------------------------------------------------------------------
C_B=$'\e[1m'; C_G=$'\e[32m'; C_Y=$'\e[33m'; C_R=$'\e[31m'; C_C=$'\e[36m'; C_0=$'\e[0m'
step() { printf '\n%s==> %s%s\n' "${C_C}${C_B}" "$*" "${C_0}"; }
ok()   { printf '%s  ✔ %s%s\n' "${C_G}" "$*" "${C_0}"; }
warn() { printf '%s  ! %s%s\n' "${C_Y}" "$*" "${C_0}"; WARNINGS+=("$*"); }
die()  { printf '%s  ✘ %s%s\n' "${C_R}" "$*" "${C_0}" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
ask()  { local a; read -r -p "  $1 [j/N] " a; [[ "${a,,}" == j* || "${a,,}" == y* ]]; }
WARNINGS=()

trap 'printf "%s  ✘ Fehler in Zeile %s: %s%s\n" "${C_R}" "${LINENO}" "${BASH_COMMAND}" "${C_0}" >&2' ERR

usage() {
  sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    --kvantum)       USE_KVANTUM=1 ;;
    --skip-sddm)     DO_SDDM=0 ;;
    --skip-desktop)  DO_DESKTOP=0 ;;
    --no-test)       RUN_SDDM_TEST=0 ;;
    -h|--help)       usage ;;
    *) die "Unbekannte Option: $arg (siehe --help)" ;;
  esac
done

# Wählt aus einer Liste von Kandidaten den besten Treffer:
# bevorzugt Namen mit allen Wunsch-Begriffen (z. B. "nord" + "dark"),
# dann "dark", dann den ersten Treffer überhaupt.
pick() {
  local -a items=("$@")
  local i
  ((${#items[@]})) || return 1
  for i in "${items[@]}"; do [[ "${i,,}" == *nord* && "${i,,}" == *dark* ]] && { echo "$i"; return; }; done
  for i in "${items[@]}"; do [[ "${i,,}" == *dark* ]] && { echo "$i"; return; }; done
  echo "${items[0]}"
}

# Listet Verzeichnis-/Dateinamen (ohne Pfad/Endung) per Glob, leer wenn nichts da.
list_names() {
  local pattern="$1" strip="${2:-}" f
  shopt -s nullglob
  for f in $pattern; do
    f="$(basename "$f")"
    [[ -n "$strip" ]] && f="${f%"$strip"}"
    echo "$f"
  done
  shopt -u nullglob
}

clone_or_pull() {
  local url="$1" dir="$2"
  if [[ -d "${dir}/.git" ]]; then
    git -C "$dir" pull --ff-only --quiet && ok "aktualisiert: $(basename "$dir")"
  else
    git clone --depth=1 --quiet "$url" "$dir" && ok "geklont: $(basename "$dir")"
  fi
}

qdbus_cmd() { if have qdbus6; then echo qdbus6; elif have qdbus; then echo qdbus; fi; }

# ----------------------------------------------------------------------------
# Vorprüfungen
# ----------------------------------------------------------------------------
step "Vorprüfungen"
[[ $EUID -ne 0 ]] || die "Bitte als normaler Benutzer starten (sudo wird bei Bedarf abgefragt)."
# Auf MikOS kommt das Design aus den MikOS-Paketen. Eigene Colloid-Kopien im Benutzerprofil
# und eine zweite SDDM-Konfiguration würden sie überdecken (Regeln: docs/VORGABEN.md im mikos-Repo).
MIKOS_DEFAULTS="${DESKTOP_STUDIO_MIKOS_DEFAULTS:-/usr/share/mikos/defaults.conf}"
if [[ -r "$MIKOS_DEFAULTS" ]]; then
  apply_cmd="$(sed -n 's/^[[:space:]]*APPLY_COMMAND="\{0,1\}\([^"]*\)"\{0,1\}[[:space:]]*$/\1/p' "$MIKOS_DEFAULTS" | tail -n1)"
  die "MikOS erkannt – Design und Anmeldebildschirm kommen aus den MikOS-Paketen. Dieses Skript würde sie überdecken und bricht deshalb ab. Zurück zur MikOS-Vorgabe: ${apply_cmd:-mikos-look}"
fi
have pacman || die "pacman nicht gefunden – das Skript ist für Arch/CachyOS gedacht."
if [[ "${XDG_CURRENT_DESKTOP:-}" != *KDE* ]]; then
  warn "Keine laufende Plasma-Sitzung erkannt – das Anwenden der Themes kann teilweise fehlschlagen."
fi
sudo -v || die "sudo-Rechte erforderlich."
# sudo-Ticket während der Laufzeit aktiv halten
( trap - ERR; set +e; while kill -0 "$$" 2>/dev/null; do sudo -n true; sleep 50; done ) 2>/dev/null &
ok "Benutzer: ${USER}, Quellen: ${SRC_DIR}"
mkdir -p "$SRC_DIR"

# ----------------------------------------------------------------------------
# 0. Snapshot (falls Snapper eingerichtet ist)
# ----------------------------------------------------------------------------
step "Snapshot"
if have snapper && sudo snapper -c root list >/dev/null 2>&1; then
  sudo snapper -c root create -d "vor colloid-nord-setup" --cleanup-algorithm number \
    && ok "Snapper-Snapshot 'vor colloid-nord-setup' angelegt"
else
  warn "Snapper (Konfiguration 'root') nicht gefunden – bitte ggf. manuell sichern."
  ask "Trotzdem fortfahren?" || exit 1
fi

# ----------------------------------------------------------------------------
# 1. Pakete
# ----------------------------------------------------------------------------
step "Pakete installieren"
PKGS=(git sassc)
((DO_SDDM))    && PKGS+=(sddm sddm-kcm qt6-svg qt6-virtualkeyboard qt6-multimedia-ffmpeg qt6-imageformats)
((USE_KVANTUM)) && PKGS+=(kvantum)
sudo pacman -S --needed --noconfirm "${PKGS[@]}"
ok "Pakete vorhanden: ${PKGS[*]}"

# ----------------------------------------------------------------------------
# 2. Quellen holen
# ----------------------------------------------------------------------------
step "Theme-Quellen holen/aktualisieren"
if ((DO_DESKTOP)); then
  clone_or_pull https://github.com/vinceliuice/Colloid-kde.git        "${SRC_DIR}/Colloid-kde"
  clone_or_pull https://github.com/vinceliuice/Colloid-gtk-theme.git  "${SRC_DIR}/Colloid-gtk-theme"
  clone_or_pull https://github.com/vinceliuice/Colloid-icon-theme.git "${SRC_DIR}/Colloid-icon-theme"
fi
if ((DO_SDDM)); then
  clone_or_pull https://github.com/uiriansan/SilentSDDM.git           "${SRC_DIR}/SilentSDDM"
fi

# ----------------------------------------------------------------------------
# 3. Desktop-Theme installieren
# ----------------------------------------------------------------------------
if ((DO_DESKTOP)); then
  step "Colloid installieren"

  if ( cd "${SRC_DIR}/Colloid-kde" && ./install.sh ) >/dev/null; then
    ok "Colloid-kde (Plasma, Aurorae, Farbschemata, Kvantum, Look-and-Feel)"
  else warn "Colloid-kde: install.sh fehlgeschlagen"; fi

  # alle Farbvarianten (hell + dunkel), damit Hell/Dunkel-Umschaltung funktioniert;
  # -l verlinkt GTK4 nach ~/.config/gtk-4.0 für libadwaita-Apps
  # shellcheck disable=SC2086  # GTK_TWEAKS darf mehrere Werte enthalten
  if ( cd "${SRC_DIR}/Colloid-gtk-theme" && ./install.sh --tweaks ${GTK_TWEAKS} -l ) >/dev/null; then
    ok "Colloid-GTK (Tweaks: ${GTK_TWEAKS}, libadwaita verlinkt)"
  else warn "Colloid-GTK: install.sh fehlgeschlagen"; fi

  # -p: KDE-Logo statt Apple-Logo
  if ( cd "${SRC_DIR}/Colloid-icon-theme" && ./install.sh -s "${ICON_SCHEME}" -p ) >/dev/null; then
    ok "Colloid-Icons (Schema: ${ICON_SCHEME})"
  else warn "Colloid-Icons: install.sh fehlgeschlagen"; fi

  # Cursor systemweit, damit SDDM sie ebenfalls nutzen kann
  if ( cd "${SRC_DIR}/Colloid-icon-theme/cursors" && sudo ./install.sh ) >/dev/null; then
    ok "Colloid-Cursor (systemweit)"
  else warn "Colloid-Cursor: install.sh fehlgeschlagen"; fi
fi

# ----------------------------------------------------------------------------
# 4. Desktop-Theme anwenden (Einzelkomponenten, Layout bleibt unverändert)
# ----------------------------------------------------------------------------
if ((DO_DESKTOP)); then
  step "Colloid anwenden"

  # Farbschema
  mapfile -t _cs < <(list_names "${HOME}/.local/share/color-schemes/Colloid*.colors" ".colors")
  if CS="$(pick "${_cs[@]}")"; then
    plasma-apply-colorscheme "$CS" >/dev/null 2>&1 && ok "Farbschema: $CS" || warn "Farbschema '$CS' konnte nicht gesetzt werden"
  else warn "Kein Colloid-Farbschema gefunden"; fi

  # Plasma-Stil
  mapfile -t _pt < <(list_names "${HOME}/.local/share/plasma/desktoptheme/Colloid*")
  if PT="$(pick "${_pt[@]}")"; then
    plasma-apply-desktoptheme "$PT" >/dev/null 2>&1 && ok "Plasma-Stil: $PT" || warn "Plasma-Stil '$PT' konnte nicht gesetzt werden"
  else warn "Kein Colloid-Plasma-Stil gefunden"; fi

  # Icons
  mapfile -t _ic < <(list_names "${HOME}/.local/share/icons/Colloid*")
  _ic=("${_ic[@]/*cursors*/}"); mapfile -t _ic < <(printf '%s\n' "${_ic[@]}" | sed '/^$/d')
  if IC="$(pick "${_ic[@]}")"; then
    if [[ -x /usr/lib/plasma-changeicons ]]; then
      /usr/lib/plasma-changeicons "$IC" >/dev/null 2>&1 && ok "Symbole: $IC" || warn "Symbole '$IC' konnten nicht gesetzt werden"
    else
      kwriteconfig6 --file kdeglobals --group Icons --key Theme "$IC" && ok "Symbole: $IC (kdeglobals)"
    fi
  else warn "Kein Colloid-Icon-Theme gefunden"; fi

  # Cursor
  mapfile -t _cu < <(list_names "/usr/share/icons/Colloid*cursors*")
  CU=""
  for c in "${_cu[@]}"; do [[ "${c,,}" != *dark* ]] && { CU="$c"; break; }; done   # helle Cursor auf dunklem Desktop
  [[ -z "$CU" && ${#_cu[@]} -gt 0 ]] && CU="${_cu[0]}"
  if [[ -n "$CU" ]]; then
    plasma-apply-cursortheme "$CU" >/dev/null 2>&1 && ok "Zeiger: $CU" || warn "Zeiger '$CU' konnte nicht gesetzt werden"
  else warn "Keine Colloid-Cursor gefunden"; fi

  # Fensterdekoration (Aurorae)
  mapfile -t _au < <(list_names "${HOME}/.local/share/aurorae/themes/Colloid*")
  if AU="$(pick "${_au[@]}")"; then
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library "org.kde.kwin.aurorae"
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme   "__aurorae__svg__${AU}"
    QD="$(qdbus_cmd)"; [[ -n "$QD" ]] && "$QD" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    ok "Fensterdekoration: $AU"
  else warn "Keine Colloid-Fensterdekoration gefunden"; fi

  # Anwendungsstil
  if ((USE_KVANTUM)); then
    mapfile -t _kv < <(list_names "${HOME}/.config/Kvantum/Colloid*")
    if KV="$(pick "${_kv[@]}")"; then
      kvantummanager --set "$KV" >/dev/null 2>&1 || true
      kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle kvantum
      ok "Anwendungsstil: Kvantum ($KV)"
    else warn "Kein Colloid-Kvantum-Theme gefunden – Anwendungsstil bleibt unverändert"; fi
  else
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    ok "Anwendungsstil: Breeze (mit Colloid-Farbschema)"
  fi

  # Splash-Screen aus dem Colloid-Look-and-Feel (nur Splash, kein Layout)
  mapfile -t _lf < <(list_names "${HOME}/.local/share/plasma/look-and-feel/*[Cc]olloid*")
  if LF="$(pick "${_lf[@]}")"; then
    if [[ -d "${HOME}/.local/share/plasma/look-and-feel/${LF}/contents/splash" ]]; then
      kwriteconfig6 --file ksplashrc --group KSplash --key Engine KSplashQML
      kwriteconfig6 --file ksplashrc --group KSplash --key Theme  "$LF"
      ok "Splash-Screen: $LF"
    fi
  fi

  # GTK-Theme
  mapfile -t _gt < <(list_names "${HOME}/.themes/Colloid*")
  if GT="$(pick "${_gt[@]}")"; then
    if have dbus-send && dbus-send --session --print-reply --dest=org.kde.GtkConfig /GtkConfig \
         org.kde.GtkConfig.setGtkTheme string:"$GT" >/dev/null 2>&1; then
      ok "GTK-Design: $GT (über KDE GTK-Config)"
    else
      mkdir -p "${HOME}/.config/gtk-3.0"
      kwriteconfig6 --file "${HOME}/.config/gtk-3.0/settings.ini" --group Settings --key gtk-theme-name "$GT"
      have gsettings && gsettings set org.gnome.desktop.interface gtk-theme "$GT" 2>/dev/null || true
      ok "GTK-Design: $GT (settings.ini/gsettings)"
    fi
    have gsettings && gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
    [[ -n "${IC:-}" ]] && have gsettings && gsettings set org.gnome.desktop.interface icon-theme "$IC" 2>/dev/null || true
    [[ -n "${CU:-}" ]] && have gsettings && gsettings set org.gnome.desktop.interface cursor-theme "$CU" 2>/dev/null || true
  else warn "Kein Colloid-GTK-Theme in ~/.themes gefunden"; fi

  # Flatpak
  if have flatpak; then
    flatpak override --user \
      --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro \
      --filesystem="${HOME}/.themes:ro" --filesystem=xdg-data/icons:ro
    [[ -n "${GT:-}" ]] && flatpak override --user --env=GTK_THEME="$GT"
    ok "Flatpak-Overrides gesetzt"
  fi
fi

# ----------------------------------------------------------------------------
# 5. SDDM + SilentSDDM
# ----------------------------------------------------------------------------
if ((DO_SDDM)); then
  step "SilentSDDM installieren"
  THEME_DIR=/usr/share/sddm/themes/silent
  sudo mkdir -p "$THEME_DIR"
  sudo cp -rf "${SRC_DIR}/SilentSDDM/." "$THEME_DIR/"
  sudo rm -rf "${THEME_DIR}/.git"
  if [[ -d "${THEME_DIR}/fonts" ]]; then
    sudo cp -r "${THEME_DIR}/fonts/." /usr/share/fonts/ && sudo fc-cache -f >/dev/null
  fi
  [[ -f "${THEME_DIR}/configs/nord-custom.conf" ]] && SDDM_PRESET="nord-custom"
  if [[ -f "${THEME_DIR}/configs/${SDDM_PRESET}.conf" ]]; then
    sudo sed -i "s|^ConfigFile=.*|ConfigFile=configs/${SDDM_PRESET}.conf|" "${THEME_DIR}/metadata.desktop"
    ok "SilentSDDM installiert, Preset: ${SDDM_PRESET}"
  else
    warn "Preset '${SDDM_PRESET}' nicht gefunden – Standard-Preset bleibt aktiv"
  fi

  step "SDDM konfigurieren"
  # 'zz-' damit diese Datei nach der von den Systemeinstellungen geschriebenen
  # kde_settings.conf gelesen wird und deren [Theme]-Werte überschreibt.
  SDDM_CU="${CU:-}"
  if [[ -z "$SDDM_CU" ]]; then
    mapfile -t _cu < <(list_names "/usr/share/icons/Colloid*cursors*")
    for c in "${_cu[@]}"; do [[ "${c,,}" != *dark* ]] && { SDDM_CU="$c"; break; }; done
  fi
  sudo mkdir -p /etc/sddm.conf.d
  sudo tee /etc/sddm.conf.d/zz-silent-theme.conf >/dev/null <<EOF
# Erzeugt von colloid-nord-setup.sh
[General]
InputMethod=qtvirtualkeyboard
GreeterEnvironment=QML2_IMPORT_PATH=${THEME_DIR}/components/,QT_IM_MODULE=qtvirtualkeyboard

[Theme]
Current=silent
${SDDM_CU:+CursorTheme=${SDDM_CU}}
EOF
  ok "/etc/sddm.conf.d/zz-silent-theme.conf geschrieben"
  if [[ -f /etc/sddm.conf ]] && grep -q '^Current=' /etc/sddm.conf; then
    warn "/etc/sddm.conf setzt ebenfalls 'Current=' und hat Vorrang – dort bitte entfernen oder auf 'silent' setzen"
  fi

  step "Login-Manager umstellen"
  if systemctl list-unit-files plasmalogin.service >/dev/null 2>&1; then
    sudo systemctl disable plasmalogin.service >/dev/null 2>&1 || true
    ok "plasmalogin deaktiviert (Paket bleibt vorerst installiert)"
  fi
  sudo systemctl enable --force sddm.service >/dev/null 2>&1
  ok "sddm aktiviert"

  if ((RUN_SDDM_TEST)) && ask "SilentSDDM jetzt im Testfenster prüfen (empfohlen)?"; then
    ( cd "${SRC_DIR}/SilentSDDM" && ./test.sh ) || warn "Testlauf meldete einen Fehler – vor dem Neustart prüfen"
  fi
fi

# ----------------------------------------------------------------------------
# Zusammenfassung
# ----------------------------------------------------------------------------
step "Fertig"
if ((${#WARNINGS[@]})); then
  printf '%s  Hinweise:%s\n' "${C_Y}" "${C_0}"
  for w in "${WARNINGS[@]}"; do printf '   - %s\n' "$w"; done
fi
cat <<EOF

  Nächste Schritte:
   1. Neu starten (SDDM + Theme greifen erst danach vollständig).
   2. Wenn der Login mit SDDM klappt, Plasma Login Manager entfernen:
        sudo pacman -R plasma-login-manager
   3. Optional in Systemeinstellungen → Anmeldebildschirm (SDDM):
        "Plasma-Einstellungen übernehmen" für Schrift/Tastaturlayout.
   4. Updates der Themes später: dieses Skript einfach erneut ausführen.

  Falls etwas schiefgeht: Snapshot "vor colloid-nord-setup" im Bootmenü wählen
  oder per TTY (Strg+Alt+F3):  sudo systemctl disable sddm && sudo systemctl enable plasmalogin
EOF
