// Vignette d'un fichier : image ou icône, à glisser vers une application (text/uri-list). Clic = ouvrir.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: vignette
    property string fichier: ""          // URL
    property string nom: ""              // vide : pas de texte
    property bool avecRetrait: true
    readonly property bool glisse: tirer.active
    readonly property bool estImage: /\.(png|jpe?g|webp|gif|bmp|svg|avif)$/i.test(fichier)
    signal retirer()
    signal ouvrir()

    Drag.active: tirer.active
    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction
    Drag.mimeData: { "text/uri-list": fichier + "\r\n" }

    Rectangle {
        id: cadre
        width: parent.width
        height: parent.height - (vignette.nom !== "" ? 20 : 0)
        radius: Style.rayonBouton
        color: survol.hovered ? Style.tuileSurvol : Style.tuile
        clip: true
        Image {
            id: image
            anchors.fill: parent
            anchors.margins: 3
            visible: status === Image.Ready
            source: vignette.estImage ? vignette.fichier : ""
            // Décodée à la taille affichée : une capture 4K ne coûte pas sa taille réelle en mémoire.
            sourceSize: Qt.size(256, 256)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            visible: !image.visible
            width: Math.min(parent.width, parent.height) * 0.5
            height: width
            source: vignette.estImage ? "image-x-generic" : /\/$/.test(vignette.fichier) ? "folder" : "text-x-generic"
        }
    }
    Texte {
        visible: vignette.nom !== ""
        anchors.bottom: parent.bottom
        width: parent.width
        text: vignette.nom
        color: Style.texteDoux
        font.pixelSize: Style.legende
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
    }
    HoverHandler {
        id: survol
        cursorShape: Qt.OpenHandCursor
    }
    DragHandler {
        id: tirer
        target: null
    }
    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: vignette.ouvrir()
    }
    Rectangle {
        visible: vignette.avecRetrait && survol.hovered
        anchors.right: cadre.right
        anchors.top: cadre.top
        anchors.margins: 4
        width: 20
        height: 20
        radius: 10
        color: Style.encre
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 12
            height: 12
            source: "window-close-symbolic"
            isMask: true
            color: Style.blanc
        }
        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: vignette.retirer()
        }
    }
}
