// ZoneVerre : élément QML invisible qui demande à KWin de flouter (et de saturer) ce qui est derrière sa
// fenêtre, sur son propre rectangle aux coins arrondis. Toutes les zones actives d'une même fenêtre sont
// réunies en une seule région, recalculée à chaque image animée (la zone suit les animations et le zoom).
#pragma once

#include <QPointer>
#include <QQuickItem>
#include <QRegion>

class ZoneVerre : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    // Faux : la zone ne compte pas (sans retirer l'élément).
    Q_PROPERTY(bool actif READ actif WRITE setActif NOTIFY actifChanged)
    // Rayon des coins, en pixels de l'élément (le zoom des parents est appliqué).
    Q_PROPERTY(qreal rayon READ rayon WRITE setRayon NOTIFY rayonChanged)
    // Coins du haut droits (pilule collée au haut de l'écran, en encoche).
    Q_PROPERTY(bool hautDroit READ hautDroit WRITE setHautDroit NOTIFY hautDroitChanged)
    // Saturation de ce qui est derrière (1 = inchangée), effet « contraste » de KWin.
    Q_PROPERTY(qreal saturation READ saturation WRITE setSaturation NOTIFY saturationChanged)

public:
    explicit ZoneVerre(QQuickItem *parent = nullptr);
    ~ZoneVerre() override;

    bool actif() const { return m_actif; }
    void setActif(bool v);
    qreal rayon() const { return m_rayon; }
    void setRayon(qreal v);
    bool hautDroit() const { return m_hautDroit; }
    void setHautDroit(bool v);
    qreal saturation() const { return m_saturation; }
    void setSaturation(qreal v);

    // Région de cette zone, en coordonnées de la fenêtre (vide si inactive ou invisible).
    QRegion region() const;

Q_SIGNALS:
    void actifChanged();
    void rayonChanged();
    void hautDroitChanged();
    void saturationChanged();

protected:
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void attacher(QQuickWindow *fenetre);
    void detacher();

    bool m_actif = true;
    qreal m_rayon = 0;
    bool m_hautDroit = false;
    qreal m_saturation = 1;
    QPointer<QQuickWindow> m_fenetre;
};
