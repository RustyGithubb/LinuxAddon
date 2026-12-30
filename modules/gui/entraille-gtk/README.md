# entraille-gtk

Applique le thème Entraille aux applis **GTK 3**, **GTK 4 / libadwaita** (applis GNOME) et **Flatpak**.

## Fonctionnement
- **Thème GTK : Breeze-Dark.** KDE écrit déjà la palette Entraille pour GTK
  (`~/.config/gtk-{3,4}.0/colors.css`) ; seul Breeze sait la lire. Le thème est changé
  par le service de KDE (`kded6` → `GtkConfig.setGtkTheme`), qui met à jour `settings.ini`, gsettings et xsettingsd.
- **Retouches Entraille** (`entraille-gtk3.css`, `entraille-gtk4.css`), copiées en
  `~/.config/gtk-{3,4}.0/entraille.css` et importées à la fin de `gtk.css` (après `colors.css`) :
  - GTK 3 : coins arrondis (6 px contrôles, 10 px menus), barres de titre aux couleurs Entraille, onglets en pastilles,
    cadres arrondis discrets, ligne choisie en bleu, trait fin à côté des titres (NVIDIA) ;
  - GTK 4 / libadwaita : palette Entraille par les variables de libadwaita (≥ 1.6) et ses couleurs nommées ;
    accent gris neutre au lieu du bleu ;
  - boutons des barres de titre GTK : ronds orange / vert / rouge du module `entraille-fenetres`,
    symbole sombre au survol, gris quand la fenêtre est inactive.
- **Service utilisateur** (`entraille-gtk.path` + `.service`, `garder-import.sh`) : KDE réécrit `gtk.css` à l'ouverture de session
  et enlève la ligne `@import 'entraille.css';` ; le service la remet dès que le fichier change.
- **Flatpak** : autorisation globale de lecture de `~/.config/gtk-3.0` et `gtk-4.0`
  (`flatpak override --user --filesystem=…:ro`) → les applis libadwaita en Flatpak prennent la palette.

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- Prévu avec `entraille-couleurs` (c'est lui qui fournit la palette de `colors.css`).
- Thème GTK Breeze (`/usr/share/themes/Breeze-Dark`, paquet de KDE), `kde-gtk-config`, `qdbus`.
- Pas de `sudo`.

## Fichiers touchés
- `~/.config/gtk-3.0/{gtk.css,entraille.css,settings.ini}`, `~/.config/gtk-4.0/{gtk.css,entraille.css,settings.ini}`
- `~/.config/systemd/user/entraille-gtk.{path,service}` et `~/.local/share/linuxaddon/entraille-gtk/garder-import.sh` (ajoutés)
- gsettings `org.gnome.desktop.interface gtk-theme`
- `~/.local/share/flatpak/overrides/global`
- Sauvegardes : `~/.local/state/linuxaddon/entraille-gtk/` (thème GTK d'origine, fichier Flatpak d'origine)

## Limites
- **Firefox** : ne prend que le mode sombre et quelques couleurs ; son interface se règle par
  `userChrome.css` (piste : module dédié).
- Applis **Flatpak GTK 3** : pas de thème Breeze-Dark dans leur environnement (il faudrait
  l'extension Flatpak `org.gtk.Gtk3theme.Breeze-Dark`).
- **Rider** (Java) et les applis Qt ne sont pas concernées.
- Applis GTK ouvertes : à relancer pour voir le changement.
