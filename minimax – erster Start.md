# minimax – erster Start

Version 1.0 · 2026-12-27

Stand: Dateien liegen im Repo. Nichts gebaut, nichts geladen, kein Pod gestartet.

## Reihenfolge

1. **Lizenz.** MiniMax-Erlaubnis für die EU beantragen (https://platform.minimax.io/h3-license), Zusage abwarten und ablegen, Datum in `KATALOG.md` eintragen. Vorher keinen Download.
2. **Templates comfy-bild und comfy-ltx auf einen festen Image-Tag stellen.** Ein Push baut auch `latest` neu.
3. **Build-Job einsetzen** (auf dem Mac, im Repo): `git apply minimax-build.patch`. `.github/workflows/build.yml` ist für Claudes Werkzeuge gesperrt, deshalb liegt die Änderung als Patch bei.
4. **Commit und Push auf `main`** (auf dem Mac). Die GitHub Action hat zwei Jobs: `image` (wie bisher) und danach `minimax`. Prüfen, dass beide grün sind, und den Tag `minimax-JJJJ-MM-TT-<sha7>` notieren.
5. **Template `comfy-minimax` anlegen:** Image `ghcr.io/jonas-greulich/runpod-comfy:minimax-…`, Env `PROFILE=minimax` und `HF_TOKEN={{ RUNPOD_SECRET_hf_token }}`, Container-Disk 60 GB (Annahme), Ports wie bei comfy-ltx. Die Template-ID in `pods/minimax.vorschlag.json` statt `TEMPLATE-ID-FEHLT` eintragen.
6. **Pod anlegen** (Preis nennen, Go abwarten): `pods/minimax.vorschlag.json`, RTX 5090, EU-RO-1, 1,39 $/h, mit `stopAt`. Beim Anlegen auf den RAM achten: mindestens 64 GB empfohlen. Nur dieser eine Pod darf an der Volume hängen.
7. **Volume befüllen, Stufe Clay-Fahrt** (47,75 GB), im Pod:
   ```
   bash /opt/scripts/minimax_volume.sh clay --pruefen
   H3_LIZENZ=erteilt nohup bash /opt/scripts/minimax_volume.sh clay > /tmp/minimax_volume.log 2>&1 &
   tail -f /tmp/minimax_volume.log
   ```
   Fertig ist es bei `[minimax] fertig`. Bricht es ab, erneut starten: Vorhandenes wird übersprungen.
8. **ComfyUI öffnen** (`comfy-open` oder die Proxy-URL), Taste `r` drücken, damit die Loader die neuen Dateien sehen.
9. **Erster Workflow: „01 Video - Shot mit Ton (H3R-VIDEO)“.**
   1. RESOLUTION: 16:9, „1.0x native (trained)“ = 1344×768. Length 5 s. TURBO MODE aus (20 Schritte). UPSCALE aus. SILVER + DMAD aus.
   2. Unter SWITCHES „VIDEO REFERENCE?“ einschalten, VIDEO REFERENCE MODE auf **„Exact layout (ControlNet)“**.
   3. In REF VIDEO die Clay-Fahrt laden. Sie muss mindestens so lang sein wie der Shot (bei 5 s etwa 5,2 s rendern, Annahme).
   4. In REF IMAGE 1 und 2 Character Sheet und Porträtpaar der Figur laden. Dort steht nur der Platzhalter `example.png`. Unbenutzte Bilder mit Strg+B umgehen.
   5. STYLE, WORLD und THIS SHOT ausfüllen, nur positive Formulierungen. Der Vorgabetext beschreibt noch die Figur aus dem Original.
10. **Nach dem Lauf:** Ergebnis kommt über comfy-pull, Pod terminieren.

## Noch ungetestet

1. Image-Build beider Jobs, auch `Dockerfile.minimax` (ComfyUI von v0.39.1 auf v0.45.2).
2. Alle 11 Workflows auf Linux und RunPod. Sie wurden als Dateien geprüft, nie in ComfyUI geöffnet.
3. VIDEO lief im Studio mit ComfyUI 0.37.0. Mit 0.45.2 ist es hier ungeprüft (Annahme: läuft).
4. `minimax_volume.sh` gegen die echte Volume und gegen Hugging Face. Geprüft nur mit Attrappen. Die Download-Links konnte ich von hier nicht aufrufen.
5. Ladezeit für 48 GB und ob ComfyUI die Dateien aus dem Objektspeicher zügig liest.
6. PyTorch cu128 im Image, das Studio nutzt cu130 (Annahme: läuft, eventuell langsamer).
7. Freier Platz auf der Global Volume. Vor dem Befüllen in der RunPod-Console nachsehen.
8. Start Frame zusammen mit Exact layout.
9. `11 Upscale 4K - RTX`: NVIDIA-Node-Pack steht seit 27.12.2026 in der Liste, Build und Lauf ungeprüft (Treiber im Pod ab 570.190).
10. VFX-Schiene: neue Node-Packs (Easy-Use, controlnet_aux, NVIDIA RTX) und deren Python-Pakete im Image-Build, Stufe `vfx`, alle sechs Workflows, der Pfad für den Latent-Upscaler.

## VFX-Schiene (H3-VFX)

Stand: vorbereitet, ungetestet. Zweck: eigenes Material per Prompt verändern. Voraussetzung: Schritte 1 bis 6 oben.

1. Im Pod prüfen, dann laden (51,30 GB, vorhandene Dateien werden übersprungen):
   ```
   bash /opt/scripts/minimax_volume.sh vfx --pruefen
   H3_LIZENZ=erteilt nohup bash /opt/scripts/minimax_volume.sh vfx > /tmp/minimax_volume.log 2>&1 &
   ```
2. Auf dem Mac: `bash ~/PROJEKTE/runpod/runpod-comfy/mac/minimax-privat-hochladen <POD-ID>`.
3. In ComfyUI Taste `r`, „30 VFX - Grundfassung“ öffnen. Die roten Gruppen mit „?“ sind aus und werden unter SWITCHES eingeschaltet.
4. Clip in PLATE laden (vorher steht dort `LOAD YOUR PLATE HERE`), PROMPT-Vorlage ausfüllen.
5. Modi laut Autor:
   - **3D-Layout aus Blender:** CONTROLNET VIDEO? an (Depth-Video), FIRST KEYFRAME und LAST KEYFRAME, Referenzen. 80 / 60.
   - **Neue Figur über Pose-Video:** Pose mit „31 … PREPROCESS“ erzeugen, als CONTROLNET VIDEO laden, Figur als REF IMAGE 1. 100 / 100.
   - **Kanten aus der Plate:** CONTROL = Edges. 30 / 25.
   - **Startbild:** FIRST KEYFRAME an, CONTROL Off.
6. Ergebnis unter `output/H3-VFX/<NAME>/`.
7. Danach „33 Advanced“ (Upscale, vom Autor so nicht testgelaufen), „34 Person entfernen“ (höchstens 81 Frames), „35 Comp“.

## Performance Capture 2.2

Stand: vorbereitet, ungetestet. Zweck: Jonas spielt selbst, die Figur ersetzt ihn im maskierten Bereich, Kamera und Raum bleiben. Voraussetzung: Schritte 1 bis 6 oben (Lizenz, Build, Template, Pod).

1. Pod mit mindestens 32 GB RAM, für 15 s mit Upscale 64 GB.
2. Im Pod prüfen, dann laden (51,55 GB, vorhandene Dateien werden übersprungen):
   ```
   bash /opt/scripts/minimax_volume.sh perfcap --pruefen
   H3_LIZENZ=erteilt nohup bash /opt/scripts/minimax_volume.sh perfcap > /tmp/minimax_volume.log 2>&1 &
   ```
   Krea 2 fürs Character Sheet nur bei Bedarf, vorher Lizenz im `KATALOG.md` lesen: `bash /opt/scripts/minimax_volume.sh krea2` (18,64 GB).
3. Auf dem Mac: `bash ~/PROJEKTE/runpod/runpod-comfy/mac/minimax-privat-hochladen <POD-ID>`.
4. In ComfyUI Taste `r`, dann **zuerst** „20 Performance Capture - Simple“.
5. BODY CLIP (Querformat, mit Ton, bis 15 s) und CREATURE SHEET laden, Suchwörter für SAM und Prompt eintragen. Die eingetragenen Dateinamen sind Beispiele des Autors und fehlen auf dem Pod.
6. PREVIEW der Maske ansehen. Ergebnis unter `output/PerfCap/`.
7. Wenn Simple läuft: „21 Performance Capture - Advanced“ (Upscale und Masken für After Effects).

Ungetestet: Image-Build, alle drei Workflows auf Linux, Upload-Skript, Download-Stufen, DWPose-Download, „comfy kitchen attention“ mit cu128 (sonst fällt ComfyUI auf PyTorch-Attention zurück).
