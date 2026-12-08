#!/usr/bin/env bash
# =============================================================================
#  ultrawide-wallpaper.sh
#  Setzt ein dunkles Arch-Wallpaper (zugeschnitten auf 5120x1440) als
#    - Desktop-Hintergrund (Plasma)
#    - Sperrbildschirm-Hintergrund (Plasma)
#    - SDDM-Hintergrund (SilentSDDM, eigenes Preset "nord-custom")
#
#  Aufruf (als normaler Benutzer):
#    ./ultrawide-wallpaper.sh              # Auswahlmenü
#    ./ultrawide-wallpaper.sh 2            # Nummer aus der Liste
#    ./ultrawide-wallpaper.sh split        # Name aus der Liste
#    ./ultrawide-wallpaper.sh ~/Bilder/x.jpg   # beliebiges eigenes Bild
#    ./ultrawide-wallpaper.sh mikos        # MikOS-Vorgabe (nur auf MikOS)
#
#  Auf MikOS (/usr/share/mikos/defaults.conf vorhanden) wird der Anmeldebildschirm nie verändert.
#
#  Optionen:
#    --size BxH      Zielauflösung (Standard: 5120x1440)
#    --blur N        Weichzeichner im SDDM-Login (Standard: 24, 0 = aus)
#    --dim X         Helligkeit im SDDM-Login, -1.0 … 1.0 (Standard: -0.15)
#    --no-desktop    Desktop-Hintergrund nicht ändern
#    --no-lock       Sperrbildschirm nicht ändern
#    --no-sddm       SDDM nicht ändern
#    --test          SilentSDDM danach im Testfenster anzeigen
#    -h, --help
# =============================================================================
set -Eeuo pipefail

# ----------------------------------------------------------------------------
# Einstellungen
# ----------------------------------------------------------------------------
SIZE="5120x1440"
LOGIN_BLUR=24
LOGIN_DIM=-0.15
DO_DESKTOP=1; DO_LOCK=1; DO_SDDM=1; DO_TEST=0
SRC_DIR=/usr/share/backgrounds/archlinux            # Paket archlinux-wallpaper
OUT_DIR="${HOME}/.local/share/wallpapers/ultrawide"
SDDM_THEME=/usr/share/sddm/themes/silent
SDDM_BASE_PRESET="nord"                              # Vorlage für das eigene Preset
SDDM_PRESET="nord-custom"                            # wird angelegt/aktualisiert
# MikOS-Vorgaben (Format und Regeln: docs/VORGABEN.md im mikos-Repo)
MIKOS_DEFAULTS="${DESKTOP_STUDIO_MIKOS_DEFAULTS:-/usr/share/mikos/defaults.conf}"

# Auswahl: Name | Beschreibung | vertikale Verschiebung des Ausschnitts (px, bezogen auf Zielbreite)
CATALOG=(
  "simple|dunkelgrau, Logo + Schriftzug mittig|0"
  "small|Nord-Grau, kleines Logo mittig|0"
  "split|fast schwarz, geometrische Linie|0"
  "geowaves|schwarz, feine Höhenlinien, Logo links|0"
  "geolanes|schwarz, feine Linien, Logo links oben|-320"
  "archwave|schwarz, Neon-Gitter (am auffälligsten)|0"
)

# ----------------------------------------------------------------------------
# Hilfsfunktionen
# ----------------------------------------------------------------------------
C_B=$'\e[1m'; C_G=$'\e[32m'; C_Y=$'\e[33m'; C_R=$'\e[31m'; C_C=$'\e[36m'; C_0=$'\e[0m'
step() { printf '\n%s==> %s%s\n' "${C_C}${C_B}" "$*" "${C_0}"; }
ok()   { printf '%s  ✔ %s%s\n' "${C_G}" "$*" "${C_0}"; }
warn() { printf '%s  ! %s%s\n' "${C_Y}" "$*" "${C_0}"; }
die()  { printf '%s  ✘ %s%s\n' "${C_R}" "$*" "${C_0}" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
ask()  { local a; read -r -p "  $1 [j/N] " a; [[ "${a,,}" == j* || "${a,,}" == y* ]]; }
usage() { sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

# Setzt "key = value" innerhalb einer [Sektion] einer INI-Datei (legt fehlendes an).
set_ini() {
  local file="$1" section="$2" key="$3" value="$4" tmp
  tmp="$(mktemp)"
  awk -v sec="[$section]" -v key="$key" -v val="$value" '
    function emit() { print key " = " val; done = 1 }
    /^\[/ { if (insec && !done) emit(); insec = ($0 == sec); print; next }
    insec && $0 ~ "^[[:space:]]*" key "[[:space:]]*=" { if (!done) emit(); next }
    { print }
    END {
      if (!done) { if (!insec) { print ""; print sec }; emit() }
    }' "$file" > "$tmp"
  sudo install -m 644 "$tmp" "$file"
  rm -f "$tmp"
}

# Schneidet ein Bild auf die Zielgröße zu (füllt, Ausschnitt mittig + Verschiebung).
make_wallpaper() {
  local src="$1" dst="$2" off="${3:-0}" W H sw sh nh y
  W="${SIZE%x*}"; H="${SIZE#*x}"
  read -r sw sh < <(magick identify -format '%w %h\n' "${src}[0]")
  nh=$(( sh * W / sw ))
  if (( nh >= H )); then
    y=$(( (nh - H) / 2 + off ))
    (( y < 0 )) && y=0
    (( y > nh - H )) && y=$(( nh - H ))
    magick "${src}[0]" -resize "${W}x" -crop "${W}x${H}+0+${y}" +repage -strip "$dst"
  else
    # Bild ist breiter als das Ziel: auf Höhe skalieren und mittig beschneiden
    magick "${src}[0]" -resize "${W}x${H}^" -gravity center -extent "${W}x${H}" -strip "$dst"
  fi
}

# Liest einen Wert aus der MikOS-Vorgaben-Datei (KEY="Wert" oder KEY=Wert).
mikos_value() {
  sed -n "s/^[[:space:]]*$1=\"\{0,1\}\([^\"]*\)\"\{0,1\}[[:space:]]*\$/\1/p" "$MIKOS_DEFAULTS" | tail -n1
}

# Ein Plasma-Wallpaper-Paket (Ordner mit contents/images), z. B. /usr/share/wallpapers/MikOS
is_wp_pkg() { [[ -d "$1/contents/images" ]]; }

# ----------------------------------------------------------------------------
# Argumente
# ----------------------------------------------------------------------------
CHOICE=""
while (($#)); do
  case "$1" in
    --size)       SIZE="${2:?}"; shift ;;
    --blur)       LOGIN_BLUR="${2:?}"; shift ;;
    --dim)        LOGIN_DIM="${2:?}"; shift ;;
    --no-desktop) DO_DESKTOP=0 ;;
    --no-lock)    DO_LOCK=0 ;;
    --no-sddm)    DO_SDDM=0 ;;
    --test)       DO_TEST=1 ;;
    -h|--help)    usage ;;
    -*)           die "Unbekannte Option: $1 (siehe --help)" ;;
    *)            CHOICE="$1" ;;
  esac
  shift
done
[[ "$SIZE" =~ ^[0-9]+x[0-9]+$ ]] || die "--size muss das Format BREITExHÖHE haben"
[[ $EUID -ne 0 ]] || die "Bitte als normaler Benutzer starten."

# ----------------------------------------------------------------------------
# MikOS: Vorgaben lesen, nichts verbiegen
# ----------------------------------------------------------------------------
IS_MIKOS=0; MIKOS_WP_PATH=""; MIKOS_WP_NAME=""
if [[ -r "$MIKOS_DEFAULTS" ]]; then
  IS_MIKOS=1
  MIKOS_WP_PATH="$(mikos_value WALLPAPER_PATH)"
  MIKOS_WP_NAME="$(mikos_value WALLPAPER_NAME)"
  if ((DO_SDDM)); then
    DO_SDDM=0
    warn "MikOS: Der Anmeldebildschirm gehört mikos-sddm und wird nicht verändert"
  fi
fi

# ----------------------------------------------------------------------------
# Auswahl
# ----------------------------------------------------------------------------
step "Wallpaper wählen"
SRC=""; NAME=""; SHIFT=0; PKG_DIR=""

pick_path() {   # eigenes Bild oder Wallpaper-Paket
  if [[ -d "$1" ]] && is_wp_pkg "$1"; then
    PKG_DIR="$(realpath "$1")"; NAME="$(basename "$PKG_DIR")"
  elif [[ -f "$1" ]]; then
    SRC="$(realpath "$1")"; NAME="$(basename "${SRC%.*}")"
  fi
}

[[ -n "$CHOICE" ]] && pick_path "$CHOICE"
if [[ -z "$SRC$PKG_DIR" ]]; then
  if [[ -z "$CHOICE" ]]; then
    if ((IS_MIKOS)) && [[ -n "$MIKOS_WP_PATH" ]]; then
      printf '   %s0%s  %-10s %s\n' "$C_B" "$C_0" "mikos" "${MIKOS_WP_NAME:-MikOS} (MikOS-Vorgabe)"
    fi
    i=1
    for e in "${CATALOG[@]}"; do
      IFS='|' read -r n d _ <<<"$e"
      printf '   %s%d%s  %-10s %s\n' "$C_B" "$i" "$C_0" "$n" "$d"; ((i++))
    done
    read -r -p "  Nummer oder Pfad zu eigenem Bild: " CHOICE
    pick_path "$CHOICE"
  fi
  if [[ -z "$SRC$PKG_DIR" ]]; then
    if [[ "${CHOICE,,}" == "mikos" || "$CHOICE" == "0" ]]; then
      ((IS_MIKOS)) || die "'mikos' gibt es nur auf einem MikOS-System"
      is_wp_pkg "$MIKOS_WP_PATH" || die "MikOS-Wallpaper nicht gefunden: ${MIKOS_WP_PATH:-(kein WALLPAPER_PATH)}"
      PKG_DIR="$MIKOS_WP_PATH"; NAME="mikos"
    else
      i=1
      for e in "${CATALOG[@]}"; do
        IFS='|' read -r n _ s <<<"$e"
        if [[ "$CHOICE" == "$i" || "${CHOICE,,}" == "$n" ]]; then NAME="$n"; SHIFT="$s"; break; fi
        ((i++))
      done
      [[ -n "$NAME" ]] || die "Ungültige Auswahl: '$CHOICE'"
    fi
  fi
fi

# ----------------------------------------------------------------------------
# Pakete
# ----------------------------------------------------------------------------
step "Pakete prüfen"
NEED=()
if [[ -z "$PKG_DIR" ]] || ((DO_SDDM)); then
  have magick || NEED+=(imagemagick)
fi
if [[ -z "$SRC$PKG_DIR" && ! -d "$SRC_DIR" ]]; then
  NEED+=(archlinux-wallpaper)
fi
if ((${#NEED[@]})); then
  sudo pacman -S --needed --noconfirm "${NEED[@]}"
fi
ok "Benötigte Pakete vorhanden"

if [[ -z "$SRC$PKG_DIR" ]]; then
  SRC="$(find "$SRC_DIR" -maxdepth 1 -name "${NAME}.*" -print -quit 2>/dev/null)"
  [[ -f "$SRC" ]] || die "Datei für '$NAME' nicht in ${SRC_DIR} gefunden"
fi
ok "Quelle: ${PKG_DIR:-$SRC}"

# ----------------------------------------------------------------------------
# Zuschneiden (nicht nötig für Wallpaper-Pakete – Plasma wählt die passende Größe selbst)
# ----------------------------------------------------------------------------
OUT=""
if [[ -n "$PKG_DIR" ]]; then
  DESKTOP_TARGET="${PKG_DIR}/"
  if ((DO_SDDM)); then   # SDDM braucht eine einzelne Bilddatei
    SRC="$(find "${PKG_DIR}/contents/images" -maxdepth 1 -name "${SIZE}.*" -print -quit)"
    [[ -n "$SRC" ]] || SRC="$(ls -S "${PKG_DIR}"/contents/images/* | head -n1)"
  fi
else
  DESKTOP_TARGET=""
fi
if [[ -n "$SRC" ]]; then
  step "Auf ${SIZE} zuschneiden"
  mkdir -p "$OUT_DIR"
  OUT="${OUT_DIR}/${NAME}-${SIZE}.png"
  make_wallpaper "$SRC" "$OUT" "$SHIFT"
  ok "Erzeugt: $OUT"
fi
[[ -n "$DESKTOP_TARGET" ]] || DESKTOP_TARGET="$OUT"

# ----------------------------------------------------------------------------
# Desktop + Sperrbildschirm
# ----------------------------------------------------------------------------
if ((DO_DESKTOP)); then
  step "Desktop-Hintergrund"
  if have plasma-apply-wallpaperimage && plasma-apply-wallpaperimage "$DESKTOP_TARGET" >/dev/null 2>&1; then
    ok "Desktop-Hintergrund gesetzt (alle Bildschirme/Aktivitäten)"
  else
    warn "plasma-apply-wallpaperimage fehlgeschlagen – läuft eine Plasma-Sitzung?"
  fi
fi

if ((DO_LOCK)); then
  step "Sperrbildschirm"
  if have kwriteconfig6; then
    for k in Image PreviewImage; do
      kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper \
        --group org.kde.image --group General --key "$k" "file://${DESKTOP_TARGET}"
    done
    kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
    ok "Sperrbildschirm-Hintergrund gesetzt"
  else
    warn "kwriteconfig6 nicht gefunden – Sperrbildschirm übersprungen"
  fi
fi

# ----------------------------------------------------------------------------
# SDDM (SilentSDDM)
# ----------------------------------------------------------------------------
if ((DO_SDDM)); then
  step "SDDM / SilentSDDM"
  if [[ ! -f "${SDDM_THEME}/metadata.desktop" ]]; then
    warn "SilentSDDM nicht unter ${SDDM_THEME} gefunden – zuerst colloid-nord-setup.sh ausführen"
  else
    BG_FILE="wallpaper-${NAME}-${SIZE}.png"
    sudo install -m 644 "$OUT" "${SDDM_THEME}/backgrounds/${BG_FILE}"
    ok "Bild nach ${SDDM_THEME}/backgrounds/ kopiert"

    CONF="${SDDM_THEME}/configs/${SDDM_PRESET}.conf"
    if [[ ! -f "$CONF" ]]; then
      [[ -f "${SDDM_THEME}/configs/${SDDM_BASE_PRESET}.conf" ]] \
        || die "Vorlage configs/${SDDM_BASE_PRESET}.conf fehlt"
      sudo cp "${SDDM_THEME}/configs/${SDDM_BASE_PRESET}.conf" "$CONF"
      ok "Eigenes Preset angelegt: configs/${SDDM_PRESET}.conf (Vorlage: ${SDDM_BASE_PRESET})"
    fi

    set_ini "$CONF" General     background-fill-mode '"fill"'
    for sec in LockScreen LoginScreen; do
      set_ini "$CONF" "$sec" background            "\"${BG_FILE}\""
      set_ini "$CONF" "$sec" use-background-color  false
    done
    set_ini "$CONF" LockScreen  blur       0
    set_ini "$CONF" LockScreen  brightness 0.0
    set_ini "$CONF" LoginScreen blur       "$LOGIN_BLUR"
    set_ini "$CONF" LoginScreen brightness "$LOGIN_DIM"
    sudo sed -i "s|^ConfigFile=.*|ConfigFile=configs/${SDDM_PRESET}.conf|" "${SDDM_THEME}/metadata.desktop"
    ok "Preset ${SDDM_PRESET} aktiv (Login: blur=${LOGIN_BLUR}, brightness=${LOGIN_DIM})"

    # alte, nicht mehr genutzte Wallpaper dieses Skripts aufräumen
    shopt -s nullglob
    for f in "${SDDM_THEME}"/backgrounds/wallpaper-*-"${SIZE}".png; do
      [[ "$(basename "$f")" == "$BG_FILE" ]] || sudo rm -f "$f"
    done
    shopt -u nullglob

    if ((DO_TEST)); then
      ( cd "$SDDM_THEME" && ./test.sh ) || warn "Testlauf meldete einen Fehler"
    fi
  fi
fi

step "Fertig"
echo "  Wallpaper: ${DESKTOP_TARGET}"
((DO_SDDM)) && echo "  SDDM-Hintergrund greift beim nächsten Login (oder mit --test vorab ansehen)."
exit 0
