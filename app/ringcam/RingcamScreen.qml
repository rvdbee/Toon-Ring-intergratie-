import QtQuick 2.1
import QtMultimedia 5.8
import qb.components 1.0
Screen {
    id: ringcamScreen
    screenTitle: app.title
    property int retries: 0
    property bool active: false
    // Belangrijk voor de accu van de deurbel: bij sluiten de verbinding echt afbreken (source leeg),
    // anders blijft go2rtc/ring-mqtt het livebeeld openhouden en steeds herstarten.
    function stopStream() { retryTimer.stop(); player.stop(); player.source = ""; }
    onShown: { active = true; app.openedByDing = false; closeTimer.interval = app.closeAfterMs; closeTimer.restart(); retries = 0; status.text = "Verbinden..."; player.source = app.streamUrl; player.play(); }
    onHidden: { active = false; closeTimer.stop(); stopStream(); }
    Rectangle { x: 0; y: 0; width: 1024; height: 520; color: "black" }
    // Vaste maten: anchors.fill geeft in een qb Screen een grootte van 0.
    VideoOutput { x: 0; y: 0; width: 1024; height: 520; source: player; fillMode: VideoOutput.PreserveAspectCrop }
    Image { id: logo; x: 16; y: 16; width: 56; height: 56; source: "logo.png"; smooth: true; opacity: 0.9; visible: logo.status === Image.Ready && player.playbackState === MediaPlayer.PlayingState }
    MediaPlayer {
        id: player
        autoPlay: false
        onPlaying: status.text = "Speelt"
        onStatusChanged: status.text = "Status: " + status_naam(player.status)
        // De deurbel moet bij aanbellen eerst wakker worden (5-10 s), dus de eerste pogingen mislukken vaak.
        onError: { if (!active) { stopStream(); return; } status.text = "Fout " + (retries + 1) + ": " + errorString; if (retries < 15) { retries++; retryTimer.start(); } }
    }
    function status_naam(s) { return ["?","Geen media","Laden","Geladen","Wachten","Bufferen","Gebufferd","Einde","Ongeldig"][s] || s; }
    Timer { id: closeTimer; interval: 60000; onTriggered: { active = false; stopStream(); hide(); } }
    Timer { id: retryTimer; interval: 1000; onTriggered: { if (active) { player.stop(); player.play(); } } }
    // Bewaker: als het scherm dicht is mag de speler nooit meer draaien.
    Timer { id: watchdog; interval: 5000; running: true; repeat: true; onTriggered: { if (!active && (player.playbackState !== MediaPlayer.StoppedState || player.source != "")) stopStream(); } }
    Text { id: status; x: 10; y: 480; width: 1004; color: "yellow"; font.pixelSize: 20; wrapMode: Text.WordWrap; visible: player.playbackState !== MediaPlayer.PlayingState }
}
