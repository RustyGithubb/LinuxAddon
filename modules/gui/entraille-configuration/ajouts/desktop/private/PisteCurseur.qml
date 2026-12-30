// Fond des curseurs : celui de la pilule étendue (Curseur.qml d'entraille-ilot), piste arrondie à remplissage clair, sans bouton.
// Repères sous la piste quand le curseur avance par paliers, comme l'original de KDE.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

Item {
    id: piste
    required property T.Slider control

    readonly property bool horizontal: control.horizontal
    readonly property real epaisseur: 6
    readonly property real palier: control.Kirigami.StyleHints.tickMarkStepSize > 0
        ? control.Kirigami.StyleHints.tickMarkStepSize : control.stepSize
    readonly property int reperes: {
        if (control.stepSize <= 0 || control.Kirigami.StyleHints.tickMarkStepSize < 0) {
            return 0;
        }
        const n = Math.round(Math.abs(control.to - control.from) / palier) + 1;
        return n <= 30 ? n : 0;
    }

    implicitWidth: horizontal ? 200 : 22
    implicitHeight: horizontal ? 22 : 200
    opacity: control.enabled ? 1 : 0.4

    Rectangle {
        id: rail
        x: piste.horizontal ? 0 : (parent.width - width) / 2
        y: piste.horizontal ? (parent.height - height) / 2 : 0
        width: piste.horizontal ? parent.width : piste.epaisseur
        height: piste.horizontal ? piste.epaisseur : parent.height
        radius: piste.epaisseur / 2
        color: Qt.rgba(1, 1, 1, @@controle_alpha@@)
        border.width: piste.control.visualFocus ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, @@contour_champ_actif_qt@@)

        // visualPosition : 0 en haut ou à gauche ; le remplissage part toujours du minimum.
        Rectangle {
            readonly property real part: piste.control.position
            readonly property bool finADroite: piste.horizontal && piste.control.mirrored
            width: piste.horizontal ? Math.max(piste.epaisseur, parent.width * part) : parent.width
            height: piste.horizontal ? parent.height : Math.max(piste.epaisseur, parent.height * part)
            x: finADroite ? parent.width - width : 0
            y: piste.horizontal ? 0 : parent.height - height
            radius: parent.radius
            color: "@@texte_ilot@@"
        }
    }
    Repeater {
        model: piste.horizontal ? piste.reperes : 0
        Rectangle {
            required property int index
            width: 2
            height: 2
            radius: 1
            x: 2 + index * (piste.width - 6) / Math.max(1, piste.reperes - 1)
            y: rail.y + rail.height + 4
            color: Qt.rgba(1, 1, 1, @@contour_champ_actif_qt@@)
        }
    }
    // Molette, comme l'original.
    WheelHandler {
        property real cumul: 0
        orientation: Qt.Vertical
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const avant = piste.control.value;
            cumul += event.angleDelta.y * (event.inverted ? -1 : 1);
            while (cumul >= 120) { cumul -= 120; piste.control.increase(); }
            while (cumul <= -120) { cumul += 120; piste.control.decrease(); }
            if (avant !== piste.control.value) {
                piste.control.moved();
            }
        }
    }
}
