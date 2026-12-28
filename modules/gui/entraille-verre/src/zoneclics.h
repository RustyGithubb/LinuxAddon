// ZoneClics : élément QML invisible qui limite la souris (survol, clic, glisser) à quelques rectangles de sa
// fenêtre ; ailleurs, elle atteint les fenêtres placées derrière. Un seul élément par fenêtre.
#pragma once

#include <QPointer>
#include <QQuickItem>
#include <QRegion>
#include <QVariantList>

class ZoneClics : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    // Rectangles (Qt.rect) en coordonnées de la fenêtre ; liste vide : toute la fenêtre prend la souris.
    Q_PROPERTY(QVariantList zones READ zones WRITE setZones NOTIFY zonesChanged)

public:
    explicit ZoneClics(QQuickItem *parent = nullptr);
    ~ZoneClics() override;

    QVariantList zones() const { return m_zones; }
    void setZones(const QVariantList &v);

Q_SIGNALS:
    void zonesChanged();

protected:
    void itemChange(ItemChange change, const ItemChangeData &data) override;
    bool eventFilter(QObject *objet, QEvent *evenement) override;

private:
    void appliquer(bool forcer = false);
    void attacher(QQuickWindow *fenetre);

    QVariantList m_zones;
    QRegion m_region;
    bool m_aRenvoyer = true;            // premier affichage, ou fenêtre masquée depuis le dernier envoi
    QPointer<QQuickWindow> m_fenetre;
};
