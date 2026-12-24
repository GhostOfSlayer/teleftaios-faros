# Τελευταίος Φάρος

Ένα ήρεμο 3D παιχνίδι γρίφων. Είσαι ο φύλακας ενός φάρου σε ένα έρημο ελληνικό νησάκι. Ό,τι φωτίζεις γίνεται όπως ήταν παλιά, ό,τι μένει στο σκοτάδι είναι ερείπιο.

**[Παίξε το εδώ](https://ghostofslayer.github.io/teleftaios-faros/)**

Τώρα παίζεται η πρώτη νύχτα, στον browser, σε κινητό και υπολογιστή, στα ελληνικά και στα αγγλικά.

## Τι είναι πού

| Φάκελος | Τι έχει |
| --- | --- |
| `game/` | Το παιχνίδι στο Godot 4.8. Οι κανόνες του γρίφου είναι στο `scripts/beam.gd`, τα κείμενα στο `scripts/texts.gd`. |
| `blender/` | Το script που φτιάχνει όλα τα μοντέλα, και το `island.blend` για να τα δεις στο Blender. |
| `tools/` | Μοντέλα προς Godot, σύνθεση των ήχων, έλεγχος κανόνων, αυτόματο παίξιμο. |

## Εντολές

```sh
# μοντέλα (Python με bpy και numpy)
python blender/build_island.py /tmp/faros
godot --headless --path game --script ../tools/import_meshes.gd -- /tmp/faros

# ήχοι (numpy και ffmpeg)
python tools/make_audio.py game/audio

# έλεγχος: ο γρίφος λύνεται πάντα και ο παίκτης δεν κολλάει πουθενά
godot --headless --path game --script ../tools/test_rules.gd

# έκδοση για browser, και αυτόματο παίξιμο σε μέγεθος κινητού
mkdir -p web
godot --headless --path game --export-release Web ../web/index.html
node tools/play.mjs web /tmp/pics 390 780
```

Τα γράμματα είναι GFS Didot (άδεια OFL, στο `game/fonts/OFL.txt`).

Η δημοσιευμένη έκδοση είναι το περιεχόμενο του `web/` στο branch `gh-pages`.
