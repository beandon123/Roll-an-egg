--!strict
-- The obstacles on the runway: what each kind does when a ridden egg runs into it, how big it is, and which kinds
-- turn up in which zone. Shared/Obstacles lays them out; MapService builds them (src/server/Map/ObstacleModels).
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- Nothing on the runway kills anyone. Running into something, on an egg or on a pet, costs the rider stamina and
-- slows them down for a moment, and the obstacle shakes, then sinks away and is gone for a while (decided 26 Nov
-- 2026; KNOCK_* below, Tuning.HIT_EFFECTS has the numbers for each tier). Obstacles are solid to nobody: the rules
-- spot the hits (Shared/Obstacles), so nothing can climb onto one or be thrown into the air off it.
-- tier:    what happens to anyone who runs into it.
--              Bump   small things: a little stamina lost, and slowed for a moment
--              Crash  big, solid things: more stamina lost, and slowed for longer
--              Slow   lava, tar and the like: a little stamina lost, and slowed for longer still
-- hx, hz:  half its footprint in studs: hx across the runway, hz along it. Eggs without a rider roll through it
--          (RIDERLESS_PASS_THROUGH below).
-- grow:    how much this kind can grow, so no two look alike: each one is from SIZE_MIN times its footprint up to
--          grow + GROW_BONUS times it (see sizeScale), most of them near the small end, a few of them huge.
-- timing:  for obstacles that go off now and then (a geyser, a lava vent, a snapping clam or flytrap): every `period`
--          seconds it gives `warn` seconds of warning, then is in the way for `active` seconds. The rest of the
--          time it is harmless.
-- flat:    lies in the ground rather than standing on it (a pool or a vent).
-- name:    how a toast refers to it ("Crashed into a boulder!").
-- hitText: what the toast says instead, for kinds that need their own words ("Stuck in the tar pit!").

export type Tier = "Bump" | "Crash" | "Slow"

export type Timing = { period: number, warn: number, active: number }

export type Kind = {
	tier: Tier,
	hx: number,
	hz: number,
	grow: number,
	timing: Timing?,
	flat: boolean,
	name: string,
	hitText: string?,
}

export type ZoneMix = {
	-- Each kind's share of the zone's obstacles.
	weights: { [string]: number },
	-- Kept small enough to dodge easily (see SMALL_*): no colossal stretches, nothing bigger than its kind's own `grow`
	-- or wider than SMALL_MAX_SHARE of the runway, and every row leaves SMALL_MIN_OPEN of it open in one gap.
	small: boolean?,
	-- Every obstacle here this many times the size it would be elsewhere (1 if not set), within the limits above.
	scale: number?,
}

local Obstacles = {}

local function kind(tier: Tier, hx: number, hz: number, name: string, extra: { [string]: any }?): Kind
	local options = extra or {}
	return {
		tier = tier,
		hx = hx,
		hz = hz,
		grow = options.grow or 1,
		timing = options.timing,
		flat = options.flat == true,
		name = name,
		hitText = options.hitText,
	}
end

Obstacles.Kinds = {
	-- Forest
	Log = kind("Bump", 10, 1.8, "a fallen log", { grow = 1.3 }),
	Boulder = kind("Crash", 4.5, 4, "a boulder", { grow = 1.35 }),
	Stump = kind("Bump", 2.4, 2.4, "a tree stump", { grow = 1.2 }),
	Oak = kind("Crash", 3, 3, "a tree", { grow = 1.2 }),
	Bush = kind("Bump", 3.6, 3, "a bush", { grow = 1.3 }),
	Toadstools = kind("Bump", 3.4, 3.4, "the toadstools", { grow = 1.2 }),
	-- Big ones, like the owner's reference: a huge old stump and a stepped outcrop of pale rock.
	GiantStump = kind("Crash", 9, 9, "a giant stump", { grow = 1.2 }),
	Outcrop = kind("Crash", 12, 8, "a rock outcrop", { grow = 1.2 }),
	-- Desert
	Cactus = kind("Bump", 3.2, 2.2, "a cactus", { grow = 1.2 }),
	Sandstone = kind("Crash", 5.5, 4.5, "a sandstone rock", { grow = 1.3 }),
	Tumbleweed = kind("Bump", 2.4, 2.4, "a tumbleweed", { grow = 1.2 }),
	SandGeyser = kind(
		"Crash",
		3.6,
		3.6,
		"a sand geyser",
		{ flat = true, timing = { period = 6, warn = 1.4, active = 1.6 }, hitText = "Blasted by a sand geyser!" }
	),
	Skull = kind("Bump", 3, 3.4, "an old skull", { grow = 1.2 }),
	Butte = kind("Crash", 11, 8, "a sandstone butte", { grow = 1.2 }),
	-- Snow
	Pine = kind("Crash", 3.6, 3.6, "a pine tree", { grow = 1.25 }),
	IceBoulder = kind("Crash", 4.5, 4, "an ice boulder", { grow = 1.3 }),
	Snowdrift = kind("Bump", 7, 3, "a snowdrift", { grow = 1.3 }),
	Snowman = kind("Bump", 2.8, 2.8, "a snowman", { grow = 1.15 }),
	IceBlocks = kind("Crash", 12, 9, "the ice blocks", { grow = 1.2 }),
	-- Great glassy crystals, like the owner's Snow reference.
	IceCrystals = kind("Crash", 6, 5, "the ice crystals", { grow = 1.5 }),
	-- Jungle
	GiantLeaves = kind("Bump", 4, 3.4, "the giant leaves", { grow = 1.25 }),
	Bamboo = kind("Crash", 3.4, 3, "a bamboo thicket", { grow = 1.25 }),
	JungleTree = kind("Crash", 3.6, 3.6, "a jungle tree", { grow = 1.2 }),
	MudPit = kind("Slow", 6.5, 5, "the mud", { grow = 1.3, flat = true, hitText = "Stuck in the mud!" }),
	Flytrap = kind(
		"Crash",
		4,
		3.6,
		"a giant flytrap",
		{ grow = 1.1, timing = { period = 5.5, warn = 1.2, active = 1.4 }, hitText = "Snapped up by a giant flytrap!" }
	),
	TempleRuin = kind("Crash", 11, 8, "a temple ruin", { grow = 1.2 }),
	-- A heap of stepped purple stones, like the owner's Jungle reference.
	PurpleRocks = kind("Crash", 11, 8, "a heap of rocks", { grow = 1.2 }),
	-- Ocean
	Coral = kind("Bump", 3.6, 3.2, "the coral", { grow = 1.3 }),
	SeaRock = kind("Crash", 5, 4.5, "a sea rock", { grow = 1.3 }),
	GiantClam = kind(
		"Crash",
		4.2,
		3.8,
		"a giant clam",
		{ grow = 1.1, timing = { period = 5, warn = 1.1, active = 1.4 }, hitText = "Snapped at by a giant clam!" }
	),
	Barrel = kind("Bump", 2.2, 2.2, "a barrel", { grow = 1.15 }),
	Wreck = kind("Crash", 12, 7, "a shipwreck", { grow = 1.15 }),
	Kelp = kind("Bump", 3, 3, "the kelp", { grow = 1.3 }),
	-- Stones of every shape, two shipwrecks and an anchor (decided 25 Nov 2026).
	SeaBoulders = kind("Crash", 4.5, 4, "a pile of sea stones", { grow = 1.35 }),
	ReefRock = kind("Crash", 11, 8, "a great sea rock", { grow = 1.2 }),
	Anchor = kind("Crash", 4, 2.4, "an old anchor", { grow = 1.25 }),
	SunkenBow = kind("Crash", 7, 4.5, "a sunken ship", { grow = 1.2 }),
	-- Volcano
	LavaPool = kind("Slow", 6.5, 5, "the lava", { grow = 1.3, flat = true, hitText = "Scorched in the lava!" }),
	Basalt = kind("Crash", 4.5, 4, "basalt columns", { grow = 1.3 }),
	LavaVent = kind(
		"Slow",
		3.6,
		3.6,
		"a lava burst",
		{ flat = true, timing = { period = 7, warn = 1.6, active = 1.8 }, hitText = "Caught in a lava burst!" }
	),
	ObsidianSpikes = kind("Bump", 3.2, 2.8, "obsidian spikes", { grow = 1.25 }),
	MagmaRock = kind("Crash", 4.2, 3.8, "a smoking rock", { grow = 1.3 }),
	Crag = kind("Crash", 11, 8, "an obsidian crag", { grow = 1.2 }),
	-- A stepped cone of dark rock with lava spilling from its crater, like the owner's Volcano reference.
	LavaCone = kind("Crash", 10, 9, "a lava cone", { grow = 1.2 }),
	-- Prehistoric
	TarPit = kind("Slow", 7, 5, "the tar pit", { grow = 1.3, flat = true, hitText = "Stuck in the tar pit!" }),
	Fern = kind("Bump", 4, 3.6, "a giant fern", { grow = 1.25 }),
	Ribcage = kind("Crash", 6, 4.5, "a giant ribcage", { grow = 1.2 }),
	MossyBoulder = kind("Crash", 4.5, 4, "a mossy boulder", { grow = 1.35 }),
	DinoSkull = kind("Bump", 3.4, 3.8, "a dinosaur skull", { grow = 1.15 }),
	-- A rock the size of a house: the Prehistoric zone is big in every way.
	GiantRock = kind("Crash", 12, 9, "a giant rock", { grow = 1.25 }),
	-- A giant tree, its trunk the width of its footprint and its crown far overhead (decided 25 Nov 2026: "giant trees
	-- that can be wide and tall").
	GiantTree = kind("Crash", 10, 10, "a giant tree", { grow = 1.3 }),
}

-- The kinds in each zone (by zone id, matching Config/Zones) and how often each turns up.
-- The Snow, Jungle, Ocean, Volcano and Prehistoric zones follow the owner's newer references (decided 23 Nov 2026:
-- "replace some"); the kinds they dropped are shelved, not deleted, and can come back by adding them here again:
-- Snowman and IceBoulder (Snow), Bamboo and TempleRuin (Jungle), Barrel (Ocean), ObsidianSpikes and Crag
-- (Volcano), and the Forest's GiantStump and Outcrop (which the Prehistoric zone borrowed).
-- The Ocean is stones, shipwrecks and an anchor (decided 25 Nov 2026: "i dont like the clams, it should really just be
-- varying stones and maybe a couple different looking shipwrecks, maybe an anchor"); its coral, kelp and giant clams
-- are shelved (the coral and kelp still grow on its banks).
-- The first three zones' obstacles are kept small (decided 25 Nov 2026: "they take up nearly the whole lane, players
-- still need to be able to evade them, although large obstacles work well in later zones, 4 and past").
Obstacles.Zones = {
	{
		weights = { Log = 2, Boulder = 2, Stump = 2, Oak = 3, Bush = 3, Toadstools = 2, GiantStump = 2, Outcrop = 2 },
		small = true,
	},
	{ weights = { Cactus = 4, Sandstone = 3, Tumbleweed = 2, SandGeyser = 3, Skull = 1.5, Butte = 2 }, small = true },
	-- The Snow's a little bigger than the Forest's and the Desert's (decided 25 Nov 2026: "snow can use slightly bigger
	-- obstacles, theres space"; the amount proposed), still with half the runway open past every row.
	{ weights = { Pine = 4, IceCrystals = 4, Snowdrift = 3, IceBlocks = 2 }, small = true, scale = 1.25 },
	{ weights = { GiantLeaves = 4, JungleTree = 3, MudPit = 3, Flytrap = 3, PurpleRocks = 3 } },
	{ weights = { SeaRock = 4, SeaBoulders = 4, ReefRock = 3, Anchor = 3, Wreck = 2, SunkenBow = 2 } },
	-- A little bigger too (decided 25 Nov 2026: "volcanos can be slightly bigger as well"; the amount proposed).
	{ weights = { LavaPool = 3, Basalt = 3, LavaVent = 3, MagmaRock = 2, LavaCone = 3 }, scale = 1.25 },
	-- Giant trees, wide and tall (decided 25 Nov 2026).
	{ weights = { TarPit = 3, Fern = 4, Ribcage = 2, MossyBoulder = 3, DinoSkull = 2, GiantRock = 3, GiantTree = 3 } },
} :: { ZoneMix }

-- Layout. Obstacles stand in rows across the runway, a row every ROW_GAP_MIN to ROW_GAP_MAX studs.
-- The first row of a zone is FIRST_ROW studs past its start, so eggs land from their chute on clear ground.
Obstacles.FIRST_ROW = 90
-- No row within this many studs of the end of a zone.
Obstacles.LAST_ROW = 40
-- A little further apart than they were (54 to 74), so the runway is slightly less crowded (decided 24 Nov 2026).
Obstacles.ROW_GAP_MIN = 66
Obstacles.ROW_GAP_MAX = 92
-- How far an obstacle may sit in front of or behind the middle of its row.
Obstacles.ROW_JITTER = 4
-- Every row leaves at least one gap this wide, so the biggest egg can always get through.
Obstacles.MIN_GAP = 28
-- Room kept between an egg without a rider and an obstacle it steers round, in studs.
Obstacles.STEER_MARGIN = 1.5

-- Eggs nobody is riding roll straight on through obstacles, as if they were not there (decided 2 Dec 2026: "Eggs
-- shouldnt move out of the way of obstacles while not being ridden, any unridden eggs would simply clip through
-- obstacles"): they neither steer round them nor knock them, however heavy. Only a rider (on an egg or a pet) runs into
-- obstacles. false brings back the rule from before: eggs without a rider steer round obstacles (Shared/Obstacles
-- planPath), and those heavy enough to trample roll straight through them, knocking them flat. Either way, the
-- obstacles an egg is touching as someone gets on it do not count for that ride (Shared/Obstacles touching), so
-- nobody is hit the moment they climb onto an egg halfway through a rock.
Obstacles.RIDERLESS_PASS_THROUGH = true

-- What happens to an obstacle someone runs into (decided 26 Nov 2026: "they should also shake and then disappear after
-- being hit, regardless whether on an egg or riding a pet"; the times are proposed): it shakes for KNOCK_SHAKE seconds,
-- then sinks into the ground as it fades away over KNOCK_SINK, and is gone until KNOCK_RETURN seconds after the hit,
-- rising back out of the ground over the last KNOCK_RISE of them. From the moment it is hit until it is back, it is in
-- nobody's way. Everyone sees it go (Shared/Obstacles.knockLook works out how it looks from the time of the hit).
Obstacles.KNOCK_SHAKE = 0.45
Obstacles.KNOCK_SINK = 0.35
Obstacles.KNOCK_RETURN = 30
Obstacles.KNOCK_RISE = 0.8

-- A pet runs into obstacles with its body: PET_BODY_SHARE of its size each way from its middle (its tail, wings and
-- horns reach past that), and never less than PET_BODY_MIN studs.
Obstacles.PET_BODY_SHARE = 0.6
Obstacles.PET_BODY_MIN = 1.5

-- Pets trample obstacles around their size or smaller (decided 27 Nov 2026: "pets can trample any obstacle that is
-- around their size or smaller, any obstacles bigger, would have the normal effect"): the obstacle is knocked flat as
-- usual, and the pet is neither slowed nor costs its rider stamina. Size here is bulk: the cube root of width x length x
-- height, in studs, the way Config/Weights sizes pets. A pet tramples an obstacle up to PET_TRAMPLE_MARGIN times its
-- own bulk ("around their size"; proposed). Kinds in NEVER_TRAMPLED are too big for any pet, however heavy (the owner:
-- "the giant trees in prehistoric, would not have any pets large enough to trample them").
Obstacles.PET_TRAMPLE_MARGIN = 1.2
Obstacles.NEVER_TRAMPLED = { GiantTree = true } :: { [string]: boolean }

-- Each kind's bulk as built (Map/ObstacleModels: its box, crowns and all, measured on 27 Nov 2026 at many sizes):
-- `bulk` studs at its own footprint (hx, hz), times its size ^ `growth` for one bigger or smaller (1: everything grows
-- with it; less: its height stays about the same; 0: a tree whose crown is the same size whatever its trunk). Each is
-- within 15% of the measured bulk. Measure again if a kind's model changes much.
Obstacles.BULK = {
	-- Forest
	Log = { bulk = 7.5, growth = 0.9 },
	Boulder = { bulk = 7.6, growth = 1 },
	Stump = { bulk = 4.7, growth = 0.65 },
	Oak = { bulk = 30.1, growth = 0 },
	Bush = { bulk = 6.1, growth = 0.97 },
	Toadstools = { bulk = 5.5, growth = 1 },
	GiantStump = { bulk = 16.8, growth = 0.89 },
	Outcrop = { bulk = 20.1, growth = 0.88 },
	-- Desert
	Cactus = { bulk = 5.8, growth = 0.34 },
	Sandstone = { bulk = 10.9, growth = 0.67 },
	Tumbleweed = { bulk = 4.3, growth = 0.99 },
	SandGeyser = { bulk = 4, growth = 0.63 },
	Skull = { bulk = 4.8, growth = 0.64 },
	Butte = { bulk = 22.9, growth = 0.83 },
	-- Snow
	Pine = { bulk = 10.4, growth = 0.67 },
	IceBoulder = { bulk = 8.3, growth = 0.81 },
	Snowdrift = { bulk = 7.4, growth = 0.67 },
	Snowman = { bulk = 9.1, growth = 1 },
	IceBlocks = { bulk = 17.8, growth = 0.94 },
	IceCrystals = { bulk = 12.9, growth = 0.99 },
	-- Jungle
	GiantLeaves = { bulk = 5.4, growth = 0.54 },
	Bamboo = { bulk = 9.5, growth = 0.5 },
	JungleTree = { bulk = 23.9, growth = 0 },
	MudPit = { bulk = 8.9, growth = 0.58 },
	Flytrap = { bulk = 7.4, growth = 0.9 },
	TempleRuin = { bulk = 17.9, growth = 0.79 },
	PurpleRocks = { bulk = 16.8, growth = 0.98 },
	-- Ocean
	Coral = { bulk = 5.6, growth = 0.77 },
	SeaRock = { bulk = 10.9, growth = 0.96 },
	GiantClam = { bulk = 8.5, growth = 0.91 },
	Barrel = { bulk = 3.7, growth = 0.99 },
	Wreck = { bulk = 16.7, growth = 0.65 },
	Kelp = { bulk = 7.5, growth = 0.45 },
	SeaBoulders = { bulk = 7.4, growth = 0.99 },
	ReefRock = { bulk = 19.6, growth = 0.97 },
	Anchor = { bulk = 10.7, growth = 1 },
	SunkenBow = { bulk = 11.8, growth = 1.03 },
	-- Volcano
	LavaPool = { bulk = 5.8, growth = 0.58 },
	Basalt = { bulk = 8.7, growth = 0.52 },
	LavaVent = { bulk = 4.6, growth = 0.54 },
	ObsidianSpikes = { bulk = 5.3, growth = 0.42 },
	MagmaRock = { bulk = 7.2, growth = 1 },
	Crag = { bulk = 14.9, growth = 0.65 },
	LavaCone = { bulk = 16.3, growth = 0.97 },
	-- Prehistoric
	TarPit = { bulk = 8.3, growth = 0.58 },
	Fern = { bulk = 6.9, growth = 0.94 },
	Ribcage = { bulk = 10.1, growth = 0.62 },
	MossyBoulder = { bulk = 8, growth = 0.94 },
	DinoSkull = { bulk = 5.4, growth = 0.67 },
	GiantRock = { bulk = 19.9, growth = 0.91 },
	GiantTree = { bulk = 78, growth = 0.88 },
} :: { [string]: { bulk: number, growth: number } }

-- How much obstacles vary in size (decided 24 Nov 2026: "vary in size more, be potentially larger"): from SIZE_MIN
-- times a kind's footprint up to its grow plus GROW_BONUS times it. SIZE_SKEW keeps most of them near the small end
-- and the huge ones rare.
Obstacles.SIZE_MIN = 0.8
Obstacles.GROW_BONUS = 0.8
Obstacles.SIZE_SKEW = 1.6

-- Colossal stretches (decided 24 Nov 2026: "make some of the large obstacles be even larger in some areas"): each zone
-- has COLOSSAL_STRETCHES stretches of COLOSSAL_LENGTH studs, spread down it, where every row leads with one of the
-- zone's big kinds (BIG_HX or more across, half of it) and its big ones are COLOSSAL_MIN to COLOSSAL_MAX times the
-- biggest any of their kind gets elsewhere, though never so big they take more than COLOSSAL_SHARE of the runway's width.
Obstacles.BIG_HX = 9
Obstacles.COLOSSAL_STRETCHES = 2
Obstacles.COLOSSAL_LENGTH = 260
Obstacles.COLOSSAL_MIN = 1.3
Obstacles.COLOSSAL_MAX = 1.9
Obstacles.COLOSSAL_SHARE = 0.6
-- How much further from the rows either side a colossal row stands, so eggs without a rider have room to swerve
-- round it (its biggest obstacles reach about 40 studs in front and behind).
Obstacles.COLOSSAL_ROOM = 36

-- In a zone kept `small` (the first three, decided 25 Nov 2026; amounts proposed): no obstacle is wider than
-- SMALL_MAX_SHARE of the runway, and every row leaves at least SMALL_MIN_OPEN of the runway's width open in one gap,
-- so a rider always has a wide way past.
Obstacles.SMALL_MAX_SHARE = 0.2
Obstacles.SMALL_MIN_OPEN = 0.5

-- How many times its kind's footprint one obstacle is, from a random number between 0 and 1. In a zone kept `small`,
-- it never grows past its kind's own `grow`.
function Obstacles.sizeScale(of: Kind, roll: number, small: boolean?): number
	local largest = of.grow + (if small then 0 else Obstacles.GROW_BONUS)
	return Obstacles.SIZE_MIN + (largest - Obstacles.SIZE_MIN) * math.clamp(roll, 0, 1) ^ Obstacles.SIZE_SKEW
end

return Obstacles
