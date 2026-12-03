# gst-plugins-good 1.4.5 voor de Toon 2

Zelfgebouwd met Yocto fido (`MACHINE = "imx6sxsabresd"`, arch `cortexa9hf-vfp-neon`), omdat deze
niet op de gangbare Toon-feeds staan: rtsp, rtp, rtpmanager, udp, jpeg, multipart, isomp4.

Op de Toon: kopieer deze map bijv. naar `/mnt/data/gst-extra` en voer `sh scripts/install.sh /mnt/data/gst-extra` uit.

Licentie: LGPL-2.1. Broncode: GStreamer gst-plugins-good 1.4.5
(https://gstreamer.freedesktop.org/src/gst-plugins-good/) met de Yocto fido-recipe.
