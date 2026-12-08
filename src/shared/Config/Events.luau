--!strict
-- The server events (decided 1 Dec 2026): the Titan Egg and Magma Rain take turns, one every 30 minutes, each lasting
-- one runway cycle (5 minutes, from sunrise until the runway closes). Shared/CycleClock says which cycle has which;
-- the server's EventService runs them. Numbers marked (proposed) are first guesses to tune in playtests.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- The owner, 1 Dec 2026: "They would interchange every 30 minutes, would have an announcement on screen, perhaps a
-- timer as well showing the next event starting."

local Events = {}

-- Seconds before an event begins that every player is told it is coming (proposed). The HUD's countdown to the next
-- event is always up.
Events.WARN_AHEAD = 60

----------------------------------------------------------------------------------------------------------------
-- The Titan Egg
--
-- The owner: the titanic egg "would spawn in any of the zones, and would be much larger then even the largest eggs,
-- since it hold the largest possible pets in the game, it would trample over anyone infront of them, knocking them off
-- their eggs or pets, would vary in size a bit, since it can be between 50m kg and 99m kg ... it would require more
-- stamina than the large+rare eggs in that specific zone, but the stamina would still be comparable to whats expected
-- in that zone. It would be any of the pets in that zone at random, of course the rarity of those eggs would still
-- come into play".
--
-- An egg of 50 million kg or more (Config/Weights.TITANIC_KG) is a Titan egg wherever it is (Shared/EggSpec): only the
-- event (and the admin panel) makes one. As the event begins, one lands at the start of a zone picked at random, each
-- zone as likely, and rolls down it lap after lap until someone claims it or the runway closes.

Events.TITAN = {
	-- How many times bigger it is than a runway egg of its weight would be (a 50 million kg egg is 34 studs across;
	-- a Titan of that weight 68, and of 99 million kg 96, before its rarity makes it a bit bigger) (proposed).
	size = 2,
	-- It is never wider than this share of its zone, so there is room to ride past it (the Forest's runway is 140
	-- studs wide) (proposed).
	maxWidthShare = 0.7,
	-- Its stamina requirement, as so many times what the hardest egg its zone drops can need (the most any of the
	-- zone's eggs can need, however rare and heavy: EggSpec.staminaRange): `least` for the commonest, lightest Titan
	-- of the zone, `most` for the rarest, heaviest; rarity and weight count for half each (proposed).
	stamina = { least = 1.2, most = 1.6 },
	-- How many times as long as an egg of its rarity it takes to claim (proposed).
	claimTime = 2,
	-- How many times as fast as an egg of its rarity it rolls, so it catches up with the eggs in its way (proposed).
	speed = 1.15,
	-- Which egg it is: one of its zone's eggs, each rarity less likely than the one before (decided). A rarity is picked
	-- with the zone's usual odds (Config/Zones), every rarity above the zone's commonest `tilt` times as likely as usual
	-- (the earlier decision: odds tilted toward the zone's rarer pets) (proposed). Secret and rarer eggs, which have no
	-- usual odds, are each `rareStep` times as likely as the rarity before them in the zone (proposed). Then one of
	-- the zone's eggs of that rarity, each as likely.
	tilt = 1.5,
	rareStep = 0.5,
	-- Seconds it takes to come down out of the sky where it lands, on every device (looks only).
	landTime = 0.9,
}

----------------------------------------------------------------------------------------------------------------
-- Magma Rain
--
-- The owner: "The magma event would turn the skies into a dark volcanic atmosphere, and small meteors would rain down on
-- the runway, not many, any egg hit by a meteor has a chance of turning into a magma egg, there would be a small marker
-- showing where a meteor is about to land. These would knock players of their pets and eggs, so the only way for an egg
-- to turn magma is one that is not being ridden in that moment."
--
-- A magma egg is an egg with the Molten mutation: its pet hatches Molten (Config/Economy), the mutation that until now
-- only came with the shop's packs.

-- Meteors land at random on the paths eggs roll along (decided 2 Dec 2026: "have the meteors land randomly on the
-- paths eggs travel", replacing the meteors aimed at riders and near players of 1 Dec): each one on the path of an egg
-- picked at random, about where that egg will have got to when it lands (give or take `pathScatter` studs along its
-- path), so most hit it and some land just in front of it or behind it. Still where players can see them (decided 1
-- Dec 2026, after the first play test: "i couldnt see any meteors falling or landing on the ground, either i cant see
-- them, or theyre too infrequent"): most of the time the egg is one rolling in front of a player picked at random
-- (from the start of the runway, for a player at the hub); the rest of the time (`anywhere`), or with nobody in the
-- game or no egg in front of them, it is any egg on the runway (decided 2 Dec 2026, the owner choosing "middle option"
-- of near players, anywhere, or both: so the rain falls all down the runway and magma eggs turn up in other zones too,
-- while players still see plenty).
Events.MAGMA = {
	-- On average a meteor falls for each player once every this many seconds (each gap between half and one and a half
	-- times this; proposed: about 150 for each player in an event, three in four of them in front of them).
	meteorEvery = 2,
	-- The shortest gap between two meteors anywhere, however many players there are.
	shortestGap = 0.25,
	-- Seconds the marker shows on the ground before the meteor lands (proposed): long enough for a rider who sees it to
	-- steer out of the way.
	warning = 2.6,
	-- Seconds of that the meteor can be seen streaking down from the sky (looks only).
	fallTime = 2.2,
	-- How far from where it lands a meteor hits, in studs (proposed).
	radius = 9,
	-- The chance that a meteor turns an egg nobody is riding that it hits into a magma egg (decided 2 Dec 2026: "lower
	-- the chance to 40%", after first asking for 50%; it was 30% before that).
	moltenChance = 0.4,
	-- The share of meteors aimed at any egg on the runway rather than one in front of a player (decided 2 Dec 2026: 3 in
	-- 4 near players, 1 in 4 anywhere).
	anywhere = 0.25,
	-- In front of a player: from `nearest` to `farthest` studs down the runway from them (so they can see it land).
	nearest = 30,
	farthest = 320,
	-- How far from where its egg will be a meteor can land, in studs: along the egg's path, and across it (proposed).
	-- An egg is hit when the meteor lands within `radius` of its shell, so with these most are.
	pathScatter = 16,
	laneScatter = 2,
}

return Events
