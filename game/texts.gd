# The original game's own words (from its widgets: main_menu, UI, pause_menu, ending_menu), word for word,
# spelling included.
extends RefCounted

const FONT_BODY := "Spongebob_font"
const FONT_TITLE := "Spongebob_font"
const BUTTON_BG := Color(0.1, 0.35, 0.75, 0.85)
const BUTTON_TEXT := Color(1, 1, 1)
const PLAY := "Play"
const CREDITS := "Credits"
const BACK := "Back"
const RESUME := "Back"
const CONTROLS := "controls"
const MAIN_MENU := "Main Menu"
# credits page: three buttons that open the voice actors' YouTube channels, each with its line
const CREDIT_LINKS := [
	["Gab", "- voice of squidward", "https://www.youtube.com/channel/UCWr30UZwacIXAdu3-YJdK9w"],
	["vkffkd aka anston", "- voice of Mr Krabs, Planklton and patrick", "https://www.youtube.com/channel/UCKnBdnhauNyrkHEa04BFhUw"],
	["runnin'", "- voice of sandy", "https://www.youtube.com/channel/UChHad5mbz8kEHOvmHCFu-JA/videos"],
]
const CONTROLS_TEXT := "WASD - move           left click - attack               E - interact                 F - use meth"
const CONTROLS_IPHONE := "On iPhone: move with the stick, drag the right side to look, PUNCH to attack, USE to interact, METH to use meth, JUMP to jump."
const ENDING_QUESTION := "Your life cannot go on like this anymore, what will you do?"
const KILL_KRABS := "Kill Mr Krabs"
const KILL_PATRICK := "Kill Patrick"
const KILL_YOURSELF := "Kill yourself"
const OVERDUE_PLUS := "+ Overdue meth money"
const OVERDUE_MINUS := "- Overdue meth money"
const OBJECTIVE := {
	"objective1": "Objective: Talk to Mr Krabs",
	"objective2": "Objective: Find meth for mr krabs",
	"objective3": "Objective: Go and talk to Squidward",
	"objective4": "Objective: Collect the overdue meth money from plankton",
	"objective5": "Objective: Return to Squidward with the money",
	"objective6": "Objective: meet sandy at her meth lab",
	"objective7": "Objective: Take out the theifs",
	"objective8": "Objective: Return to sandy",
	"objective9": "Objective: Go and visit Patrick",
	"objective10": "Objective: Go and steal Mr krabs meth",
	"objective11": "Objective: Return to Patrick",
}
const SPEECH := {
	"speech1": "Mr Krabs: Ahoy sponghebob, I seem to be running low on meth. Head into the city and see if you can find some for me.",
	"speech2": "Mr Krabs: Thanks boyo I'll be saving this for later. Go and give squidward a vist he said he had some buisness for you. ",
	"speech3": "Squidward: Spongebob I need you to collect some overdue meth money from Plankton. If i dont pay this money back to sandy soon I'm a dead squid.",
	"speech4": "Plankton: Spongebob? What are you doing here? If Squidward sent you tell him I'll get the money back i swear!",
	"speech5": "Squidward: Good job spongebob. Sandy called me she said she wants to see you at her meth lab.",
	"speech6": "Sandy: Howdy spongebob I need you to \"have a little chat\" with some people who robbed my lab. They should be out behind the anchor.",
	"speech7": "Sandy: Thanks spongebob your not bad for a little spopnge. If your looking for more work go and see my buisness partner patrick.",
	"speech9": "Patrick: Hey Spongeob i could really do with some meth right now man, i tried it once and now i cant stop and ive run out. I heard Krabs might have a stash near his RV.",
	"speech10": "Patrick: Thanks spongebob i dont know what i would do without you. You should start working for me instead of krabs, we could be a good team.",
	"speech11": "Phone: Ahoy spongebob its me Krabs. I heard you've been working for Patricks meth buisness, you cant work for me and him boy. Pick a side.",
}
