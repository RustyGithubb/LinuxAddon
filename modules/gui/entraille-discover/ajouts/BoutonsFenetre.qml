// Réduire, agrandir, fermer dans l'en-tête de l'appli : mêmes tailles, couleurs et symboles que entraille-decoration.
// Fichier à part, chargé par ApplicationWindow.qml : si le greffon ne se charge plus, l'appli garde sa barre de titre.
import QtQuick
import QtQuick.Shapes
import org.entraille.fenetre

Item {
    id: racine

    required property Window fenetre
    readonly property int taille: @@bouton_fenetre@@

    anchors.top: parent.top
    anchors.right: parent.right
    width: rangee.width + 36
    height: 46
    z: 1000

    Marque {
        fenetre: racine.fenetre
    }

    HoverHandler {
        id: survol
    }

    component Rond: Rectangle {
        id: rond

        required property color teinte
        default property alias symbole: dessin.data
        signal actionne

        width: racine.taille
        height: racine.taille
        radius: width / 2
        color: {
            const c = racine.fenetre.active || survol.hovered ? teinte : "@@bouton_inactif@@";
            return appui.pressed ? Qt.darker(c, 1.25) : c;
        }
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, @@bord_bouton_alpha@@)

        Item {   // dessin sur une base de 14
            id: dessin
            width: 14
            height: 14
            scale: racine.taille / 14
            transformOrigin: Item.TopLeft
            visible: survol.hovered
        }
        MouseArea {
            id: appui
            anchors.fill: parent
            anchors.margins: -@@ecart_boutons_fenetre@@ / 2
            onClicked: rond.actionne()
        }
    }
    component Trait: Rectangle {
        anchors.centerIn: parent
        width: 8.6
        height: 1.4
        radius: 0.7
        color: "@@glyphe@@"
        antialiasing: true
    }

    Row {
        id: rangee
        anchors.centerIn: parent
        spacing: @@ecart_boutons_fenetre@@

        Rond {
            teinte: "@@orange@@"
            onActionne: racine.fenetre.showMinimized()
            Trait {}
        }
        Rond {
            teinte: "@@vert@@"
            onActionne: racine.fenetre.visibility === Window.Maximized ? racine.fenetre.showNormal() : racine.fenetre.showMaximized()
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillColor: "@@glyphe@@"
                    PathSvg {
                        path: racine.fenetre.visibility === Window.Maximized
                              ? "M6.5 6.5 L3.4 6.5 L6.5 3.4 Z M7.5 7.5 L10.6 7.5 L7.5 10.6 Z"
                              : "M3.4 3.4 L8 3.4 L3.4 8 Z M10.6 10.6 L6 10.6 L10.6 6 Z"
                    }
                }
            }
        }
        Rond {
            teinte: "@@rouge@@"
            onActionne: racine.fenetre.close()
            Trait { rotation: 45 }
            Trait { rotation: -45 }
        }
    }
}
