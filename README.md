# Ring-deurbel live op de Toon 2

Een losse app voor een **geroote Toon 2** die live video van een Ring-deurbel toont.
Als er wordt aangebeld, opent de Toon automatisch een scherm met live beeld van de voordeur.
Na 60 seconden sluit het vanzelf. Via de tegel kun je ook zelf kijken.

De standaard Toon-software wordt niet aangepast: de app staat in een eigen map (`/qmf/qml/apps/ringcam`)
en is met één commando weer te verwijderen.

*English summary: a standalone QML app for a rooted Toon 2 that shows live Ring doorbell video,
opening automatically on a ding. Home Assistant (ring-mqtt + go2rtc) converts the Ring stream into
MJPEG at the Toon's screen size; the Toon plays it with QtMultimedia/GStreamer.*

## Hoe het werkt

```
Ring-deurbel ──► ring-mqtt (HA, RTSP :8554) ──► go2rtc (HA, MJPEG 1024x520, RTSP :8555) ──► Toon 2 (QtMultimedia + GStreamer)
                     │
                     └─ binary_sensor.voordeur_ding ◄── Toon vraagt elke seconde de HA REST-API
```

- **Home Assistant** met [ring-mqtt](https://github.com/tsightler/ring-mqtt) levert de Ring-stream via RTSP.
- **go2rtc** zet die om naar MJPEG in precies het formaat van het Toon-scherm (1024x520).
  De Toon 2 (i.MX6SX) heeft geen hardware-videodecoder; MJPEG decoderen kost ongeveer 50% CPU.
- **De Toon-app** kijkt elke seconde via de HA-API of `lastDing` van de deurbel is veranderd, en opent dan het scherm.

## Benodigd

### Toon 2

- Geroot, met SSH-toegang.
- Getest op: Qt 5.11.2, GStreamer 1.4.5, qt-gui van firmware 6.4.5 (feed `angelica-1.7.7`).
- Pakketten van de feed: `qtmultimedia`, `qtmultimedia-plugins`, `qtmultimedia-qmlplugins`,
  `gstreamer1.0`, `gstreamer1.0-plugins-base-*` (app, playback, typefindfunctions, videoconvert, videoscale) en
  bijbehorende libs (glib, orc, libgst*).
- **gst-plugins-good 1.4.5** staat niet op de gangbare Toon-feeds. Deze zijn zelf gebouwd met Yocto (zie onder):
  `rtsp`, `rtp`, `rtpmanager`, `udp`, `jpeg`, `multipart`, `isomp4`.
  De ipk's staan in de map [`packages/`](packages/).
  gst-libav is niet nodig voor de MJPEG-route.

### Home Assistant

- ring-mqtt (add-on) met je Ring-account gekoppeld.
- go2rtc (add-on), zie [`homeassistant/go2rtc.yaml.example`](homeassistant/go2rtc.yaml.example).
- Een **long-lived access token** (profiel → Beveiliging → Langdurige toegangstokens).

> **Accu-waarschuwing:** zet in ring-mqtt **Snapshot Mode uit** voor accu-camera's.
> Elke snapshot maakt een kort livebeeld en een accu-deurbel is dan binnen een dag leeg.
> Zie [`homeassistant/ring-mqtt.md`](homeassistant/ring-mqtt.md).

## Installatie

1. Zet go2rtc op HA op met de voorbeeldconfig en controleer met VLC of `rtsp://HA_IP:8555/voordeur_mjpeg` beeld geeft.
2. Kopieer deze repository naar de Toon (bijv. naar `/mnt/data/toon-ring`).
3. Op de Toon, als root:
   ```
   sh /mnt/data/toon-ring/scripts/install.sh /mnt/data/toon-ring/packages
   ```
   Het script bewaart eerst een pakketlijst voor rollback, installeert de pakketten, schakelt de Vivante-videonode-plugin uit
   en zet de app op zijn plek.
4. Zet je HA-token op de Toon (komt **niet** in de app of in deze repo):
   ```
   echo 'JOUW_TOKEN' > /mnt/data/ringcam-token && chmod 600 /mnt/data/ringcam-token
   ```
5. Pas `/mnt/data/ringcam-config.json` aan (voorbeeld: [`app/ringcam-config.example.json`](app/ringcam-config.example.json)):
   ```json
   {
     "title": "Voordeur",
     "haUrl": "http://HA_IP:8123",
     "streamUrl": "rtsp://HA_IP:8555/voordeur_mjpeg",
     "dingEntity": "binary_sensor.voordeur_ding",
     "closeAfterSeconds": 60
   }
   ```
   Heeft go2rtc een wachtwoord op RTSP, gebruik dan `rtsp://GEBRUIKER:WACHTWOORD@HA_IP:8555/voordeur_mjpeg`.
6. Herstart de interface: `killall qt-gui`, en voeg de tegel **Voordeur** toe via een leeg tegelvak.

Het logo (`logo.png`, 96x96) verschijnt in de tegel, in de tegelkeuze en linksboven tijdens de video. Je kunt het vervangen door een eigen plaatje.

### Verwijderen

```
sh /mnt/data/toon-ring/scripts/uninstall.sh
```

## Belangrijke bevindingen

- **Zwart beeld?** Verplaats `/usr/lib/plugins/video/videonode/libimx6vivantevideonode.so` (komt mee met qtmultimedia)
  naar `/mnt/data/videonode-backup/`. Met die plugin blijft het beeld zwart; zonder valt Qt terug op de EGL-videonode.
  `install.sh` doet dit al.
- **Stream echt stoppen bij sluiten.** Als de speler na het sluiten blijft draaien, houdt go2rtc het livebeeld open
  en start het steeds opnieuw (Ring kapt een livebeeld na ~30 min af). Dat trekt de accu leeg. De app zet daarom bij sluiten
  de bron leeg, probeert niet opnieuw als het scherm dicht is, en een bewaker controleert dat elke 5 seconden.
- **Alleen openen bij een echte ding.** De app opent alleen als de sensor `on` is, `lastDing` hoger is dan de vorige keer
  en maximaal 2 minuten oud. Anders zou een herstart van HA (sensor even `unavailable`) het scherm openen.
- **Vertraging.** Van aanbellen tot beeld duurt ongeveer 10 seconden. Het grootste deel is de accu-deurbel die wakker moet worden;
  de app probeert daarom tot 15 keer met 1 seconde tussenpauze.
- In QML heeft `anchors.fill` binnen een qb `Screen` een grootte van 0; daarom vaste maten (1024x520).
- Snel twee keer achter elkaar aanbellen kan de Ring zelf laten haperen (bel gaat niet over); dat ligt aan de Ring, niet aan deze app.

## gst-plugins-good zelf bouwen (Yocto fido)

De plugins zijn gebouwd met de recipes van GStreamer 1.4.5 uit Yocto **fido**:

- Ubuntu 14.04 (build-VM), `poky` + `meta-openembedded` branch `fido`, `meta-fsl-arm` branch `fido` (github.com/Freescale).
- `MACHINE = "imx6sxsabresd"`, `PREFERRED_PROVIDER_jpeg = "libjpeg-turbo"`, `CONNECTIVITY_CHECK_URIS = ""`.
- `bitbake gstreamer1.0-plugins-good` en de ipk's van de benodigde sub-pakketten uit `tmp/deploy/ipk/cortexa9hf-vfp-neon/` halen.

gst-plugins-good valt onder de LGPL-2.1. De broncode is die van GStreamer 1.4.5 met de Yocto fido-recipe.

## Bestanden

| Pad | Wat |
|---|---|
| `app/ringcam/RingcamApp.qml` | App: tegel/scherm registreren, config + token laden, elke seconde de ding-sensor opvragen |
| `app/ringcam/RingcamTile.qml` | Tegel |
| `app/ringcam/RingcamScreen.qml` | Videoscherm (MediaPlayer + VideoOutput), opnieuw proberen, sluiten na 60 s, bewaker |
| `app/ringcam-config.example.json` | Voorbeeldconfig voor `/mnt/data/ringcam-config.json` |
| `packages/` | Zelfgebouwde gst-plugins-good 1.4.5 ipk's (LGPL-2.1) |
| `homeassistant/` | go2rtc-voorbeeld en ring-mqtt-tips |
| `scripts/install.sh`, `scripts/uninstall.sh` | Installeren en verwijderen op de Toon |

## Licentie

De code valt onder de [MIT-licentie](LICENSE). De ipk's in `packages/` vallen onder de LGPL-2.1 (GStreamer). Het Ring-logo (`app/ringcam/logo.png`) valt daar niet onder: Ring en het Ring-logo zijn merken van Ring LLC.
Dit project is niet verbonden aan Ring, Eneco of Quby.
