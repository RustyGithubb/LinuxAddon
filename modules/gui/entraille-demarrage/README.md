# entraille-demarrage

Écran de démarrage et d'extinction (Plymouth) : **écran noir**, sans logo ni animation, jusqu'à l'écran de connexion.

- Mot de passe ou question du système : pilule de l'écran de verrouillage, aux deux tiers de la hauteur.
- Messages du système : une ligne en bas.
- **Échap** : détails texte de Plymouth.

## Installation
```
./install.sh     # sudo ; une à deux minutes
./uninstall.sh   # sudo ; écran d'origine
```
Visible au prochain démarrage. Noyaux installés ensuite : thème repris tout seul. Couleur `texte` lue à l'installation, volontairement pas reliée à Visceral Settings : relancer `install.sh`.

## Image de démarrage (initramfs)
L'écran s'affiche avant l'ouverture du disque : il est embarqué dans l'image du noyau en cours, qui doit être refaite.
1. Nouvelle image construite **à côté** de l'actuelle.
2. Contrôle : tous les pilotes et modules de l'actuelle, plus le thème. Sinon, l'actuelle est gardée.
3. Actuelle copiée en `/boot/initramfs-<noyau>.img.avant-entraille`, puis échange.

Les autres noyaux et l'entrée de secours ne sont pas touchés.

## Si le PC ne démarre pas
Dans le menu GRUB, au choix :
- choisir un **noyau plus ancien** ;
- touche `e`, ajouter `plymouth.enable=0` à la fin de la ligne `linux`, puis Ctrl+X ;
- touche `e`, ajouter `.avant-entraille` au nom de l'image sur la ligne `initrd`, puis Ctrl+X.

Puis lancer `./uninstall.sh`.

## Dépendances
- **`entraille-variables`** (requis) : couleur du texte ; lu dans le dépôt.
- Paquets `plymouth-plugin-script` et `plymouth-plugin-label` (dépôts Rocky), installés par `install.sh` et retirés par
  `uninstall.sh` s'il les a ajoutés.

## Fichiers touchés
- `/usr/share/plymouth/themes/entraille/`
- `/etc/plymouth/plymouthd.conf` (sauvegarde `.bak`)
- `/boot/initramfs-<noyau>.img` et sa copie `.avant-entraille`
- `/var/lib/linuxaddon/entraille-demarrage/` : réglage d'origine et paquets ajoutés
