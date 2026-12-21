// Matière « verre » : zone floutée par KWin (greffon org.entraille.verre, module entraille-verre).
// Chargée par un Loader : sans greffon, le chargement échoue sans rien casser (teinte translucide seule).
import QtQuick
import org.entraille.verre

ZoneVerre {
    saturation: 1 + Style.fondSaturation
}
