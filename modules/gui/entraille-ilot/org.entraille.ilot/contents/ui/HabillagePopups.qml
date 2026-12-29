// Popups de la zone de notification de Plasma (volume, réseau, Bluetooth…) : titre agrandi, boutons de fenêtre
// (réglages, garder ouvert, fermer) et boutons en pilule, comme l'îlot.
// L'en-tête vient du code de KDE, sans point d'entrée prévu : on retouche ses éléments quand la fenêtre s'ouvre. Tout ce
// qui est attendu est cherché d'abord ; s'il manque une pièce (mise à jour de Plasma), l'en-tête reste celui de KDE.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore

Item {
    id: habillage
    visible: false
    property var fenetre: null            // fenêtre surgissante (« popupWindow »)
    property var zone: null               // élément QML de la zone de notification
    property var reglagesZone: null       // sa configuration (« pin » : garder ouvert)

    property var entete: null             // pièces de l'en-tête déjà habillé, null sinon
    property var vus: new Set()           // conteneurs surveillés et boutons déjà changés

    Connections {
        target: habillage.fenetre
        ignoreUnknownSignals: true
        function onVisibleChanged() {
            if (habillage.fenetre.visible) {
                habillage.habiller();
            }
        }
    }
    Connections {
        target: habillage.zone ? habillage.zone.systemTrayState : null
        ignoreUnknownSignals: true
        function onActiveAppletChanged() {
            passage.restart();
        }
    }
    // Contenu créé après coup (listes, pages) : un seul passage pour une rafale de changements.
    Timer {
        id: passage
        interval: 30
        onTriggered: {
            if (habillage.fenetre && habillage.fenetre.visible) {
                habillage.habiller();
            }
        }
    }

    function habiller() {
        try {
            if (!entete) {
                habillerEntete();
            }
            arrondir(fenetre.mainItem, 0);
        } catch (e) {
            console.warn("Entraille, popups :", e);
        }
    }

    function habillerEntete() {
        const rangee = chercherRangee(fenetre.mainItem, 0);
        if (!rangee || !zone.systemTrayState || !reglagesZone || reglagesZone.pin === undefined) {
            return;
        }
        const pieces = Array.from(rangee.children);
        const titre = pieces.find(e => e.level !== undefined && e.text !== undefined);
        const reglages = pieces.find(e => e.icon && e.icon.name === "configure");
        const epingle = pieces.find(e => e.icon && e.icon.name === "window-pin");
        if (!titre || !reglages || !epingle) {
            return;
        }
        titre.font.pixelSize = Math.round(Style.titre * 1.5);
        titre.font.weight = Font.DemiBold;
        for (const b of [reglages, epingle]) {   // remplacés par les ronds ; « visible » reste à KDE
            b.enabled = false;
            b.opacity = 0;
            b.Layout.minimumWidth = 0;
            b.Layout.preferredWidth = 0;
            b.Layout.maximumWidth = 0;
        }
        // Détaché de la barre : collé, Plasma lui retire ses coins du haut.
        fenetre.margin = 8;
        fenetre.removeBorderStrategy = PlasmaCore.AppletPopup.AtScreenEdges;
        entete = { rangee: rangee, titre: titre, reglages: reglages, epingle: epingle };
        ronds.createObject(rangee);
    }
    // La rangée de l'en-tête : celle qui porte l'épingle « Garder ouvert ».
    function chercherRangee(e, prof) {
        if (!e || prof > 4) {
            return null;
        }
        for (const c of Array.from(e.children)) {
            if (c.icon && c.icon.name === "window-pin" && c.checkable) {
                return e;
            }
        }
        for (const c of Array.from(e.children)) {
            const r = chercherRangee(c, prof + 1);
            if (r) {
                return r;
            }
        }
        return null;
    }

    function surveiller(e) {
        if (!vus.has(e)) {
            vus.add(e);
            e.childrenChanged.connect(() => passage.restart());
        }
    }
    // Boutons pleins et listes déroulantes en pilule. Les cases à cocher (pas de « flat »), les boutons plats et les
    // boutons ronds (« radius ») gardent leur dessin.
    function arrondir(e, prof) {
        if (!e || prof > 40) {
            return;
        }
        if (e.flat === false && e.background && e.contentItem && e.radius === undefined && !vus.has(e)) {
            vus.add(e);
            const h = Math.max(e.implicitHeight, Style.rondPetit);
            const texte = e.currentIndex !== undefined || (e.text && e.display !== 0);
            const marge = Math.max(4, Math.round((h - e.contentItem.implicitHeight) / 2));
            const flanc = texte ? 14 : marge;
            const fond = pilule.createObject(e, { controle: e, implicitHeight: h, implicitWidth: h });
            const droite = e.currentIndex !== undefined ? e.rightPadding + flanc - e.leftPadding : flanc;
            e.background = fond;
            e.topPadding = marge;
            e.bottomPadding = marge;
            e.leftPadding = flanc;
            e.rightPadding = droite;
            return;
        }
        if (e.contentY !== undefined && e.contentItem) {           // listes et zones défilantes
            surveiller(e.contentItem);
        } else if (e.sourceComponent !== undefined || e.replace !== undefined) {   // Loader, StackView
            surveiller(e);
        }
        for (const c of Array.from(e.children)) {
            arrondir(c, prof + 1);
        }
    }

    Component {
        id: pilule
        Rectangle {
            property var controle: null
            radius: height / 2
            color: controle && (controle.down || controle.checked) ? Qt.rgba(1, 1, 1, Style.controleSurvol.a + 0.1)
                 : controle && controle.hovered ? Style.controleSurvol : Style.controle
            border.width: controle && controle.visualFocus ? 1 : 0
            border.color: Qt.rgba(1, 1, 1, 0.5)
            Behavior on color {
                ColorAnimation {
                    duration: Style.rapide
                }
            }
        }
    }

    // Boutons de fenêtre, mêmes couleurs, taille et ordre que la décoration : orange, vert, rouge.
    component Bouton: Rectangle {
        id: bouton
        property color teinte
        property string signe: ""
        property bool marque: false        // signe toujours affiché (vert : popup gardé ouvert)
        property string nom: ""
        property HoverHandler survolGroupe: null
        signal active()
        implicitWidth: @@bouton_fenetre@@
        implicitHeight: @@bouton_fenetre@@
        radius: height / 2
        color: teinte
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, @@bord_bouton_alpha@@)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: nom
        Accessible.onPressAction: active()
        Keys.onSpacePressed: active()
        Keys.onReturnPressed: active()
        Canvas {
            id: dessin
            anchors.fill: parent
            visible: (bouton.survolGroupe && bouton.survolGroupe.hovered) || bouton.marque || bouton.activeFocus
            onPaint: {
                const c = getContext("2d");
                const m = width / 2;
                const t = width * 0.21;
                c.reset();
                c.strokeStyle = "@@glyphe@@";
                c.fillStyle = "@@glyphe@@";
                c.lineWidth = 1.4;
                c.lineCap = "round";
                c.beginPath();
                if (bouton.signe === "fermer") {
                    c.moveTo(m - t, m - t);
                    c.lineTo(m + t, m + t);
                    c.moveTo(m + t, m - t);
                    c.lineTo(m - t, m + t);
                    c.stroke();
                } else if (bouton.signe === "garder") {
                    c.arc(m, m, t, 0, 2 * Math.PI);
                    c.fill();
                } else {
                    for (let i = -1; i <= 1; i++) {
                        c.moveTo(m + i * t * 1.3 + 0.9, m);
                        c.arc(m + i * t * 1.3, m, 0.9, 0, 2 * Math.PI);
                    }
                    c.fill();
                }
            }
        }
        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: bouton.active()
        }
    }
    Component {
        id: ronds
        Row {
            spacing: @@ecart_boutons_fenetre@@
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 4
            Layout.rightMargin: 6
            HoverHandler {
                id: survolRonds
            }
            Bouton {
                visible: habillage.entete && habillage.entete.reglages.visible
                teinte: "@@orange@@"
                signe: "reglages"
                nom: "Configurer"
                survolGroupe: survolRonds
                onActive: habillage.entete.reglages.clicked()
            }
            Bouton {
                teinte: "@@vert@@"
                signe: "garder"
                nom: "Garder ouvert"
                marque: habillage.reglagesZone ? habillage.reglagesZone.pin : false
                survolGroupe: survolRonds
                onActive: habillage.reglagesZone.pin = !habillage.reglagesZone.pin
            }
            Bouton {
                teinte: "@@rouge@@"
                signe: "fermer"
                nom: "Fermer"
                survolGroupe: survolRonds
                onActive: habillage.zone.systemTrayState.expanded = false
            }
        }
    }
}
