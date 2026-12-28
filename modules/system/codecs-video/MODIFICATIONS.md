# codecs-video : modifications du système

Rempli automatiquement par `install.sh` et `uninstall.sh`, d'après la liste des paquets avant et après.

## 2026-12-23 21:52 : installation

Paquets retirés :
- `libavcodec-free` 7.1.5-2.el10_3
- `libavfilter-free` 7.1.5-2.el10_3
- `libavformat-free` 7.1.5-2.el10_3
- `libavutil-free` 7.1.5-2.el10_3
- `libpostproc-free` 7.1.5-2.el10_3
- `libswresample-free` 7.1.5-2.el10_3
- `libswscale-free` 7.1.5-2.el10_3

Paquets ajoutés :
- `ffmpeg-libs` 7.1.6-1.el10
- `gpg-pubkey` db85ddd7-67a63d8b (clé de signature de RPM Fusion free, pas un logiciel)
- `vmaf-models` 3.0.0-2.el10_0
- `x264-libs` 0.164-16.20231001git31e19f92.el10
- `x265-libs` 4.1-2.el10

Vérifié juste après (2026-12-23) :
- décodeurs H.264 et HEVC présents ;
- `dnf check` : aucun problème de dépendances ;
- modules VLC (l'application VLC n'est pas installée), digiKam, Dragon, QtWebEngine et composants KDE : toujours installés, aucune bibliothèque manquante ;
- retour arrière simulé avec `dnf` : possible (non exécuté).
