# runpod-comfy

ComfyUI-Image für RunPod. Ein Image ohne Modelle; beim Pod-Start bindet `scripts/start.sh` die Global Volume ein und lädt, was vom gewählten Profil dort fehlt.

**Übersicht über Templates, Modelle, Workflows und Ablauf: [KATALOG.md](KATALOG.md).**

## Aufbau

| Pfad | Inhalt |
|---|---|
| `Dockerfile` | Ubuntu 24.04, Python 3.12, PyTorch cu128, ComfyUI (Tag gepinnt) |
| `custom_nodes.txt` | Custom Nodes mit Commit, gelten für alle Profile |
| `profiles/<name>.txt` | Modell-Downloads pro Profil |
| `workflows/<name>/` | Workflow-JSONs, landen beim Start im ComfyUI-Menü |
| `scripts/start.sh` | SSH, Global Volume, Modell-Download, Workflows, optionale Basic Auth, ComfyUI-Start |
| `scripts/extra_model_paths.yaml`, `scripts/nginx-comfy.conf` | Volume-Pfade, Basic-Auth-Proxy |
| `pods/` | Startangaben je Profil |
| `mac/` | Mac-Skripte: `comfy-pull` (Ergebnisse holen), `comfy-open` (ComfyUI öffnen), `lora-upload`, `install.sh` |

## Pod-Env-Vars

| Variable | Zweck |
|---|---|
| `PROFILE` | `bild`, `flux`, `ltx` (Default `bild`) |
| `HF_TOKEN` | Hugging Face Read-Token (Pflicht für Flux 2) |
| `CIVITAI_TOKEN` | Civitai API-Key |
| `PUBLIC_KEY` | setzt RunPod automatisch aus dem Account-SSH-Key |
| `VOLUME_MODELS_DIR` | nur bei abweichendem Mount (Default `/workspace-global/models`) |
| `COMFY_AUTH` | `benutzer:passwort`, schaltet Basic Auth ein (Default aus) |

## Build

Push auf `main` → GitHub Action baut `ghcr.io/<owner>/runpod-comfy` mit den Tags `latest`, Commit-SHA und `JJJJ-MM-TT-<sha7>` (linux/amd64).

## Profilformat

```
<quelle>  <zielordner unter models/>  <dateiname>
hf:<repo>/<pfad>  |  civitai:<modelVersionId>  |  hfrepo:<repo> (ganzes Repo)  |  https://…
```
