# Guide utilisateur de kYNEDIT

Version 1.1.0, macOS 14 ou plus (Apple Silicon). kYNEDIT parcourt, annote, copie et convertit des rushes, puis les envoie à DaVinci Resolve, Final Cut Pro ou Premiere Pro. L'interface est en français, anglais, espagnol ou italien selon la langue du système.

L'Atelier, les formats DNxHR et DNxHD, le rewrap et l'assemblage demandent ffmpeg (par Homebrew, par exemple).

## Explorer un dossier

![Explorateur](img/explorer-fr.png)

Cliquez sur « Ouvrir un dossier » ou choisissez un dossier dans la barre de gauche. La case « Inclure les sous-dossiers » montre ou non leur contenu. Les clips s'affichent en grille ou en liste.

- La recherche porte sur le début des mots du nom, sur les mots-clés et sur les commentaires.
- Les filtres : résolution, cadence, note minimale, couleur d'étiquette.
- Survolez une vignette de gauche à droite pour parcourir le plan.
- Clic : un clip. ⌘ clic : ajouter ou retirer. ⇧ clic : une plage. Double-clic : plein écran.
- Clic droit : Atelier, Convertir, file d'export, envoi au montage, note, étiquette, renommage, shotlist, Finder, copie du chemin.

## Annoter

| Touche | Action |
|---|---|
| 1 à 5 | note en étoiles (0 efface) |
| 6, 7, 8 | Validé, À revoir, Rejeté |
| Espace, J, K, L | lecture, arrière, pause, avant |
| ← → | une image (⇧ : dix) |
| I, O, M | entrée, sortie, marqueur |
| ⌘F, Échap | plein écran, fermer |

Les mots-clés et le commentaire se saisissent à droite. « Créer sous-clip » garde la plage entre entrée et sortie. Le bouton LUT applique un fichier .cube à l'aperçu. Vos fichiers ne sont pas modifiés : tout reste dans le catalogue.

## Sortir les clips

- Les boutons DaVinci Resolve, Final Cut Pro et Premiere Pro écrivent un fichier FCPXML ou XML avec sous-clips, marqueurs, mots-clés et notes. L'import dans Premiere Pro n'a pas encore été essayé.
- « Renommer… » change le nom des fichiers sur le disque. Variables : `{name} {n} {reel} {date} {res} {fps} {tc}`.
- « Shotlist (CSV) » et « Images des marqueurs » écrivent dans le dossier de sortie, sans écraser un fichier existant.

## L'Atelier

![Atelier](img/atelier-fr.png)

L'Atelier coupe sans réencoder. Glissez-y des vidéos ou envoyez-les depuis l'Explorateur, posez l'entrée (I) et la sortie (O), puis :

- ↩ ajoute le passage à la liste d'export ;
- ⌘S exporte le passage courant, ⇧⌘S toute la liste ;
- ↑ et ↓ changent de clip ;
- « Image » enregistre l'image affichée, « Audio seul » copie la piste son.

Sans réencodage, le début se cale sur l'image clé précédente. « Remplacer les fichiers d'origine » écrase les originaux après confirmation, sans retour possible ; les marqueurs et sous-clips gardent leurs anciens temps.

## Convertir

![Convertir](img/convert-fr.png)

Ajoutez des clips ou des dossiers, choisissez un préréglage (montage, proxys, Avid, diffusion, rushes, caméras) ou réglez vous-même : codec, conteneur, taille, cadence, conversion log vers Rec.709, LUT, pistes audio, incrustations, modèle de nom, fichier ALE, assemblage en un seul fichier. « Enregistrer » garde vos réglages sous un nom.

- Un clip qui a des sous-clips donne un fichier par sous-clip.
- En H.264 et H.265, le son sort en stéréo au plus. ProRes garde jusqu'à 8 canaux par piste.
- DNxHD exige du 1080p.

## Exports

![Exports](img/exports-fr.png)

La file montre l'état et la vitesse de chaque tâche, que l'on peut annuler, relancer ou afficher dans le Finder. Elle reprend au lancement suivant. L'Explorateur propose aussi un export rapide en ProRes 422 HQ, H.264 ou H.265. Dossier de sortie par défaut : Vidéos/kYNEDIT.

## Copier une carte

![Copier](img/offload-fr.png)

Choisissez la source puis une à quatre destinations. Un dossier au nom de la source est créé dans chacune. Chaque copie est relue et comparée par somme MD5 avant de prendre son nom définitif. La copie incrémentale saute les fichiers de même taille et de même date. Une liste MHL est écrite à côté du dossier.

Une destination placée dans la source, ou qui la contient, est refusée. Les fichiers cachés ne sont pas copiés. Lisez le bilan avant de formater une carte.

## Performances et réglages

L'onglet Performances affiche la puce, la mémoire, les disques et le nombre de tâches en parallèle ; le banc d'essai ajuste ce nombre. Les réglages (⌘,) concernent les mises à jour : une recherche par jour, installation quand aucun export ni copie ne tourne.

Le catalogue, les préréglages et la file d'export sont dans `~/Library/Application Support/kYNEDIT`.

## Limites

- Blackmagic RAW et RED R3D sont lus par les SDK des fabricants. ARRIRAW et Canon RAW sont listés seulement.
- kYNEDIT n'est ni certifié ni approuvé par RED ou Blackmagic Design.

## Licence

Code source sous licence MIT. L'appli compilée est soumise à un contrat de licence (menu kYNEDIT). Soutien facultatif : https://github.com/sponsors/starbudweiser
