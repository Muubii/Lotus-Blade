extends RefCounted
## All story text for the prologue / tutorial in one place.
## Each conversation line is [speaker, text]. Speakers: "kai", "yuna", "elder", "" (narration).
## Rename characters in SPEAKERS in tutorial.gd.

## Shown on a black screen, one line at a time, before the game starts.
const INTRO_CARDS := [
	"High in the mountains, hidden among a thousand cherry trees,\nstood the Lotus Sect.",
	"Of all its disciples, two blades were said to be unbeatable.\nKai and Yuna. Where one went, the other followed.",
	"Until the Night of Ash.",
	"The stone guardians turned against the sect.\nThe sanctuary burned. And in the chaos, the two were torn apart.",
]

## Flashback over the black screen, right after the cards.
const FLASHBACK := [
	["yuna", "Kai! Take my hand—!"],
	["kai", "Yuna!! Hold on, I'm coming!"],
	["", "......"],
]

## When the screen fades in.
const WAKE_UP := [
	["kai", "...Ugh. Where am I?"],
	["kai", "These ruins... this is the outer sanctuary. The sect's old training grounds."],
	["kai", "Yuna... I have to find her."],
]

const SIGN_START := "LOTUS SECT — Outer Sanctuary.\nThe training meadow lies to the north.\nScratched underneath in hurried writing: \"Y. — heading west. Don't follow.\""
const SIGN_PORTAL := "West — Portal Shrine.\nThe shrine wakes only for a disciple of the Lotus who has proven their blade."

## Talking to the elder before the dummies are done.
const ELDER_EARLY := [
	["elder", "Kai...? You're alive! Thank the Lotus."],
	["elder", "Your hands are still shaking, child. Warm up on the training dummies first, then come to me."],
]

## Main conversation with the elder.
const ELDER_MAIN := [
	["elder", "So the blade still remembers you. Good."],
	["kai", "Elder Moku... what happened? Where is everyone? Where is Yuna?"],
	["elder", "On the Night of Ash, something crept into the sanctuary. Something cold."],
	["elder", "The stone guardians we built to protect us... it turned their fists against us."],
	["elder", "The sect scattered to the winds. Yuna fought her way west, to the portal shrine. I saw her go through."],
	["kai", "Then I'm going after her."],
	["elder", "The shrine sleeps while corrupted guardians walk these grounds. Two of them still roam the eastern garden."],
	["elder", "Put them to rest, and the portal will wake for you. Go, child of the Lotus."],
]

## Picking up the hairpin dropped by the last golem.
const HAIRPIN := [
	["", "Something glints among the rubble."],
	["kai", "This is... Yuna's lotus hairpin. The one I gave her."],
	["kai", "She fought them here. She was right here..."],
	["kai", "Hold on, Yuna. I'm coming."],
]

## End card after stepping into the portal.
const END_CARD := {
	"top": "— PROLOGUE COMPLETE —",
	"title": "CHAPTER I",
	"subtitle": "The Scattered Lotus",
	"line": "Somewhere beyond the portal, Yuna is waiting.",
}
