// Marque : pose au bout du titre de la fenêtre la marque invisible que lit la décoration Entraille (« fusionnee() ») pour retirer
// sa barre. En C++, car écrire le titre depuis QML couperait le lien que l'appli lui a donné.
#include <QPointer>
#include <QQmlExtensionPlugin>
#include <QWindow>
#include <qqml.h>

class Marque : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QWindow *fenetre READ fenetre WRITE setFenetre NOTIFY fenetreChanged)
public:
    using QObject::QObject;
    QWindow *fenetre() const
    {
        return m_fenetre;
    }
    void setFenetre(QWindow *f)
    {
        if (f == m_fenetre) {
            return;
        }
        if (m_fenetre) {
            m_fenetre->disconnect(this);
        }
        m_fenetre = f;
        if (f) {
            connect(f, &QWindow::windowTitleChanged, this, &Marque::poser);
            poser();
        }
        Q_EMIT fenetreChanged();
    }

Q_SIGNALS:
    void fenetreChanged();

private:
    void poser()
    {
        const QChar marque(0x2060);
        if (!m_fenetre->title().endsWith(marque)) {
            m_fenetre->setTitle(m_fenetre->title() + marque);
        }
    }

    QPointer<QWindow> m_fenetre;
};

class EntrailleFenetre : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override
    {
        qmlRegisterType<Marque>(uri, 1, 0, "Marque");
    }
    void initializeEngine(QQmlEngine *, const char *) override
    {
        qunsetenv("QML_IMPORT_PATH");   // déjà lu : les applis lancées d'ici gardent les composants de KDE
    }
};

#include "greffon.moc"
