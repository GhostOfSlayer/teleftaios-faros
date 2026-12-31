<div align="center">

# Τελευταίος Φάρος · The Last Lighthouse

**Ό,τι φωτίζεις γίνεται όπως ήταν. Whatever you light becomes what it was.**

Ένα ήρεμο 3D παιχνίδι γρίφων για κινητό και υπολογιστή, στα ελληνικά και στα αγγλικά.
A calm 3D puzzle game for phone and desktop, in Greek and English.

[![Play now](https://img.shields.io/badge/▶_Παίξε_τώρα_·_Play_now-ff6a2b?style=for-the-badge)](https://ghostofslayer.github.io/teleftaios-faros/)

![Τρεις οθόνες του παιχνιδιού: ο φάρος στον τίτλο, ένα σπίτι που ζωντανεύει στο φως και το εσωτερικό του ξωκλησιού](docs/media/banner.jpg)

[Ελληνικά](#η-ιστορία) · [English](#the-story)

</div>

## Η ιστορία

Είσαι ο φύλακας ενός φάρου σε ένα έρημο ελληνικό νησάκι. Έμειναν πέντε βάζα λάδι. Κάθε νύχτα ανάβεις τη λάμπα, και όπου πέσει το φως το νησί γίνεται όπως ήταν όταν ζούσε κόσμος. Ό,τι μένει στο σκοτάδι είναι ερείπιο.

## Πώς παίζεται

1. **Άναψε.** Ανέβα στον φάρο και άναψε τη λάμπα.
2. **Στρέψε το φως.** Πιάσε ένα σχοινί και σύρε. Άλλα υπάρχουν μόνο στο φως και άλλα μόνο στο σκοτάδι.
3. **Περπάτα και διάβασε.** Πάτα για να πας κάπου. Τα γράμματα λένε ποιοι έμεναν εδώ.

<table><tr>
<td><img src="docs/media/rope.jpg" alt="Το σχοινί στρέφει το φως του φάρου"></td><td><img src="docs/media/cafe.jpg" alt="Το καφενείο μισό στο φως και μισό στο σκοτάδι"></td><td><img src="docs/media/letter.jpg" alt="Το γράμμα της Λενιώς"></td><td><img src="docs/media/sea.jpg" alt="Η θάλασσα χαμηλώνει μέσα στο φως"></td>
</tr></table>

## Τι έχει

- 4 νύχτες και 3 τέλη
- Αποθήκευση σε κάθε βήμα, και κωδικός για να συνεχίσεις σε άλλη συσκευή
- Βοήθεια σε τρία σκαλιά με το «?», μόνο όσο τη ζητάς
- Αφή, ποντίκι, πληκτρολόγιο ή χειριστήριο
- Μεγάλα γράμματα, λεζάντες για τους ήχους, έντονο όριο για το φως, χωριστή ένταση για μουσική και ήχους
- Αγγλικά από την αρχή, ελληνικά με το κουμπί ΕΛ / EN πάνω δεξιά
- Παίζει και χωρίς internet μετά το πρώτο άνοιγμα, και μπαίνει στην αρχική οθόνη του κινητού
- Χωρίς λογαριασμό και χωρίς διαφημίσεις
- Δικά του 3D μοντέλα (Blender) και ήχοι φτιαγμένοι με κώδικα

🎧 Παίζεται καλύτερα με ακουστικά.

## The story

You are the keeper of a lighthouse on a deserted Greek islet. Five jars of oil are left. Each night you light the lamp, and wherever the light falls the island becomes what it was when people lived there. What stays in the dark is a ruin.

## How to play

1. **Light it.** Climb the lighthouse and light the lamp.
2. **Turn the beam.** Take a rope and drag. Some things exist only in the light, others only in the dark.
3. **Walk and read.** Tap to go somewhere. The letters tell you who lived here.

Four nights, three endings, progress saved on your device. Touch, mouse, keyboard or gamepad. The “?” gives help in three small steps, only when you ask. Large text, sound captions, a strong edge for the light and separate music volume are in the settings. No account, no ads. The game starts in English; the ΕΛ / EN button at the top right switches to Greek. After the first visit it also plays offline, and you can add it to your phone's home screen.

## Συντελεστές · Credits

- **Παιχνίδι και ιστορία · Game and story:** [GhostOfSlayer](https://github.com/GhostOfSlayer)
- **Κώδικας, μοντέλα και ήχοι · Code, models and sounds:** φτιαγμένα μαζί με το **Claude** (Anthropic AI) · made together with **Claude** (Anthropic AI)
- **Μηχανή · Engine:** [Godot](https://godotengine.org) (MIT)
- **Εργαλεία · Tools:** Blender, Python
- **Γραμματοσειρά · Font:** GFS Didot, Greek Font Society (SIL OFL)

## Άδεια · License

Ο κώδικας είναι MIT. Η ιστορία, τα κείμενα, τα μοντέλα, οι ήχοι και οι εικόνες έχουν όλα τα δικαιώματα κατοχυρωμένα. Δες το [LICENSE](LICENSE).

The code is MIT. The story, text, models, sounds and images are all rights reserved. See [LICENSE](LICENSE).

---

<details>
<summary><b>Για προγραμματιστές · For developers</b></summary>

<br>

Για να ανοίξεις κατευθείαν μια νύχτα, βάλε στο τέλος του link `#2`, `#3` ή `#4`. Ο κώδικας έχει spoilers.

| Φάκελος | Τι έχει |
| --- | --- |
| `game/` | Το παιχνίδι στο Godot 4.8. Τα κοινά είναι στο `scripts/night.gd`, κάθε νύχτα στο δικό της `night1.gd` ως `night4.gd` (η τελευταία αρχίζει από το `night4_rock.gd`), οι κανόνες κάθε τόπου στα `land1.gd` ως `land4.gd` και τα κείμενα στο `texts.gd`. |
| `blender/` | Τα scripts που φτιάχνουν όλα τα μοντέλα, και τα `.blend` για να τα δεις στο Blender. |
| `web_src/` | Ό,τι είναι γύρω από το παιχνίδι στον browser: μενού και ρυθμίσεις, σχόλια, μέτρηση, εγκατάσταση και λειτουργία χωρίς internet. |
| `tools/` | Μοντέλα προς Godot, σύνθεση των ήχων, έλεγχος κανόνων, αυτόματο παίξιμο. |

**Εντολές**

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
# ... -- keys   ή   -- pad      το ίδιο, μόνο με πληκτρολόγιο ή χειριστήριο

# το μενού του υπολογιστή και ο κωδικός προόδου
godot --headless --path game --script ../tools/test_menu.gd

# το τρέιλερ, γυρισμένο μέσα από το παιχνίδι
tools/trailer.sh /tmp/trailer

# έκδοση για browser (φτιάχνει το web/), και αυτόματο παίξιμο σε μέγεθος κινητού
tools/build_web.sh
node tools/play.mjs web /tmp/pics 390 780
```

**Έκδοση, σχόλια και μέτρηση**

- Ο αριθμός έκδοσης είναι στο `web_src/VERSION`.
- Τα σχόλια πηγαίνουν σε Google Form με μία ερώτηση «Παράγραφος» και η ανώνυμη μέτρηση στο GoatCounter. Ο σύνδεσμος της φόρμας, το `entry.…` της ερώτησης και ο κωδικός του GoatCounter μπαίνουν στο `web_src/config.js`. Όσο είναι άδεια, δεν στέλνεται τίποτα.

Η δημοσιευμένη έκδοση είναι το περιεχόμενο του `web/` στο branch `gh-pages`.

</details>
