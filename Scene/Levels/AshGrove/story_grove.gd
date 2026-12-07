extends RefCounted
## All story text for Chapter I part 2: the Ash Grove.
## Each conversation line is [speaker, text]. Speakers: "kai", "yuna", "elder", "ren", "" (narration).

const ARRIVE := [
	["kai", "...The Lotus Grove. This was the brightest place in the whole sect."],
	["kai", "Now it's all grey. The ash got here too."],
	["kai", "Yuna came through this portal. She has to be close."],
]

const SIGN_GROVE := "LOTUS GROVE\nNorth — the Heart Shrine.\nWest — the Old Ruins.  East — the Moon Spring.\nThree lotus shrines keep the grove's flame. Keep them lit."

## Ren, the wounded junior disciple near the entrance.
const REN_FIRST := [
	["ren", "Senior Kai?! You... you're alive!"],
	["kai", "Ren. You're hurt. What happened here?"],
	["ren", "The ash came down with that grey monk. The one who calls himself the Hollow Abbot."],
	["ren", "He put out the grove's three lotus shrines. Without their flame, ash thorns grew over the road to the Heart Shrine."],
	["kai", "Have you seen Yuna?"],
	["ren", "Senior Yuna came through two nights ago. She cut her way north, toward the Heart Shrine... before the thorns closed behind her."],
	["ren", "If you relight the three shrines, the thorns will burn away. One is right here, one in the old ruins to the west, one by the Moon Spring to the east."],
	["ren", "But the ash creatures won't let you near them. Clear them out first."],
	["ren", "And... the Heart Shrine's guardian. It never let anyone pass, even before. I don't know what it is now."],
	["kai", "Stay here and rest. I'll handle it."],
]
const REN_REPEAT := [
	["ren", "The shrines are west, east, and right here by the entrance."],
	["ren", "If you get hurt, the Moon Spring to the east still heals. And the ash creatures drop lotus buds sometimes."],
]
const REN_AFTER_SHRINES := [
	["ren", "I can see the thorns burning from here! The way north is open!"],
	["ren", "Go, Senior Kai. Bring her back."],
]

## Shrine lit, by count.
const SHRINE_LIT := {
	1: [["kai", "The flame took. The ash is pulling back... a little."], ["", "The shrine's warmth closes Kai's wounds.  (Checkpoint)"]],
	2: [["kai", "Two lit. I can smell the blossoms again."], ["", "The shrine's warmth closes Kai's wounds.  (Checkpoint)"]],
	3: [["kai", "That's all three."], ["", "Far to the north, something burns with a hiss — the ash seal is breaking."], ["kai", "The road to the Heart Shrine. Yuna, I'm coming."]],
}

const SPRING := [
	["", "The water of the Moon Spring is still clear and warm."],
	["", "Kai's wounds close.  (HP fully restored)"],
]

const BOSS_INTRO := [
	["kai", "The Heart Shrine..."],
	["", "The stone warden before the steps shudders. Violet fire crawls through its cracks."],
	["kai", "So the ash took you too. I'm sorry, old guardian."],
	["kai", "But I'm not stopping here."],
]

const BOSS_DEAD := [
	["", "The warden crumbles. The ash in its chest goes out like a blown candle."],
	["", "And the grove breathes again."],
]

## Echo of Yuna left at the Heart Shrine.
const YUNA_ECHO := [
	["", "A shape of pink light rises from the shrine's lotus. A voice Kai would know anywhere."],
	["yuna", "Kai. If the lotus is showing you this... then you made it. I knew you would."],
	["yuna", "I'm alive. Don't make that face."],
	["yuna", "The Hollow Abbot took the sect's relics, and the others who survived. He's taking them north, to the Ashen Peak."],
	["yuna", "I'm going after them. I couldn't wait for you this time... I'm sorry."],
	["yuna", "I left my hairpin for you to find. So you'd know I'd come back for it."],
	["yuna", "Where one goes, the other follows. Right?"],
	["kai", "...Right. Always."],
	["kai", "Hold on a little longer, Yuna. The Ashen Peak it is."],
]

const END_CARD := {
	"top": "— CHAPTER I COMPLETE —",
	"title": "The Scattered Lotus",
	"subtitle": "Next: Chapter II · The Ashen Peak",
	"line": "The grove blooms again. Somewhere to the north, Yuna is waiting.",
}

## Memory petals in this map.
const MEMORIES := {
	"m3": [
		["", "A memory stirs: a lantern festival, years ago."],
		["yuna", "You bought me a hairpin? Kai, you hate shopping."],
		["kai", "I didn't buy it. I... carved it. It's a lotus. Like the sect."],
		["yuna", "...I'm never taking it off. You know that, right?"],
	],
	"m4": [
		["", "A memory stirs: the night before they swore their oaths, under the giant sword."],
		["kai", "If we get separated out there, what do we do?"],
		["yuna", "Simple. Where one goes, the other follows."],
		["kai", "That's not a plan, that's a slogan."],
		["yuna", "It's a promise, dummy."],
	],
	"m5": [
		["", "A memory stirs: the Moon Spring, after a bad sparring match."],
		["yuna", "Hold still. You're bleeding on my sleeve."],
		["kai", "You hit me on the third strike. You always hit me on the third strike."],
		["yuna", "Then stop dodging left on the third strike."],
	],
	"m6": [
		["", "A memory stirs: the Night of Ash. Smoke. A grey figure in the courtyard."],
		["", "\"The lotus will burn from its heart outward,\" the grey monk said. \"And no blade will stop it.\""],
		["kai", "...The Hollow Abbot. I remember now. He was there."],
	],
}
