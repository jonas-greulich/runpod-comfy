#!/usr/bin/env bash
# Befüllt die Global Volume mit den Modellen des Profils "minimax". Läuft auf einem Pod
# mit gemounteter Volume (nur ein Pod gleichzeitig). Wird nie automatisch ausgeführt.
#
#   minimax_volume.sh <clay|bilder|upscaling|vfx|perfcap|krea2> [--pruefen]
#
# vfx           VFX-Schiene: Stufe clay und bilder plus VFX-Modelle, ohne Kandinsky.
# perfcap       nur die Dateien für Performance Capture 2.2. PERFCAP_INT8=1 lädt zusätzlich
#               den int8-Textencoder (Standard ist nvfp4 für RTX 50).
# krea2         nur Krea 2 Turbo für das Character Sheet (eigene Lizenz, siehe KATALOG.md)
# --pruefen     nur anzeigen, was fehlt. Lädt und schreibt nichts.
# H3_LIZENZ     muss "erteilt" sein, sonst werden keine H3-Dateien geladen.
# HF_TOKEN      optional, Hugging Face Read-Token
# Optional: VOLUME_MODELS_DIR (/workspace-global/models), MINIMAX_TMP (/tmp/minimax-dl), MINIMAX_LISTE
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LISTE="${MINIMAX_LISTE:-${PROFILES_DIR:-${SCRIPTS_DIR}/../profiles}/minimax.models.txt}"
VOL="${VOLUME_MODELS_DIR:-/workspace-global/models}"
TMP="${MINIMAX_TMP:-/tmp/minimax-dl}"

log() { echo "[minimax] $*"; }
die() { log "FEHLER: $*" >&2; exit 1; }
usage() { echo "Aufruf: $0 <clay|bilder|upscaling|vfx|perfcap|krea2> [--pruefen]" >&2; exit 2; }

[[ $# -ge 1 && $# -le 2 ]] || usage
case "$1" in
  clay)      stufe=1; titel="Clay-Fahrt" ;;
  bilder)    stufe=2; titel="mit Bild-Modellen" ;;
  upscaling) stufe=3; titel="mit Upscaling" ;;
  vfx)       stufe=4; titel="VFX-Schiene" ;;
  perfcap)   stufe=0; titel="Performance Capture" ;;
  krea2)     stufe=0; titel="Krea 2 Character Sheet" ;;
  *) usage ;;
esac
wahl="$1"
pruefen=0
if [[ $# -eq 2 ]]; then [[ "$2" == "--pruefen" ]] || usage; pruefen=1; fi

[[ -f "$LISTE" ]] || die "Modell-Liste fehlt: $LISTE"
[[ -d "$VOL" ]] || die "Volume nicht gefunden: $VOL (Pod ohne mounts.global angelegt?)"

# Spalte 1 der Liste: eine oder mehrere Stufen, mit Komma getrennt.
gewaehlt() {
  local t tags
  IFS=, read -r -a tags <<<"$1"
  for t in "${tags[@]}"; do
    if (( stufe == 0 )); then
      [[ "$t" == "$wahl" ]] && return 0
      [[ "$wahl" == perfcap && "${PERFCAP_INT8:-}" == 1 && "$t" == perfcap-int8 ]] && return 0
    elif [[ "$t" =~ ^[0-9]+$ ]]; then
      (( t <= stufe && ! (stufe == 4 && t == 3) )) && return 0
    fi
  done
  return 1
}

groesse() { stat -c %s "$1" 2>/dev/null || echo 0; }
gb() { awk -v b="$1" 'BEGIN { printf "%.2f GB", b / 1e9 }'; }

# --- Bestandsaufnahme -----------------------------------------------------
fehlt=(); fehlt_bytes=0; da=0; h3=0
while read -r st src dir name bytes sha; do
  [[ -z "${st:-}" || "$st" == \#* ]] && continue
  gewaehlt "$st" || continue
  dest="${VOL}/${dir}/${name}"
  if [[ -f "$dest" && "$(groesse "$dest")" == "$bytes" ]]; then
    log "vorhanden: ${dir}/${name}"
    da=$((da + 1))
    continue
  fi
  [[ -f "$dest" ]] && log "abweichende Größe, wird ersetzt: ${dir}/${name} ($(groesse "$dest") statt ${bytes} Bytes)"
  log "fehlt:     ${dir}/${name} ($(gb "$bytes"))"
  fehlt+=("$src $dir $name $bytes $sha")
  fehlt_bytes=$((fehlt_bytes + bytes))
  [[ "$src" == hf:kandinskylab/* || "$st" == krea2 ]] || h3=1
done < "$LISTE"

log "Stufe ${wahl} \"${titel}\": ${da} vorhanden, ${#fehlt[@]} fehlen ($(gb "$fehlt_bytes"))"
[[ ${#fehlt[@]} -eq 0 ]] && exit 0
[[ $pruefen -eq 1 ]] && exit 0

# --- Laden ----------------------------------------------------------------
if [[ $h3 -eq 1 && "${H3_LIZENZ:-}" != "erteilt" ]]; then
  die "MiniMax H3 ist in der EU nur mit eigener Erlaubnis nutzbar. Liegt die Zusage vor: H3_LIZENZ=erteilt $0 $1"
fi
command -v aria2c >/dev/null || die "aria2c fehlt"
hdr=()
[[ -n "${HF_TOKEN:-}" ]] && hdr=(--header="Authorization: Bearer ${HF_TOKEN}")

# Erst auf die Container-Disk, prüfen, dann auf die Volume kopieren:
# die Volume ist Objektspeicher und verträgt paralleles Schreiben in eine Datei schlecht (Annahme).
mkdir -p "$TMP"
failed=0
for zeile in "${fehlt[@]}"; do
  read -r src dir name bytes sha <<<"$zeile"
  path="${src#hf:}"
  repo="$(cut -d/ -f1-2 <<<"$path")"
  file="$(cut -d/ -f3- <<<"$path")"
  frei=$(df -Pk "$TMP" | awk 'NR==2 { print $4 }')
  if (( frei * 1024 < bytes )); then
    log "FEHLER: zu wenig Platz in $TMP für ${name}"; failed=1; continue
  fi
  log "lade ${dir}/${name}"
  rm -f "${TMP:?}/${name}" "${TMP:?}/${name}.aria2"
  if ! aria2c --console-log-level=warn --summary-interval=30 -x 16 -s 16 -k 1M \
      "${hdr[@]}" -d "$TMP" -o "$name" "https://huggingface.co/${repo}/resolve/main/${file}"; then
    log "FEHLER beim Laden: ${name}"; failed=1; continue
  fi
  if [[ "$(groesse "${TMP}/${name}")" != "$bytes" ]] \
      || ! echo "${sha}  ${TMP}/${name}" | sha256sum -c --status -; then
    log "FEHLER: Größe oder SHA256 passt nicht, nicht kopiert: ${name}"
    rm -f "${TMP:?}/${name}"; failed=1; continue
  fi
  mkdir -p "${VOL}/${dir}"
  if cp -f "${TMP}/${name}" "${VOL}/${dir}/${name}" && [[ "$(groesse "${VOL}/${dir}/${name}")" == "$bytes" ]]; then
    log "auf der Volume: ${dir}/${name}"
  else
    log "FEHLER beim Kopieren auf die Volume: ${name}"; failed=1
  fi
  rm -f "${TMP:?}/${name}"
done

[[ $failed -eq 0 ]] || die "nicht alle Dateien geladen, Skript erneut starten"
log "fertig. ComfyUI neu laden (Taste r), damit die Loader die Dateien sehen."
