// La barre du haut ne réserve aucune place : une fenêtre flottante peut monter jusqu'au bord de l'écran, derrière
// les bulles de l'îlot. Seules les fenêtres agrandies doivent rester sous la barre étendue : ce script les y pose.
const VERTICAL = 1;     // MaximizeMode : 1 vertical, 2 horizontal, 3 complet
const modes = new Map();

// Bas de la barre du haut (panneau de Plasma) sur l'écran de la fenêtre ; haut de l'écran s'il n'y en a pas.
function basBarre(ecran) {
    const e = ecran.geometry;
    let bas = e.y;
    workspace.windowList().forEach(p => {
        const g = p.frameGeometry;
        if (p.dock && g.y === e.y && g.x >= e.x && g.x < e.x + e.width && g.width >= e.width / 2 && g.height < e.height / 4) {
            bas = Math.max(bas, g.y + g.height);
        }
    });
    return bas;
}
function poser(w) {
    const mode = modes.get(w) || 0;
    if (!(mode & VERTICAL) || w.fullScreen || w.deleted || !w.output) {
        return;
    }
    const zone = workspace.clientArea(KWin.MaximizeArea, w);
    const haut = Math.max(zone.y, basBarre(w.output));
    const g = w.frameGeometry;
    const x = mode === 3 ? zone.x : g.x;
    const largeur = mode === 3 ? zone.width : g.width;
    const hauteur = zone.y + zone.height - haut;
    if (g.x !== x || g.y !== haut || g.width !== largeur || g.height !== hauteur) {
        w.frameGeometry = { x: x, y: haut, width: largeur, height: hauteur };
    }
}
function suivre(w) {
    // Barre arrivée après les fenêtres (ouverture de session, Plasma relancé) ou changée de taille.
    if (w.dock) {
        const toutes = () => modes.forEach((mode, f) => poser(f));
        w.frameGeometryChanged.connect(toutes);
        toutes();
        return;
    }
    if (!w.normalWindow) {
        return;
    }
    if (w.maximizeMode !== undefined) {
        modes.set(w, w.maximizeMode);
    }
    // Aussitôt l'agrandissement décidé, avant que la fenêtre reçoive sa taille : elle ne se dessine qu'une fois.
    w.maximizedAboutToChange.connect(mode => {
        modes.set(w, mode);
        if (mode === 3) {
            const attente = new QTimer();
            attente.singleShot = true;
            attente.interval = 0;
            attente.timeout.connect(() => poser(w));
            attente.start();
        }
    });
    w.maximizedChanged.connect(() => poser(w));
    // Écran ou zone de travail modifiés : KWin remet la fenêtre tout en haut.
    w.frameGeometryChanged.connect(() => {
        if (modes.get(w) && w.output && w.frameGeometry.y < basBarre(w.output)) {
            poser(w);
        }
    });
    poser(w);
}
workspace.windowList().forEach(suivre);
workspace.windowAdded.connect(suivre);
workspace.windowRemoved.connect(w => modes.delete(w));
