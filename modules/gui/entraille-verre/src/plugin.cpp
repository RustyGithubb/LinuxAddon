// Greffon QML org.entraille.verre : enregistre ZoneVerre.
#include <QQmlEngineExtensionPlugin>

extern void qml_register_types_org_entraille_verre();

class EntrailleVerrePlugin : public QQmlEngineExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlEngineExtensionInterface_iid)

public:
    EntrailleVerrePlugin(QObject *parent = nullptr)
        : QQmlEngineExtensionPlugin(parent)
    {
        volatile auto registration = &qml_register_types_org_entraille_verre;
        Q_UNUSED(registration)
    }
};

#include "plugin.moc"
