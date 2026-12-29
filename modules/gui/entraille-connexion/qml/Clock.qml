/*
    Remplace l'horloge de KDE dans l'écran de connexion : point d'entrée de l'écran Entraille.
    `loginScreenRoot` vient de Main.qml (plasma-login-greeter), qui crée cet élément.
    Écran Entraille chargé : celui de KDE est masqué. Échec du chargement : horloge et écran de KDE gardés.
*/
import QtQuick

Item {
    id: horloge

    implicitWidth: secours.implicitWidth
    implicitHeight: secours.implicitHeight

    Loader {
        id: secours
        active: ecran.status === Loader.Error
        source: "ClockKDE.qml"
    }
    Loader {
        id: ecran
        parent: loginScreenRoot.parent
        anchors.fill: parent
        focus: true
        source: "entraille/Connexion.qml"
        onLoaded: {
            loginScreenRoot.visible = false;
            item.forceActiveFocus();
        }
    }
}
