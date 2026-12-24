# Katalog runpod-comfy

Stand: 23.12.2026. Diese Datei ist die Übersicht über alles, was auf RunPod läuft. Wer etwas ändert (Modell, Workflow, Template, Skript), trägt es hier im selben Commit ein.

## Ablage auf dem Mac

| Pfad | Inhalt |
|---|---|
| `~/PROJEKTE/runpod/runpod-comfy/` | dieses Repo (GitHub `jonas-greulich/runpod-comfy`), einzige Quelle für Image, Profile, Workflows, Mac-Skripte |
| `~/PROJEKTE/runpod/runpod-comfy/mac/` | `comfy-pull`, `comfy-open`, `lora-upload`, `install.sh` |
| `~/PROJEKTE/runpod/runpod-comfy/pods/` | Startangaben je Profil (Body für `create-pod`) |
| `~/PROJEKTE/runpod/output/<Datum>/<Pod-Name>/` | Ergebnisse aller Pods, holt der Hintergrunddienst automatisch |
| `~/bin/comfy-pull`, `~/bin/lora-upload` | Symlinks ins Repo (legt `install.sh` an) |
| `~/Library/Logs/comfy-pull.log` | Log des Hintergrunddienstes |
| `~/.config/comfy-pull/<pod>.txt` | Merkliste schon geladener Dateien je Pod |
| `~/ComfyUI/models/loras/` | eigene LoRAs (Quelle für `lora-upload`) |

## Image

`ghcr.io/jonas-greulich/runpod-comfy`, gebaut per GitHub Action bei jedem Push auf `main`. Ubuntu 24.04, Python 3.12, PyTorch cu128, ComfyUI v0.39.1. Keine Modelle im Image: `scripts/start.sh` nimmt sie von der Global Volume, was dort fehlt, lädt es je nach `PROFILE` aus dem Netz.

Tags je Build: `latest`, voller Commit-SHA und (ab dem nächsten Build) `JJJJ-MM-TT-<sha7>`. Die Templates stehen noch auf `latest`, ein Push ändert also sofort, was neue Pods bekommen. Vorschlag zum Pinnen: Template-Image auf einen festen Tag stellen, nach jedem erfolgreichen Test von Hand weiterdrehen. Letzter Stand vor dem 23.12.: `:dca761b72407fd241a90a9a1d9f46288b12e5f53` (Annahme: dieser Build liegt in der Registry). Ein Neubau kann neuere Pakete ziehen (PyTorch und Abhängigkeiten sind nicht gepinnt).

Custom Nodes (für alle Profile, Commit gepinnt in `custom_nodes.txt`): ComfyUI-Manager, was-node-suite-comfyui, Comfyroll, ComfyUI_yanc, RES4LYF, rgthree-comfy, VideoHelperSuite.

## Templates (RunPod)

| Template | ID | PROFILE | Disk | Status |
|---|---|---|---|---|
| comfy-bild | `4lvgyvzo5n` | bild | 60 GB | läuft, mehrfach genutzt |
| comfy-ltx | `lahqon0bno` | ltx | 80 GB | gebaut, noch nicht getestet |
| comfyUI - M3 Max | `uqt3ombt7n` | (altes Image runpod-ltx2) | | Altbestand, nicht mehr nutzen |

Ein Template legt weder GPU noch Volume fest, beides gehört in den Aufruf beim Anlegen (`pods/*.json`).

Secrets im RunPod-Account: `hf_token`, `civitai_token`. SSH-Key im Account: id_ed25519_runpod.

## GPU und Rechenzentrum

Regel: Klasse RTX 5090 oder 4090, gewohnt 1 bis 2 $/h. H100, H200, B300 (ab etwa 3 $/h) nicht vorschlagen. Immer Secure Cloud (Community schlug oft fehl). Preise Secure laut RunPod-Katalog am 23.12.2026.

| Profil | Wahl | Rückfall | VRAM-Bedarf |
|---|---|---|---|
| bild | RTX 5090 32 GB, 1,39 $/h, EU-RO-1 (bewährt, schnell bereit) | dieselbe GPU in `EUR-NO-1`, `EUR-IS-2`; danach RTX 4090 24 GB, 0,89 $/h | SDXL, 24 GB reichen (Annahme) |
| ltx (Vorschlag, ungetestet) | RTX 5090 32 GB | RTX PRO 6000 96 GB, 2,69 $/h | 22B int8 plus Gemma 12B int8, etwa 24 bis 32 GB (Annahme) |
| flux (Vorschlag, geplant) | RTX 5090 oder 4090 für Flux Dev fp8 | Flux 2 Dev: A40 48 GB, 0,59 $/h (langsamer) | Flux Dev fp8 etwa 16 bis 24 GB, Flux 2 Dev über 32 GB ohne starke Quantisierung (Annahme) |
| Wan 2.2 Animate (Vorschlag, ohne Profil) | RTX 5090 mit Block-Offload | RTX PRO 6000 | 14B bf16, über 32 GB ohne Offload (Annahme) |
| minimax | kein Pod, läuft über die MiniMax API | | Lizenz schließt EU aus |

Norwegen (`EUR-NO-1`) war beim Image-Pull langsam.

## Global Volume

`models`, ID `cmwozscem000007l5htm37j6u`, an kein Rechenzentrum gebunden, Mount `/workspace-global`. Objektspeicher: nur Modelle darauf, kein venv, keine Custom Nodes, nicht von mehreren Pods gleichzeitig beschreiben.

- Der Mount muss beim Anlegen mitgegeben werden (`mounts.global`, siehe `pods/bild.json`; Console: Storage → Add volume).
- `start.sh` sucht `/workspace-global/models`, dann `/workspace/models` (anderer Pfad: `VOLUME_MODELS_DIR`). Gefunden: ComfyUI bekommt `scripts/extra_model_paths.yaml`, und Profil-Dateien mit gleichem Ordner und Namen werden nicht erneut geladen. Nicht gefunden: Warnung im Container-Log mit Abhilfe, Start wie bisher.
- `start.sh` schreibt nie auf die Volume.
- Gilt ab dem nächsten Image-Build. Das Image vom 08.10. kennt die Volume nicht.

Inhalt laut Befüllung am 20.11. (seither nicht geprüft), unter `models/`:

| Ordner | Datei |
|---|---|
| diffusion_models | Wan 2.2 Animate 14B bf16 |
| loras | Wan 2.2 Animate Relight-LoRA |
| text_encoders | umt5 xxl fp8, Gemma 3 12B fp8 |
| vae, clip_vision | wan_2.1_vae, clip_vision_h |
| checkpoints | Flux Dev fp8, LTX 2.3 22B distilled 1.1 |
| latent_upscale_models | LTX 2.3 Spatial Upscaler x2 1.1 |

Lücken: Die Modelle der Profile bild und ltx (LTX-2.5) standen damals nicht darauf und werden weiter bei jedem Start geladen. Für Wan, Flux und LTX 2.3 liegt noch kein Workflow im Repo.

## Profile und Modelle

### bild (`profiles/bild.txt`)

| Ordner | Datei | Quelle |
|---|---|---|
| checkpoints | Juggernaut_X_RunDiffusion.safetensors | HF RunDiffusion/Juggernaut-X-v10 |
| checkpoints | waiANIHENTAIPONYXL_v60.safetensors | Civitai Version 952743 |
| upscale_models/upscalers_v10/general | 4x_NMKD-Superscale-SP_178000_G.pth | HF uwg/upscaler |
| loras | alle eigenen LoRAs | privates HF-Repo kosmonaut7/loras (`hfrepo:`) |

Offen: WAI-Illustrious (Civitai-Version-ID fehlt).

### ltx (`profiles/ltx.txt`)

LTX-2.5 (Lightricks), alle Nodes nativ in ComfyUI v0.39.1.

| Ordner | Datei |
|---|---|
| diffusion_models | ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors |
| text_encoders | gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors |
| text_encoders | gemma4_e2b_it_int8_convrot.safetensors (Comfy-Org/gemma-4) |
| vae | ltx-2.5-video-vae-bf16.safetensors, ltx-2.5-audio-vae-bf16.safetensors |
| latent_upscale_models | ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors |

### geplant

| Profil | Stand |
|---|---|
| flux | Flux dev, Lizenz nur nicht-kommerziell, vor Einsatz für Kundenjobs klären. Flux Dev fp8 liegt auf der Volume |
| minimax | MiniMax H3, Lizenz schließt EU aus, vor Einsatz klären |

## Workflows

| Profil | Datei | Herkunft |
|---|---|---|
| bild | `workflows/bild/comic_panels_11.json` | Jonas, Comic-Panels mit Load-Checkpoint-Auswahl, Stand 08.10. (Style/Negative vorbelegt, zwei weitere LoRA-Loader, Node Appearance & Surrounding) |
| ltx | `workflows/ltx/LTX-2.5 Text to Video.json` | offizielle ComfyUI-Vorlage |
| ltx | `workflows/ltx/LTX-2.5 Image to Video.json` | offizielle ComfyUI-Vorlage |
| ltx | `workflows/ltx/LTX-2.5 Start-Endbild.json` | offizielle ComfyUI-Vorlage |

## Ablauf

1. **Kosten nennen, Go abwarten.** Dann Pod neu anlegen: Claude über das RunPod-MCP mit dem Inhalt von `pods/<profil>.json` als `body`, dazu `stopAt` (Auto-Stop, RFC 3339 mit Zeitzone, üblich 1 bis 2 Stunden). Schlägt es fehl: `dataCenterIds` auf `["EUR-NO-1","EUR-IS-2"]`. Console: Deploy → Template → GPU → Volume `models` hinzufügen.
2. **Warten:** Image ziehen plus Modelle laden dauert 3 bis 15 Minuten, je nach Host.
3. **ComfyUI öffnen:** `comfy-open` (wartet und öffnet den Browser) oder `https://<POD-ID>-8188.proxy.runpod.net` direkt in die Adresszeile. Der Link in der Console liefert in Chrome 403.
4. **Ergebnisse:** kommen automatisch nach `~/PROJEKTE/runpod/output/`, mit Mitteilung auf dem Mac. Geänderte, gespeicherte Workflows landen in `…/<Pod-Name>/_workflows/`. Manuell: `comfy-pull --watch <POD-ID>`.
5. **Beenden:** Terminate. Ein gestoppter Pod lässt sich oft nicht wieder starten, weil die GPU vergeben ist, und kostet weiter Disk-Miete. Neu anlegen ist der Normalfall, die Modelle liegen auf der Volume.

### comfy-open einrichten

`bash ~/PROJEKTE/runpod/runpod-comfy/mac/comfy-open` läuft sofort. Für den kurzen Befehl `install.sh` erneut ausführen (startet auch den Dienst neu). API-Key: Env `RUNPOD_API_KEY`, Datei `~/.config/runpod/api_key` oder der Schlüsselbund-Eintrag von comfy-pull.

## Basic Auth (optional, Standard: aus)

Ohne die Variable `COMFY_AUTH` ist alles wie bisher. Mit `COMFY_AUTH=benutzer:passwort` lauscht ComfyUI nur im Pod auf `127.0.0.1:8189`, nginx mit Passwort steht auf 8188. Bei falschem Format oder nginx-Fehler bleibt 8188 zu.

Einschalten (erst nach neuem Image-Build):
1. Jonas legt in RunPod das Secret `comfy_auth` an (Inhalt `benutzer:passwort`).
2. Template oder Pod-Env: `COMFY_AUTH={{ RUNPOD_SECRET_comfy_auth }}`.
3. Auf dem Mac, damit comfy-pull weiter abholt: `security add-generic-password -s runpod-comfy -a auth -w` (Passwortabfrage: `benutzer:passwort`), dann Dienst neu starten.

Folgen für Claude: Im Pod (`exec-pod`) `http://127.0.0.1:8189` statt 8188, ohne Passwort. Über die Proxy-URL kommt Claude dann nicht mehr an ComfyUI, weil Claude keine Passwörter eingibt. Werkzeuge, die von außen auf die URL gehen, brauchen die Zugangsdaten selbst.

## Bekannte Probleme

- **Upscale hängt auf der CPU** (20./21.12.): `ImageUpscaleWithModel` mit `4x_NMKD-Superscale` in `comic_panels_11.json` kam nicht durch. Abhilfe: `Save Image` direkt an den `VAE Decode` des zweiten Durchlaufs hängen (Upscale-Node umgehen). Das Repo-Workflow hat die alte Verdrahtung noch, und `start.sh` spielt ihn bei jedem Pod-Start neu ein: dauerhaft erst, wenn der geänderte Workflow exportiert und im Repo ersetzt ist. Ursache ungeklärt.
- **Warnung „cu130 oder höher“** im Log: Image hat PyTorch mit cu128, läuft ohne die optimierten CUDA-Operationen.
- **403 beim Klick** auf den HTTP-Service-Link in der RunPod-Console (Chrome): URL direkt eingeben.
- **Versehentlich große Queue** (einmal 128 Jobs): vor dem Start die Batch-/Queue-Zahl prüfen.

## Regeln

- Workflows, die auf dem Pod geändert und gespeichert werden, sind beim Terminieren weg (comfy-pull sichert eine Kopie, übernimmt sie aber nicht ins Repo). Ins Template kommt eine Änderung nur per Export (Workflow → Export) und Austausch der Datei unter `workflows/<profil>/`. `start.sh` überschreibt beim Start die Pod-Version mit der Repo-Version.

- Neue Modelle, Workflows oder Custom Nodes kommen nur über dieses Repo dazu (Profil-Datei, `workflows/<profil>/`, `custom_nodes.txt`) und werden hier eingetragen. Was nur auf einem laufenden Pod installiert wird, ist beim nächsten Pod weg.
- Ein neues Profil heißt: `profiles/<name>.txt`, `workflows/<name>/`, Template in RunPod mit `PROFILE=<name>`, Zeile in den Tabellen oben.
- Eigene LoRAs: in `~/ComfyUI/models/loras/` legen, `lora-upload` ausführen, nächster bild-Pod hat sie.
- Pods kosten Geld: vor jedem Anlegen Preis nennen und auf das Go warten. Immer mit Auto-Stop.
- Ergebnisse vom Pod gelten als Rohmaterial. Was in ein Filmprojekt gehört, wird aus `output/` in dessen Ordner verschoben.

## Offen

- Änderungen vom 23.12. prüfen, committen, bauen, testen (`AENDERUNGEN_2026-12-23.md`)
- Templates auf festen Image-Tag stellen
- Basic Auth einschalten (Entscheidung Jonas)
- Inhalt der Volume prüfen, bild-Modelle und LoRAs darauf legen
- Upscale-Verdrahtung in `comic_panels_11.json` ändern
- LTX-Pod testen; Profil ltx (LTX-2.5) gegen LTX 2.3 auf der Volume abgleichen
- Profile flux und minimax
