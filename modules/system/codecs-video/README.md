# codecs-video

Permet à Firefox de lire les vidéos **H.264 / HEVC** (X et beaucoup d'autres sites).

## Pourquoi
EPEL fournit des bibliothèques FFmpeg limitées (`lib*-free`), sans décodeur H.264 natif ni HEVC, et `noopenh264`,
une coquille vide. Le module les remplace par `ffmpeg-libs` (RPM Fusion), la version complète.
`libavcodec-freeworld`, qui s'ajoute sans rien remplacer, exige `libavcodec-free` ≥ 7.1.6 (EPEL : 7.1.5 au 23/12/2026).

## Dépendances
- **`sudo`** requis. À lancer sur l'hôte (pas dans un sandbox Flatpak).
- Dépôts EPEL et RPM Fusion free activés.

## Paquets touchés
- Retirés : `libavcodec-free`, `libavfilter-free`, `libavformat-free`, `libavutil-free`, `libpostproc-free`,
  `libswresample-free`, `libswscale-free`. `install.sh` s'arrête si `dnf` veut en retirer d'autres.
- Ajoutés : `ffmpeg-libs`, `x264-libs`, `x265-libs`, `vmaf-models`.
- Détail daté : `MODIFICATIONS.md`. Listes avant / après : `~/.local/state/linuxaddon/codecs-video/`.

## Limites
- Redémarrer Firefox (et les applis vidéo ouvertes) après installation.
- FFmpeg vient désormais de RPM Fusion : une mise à jour de Rocky / EPEL peut être bloquée quelque temps par `dnf`
  si les versions divergent. Ne pas la forcer avec `--allowerasing` sans lire la liste des paquets retirés.
- Ne concerne pas les contenus protégés (DRM) ni le décodage par la carte graphique.
