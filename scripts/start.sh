#!/usr/bin/env bash
# Pod-Start: SSH an, Modelle des Profils laden, Workflows einspielen, ComfyUI starten.
# Env-Vars: PROFILE (Default: bild), HF_TOKEN, CIVITAI_TOKEN, PUBLIC_KEY (setzt RunPod)
# Optional: VOLUME_MODELS_DIR (Default: /workspace-global/models),
#           COMFY_AUTH="benutzer:passwort" (Basic Auth, Default: aus)
set -euo pipefail

PROFILE="${PROFILE:-bild}"
COMFY_DIR="${COMFY_DIR:-/opt/ComfyUI}"
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILES_DIR="${PROFILES_DIR:-/opt/profiles}"
WORKFLOWS_DIR="${WORKFLOWS_DIR:-/opt/workflows}"
PROFILE_FILE="${PROFILES_DIR}/${PROFILE}.txt"
MODELS_DIR="${COMFY_DIR}/models"

log() { echo "[start] $*"; }

# --- SSH für comfy-pull / comfy-stop -------------------------------------
if [[ -n "${PUBLIC_KEY:-}" ]]; then
  mkdir -p /root/.ssh
  echo "${PUBLIC_KEY}" > /root/.ssh/authorized_keys
  chmod 700 /root/.ssh && chmod 600 /root/.ssh/authorized_keys
  ssh-keygen -A >/dev/null
  /usr/sbin/sshd
  log "sshd läuft"
fi

# --- Global Volume suchen ---------------------------------------------------
# Nur lesen: start.sh schreibt nie auf die Volume.
VOLUME=""
if [[ -n "${VOLUME_MODELS_DIR:-}" ]]; then
  candidates=("$VOLUME_MODELS_DIR")
else
  # /workspace/models: Mount-Pfad, wenn beim Anlegen kein Pfad angegeben wurde
  candidates=(/workspace-global/models /workspace/models)
fi
for d in "${candidates[@]}"; do
  if [[ -d "$d" && -n "$(ls -A "$d" 2>/dev/null)" ]]; then VOLUME="$d"; break; fi
done
if [[ -n "$VOLUME" ]]; then
  log "Global Volume gefunden: ${VOLUME} ($(ls "$VOLUME" | tr '\n' ' '))"
else
  log "WARNUNG: keine Modelle auf der Global Volume gefunden (gesucht: ${candidates[*]})."
  log "WARNUNG: Was nur auf der Volume liegt, fehlt in ComfyUI. Profil-Modelle werden aus dem Netz geladen."
  log "WARNUNG: Abhilfe: Pod neu anlegen mit mounts.global = volumeId cmwozscem000007l5htm37j6u (Name 'models'), path /workspace-global."
fi

# --- Modelle laden --------------------------------------------------------
download() {
  local src="$1" dir="$2" name="$3" url
  local -a hdr=()
  case "$src" in
    hf:*)
      local path="${src#hf:}"
      local repo; repo="$(cut -d/ -f1-2 <<<"$path")"
      local file; file="$(cut -d/ -f3- <<<"$path")"
      url="https://huggingface.co/${repo}/resolve/main/${file}"
      [[ -n "${HF_TOKEN:-}" ]] && hdr=(--header="Authorization: Bearer ${HF_TOKEN}")
      ;;
    civitai:*)
      url="https://civitai.com/api/download/models/${src#civitai:}"
      [[ -n "${CIVITAI_TOKEN:-}" ]] && hdr=(--header="Authorization: Bearer ${CIVITAI_TOKEN}")
      ;;
    http*) url="$src" ;;
    *) log "unbekannte Quelle: $src"; return 1 ;;
  esac

  if [[ -n "$VOLUME" && -s "${VOLUME}/${dir}/${name}" ]]; then
    log "auf der Volume: ${dir}/${name}"
    return 0
  fi
  mkdir -p "${MODELS_DIR}/${dir}"
  if [[ -s "${MODELS_DIR}/${dir}/${name}" ]]; then
    log "vorhanden: ${dir}/${name}"
    return 0
  fi
  log "lade ${dir}/${name}"
  if [[ "$src" == civitai:* ]]; then
    # Civitai leitet auf einen signierten Storage-Link um. aria2c schickt den
    # Authorization-Header dorthin mit, der Storage antwortet dann mit 400.
    # curl lässt den Header bei Umleitung auf einen anderen Host weg.
    curl -fL --retry 3 -o "${MODELS_DIR}/${dir}/${name}.part" "${hdr[@]/--header=/-H}" "$url" \
      && mv "${MODELS_DIR}/${dir}/${name}.part" "${MODELS_DIR}/${dir}/${name}"
  else
    aria2c --console-log-level=warn --summary-interval=30 -x 16 -s 16 -k 1M \
      "${hdr[@]}" -d "${MODELS_DIR}/${dir}" -o "${name}" "$url"
  fi
}

# Ganzes Hugging-Face-Repo laden (z. B. eigene LoRAs), Unterordner bleiben erhalten
download_repo() {
  local repo="$1" dir="$2" f sub
  local -a hdr=()
  [[ -n "${HF_TOKEN:-}" ]] && hdr=(-H "Authorization: Bearer ${HF_TOKEN}")
  local list
  list="$(curl -fsSL "${hdr[@]}" "https://huggingface.co/api/models/${repo}/tree/main?recursive=true" \
    | python -c 'import json,sys; [print(e["path"]) for e in json.load(sys.stdin) if e.get("type")=="file" and not e["path"].startswith(".") and not e["path"].endswith((".md",".gitattributes"))]')" \
    || { log "Repo nicht lesbar: ${repo}"; return 1; }
  [[ -z "$list" ]] && { log "Repo leer: ${repo}"; return 0; }
  local rc=0
  while read -r f; do
    sub="$(dirname "$f")"; [[ "$sub" == "." ]] && sub="" || sub="/${sub}"
    download "hf:${repo}/${f}" "${dir}${sub}" "$(basename "$f")" || { log "FEHLER: ${f}"; rc=1; }
  done <<<"$list"
  return $rc
}

if [[ ! -f "$PROFILE_FILE" ]]; then
  log "Profil nicht gefunden: $PROFILE_FILE"
  exit 1
fi

log "Profil: $PROFILE"
failed=0
while read -r src dir name; do
  [[ -z "${src:-}" || "$src" == \#* ]] && continue
  if [[ "$src" == hfrepo:* ]]; then
    download_repo "${src#hfrepo:}" "$dir" || failed=1
  else
    download "$src" "$dir" "$name" || { log "FEHLER: $name"; failed=1; }
  fi
done < "$PROFILE_FILE"
[[ $failed -eq 1 ]] && log "Nicht alle Modelle geladen, ComfyUI startet trotzdem"

# --- Workflows einspielen ---------------------------------------------------
WF_DST="${COMFY_DIR}/user/default/workflows"
mkdir -p "$WF_DST"
if [[ -d "${WORKFLOWS_DIR}/${PROFILE}" ]]; then
  cp -f "${WORKFLOWS_DIR}/${PROFILE}"/*.json "$WF_DST"/ 2>/dev/null || true
  log "Workflows aus ${WORKFLOWS_DIR}/${PROFILE} eingespielt"
fi

# --- Basic Auth (optional) ------------------------------------------------
# Ohne COMFY_AUTH: ComfyUI direkt auf 0.0.0.0:8188, wie bisher.
# Mit COMFY_AUTH: ComfyUI nur auf 127.0.0.1:8189, nginx davor auf 8188.
# Geht dabei etwas schief, bleibt ComfyUI von außen zu (nie ungeschützt offen).
listen=0.0.0.0
port=8188
if [[ -n "${COMFY_AUTH:-}" ]]; then
  listen=127.0.0.1
  port=8189
  htpasswd="${HTPASSWD_FILE:-/etc/nginx/comfy.htpasswd}"
  if [[ "$COMFY_AUTH" != ?*:?* ]]; then
    log "FEHLER: COMFY_AUTH muss die Form benutzer:passwort haben. Port 8188 bleibt zu."
  elif ! command -v nginx >/dev/null || ! command -v openssl >/dev/null; then
    log "FEHLER: nginx oder openssl fehlt im Image. Port 8188 bleibt zu."
  elif mkdir -p "$(dirname "$htpasswd")" \
      && hash="$(openssl passwd -apr1 -stdin <<<"${COMFY_AUTH#*:}")" \
      && printf '%s:%s\n' "${COMFY_AUTH%%:*}" "$hash" > "$htpasswd" \
      && chmod 644 "$htpasswd" \
      && sed "s|__HTPASSWD__|${htpasswd}|" "${SCRIPTS_DIR}/nginx-comfy.conf" > /tmp/nginx-comfy.conf \
      && nginx -c /tmp/nginx-comfy.conf; then
    log "Basic Auth aktiv auf Port 8188. Im Pod selbst: http://127.0.0.1:8189 ohne Passwort."
  else
    log "FEHLER: nginx-Start fehlgeschlagen. Port 8188 bleibt zu."
  fi
  unset COMFY_AUTH
fi

# --- ComfyUI ---------------------------------------------------------------
args=(main.py --listen "$listen" --port "$port")
if [[ -n "$VOLUME" ]]; then
  sed "s|/workspace-global/models|${VOLUME}|" "${SCRIPTS_DIR}/extra_model_paths.yaml" > /tmp/extra_model_paths.yaml
  args+=(--extra-model-paths-config /tmp/extra_model_paths.yaml)
fi
log "starte ComfyUI auf ${listen}:${port}"
cd "$COMFY_DIR"
exec python "${args[@]}"
