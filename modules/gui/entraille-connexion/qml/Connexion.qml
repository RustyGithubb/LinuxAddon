/*
    Écran de connexion Entraille : l'écran de verrouillage (LockScreenUi.qml, module entraille-verrouillage), avec la
    connexion à la place du déverrouillage. Fournit ce que KDE donne à l'écran de verrouillage (root, authenticator,
    config, wallpaper, kscreenlocker_*) ; LockScreenUi.qml y accède par ces noms.
*/
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.login as PlasmaLogin

FocusScope {
    id: root

    // Mêmes couleurs que l'écran de verrouillage (fond de l'avatar).
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window

    property string notification
    property bool viewVisible: false
    signal clearPassword()
    signal notificationRepeated()

    // ── Utilisateur choisi (le dernier connecté d'abord, comme KDE) ──
    readonly property int utilisateur: PlasmaLogin.GreeterState.userListIndex
    readonly property bool plusieurs: PlasmaLogin.UserModel.count > 1
    function donnee(role) {
        return PlasmaLogin.UserModel.data(PlasmaLogin.UserModel.index(utilisateur, 0), role) || "";
    }
    function utilisateurSuivant() {
        PlasmaLogin.GreeterState.userListIndex = (utilisateur + 1) % PlasmaLogin.UserModel.count;
        clearPassword();
    }
    readonly property string kscreenlocker_userName: donnee(PlasmaLogin.UserModel.RealNameRole) || donnee(PlasmaLogin.UserModel.NameRole)
    // Image par défaut de KDE : ignorée, l'avatar montre les initiales comme sur l'écran de verrouillage.
    readonly property string kscreenlocker_userImage: {
        const image = String(donnee(PlasmaLogin.UserModel.IconRole)).replace(/^file:\/\//, "");
        return image.startsWith("/") && !image.endsWith("/.face.icon") ? image : "";
    }

    QtObject {
        id: config
        readonly property bool alwaysShowClock: true
        readonly property bool showMediaControls: false
    }

    QtObject {
        id: authenticator
        property bool enCours: false
        readonly property bool hadPrompt: true
        readonly property bool graceLocked: enCours
        property string infoMessage
        property string errorMessage
        property string prompt
        property string promptForSecret
        signal failed(int kind)
        signal succeeded()
        signal depart()     // l'écran s'efface ; le mot de passe part ensuite (voir adapter.py)
        property string attente
        function startAuthenticating() {}
        function respond(motDePasse) {
            if (enCours) {
                return;
            }
            enCours = true;
            attente = motDePasse;
            depart();
            envoi.start();
        }
        function envoyer() {
            const motDePasse = attente;
            attente = "";
            const sessions = PlasmaLogin.SessionModel;
            const session = sessions.index(PlasmaLogin.GreeterState.sessionIndex, 0);
            PlasmaLogin.GreeterState.handleLoginRequest(root.donnee(PlasmaLogin.UserModel.NameRole), motDePasse,
                sessions.data(session, PlasmaLogin.SessionModel.TypeRole), sessions.data(session, PlasmaLogin.SessionModel.FileNameRole));
        }
    }
    // Durée de la sortie (« fondu » de LockScreenUi.qml), plus une image.
    Timer {
        id: envoi
        interval: 340
        onTriggered: authenticator.envoyer()
    }
    Connections {
        target: PlasmaLogin.Authenticator
        function onLoginFailed() {
            authenticator.enCours = false;
            authenticator.failed(0);
        }
        function onLoginSucceeded() { authenticator.succeeded(); }
        function onInformationMessage(message) { authenticator.infoMessage = message; }
    }

    // Fond d'écran du bureau (copie). Dessiné par LockScreenUi, qui le floute.
    Item {
        id: wallpaper
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Image {
            anchors.fill: parent
            source: "@FOND@"
            sourceSize.width: Math.ceil(root.width * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    LockScreenUi {
        anchors.fill: parent
        focus: true
    }
}
