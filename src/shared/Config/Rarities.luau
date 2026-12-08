--!strict
-- Rarity tiers and the egg tuning that depends only on rarity.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.

export type RarityInfo = {
	order: number,
	-- Egg size multiplier, on top of the size its weight gives it (Shared/Weight): rarer eggs are a bit bigger (decided
	-- 27 Nov 2026; amounts proposed: an Eternal egg 1.4 times as big as a Common one of the same weight).
	size: number,
	-- Seconds of riding needed to claim the egg.
	claimTime: number,
	-- Studs per second the egg rolls down the runway (walking is 16): see rollSpeedOf below. Every egg is faster than
	-- walking.
	rollSpeed: number,
	-- Rhythm duel length and tempo (beats per minute).
	duelBeats: number,
	duelTempo: number,
	-- Seconds an egg of typical weight takes to grow in the pen at normal speed (decided 4 Dec 2026, the owner's
	-- ranges): `from` in the first zone with an egg of this rarity, rising to `to` in the last one with it, by the same
	-- share each zone along. Its weight then makes it quicker or slower (Config/Weights.HATCH_TIME; Shared/HatchMath).
	-- Divine has no runway egg yet, so it takes 8 hours anywhere.
	hatchTime: { from: number, to: number },
	-- RGB 0-255.
	color: { number },
	-- Whether every player gets an on-screen message (where and when) when one spawns.
	announce: boolean,
}

local Rarities = {}

-- Divine (decided 29 Nov 2026: "make a new divine tier" for the Golem Egg's rarest golem) is the rarest of all. Only
-- the Fortress Golem has it so far; no runway egg drops it yet (its rare-egg numbers wait in Config/Tuning).
Rarities.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Eternal", "Divine" }

-- How fast eggs roll. It depends only on rarity, never on the zone: every Mythic egg rolls at the same speed wherever
-- it is. A Common egg rolls at BASE_ROLL_SPEED studs per second, and each rarity up adds an equal share of
-- TOP_ROLL_BONUS, so an Eternal (RUNWAY_TOP_ORDER) rolls that much faster again: twice as fast as a Common. Every egg
-- was made 30% faster on 22 Nov 2026 (decided: the base was 27, then 35 studs a second for a Common up to 70 for an
-- Eternal), and 25% faster again on 24 Nov 2026 (decided): 44 for a Common up to 88 for an Eternal. Divine goes one
-- share past Eternal (94), so adding it changed no other rarity's speed.
Rarities.BASE_ROLL_SPEED = 27 * 1.3 * 1.25
Rarities.TOP_ROLL_BONUS = 1
-- The rarity the roll speeds are measured to (Eternal's place in Order).
Rarities.RUNWAY_TOP_ORDER = 8

-- The roll speed of the rarity at this place in Order (1 = Common), to the nearest stud per second.
-- `base` is the Common speed to work from (BASE_ROLL_SPEED if not given).
function Rarities.rollSpeedOf(order: number, base: number?): number
	local share = (order - 1) / (Rarities.RUNWAY_TOP_ORDER - 1)
	return math.round((base or Rarities.BASE_ROLL_SPEED) * (1 + Rarities.TOP_ROLL_BONUS * share))
end

local info: { [string]: RarityInfo } = {
	Common = {
		order = 1,
		size = 1,
		claimTime = 5,
		rollSpeed = Rarities.rollSpeedOf(1),
		duelBeats = 6,
		duelTempo = 90,
		hatchTime = { from = 10, to = 20 },
		color = { 205, 210, 215 },
		announce = false,
	},
	Uncommon = {
		order = 2,
		size = 1.05,
		claimTime = 7,
		rollSpeed = Rarities.rollSpeedOf(2),
		duelBeats = 6,
		duelTempo = 100,
		hatchTime = { from = 30, to = 60 },
		color = { 95, 205, 95 },
		announce = false,
	},
	Rare = {
		order = 3,
		size = 1.1,
		claimTime = 9,
		rollSpeed = Rarities.rollSpeedOf(3),
		duelBeats = 8,
		duelTempo = 110,
		hatchTime = { from = 60, to = 2 * 60 },
		color = { 70, 140, 255 },
		announce = false,
	},
	Epic = {
		order = 4,
		size = 1.15,
		claimTime = 12,
		rollSpeed = Rarities.rollSpeedOf(4),
		duelBeats = 8,
		duelTempo = 125,
		hatchTime = { from = 3 * 60, to = 6 * 60 },
		color = { 170, 90, 230 },
		announce = false,
	},
	Legendary = {
		order = 5,
		size = 1.2,
		claimTime = 15,
		rollSpeed = Rarities.rollSpeedOf(5),
		duelBeats = 10,
		duelTempo = 135,
		hatchTime = { from = 7 * 60, to = 15 * 60 },
		color = { 255, 190, 40 },
		announce = false,
	},
	Mythic = {
		order = 6,
		size = 1.25,
		claimTime = 18,
		rollSpeed = Rarities.rollSpeedOf(6),
		duelBeats = 10,
		duelTempo = 150,
		hatchTime = { from = 15 * 60, to = 30 * 60 },
		color = { 255, 70, 110 },
		announce = false,
	},
	Secret = {
		order = 7,
		size = 1.3,
		claimTime = 22,
		rollSpeed = Rarities.rollSpeedOf(7),
		duelBeats = 12,
		duelTempo = 160,
		hatchTime = { from = 30 * 60, to = 2 * 60 * 60 },
		color = { 45, 45, 60 },
		announce = true,
	},
	Eternal = {
		order = 8,
		size = 1.4,
		claimTime = 26,
		rollSpeed = Rarities.rollSpeedOf(8),
		duelBeats = 12,
		duelTempo = 170,
		hatchTime = { from = 2 * 60 * 60, to = 6 * 60 * 60 },
		color = { 150, 255, 245 },
		announce = true,
	},
	-- Radiant pale gold (proposed; drawn shimmering gold, white and pink in the UI, Ui/CardBits.divineGradient).
	Divine = {
		order = 9,
		size = 1.5,
		claimTime = 30,
		rollSpeed = Rarities.rollSpeedOf(9),
		duelBeats = 14,
		duelTempo = 180,
		hatchTime = { from = 8 * 60 * 60, to = 8 * 60 * 60 },
		color = { 255, 226, 140 },
		announce = true,
	},
}

Rarities.Info = info

return Rarities
