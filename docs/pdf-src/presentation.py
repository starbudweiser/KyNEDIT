"""kYNEDIT, document « Présentation » (FR | EN)."""
from socle_pdf import *

d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Parcourir, trier et convertir ses rushes sur Mac, puis les envoyer au logiciel de montage.",
         "Browse, sort and convert your footage on a Mac, then send it to your editing software."))
d.toc()

# 1
d.opener("1", ("Pourquoi kYNEDIT", "Why kYNEDIT"),
         ("Après un tournage, il faut copier les cartes, regarder les plans, les annoter et préparer les fichiers de montage. kYNEDIT réunit ces étapes dans une seule fenêtre, inspirée de Kyno et d'EditReady.",
          "After a shoot you copy the cards, watch the clips, annotate them and prepare files for the edit. kYNEDIT puts those steps in one window, inspired by Kyno and EditReady."),
         "browse.jpg", ("Présentation", "Overview"))

d.add(title(("Présentation", "Overview"), ("Ce que fait l'appli", "What the app does")) +
      cards([("Explorer", "Un dossier s'affiche en grille ou en liste, avec vignettes, recherche et filtres. Notes, étiquettes, mots-clés, marqueurs et sous-clips restent dans un catalogue sur votre Mac.",
              "Browse", "A folder shows as a grid or a list, with thumbnails, search and filters. Ratings, labels, keywords, markers and subclips stay in a catalogue on your Mac."),
             ("Élaguer", "L'Atelier coupe des passages sans réencoder et extrait une image ou la piste audio.",
              "Trim", "The Workshop cuts passages without re-encoding and saves a still frame or the audio track."),
             ("Convertir", "ProRes, DNxHR, DNxHD, H.264 et H.265, avec redimensionnement, conversion log vers Rec.709, LUT et incrustations.",
              "Convert", "ProRes, DNxHR, DNxHD, H.264 and H.265, with resizing, log to Rec.709, LUTs and burn-ins."),
             ("Copier les cartes", "Une carte caméra vers quatre destinations au plus, chaque copie relue et comparée par somme MD5.",
              "Offload cards", "A camera card to up to four destinations, each copy read back and compared by MD5 checksum.")]),
      ("Présentation", "Overview"))

d.add(title(("Explorateur", "Explorer"), ("La fenêtre principale", "The main window")) +
      shot("explorer", ("Les volumes à gauche, les clips au centre, les informations du clip à droite et le lecteur en bas.",
                        "Volumes on the left, clips in the middle, clip details on the right and the player below.")),
      ("Présentation", "Overview"))

# 2
d.opener("2", ("Du tournage au montage", "From shoot to edit"),
         ("Copier, trier, convertir, puis transmettre à DaVinci Resolve, Final Cut Pro ou Premiere Pro.",
          "Copy, sort, convert, then hand over to DaVinci Resolve, Final Cut Pro or Premiere Pro."),
         "convert.jpg", ("Parcours", "Workflow"), right=True)

d.add(title(("Parcours", "Workflow"), ("En quatre étapes", "In four steps")) +
      steps([("<b>Copier la carte.</b> L'onglet Copier écrit vers vos disques et vérifie chaque fichier.",
              "<b>Offload the card.</b> The Offload tab writes to your drives and checks every file."),
             ("<b>Trier.</b> Notez, étiquetez et marquez les bons passages dans l'Explorateur.",
              "<b>Sort.</b> Rate, label and mark the good parts in the Explorer."),
             ("<b>Préparer les fichiers.</b> Élaguez dans l'Atelier ou convertissez avec un préréglage.",
              "<b>Prepare the files.</b> Trim in the Workshop or convert with a preset."),
             ("<b>Envoyer au montage.</b> Un fichier FCPXML ou XML Premiere reprend vos sous-clips et vos marqueurs.",
              "<b>Send to the edit.</b> An FCPXML or Premiere XML file carries your subclips and markers.")]),
      ("Parcours", "Workflow"))

d.add(title(("Convertir", "Convert"), ("Une liste, un préréglage", "One list, one preset")) +
      shot("convert", ("Les sources à gauche, les réglages à droite. Une cinquantaine de préréglages sont fournis et vous pouvez enregistrer les vôtres.",
                       "Sources on the left, settings on the right. About fifty presets are built in and you can save your own.")),
      ("Parcours", "Workflow"))

# 3
d.chapter("3", ("En bref", "At a glance"))
d.add(title(("En bref", "At a glance"), ("Fiche technique", "Facts and limits")) +
      table((["Sujet", "Détail"], ["Topic", "Detail"]),
            [(["Système", "macOS 14 ou plus, Apple Silicon"], ["System", "macOS 14 or later, Apple Silicon"]),
             (["Langues", "français, anglais, espagnol, italien"], ["Languages", "French, English, Spanish, Italian"]),
             (["RAW", "Blackmagic RAW et RED R3D lus par les SDK des fabricants"], ["RAW", "Blackmagic RAW and RED R3D, read through the makers' SDKs"]),
             (["ffmpeg", "à installer pour l'Atelier, le DNx, le rewrap et l'assemblage"], ["ffmpeg", "install it for the Workshop, DNx, rewrap and joining"]),
             (["Données", "catalogue et file d'export sur votre Mac"], ["Data", "catalogue and export queue stay on your Mac"])]) +
      h3(("Limites", "Limits")) +
      bullets([("Les fichiers ARRIRAW et Canon RAW sont listés, sans lecture ni export.", "ARRIRAW and Canon RAW files are listed but cannot be played or exported."),
               ("L'import du XML dans Premiere Pro n'a pas encore été essayé.", "Importing the XML into Premiere Pro has not been tested yet."),
               ("kYNEDIT n'est ni certifié ni approuvé par RED ou Blackmagic Design.", "kYNEDIT is not certified or endorsed by RED or Blackmagic Design.")]),
      ("En bref", "At a glance"))

d.chapter("4", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Gratuit, code ouvert", "Free, open source")) +
      identity("kYNEDIT fait partie du DESKTOP MAC TOOLKIT.", "kYNEDIT is part of the DESKTOP MAC TOOLKIT.") +
      text(["Le code source est publié sous licence MIT sur <b>github.com/starbudweiser/KyNEDIT</b>. L'appli compilée, qui contient les SDK RED et Blackmagic RAW, est distribuée sous un contrat de licence utilisateur final. Elle est fournie en l'état, sans garantie."],
           ["The source code is released under the MIT license at <b>github.com/starbudweiser/KyNEDIT</b>. The compiled app, which includes the RED and Blackmagic RAW SDKs, is distributed under an end user license agreement. It is provided as is, without warranty."], tags=True) +
      note(("<b>♥ Soutenir le projet</b> (facultatif) : github.com/sponsors/starbudweiser.",
            "<b>♥ Support the project</b> (optional): github.com/sponsors/starbudweiser.")),
      ("Licence", "License"))
