// Entraille — décoration de fenêtres native (KDecoration3).
// Fournit à KWin un rayon d'arrondi : KWin arrondit alors les quatre coins de la fenêtre,
// contenu compris (même mécanisme que Breeze, sans effet ni coût supplémentaire).
#pragma once

#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButton>
#include <KDecoration3/DecorationButtonGroup>

#include <QVariantList>

namespace Entraille
{

class Decoration : public KDecoration3::Decoration
{
    Q_OBJECT
public:
    explicit Decoration(QObject *parent = nullptr, const QVariantList &args = QVariantList());

    bool init() override;
    void paint(QPainter *painter, const QRectF &repaintArea) override;

    // Vrai si la souris survole l'un des boutons : les symboles s'affichent sur tous (comme macOS).
    bool survolBoutons() const;

private:
    void majGeometrie();
    bool fusionnee() const;
    void majOmbre();
    void majContour();

    KDecoration3::DecorationButtonGroup *m_droite = nullptr;
    bool m_fusionnee = false;   // la fenêtre dessine elle-même ses boutons
};

class Bouton : public KDecoration3::DecorationButton
{
    Q_OBJECT
public:
    Bouton(KDecoration3::DecorationButtonType type, Decoration *decoration, QObject *parent);

    static KDecoration3::DecorationButton *creer(KDecoration3::DecorationButtonType type,
                                                 KDecoration3::Decoration *decoration,
                                                 QObject *parent);

    void paint(QPainter *painter, const QRectF &repaintArea) override;
};

} // namespace Entraille
