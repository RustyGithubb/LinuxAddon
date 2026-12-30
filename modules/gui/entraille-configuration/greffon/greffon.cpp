// Configuration du système sans barre de titre (boutons de fenêtre dans l'en-tête), et boutons « Appliquer », « Réinitialiser »…
// posés par-dessus la page.
// KDE les range dans une barre (QDialogButtonBox) sous la page, dans la mise en page de ModuleView : ici, elle en est retirée et
// placée au premier plan, en bas. Les pages à l'ancienne (widgets) ne peuvent pas réserver la place : la barre y reste sous la page.
// Classes de KDE cherchées par leur nom : si elles changent, rien n'est déplacé.
#include <QApplication>
#include <QBoxLayout>
#include <QDialogButtonBox>
#include <QEvent>
#include <QLinearGradient>
#include <QMouseEvent>
#include <QPainter>
#include <QQuickItem>
#include <QQuickWidget>
#include <QQuickWindow>
#include <QPushButton>
#include <QQmlExtensionPlugin>
#include <qqml.h>
#include <QStyleHints>
#include <QTimer>
#include <QWindow>

#include "theme.h"

namespace
{
const QChar MARQUE(0x2060);
constexpr int ENTETE = 46;   // hauteur de l'en-tête de KDE

void basculerAgrandie(QWidget *fenetre)
{
    if (fenetre->isMaximized()) {
        fenetre->showNormal();
    } else {
        fenetre->showMaximized();
    }
}

// Réduire, agrandir, fermer : mêmes couleurs, tailles, ordre et symboles que entraille-decoration (repris d'entraille-konsole).
class Boutons : public QWidget
{
public:
    explicit Boutons(QWidget *parent)
        : QWidget(parent)
    {
        setObjectName(QStringLiteral("entrailleRonds"));
        setMouseTracking(true);
        resize(3 * BOUTON + 2 * ECART + 2 * MARGE, ENTETE);
    }

protected:
    QRectF rond(int i) const
    {
        return QRectF(width() - MARGE - (3 - i) * BOUTON - (2 - i) * ECART, (height() - BOUTON) / 2.0, BOUTON, BOUTON);
    }
    int sous(const QPointF &p) const
    {
        for (int i = 0; i < 3; ++i) {
            if (rond(i).adjusted(-ECART / 2.0, -ECART / 2.0, ECART / 2.0, ECART / 2.0).contains(p)) {
                return i;
            }
        }
        return -1;
    }
    void survoler(int i)
    {
        if (i != m_survol) {
            m_survol = i;
            update();
        }
    }

    void mouseMoveEvent(QMouseEvent *e) override
    {
        survoler(sous(e->position()));
        if (m_appui < 0) {
            e->ignore();   // glisser : déplacement de la fenêtre (Habillage)
        }
    }
    void leaveEvent(QEvent *) override
    {
        survoler(-1);
    }
    void mousePressEvent(QMouseEvent *e) override
    {
        m_appui = e->button() == Qt::LeftButton ? sous(e->position()) : -1;
        if (m_appui < 0) {
            e->ignore();
        }
        update();
    }
    void mouseDoubleClickEvent(QMouseEvent *e) override
    {
        mousePressEvent(e);
    }
    void mouseReleaseEvent(QMouseEvent *e) override
    {
        const int i = m_appui;
        m_appui = -1;
        update();
        if (i < 0) {
            e->ignore();
            return;
        }
        if (sous(e->position()) != i) {
            return;
        }
        if (i == 0) {
            window()->showMinimized();
        } else if (i == 1) {
            basculerAgrandie(window());
        } else {
            window()->close();   // peut détruire la fenêtre : rien après
        }
    }
    void changeEvent(QEvent *e) override
    {
        if (e->type() == QEvent::ActivationChange) {
            update();
        }
        QWidget::changeEvent(e);
    }

    void paintEvent(QPaintEvent *) override
    {
        QPainter p(this);
        p.setRenderHint(QPainter::Antialiasing);
        const QColor couleurs[] = {ORANGE, VERT, ROUGE};
        for (int i = 0; i < 3; ++i) {
            QColor couleur = isActiveWindow() || m_survol >= 0 ? couleurs[i] : GRIS_INACTIF;
            if (m_appui == i) {
                couleur = couleur.darker(125);
            }
            p.save();
            p.setPen(QPen(QColor::fromRgbF(0, 0, 0, BORD_ALPHA), 1));
            p.setBrush(couleur);
            p.drawEllipse(rond(i).adjusted(0.5, 0.5, -0.5, -0.5));
            if (m_survol >= 0) {
                p.translate(rond(i).topLeft());
                p.scale(BOUTON / 14.0, BOUTON / 14.0);
                symbole(p, i);
            }
            p.restore();
        }
    }
    void symbole(QPainter &p, int i) const
    {
        p.setPen(QPen(GLYPHE, 1.4, Qt::SolidLine, Qt::RoundCap));
        if (i == 0) {
            p.drawLine(QPointF(3.2, 7), QPointF(10.8, 7));
        } else if (i == 2) {
            p.drawLine(QPointF(3.8, 3.8), QPointF(10.2, 10.2));
            p.drawLine(QPointF(10.2, 3.8), QPointF(3.8, 10.2));
        } else {
            p.setPen(Qt::NoPen);
            p.setBrush(GLYPHE);
            if (window()->isMaximized()) {   // triangles vers l'intérieur (restaurer)
                p.drawPolygon(QPolygonF({{6.5, 6.5}, {3.4, 6.5}, {6.5, 3.4}}));
                p.drawPolygon(QPolygonF({{7.5, 7.5}, {10.6, 7.5}, {7.5, 10.6}}));
            } else {                         // vers l'extérieur (agrandir)
                p.drawPolygon(QPolygonF({{3.4, 3.4}, {8, 3.4}, {3.4, 8}}));
                p.drawPolygon(QPolygonF({{10.6, 10.6}, {6, 10.6}, {10.6, 6}}));
            }
        }
    }

private:
    int m_survol = -1;
    int m_appui = -1;
};

// Fenêtre sans barre de titre : elle porte la marque invisible que lit la décoration Entraille (« fusionnee() »), les boutons sont
// posés à droite de l'en-tête, et le vide de l'en-tête la déplace. Les boîtes de dialogue, sans marque, gardent leur barre.
class Fenetre : public QObject
{
public:
    explicit Fenetre()
        : QObject(qApp)
    {
        const auto fenetres = QApplication::topLevelWidgets();
        for (QWidget *f : fenetres) {
            habiller(f);
        }
        qApp->installEventFilter(this);
    }

    bool eventFilter(QObject *objet, QEvent *e) override
    {
        switch (e->type()) {
        case QEvent::Show:
        case QEvent::WindowTitleChange:
            habiller(qobject_cast<QWidget *>(objet));
            return false;
        case QEvent::Resize:
            if (m_boutons && objet == m_boutons->parent()) {
                ranger();
            }
            return false;
        case QEvent::MouseButtonPress:
        case QEvent::MouseMove:
        case QEvent::MouseButtonRelease:
        case QEvent::MouseButtonDblClick:
            return souris(qobject_cast<QWidget *>(objet), static_cast<QMouseEvent *>(e));
        default:
            return false;
        }
    }

private:
    void habiller(QWidget *f)
    {
        if (!f || !f->isWindow() || !f->inherits("SettingsBase")) {
            return;
        }
        if (!m_boutons) {
            m_boutons = new Boutons(f);
            m_boutons->show();
            ranger();
        }
        if (!f->windowTitle().endsWith(MARQUE)) {
            f->setWindowTitle(f->windowTitle() + MARQUE);
        }
    }

    void ranger()
    {
        m_boutons->move(m_boutons->parentWidget()->width() - m_boutons->width(), 0);
        m_boutons->raise();
    }

    // La page reçoit d'abord le clic ; s'il tombe dans l'en-tête et que rien ne le prend, il sert à la fenêtre.
    bool souris(QWidget *w, QMouseEvent *e)
    {
        if (m_relais || !m_boutons || !w || w->window() != m_boutons->parentWidget() || w == m_boutons) {
            return false;
        }
        QWidget *fenetre = w->window();
        if (e->type() == QEvent::MouseMove) {
            if (m_glisse && (e->buttons() & Qt::LeftButton)
                && (e->globalPosition() - m_depart).manhattanLength() >= QGuiApplication::styleHints()->startDragDistance()) {
                m_glisse = false;
                fenetre->windowHandle()->startSystemMove();
                return true;
            }
            return m_glisse;
        }
        if (e->type() == QEvent::MouseButtonRelease) {
            m_glisse = false;
            return false;
        }
        const bool entete = w->mapTo(fenetre, e->position()).y() < ENTETE
            && (w->inherits("QQuickWidget") || w->inherits("CustomTitle"));
        if (!entete || e->button() != Qt::LeftButton) {
            return false;
        }
        m_relais = true;
        QCoreApplication::sendEvent(w, e);
        m_relais = false;
        // Une page dit toujours prendre le clic : seul compte l'élément (bouton, champ) qui le retient.
        if (auto *page = qobject_cast<QQuickWidget *>(w); page && page->quickWindow()->mouseGrabberItem()) {
            return true;
        }
        e->accept();
        if (e->type() == QEvent::MouseButtonDblClick) {
            m_glisse = false;
            basculerAgrandie(fenetre);
        } else {
            m_glisse = true;
            m_depart = e->globalPosition();
        }
        return true;
    }

    Boutons *m_boutons = nullptr;
    bool m_relais = false;
    bool m_glisse = false;
    QPointF m_depart;
};
} // namespace

// Sous les boutons, la page se fond dans sa propre couleur : pas de texte coupé entre eux. Laisse passer les clics.
class Fondu : public QWidget
{
public:
    explicit Fondu(QWidget *parent)
        : QWidget(parent)
    {
        setAttribute(Qt::WA_TransparentForMouseEvents);
        setFocusPolicy(Qt::NoFocus);
        hide();
    }

protected:
    void paintEvent(QPaintEvent *) override
    {
        const QColor plein(QStringLiteral(FOND_PAGE));
        QColor vide = plein;
        vide.setAlpha(0);
        QLinearGradient d(0, 0, 0, height());
        d.setColorAt(0, vide);
        d.setColorAt(0.45, plein);
        QPainter(this).fillRect(rect(), d);
    }
};

constexpr int BORD = 18;   // entre les boutons et les bords de la page

class Flottant : public QObject
{
    Q_OBJECT
public:
    Flottant(QWidget *vue, QDialogButtonBox *barre)
        : QObject(vue), m_vue(vue), m_barre(barre), m_fondu(new Fondu(vue))
    {
        m_attente.setSingleShot(true);
        m_attente.setInterval(0);
        connect(&m_attente, &QTimer::timeout, this, &Flottant::placer);
        vue->installEventFilter(this);
        barre->installEventFilter(this);
        placer();
    }

    bool eventFilter(QObject *objet, QEvent *e) override
    {
        switch (e->type()) {
        case QEvent::Resize:
            if (objet == m_vue) {
                placer();
            }
            break;
        case QEvent::ContentsRectChange:   // le style de KDE remet sa propre marge à la barre
        case QEvent::LayoutRequest:
        case QEvent::ChildAdded:
        case QEvent::ChildRemoved:
        case QEvent::Show:
            m_attente.start();
            break;
        case QEvent::Paint:
            if (objet == m_barre && m_flotte) {
                peindre();
            }
            break;
        default:
            break;
        }
        return false;
    }

private:
    bool pageQml() const
    {
        const auto enfants = m_vue->findChildren<QWidget *>();
        for (const QWidget *w : enfants) {
            if (w->inherits("QmlConfigModuleWidget") && w->isVisibleTo(m_vue)) {
                return true;
            }
        }
        return false;
    }

    // Mise en page qui contient directement la barre (elle peut être imbriquée).
    static QBoxLayout *contenant(QLayout *racine, QWidget *barre)
    {
        if (!racine) {
            return nullptr;
        }
        for (int i = 0; i < racine->count(); ++i) {
            QLayoutItem *element = racine->itemAt(i);
            if (element->widget() == barre) {
                return qobject_cast<QBoxLayout *>(racine);
            }
            if (QBoxLayout *trouve = contenant(element->layout(), barre)) {
                return trouve;
            }
        }
        return nullptr;
    }

    void placer()
    {
        const bool flotte = pageQml();
        if (!m_barre->contentsMargins().isNull()) {
            m_barre->setContentsMargins(0, 0, 0, 0);
        }
        const QMargins marges(BORD, 8, BORD, BORD - 2);   // aligné sur le titre et les réglages
        if (QLayout *rangee = m_barre->layout(); rangee && rangee->contentsMargins() != marges) {
            rangee->setContentsMargins(marges);
            rangee->setSpacing(10);
        }
        if (flotte && !m_flotte) {
            m_pile = contenant(m_vue->layout(), m_barre);
            if (!m_pile) {
                return;
            }
            m_place = m_pile->indexOf(m_barre);
            m_flotte = true;
            m_pile->removeWidget(m_barre);
        } else if (!flotte && m_flotte) {
            m_flotte = false;
            m_barre->clearMask();
            m_fondu->hide();
            m_pile->insertWidget(m_place, m_barre);
        }
        if (!m_flotte) {
            return;
        }
        m_vue->layout()->activate();   // la page prend la place libérée
        // KDE marque ses pages « toujours devant » : elles cacheraient la barre et les boutons de fenêtre.
        const auto widgets = m_vue->findChildren<QWidget *>();
        for (QWidget *w : widgets) {
            if (w->inherits("QQuickWidget") && w->testAttribute(Qt::WA_AlwaysStackOnTop)) {
                w->setAttribute(Qt::WA_AlwaysStackOnTop, false);
                w->update();
                m_vue->window()->update();   // sinon la page reste vide jusqu'au prochain redessin
            }
        }
        if (boutons().isEmpty()) {   // rien à poser par-dessus la page
            m_fondu->hide();
            m_barre->lower();
            return;
        }
        const int h = m_barre->sizeHint().height();
        m_barre->setGeometry(0, m_vue->height() - h, m_vue->width(), h);
        if (m_barre->layout()) {
            m_barre->layout()->activate();
        }
        // Seuls les boutons reçoivent les clics : entre eux, c'est la page.
        QRegion zone;
        for (const QPushButton *b : boutons()) {
            zone += b->geometry();
        }
        m_barre->setMask(zone);
        const int fondu = h + 20;
        m_fondu->setGeometry(0, m_vue->height() - fondu, m_vue->width(), fondu);
        m_fondu->show();
        m_fondu->raise();
        m_barre->raise();
        m_barre->update();
    }

    QList<QPushButton *> boutons() const
    {
        QList<QPushButton *> liste;
        const auto tous = m_barre->findChildren<QPushButton *>(Qt::FindDirectChildrenOnly);
        for (QPushButton *b : tous) {
            if (b->isVisibleTo(m_barre)) {
                liste << b;
            }
        }
        return liste;
    }

    // Fond plein sous chaque bouton : le style les dessine translucides, la page se lirait à travers.
    void peindre()
    {
        QPainter p(m_barre);
        p.setRenderHint(QPainter::Antialiasing);
        p.setPen(Qt::NoPen);
        for (const QPushButton *b : boutons()) {
            p.setBrush(QColor(b->isEnabled() ? QStringLiteral(FOND_BOUTON) : QStringLiteral(FOND_PAGE)));
            p.drawRoundedRect(b->geometry(), RAYON_BOUTON, RAYON_BOUTON);
        }
    }

    QWidget *m_vue;
    QDialogButtonBox *m_barre;
    Fondu *m_fondu;
    QTimer m_attente;
    QBoxLayout *m_pile = nullptr;
    int m_place = 0;
    bool m_flotte = false;
};

class EntrailleConfiguration : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override
    {
        qmlRegisterModule(uri, 1, 0);   // sans type déclaré, QML dirait le module absent
    }

    void initializeEngine(QQmlEngine *, const char *) override
    {
        static bool fait = false;
        if (fait || !qobject_cast<QApplication *>(QCoreApplication::instance())) {
            return;
        }
        fait = true;
        qunsetenv("QML_IMPORT_PATH");   // déjà lu : les applis lancées d'ici gardent les composants de KDE
        new Fenetre;
        QTimer::singleShot(0, qApp, [] {
            const auto widgets = QApplication::allWidgets();
            for (QWidget *w : widgets) {
                if (!w->inherits("ModuleView")) {
                    continue;
                }
                if (auto *barre = w->findChild<QDialogButtonBox *>(QString(), Qt::FindDirectChildrenOnly)) {
                    new Flottant(w, barre);
                }
            }
        });
    }
};

#include "greffon.moc"
