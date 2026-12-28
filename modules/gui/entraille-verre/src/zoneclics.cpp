#include "zoneclics.h"

#include <QEvent>
#include <QQuickWindow>

ZoneClics::ZoneClics(QQuickItem *parent)
    : QQuickItem(parent)
{
}

ZoneClics::~ZoneClics()
{
    attacher(nullptr);
}

void ZoneClics::setZones(const QVariantList &v)
{
    if (m_zones == v) {
        return;
    }
    m_zones = v;
    Q_EMIT zonesChanged();
    appliquer();
}

void ZoneClics::appliquer(bool forcer)
{
    QRegion region;
    for (const QVariant &z : std::as_const(m_zones)) {
        region += z.toRectF().toAlignedRect();
    }
    if (region == m_region && !forcer) {
        return;
    }
    m_region = region;
    if (m_fenetre) {
        // Réaffichage : Qt ne renvoie pas un masque inchangé à la surface neuve, on le vide d'abord.
        if (forcer) {
            m_fenetre->setMask(QRegion());
        }
        // Sous Wayland, le masque d'une fenêtre est sa zone d'entrée ; prise en compte à la prochaine image.
        m_fenetre->setMask(region);
        m_fenetre->update();
    }
}

void ZoneClics::attacher(QQuickWindow *fenetre)
{
    if (m_fenetre == fenetre) {
        return;
    }
    if (m_fenetre) {
        m_fenetre->removeEventFilter(this);
        m_fenetre->setMask(QRegion());
    }
    m_fenetre = fenetre;
    if (m_fenetre) {
        m_fenetre->installEventFilter(this);
        appliquer(true);
    }
}

void ZoneClics::itemChange(ItemChange change, const ItemChangeData &data)
{
    if (change == ItemSceneChange) {
        attacher(data.window);
    }
    QQuickItem::itemChange(change, data);
}

// Fenêtre affichée de nouveau : surface neuve, sans zone d'entrée.
bool ZoneClics::eventFilter(QObject *objet, QEvent *evenement)
{
    if (evenement->type() == QEvent::Hide) {
        m_aRenvoyer = true;
    } else if (evenement->type() == QEvent::Expose && m_aRenvoyer && m_fenetre && m_fenetre->isExposed()) {
        m_aRenvoyer = false;
        QMetaObject::invokeMethod(this, [this] { appliquer(true); }, Qt::QueuedConnection);
    }
    return QQuickItem::eventFilter(objet, evenement);
}
