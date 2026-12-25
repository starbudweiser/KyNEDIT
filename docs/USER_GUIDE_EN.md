# kYNEDIT user guide

Version 1.1.0, macOS 14 or later (Apple Silicon). kYNEDIT browses, annotates, offloads and converts footage, then sends it to DaVinci Resolve, Final Cut Pro or Premiere Pro. The interface follows your system language: English, French, Spanish or Italian.

The Workshop, DNxHR and DNxHD, rewrap and joining need ffmpeg (from Homebrew, for example).

## Browsing a folder

![Explorer](img/explorer-en.png)

Click "Open a folder" or pick one in the left sidebar. "Include subfolders" shows or hides their content. Clips appear as a grid or a list.

- Search looks at word beginnings in names, and at keywords and comments.
- Filters: resolution, frame rate, minimum rating, label colour.
- Move the pointer across a thumbnail to skim the clip.
- Click: one clip. ⌘ click: add or remove. ⇧ click: a range. Double-click: full screen.
- Right-click: Workshop, Convert, export queue, send to the edit, rating, label, rename, shotlist, Finder, copy path.

## Annotating

| Key | Action |
|---|---|
| 1 to 5 | star rating (0 clears) |
| 6, 7, 8 | Approved, To review, Rejected |
| Space, J, K, L | play, reverse, pause, forward |
| ← → | one frame (⇧: ten) |
| I, O, M | in, out, marker |
| ⌘F, Esc | full screen, close |

Type keywords and a comment on the right. "Create subclip" keeps the range between in and out. The LUT button applies a .cube file to the preview. Your files are not modified: everything stays in the catalogue.

## Getting clips out

- The DaVinci Resolve, Final Cut Pro and Premiere Pro buttons write an FCPXML or XML file with subclips, markers, keywords and ratings. The Premiere Pro import has not been tested yet.
- "Rename…" changes the file names on disk. Variables: `{name} {n} {reel} {date} {res} {fps} {tc}`.
- "Shotlist (CSV)" and "Marker stills" write to the output folder and never replace an existing file.

## The Workshop

![Workshop](img/atelier-en.png)

The Workshop trims without re-encoding. Drop videos into it or send them from the Explorer, set the in (I) and out (O) points, then:

- ↩ adds the passage to the export list;
- ⌘S exports the current passage, ⇧⌘S the whole list;
- ↑ and ↓ change clips;
- "Still" saves the current frame, "Audio only" copies the sound track.

Without re-encoding, the start snaps to the previous keyframe. "Replace the original files" overwrites the originals after a confirmation and cannot be undone; markers and subclips keep their old times.

## Converting

![Convert](img/convert-en.png)

Add clips or folders, choose a preset (editing, proxies, Avid, delivery, dailies, cameras) or set things yourself: codec, wrapper, size, frame rate, log to Rec.709, LUT, audio tracks, burn-ins, name template, ALE file, joining into one file. "Save" stores your settings under a name.

- A clip with subclips gives one file per subclip.
- H.264 and H.265 keep stereo at most. ProRes keeps up to 8 channels per track.
- DNxHD requires 1080p.

## Exports

![Exports](img/exports-en.png)

The queue shows the state and speed of each job, which you can cancel, retry or reveal in the Finder. It resumes at the next launch. The Explorer also offers a quick export in ProRes 422 HQ, H.264 or H.265. Default output folder: Movies/kYNEDIT.

## Offloading a card

![Offload](img/offload-en.png)

Pick the source, then one to four destinations. A folder named after the source is created in each. Every copy is read back and compared by MD5 before it takes its final name. Incremental copy skips files with the same size and date. An MHL list is written next to the folder.

A destination inside the source, or containing it, is refused. Hidden files are not copied. Read the summary before formatting a card.

## Performance and settings

The Performance tab shows the chip, memory, drives and the number of parallel jobs; the benchmark adjusts that number. Settings (⌘,) cover updates: one check a day, installation when no export or copy is running.

The catalogue, presets and export queue are in `~/Library/Application Support/kYNEDIT`.

## Limits

- Blackmagic RAW and RED R3D are read through the makers' SDKs. ARRIRAW and Canon RAW are only listed.
- kYNEDIT is not certified or endorsed by RED or Blackmagic Design.

## License

Source code under the MIT license. The compiled app is covered by a license agreement (kYNEDIT menu). Optional support: https://github.com/sponsors/starbudweiser
