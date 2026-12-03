#!/bin/sh
# Installeert de ringcam-app op een geroote Toon 2.
# Gebruik: kopieer deze repo (of de map app/ en scripts/) naar de Toon en voer uit als root:
#   sh scripts/install.sh [map-met-gst-plugins-good-ipks]
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
IPKDIR="$1"

echo "== Pakketlijst bewaren voor rollback: /mnt/data/pkgs-voor-ringcam.txt"
[ -f /mnt/data/pkgs-voor-ringcam.txt ] || opkg list-installed > /mnt/data/pkgs-voor-ringcam.txt

echo "== Pakketten installeren"
opkg update
PKGS="gstreamer1.0 gstreamer1.0-plugins-base-app gstreamer1.0-plugins-base-playback gstreamer1.0-plugins-base-typefindfunctions gstreamer1.0-plugins-base-videoconvert gstreamer1.0-plugins-base-videoscale qtmultimedia qtmultimedia-plugins qtmultimedia-qmlplugins"
if [ -n "$IPKDIR" ]; then
    opkg install "$IPKDIR"/gstreamer1.0-plugins-good-*.ipk $PKGS
else
    opkg install $PKGS
fi

echo "== GStreamer controleren"
gst-inspect-1.0 rtspsrc >/dev/null && gst-inspect-1.0 jpegdec >/dev/null && gst-inspect-1.0 playbin >/dev/null && echo GST-OK

echo "== Vivante videonode-plugin uitschakelen (anders zwart beeld)"
VN=/usr/lib/plugins/video/videonode/libimx6vivantevideonode.so
if [ -f "$VN" ]; then mkdir -p /mnt/data/videonode-backup && mv "$VN" /mnt/data/videonode-backup/; fi

echo "== App plaatsen"
rm -rf /qmf/qml/apps/ringcam
cp -r "$HERE/app/ringcam" /qmf/qml/apps/
[ -f /mnt/data/ringcam-config.json ] || cp "$HERE/app/ringcam-config.example.json" /mnt/data/ringcam-config.json

if [ ! -s /mnt/data/ringcam-token ]; then
    echo
    echo "LET OP: zet nog je Home Assistant long-lived token neer:"
    echo "  echo 'JOUW_TOKEN' > /mnt/data/ringcam-token && chmod 600 /mnt/data/ringcam-token"
fi
echo "Pas /mnt/data/ringcam-config.json aan (HA-adres, stream) en herstart de interface: killall qt-gui"
