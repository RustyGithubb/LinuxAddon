#include "entraille.h"
#include "theme.h"     // variables du thème, écrit par install.sh depuis theme.h.in

#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/DecorationSettings>
#include <KDecoration3/DecorationShadow>

#include <KPluginFactory>

#include <QFontMetricsF>
#include <QPainter>
#include <QPainterPath>
#include <QSettings>
#include <QStandardPaths>

#include <vector>

K_PLUGIN_FACTORY_WITH_JSON(EntrailleFactory, "metadata.json", registerPlugin<Entraille::Decoration>();)

namespace Entraille
{

// --- Réglages propres à la décoration (tailles, couleurs, boutons, ombre : theme.h) ---
namespace
{
using namespace Theme;
constexpr qreal EPAISSEUR_CONTOUR = 1;     // px

// Ombre commune du thème, lue pendant que KWin tourne (pas figée à la compilation) : écrite par install.sh dans
// ~/.config/entraille/decoration.conf, relue à chaque rechargement de KWin (« qdbus org.kde.KWin /KWin
// reconfigure »). Sans fichier : valeurs de référence du thème.
struct ParamOmbre {
    int taille = 24;           // étendue (px)
    qreal active = 0.5;        // opacité, fenêtre active
    qreal inactive = 0.275;    // opacité, fenêtre inactive
    int decalage = 4;          // décalage vers le bas (px)
    bool operator==(const ParamOmbre &) const = default;
};

ParamOmbre lireOmbre()
{
    const QSettings f(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/entraille/decoration.conf"),
                      QSettings::IniFormat);
    ParamOmbre p;
    p.taille = qBound(0, f.value(QStringLiteral("Ombre/Taille"), p.taille).toInt(), 128);
    p.active = qBound(0.0, f.value(QStringLiteral("Ombre/Active"), p.active).toDouble(), 1.0);
    p.inactive = qBound(0.0, f.value(QStringLiteral("Ombre/Inactive"), p.inactive).toDouble(), 1.0);
    p.decalage = qBound(0, f.value(QStringLiteral("Ombre/Decalage"), p.decalage).toInt(), p.taille);
    return p;
}

// Ombre : un carré arrondi flouté (trois flous en boîte ≈ flou gaussien), calculé une fois par réglage.
std::shared_ptr<KDecoration3::DecorationShadow> creerOmbre(int etendue, int decalage, qreal force)
{
    const int c = int(RAYON);
    const int taille = 2 * etendue + 2 * c + 1;

    QImage forme(taille, taille, QImage::Format_ARGB32_Premultiplied);
    forme.fill(Qt::transparent);
    {
        QPainter p(&forme);
        p.setRenderHint(QPainter::Antialiasing);
        p.setPen(Qt::NoPen);
        p.setBrush(Qt::black);
        p.drawRoundedRect(QRectF(etendue, etendue + decalage, 2 * c + 1, 2 * c + 1 - decalage), RAYON, RAYON);
    }

    // Flou sur la seule couche alpha.
    std::vector<float> a(size_t(taille) * taille), b(a.size());
    for (int y = 0; y < taille; ++y) {
        const QRgb *ligne = reinterpret_cast<const QRgb *>(forme.constScanLine(y));
        for (int x = 0; x < taille; ++x) {
            a[size_t(y) * taille + x] = qAlpha(ligne[x]) / 255.f;
        }
    }
    const int r = etendue / 3;
    auto passe = [&](bool horizontal) {
        for (int i = 0; i < taille; ++i) {
            for (int j = 0; j < taille; ++j) {
                float somme = 0;
                for (int k = -r; k <= r; ++k) {
                    const int jj = j + k;
                    if (jj < 0 || jj >= taille) {
                        continue;
                    }
                    somme += horizontal ? a[size_t(i) * taille + jj] : a[size_t(jj) * taille + i];
                }
                (horizontal ? b[size_t(i) * taille + j] : b[size_t(j) * taille + i]) = somme / (2 * r + 1);
            }
        }
        a.swap(b);
    };
    for (int n = 0; n < 3; ++n) {
        passe(true);
        passe(false);
    }

    QImage image(taille, taille, QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < taille; ++y) {
        QRgb *ligne = reinterpret_cast<QRgb *>(image.scanLine(y));
        for (int x = 0; x < taille; ++x) {
            ligne[x] = qRgba(0, 0, 0, qBound(0, int(a[size_t(y) * taille + x] * force * 255), 255));
        }
    }
    // Rien sous la fenêtre elle-même (fenêtres translucides).
    {
        QPainter p(&image);
        p.setRenderHint(QPainter::Antialiasing);
        p.setCompositionMode(QPainter::CompositionMode_Clear);
        p.setPen(Qt::NoPen);
        p.setBrush(Qt::black);
        p.drawRoundedRect(QRectF(etendue, etendue, 2 * c + 1, 2 * c + 1), RAYON, RAYON);
    }

    auto ombre = std::make_shared<KDecoration3::DecorationShadow>();
    ombre->setShadow(image);
    ombre->setPadding(QMarginsF(etendue, etendue, etendue, etendue));
    ombre->setInnerShadowRect(QRectF(etendue + c, etendue + c, 1, 1));
    return ombre;
}

// Ombres partagées par toutes les fenêtres, recalculées seulement si le réglage a changé.
ParamOmbre s_param = lireOmbre();
std::shared_ptr<KDecoration3::DecorationShadow> s_active, s_inactive;

void rechargerOmbre()
{
    const ParamOmbre p = lireOmbre();
    if (!(p == s_param)) {
        s_param = p;
        s_active.reset();
        s_inactive.reset();
    }
}

std::shared_ptr<KDecoration3::DecorationShadow> ombre(bool active)
{
    auto &o = active ? s_active : s_inactive;
    if (!o) {
        o = creerOmbre(s_param.taille, s_param.decalage, active ? s_param.active : s_param.inactive);
    }
    return o;
}
} // namespace

// --- Décoration ---------------------------------------------------------------
Decoration::Decoration(QObject *parent, const QVariantList &args)
    : KDecoration3::Decoration(parent, args)
{
}

bool Decoration::init()
{
    auto *w = window();

    m_droite = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Right, this, &Bouton::creer);
    m_droite->setSpacing(ECART);

    connect(w, &KDecoration3::DecoratedWindow::widthChanged, this, &Decoration::majGeometrie);
    connect(w, &KDecoration3::DecoratedWindow::maximizedChanged, this, &Decoration::majGeometrie);
    connect(w, &KDecoration3::DecoratedWindow::activeChanged, this, [this] {
        majOmbre();
        majContour();
        update();
    });
    connect(w, &KDecoration3::DecoratedWindow::captionChanged, this, [this] {
        if (fusionnee() != m_fusionnee) {
            majGeometrie();
        } else {
            update(titleBar());
        }
    });

    // KWin rechargé (install.sh, Visceral Settings) : ombre relue.
    connect(settings().get(), &KDecoration3::DecorationSettings::reconfigured, this, [this] {
        rechargerOmbre();
        majOmbre();
    });

    majGeometrie();
    majOmbre();
    return true;
}

void Decoration::majGeometrie()
{
    auto *w = window();
    const bool maxi = w->isMaximized();

    // Fenêtre qui dessine elle-même ses boutons (entraille-konsole) : pas de barre de titre ; coins, contour, ombre et
    // bords de redimensionnement gardés.
    m_fusionnee = fusionnee();
    const qreal hauteur = m_fusionnee ? 0 : HAUTEUR;
    setBorders(QMarginsF(0, hauteur, 0, 0));
    setResizeOnlyBorders(maxi ? QMarginsF() : QMarginsF(POIGNEE, POIGNEE, POIGNEE, POIGNEE));
    setTitleBar(QRectF(0, 0, w->width(), hauteur));
    setBorderRadius(maxi ? KDecoration3::BorderRadius() : KDecoration3::BorderRadius(RAYON));
    majContour();

    if (m_droite) {
        for (auto *b : m_droite->buttons()) {
            b->setVisible(!m_fusionnee);
        }
        m_droite->setPos(QPointF(w->width() - MARGE - m_droite->geometry().width(), (HAUTEUR - BOUTON) / 2));
    }
    update();
}

void Decoration::majContour()
{
    // Dessiné par KWin autour de toute la fenêtre (barre + contenu), en suivant l'arrondi.
    if (window()->isMaximized()) {
        setBorderOutline(KDecoration3::BorderOutline());
    } else {
        setBorderOutline(KDecoration3::BorderOutline(EPAISSEUR_CONTOUR, window()->isActive() ? CONTOUR_ACTIF : CONTOUR_INACTIF,
                                                     KDecoration3::BorderRadius(RAYON)));
    }
}

void Decoration::majOmbre()
{
    setShadow(ombre(window()->isActive()));
}

bool Decoration::fusionnee() const
{
    return window()->caption().contains(QChar(0x2060));   // marque invisible posée par la fenêtre dans son titre
}

bool Decoration::survolBoutons() const
{
    if (!m_droite) {
        return false;
    }
    for (auto *b : m_droite->buttons()) {
        if (b->isHovered()) {
            return true;
        }
    }
    return false;
}

void Decoration::paint(QPainter *painter, const QRectF &repaintArea)
{
    if (m_fusionnee) {
        return;
    }
    auto *w = window();
    const bool actif = w->isActive();
    const bool maxi = w->isMaximized();
    const QRectF barre(0, 0, w->width(), HAUTEUR);

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(Qt::NoPen);

    // Fond de la barre : coins hauts arrondis (sauf fenêtre agrandie).
    painter->setClipRect(barre);
    painter->setBrush(actif ? FOND_ACTIF : FOND_INACTIF);
    if (maxi) {
        painter->drawRect(barre);
    } else {
        painter->drawRoundedRect(barre.adjusted(0, 0, 0, RAYON + 1), RAYON, RAYON);
        // Reflet clair d'un pixel sur le haut, comme la version Aurorae.
        QPainterPath haut;
        haut.addRoundedRect(barre.adjusted(0, 0, 0, RAYON + 1), RAYON, RAYON);
        QPainterPath dessous;
        dessous.addRoundedRect(barre.adjusted(0, 1, 0, RAYON + 1), RAYON, RAYON);
        painter->setBrush(actif ? REFLET_ACTIF : REFLET_INACTIF);
        painter->drawPath(haut.subtracted(dessous));
    }
    // Séparation avec le contenu.
    painter->setBrush(SEPARATION);
    painter->drawRect(QRectF(0, HAUTEUR - 1, w->width(), 1));
    painter->setClipping(false);

    // Titre centré, raccourci s'il touche les boutons.
    const qreal reserve = m_droite ? m_droite->geometry().width() + 2 * MARGE : 2 * MARGE;
    const QRectF zone = barre.adjusted(reserve, 0, -reserve, 0);
    const QFont police = settings()->font();
    const QString titre = QFontMetricsF(police).elidedText(w->caption(), Qt::ElideRight, zone.width());
    painter->setFont(police);
    painter->setPen(actif ? TEXTE_ACTIF : TEXTE_INACTIF);
    painter->drawText(zone, Qt::AlignCenter | Qt::TextSingleLine, titre);

    painter->restore();

    if (m_droite) {
        m_droite->paint(painter, repaintArea);
    }
}

// --- Boutons ------------------------------------------------------------------
Bouton::Bouton(KDecoration3::DecorationButtonType type, Decoration *decoration, QObject *parent)
    : KDecoration3::DecorationButton(type, decoration, parent)
{
    setGeometry(QRectF(0, 0, BOUTON, BOUTON));
    // Les symboles s'affichent sur tous les boutons dès que l'un est survolé.
    connect(this, &KDecoration3::DecorationButton::hoveredChanged, decoration, [decoration] {
        decoration->update(decoration->titleBar());
    });
}

KDecoration3::DecorationButton *Bouton::creer(KDecoration3::DecorationButtonType type,
                                              KDecoration3::Decoration *decoration,
                                              QObject *parent)
{
    switch (type) {
    case KDecoration3::DecorationButtonType::Minimize:
    case KDecoration3::DecorationButtonType::Maximize:
    case KDecoration3::DecorationButtonType::Close:
        return new Bouton(type, static_cast<Decoration *>(decoration), parent);
    default:
        return nullptr;   // autres boutons non proposés par Entraille
    }
}

void Bouton::paint(QPainter *painter, const QRectF &repaintArea)
{
    Q_UNUSED(repaintArea)
    if (!isVisible()) {
        return;
    }
    auto *deco = static_cast<Decoration *>(decoration());
    const bool actif = deco->window()->isActive();
    const bool survol = deco->survolBoutons();
    const QRectF r = geometry();

    QColor couleur;
    switch (type()) {
    case KDecoration3::DecorationButtonType::Close:
        couleur = ROUGE;
        break;
    case KDecoration3::DecorationButtonType::Minimize:
        couleur = ORANGE;
        break;
    default:
        couleur = VERT;
        break;
    }
    if (!isEnabled()) {
        couleur = GRIS_DESACTIVE;
    } else if (!actif && !survol) {
        couleur = GRIS_INACTIF;
    }
    if (isPressed()) {
        couleur = couleur.darker(125);
    }

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(QPen(QColor(0, 0, 0, 64), 1));
    painter->setBrush(couleur);
    painter->drawEllipse(r.adjusted(0.5, 0.5, -0.5, -0.5));

    // Symbole au survol (géométrie du module entraille-fenetres, boîte de 14 px).
    if (survol && isEnabled()) {
        painter->translate(r.topLeft());
        painter->scale(r.width() / 14.0, r.height() / 14.0);
        QPen trait(GLYPHE, 1.4, Qt::SolidLine, Qt::RoundCap);
        switch (type()) {
        case KDecoration3::DecorationButtonType::Close:
            painter->setPen(trait);
            painter->drawLine(QPointF(3.8, 3.8), QPointF(10.2, 10.2));
            painter->drawLine(QPointF(10.2, 3.8), QPointF(3.8, 10.2));
            break;
        case KDecoration3::DecorationButtonType::Minimize:
            painter->setPen(trait);
            painter->drawLine(QPointF(3.2, 7), QPointF(10.8, 7));
            break;
        default: {
            painter->setPen(Qt::NoPen);
            painter->setBrush(GLYPHE);
            QPolygonF a, b;
            if (isChecked()) {   // agrandie : triangles vers l'intérieur (restaurer)
                a << QPointF(6.5, 6.5) << QPointF(3.4, 6.5) << QPointF(6.5, 3.4);
                b << QPointF(7.5, 7.5) << QPointF(10.6, 7.5) << QPointF(7.5, 10.6);
            } else {             // triangles vers l'extérieur (agrandir)
                a << QPointF(3.4, 3.4) << QPointF(8, 3.4) << QPointF(3.4, 8);
                b << QPointF(10.6, 10.6) << QPointF(6, 10.6) << QPointF(10.6, 6);
            }
            painter->drawPolygon(a);
            painter->drawPolygon(b);
            break;
        }
        }
    }
    painter->restore();
}

} // namespace Entraille

#include "entraille.moc"
