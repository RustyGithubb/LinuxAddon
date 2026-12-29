// Écran de chargement Entraille (ksplashqml) : écran noir d'où le fond d'écran apparaît à mesure que KDE se charge ;
// complet à la dernière étape visible, il se confond avec le bureau qui prend sa place.
import QtQuick
import org.kde.plasma.plasma5support as P5Support

Rectangle {
    id: root
    color: "black"

    // Étape de KDE, donnée par ksplashqml : 1 (noir) à 5 (fond complet) ; la 6e ferme l'écran.
    property int stage
    readonly property real avancement: Math.max(0, Math.min(1, (stage - 1) / 4))

    // Fond d'écran du bureau principal (Plasma n'est pas encore là : lu dans sa configuration).
    property string fond: ""
    P5Support.DataSource {
        engine: "executable"
        onNewData: (source, data) => {
            root.fond = String(data["stdout"] || "").trim();
            disconnectSource(source);
        }
        Component.onCompleted: connectSource("bash '" + String(Qt.resolvedUrl("fond-ecran.sh")).replace("file://", "") + "' 0")
    }

    Image {
        id: image
        anchors.fill: parent
        source: root.fond !== "" ? "file://" + root.fond.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.width: root.width * Screen.devicePixelRatio
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // Linéaire : les étapes arrivent par à-coups, chacune est rejointe à vitesse constante.
        opacity: status === Image.Ready ? root.avancement : 0
        Behavior on opacity { NumberAnimation { duration: @@duree_fondu@@ * 3; easing.type: Easing.Linear } }
    }
}
