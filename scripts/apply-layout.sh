#!/usr/bin/env bash
# =============================================================================
#  apply-layout.sh
#  Wendet ein Plasma-Layout aus ../layouts/<name>.js an.
#  Vorher wird das aktuelle Layout gesichert, damit es wiederhergestellt werden kann.
#
#  Aufruf (als normaler Benutzer in einer laufenden Plasma-Sitzung):
#    ./apply-layout.sh --list             # verfügbare Layouts und Sicherungen
#    ./apply-layout.sh fokus              # Layout anwenden (mit Sicherung)
#    ./apply-layout.sh --backup           # nur sichern
#    ./apply-layout.sh --restore          # letzte Sicherung zurückspielen
#    ./apply-layout.sh --restore 20261208-081500
#    ./apply-layout.sh mikos              # MikOS-Standardlayout (nur auf MikOS, über LAYOUT_COMMAND)
#
#  Auf MikOS zeigt der Startknopf in allen Layouts das MikOS-Logo (START_ICON aus den Vorgaben).
# =============================================================================
set -Eeuo pipefail

LAYOUT_DIR="$(cd "$(dirname "$(realpath "$0")")/../layouts" && pwd)"
BACKUP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/desktop-studio/layout-backups"
CONF_FILES=(plasma-org.kde.plasma.desktop-appletsrc plasmashellrc)
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
# MikOS-Vorgaben (Format und Regeln: docs/VORGABEN.md im mikos-Repo)
MIKOS_DEFAULTS="${DESKTOP_STUDIO_MIKOS_DEFAULTS:-/usr/share/mikos/defaults.conf}"

C_G=$'\e[32m'; C_Y=$'\e[33m'; C_R=$'\e[31m'; C_0=$'\e[0m'
ok()   { printf '%s  ✔ %s%s\n' "$C_G" "$*" "$C_0"; }
warn() { printf '%s  ! %s%s\n' "$C_Y" "$*" "$C_0"; }
die()  { printf '%s  ✘ %s%s\n' "$C_R" "$*" "$C_0" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

qdbus_cmd() {
  if have qdbus6; then echo qdbus6
  elif have qdbus; then echo qdbus
  else die "qdbus6 nicht gefunden (Paket qt6-tools)"; fi
}

mikos_value() {
  [[ -r "$MIKOS_DEFAULTS" ]] || return 0
  sed -n "s/^[[:space:]]*$1=\"\{0,1\}\([^\"]*\)\"\{0,1\}[[:space:]]*\$/\1/p" "$MIKOS_DEFAULTS" | tail -n1
}

backup() {
  local ts dir f
  ts="$(date +%Y%m%d-%H%M%S)"; dir="${BACKUP_DIR}/${ts}"
  mkdir -p "$dir"
  for f in "${CONF_FILES[@]}"; do
    [[ -f "${CFG}/${f}" ]] && cp -a "${CFG}/${f}" "$dir/"
  done
  ok "Sicherung: ${dir}"
  # nur die letzten 10 Sicherungen behalten
  ls -1d "${BACKUP_DIR}"/*/ 2>/dev/null | sort | head -n -10 | xargs -r rm -rf
}

restore() {
  local ts="${1:-}" dir f
  if [[ -z "$ts" ]]; then
    dir="$(ls -1d "${BACKUP_DIR}"/*/ 2>/dev/null | sort | tail -n1)"
    [[ -n "$dir" ]] || die "Keine Sicherung vorhanden"
  else
    dir="${BACKUP_DIR}/${ts}"
  fi
  [[ -d "$dir" ]] || die "Sicherung nicht gefunden: $dir"
  if systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
    systemctl --user stop plasma-plasmashell.service
    for f in "${CONF_FILES[@]}"; do [[ -f "${dir}/${f}" ]] && cp -a "${dir}/${f}" "${CFG}/${f}"; done
    systemctl --user start plasma-plasmashell.service
  else
    have kquitapp6 && kquitapp6 plasmashell >/dev/null 2>&1 || true
    sleep 1
    for f in "${CONF_FILES[@]}"; do [[ -f "${dir}/${f}" ]] && cp -a "${dir}/${f}" "${CFG}/${f}"; done
    (setsid plasmashell >/dev/null 2>&1 &)
  fi
  ok "Wiederhergestellt: ${dir}"
}

list() {
  echo "Layouts:"
  [[ -r "$MIKOS_DEFAULTS" ]] && printf '  %-12s %s\n' "mikos" "MikOS-Standardlayout ($(mikos_value LAYOUT_COMMAND))"
  for f in "${LAYOUT_DIR}"/*.js; do
    printf '  %-12s %s\n' "$(basename "$f" .js)" "$(sed -n '2s|^// *||p' "$f")"
  done
  echo "Sicherungen:"
  ls -1 "${BACKUP_DIR}" 2>/dev/null | sed 's/^/  /' || true
}

apply_mikos() {
  local cmd_line cmd
  [[ -r "$MIKOS_DEFAULTS" ]] || die "'mikos' gibt es nur auf einem MikOS-System"
  cmd_line="$(mikos_value LAYOUT_COMMAND)"
  [[ -n "$cmd_line" ]] || die "LAYOUT_COMMAND fehlt in ${MIKOS_DEFAULTS}"
  read -r -a cmd <<<"$cmd_line"
  backup
  "${cmd[@]}"
  ok "MikOS-Standardlayout angewendet (${cmd_line})"
  echo "  Gefällt es nicht? → $(basename "$0") --restore"
}

apply() {
  local name="$1" file="${LAYOUT_DIR}/${1}.js" qd out script icon
  [[ "$name" == "mikos" ]] && { apply_mikos; return; }
  [[ -f "$file" ]] || die "Layout '${name}' nicht gefunden (siehe --list)"
  [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] || warn "Keine Plasma-Sitzung erkannt"
  qd="$(qdbus_cmd)"
  script="$(cat "$file")"
  icon="$(mikos_value START_ICON)"
  if [[ -n "$icon" ]]; then   # MikOS: Startknopf mit MikOS-Logo
    script="$(printf '%s\n' "$script" | sed "s|^var START_ICON = \".*\";|var START_ICON = \"${icon}\";|")"
  fi
  backup
  if out="$("$qd" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$script" 2>&1)"; then
    [[ -n "$out" ]] && printf '%s\n' "$out"
    ok "Layout '${name}' angewendet"
    echo "  Gefällt es nicht? → $(basename "$0") --restore"
  else
    printf '%s\n' "$out" >&2
    die "Layout konnte nicht angewendet werden – mit --restore zurück zur Sicherung"
  fi
}

[[ $EUID -ne 0 ]] || die "Bitte als normaler Benutzer starten."
case "${1:-}" in
  ""|-h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//' ;;
  --list)       list ;;
  --backup)     backup ;;
  --restore)    restore "${2:-}" ;;
  *)            apply "$1" ;;
esac
