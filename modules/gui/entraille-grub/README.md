# entraille-grub

Menu de démarrage GRUB masqué : le PC passe directement à l'écran noir de `entraille-demarrage`.

- **Afficher le menu** (choisir un autre noyau) : appuyer plusieurs fois sur Échap dès l'allumage. GRUB attend une seconde.
- **Démarrage précédent non réussi : le menu revient tout seul**, 5 secondes. Un démarrage est réussi quand la session est restée
  ouverte 2 minutes ; redémarrer avant fait donc aussi revenir le menu, une fois.
- Depuis le bureau, menu affiché 60 s au prochain démarrage : `sudo grub2-editenv - set menu_show_once=1`.

Mécanisme de Rocky (`/etc/grub.d/12_menu_auto_hide`) : le module ne règle que la variable `menu_auto_hide`. `grub.cfg` et
`/etc/default/grub` ne sont pas modifiés.

## Installation
```
./install.sh     # sudo
./uninstall.sh   # sudo ; menu d'origine
```

## Dépendances
Aucune.

## Fichiers touchés
- `/boot/grub2/grubenv` : variable `menu_auto_hide`
- `/var/lib/linuxaddon/entraille-grub/origine` : valeur d'origine
