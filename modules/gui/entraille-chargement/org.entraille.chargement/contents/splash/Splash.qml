// Écran de chargement Entraille (ksplashqml) : écran noir d'où le fond d'écran apparaît à vitesse constante ; il se confond
// ensuite avec le bureau, dans lequel KWin le fond (effet « login »).
import QtQuick
import org.kde.plasma.plasma5support as P5Support

Rectangle {
    id: root
    color: "black"

    // Étape de KDE, écrite par ksplashqml. Non suivie : tout le chargement dure environ une seconde, les étapes arrivent
    // groupées et le fondu, relancé à chacune, n'avait pas le temps de finir.
    property int stage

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
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: @@duree_fondu@@ * 3; easing.type: Easing.Linear } }
    }
}
