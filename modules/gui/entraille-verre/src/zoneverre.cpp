#include "zoneverre.h"

#include <KWindowEffects>
#include <QEvent>
#include <QHash>
#include <QTimer>
#include <QDebug>
#include <QQuickWindow>
#include <QtMath>

namespace
{

// Rectangle aux coins arrondis en région de pixels (rangées pleines, coins en escalier d'un pixel).
QRegion rectangleArrondi(const QRect &r, int rayon, bool hautDroit)
{
    rayon = qMin(rayon, qMin(r.width(), r.height()) / 2);
    if (rayon <= 0) {
        return QRegion(r);
    }
    QRegion region(r.adjusted(0, rayon, 0, -rayon));
    for (int i = 0; i < rayon; ++i) {
        const qreal dy = rayon - i - 0.5;
        const int retrait = qRound(rayon - qSqrt(qreal(rayon) * rayon - dy * dy));
        const int largeur = r.width() - 2 * retrait;
        if (largeur <= 0) {
            continue;
        }
        region += hautDroit ? QRect(r.x(), r.y() + i, r.width(), 1) : QRect(r.x() + retrait, r.y() + i, largeur, 1);
        region += QRect(r.x() + retrait, r.bottom() - i, largeur, 1);
    }
    return region;
}

// Une gestion par fenêtre : réunit les zones et transmet la région à KWin quand elle change.
class GestionVerre : public QObject
{
public:
    explicit GestionVerre(QQuickWindow *fenetre)
        : QObject(fenetre)
        , m_fenetre(fenetre)
    {
        // Chaque image animée : la zone suit les animations des parents (non signalées à l'élément).
        connect(fenetre, &QQuickWindow::afterAnimating, this, &GestionVerre::appliquer);
        // La fenêtre peut poser son propre flou (panneau Plasma : masque recalculé à l'affichage et au
        // redimensionnement) et effacer le nôtre : région renvoyée après ces évènements.
        fenetre->installEventFilter(this);
    }

    bool eventFilter(QObject *objet, QEvent *evenement) override
    {
        switch (evenement->type()) {
        case QEvent::Expose:
        case QEvent::Show:
        case QEvent::Resize:
        case QEvent::Move:
        case QEvent::PlatformSurface:
            if (s_journal) {
                qWarning() << "entraille-verre : évènement" << evenement->type();
            }
            forcer();
            break;
        default:
            break;
        }
        return QObject::eventFilter(objet, evenement);
    }

    // Renvoi de la région même inchangée : tout de suite (après l'évènement) et un peu plus tard (le
    // panneau met parfois son masque à jour après coup).
    void forcer()
    {
        m_applique = false;
        planifier();
        QTimer::singleShot(300, this, [this] {
            m_applique = false;
            appliquer();
        });
    }

    ~GestionVerre() override
    {
        s_gestions.remove(m_fenetre);
    }

    static GestionVerre *de(QQuickWindow *fenetre, bool creer)
    {
        auto *g = s_gestions.value(fenetre);
        if (!g && creer) {
            g = new GestionVerre(fenetre);
            s_gestions.insert(fenetre, g);
        }
        return g;
    }

    void ajouter(ZoneVerre *z)
    {
        if (!m_zones.contains(z)) {
            m_zones.append(z);
        }
        planifier();
    }

    void retirer(ZoneVerre *z)
    {
        m_zones.removeAll(z);
        planifier();
    }

    // Mise à jour groupée à la fin du tour d'évènements.
    void planifier()
    {
        if (m_planifie) {
            return;
        }
        m_planifie = true;
        QMetaObject::invokeMethod(this, &GestionVerre::appliquer, Qt::QueuedConnection);
    }

    void appliquer()
    {
        m_planifie = false;
        QRegion region;
        qreal saturation = 1;
        for (const auto &z : std::as_const(m_zones)) {
            if (z) {
                const QRegion r = z->region();
                if (!r.isEmpty()) {
                    region += r;
                    saturation = z->saturation();
                }
            }
        }
        if (region == m_region && saturation == m_saturation && m_applique) {
            return;
        }
        m_region = region;
        m_saturation = saturation;
        m_applique = true;
        const bool actif = !region.isEmpty();
        if (s_journal) {
            qWarning() << "entraille-verre : région" << m_fenetre->metaObject()->className() << region.boundingRect() << "saturation" << saturation;
        }
        // Région vide passée à KWin = toute la fenêtre : on coupe l'effet à la place.
        KWindowEffects::enableBlurBehind(m_fenetre, actif, region);
        KWindowEffects::enableBackgroundContrast(m_fenetre, actif && !qFuzzyCompare(saturation, 1.0), 1, 1, saturation, region);
        // Sous Wayland, la zone n'est prise en compte qu'avec la prochaine image de la fenêtre : une fenêtre
        // immobile (panneau du dock) n'en produirait aucune.
        m_fenetre->update();
    }

private:
    static inline QHash<QQuickWindow *, GestionVerre *> s_gestions;
    // ENTRAILLE_VERRE_JOURNAL=1 : chaque envoi de région à KWin est écrit dans le journal (diagnostic).
    static inline const bool s_journal = qEnvironmentVariableIsSet("ENTRAILLE_VERRE_JOURNAL");
    QQuickWindow *m_fenetre;
    QList<QPointer<ZoneVerre>> m_zones;
    QRegion m_region;
    qreal m_saturation = 1;
    bool m_planifie = false;
    bool m_applique = false;
};

} // namespace

ZoneVerre::ZoneVerre(QQuickItem *parent)
    : QQuickItem(parent)
{
    auto planifier = [this] {
        if (m_fenetre) {
            if (auto *g = GestionVerre::de(m_fenetre, false)) {
                g->planifier();
            }
        }
    };
    connect(this, &QQuickItem::xChanged, this, planifier);
    connect(this, &QQuickItem::yChanged, this, planifier);
    connect(this, &QQuickItem::widthChanged, this, planifier);
    connect(this, &QQuickItem::heightChanged, this, planifier);
    connect(this, &QQuickItem::visibleChanged, this, planifier);
    connect(this, &ZoneVerre::actifChanged, this, planifier);
    connect(this, &ZoneVerre::rayonChanged, this, planifier);
    connect(this, &ZoneVerre::hautDroitChanged, this, planifier);
    connect(this, &ZoneVerre::saturationChanged, this, planifier);
}

ZoneVerre::~ZoneVerre()
{
    detacher();
}

void ZoneVerre::setActif(bool v)
{
    if (m_actif != v) {
        m_actif = v;
        Q_EMIT actifChanged();
    }
}

void ZoneVerre::setRayon(qreal v)
{
    if (m_rayon != v) {
        m_rayon = v;
        Q_EMIT rayonChanged();
    }
}

void ZoneVerre::setHautDroit(bool v)
{
    if (m_hautDroit != v) {
        m_hautDroit = v;
        Q_EMIT hautDroitChanged();
    }
}

void ZoneVerre::setSaturation(qreal v)
{
    if (m_saturation != v) {
        m_saturation = v;
        Q_EMIT saturationChanged();
    }
}

QRegion ZoneVerre::region() const
{
    if (!m_actif || !isVisible() || width() <= 0 || height() <= 0) {
        return {};
    }
    const QRectF scene = mapRectToScene(boundingRect());
    const qreal echelle = scene.width() / width();
    return rectangleArrondi(scene.toAlignedRect(), qRound(m_rayon * echelle), m_hautDroit);
}

void ZoneVerre::itemChange(ItemChange change, const ItemChangeData &data)
{
    if (change == ItemSceneChange) {
        detacher();
        attacher(data.window);
    }
    QQuickItem::itemChange(change, data);
}

void ZoneVerre::attacher(QQuickWindow *fenetre)
{
    m_fenetre = fenetre;
    if (fenetre) {
        GestionVerre::de(fenetre, true)->ajouter(this);
    }
}

void ZoneVerre::detacher()
{
    if (m_fenetre) {
        if (auto *g = GestionVerre::de(m_fenetre, false)) {
            g->retirer(this);
        }
    }
    m_fenetre = nullptr;
}
