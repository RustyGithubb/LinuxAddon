/*
    Écran de verrouillage Entraille : remplace la mise en page de KDE (LockScreenUi.qml du bureau
    Plasma). Le reste du dossier (LockScreen.qml, PasswordSync, LockOsd, MediaControls, réglages)
    reste celui de KDE. Couleurs : theme.json (module entraille-variables).

    Au repos : fond d'écran net, date, heure, Wi-Fi et batterie. Au moindre geste : fond dans le verre du thème, avatar,
    nom et champ de mot de passe en pilule ; en bas au centre, boutons rouge (éteindre) et orange
    (changer d'utilisateur) dans la DA des boutons de fenêtre.
*/

import QtQml
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes

import org.kde.kirigami as Kirigami
import org.kde.plasma.networkmanagement as Reseau
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigamiaddons.components as KAC
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.private.sessions

Item {
    id: ui

    readonly property color texte: "@@texte@@"
    readonly property color rouge: "@@rouge@@"
    readonly property color orange: "@@orange@@"
    readonly property color vert: "@@vert@@"
    readonly property color glyphe: "@@glyphe@@"
    // Matière commune du thème (section « matiere », comme la pilule, le dock et Spotlight) : teinte du champ de
    // mot de passe ; en verre et aquarelle, rayon du flou et saturation du fond d'écran. Pas de flou de KWin ici
    // (il montrerait le bureau derrière l'écran de verrouillage) : le fond d'écran flouté en tient lieu.
    readonly property string matiere: "@@matiere@@"
    readonly property bool degrade: matiere === "verre_degrade"
    readonly property color teinte: "@@fond_ilot@@"
    readonly property real alphaTeinte: matiere === "opaque" ? 1 : @@matiere_opacite@@
    readonly property int rayonFlou: enVerre ? Math.min(64, @@matiere_flou@@ * 8 * 2) : 64
    readonly property real saturationFond: enVerre ? @@matiere_saturation@@ : -0.15
    readonly property int fondu: 320
    // Fond quand le champ est affiché : verre de l'écran de déconnexion (Matiere.qml, Logout.qml), sauf en matière opaque :
    // flou du thème × 2 (64 px au plus), saturation, teinte et voile. Opaque : flou et assombrissement.
    readonly property bool enVerre: matiere !== "opaque"

    function message(msg) {
        if (!msg) {
            return;
        }
        if (!root.notification) {
            root.notification = msg;
        } else if (!root.notification.includes(msg)) {
            root.notification += "\n" + msg;
        }
    }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) { // authentifiants sans saisie (empreinte, carte)
                return;
            }
            ui.erreur = true;
            ui.message(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Unlocking failed"));
            graceLockTimer.restart();
            notificationRemoveTimer.restart();
            secousse.start();
        }
        function onSucceeded() {
            if (authenticator.hadPrompt) {
                ui.deverrouiller();
            } else {
                ui.sansMotDePasse = true; // bouton « Déverrouiller » au lieu du champ
            }
        }
        function onInfoMessageChanged() { ui.message(authenticator.infoMessage); }
        function onErrorMessageChanged() { ui.message(authenticator.errorMessage); }
        function onPromptChanged(msg) { ui.message(authenticator.prompt); }
        function onPromptForSecretChanged(msg) { champ.forceActiveFocus(); }
    }

    property bool erreur: false

    // Déverrouillage : l'heure, le champ et les boutons s'effacent et le fond redevient net (200 ms),
    // puis fin de l'écran de verrouillage ; l'effet KWin entraille_deverrouillage fond alors ce fond
    // d'écran dans le bureau (400 ms). Plus aucune saisie pendant l'animation.
    property real sortie: 0
    function deverrouiller() {
        if (animationSortie.running) {
            return;
        }
        lockScreenRoot.enabled = false;
        lockScreenRoot.uiVisible = false;
        animationSortie.start();
    }
    NumberAnimation {
        id: animationSortie
        target: ui
        property: "sortie"
        from: 0
        to: 1
        duration: 200
        easing.type: Easing.InOutQuad
        onFinished: Qt.quit()
    }

    // Batterie et réseau (mêmes sources que l'îlot).
    P5Support.DataSource {
        id: energie
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }
    readonly property bool aBatterie: energie.data["Battery"] ? energie.data["Battery"]["Has Battery"] === true : false
    readonly property int pourcentage: energie.data["Battery"] ? (energie.data["Battery"]["Percent"] || 0) : 0
    readonly property bool enCharge: energie.data["AC Adapter"] ? energie.data["AC Adapter"]["Plugged in"] === true : false
    Reseau.ConnectionIcon { id: iconeReseau }

    // Pile dessinée (reprise de l'îlot, Pile.qml, à la hauteur commune) : remplissage proportionnel.
    // Hauteur visible commune du Wi-Fi et de la pile.
    readonly property int hauteurStatut: 16
    component Pile: Item {
        readonly property real k: ui.hauteurStatut / 11 // proportions de la pile de l'îlot (21 × 11)
        implicitWidth: Math.round(24 * k)
        implicitHeight: ui.hauteurStatut
        Rectangle {
            id: corps
            width: Math.round(21 * k)
            height: ui.hauteurStatut
            radius: 3 * k
            color: "transparent"
            border.width: Math.max(1, Math.round(k))
            border.color: Qt.rgba(1, 1, 1, 0.55)
            Rectangle {
                x: 2 * k
                y: 2 * k
                height: parent.height - 4 * k
                width: Math.max(2, (parent.width - 4 * k) * ui.pourcentage / 100)
                radius: 1.5 * k
                color: ui.enCharge ? ui.vert : (ui.pourcentage <= 20 ? ui.rouge : ui.texte)
            }
        }
        Rectangle { // téton
            x: Math.round(22 * k)
            anchors.verticalCenter: corps.verticalCenter
            width: Math.round(2 * k)
            height: Math.round(4 * k)
            radius: k
            color: Qt.rgba(1, 1, 1, 0.55)
        }
    }
    property bool sansMotDePasse: false

    SessionManagement { id: sessionManagement }
    Connections {
        target: sessionManagement
        function onAboutToSuspend() { root.clearPassword(); }
    }
    KeyboardIndicator.KeyState { id: majuscules; key: Qt.Key_CapsLock }

    Timer {
        id: notificationRemoveTimer
        interval: 3000
        onTriggered: { root.notification = ""; ui.erreur = false; }
    }
    Timer {
        id: graceLockTimer
        interval: 3000
        onTriggered: {
            root.clearPassword();
            authenticator.startAuthenticating();
        }
    }

    MouseArea {
        id: lockScreenRoot

        property bool uiVisible: false
        property bool seenPositionChange: false
        property bool blockUI: containsMouse && champ.text.length > 0

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        drag.filterChildren: true
        onPressed: uiVisible = true
        onPositionChanged: {
            uiVisible = seenPositionChange;
            seenPositionChange = true;
        }
        onUiVisibleChanged: {
            if (uiVisible) {
                Window.window.requestActivate();
                champ.forceActiveFocus();
            }
            if (blockUI) {
                fadeoutTimer.running = false;
            } else if (uiVisible) {
                fadeoutTimer.restart();
            }
            authenticator.startAuthenticating();
        }
        onBlockUIChanged: {
            if (blockUI) {
                fadeoutTimer.running = false;
                uiVisible = true;
            } else {
                fadeoutTimer.restart();
            }
        }
        onExited: uiVisible = false
        // Échap : kscreenlocker éteint l'écran ; on n'affiche pas le champ.
        Keys.onEscapePressed: {
            if (uiVisible) {
                uiVisible = false;
                root.clearPassword();
            }
        }
        Keys.onPressed: event => {
            uiVisible = true;
            event.accepted = false;
        }
        Timer {
            id: fadeoutTimer
            interval: 10000
            onTriggered: {
                if (!lockScreenRoot.blockUI) {
                    lockScreenRoot.uiVisible = false;
                }
            }
        }

        // 0 au repos, 1 quand le champ est affiché : flou, voile, apparition du bloc du bas.
        property real f: uiVisible ? 1 : 0
        Behavior on f { NumberAnimation { duration: ui.fondu; easing.type: Easing.InOutQuad } }

        // Entrée : fondu.
        property real entree: 0
        Component.onCompleted: entree = 1
        Behavior on entree { NumberAnimation { duration: ui.fondu * 2 } }
        opacity: entree

        // Fond d'écran : flou et assombri selon f.
        MultiEffect {
            anchors.fill: parent
            source: wallpaper
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: ui.rayonFlou
            blur: lockScreenRoot.f
            brightness: ui.enVerre ? -0.08 * (1 - lockScreenRoot.f) : -0.08 - 0.12 * lockScreenRoot.f
            saturation: ui.saturationFond * lockScreenRoot.f
        }
        // Teinte du verre, puis voile léger.
        Rectangle {
            anchors.fill: parent
            visible: ui.enVerre
            opacity: lockScreenRoot.f
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(ui.teinte, ui.degrade ? @@matiere_opacite_haut@@ : ui.alphaTeinte) }
                GradientStop { position: 1; color: Qt.alpha(ui.teinte, ui.degrade ? @@matiere_opacite_bas@@ : ui.alphaTeinte) }
            }
        }
        Rectangle {
            anchors.fill: parent
            visible: ui.enVerre
            color: Qt.rgba(0, 0, 0, @@voile_spotlight@@ * lockScreenRoot.f)
        }
        // Voile en dégradé : lisibilité de l'heure en haut et du champ en bas.
        Rectangle {
            anchors.fill: parent
            opacity: ui.enVerre ? 1 - lockScreenRoot.f : 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.28) }
                GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.05) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.18 + 0.17 * lockScreenRoot.f) }
            }
        }

        // ── Date et heure ──
        Timer {
            interval: 1000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: horloge.maintenant = new Date()
        }
        ColumnLayout {
            id: horloge
            property date maintenant: new Date()
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.09
            // Écart visible (ligne de base de la date → haut des chiffres) réduit des 2/3.
            // Hauteur d'un chiffre (méthode sans notification : relue quand la police change, via ascent).
            readonly property real hauteur0: chiffres.ascent > 0 ? chiffres.tightBoundingRect("0").height : 0
            readonly property real ecart: dateFM.descent + chiffres.ascent - hauteur0
            spacing: -Math.round(ecart * 2 / 3)
            visible: config.alwaysShowClock || lockScreenRoot.uiVisible
            // Façon macOS : texte translucide, contours légèrement adoucis.
            opacity: 0.72 * (1 - ui.sortie)
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 8
                blur: 0.25
            }

            FontMetrics {
                id: dateFM
                font.pixelSize: Math.round(lockScreenRoot.height * 0.022)
                font.weight: Font.DemiBold
            }
            FontMetrics {
                id: chiffres
                font.pixelSize: Math.round(lockScreenRoot.height * 0.11)
                font.weight: Font.DemiBold
            }

            QQC2.Label {
                Layout.alignment: Qt.AlignHCenter
                text: { const t = horloge.maintenant.toLocaleDateString(Qt.locale(), "dddd d MMMM"); return t.charAt(0).toUpperCase() + t.slice(1); }
                color: ui.texte
                font.pixelSize: Math.round(lockScreenRoot.height * 0.022)
                font.weight: Font.DemiBold
            }
            QQC2.Label {
                Layout.alignment: Qt.AlignHCenter
                text: horloge.maintenant.toLocaleTimeString(Qt.locale(), "HH:mm")
                color: ui.texte
                font.pixelSize: Math.round(lockScreenRoot.height * 0.11)
                font.weight: Font.DemiBold
                font.letterSpacing: -2
            }
        }

        // ── Bloc du bas : avatar, nom, champ ──
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            // Avatar, nom et champ centrés aux deux tiers de la hauteur, depuis le haut (le message et les
            // médias en dessous ne comptent pas) ; monte de 12 px en apparaissant.
            // (hauteur calculée sans lire la mise en page, qui dépend de y : pas de boucle de liaison)
            y: parent.height * 2 / 3 - (96 + spacing + nom.implicitHeight + spacing + 4 + 34) / 2 + 12 * (1 - ressortBloc.valeur)
            // Ressort commun du thème (Ressort.qml, copié par construire.sh) ; flou et opacité restent en fondu.
            Ressort {
                id: ressortBloc
                cible: lockScreenRoot.uiVisible ? 1 : 0
                amortissement: lockScreenRoot.uiVisible ? 0.72 : 1
                seuil: 0.005
            }
            spacing: 10
            opacity: lockScreenRoot.f
            visible: opacity > 0
            enabled: !graceLockTimer.running

            KAC.Avatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 96
                Layout.preferredHeight: 96
                name: kscreenlocker_userName
                source: kscreenlocker_userImage !== ""
                        ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
                        : ""
                color: Qt.rgba(1, 1, 1, 0.18)
                initialsColor: ui.texte
            }
            QQC2.Label {
                id: nom
                Layout.alignment: Qt.AlignHCenter
                text: kscreenlocker_userName
                color: ui.texte
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            // Champ de mot de passe en pilule translucide ; flèche ronde dès qu'on tape.
            Rectangle {
                id: pilule
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                Layout.preferredWidth: 290
                Layout.preferredHeight: 34
                visible: !ui.sansMotDePasse
                radius: height / 2
                // Teinte de la matière ; un peu plus couvrante quand le champ a le focus.
                function teinteA(alpha) {
                    return Qt.rgba(ui.teinte.r, ui.teinte.g, ui.teinte.b, Math.min(1, alpha + (champ.activeFocus ? 0.06 : 0)));
                }
                color: teinteA(ui.alphaTeinte)
                gradient: ui.degrade ? fonduTeinte : null
                Gradient {
                    id: fonduTeinte
                    GradientStop { position: 0; color: pilule.teinteA(@@matiere_opacite_haut@@) }
                    GradientStop { position: 1; color: pilule.teinteA(@@matiere_opacite_bas@@) }
                }
                border.width: 1
                border.color: ui.erreur ? Qt.rgba(ui.rouge.r, ui.rouge.g, ui.rouge.b, 0.7) : Qt.rgba(1, 1, 1, 0.18)
                Behavior on color { ColorAnimation { duration: 150 } }

                transform: Translate { id: decalage }
                SequentialAnimation {
                    id: secousse
                    loops: 3
                    NumberAnimation { target: decalage; property: "x"; to: -8; duration: 45; easing.type: Easing.OutQuad }
                    NumberAnimation { target: decalage; property: "x"; to: 8; duration: 90; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: decalage; property: "x"; to: 0; duration: 45; easing.type: Easing.InQuad }
                }

                QQC2.TextField {
                    id: champ
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 34
                    background: null
                    focus: true
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment: TextInput.AlignVCenter
                    color: ui.texte
                    selectionColor: Qt.rgba(1, 1, 1, 0.3)
                    font.pixelSize: 11 // ronds du mot de passe : 14 px − 25 %
                    enabled: !authenticator.graceLocked
                    cursorVisible: visible && activeFocus
                    text: PasswordSync.password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    onAccepted: ui.valider()
                    onTextChanged: if (text.length > 0) ui.erreur = false

                    Connections {
                        target: root
                        function onClearPassword() {
                            champ.forceActiveFocus();
                            champ.text = "";
                            champ.text = Qt.binding(() => PasswordSync.password);
                        }
                        function onNotificationRepeated() { secousse.start(); }
                    }
                }
                // Texte d'invite (celui du style KDE disparaît dès que le champ a le focus).
                QQC2.Label {
                    anchors.centerIn: parent
                    visible: champ.text.length === 0
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:placeholder in text field", "Password")
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font.pixelSize: 13
                }
                Binding {
                    target: PasswordSync
                    property: "password"
                    value: champ.text
                }

                // Flèche « valider »
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    radius: 12
                    color: zoneFleche.pressed ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, zoneFleche.containsMouse ? 0.32 : 0.22)
                    opacity: champ.text.length > 0 ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        source: "go-next-symbolic"
                        color: ui.texte
                        isMask: true
                    }
                    MouseArea {
                        id: zoneFleche
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: ui.valider()
                    }
                }
            }

            // Authentifié sans saisie (empreinte…) : bouton explicite.
            QQC2.Button {
                Layout.alignment: Qt.AlignHCenter
                visible: ui.sansMotDePasse
                text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button no-password unlock", "Unlock")
                onClicked: ui.deverrouiller()
                Keys.onReturnPressed: ui.deverrouiller()
                Keys.onEnterPressed: ui.deverrouiller()
            }

            // Message : échec (rouge), Verr. Maj, invites PAM (discret).
            QQC2.Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 360
                Layout.preferredHeight: Math.max(implicitHeight, 18)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: 12
                color: ui.erreur ? ui.rouge : Qt.rgba(1, 1, 1, 0.7)
                text: {
                    const parts = [];
                    if (root.notification) {
                        parts.push(root.notification);
                    }
                    if (majuscules.locked) {
                        parts.push(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Caps Lock is on"));
                    }
                    return parts.join(" • ");
                }
            }

            Loader {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 360
                Layout.preferredHeight: item ? item.implicitHeight : 0
                active: config.showMediaControls
                source: "MediaControls.qml"
            }
        }

        // ── En haut à droite : Wi-Fi et batterie, comme dans la pilule de l'îlot : icône de la
        //    connexion (force du signal, filaire ou déconnecté), pile dessinée (vert en charge, rouge à
        //    20 % ou moins).
        Row {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 24
            spacing: 14
            visible: horloge.visible
            opacity: 1 - ui.sortie
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                // Taille libre (pas d'arrondi aux tailles d'icône du thème) ; le symbole occupe environ les
                // deux tiers de sa boîte (mesuré sur capture) : même hauteur visible que la pile.
                width: Math.round(ui.hauteurStatut / 0.675)
                height: width
                roundToIconSize: false
                source: iconeReseau.connectionIcon
                isMask: true
                color: ui.texte
                opacity: 0.9
            }
            Pile {
                visible: ui.aBatterie
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // ── Boutons centrés en bas, DA des boutons de fenêtre (decoration Entraille) : disque plein,
        //    liseré sombre, symbole en teinte foncée du disque, couleur « glyphe » sur tous dès que l'un est survolé, plus foncé
        //    à l'appui. Rouge : éteindre (deuxième clic pour confirmer, anneau qui pulse). Orange : changer d'utilisateur.
        Row {
            id: boutons
            property bool survol: false
            property bool confirmer: false
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 64
            spacing: 45 // disques de 34 px, centres à 79 px
            opacity: 0.75 * lockScreenRoot.f // translucides, contours légèrement adoucis
            visible: opacity > 0
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 8
                blur: 0.2
            }

            Timer {
                id: delaiConfirmation
                interval: 4000
                onTriggered: boutons.confirmer = false
            }

            Repeater {
                model: [
                    { couleur: ui.rouge, symbole: "M 4.9 4.6 A 3.7 3.7 0 1 0 9.1 4.6 M 7 2.9 L 7 7",
                      ok: sessionManagement.canShutdown,
                      action: () => {
                          if (boutons.confirmer) {
                              sessionManagement.requestShutdown(SessionManagement.ConfirmationMode.Skip);
                          } else {
                              boutons.confirmer = true;
                              delaiConfirmation.restart();
                          }
                      } },
                    { couleur: ui.orange, symbole: "M 3.4 5.3 L 10.6 5.3 M 8.8 3.5 L 10.6 5.3 L 8.8 7.1 M 10.6 8.7 L 3.4 8.7 M 5.2 6.9 L 3.4 8.7 L 5.2 10.5",
                      ok: sessionManagement.canSwitchUser,
                      action: () => sessionManagement.switchUser() }
                ]
                delegate: Item {
                    required property var modelData
                    required property int index
                    visible: modelData.ok
                    width: 34
                    height: 34
                    // Extinction armée : anneau rouge qui pulse jusqu'au deuxième clic (4 s).
                    Rectangle {
                        anchors.centerIn: parent
                        width: 46
                        height: 46
                        radius: 23
                        color: "transparent"
                        border.width: 2
                        border.color: ui.rouge
                        visible: index === 0 && boutons.confirmer
                        SequentialAnimation on opacity {
                            running: index === 0 && boutons.confirmer
                            loops: Animation.Infinite
                            NumberAnimation { from: 1; to: 0.25; duration: 500; easing.type: Easing.InOutQuad }
                            NumberAnimation { from: 0.25; to: 1; duration: 500; easing.type: Easing.InOutQuad }
                        }
                    }
                    Rectangle {
                        id: disque
                        anchors.centerIn: parent
                        width: 34
                        height: 34
                        radius: 17
                        color: zone.pressed ? Qt.darker(modelData.couleur, 1.25) : modelData.couleur
                        border.width: 1
                        border.color: Qt.rgba(0, 0, 0, 0.25)
                        // Symbole toujours visible, teinte foncée du disque ; couleur « glyphe » au survol.
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            transform: Scale { xScale: disque.width / 14; yScale: disque.height / 14 }
                            ShapePath {
                                strokeColor: boutons.survol ? ui.glyphe : Qt.darker(modelData.couleur, 1.7)
                                strokeWidth: 0.9
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: modelData.symbole }
                            }
                        }
                        MouseArea {
                            id: zone
                            anchors.fill: parent
                            hoverEnabled: true
                            onContainsMouseChanged: boutons.survol = containsMouse
                            onClicked: modelData.action()
                        }
                    }
                }
            }
        }

        Loader {
            z: 2
            active: root.viewVisible
            source: "LockOsd.qml"
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Kirigami.Units.gridUnit
            }
        }

        // Repère ci-dessous : apercu.sh y insère le code des captures.
        // APERCU
    }

    function valider() {
        if (lockScreenRoot.uiVisible && champ.text.length > 0) {
            authenticator.respond(champ.text);
        }
    }
}
