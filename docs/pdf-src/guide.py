"""kYNEDIT, document « Guide d'utilisation » (FR | EN)."""
from socle_pdf import *

d = Doc("guide", ("Guide d'utilisation", "User guide"), "cover-guide.jpg")
d.cover(("L'Explorateur, l'Atelier, la conversion, la copie vérifiée et les réglages.",
         "The Explorer, the Workshop, conversion, verified offload and settings."))
d.toc()

# 1
d.opener("1", ("Explorer un dossier", "Browsing a folder"),
         ("Ouvrir, chercher, filtrer.", "Open, search, filter."), "browse.jpg", ("Explorateur", "Explorer"))

d.add(title(("Explorateur", "Explorer"), ("La fenêtre", "The window")) +
      shot("explorer", ("Volumes et dossiers, grille des clips, informations et export à droite, lecteur en bas.",
                        "Volumes and folders, clip grid, details and export on the right, player at the bottom.")),
      ("Explorateur", "Explorer"))

d.add(title(("Explorateur", "Explorer"), ("Trouver un clip", "Finding a clip")) +
      steps([("Cliquez sur <b>Ouvrir un dossier</b> ou choisissez un dossier dans la barre de gauche.", "Click <b>Open a folder</b> or pick one in the left sidebar."),
             ("<b>Inclure les sous-dossiers</b>, en bas de la barre, montre ou non leur contenu.", "<b>Include subfolders</b>, at the bottom of the sidebar, shows or hides their content."),
             ("La recherche porte sur le début des mots du nom, sur les mots-clés et sur les commentaires.", "Search looks at word beginnings in names, and at keywords and comments."),
             ("Filtrez par résolution, cadence, note minimale ou couleur d'étiquette.", "Filter by resolution, frame rate, minimum rating or label colour.")]) +
      note(("Survolez une vignette de gauche à droite pour parcourir le plan. Un double-clic ouvre la vidéo en plein écran.",
            "Move the pointer across a thumbnail to skim the clip. Double-click opens the video full screen.")) +
      bullets([("Clic : un clip. ⌘ clic : ajouter ou retirer. ⇧ clic : une plage.", "Click: one clip. ⌘ click: add or remove. ⇧ click: a range."),
               ("Clic droit : Atelier, Convertir, file d'export, envoi au montage, renommage, shotlist, Finder, copie du chemin.",
                "Right-click: Workshop, Convert, export queue, send to the edit, rename, shotlist, Finder, copy path.")]),
      ("Explorateur", "Explorer"))

d.add(title(("Trier", "Sorting"), ("Annoter un clip", "Annotating a clip")) +
      table((["Touche", "Action"], ["Key", "Action"]),
            [(["1 à 5", "note en étoiles (0 efface)"], ["1 to 5", "star rating (0 clears)"]),
             (["6, 7, 8", "Validé, À revoir, Rejeté"], ["6, 7, 8", "Approved, To review, Rejected"]),
             (["Espace, J K L", "lecture, arrière, pause, avant"], ["Space, J K L", "play, reverse, pause, forward"]),
             (["← →", "une image (⇧ : dix)"], ["← →", "one frame (⇧: ten)"]),
             (["I, O, M", "entrée, sortie, marqueur"], ["I, O, M", "in, out, marker"]),
             (["⌘F, Échap", "plein écran, fermer"], ["⌘F, Esc", "full screen, close"])]) +
      text(["Les mots-clés et le commentaire se saisissent à droite. <b>Créer sous-clip</b> garde la plage entre entrée et sortie. Un fichier .cube s'applique à l'aperçu avec le bouton LUT.",
            "En plein écran, ← et → passent au clip voisin, les touches , et . avancent image par image."],
           ["Type keywords and a comment on the right. <b>Create subclip</b> keeps the range between in and out. The LUT button applies a .cube file to the preview.",
            "In full screen, ← and → go to the next clip and the , and . keys step one frame."]),
      ("Explorateur", "Explorer"))

d.add(title(("Sortir de l'Explorateur", "Getting clips out"), ("Montage, renommage, listes", "Editing, renaming, lists")) +
      h3(("Envoyer au logiciel de montage", "Send to your editing software")) +
      text(["Les boutons DaVinci Resolve, Final Cut Pro et Premiere Pro écrivent un fichier dans le dossier de sortie, avec sous-clips, marqueurs, mots-clés et notes. <b>Ouvrir dans</b> le transmet au logiciel. L'import dans Premiere Pro n'a pas encore été essayé."],
           ["The DaVinci Resolve, Final Cut Pro and Premiere Pro buttons write a file to the output folder, with subclips, markers, keywords and ratings. <b>Open in</b> hands it to the application. The Premiere Pro import has not been tested yet."]) +
      h3(("Renommer, shotlist, images", "Rename, shotlist, stills")) +
      bullets([("<b>Renommer</b> change le nom des fichiers sur le disque. Variables : {name} {n} {reel} {date} {res} {fps} {tc}.", "<b>Rename</b> changes the file names on disk. Variables: {name} {n} {reel} {date} {res} {fps} {tc}."),
               ("<b>Shotlist</b> écrit un tableau CSV des clips sélectionnés ou affichés.", "<b>Shotlist</b> writes a CSV table of the selected or displayed clips."),
               ("<b>Images des marqueurs</b> crée un JPEG par marqueur.", "<b>Marker stills</b> saves one JPEG per marker.")]) +
      note(("Ces fichiers ne remplacent jamais un fichier existant : un numéro est ajouté.", "These files never replace an existing one: a number is added.")),
      ("Explorateur", "Explorer"))

# 2
d.opener("2", ("L'Atelier", "The Workshop"),
         ("Couper sans réencoder, avec un grand lecteur.", "Cut without re-encoding, on a large player."),
         "trim.jpg", ("Atelier", "Workshop"), right=True)

d.add(title(("Atelier", "Workshop"), ("La fenêtre", "The window")) +
      shot("atelier", ("Le lecteur à gauche, les clips et la liste d'export à droite.", "The player on the left, clips and the export list on the right.")),
      ("Atelier", "Workshop"))

d.add(title(("Atelier", "Workshop"), ("Élaguer", "Trimming")) +
      steps([("Glissez des vidéos dans la fenêtre ou envoyez-les depuis l'Explorateur.", "Drop videos into the window or send them from the Explorer."),
             ("Posez l'entrée (I) et la sortie (O), ou déplacez les poignées.", "Set the in (I) and out (O) points, or drag the handles."),
             ("↩ ajoute le passage à la liste. ↑ et ↓ changent de clip.", "↩ adds the passage to the list. ↑ and ↓ change clips."),
             ("⌘S exporte le passage, ⇧⌘S exporte toute la liste.", "⌘S exports the passage, ⇧⌘S exports the whole list.")]) +
      note(("Sans réencodage, le début se cale sur l'image clé précédente.", "Without re-encoding, the start snaps to the previous keyframe.")) +
      text(["<b>Image</b> enregistre l'image affichée, <b>Audio seul</b> copie la piste son.",
            "<b>Remplacer les fichiers d'origine</b> écrase les originaux après confirmation, et ne peut pas être annulé. Les marqueurs et sous-clips gardent leurs anciens temps.",
            "L'Atelier a besoin de ffmpeg (par Homebrew, par exemple)."],
           ["<b>Still</b> saves the current frame, <b>Audio only</b> copies the sound track.",
            "<b>Replace the original files</b> overwrites the originals after a confirmation and cannot be undone. Markers and subclips keep their old times.",
            "The Workshop needs ffmpeg (from Homebrew, for example)."]),
      ("Atelier", "Workshop"))

# 3
d.opener("3", ("Convertir et exporter", "Converting and exporting"),
         ("Préréglages, réglages et file d'attente.", "Presets, settings and the queue."), "convert.jpg", ("Conversion", "Conversion"))

d.add(title(("Convertir", "Convert"), ("L'onglet", "The tab")) +
      shot("convert", ("Les sources, les réglages par sections et le bouton de conversion.", "Sources, settings by section and the convert button.")),
      ("Conversion", "Conversion"))

d.add(title(("Convertir", "Convert"), ("Les réglages", "The settings")) +
      table((["Section", "Contenu"], ["Section", "Contents"]),
            [(["Préréglages", "montage, proxys, Avid, diffusion, rushes, caméras, et les vôtres"], ["Presets", "editing, proxies, Avid, delivery, dailies, cameras, and yours"]),
             (["Format", "codec, conteneur, taille, cadence, bandes noires"], ["Format", "codec, wrapper, size, frame rate, black bars"]),
             (["Couleur", "log ARRI, Sony, Panasonic, Canon, Blackmagic ou RED vers Rec.709 ; LUT .cube"], ["Color", "ARRI, Sony, Panasonic, Canon, Blackmagic or RED log to Rec.709; .cube LUT"]),
             (["Audio", "toutes les pistes, la première ou aucune ; stéréo ou mono"], ["Audio", "all tracks, the first one or none; stereo or mono"]),
             (["Incrustations", "timecode, bobine, nom, date, texte, logo PNG"], ["Burn-ins", "timecode, reel, name, date, text, PNG logo"]),
             (["Sortie", "modèle de nom, dossier, arborescence, ALE, assemblage"], ["Output", "name template, folder, folder structure, ALE, joining"])]) +
      bullets([("Un clip qui a des sous-clips donne un fichier par sous-clip.", "A clip with subclips gives one file per subclip."),
               ("En H.264 et H.265, le son sort en stéréo au plus. ProRes garde jusqu'à 8 canaux par piste.", "H.264 and H.265 keep stereo at most. ProRes keeps up to 8 channels per track."),
               ("DNxHD exige du 1080p. DNxHR, DNxHD, rewrap et assemblage demandent ffmpeg.", "DNxHD requires 1080p. DNxHR, DNxHD, rewrap and joining need ffmpeg.")]),
      ("Conversion", "Conversion"))

d.add(title(("Exports", "Exports"), ("La file d'attente", "The queue")) +
      shot("exports", ("Chaque tâche affiche son état et sa vitesse. On peut l'annuler, la relancer ou montrer le fichier.",
                       "Each job shows its state and speed. You can cancel it, retry it or reveal the file.")) +
      text(["Pour un export rapide, le panneau de droite de l'Explorateur propose ProRes 422 HQ, H.264 ou H.265. La file est mémorisée et reprend au lancement suivant. Le dossier de sortie par défaut est Vidéos/kYNEDIT."],
           ["For a quick export, the Explorer's right panel offers ProRes 422 HQ, H.264 or H.265. The queue is saved and resumes at the next launch. The default output folder is Movies/kYNEDIT."]),
      ("Conversion", "Conversion"))

# 4
d.opener("4", ("Copier une carte", "Offloading a card"),
         ("Une lecture, jusqu'à quatre copies, toutes vérifiées.", "One read, up to four copies, all checked."),
         "offload.jpg", ("Copier", "Offload"), right=True)

d.add(title(("Copier", "Offload"), ("Copie vérifiée", "Verified copy")) +
      shot("offload", ("La source, les destinations et les trois options.", "The source, the destinations and the three options.")),
      ("Copier", "Offload"))

d.add(title(("Copier", "Offload"), ("Ce qui est contrôlé", "What gets checked")) +
      steps([("Choisissez la carte, puis une à quatre destinations. Un dossier au nom de la source est créé dans chacune.", "Pick the card, then one to four destinations. A folder named after the source is created in each."),
             ("Chaque copie est relue et sa somme MD5 comparée avant de prendre son nom définitif.", "Each copy is read back and its MD5 compared before it takes its final name."),
             ("La copie incrémentale saute les fichiers de même taille et de même date.", "Incremental copy skips files with the same size and date."),
             ("Une liste de hachage MHL est écrite à côté du dossier copié.", "An MHL hash list is written next to the copied folder.")]) +
      bullets([("Une destination placée dans la source, ou qui la contient, est refusée.", "A destination inside the source, or containing it, is refused."),
               ("Les fichiers cachés ne sont pas copiés.", "Hidden files are not copied."),
               ("Lisez le bilan avant de formater une carte.", "Read the summary before formatting a card.")]),
      ("Copier", "Offload"))

# 5
d.chapter("5", ("Performances et réglages", "Performance and settings"))
d.add(title(("Réglages", "Settings"), ("Machine, mises à jour, données", "Machine, updates, data")) +
      h3(("Performances", "Performance")) +
      text(["L'onglet affiche la puce, la mémoire, le type de chaque disque et le nombre de tâches en parallèle. Le banc d'essai mesure l'encodage et ajuste ce nombre."],
           ["This tab shows the chip, memory, type of each drive and how many jobs run in parallel. The benchmark measures encoding and adjusts that number."]) +
      h3(("Mises à jour (⌘,)", "Updates (⌘,)")) +
      text(["La recherche est quotidienne. L'installation automatique attend la fin des exports et des copies."],
           ["The app checks once a day. Automatic installation waits for exports and copies to finish."]) +
      h3(("Vos données", "Your data")) +
      text(["Le catalogue, les préréglages et la file d'export sont dans Bibliothèque/Application Support/kYNEDIT."],
           ["The catalogue, presets and export queue are in Library/Application Support/kYNEDIT."]),
      ("Réglages", "Settings"))

d.chapter("6", ("Licence et soutien", "License and support"))
d.add(title(("Licence", "License"), ("Gratuit, code ouvert", "Free, open source")) +
      identity("kYNEDIT fait partie du DESKTOP MAC TOOLKIT.", "kYNEDIT is part of the DESKTOP MAC TOOLKIT.") +
      text(["Code source sous licence MIT. L'appli compilée est soumise à un contrat de licence, visible dans le menu kYNEDIT avec les mentions tierces.",
            "Soutien facultatif : github.com/sponsors/starbudweiser."],
           ["Source code under the MIT license. The compiled app is covered by a license agreement, shown in the kYNEDIT menu with the third-party notices.",
            "Optional support: github.com/sponsors/starbudweiser."]),
      ("Licence", "License"))
