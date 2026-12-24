class_name Texts
extends RefCounted
## Every word of the game, in Greek and English.

static var lang := "el"
const T := {
	"title": ["Τελευταίος Φάρος", "The Last Lighthouse"],
	"tap": ["Πάτα για να ξεκινήσεις", "Tap to begin"],
	"night": ["Νύχτα πρώτη", "First night"],
	"start": ["Νυχτώνει. Ο φάρος έχει χρόνια να ανάψει.", "Night falls. The lighthouse has been dark for years."],
	"goto": ["Πάτα στην πόρτα του φάρου.", "Tap the lighthouse door."],
	"oil": ["Πέντε βάζα λάδι έμειναν στο ράφι. Το πρώτο γράφει «Λενιώ».", "Five jars of oil are left on the shelf. The first one says “Lenio”."],
	"alive": ["Το σπίτι… Έτσι ήταν τότε.", "The house… That is how it used to be."],
	"stairs": ["Η σκάλα έχει γκρεμιστεί. Μόνο στο φως στέκεται ακόμα.", "The stairs have crumbled. Only in the light do they still stand."],
	"dark_wall": ["Δεν περνάω από εδώ.", "I can’t get through here."],
	"locked": ["Κλειδωμένη, όπως τότε. Κάποιος σιγοτραγουδάει μέσα.", "Locked, as it was then. Someone is humming inside."],
	"locked2": ["Χωρίς φως, αυτή η πόρτα θα είχε σαπίσει από χρόνια.", "Without the light, this door would have rotted years ago."],
	"half": ["Μισή πόρτα είναι ακόμα κλειστή πόρτα.", "Half a door is still a closed door."],
	"rope": ["Το σχοινί φτάνει ως τη λάμπα. Σύρε για να στρέψεις το φως.", "The rope runs up to the lamp. Drag to turn the light."],
	"rotten": ["Η πόρτα σάπισε. Η σκάλα κρατάει.", "The door has rotted away. The stairs still hold."],
	"blank": ["Ένα γράμμα. Το νερό έσβησε τα λόγια.", "A letter. Water has washed the words away."],
	"unbolt": ["Από μέσα ανοίγει.", "It opens from the inside."],
	"sit": ["Το ένα πιάτο είναι σκεπασμένο. Είναι το δικό σου.", "One plate is covered. It is yours."],
	"jar": ["«Λενιώ». Ίδιο με το βάζο που άναψες απόψε.", "“Lenio”. The same as the jar you burned tonight."],
	"cat": ["Η γάτα είναι ίδια, στο φως και στο σκοτάδι. Οι γάτες δεν ασχολούνται με αυτά.", "The cat is the same, in light or dark. Cats don’t bother with such things."],
	"sea": ["Εκεί έξω, μακριά… Κάτι απάντησε;", "Out there, far away… Did something answer?"],
	"nudge_stairs": ["Η σκάλα θέλει φως. Η πόρτα;", "The stairs need light. Does the door?"],
	"nudge_room": ["Ίσως εδώ μέσα να χρειάζεται φως.", "Perhaps it is this room that needs the light."],
	"letter": ["Φύλακα,\n\nαπόψε έχει πάλι φουρτούνα και ξέρω πως δεν θα κατέβεις. Σου έστρωσα, όπως κάθε βράδυ. Το πιάτο σου είναι το σκεπασμένο.\n\nΣου αφήνω και λάδι. Είναι για τη λάμπα σου, όχι για τη δική μας. Εμείς βλέπουμε από το φως σου.\n\nΛενιώ",
		"Keeper,\n\nthere is a storm again tonight and I know you won’t come down. I set a place for you, as I do every evening. Yours is the covered plate.\n\nI am leaving you some oil too. It is for your lamp, not for ours. We see by your light.\n\nLenio"],
	"close": ["Πάτα για να το αφήσεις", "Tap to put it down"],
	"dawn": ["Ξημερώνει.", "Dawn breaks."],
	"end1": ["Τέλος της πρώτης νύχτας", "End of the first night"],
	"end2": ["Το λάδι της Λενιώς τελείωσε. Μένουν τέσσερα βάζα.", "Lenio’s oil is gone. Four jars are left."],
	"again": ["Ξανά από την αρχή", "Play again"],
	"names": ["Λάδι", "Oil"],
}

static func t(k: String) -> String:
	return T[k][0 if lang == "el" else 1]
