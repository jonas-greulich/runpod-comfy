# Änderungen 23.12.2026

Alles ist uncommittet. Kein Push, kein Build, kein Pod, kein Template geändert. Sicherung der alten Dateien: `~/PROJEKTE/runpod/_sicherung_2026-12-23/`.

Schon vorher uncommittet (vom 04.12.): `mac/comfy-pull` auf RunPod-API v2. Das geht beim Commit mit.

## Bestandsaufnahme (Stand vorher)

| Datei | Abweichung |
|---|---|
| `KATALOG.md` | bild auf RTX 4090 0,74 $/h, ltx auf RTX PRO 6000; keine Volume, kein Rechenzentrum, kein Upscale-Fehler |
| `profiles/ltx.txt` | GPU-Empfehlung RTX PRO 6000; Modell LTX-2.5, auf der Volume liegt LTX 2.3 |
| `profiles/bild.txt` | keine GPU-Angabe; Modelle nicht auf der Volume (Stand 20.11.) |
| `scripts/start.sh` | Volume unbekannt, lädt alles bei jedem Start |
| `extra_model_paths.yaml` | fehlte |
| `README.md` | keine Volume, kein fester Tag |
| `.github/workflows/build.yml` | SHA-Tag vorhanden, Templates nutzen `latest` |
| `workflows/bild/comic_panels_11.json` | Upscale noch vor Save Image (nicht geändert) |

## Geänderte und neue Dateien: was testen, was kostet es

| Datei | Änderung | Test | Kosten |
|---|---|---|---|
| `scripts/start.sh` | bindet Volume ein, warnt ohne Volume, optionale Basic Auth | Test-Pod: Log, Modell-Listen in ComfyUI. Lokal mit Attrappen geprüft | Test-Pod |
| `scripts/extra_model_paths.yaml` (neu) | Volume-Ordner für ComfyUI | Test-Pod: Wan und Flux in den Loadern sichtbar | Test-Pod |
| `scripts/nginx-comfy.conf` (neu) | Passwort-Proxy auf 8188 | Test-Pod mit `COMFY_AUTH`: Login, Fortschrittsanzeige (WebSocket), Upload. Mit nginx 1.24 und Attrappe geprüft (401/200) | im selben Pod |
| `Dockerfile` | installiert nginx-light in eigenem Schritt | Image-Build läuft durch (nicht gebaut) | GitHub Actions (Annahme: im Freikontingent) |
| `.github/workflows/build.yml` | zusätzlicher Tag `JJJJ-MM-TT-<sha7>` | Tag nach dem Build in der Registry | wie oben |
| `mac/comfy-open` (neu) | Pod finden, warten, Browser öffnen | einmal bei laufendem Pod. `bash -n` und Attrappen ok, nicht auf dem Mac | nur der Pod |
| `mac/comfy-pull` | sichert Workflows, kann Basic Auth | Dienst neu starten, Workflow im Pod speichern, `_workflows/` ansehen. Mit Attrappe geprüft | nur der Pod |
| `mac/install.sh` | verlinkt comfy-open | einmal ausführen | nichts |
| `pods/bild.json`, `pods/ltx.vorschlag.json` (neu) | Body für create-pod | beim nächsten Anlegen | nur der Pod |
| `profiles/bild.txt`, `profiles/ltx.txt` | nur Kommentare zur GPU | nichts | |
| `KATALOG.md`, `README.md` | Stand 23.12. | lesen | |

Achtung: Der Hintergrunddienst führt `mac/comfy-pull` direkt aus dem Repo aus. Die neue Fassung gilt schon beim nächsten Neustart des Dienstes (Login, Reboot), auch ohne Commit. Neuinstallation ist nicht nötig. Sofort: `launchctl kickstart -k gui/$(id -u)/de.mogamotion.comfy-pull`, danach `tail -f ~/Library/Logs/comfy-pull.log`.

## Freigaben, in dieser Reihenfolge

1. **Diff ansehen** (nichts, kostenlos).
2. **Templates comfy-bild und comfy-ltx vor dem Push pinnen** auf `ghcr.io/jonas-greulich/runpod-comfy:dca761b72407fd241a90a9a1d9f46288b12e5f53` (Template-Änderung, kostenlos; vorher prüfen, dass der Tag in der Registry liegt). So bleibt der Betrieb unberührt.
3. **Commit und Push** auf `main` (auf dem Mac, nicht aus Claudes Shell). Das löst den **Image-Build** aus.
4. **Test-Pod bild**, mit `image` = neuer Datums-Tag im Aufruf, also ohne Template-Änderung: `pods/bild.json`, Auto-Stop 1 h. RTX 5090 1,39 $/h, 20 bis 30 Minuten, etwa 0,50 bis 0,70 $. Prüfen: Log meldet Volume, `ls -R /workspace-global/models`, ein Bild, Workflow speichern, comfy-open.
5. **Template auf den neuen Tag** stellen (Template-Änderung, kostenlos).
6. **Basic Auth** (optional): Secret anlegen, Test mit `env.COMFY_AUTH` im Aufruf, zusammen mit Schritt 4 möglich. Siehe KATALOG.md.
7. **Test-Pod ltx** (optional): `pods/ltx.vorschlag.json`, 30 bis 60 Minuten, etwa 0,70 bis 1,40 $.

Rückweg: Template wieder auf den alten SHA-Tag.
