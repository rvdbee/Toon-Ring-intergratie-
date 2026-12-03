import QtQuick 2.1
import qb.components 1.0
import qb.base 1.0
App {
    id: ringcamApp
    property url tileUrl: "RingcamTile.qml"
    property url screenUrl: "RingcamScreen.qml"
    property url thumbnailIcon: "qrc:/tsc/repo.png"

    // Standaardwaarden. Overschrijf ze in /mnt/data/ringcam-config.json (zie ringcam-config.example.json).
    property string title: "Voordeur"
    property string streamUrl: "rtsp://HA_IP:8555/voordeur_mjpeg"
    property string haUrl: "http://HA_IP:8123"
    property string dingEntity: "binary_sensor.voordeur_ding"
    property int closeAfterMs: 60000

    property string haToken: ""
    property real lastDingNum: 0
    property bool openedByDing: false

    function init() {
        registry.registerWidget("screen", screenUrl, this, "ringcamScreen");
        registry.registerWidget("tile", tileUrl, this, null, {thumbLabel: title, thumbIcon: thumbnailIcon, thumbCategory: "general", thumbWeight: 30, baseTileWeight: 10, thumbIconVAlignment: "center"});
        loadConfig();
        loadToken();
    }
    function loadConfig() {
        var x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || x.responseText === "") return;
            try {
                var c = JSON.parse(x.responseText);
                if (c.title) title = c.title;
                if (c.streamUrl) streamUrl = c.streamUrl;
                if (c.haUrl) haUrl = c.haUrl;
                if (c.dingEntity) dingEntity = c.dingEntity;
                if (c.closeAfterSeconds) closeAfterMs = c.closeAfterSeconds * 1000;
            } catch (e) { console.log("ringcam: ongeldige ringcam-config.json: " + e); }
        };
        x.open("GET", "file:///mnt/data/ringcam-config.json"); x.send();
    }
    function loadToken() {
        var x = new XMLHttpRequest();
        x.onreadystatechange = function() { if (x.readyState === XMLHttpRequest.DONE) haToken = x.responseText.trim(); };
        x.open("GET", "file:///mnt/data/ringcam-token"); x.send();
    }
    // Opent het scherm alleen bij een echte, verse ding: state "on", lastDing hoger dan vorige keer en < 2 min oud.
    // Zo opent hij niet als HA/ring-mqtt herstart en de sensor even "unavailable" is.
    function checkDing() {
        if (haToken === "") { loadToken(); return; }
        var x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || x.status !== 200) return;
            var s = JSON.parse(x.responseText); var d = Number(s.attributes ? s.attributes.lastDing : NaN); if (isNaN(d) || d <= 0) return;
            if (lastDingNum === 0) { lastDingNum = d; return; } if (d <= lastDingNum) return; lastDingNum = d;
            if (s.state === "on" && (Date.now() / 1000 - d) < 120) { openedByDing = true; stage.openFullscreen(screenUrl); }
        };
        x.open("GET", haUrl + "/api/states/" + dingEntity);
        x.setRequestHeader("Authorization", "Bearer " + haToken);
        x.send();
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: checkDing() }
}
