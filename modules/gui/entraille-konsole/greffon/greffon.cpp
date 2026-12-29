// Greffon Konsole « Entraille » : barre d'outils sans texte, avec les boutons de fenêtre du thème à droite.
//
// Aucun en-tête de Konsole n'est utilisé (il n'en est pas fourni) : Konsole charge le fichier, qui accroche un filtre à
// l'application, puis Konsole l'écarte parce que ce n'est pas une fabrique KDE (un avertissement dans le journal). Tout le
// reste passe par Qt. Une autre version de Konsole ignore le fichier : la fenêtre garde alors sa barre de titre.
//
// Le titre de la fenêtre reçoit une marque invisible : la décoration Entraille retire sa barre de titre aux fenêtres qui
// la portent (entraille-decoration, « fusionnee() »). Les boîtes de dialogue, sans marque, gardent la leur.
#include "theme.h"

#include <QApplication>
#include <QEvent>
#include <QMainWindow>
#include <QMouseEvent>
#include <QPainter>
#include <QStyleHints>
#include <QToolBar>
#include <QWindow>

namespace
{
const QChar MARQUE(0x2060);
const QString NOM_BARRE = QStringLiteral("entrailleBoutons");

void basculerAgrandie(QWidget *fenetre)
{
    if (fenetre->isMaximized()) {
        fenetre->showNormal();
    } else {
        fenetre->showMaximized();
    }
}

// Réduire, agrandir, fermer : mêmes couleurs, tailles, ordre et symboles que entraille-decoration.
class Boutons : public QWidget
{
public:
    explicit Boutons(QWidget *parent)
        : QWidget(parent)
    {
        setObjectName(QStringLiteral("entrailleRonds"));
        setMouseTracking(true);
        setMinimumWidth(3 * BOUTON + 2 * ECART + 2 * MARGE);
        setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
    }

protected:
    QRectF rond(int i) const
    {
        // Au même écart du bord de la fenêtre que sur les autres, quelles que soient les marges de la barre d'outils.
        const int bord = mapFrom(window(), QPoint(window()->width(), 0)).x() - MARGE;
        return QRectF(bord - (3 - i) * BOUTON - (2 - i) * ECART, (height() - BOUTON) / 2.0, BOUTON, BOUTON);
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

class Habillage : public QObject
{
public:
    Habillage()
        : QObject(qApp)
    {
        qApp->installEventFilter(this);
    }

    bool eventFilter(QObject *objet, QEvent *e) override
    {
        switch (e->type()) {
        case QEvent::Show:
        case QEvent::WindowTitleChange:
            if (auto *fenetre = qobject_cast<QMainWindow *>(objet); fenetre && fenetre->inherits("Konsole::MainWindow")) {
                if (!fenetre->findChild<QToolBar *>(NOM_BARRE)) {
                    habiller(fenetre);
                }
                if (!fenetre->windowTitle().endsWith(MARQUE)) {
                    fenetre->setWindowTitle(fenetre->windowTitle() + MARQUE);
                }
            }
            return false;
        case QEvent::MouseButtonPress:
        case QEvent::MouseMove:
        case QEvent::MouseButtonRelease:
        case QEvent::MouseButtonDblClick:
            // Les événements non pris par un bouton remontent jusqu'à la barre d'outils.
            if (auto *barre = qobject_cast<QToolBar *>(objet); barre && barre->window()->findChild<QToolBar *>(NOM_BARRE)) {
                return deplacer(barre->window(), static_cast<QMouseEvent *>(e));
            }
            return false;
        default:
            return false;
        }
    }

private:
    void habiller(QMainWindow *fenetre)
    {
        const auto barres = fenetre->findChildren<QToolBar *>();
        for (QToolBar *b : barres) {
            b->setToolButtonStyle(Qt::ToolButtonIconOnly);
        }
        auto *barre = new QToolBar(fenetre);
        barre->setObjectName(NOM_BARRE);
        barre->setMovable(false);
        barre->setContextMenuPolicy(Qt::PreventContextMenu);
        barre->toggleViewAction()->setVisible(false);   // pas dans la liste des barres à masquer
        barre->addWidget(new Boutons(barre));
        fenetre->addToolBar(Qt::TopToolBarArea, barre);
    }

    // Vide d'une barre d'outils : glisser déplace la fenêtre, double-clic l'agrandit.
    bool deplacer(QWidget *fenetre, QMouseEvent *e)
    {
        switch (e->type()) {
        case QEvent::MouseButtonPress:
            m_glisse = e->button() == Qt::LeftButton;
            m_depart = e->globalPosition();
            return m_glisse;
        case QEvent::MouseMove:
            if (m_glisse && (e->buttons() & Qt::LeftButton)
                && (e->globalPosition() - m_depart).manhattanLength() >= QGuiApplication::styleHints()->startDragDistance()) {
                m_glisse = false;
                fenetre->windowHandle()->startSystemMove();
                return true;
            }
            return m_glisse;
        case QEvent::MouseButtonDblClick:
            m_glisse = false;
            if (e->button() != Qt::LeftButton) {
                return false;
            }
            basculerAgrandie(fenetre);
            return true;
        default:
            m_glisse = false;
            return false;
        }
    }

    bool m_glisse = false;
    QPointF m_depart;
};
} // namespace

class Greffon : public QObject
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID "org.kde.KPluginFactory" FILE "metadata.json")

public:
    Greffon()
    {
        new Habillage;   // appartient à l'application : KDE détruit ce greffon-ci aussitôt
    }
};

#include "greffon.moc"
