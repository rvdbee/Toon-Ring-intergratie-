# ring-mqtt instellingen

## Snapshots UIT zetten (belangrijk voor de accu!)

Bij een deurbel of camera op accu moet je in ring-mqtt per camera **Snapshot Mode** op `Disabled` zetten
(of de Snapshot Interval heel hoog). Een accu-camera maakt voor elke snapshot een kort livebeeld
(zie je als "Livebeeld" in de Ring-app). Met een interval van 600 s was de accu binnen een dag leeg.
De Toon-app gebruikt geen snapshots.

## Entiteiten die de app gebruikt

- `binary_sensor.<camera>_ding` met attribuut `lastDing` (Unix-tijd). De Toon vraagt deze elke seconde op.
- De RTSP-stream van ring-mqtt (poort 8554), die go2rtc omzet naar MJPEG.

## Controleren of er niets blijft streamen

```
curl -s http://HA_IP:1984/api/streams
```
Als het scherm op de Toon dicht is, horen de `consumers` van `voordeur_mjpeg` leeg te zijn.
Op de Toon: `netstat -tn | grep 8555` hoort niets te tonen.
