// Matière commune du thème Entraille (section « matiere » de theme.json) : fond d'une surface arrondie.
// Copié avec fond-ecran.sh et ombre.frag.qsb, dans le même dossier, par l'install.sh de chaque module qui
// l'utilise, puis rendu par theme.py (repères des variables).
//
//   opaque       teinte pleine
//   transparent  teinte à l'opacité matiere_opacite
//   verre        teinte translucide + flou de KWin derrière la fenêtre (ZoneVerre, greffon facultatif du
//                module entraille-verre : sans lui, teinte translucide seule)
//   verre_degrade  verre dont la teinte fond du haut (matiere_opacite_haut) vers le bas (matiere_opacite_bas)
//   aquarelle    fond d'écran flouté et saturé, calé sur la position de la surface à l'écran, sous la teinte
//                (fond d'écran relu à chaque apparition et toutes les 30 s tant que la surface est visible)
//
// Ombre commune du thème (section « ombre »), dans toutes les matières : hors de la forme seulement (jamais
// visible à travers une matière translucide), décalée vers le bas, même calcul que la pilule (ombre.frag).
// echelleOmbre : rapport fixe de la surface (Spotlight 1, dock 0,5).
//
// Usage : Matiere { anchors.fill: fond; rayon: 12; positionEcran: Qt.point(x, y); tailleEcran: Qt.size(w, h) }
import QtQuick
import QtQuick.Effects
import org.kde.plasma.plasma5support as P5Support

Item {
    id: m

    readonly property string matiere: "@@matiere@@"
    property color teinte: "@@fond_ilot@@"
    property real opacite: @@matiere_opacite@@
    property int flou: @@matiere_flou@@ * 8      // intensité 1 à 15 (échelle du flou de KWin) → rayon en px
    property real saturation: @@matiere_saturation@@
    property real rayon: 0

    // Ombre (section « ombre » du thème), à echelleOmbre de la taille et du décalage communs.
    property real echelleOmbre: 1
    readonly property real ombreOpacite: @@ombre_opacite@@
    readonly property real ombrePortee: @@ombre_taille@@ * echelleOmbre
    readonly property real ombreDecalage: @@ombre_decalage@@ * echelleOmbre

    // Aquarelle : position du coin haut gauche de la surface sur son écran et taille de l'écran (pixels
    // logiques), fournies par la fenêtre qui l'affiche. Image lue par fond-ecran.sh, sauf si donnée ici.
    property string fondEcran: ""
    property string fondLu: ""
    // Numéro d'écran de Plasma de la surface (`Plasmoid.containment.screen`) : fond du bureau de cet écran.
    // -1 : premier fond d'écran trouvé.
    property int ecran: -1
    readonly property string image: fondEcran !== "" ? fondEcran : fondLu
    property point positionEcran: Qt.point(0, 0)
    property size tailleEcran: Qt.size(1920, 1080)

    readonly property bool aquarelle: matiere === "aquarelle"
    readonly property bool degrade: matiere === "verre_degrade"
    readonly property bool verre: matiere === "verre" || degrade
    property real opaciteHaut: @@matiere_opacite_haut@@
    property real opaciteBas: @@matiere_opacite_bas@@
    // Opacité de la teinte en matière opaque (Spotlight garde la sienne, opacite_spotlight).
    property real alphaOpaque: 1
    // Opacité finale de la teinte.
    readonly property real alphaTeinte: matiere === "opaque" ? alphaOpaque : opacite

    // Fond d'écran (aquarelle) : relu à chaque apparition de la surface et toutes les 30 s tant qu'elle est
    // visible (fond d'écran changé sans redémarrer Plasma).
    P5Support.DataSource {
        id: lecteurFond
        engine: "executable"
        onNewData: (source, data) => {
            const chemin = String(data["stdout"] || "").trim();
            if (chemin !== "") {
                m.fondLu = chemin;
            }
            disconnectSource(source);
        }
    }
    function lireFond() {
        if (aquarelle && fondEcran === "") {
            lecteurFond.connectSource("bash '" + String(Qt.resolvedUrl("fond-ecran.sh")).replace("file://", "") + "'"
                + (ecran >= 0 ? " " + ecran : ""));
        }
    }
    onVisibleChanged: if (visible) lireFond()
    onEcranChanged: lireFond()
    Timer {
        interval: 30000
        repeat: true
        running: m.aquarelle && m.visible && m.fondEcran === ""
        onTriggered: m.lireFond()
    }

    // Verre : zone créée à la volée, pour qu'un greffon absent ne bloque pas le chargement du fichier.
    property var zone: null
    Component.onCompleted: {
        lireFond();
        if (verre) {
            try {
                zone = Qt.createQmlObject("import QtQuick; import org.entraille.verre; ZoneVerre { anchors.fill: parent }", m, "verre");
                zone.rayon = Qt.binding(() => m.rayon);
                zone.saturation = Qt.binding(() => 1 + m.saturation);
                zone.actif = Qt.binding(() => m.visible && m.opacity > 0);
            } catch (e) {
                console.warn("Entraille : greffon org.entraille.verre absent, verre sans flou.");
            }
        }
    }

    // Ombre, sous tout le reste.
    ShaderEffect {
        readonly property real marge: Math.ceil(m.ombrePortee + m.ombreDecalage + 2)
        x: -marge
        y: -marge
        width: m.width + 2 * marge
        height: m.height + 2 * marge
        visible: m.ombreOpacite > 0 && m.ombrePortee > 0
        property size taille: Qt.size(width, height)
        property rect forme: Qt.rect(marge, marge, m.width, m.height)
        property real rayon: m.rayon
        property real ombre: m.ombreOpacite
        property real portee: m.ombrePortee
        property real decalage: m.ombreDecalage
        fragmentShader: Qt.resolvedUrl("ombre.frag.qsb")
    }

    // Fond d'écran flouté, découpé par la forme arrondie (masque).
    Item {
        id: bande
        anchors.fill: parent
        clip: true
        visible: false
        Image {
            x: -m.positionEcran.x
            y: -m.positionEcran.y
            width: m.tailleEcran.width
            height: m.tailleEcran.height
            fillMode: Image.PreserveAspectCrop
            source: m.aquarelle && m.image !== "" ? "file://" + m.image : ""
            sourceSize.width: 1920
            asynchronous: true
        }
    }
    Rectangle {
        id: forme
        anchors.fill: parent
        radius: m.rayon
        visible: false
        layer.enabled: m.aquarelle
    }
    MultiEffect {
        anchors.fill: parent
        visible: m.aquarelle
        source: m.aquarelle ? bande : null
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: m.flou
        saturation: m.saturation
        maskEnabled: true
        maskSource: forme
    }

    // Teinte.
    Rectangle {
        anchors.fill: parent
        radius: m.rayon
        color: Qt.rgba(m.teinte.r, m.teinte.g, m.teinte.b, m.alphaTeinte)
        gradient: m.degrade ? fonduTeinte : null
        Gradient {
            id: fonduTeinte
            GradientStop { position: 0; color: Qt.rgba(m.teinte.r, m.teinte.g, m.teinte.b, m.opaciteHaut) }
            GradientStop { position: 1; color: Qt.rgba(m.teinte.r, m.teinte.g, m.teinte.b, m.opaciteBas) }
        }
    }
}
