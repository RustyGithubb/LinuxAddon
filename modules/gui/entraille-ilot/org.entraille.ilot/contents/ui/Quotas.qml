// Quotas Claude (limites 5 h et 7 jours) : deux anneaux et l'heure de remise à zéro.
// Données écrites par la barre d'état de Claude Code (~/.cache/linuxaddon/claude-quotas.json), sans aucune requête
// réseau. Lues seulement quand l'îlot est déplié ; masqué s'il n'y a rien à lire.
import QtQuick
import org.kde.plasma.plasma5support as P5Support

Row {
    id: quotas
    property bool ouvert: false
    property var fenetres: []
    visible: fenetres.length > 0
    spacing: 28

    function lireDate(d) {
        const n = Number(d);
        return isNaN(n) ? new Date(d) : new Date(n < 1e12 ? n * 1000 : n);
    }
    function analyser(texte) {
        let d = null;
        try {
            d = JSON.parse(texte);
        } catch (e) {
            return [];
        }
        const l = [];
        for (const [cle, nom] of [["five_hour", "5 h"], ["seven_day", "7 jours"]]) {
            const f = d ? d[cle] : null;
            if (!f || f.used_percentage === undefined || f.used_percentage === null) {
                continue;
            }
            const fin = f.resets_at ? lireDate(f.resets_at) : null;
            const passe = fin !== null && fin < new Date();       // fenêtre expirée depuis la dernière lecture
            const proche = fin !== null && fin - new Date() < 86400000;
            l.push({
                nom: nom,
                part: passe ? 0 : f.used_percentage / 100,
                detail: passe || fin === null ? "" : "↺ " + fin.toLocaleString(Qt.locale(), proche ? "HH:mm" : "ddd HH:mm")
            });
        }
        return l;
    }
    onOuvertChanged: if (ouvert) lire()
    function lire() {
        lecteur.connectSource("cat \"$HOME/.cache/linuxaddon/claude-quotas.json\" 2>/dev/null");
    }
    P5Support.DataSource {
        id: lecteur
        engine: "executable"
        onNewData: (source, data) => {
            quotas.fenetres = quotas.analyser(String(data["stdout"] || ""));
            disconnectSource(source);
        }
    }
    Timer {
        interval: 30000
        repeat: true
        running: quotas.ouvert
        onTriggered: quotas.lire()
    }

    Texte {
        anchors.verticalCenter: parent.verticalCenter
        text: "Claude"
        color: Style.texteDoux
        font.pixelSize: Style.corps
    }
    Repeater {
        model: quotas.fenetres
        Row {
            required property var modelData
            spacing: 10
            Anneau {
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                epaisseur: 3.5
                valeur: parent.modelData.part
                couleur: valeur >= 0.9 ? Style.rouge : valeur >= 0.7 ? Style.orange : Style.texte
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.espaceLigne
                Texte {
                    text: parent.parent.modelData.nom + " · " + Math.round(parent.parent.modelData.part * 100) + " %"
                    color: Style.texte
                    font.pixelSize: Style.corps
                }
                Texte {
                    visible: text !== ""
                    text: parent.parent.modelData.detail
                    color: Style.texteDoux
                    font.pixelSize: Style.legende
                }
            }
        }
    }
}
