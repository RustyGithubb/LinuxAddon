// Position dans le morceau : curseur, temps écoulé, durée. Position demandée au lecteur une fois par seconde,
// seulement page ouverte et lecture en cours.
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: ligne
    property var lecteur: null
    property bool ouvert: false
    property bool enCours: false
    readonly property alias appuye: curseur.appuye
    readonly property real duree: lecteur && lecteur.length > 0 ? lecteur.length : 0      // µs
    spacing: 10

    function temps(us) {
        const s = Math.floor(us / 1000000);
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
        const deux = n => (n < 10 ? "0" : "") + n;
        return (h > 0 ? h + ":" + deux(m) : m) + ":" + deux(s % 60);
    }
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: ligne.ouvert && ligne.duree > 0 && ligne.enCours
        onTriggered: ligne.lecteur.updatePosition()
    }
    onOuvertChanged: if (ouvert && duree > 0) lecteur.updatePosition()

    Texte {
        Layout.preferredWidth: 42
        text: ligne.duree > 0 ? ligne.temps(ligne.lecteur.position) : ""
        color: Style.texteDoux
        font.pixelSize: Style.legende
    }
    Curseur {
        id: curseur
        Layout.fillWidth: true
        enabled: ligne.lecteur !== null && ligne.lecteur.canSeek
        valeur: ligne.duree > 0 ? ligne.lecteur.position / ligne.duree : 0
        plein: Style.texte
        onDeplace: v => ligne.lecteur.position = Math.round(v * ligne.duree)
    }
    Texte {
        Layout.preferredWidth: 42
        horizontalAlignment: Text.AlignRight
        text: ligne.duree > 0 ? ligne.temps(ligne.duree) : ""
        color: Style.texteDoux
        font.pixelSize: Style.legende
    }
}
