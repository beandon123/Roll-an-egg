--!strict
-- The tutorial for brand-new players (decided 3 Dec 2026: "Plan out a short tutorial for new players, it can be
-- players spawning in their own hub, and then a short playful explanation of how to jump on an egg, and where they
-- would have to jump on a starter egg themselves and catch it", then "Go on to hatching"; changed 4 Dec 2026: "Make new
-- players start near the jump zone already, and make it so they cant see any other eggs or players until the
-- tutorial egg has been claimed, remove pip, keep the text bubbles but move them somewhere or make it block less of the
-- screen". The lines and the numbers here are proposed).
--
-- A new player appears on the START ZONE with their own starter egg waiting on the runway, and nothing else in sight:
-- no other eggs and no other players until they have caught it. Short lines in a small bubble at the top right of the
-- screen tell them how to jump onto it and ride it, then how to put it in their pen, grow it and hatch their first pet.
-- The server's Logic/Tutorial and TutorialService run it; the client's TutorialController (with Ui/TutorialUi and
-- HideOthers) shows it.

local Weights = require(script.Parent.Weights)

local Tutorial = {}

-- Off in the automated smoke tests, which start players who would all be new otherwise.
Tutorial.ENABLED = true

-- The steps, in order. Before the egg is caught: Jump (on the START ZONE: how to jump, then leap for the starter egg),
-- Ride (on it), Home (caught: jump off to go home). After: Plant (put it down in the pen), Grow, Open (walk up to it and
-- open it), Pet (the first pet). Then it is done.
Tutorial.STEPS = { "Jump", "Ride", "Home", "Plant", "Grow", "Open", "Pet" }

-- What a player's save says (their data's Tutorial): "" before the server has looked (a save from before the
-- tutorial, or a brand-new one), "Started" while they have not caught the starter egg yet, "Caught" once they have
-- (the step is then worked out from where the egg is: Logic/Tutorial.afterCatch), "Done" once it is over or skipped.
-- (Saves from 3 Dec 2026 may say "Pen" for "Started": Logic/Tutorial.onLoad looks at those again, like "".)
Tutorial.UNSEEN = ""
Tutorial.STARTED = "Started"
Tutorial.CAUGHT = "Caught"
Tutorial.DONE = "Done"

----------------------------------------------------------------------------------------------------------------
-- The starter egg: only its player can get on it (everyone else sees it but passes through it), it waits just past
-- the START ZONE until they leap, then rolls slowly. Their ride on it can't fail: stamina stops before running out,
-- obstacles bump it but can't throw them off, and the gaps in the banks act like walls. Meteors and Titanic eggs leave
-- it alone. It grows in the pen in GROW_TIME seconds and always hatches a plain (Normal) pet.

-- A Forest Common egg, so it hatches the Forest's Common pet, at a typical weight: medium-sized, easy to land on.
Tutorial.STARTER_ZONE = 1
Tutorial.STARTER_RARITY = "Common"
Tutorial.STARTER_KG = Weights.TYPICAL_KG
-- How fast it rolls once its player leaps: half a Common egg's 44 studs a second.
Tutorial.STARTER_SPEED = 22
-- Where it waits: this many studs further down the runway than the zone's eggs land, in the middle of the runway.
Tutorial.STARTER_AHEAD = 30
-- While it waits, it is given a start time this many seconds ahead (Shared/EggMotion keeps an egg at its start until
-- then), and starts rolling the moment its player leaps.
Tutorial.STARTER_WAIT = 3600
-- A ride on it never takes the rider's stamina below this share of their Max Stamina.
Tutorial.STAMINA_FLOOR = 0.25
-- Seconds it takes to grow in the pen (a typical Forest Common egg takes 10 as well, since 4 Dec 2026; the starter egg
-- never takes longer than this, whatever it weighs).
Tutorial.GROW_TIME = 10

----------------------------------------------------------------------------------------------------------------
-- Places

-- Where a player in the tutorial appears before the catch (when they join, respawn, or miss their egg), in world x
-- and z: on the START ZONE, facing the runway.
Tutorial.START_SPOT = { x = 0, z = -10 }

----------------------------------------------------------------------------------------------------------------
-- The lines in the bubble. Each stays up for LINE_TIME seconds plus LINE_TIME_PER_WORD a word, or until tapped; a
-- step's last line stays up until the next step. `{controls}` is how to steer on the player's device (CONTROLS),
-- `{pet}` the first pet's name, `{click}` "click" or "tap". Retry is said after a missed leap, Closed while the runway
-- is closed.

Tutorial.LINE_TIME = 1.6
Tutorial.LINE_TIME_PER_WORD = 0.28

Tutorial.CONTROLS = {
	Computer = "A and D keys",
	Touch = "thumbstick",
	Gamepad = "left stick",
}

Tutorial.LINES = {
	Jump = {
		"Welcome! Eggs roll down this runway. Catch one and it's yours!",
		"Don't step on the runway, it's WAY too fast. SPLAT!",
		"Run off the edge, then steer onto an egg with the {controls}!",
		"You can float for 3 seconds. Make them count!",
		"Your egg is waiting for you. GO!",
	},
	Retry = {
		"Whoops! Eggs are slippery. Try again!",
	},
	Closed = {
		"The runway's closed for now. It opens again soon, wait right here!",
	},
	Ride = {
		"You got on! Now hold on tight!",
		"When the top bar fills up, the egg is YOURS!",
		"The bottom bar is your stamina. Riding tires you out!",
		"Steer around the stumps!",
	},
	Home = {
		"CAUGHT IT! Your very first egg!",
		"Now jump off. You'll pop right back to your pen!",
	},
	Plant = {
		"This pen is ALL yours! Pick your egg from the bar at the bottom.",
		"Now {click} a spot in your pen to put it down!",
	},
	Grow = {
		"Eggs need time to grow.",
		"Rarer eggs take longer, but hatch cooler pets!",
	},
	Open = {
		"It's ready! Walk up and press Open!",
	},
	Pet = {
		"Meet your first pet: {pet}!",
		"It lives in your pen and earns you dollars every second!",
		"You're a natural! Bigger eggs roll further down. Go get 'em!",
	},
}

return Tutorial
