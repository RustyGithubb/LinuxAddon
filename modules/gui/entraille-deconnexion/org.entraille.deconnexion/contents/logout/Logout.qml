/*
    Écran de déconnexion Entraille : tout l'écran dans la matière commune du thème, flou accentué.
    Logique (signaux, compte à rebours, mises à jour en attente, autres utilisateurs, textes traduits) reprise
    de l'écran Breeze de KDE.

    SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.coreaddons as KCoreAddons
import org.kde.kirigamiaddons.components as KAC
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions

import "timer.js" as AutoTriggerTimer

Item {
    id: root
    height: screenGeometry.height
    width: screenGeometry.width

    // Signaux attendus par ksmserver-logout-greeter.
    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    // Remplacés par apercu.sh : en aperçu, chaque bouton ferme seulement la fenêtre.
    readonly property bool apercu: false
    readonly property int type: sdtype

    readonly property string domaine: "plasma_lookandfeel_org.kde.lookandfeel"
    readonly property bool tout: type === ShutdownType.ShutdownTypeDefault
    readonly property bool miseAJour: softwareUpdatePending
    property int reste: 30

    function agir(action) {
        if (apercu) {
            cancelRequested();
        } else {
            action();
        }
    }
    function eteindre() { agir(() => miseAJour ? haltUpdateRequested() : haltRequested()); }
    function redemarrer() { agir(() => miseAJour ? rebootUpdateRequested() : rebootRequested()); }
    function parDefaut() {
        switch (type) {
        case ShutdownType.ShutdownTypeReboot: redemarrer(); break;
        case ShutdownType.ShutdownTypeHalt: eteindre(); break;
        default: agir(() => logoutRequested());
        }
    }

    KCoreAddons.KUser { id: utilisateur }
    SessionsModel {
        id: autresSessions
        includeUnusedSessions: false
        includeOwnSession: false
    }

    QQC2.Action {
        shortcut: "Escape"
        onTriggered: root.cancelRequested()
    }

    onResteChanged: if (reste <= 0) parDefaut()
    Timer {
        id: compte
        running: !root.tout
        repeat: true
        interval: 1000
        onTriggered: root.reste--
        Component.onCompleted: AutoTriggerTimer.addCancelAutoTriggerCallback(() => { compte.running = false; })
    }

    // Ouverture : voile en fondu, bloc sur le ressort commun. Lancée après la création des composants.
    property bool ouvert: false
    Component.onCompleted: Qt.callLater(() => { root.ouvert = true; })

    // Fond : tout l'écran dans la matière commune, flou accentué (intensité du thème × 2, 15 au plus pour KWin,
    // 64 px au plus pour l'aquarelle), sous un voile léger pour la lisibilité.
    readonly property int accentFlou: 2
    P5Support.DataSource {
        id: commande
        engine: "executable"
        onNewData: source => disconnectSource(source)
        Component.onCompleted: {
            if (@@matiere:verre@@) {
                connectSource("bash '" + String(Qt.resolvedUrl("flou-fond.sh")).replace("file://", "") + "' "
                    + Math.min(15, @@matiere_flou@@ * root.accentFlou));
            }
        }
    }
    Item {
        anchors.fill: parent
        opacity: root.ouvert ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: @@duree_fondu@@ } }
        Matiere {
            anchors.fill: parent
            flou: Math.min(64, @@matiere_flou@@ * 8 * root.accentFlou)
            tailleEcran: Qt.size(root.width, root.height)
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, @@voile_spotlight@@)
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    Item {
        id: bloc
        readonly property int marge: @@marge_depliee@@ + 6
        width: Math.round(contenu.implicitWidth + 2 * marge)
        height: Math.round(contenu.implicitHeight + 2 * marge)
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)

        scale: @@echelle_ouverture@@ + (1 - @@echelle_ouverture@@) * ressort.valeur
        opacity: root.ouvert ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: @@duree_rapide@@ } }
        Ressort {
            id: ressort
            cible: root.ouvert ? 1 : 0
            seuil: 0.001
        }

        MouseArea { anchors.fill: parent } // un clic entre les boutons n'annule pas

        ColumnLayout {
            id: contenu
            anchors.centerIn: parent
            spacing: 6

            KAC.Avatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 128
                Layout.preferredHeight: 128
                name: utilisateur.fullName
                source: utilisateur.faceIconUrl
                color: "@@texte_ilot@@" // initiales, sans photo
            }
            Texte {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                text: utilisateur.fullName
                color: "@@texte_ilot@@"
                font.pixelSize: Math.round(@@police_titre@@ * 1.6)
                font.weight: Font.DemiBold
            }

            // Compte à rebours : place gardée quand il s'arrête (le bloc ne bouge pas).
            Texte {
                Layout.alignment: Qt.AlignHCenter
                visible: !root.tout
                opacity: compte.running ? 0.8 : 0
                Behavior on opacity { NumberAnimation { duration: @@duree_fondu@@ } }
                color: "@@texte_ilot@@"
                font.pixelSize: @@police_corps@@
                text: {
                    switch (root.type) {
                    case ShutdownType.ShutdownTypeReboot:
                        return root.miseAJour ? i18ndp(root.domaine, "Installing software updates and restarting in 1 second", "Installing software updates and restarting in %1 seconds", root.reste)
                            : i18ndp(root.domaine, "Restarting in 1 second", "Restarting in %1 seconds", root.reste);
                    case ShutdownType.ShutdownTypeNone:
                        return i18ndp(root.domaine, "Logging out in 1 second", "Logging out in %1 seconds", root.reste);
                    default:
                        return root.miseAJour ? i18ndp(root.domaine, "Installing software updates and shutting down in 1 second", "Installing software updates and shutting down in %1 seconds", root.reste)
                            : i18ndp(root.domaine, "Shutting down in 1 second", "Shutting down in %1 seconds", root.reste);
                    }
                }
            }

            // Avertissements de KDE.
            component Avis: Texte {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 420
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "@@orange@@"
                font.pixelSize: @@police_corps@@
            }
            Avis {
                visible: autresSessions.count > 0 && (root.type !== ShutdownType.ShutdownTypeNone || root.tout)
                text: i18ndp(root.domaine,
                             "One other user is currently logged in. If the computer is shut down or restarted, that user may lose work.",
                             "%1 other users are currently logged in. If the computer is shut down or restarted, those users may lose work.",
                             autresSessions.count)
            }
            Avis {
                visible: rebootToFirmwareSetup
                text: isUefi ? i18nd(root.domaine, "When restarted, the computer will enter UEFI firmware settings.")
                             : i18nd(root.domaine, "When restarted, the computer will enter the firmware setup screen.")
            }
            Avis {
                visible: rebootToBootLoaderMenu
                text: i18nd(root.domaine, "When restarted, the computer will enter the boot loader menu.")
            }
            Avis {
                visible: rebootToBootLoaderEntry != ""
                text: i18ndc(root.domaine, "%1 is a boot loader entry", "When restarted, the computer will switch to %1.", rebootToBootLoaderEntry)
            }

            Row {
                id: boutons
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 22
                spacing: 14

                // Flèches gauche / droite : bouton visible suivant, en boucle.
                function voisin(b, sens) {
                    const v = Array.from(children).filter(c => c.visible);
                    v[(v.indexOf(b) + sens + v.length) % v.length].forceActiveFocus(Qt.TabFocusReason);
                }

                component Bouton: BoutonDisque {
                    onVoisin: sens => boutons.voisin(this, sens)
                }

                readonly property string traceEteindre: "M 4.9 4.6 A 3.7 3.7 0 1 0 9.1 4.6 M 7 2.9 L 7 7"
                readonly property string traceRedemarrer: "M 10.3 5.1 A 3.8 3.8 0 1 0 10.8 7.6 M 10.6 2.9 L 10.3 5.1 L 8.1 4.9"

                Bouton {
                    visible: spdMethods.SuspendState && root.tout
                    trace: "M 8.4 3.1 A 4 4 0 1 0 10.9 8.7 A 3.3 3.3 0 0 1 8.4 3.1 Z"
                    text: i18ndc(root.domaine, "Suspend to RAM", "Slee&p")
                    onClicked: root.agir(() => root.suspendRequested(2))
                }
                Bouton {
                    visible: spdMethods.HibernateState && root.tout
                    trace: "M 7 3 L 7 11 M 3.5 5 L 10.5 9 M 10.5 5 L 3.5 9"
                    text: i18nd(root.domaine, "&Hibernate")
                    onClicked: root.agir(() => root.suspendRequested(4))
                }
                Bouton {
                    visible: canLogout && (root.type === ShutdownType.ShutdownTypeNone || root.tout)
                    focus: root.type === ShutdownType.ShutdownTypeNone
                    trace: "M 6.4 3.6 L 3.8 3.6 L 3.8 10.4 L 6.4 10.4 M 6 7 L 10.6 7 M 8.8 5.2 L 10.6 7 L 8.8 8.8"
                    text: root.tout ? i18nd(root.domaine, "&Log Out") : i18nd(root.domaine, "&Log Out Now")
                    onClicked: root.agir(() => root.logoutRequested())
                }
                Bouton {
                    visible: maysd && (root.type === ShutdownType.ShutdownTypeReboot || root.tout)
                    focus: root.type === ShutdownType.ShutdownTypeReboot
                    neutre: false
                    couleur: "@@orange@@"
                    trace: boutons.traceRedemarrer
                    text: root.miseAJour ? i18ndc(root.domaine, "@action:button Keep short", "Install Updates and Restart")
                        : (root.tout ? i18nd(root.domaine, "&Restart") : i18nd(root.domaine, "&Restart Now"))
                    onClicked: root.redemarrer()
                }
                Bouton { // redémarrer sans installer les mises à jour
                    visible: maysd && root.miseAJour && (root.type === ShutdownType.ShutdownTypeReboot || root.tout)
                    neutre: false
                    couleur: "@@orange@@"
                    trace: boutons.traceRedemarrer
                    text: root.tout ? i18nd(root.domaine, "&Restart") : i18nd(root.domaine, "&Restart Now")
                    onClicked: root.agir(() => root.rebootRequested())
                }
                Bouton {
                    visible: maysd && (root.type === ShutdownType.ShutdownTypeHalt || root.tout)
                    focus: root.type === ShutdownType.ShutdownTypeHalt || root.tout
                    neutre: false
                    couleur: "@@rouge@@"
                    trace: boutons.traceEteindre
                    text: root.miseAJour ? i18ndc(root.domaine, "@action:button Keep short", "Install Updates and Shut Down")
                        : (root.tout ? i18nd(root.domaine, "&Shut Down") : i18nd(root.domaine, "&Shut Down Now"))
                    onClicked: root.eteindre()
                }
                Bouton { // éteindre sans installer les mises à jour
                    visible: maysd && root.miseAJour && (root.type === ShutdownType.ShutdownTypeHalt || root.tout)
                    neutre: false
                    couleur: "@@rouge@@"
                    trace: boutons.traceEteindre
                    text: root.tout ? i18nd(root.domaine, "&Shut Down") : i18nd(root.domaine, "&Shut Down Now")
                    onClicked: root.agir(() => root.haltRequested())
                }
                Bouton {
                    trace: "M 4.4 4.4 L 9.6 9.6 M 9.6 4.4 L 4.4 9.6"
                    text: i18nd(root.domaine, "&Cancel")
                    onClicked: root.cancelRequested()
                }
            }
        }
    }
    // CAPTURE
}
