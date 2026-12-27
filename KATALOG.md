# Katalog runpod-comfy

Stand: 27.12.2026. Diese Datei ist die Übersicht über alles, was auf RunPod läuft. Wer etwas ändert (Modell, Workflow, Template, Skript), trägt es hier im selben Commit ein.

## Ablage auf dem Mac

| Pfad | Inhalt |
|---|---|
| `~/PROJEKTE/runpod/runpod-comfy/` | dieses Repo (GitHub `jonas-greulich/runpod-comfy`), einzige Quelle für Image, Profile, Workflows, Mac-Skripte |
| `~/PROJEKTE/runpod/runpod-comfy/mac/` | `comfy-pull`, `comfy-open`, `lora-upload`, `minimax-privat-hochladen`, `install.sh` |
| `~/PROJEKTE/runpod/runpod-comfy/pods/` | Startangaben je Profil (Body für `create-pod`) |
| `~/PROJEKTE/runpod/output/<Datum>/<Pod-Name>/` | Ergebnisse aller Pods, holt der Hintergrunddienst automatisch |
| `~/bin/comfy-pull`, `~/bin/lora-upload` | Symlinks ins Repo (legt `install.sh` an) |
| `~/Library/Logs/comfy-pull.log` | Log des Hintergrunddienstes |
| `~/.config/comfy-pull/<pod>.txt` | Merkliste schon geladener Dateien je Pod |
| `~/ComfyUI/models/loras/` | eigene LoRAs (Quelle für `lora-upload`) |

## Image

`ghcr.io/jonas-greulich/runpod-comfy`, gebaut per GitHub Action bei jedem Push auf `main`. Ubuntu 24.04, Python 3.12, PyTorch cu128, ComfyUI v0.39.1. Keine Modelle im Image: `scripts/start.sh` nimmt sie von der Global Volume, was dort fehlt, lädt es je nach `PROFILE` aus dem Netz.

Tags je Build: `latest`, voller Commit-SHA und (ab dem nächsten Build) `JJJJ-MM-TT-<sha7>`. Die Templates comfy-bild und comfy-ltx stehen seit 27.12.2026 fest auf `ghcr.io/jonas-greulich/runpod-comfy:dca761b72407fd241a90a9a1d9f46288b12e5f53` (Build vom 08.10.), vorher `:latest`. Ein Push ändert für sie nichts; nach jedem erfolgreichen Test von Hand weiterdrehen. Zurückstellen: Template-Image wieder auf `:latest`. Ein Neubau kann neuere Pakete ziehen (PyTorch und Abhängigkeiten sind nicht gepinnt).

Custom Nodes (für alle Profile, Commit gepinnt in `custom_nodes.txt`): ComfyUI-Manager, was-node-suite-comfyui, Comfyroll, ComfyUI_yanc, RES4LYF, rgthree-comfy, VideoHelperSuite.

## Templates (RunPod)

| Template | ID | PROFILE | Disk | Status |
|---|---|---|---|---|
| comfy-bild | `4lvgyvzo5n` | bild | 60 GB | läuft, mehrfach genutzt |
| comfy-ltx | `lahqon0bno` | ltx | 80 GB | gebaut, noch nicht getestet |
| comfy-minimax (Vorschlag) | noch nicht angelegt | minimax | 60 GB (Annahme) | Image-Tag `minimax-JJJJ-MM-TT-<sha7>`, erst nach Build |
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
| minimax (vorbereitet, ungetestet) | RTX 5090 32 GB, 1,39 $/h, EU-RO-1 | offen | int8-Modelle, 32 bis 47 GB laut Repo-Stufe „standard“; RAM mindestens 64 GB empfohlen |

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

### minimax (`profiles/minimax.txt`, `profiles/minimax.models.txt`)

**Stand: vorbereitet, Volume noch nicht befüllt, noch kein Lauf.** Image nicht gebaut, Template nicht angelegt. Der Build-Job für das Image (Job `minimax`) steht seit 27.12.2026 in `build.yml`. Reihenfolge: `minimax – erster Start.md`, Hintergrund: `Einbauplan minimax Mickmumpitz Studio.md`.

Zweck: MiniMax H3 (Video mit Ton) mit den Workflows aus mickmumpitz-studio (Commit 6868e4f, MIT).

**Lizenz:** MiniMax H3, H3-Image und die LoRAs/Patches darauf sind in der EU nur mit eigener Erlaubnis von MiniMax nutzbar, auch die Ergebnisse. Formular: https://platform.minimax.io/h3-license. Stand: beantragt am ____, erteilt am ____, Ablage ____. Kundenarbeit und gemietete Pods in der Zusage prüfen.

Template-Vorschlag: `comfy-minimax`, `PROFILE=minimax`. Eigenes Image-Tag aus `Dockerfile.minimax` mit ComfyUI v0.45.2; bild und ltx bleiben auf v0.39.1. Zusatz-Nodes (`custom_nodes.minimax.txt`): KJNodes 3f20054, Mickmumpitz-Nodes 46d5f1d (1.7.3, ohne ultralytics), MMH3-UltimateUpscale 6db8fa5; rgthree und VideoHelperSuite kommen aus `custom_nodes.txt`. Für die VFX-Schiene dazu: ComfyUI-Easy-Use f552f40, comfyui_controlnet_aux 31f5a05, Nvidia_RTX_Nodes_ComfyUI 892515e (0.1.3).

`start.sh` lädt für dieses Profil nichts. Modelle einmalig auf die Volume: `bash /opt/scripts/minimax_volume.sh <clay|bilder|upscaling|vfx|perfcap|krea2> [--pruefen]` (Laden nur mit `H3_LIZENZ=erteilt`).

| Stufe | Parameter | Summe | Dazu (unter `models/`) | GB |
|---|---|---|---|---|
| Clay-Fahrt | `clay` | 47,75 GB | diffusion_models: ref2va int8 · text_encoders: qwen3vl nvfp4 · vae: video, audio · loras: realism, turbo v4 · model_patches: fun_controlnet_union 2.0 | 47,75 |
| mit Bild-Modellen | `bilder` | 97,35 GB | diffusion_models: H3-Image int8 · text_encoders: qwen3vl int8 · vae: image · loras: 360-Orbit, 360-ERP | 49,60 |
| mit Upscaling | `upscaling` | 114,80 GB | diffusion_models/Kandinsky-6.0-VSR-…: transformer, vae, latent_upscaler mit config.json | 17,45 |
| VFX-Schiene (eigene Auswahl) | `vfx` | 51,30 GB | ref2va int8 · qwen3vl nvfp4 · vae video, audio · turbo v4 · model_patches: fun_controlnet_union (1.0) · checkpoints: sdpose_wholebody, sam3.1 · geometry_estimation: depth_anything_3_mono_large · upscale_models: RealESRGAN_x2 · loras: H3-Person-Remover-V1 · latent_upscale_models: H3 3d_conv_v1 bf16 | 8,21 über `clay` |

| Workflow in `workflows/minimax/` | ab Stufe | ComfyUI | Ausgabe |
|---|---|---|---|
| 01 Video - Shot mit Ton (H3R-VIDEO) | clay | 0.37 | MP4 mit Ton |
| 02 Nachbearbeitung - Film- und Phone-Look (H3R-POST) | ohne Modelle | 0.37 | MP4 |
| 03 Upscale 2x - neu gezeichnet (H3R-UPSCALE) | clay | 0.37 | MP4 2688×1536 |
| 04 Einzelbild (H3R-IMAGE) | clay | 0.37 | PNG |
| 05 Figuren-Paket (H3R-CHARACTER-CREATOR) | bilder | 0.45 | Porträts, Sheets |
| 06 Stimme und Dialogzeilen (H3R-VOICE) | clay | 0.37 | FLAC |
| 07 360-Grad-Ansichten einer Figur (H3R-TURNAROUND) | bilder (Orbit-LoRA) | 0.37 | Video, Ansichtsblatt |
| 08 Upscale 2x - Kandinsky (H3R-UPSCALE-K6) | upscaling | 0.45 | MP4 |
| 09 Ort als 360-Panorama (beta) (H3R-360) | bilder | 0.45.2 | Panorama |
| 10 Character Sheet (alter Weg) (H3R-CHARACTER-SHEET) | clay | 0.37 | Sheet |
| 11 Upscale 4K - RTX (H3R-UPSCALE-RTX4K) | clay (Annahme), NVIDIA-RTX-Karte | 0.37 | MP4 4K |

Geändert gegenüber dem Original: Amateur Hour, SILVER, DMAD (Video) und der umgangene Realism Slider (Character Sheet) entfernt, Pfade mit `\` auf `/`, Platzhalter statt Beispiel-Dateinamen. Die Beispielbesetzung (`examples/`, nicht gewerblich), Qwen3-TTS und der Agent sind nicht übernommen. MIT-Lizenztext liegt im Workflow-Ordner.

#### VFX-Schiene (H3-VFX, Mickmumpitz)

**Stand: vorbereitet, ungetestet.** Alle sechs Workflows liegen vor und wurden als Dateien geprüft, nie in ComfyUI geöffnet.

Zweck: gefilmtes Material (PLATE) per Prompt verändern, Bild für Bild auf der Plate. Laut Autor gebaut auf ComfyUI 0.44, Image: 0.45.2.

| Workflow (nur `workflows/minimax/_privat/`) | Aufgabe |
|---|---|
| 30 VFX - Grundfassung (H3-VFX) | Plate plus Prompt, optional Referenzen, Keyframes, Steuer-Video, Maske |
| 31 VFX - Vorbereitung Masken, Kanten, Pose (PREPROCESS) | Hilfsvideos aus der Plate: Kanten, Pose, Depth, Maske, Person auf Farbfläche, Startbild |
| 32 VFX - Einzelbild und Sheets (H3-IMAGE) | Referenzbilder, Character Sheets, Startbilder |
| 33 VFX - Advanced mit Upscale | wie 30, dazu Upscale auf kurze Seite 1536, optional RTX 4K |
| 34 VFX - Person entfernen | Person aus der Plate entfernen, laut Autor höchstens 81 Frames |
| 35 VFX - Comp zurück auf die Plate | Plate Align, Grade Match, Regrain, Plate Comp, ohne Modelle |

Modi laut Autor:

| Modus | Eingaben |
|---|---|
| 3D-Layout aus Blender | Depth-Video als CONTROLNET VIDEO, FIRST und LAST KEYFRAME, Referenzen. Strength / End 80 / 60 |
| neue Figur über Pose-Video | Pose-Video (aus 31) als CONTROLNET VIDEO plus Figur als REF IMAGE 1, 100 / 100 |
| Kanten aus der Plate | CONTROL = Edges oder Kanten-Video, etwa 30 / 25 |
| Startbild | FIRST KEYFRAME, CONTROL Off |

Hinweise des Autors: 17n + 5 Frames, höchstens 362. Mit Steuerung mindestens 56 Frames rendern. Den Upscale-Pfad von ADVANCED hat er in dieser Form nicht testgelaufen. ADVANCED: 1344×768 mit Faktor 2 bei 32 GB VRAM. Bricht ein Upscale am Ende mit Speichermangel ab: ComfyUI mit `--disable-comfy-compiler` starten.

Zum Person Remover: die 81 Frames sind die bisherige Angabe zum Beitrag; der Hinweistext im Workflow 1-3 nennt bei 1344×768 auf 16 GB etwa 149 Frames. Die Anleitung des Autors nennt neuere Dateistände (PERSON-REMOVER 1-4, COMP 1-2) als die vorliegenden (1-3, 1-1).

TRACK DOTS? in PREPROCESS braucht das CoTracker-Pack. Nicht eingebaut: Modellgewichte CC-BY-NC-4.0, also nicht für Kundenjobs. Der Node erscheint als fehlend, die Gruppe bleibt aus. COMBINED CONTROL? hat „Tracking dots“ als Vorgabe für die Umgebung: dort etwas anderes wählen.

Modell-Stufe `vfx` (51,30 GB). Der Latent-Upscaler (nur Person Remover und Performance Capture Advanced) braucht keine `config.json`: der Node liest nur die `.safetensors`. Er sucht sie aber nur im ersten Ordner, deshalb setzt `Dockerfile.minimax` die Global Volume dort nach vorn (`scripts/minimax-latent-paths.yaml`, nur Mount `/workspace-global`). controlnet_aux und die übrigen Packs siehe oben.

Die Workflows sind **nicht im Image** (öffentliches Repo): `mac/minimax-privat-hochladen` lädt sie nach dem Pod-Start hoch.

#### Performance Capture 2.2 (Mickmumpitz)

**Stand: vorbereitet, ungetestet.** Kein Build, kein Download, kein Lauf.

Zweck: Jonas spielt selbst, eine Figur ersetzt ihn im maskierten Bereich (Kopf oder ganze Person), Kamera und Raum bleiben. Stimme und Mimik kommen aus dem Take.

| Eingabe | Inhalt |
|---|---|
| BODY CLIP | eigener Take, Querformat (Hochformat wird stark beschnitten), mit Ton (ohne Ton bricht der Lauf ab), bis 15 s. iPhone: HDR aus oder nach SDR wandeln |
| CREATURE SHEET | Front und Seite in Jonas' Kleidung, dazu kleine Ausdrucksköpfe |
| WHAT GETS REPLACED | Suchwörter für SAM, z. B. `head, helmet, phone` oder `person` |
| PROMPT | Tausch, Figur, Schauspiel in einem Text. Vorlagen in `PROMPT_TEMPLATES.txt` (nur lokal) |

Ausgaben unter `ComfyUI/output/PerfCap/`: `01_render_1344`, `04_comparison`; Advanced zusätzlich `02_render_2688` (ProRes) und `03_mattes/` (creature, comp, cleanplate als PNG-Folgen) für After Effects. Die Ausgabe ist der mittlere Ausschnitt 1890×1080 einer 1920×1080-Plate. Ob comfy-pull PNG-Folgen und ProRes vollständig abholt, ist ungeprüft.

RAM: 32 GB empfohlen; 15 s mit Upscale brauchen 64 GB. ComfyUI ab 0.37 (Image: 0.45.2), nicht mit `--highvram` starten (`start.sh` tut das nicht). Laut Autor mit 24 GB VRAM getestet: 11,5 s Clip etwa 18 min plus 7 min Upscale.

Reihenfolge: **erst `20 … Simple`, dann `21 … Advanced`.**

| Workflow (nur `workflows/minimax/_privat/`) | Aufgabe | Modell-Stufe |
|---|---|---|
| 20 Performance Capture - Simple (…SMPL) | Render 1344 mit Vergleichsvideo | `perfcap` |
| 21 Performance Capture - Advanced (…ADV) | dazu Upscale 2× und Mattes | `perfcap` |
| 22 Character Sheet Krea 2 - Figur auf zwei Beinen (…squirrel-emotions) | Sheet 1792×1024 | `krea2` |

Die Variante „pig-full-body“ (Vierbeiner) liegt nicht vor.

Modell-Stufe `perfcap` (51,55 GB): ref2va int8, qwen3vl 32B nvfp4, Video- und Audio-VAE, ControlNet Union 2.0 (nur für POSE CONTROL, 4,53 GB laut Hugging Face, der Autor nennt 2,2 GB), SAM 3.1, Turbo-LoRA ref2v 8 Schritte, Character-Swap-LoRA (`loras/H3_community`), Latent-Upscaler als `minimax_h3_latent_upscaler_3d_bf16`. Optional `PERFCAP_INT8=1` (int8-Encoder, 27,14 GB extra). Gegenüber Stufe `vfx` kommen 7,33 GB dazu, gegenüber `clay` 4,55 GB. DWPose (`yolox_l`, `dw-ll_ucoco_384`) lädt controlnet_aux beim ersten Lauf selbst auf die Container-Disk, also auf jedem neuen Pod.

Laden auf den Pod: `bash ~/PROJEKTE/runpod/runpod-comfy/mac/minimax-privat-hochladen <POD-ID oder Proxy-URL>`. Die Workflows stehen nicht im Image (bezahlte Inhalte, öffentliches Repo).

Lizenzen: H3 wie oben (`H3_LIZENZ=erteilt`). **Krea 2** (Stufe `krea2`, 18,64 GB): [Krea 2 Community License](https://krea.ai/krea-2-licensing), v1 vom 22.06.2026, gelesen 27.12.2026 als Zusammenfassung des Abrufdienstes. Kommerzielle Nutzung nur, solange der gesamte Jahresumsatz (inklusive verbundener Unternehmen, rollierend 12 Monate) unter 1 Mio. USD liegt (§2.3), sonst Enterprise-Lizenz. Weltweite Einräumung, auf der Seite keine EU-Ausnahme gefunden. Ergebnisse gehören dem Nutzer (§5.3). Inhaltsfilter oder gleichwertige Prüfung ist Pflicht (§4.2). Einzelne Drittquellen nennen zusätzlich eine Grenze von 50 Seats; im Lizenztext wurde sie nicht gefunden. Vor Kundenjobs selbst nachlesen.

### geplant

| Profil | Stand |
|---|---|
| flux | Flux dev, Lizenz nur nicht-kommerziell, vor Einsatz für Kundenjobs klären. Flux Dev fp8 liegt auf der Volume |

## Workflows

| Profil | Datei | Herkunft |
|---|---|---|
| bild | `workflows/bild/comic_panels_11.json` | Jonas, Comic-Panels mit Load-Checkpoint-Auswahl, Stand 08.10. (Style/Negative vorbelegt, zwei weitere LoRA-Loader, Node Appearance & Surrounding) |
| ltx | `workflows/ltx/LTX-2.5 Text to Video.json` | offizielle ComfyUI-Vorlage |
| ltx | `workflows/ltx/LTX-2.5 Image to Video.json` | offizielle ComfyUI-Vorlage |
| ltx | `workflows/ltx/LTX-2.5 Start-Endbild.json` | offizielle ComfyUI-Vorlage |
| minimax | `workflows/minimax/` (11 Dateien, siehe oben) | mickmumpitz-studio 6868e4f, angepasst |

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
- Basic Auth einschalten (Entscheidung Jonas)
- Inhalt der Volume prüfen, bild-Modelle und LoRAs darauf legen
- Upscale-Verdrahtung in `comic_panels_11.json` ändern
- LTX-Pod testen; Profil ltx (LTX-2.5) gegen LTX 2.3 auf der Volume abgleichen
- Profil flux
- Profil minimax: Lizenz-Zusage, Build, Template, Volume befüllen, erster Lauf
