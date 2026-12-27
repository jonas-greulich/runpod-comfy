# Einbauplan Profil minimax · Mickmumpitz Studio auf RunPod

Version 1.0 · 2026-12-27 · Quelle: github.com/mickmumpitz/mickmumpitz-studio, Commit 6868e4f (22.12.2026). Nur gelesen, nichts installiert, kein Pod gestartet.

## 0. Kurz

1. Die ComfyUI-Workflows laufen auf RunPod, mit Anpassungen (Abschnitt 4). Der mitgelieferte Agent bleibt draußen.
2. Vor dem ersten Download braucht Jonas die MiniMax-Lizenz für die EU (Abschnitt 6).
3. Erster Workflow ist H3R-VIDEO im Modus „Exact layout“ mit der Clay-Fahrt aus dem Blocking-Studio, finale Qualität, 1344×768.
4. Speicher dafür 47,75 GB, mit Bild-Modellen 97,35 GB.

## 1. Modelle Stufe standard (32 bis 47 GB VRAM, RTX 5090)

Größen aus `workflows/MODELS.md` und `agent/setup/models_manifest.json`, GB dezimal. „HF“ = huggingface.co.

| Nr | Datei (Ordner unter `models/`) | GB | Quelle | Wofür |
|---|---|---|---|---|
| 1.1 | diffusion_models/minimax_h3_ref2va_pruned_int8_convrot | 20,97 | HF Comfy-Org/MiniMax-H3 | Pflicht Video |
| 1.2 | text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq | 15,69 | HF Comfy-Org/MiniMax-H3 | Pflicht Video |
| 1.3 | vae/minimax_h3_video_vae_fp16 | 5,21 | HF Comfy-Org/MiniMax-H3 | Pflicht Video |
| 1.4 | vae/minimax_h3_audio_vae_fp32 | 0,61 | HF Comfy-Org/MiniMax-H3 | Pflicht Video |
| 1.5 | loras/h3-realism-people-t2v-i2v-r2v | 0,13 | HF fal/MiniMax-H3-Realism-People-LoRA | Standard-Look |
| 1.6 | loras/minimax_h3_turbo_v4_step600_ema_pruned_comfyui | 0,62 | HF drbaph/MiniMax-H3-Turbo-Lora-ComfyUI | Upscale, Turbo, Loader ist verdrahtet |
| 1.7 | model_patches/minimax_h3_fun_controlnet_union_2.0_pruned_int8_convrot | 4,53 | HF Comfy-Org/MiniMax-H3 | Pflicht für Clay-Fahrt (laut Repo „optional“) |
| | **Summe Durchstich** | **47,75** | | |
| 1.8 | diffusion_models/minimax_h3_image_pruned_int8_convrot | 20,98 | HF Comfy-Org/MiniMax-H3-Image | CHARACTER-CREATOR, 360 |
| 1.9 | text_encoders/qwen3vl_32b_minimax_h3_int8_convrot | 27,14 | HF Comfy-Org/MiniMax-H3-Image | ebenso |
| 1.10 | vae/minimax_h3_image_vae_fp16 | 1,17 | HF Comfy-Org/MiniMax-H3-Image | ebenso |
| 1.11 | loras/minimax_h3_flf2v_lora_v1 | 0,16 | HF pablodawson/MiniMax-H3-360-Orbit-LoRA | TURNAROUND |
| 1.12 | loras/minimax_h3_image_360_erp_outpaint_lora_v1 | 0,16 | HF (Mickmumpitz, genaue Repo-Adresse nennt erst das Setup-Tool) | 360 (beta) |
| | **Summe mit Bild-Modellen** | **97,35** | | |
| 1.13 | diffusion_models/Kandinsky-6.0-VSR-distilled2steps-5s-Diffusers (transformer, vae, latent_upscaler + configs) | 17,45 | HF kandinskylab | optional, UPSCALE-K6 |
| | **Summe alles** | **114,8** | | |

1. Weggelassen: Amateur Hour (0,16 GB, Civitai, gewerblich nur für Bilder erlaubt), SILVER und DMAD (3,06 GB, optional).
2. Qwen3-TTS (rund 9 GB) braucht keiner der 11 Workflows. Es gehört zum Agenten (`agent/qwen_tts_worker.py`). Stimmen kommen hier aus H3R-VOICE.
3. Kleinere Varianten (w4a8, GGUF, int8-VAE) sind laut Repo im Studio ungetestet, deshalb nicht eingeplant.

## 2. Node-Packs (`agent/setup/third_party_nodes.json`)

Ergänzung für `custom_nodes.txt`:

| Nr | Repo | Commit | Lizenz |
|---|---|---|---|
| 2.1 | kijai/ComfyUI-KJNodes | 3f20054214fec9f9234fd3841ae6f1e4287948f6 | GPL-3.0 |
| 2.2 | mickmumpitz/ComfyUI-Mickmumpitz-Nodes (Version 1.7.3) | 46d5f1d3fb38c43028bb778afef8ffbac30e8179 | MIT |
| 2.3 | bbaudio-2025/Comfyui-MMH3-UltimateUpscale | 6db8fa5a4e4ca0718d2ea8d08002ea899fe27721 | MIT |
| 2.4 | rgthree/rgthree-comfy | getestet 35c9f1e186603ba312d3b15350e89aa50b860ee6, im Image d7297b42 | MIT |
| 2.5 | Comfy-Org/Nvidia_RTX_Nodes_ComfyUI (nur RTX4K, vorerst weglassen) | 892515e3eb9a4920a131a502a047e47adca9eb0d | Apache-2.0 |

1. Bei 2.2 im Dockerfile `ultralytics` aus den requirements filtern (AGPL, von keinem Workflow gebraucht) und die leere Datei `skip_download_model` anlegen.
2. rgthree zunächst so lassen. Falls der SWITCHES-Schalter rot ist, auf den getesteten Commit heben.
3. ComfyUI: Das Image hat v0.39.1. Das reicht für die Video-Workflows (ab 0.37). CHARACTER-CREATOR, 360 und K6 brauchen 0.45 oder neuer (`agent/setup/workflow_requirements.json`). Das Anheben betrifft auch bild und ltx.

## 3. Ablage und Kosten

1. Alles auf die Global Volume `models` (`/workspace-global/models/...`), gleiche Ordnerstruktur wie oben. `profiles/minimax.txt` listet dieselben Dateien, `start.sh` lädt dann nur Fehlendes.
2. `start.sh` schreibt nie auf die Volume. Die Erstbefüllung ist ein eigener Schritt auf einem Pod mit gemounteter Volume (nur ein Pod gleichzeitig). Ohne ihn lädt jeder Start rund 48 GB neu.
3. `scripts/extra_model_paths.yaml` hat keinen Eintrag `model_patches`. Er muss dazu, sonst findet ComfyUI das ControlNet auf der Volume nicht.
4. Belegung der Volume ist unbekannt (die API liefert keine Größe). Annahme aus der Dateiliste in KATALOG.md und üblichen Dateigrößen: rund 120 GB. Dagegen spricht, dass die RunPod-Abrechnung der letzten 12 Tage 0 $ Speicher zeigt. Bitte in der Console unter Storage nachsehen.

| Stufe | Neu | Mehrkosten pro Monat (0,09 $/GB über 100 GB) | Gesamt, falls heute 120 GB belegt (Annahme) |
|---|---|---|---|
| Durchstich | 47,75 GB | 0 bis 4,30 $ | ca. 6,10 $ |
| + Bild-Modelle | 97,35 GB | 0 bis 8,76 $ | ca. 10,56 $ |
| + Kandinsky | 114,8 GB | 1,33 bis 10,33 $ | ca. 12,13 $ |

5. Vorschlag: nur Stufe Durchstich anlegen, Bild-Modelle erst danach. Falls LTX 2.3 auf der Volume nicht mehr gebraucht wird (Profil ltx nutzt LTX-2.5), wäre dort Platz. Löschen entscheidet Jonas.
6. Laufkosten RTX 5090 (1,39 $/h): Das Repo nennt für 5 s zwei Werte, 2 bis 3 min (`mumpitz_setup_mcp.py`) und 10 bis 14 min inklusive Modell-Laden (`README.md`). Pro 10 s Clip mit Clay-Fahrt (Faktor 1,5, linear hochgerechnet, Annahme): grob 0,15 bis 1,00 $. Leerlauf des Pods kommt dazu.

## 4. Remote-fähig?

1. Workflows: ja. Sie enthalten nur Dateinamen und relative Ausgabepfade (`RealH3/...`).
2. Agent (`agent/*.py`, Skills): nein. Er akzeptiert nur 127.0.0.1 (`agent/mumpitz_studio_mcp.py`, Zeile 835 ff.). Wird nicht übernommen.
3. Linux-Stolperstein: Einige Loader haben Windows-Pfade mit `\` (SILVER und DMAD in H3R-VIDEO, die drei Kandinsky-Loader in UPSCALE-K6). Auf dem Pod auf `/` ändern oder die Loader entfernen. ComfyUI prüft auch abgeschaltete Zweige.
4. H3R-VIDEO lädt im Standardpfad Amateur Hour. Ohne Datei bricht der Lauf ab, also Node entfernen oder bypassen.
5. Blocking-Studio braucht das API-Format. Fertig vorhanden: `agent/templates/video_1char_api.json` und `video_2char_api.json` (ohne Clay-Zweig). Den Clay-Zweig beschreibt `_graft_video_ref` in `agent/mumpitz_studio_mcp.py` (ab Zeile 7219) Node für Node.
6. `comfy.py` im Studio sendet keinen eigenen User-Agent. `comfy-pull` setzt einen. Annahme: Der RunPod-Proxy lehnt den Python-Standard ab (403), dann in `comfy.py` eine Zeile ergänzen. https ist laut STATUS.md ungetestet.
7. `COMFY_AUTH` (Passwort) kann das Studio noch nicht. Für den Durchstich Pod ohne Passwort mit Auto-Stop, oder erst die Anmeldung ins Studio bauen. Die Proxy-URL ist dann für jeden offen, der sie kennt.

## 5. Einbau ins Blocking-Studio

### 5.1 Durchstich: Clay-Fahrt rein, Clip raus

1. Lizenz liegt vor.
2. Templates comfy-bild und comfy-ltx auf festen Image-Tag stellen (ein Push ändert sonst sofort `latest`).
3. Repo: `custom_nodes.txt`, `profiles/minimax.txt`, `extra_model_paths.yaml`, `pods/minimax.json`, `workflows/minimax/`, KATALOG.md.
4. Image bauen, Volume befüllen, Template `comfy-minimax` mit `PROFILE=minimax`.
5. Vorlage „H3 Clay Video“ aus `video_1char_api.json` plus Clay-Zweig. Ohne Amateur Hour, SILVER, DMAD. Turbo aus (20 Schritte). MODE „Exact layout“.
6. Zuordnung: Clay grau auf LoadVideo, Porträt und Character Sheet auf REF IMAGE, Seed auf Node 38, Dauer auf Node 32, Prompt auf STYLE, WORLD, THIS SHOT.
7. Prompt-Bauer für H3 im Studio ergänzen. H3 erwartet `subject_definitions` mit `<Subject 1>`, `<Picture 1>`, `<Video 1>` und nur positive Formulierungen (`workflows/README.md`, Presets-Note im Workflow). Der heutige Studio-Prompt passt dafür nicht.
8. Startbild: Das Studio verlangt für jedes Video ein abgenommenes Startbild. Es muss auf den START FRAME (verschiebt die Picture-Nummern). Start Frame zusammen mit Exact layout ist im Repo nicht als getestet genannt (Annahme: ungetestet). Alternative: Pflicht für diese Vorlage abschaltbar machen.
9. Clay-Länge: Der Referenzclip muss mindestens so lang sein wie der Shot. H3 rundet auf sein 17-Frame-Raster nach oben (LENGTH CHECK), eine 5,0-s-Fahrt also etwas länger rendern (Annahme: rund 5,2 s).
10. Grenzen: höchstens 2 Figuren mit je 2 Bildern (Studio kann 3). Getestet ist 16:9 mit 5 s, 9:16 und 8 bis 10 s nicht.
11. Aufwand: groß (Image, Volume, Vorlage, Prompt-Bauer, erster echter Lauf des Studios).

### 5.2 Die 11 Workflows in empfohlener Reihenfolge

| Nr | Workflow | Macht | Eingaben | Ausgabe | Nutzen für Jonas | Aufwand |
|---|---|---|---|---|---|---|
| 1 | H3R-VIDEO | Shot mit Ton | STYLE, WORLD, THIS SHOT; bis 4 Referenzbilder (Sheet + Porträtpaar je Figur); optional Clay- oder Spiel-Video, Voice Line, Audio-Referenz, Start/End Frame | MP4 mit Ton, PNG mit Workflow | Clay-Fahrt wird zum echten Shot | groß (Durchstich) |
| 2 | H3R-POST | Film- oder Phone-Look, CPU | fertiger Clip | MP4 | Grain und Glow nach dem Render | klein |
| 3 | H3R-UPSCALE | 2× Neuzeichnen | Clip, derselbe Prompt, dieselben Referenzen | MP4 2688×1536 | finale Auflösung für den Film | klein bis mittel |
| 4 | H3R-IMAGE | Einzelbild | Anweisung, STYLE, WORLD, bis 4 Referenzen | PNG 2016×1152 | Startbild-Schritt im Studio | mittel |
| 5 | H3R-CHARACTER-CREATOR | Figuren-Paket | Identitätsfoto oder Beschreibung; optional 2. Gesicht, Outfit | Porträtpaar, 2×4 Sheet, Expression-Grid (5376×3072) | füllt die Figuren-Bibliothek | mittel (ComfyUI 0.45, +49 GB) |
| 6 | H3R-VOICE | Stimme und Zeilen | Stimmbeschreibung, optional Sample bis 4 s | FLAC | Dialog je Figur | klein |
| 7 | H3R-TURNAROUND | 360°-Umkreisung | Ganzkörperfoto auf Weiß | Video und 8er-Ansichtsblatt | Ansichten für Sheets (Gesicht hält beim Upscale nicht) | klein |
| 8 | H3R-UPSCALE-K6 | 2× mit Kandinsky | beliebiger Clip | MP4 | Alternative zu Nr. 3. Auf 32 GB ungetestet, kann an Speicher scheitern, rund 48 GB RAM | mittel (ComfyUI 0.45, +17 GB) |
| 9 | H3R-360 (beta) | Ort als Panorama | Foto oder Beschreibung des Orts | 2:1-Panorama, 4 Kameraansichten | gleicher Ort in allen Shots | mittel |
| 10 | H3R-CHARACTER-SHEET | älterer Sheet-Weg | Porträts, Referenzen | Porträtpaar, 6-Ansichten-Sheet | durch Nr. 5 ersetzt | nicht einplanen |
| 11 | H3R-UPSCALE-RTX4K | Upscale auf 3840×2160 | wie Nr. 3 | MP4 4K | nur bei 4K-Bedarf, extra NVIDIA-Pack | später |

Der gewünschte Pod-Button (1 Stunde, +30 min, Countdown) ist ein eigener Baustein im Studio (RunPod-API, `stopAt`). Er ist nicht Teil dieses Plans, sinnvoll nach dem Durchstich.

## 6. Lizenz-Lage

Quelle: `workflows/LICENSE_MiniMax-H3.txt` (Fassung 02.08.2026, deckt sich in §II und §IV mit HF MiniMaxAI/MiniMax-H3).

1. Die Community License gilt **nicht** in der EU (§I.5, §II). Ohne eigene Erlaubnis darf Jonas H3 und H3-Image weder nutzen noch Ergebnisse verwenden (§V.4, Exhibit A Nr. 1).
2. **Jonas selbst:** Formular https://platform.minimax.io/h3-license ausfüllen, vor dem ersten Download. Kein Agent füllt das aus. Im Formular Kundenjobs, gemietete GPU bei RunPod und eigene Schutzmaßnahmen ehrlich nennen (Annahme: sinnvolle Angaben, das Formular selbst ließ sich nicht laden).
3. Dauer: MiniMax nennt keine Frist. Zwei Erfahrungsberichte Dritter nennen unter 10 Minuten (companionlink.com) und rund 3 Tage (askaillex.com).
4. Kundenjobs: In der Community License ist gewerbliche Nutzung bis 20 Mio. $ Jahresumsatz ohne Zusatzfreigabe erlaubt (§IV.1). Ob die EU-Erlaubnis das genauso enthält, steht erst in der Zusage. **Offen: Zusage lesen und ablegen.**
5. Zweiter Weg: Comfy verkauft als Reseller gewerbliche MiniMax-Lizenzen für lokale Läufe, auch für Kundenarbeit, Preis auf Anfrage (support.comfy.org, Artikel „MiniMax commercial licensing“, Stand 01.09.2026). Ob das für gemietete Pods gilt, sagt der Artikel nicht. Vor dem ersten Kundenjob klären.
6. Kennzeichnung: Veröffentlichtes klar als maschinell erzeugt kennzeichnen (Exhibit A Nr. 12). Kommerzielle Produkte oder Dienste zeigen „MiniMax H3“ in der Oberfläche (§IV.2). Annahme: betrifft ein nur intern genutztes Studio nicht.
7. Weitere Grenzen: keine Outputs zum Trainieren anderer Modelle, also auch nicht für eigene Flux- oder LTX-LoRAs (§V.3). Keine Personen ohne Einwilligung darstellen, kein Militär, keine Täuschung (Exhibit A). Wer anderen Zugang gibt, muss Schutzmaßnahmen und Meldeweg haben (§V.5). Recht Hongkong (§IX), Freistellungspflicht gegenüber MiniMax (§VI.3).

Andere Modelle (nach `MODELS.md`, Einzelkarten nicht alle selbst geprüft):

1. Qwen3-TTS: Apache 2.0.
2. Kandinsky 6 VSR: MIT.
3. Realism People LoRA: MiniMax H3 Community License, also dieselbe EU-Frage.
4. Turbo v4 LoRA: Karte sagt Apache 2.0, die Basis bleibt H3.
5. Orbit-LoRA und ControlNet Union: MiniMax H3 Community License.
6. ERP-LoRA: als H3-Ableitung unter der H3-Lizenz.
7. Amateur Hour: gewerblich nur für Bilder, mit Namensnennung. SILVER: keine Lizenz angegeben. DMAD: H3-Lizenz.

## 7. Nicht übernommen

1. Lokaler Agent (Hermes, Qwen4, Ollama, rund 47 GB): Steuerung machen Claude und SAL.
2. MCP-Server und `install_studio.py`: auf Windows und 127.0.0.1 ausgelegt.
3. Qwen3-TTS, Whisper, WavLM, AuraFace, YuNet, Pose-Modelle: nur für die Prüfungen und Stimmen des Agenten.
4. Blender-3D-Layout des Repos: das Blocking-Studio macht das.
5. Beispiel-Cast (Lena, Grace, Taro): nur für Lernzwecke, nicht gewerblich (`examples/LICENSE.txt`). Nicht ins eigene Repo kopieren.
6. Als Wissen nützlich (aus `skills/mumpitz-studio/SKILL.md`, ins Studio einbaubar): nur positive Prompts; eine Einstellung pro Shot; Gesichter und Dialog halbnah oder näher; Dialogzeilen bis etwa 13 Wörter; Achsenregel; Grain und Look erst in POST.

## 8. Risiken und offene Punkte

1. Lizenz-Zusage fehlt, Inhalt unbekannt.
2. Kein Lauf geprüft. Weder Workflows auf Linux/RunPod noch das Studio gegen ein echtes ComfyUI.
3. RAM des Pods: Repo empfiehlt 64 GB, Minimum 32 GB. Vor allem Bild-Modelle und K6 sind RAM-hungrig. Beim Anlegen prüfen.
4. Ladezeit von 43 GB aus der Global Volume (Objektspeicher) unbekannt.
5. Image nutzt PyTorch cu128 und warnt „cu130 oder höher“. Das Repo ist mit cu130 installiert. Annahme: läuft, eventuell langsamer.
6. Image-Build vom 23.12. ist laut KATALOG.md ungetestet (Volume-Einbindung).
7. Repo ist fünf Tage alt (Version 1, Agent beta). Commits pinnen.
8. KATALOG.md sagt zu minimax heute „kein Pod, läuft über die MiniMax API“. Beim Einbau ersetzen.

## 9. Entwurf KATALOG.md-Eintrag

```
### minimax (`profiles/minimax.txt`)

MiniMax H3 (Video mit Ton), Workflows aus mickmumpitz-studio (Commit 6868e4f, MIT).
Lizenz: in der EU nur mit eigener Erlaubnis von MiniMax. Stand: beantragt am ____, erteilt am ____, Ablage ____.
GPU: RTX 5090 32 GB Secure, EU-RO-1, 1,39 $/h. Container-Disk 60 GB (Annahme). RAM mindestens 64 GB empfohlen.
Custom Nodes: KJNodes 3f20054, Mickmumpitz-Nodes 46d5f1d (ohne ultralytics), MMH3-UltimateUpscale 6db8fa5, rgthree.
Auf der Global Volume (47,75 GB):
| Ordner | Datei |
|---|---|
| diffusion_models | minimax_h3_ref2va_pruned_int8_convrot.safetensors |
| text_encoders | qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors |
| vae | minimax_h3_video_vae_fp16, minimax_h3_audio_vae_fp32 |
| loras | h3-realism-people-t2v-i2v-r2v, minimax_h3_turbo_v4_step600_ema_pruned_comfyui |
| model_patches | minimax_h3_fun_controlnet_union_2.0_pruned_int8_convrot.safetensors |
Workflows: workflows/minimax/ (H3R-VIDEO, H3R-UPSCALE, H3R-POST; Pfade auf / geändert, ohne Amateur Hour, SILVER, DMAD)
Status: gebaut ____, erster Lauf ____.
```
