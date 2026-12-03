#!/bin/sh
# Verwijdert de ringcam-app en zet de videonode-plugin terug.
# De GStreamer/QtMultimedia-pakketten blijven staan; vergelijk met /mnt/data/pkgs-voor-ringcam.txt
# als je die ook wilt verwijderen.
rm -rf /qmf/qml/apps/ringcam
if [ -f /mnt/data/videonode-backup/libimx6vivantevideonode.so ]; then
    mv /mnt/data/videonode-backup/libimx6vivantevideonode.so /usr/lib/plugins/video/videonode/
fi
echo "Verwijderd. Token en config staan nog in /mnt/data/ringcam-token en /mnt/data/ringcam-config.json."
killall qt-gui
