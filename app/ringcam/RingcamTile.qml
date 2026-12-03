import QtQuick 2.1
import qb.components 1.0
Tile {
    id: ringcamTile
    onClicked: stage.openFullscreen(app.screenUrl)
    Column {
        anchors.centerIn: parent
        spacing: 6
        // Optioneel: zet zelf een logo.png (96x96) in de app-map.
        Image { id: logo; anchors.horizontalCenter: parent.horizontalCenter; source: "logo.png"; width: 96; height: 96; smooth: true; visible: logo.status === Image.Ready }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: logo.visible ? app.title : app.title + "\ncamera"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: logo.visible ? 20 : 22; color: "#333333" }
    }
}
