# Τελευταίος Φάρος

Ένα ήρεμο 3D παιχνίδι γρίφων. Είσαι ο φύλακας ενός φάρου σε ένα έρημο ελληνικό νησάκι. Ό,τι φωτίζεις γίνεται όπως ήταν παλιά, ό,τι μένει στο σκοτάδι είναι ερείπιο.

**[Παίξε το εδώ](https://ghostofslayer.github.io/teleftaios-faros/)**

Τέσσερις νύχτες και τρία τέλη, στον browser, σε κινητό και υπολογιστή, στα ελληνικά και στα αγγλικά. Το παιχνίδι θυμάται σε ποια νύχτα έφτασες. Για να ανοίξεις κατευθείαν μια νύχτα, βάλε στο τέλος του link `#2`, `#3` ή `#4`.

## Τι είναι πού

| Φάκελος | Τι έχει |
| --- | --- |
| `game/` | Το παιχνίδι στο Godot 4.8. Τα κοινά είναι στο `scripts/night.gd`, κάθε νύχτα στο δικό της `night1.gd` ως `night4.gd` (η τελευταία αρχίζει από το `night4_rock.gd`), οι κανόνες κάθε τόπου στα `land1.gd` ως `land4.gd` και τα κείμενα στο `texts.gd`. |
| `blender/` | Τα scripts που φτιάχνουν όλα τα μοντέλα, και τα `.blend` για να τα δεις στο Blender. |
| `web_src/` | Ό,τι είναι γύρω από το παιχνίδι στον browser: μενού και ρυθμίσεις, σχόλια, μέτρηση, εγκατάσταση και λειτουργία χωρίς internet. |
| `tools/` | Μοντέλα προς Godot, σύνθεση των ήχων, έλεγχος κανόνων, αυτόματο παίξιμο. |

## Εντολές

```sh
# μοντέλα (Python με bpy και numpy)
python blender/build_island.py /tmp/faros      # επίσης build_village.py, build_cove.py, build_harbour.py, build_rock.py, build_view.py
godot --headless --path game --script ../tools/import_meshes.gd -- /tmp/faros n1      # n2 χωριό, n3 όρμος, n4 λιμάνι, n5 βράχος, n6 το νησί από τη θάλασσα

# ήχοι (numpy και ffmpeg)
python tools/make_audio.py game/audio

# έλεγχος: οι γρίφοι λύνονται πάντα και ο παίκτης δεν κολλάει πουθενά
godot --headless --path game --script ../tools/test_rules.gd

# παίζει μόνο του και τις 13 διαδρομές ως το τέλος (με xvfb-run και shots=DIR βγάζει και εικόνες)
godot --headless --path game --script ../tools/play_through.gd

# έκδοση για browser (φτιάχνει το web/), και αυτόματο παίξιμο σε μέγεθος κινητού
tools/build_web.sh
node tools/play.mjs web /tmp/pics 390 780
```

## Έκδοση, σχόλια και μέτρηση

- Ο αριθμός έκδοσης είναι στο `web_src/VERSION`.
- Τα σχόλια και η ανώνυμη μέτρηση πηγαίνουν σε δύο Google Forms. Τρέξε το `tools/make_forms.gs` στο [script.google.com](https://script.google.com) και βάλε ό,τι τυπώσει στο `web_src/config.js`. Όσο είναι άδειο, δεν στέλνεται τίποτα.

Τα γράμματα είναι GFS Didot (άδεια OFL, στο `game/fonts/OFL.txt`).

Η δημοσιευμένη έκδοση είναι το περιεχόμενο του `web/` στο branch `gh-pages`.
