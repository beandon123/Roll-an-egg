--!strict
-- New looks for the Snow zone's pets (see PetModels/NewLooks): the Sabertooth Cat, Frost Wolf, Woolly Mammoth and
-- Yeti.

local Kit = require(script.Parent.Parent.Kit)
local Segmented = require(script.Parent.Parent.Segmented)
local Common = require(script.Parent.Common)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb

local rgb = Kit.rgb
local NEON = Kit.NEON
local vadd = Kit.vadd
local vscale = Kit.vscale
local vnorm = Kit.vnorm

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place

local T1 = Common.T1
local band = Common.band
local toes = Common.toes
local glare = Common.glare
local on = Common.on

local ICE = rgb(150, 214, 255)
local ICE_GLOW = rgb(170, 240, 255)

local Snow: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Sabertooth Cat, new look: a hulking frost smilodon, front-heavy with a sloping back, a silver-blue coat striped in
-- navy, a thick ruff, a big head under a heavy brow with a glowing rune on it, ice-blue eyes glaring, long flat
-- sabres frosted with light at their tips, a jaw that drops wide to roar, ice-crystal armour on its shoulders,
-- withers and hips, massive forelegs with claws of ice, and a short bobbed tail.

Snow.SabertoothCatNew = {
	name = "Sabertooth Cat (new look)",
	newLookOf = "SabertoothCat",
	trueWedges = true,
	skeleton = "Beast",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local FUR = rgb(170, 190, 210)
		local FUR_TOP = rgb(200, 216, 232)
		local NAVY = rgb(36, 50, 92)
		local BELLY = rgb(232, 240, 246)
		local DARK = rgb(24, 28, 44)
		local MOUTH = rgb(80, 30, 44)
		local SABRE = rgb(238, 244, 250)
		local EYE = rgb(120, 230, 255)

		local body = pet:limb("Body", { 0, 8.2, 0 })
		local trunk = chain(body, W, {
			{ 0, 8.8, 4.4, 4.2, 4.8 },
			{ 0, 8.4, 1.6, 4.6, 5.0 },
			{ 0, 7.8, -1.4, 4.2, 4.4 },
			{ 0, 7.5, -3.8, 3.8, 4.0 },
		}, { color = FUR, top = FUR_TOP, belly = BELLY })
		Common.stripes(body, trunk, NAVY)
		Common.crystals(body, trunk, 0.5, ICE, ICE_GLOW, 1, function(i)
			return i == 1 or i == 4
		end)
		local neck = chain(body, W, {
			{ 0, 10.8, 5.9, 3.0, 3.2 },
			{ 0, 9.8, 5.2, 3.8, 4.2 },
			{ 0, 9.0, 4.5, 4.2, 4.8 },
		}, { color = FUR, top = FUR_TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } })
		Common.mane(body, neck, 3, 0.6, 0.6, { FUR_TOP, FUR }, 2)
		Common.fringe(body, neck, 2, 0.5, 0.6, { BELLY, FUR_TOP }, 3)

		-- The head: big and broad under a heavy brow, a glowing rune on it, eyes glaring, and long flat sabres.
		local head = pet:limb("Head", { 0, 11.0, 6.0 })
		local H = frame({ 0, 11.6, 6.8 }, 0, -0.12, nil, nil, 0.72)
		block(head, H, { 0, 0.3, 0 }, { 4.6, 3.8, 4.0 }, FUR)
		block(head, H, { 0, 2.3, -0.1 }, { 3.6, 0.4, 3.4 }, FUR_TOP)
		block(head, H, { 0, -0.4, 3.0 }, { 3.2, 2.4, 2.8 }, FUR)
		block(head, H, { 0, 0.85, 2.9 }, { 2.4, 0.4, 2.6 }, FUR_TOP, nil, 0, -0.08)
		block(head, H, { 0, 0.3, 4.45 }, { 1.4, 0.8, 0.5 }, DARK)
		block(head, H, { 0, -1.2, 3.2 }, { 2.8, 0.6, 2.4 }, BELLY)
		block(head, H, { 0, 1.85, 1.7 }, { 4.0, 0.9, 1.4 }, FUR_TOP, nil, 0, -0.3)
		seg(head, H, { -0.6, 2.4, 2.2 }, { 0, 1.9, 2.5 }, 0.22, 0.2, ICE_GLOW, NEON, { 0, 0.5, 1 })
		seg(head, H, { 0.6, 2.4, 2.2 }, { 0, 1.9, 2.5 }, 0.22, 0.2, ICE_GLOW, NEON, { 0, 0.5, 1 })
		for _, s in { 1, -1 } do
			glare(head, frame({ 2.15 * s, 0.7, 1.4 }, -0.3 * s, 0, 0, H), s, DARK, EYE, 1.1, 0.42)
			block(head, H, { 1.7 * s, 2.3, -1.0 }, { 1.0, 1.0, 0.6 }, FUR_TOP)
			seg(head, H, { 2.3 * s, -0.1, 1.2 }, { 2.4 * s, -0.4, -1.0 }, 0.18, 0.2, NAVY, nil, { s, 0, 0 })
			-- The sabres, long and flat, frosted with light at their tips.
			spike(head, H, { 1.0 * s, -1.4, 3.6 }, { 1.1 * s, -5.8, 3.9 }, 0.95, 0.4, { s, 0, 0 }, SABRE)
			spike(head, H, { 1.06 * s, -4.5, 3.8 }, { 1.1 * s, -5.95, 3.95 }, 0.55, 0.5, { s, 0, 0 }, ICE_GLOW, NEON)
		end
		local jaw = pet:limb("Jaw", place(H, { 0, -1.2, 0.2 }), "Head")
		seg(jaw, H, { 0, -1.5, 0.4 }, { 0, -3.4, 3.2 }, 2.6, 0.9, FUR)
		seg(jaw, H, { 0, -1.1, 0.8 }, { 0, -2.9, 3.0 }, 2.0, 0.3, MOUTH)
		for _, s in { 1, -1 } do
			spike(jaw, H, { 0.8 * s, -2.9, 2.8 }, { 0.78 * s, -2.1, 2.7 }, 0.3, 0.28, { s, 0, 0 }, SABRE)
		end

		-- Massive forelegs armoured in ice at the shoulder, smaller hind legs, and claws of ice.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 2.2, 8.4, 4.4 }, function(leg)
			block(leg, W, { 2.5, 8.2, 4.3 }, { 2.6, 4.0, 3.4 }, FUR, nil, 0, 0, 0.08)
			block(leg, W, { 2.65, 10.2, 4.3 }, { 1.8, 0.4, 2.8 }, FUR_TOP, nil, 0, 0, 0.08)
			seg(leg, W, { 2.6, 7.0, 4.6 }, { 2.7, 4.0, 4.0 }, 2.4, 2.6, FUR, nil, { 0, 0, 1 }, 0.6)
			Kit.crystalCluster(leg, T1, { 3.5, 9.0, 4.0 }, { 1, 0.6, -0.4 }, 1.9, 2, ICE, ICE_GLOW, nil, NEON, 3)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 2.7, 4.0, 4.0 }, function(shin)
			seg(shin, W, { 2.7, 4.1, 4.0 }, { 2.7, 1.0, 4.6 }, 2.0, 2.1, FUR, nil, { 0, 0, 1 }, 0.5)
			block(shin, W, { 2.7, 0.6, 5.2 }, { 2.6, 1.2, 2.6 }, FUR)
			toes(shin, { 2.7, 0, 6.2 }, 4, 0.6, 0.6, 0.6, BELLY, ICE_GLOW, NEON)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 2.0, 7.8, -3.6 }, function(leg)
			local thigh = frame({ 2.3, 6.8, -3.6 }, 0, 0.3, 0.06)
			block(leg, thigh, { 0, 0, 0 }, { 2.2, 4.0, 3.2 }, FUR)
			block(leg, thigh, { 0.15, 1.4, 0 }, { 2.0, 1.0, 3.3 }, FUR_TOP)
			seg(leg, W, { 2.3, 5.4, -3.2 }, { 2.3, 4.2, -2.8 }, 1.9, 2.0, FUR, nil, { 0, 0, 1 }, 0.5)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 2.3, 4.2, -2.8 }, function(shin)
			seg(shin, W, { 2.3, 4.3, -2.8 }, { 2.3, 2.0, -4.2 }, 1.7, 1.8, FUR, nil, { 0, 0, 1 }, 0.5)
			seg(shin, W, { 2.3, 2.2, -4.2 }, { 2.3, 0.8, -3.6 }, 1.4, 1.4, FUR, nil, { 0, 0, 1 }, 0.5)
			block(shin, W, { 2.3, 0.5, -3.0 }, { 2.0, 1.0, 2.2 }, FUR)
			toes(shin, { 2.3, 0, -2.0 }, 4, 0.48, 0.5, 0.5, BELLY, ICE_GLOW, NEON)
		end, "BackLeftLeg")

		-- A short bobbed tail.
		local tail = pet:limb("Tail", { 0, 8.4, -4.2 })
		chain(tail, W, { { 0, 8.6, -4.2, 1.2, 1.2 }, { 0, 8.1, -5.6, 1.0, 1.0 } }, { color = FUR, top = FUR_TOP })
		Common.tuft(
			tail,
			{ 0, 8.0, -5.5 },
			{ 0, -0.3, -1 },
			{ 1, 0, 0 },
			3,
			0.3,
			0.9,
			0.5,
			{ 0, 1, 0 },
			{ BELLY, NAVY },
			6
		)

		pet:light(ICE_GLOW, 1.8, 18)
		pet:particles("Snow", rgb(235, 245, 255), 12)
		pet:aura(rgb(120, 200, 255), rgb(230, 250, 255))
		pet:seat(0, 10.6, -0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Frost Wolf, new look: a dire wolf of the glaciers. A pale coat with a dark slate saddle down its back, a thick mane
-- and a white bib, a dark mask round glowing ice-blue eyes with frost markings glowing back from them, tall ears,
-- a snarling jaw, ice crystals on its withers and hips, claws of ice, and a great bushy tail tipped with white.

Snow.FrostWolfNew = {
	name = "Frost Wolf (new look)",
	newLookOf = "FrostWolf",
	trueWedges = true,
	skeleton = "Beast",
	scale = 1,
	draw = function(pet)
		local PALE = rgb(206, 216, 228)
		local SLATE = rgb(70, 82, 106)
		local SLATE_DARK = rgb(44, 52, 72)
		local WHITE = rgb(244, 248, 252)
		local DARK = rgb(22, 26, 36)
		local MOUTH = rgb(80, 30, 44)
		local FANG = rgb(246, 248, 250)
		local EYE = rgb(120, 230, 255)

		local body = pet:limb("Body", { 0, 7.4, 0 })
		local trunk = chain(body, W, {
			{ 0, 7.8, 3.8, 3.0, 3.6 },
			{ 0, 7.5, 1.4, 3.4, 3.8 },
			{ 0, 7.2, -1.2, 3.0, 3.3 },
			{ 0, 7.4, -3.4, 2.6, 2.9 },
		}, { color = PALE, top = SLATE, belly = WHITE })
		Common.crystals(body, trunk, 0.45, ICE, ICE_GLOW, 2, function(i)
			return i == 1 or i == 4
		end)
		local neck = chain(body, W, {
			{ 0, 10.2, 5.3, 2.0, 2.2 },
			{ 0, 9.2, 4.7, 2.6, 2.9 },
			{ 0, 8.2, 3.9, 3.0, 3.4 },
		}, { color = PALE, top = SLATE, belly = WHITE, dorsal = { 0, 0.5, -1 } })
		Common.mane(body, neck, 3, 0.8, 0.55, { SLATE, PALE, SLATE_DARK }, 4)
		Common.fringe(body, neck, 2, 0.6, 0.55, { WHITE, PALE }, 5)

		-- The head: a dark mask round glaring ice-blue eyes, frost markings glowing back from them, tall ears, and a
		-- jaw that opens to snarl.
		local head = pet:limb("Head", { 0, 10.4, 5.5 })
		local H = frame({ 0, 10.9, 6.1 }, 0, -0.12, nil, nil, 0.55)
		block(head, H, { 0, 0.3, 0 }, { 3.6, 3.2, 3.6 }, PALE)
		block(head, H, { 0, 2.0, -0.1 }, { 2.8, 0.4, 3.2 }, SLATE)
		block(head, H, { 0, -0.5, 3.2 }, { 2.0, 1.6, 3.0 }, PALE)
		block(head, H, { 0, 0.4, 3.0 }, { 1.4, 0.35, 2.8 }, SLATE, nil, 0, -0.1)
		block(head, H, { 0, 0.0, 4.75 }, { 1.0, 0.7, 0.5 }, DARK)
		for _, s in { 1, -1 } do
			block(head, H, { 1.62 * s, 0.6, 1.1 }, { 0.5, 1.5, 2.4 }, SLATE_DARK)
			glare(head, frame({ 1.9 * s, 0.6, 1.2 }, -0.3 * s, 0, 0, H), s, DARK, EYE, 1.0, 0.4)
			seg(head, H, { 1.9 * s, 0.85, 0.3 }, { 1.85 * s, 1.5, -1.8 }, 0.2, 0.2, EYE, NEON, { s, 0, 0 })
			seg(head, H, { 1.9 * s, 0.3, 0.2 }, { 1.85 * s, 0.0, -1.6 }, 0.18, 0.2, EYE, NEON, { s, 0, 0 })
			spike(head, H, { 1.1 * s, 1.6, -0.6 }, { 1.6 * s, 4.6, -1.2 }, 1.4, 0.4, { 0, 0, 1 }, SLATE)
			spike(head, H, { 1.15 * s, 1.8, -0.5 }, { 1.5 * s, 3.8, -0.95 }, 0.7, 0.5, { 0, 0, 1 }, WHITE)
			spike(head, H, { 0.75 * s, -1.2, 4.1 }, { 0.72 * s, -2.3, 4.2 }, 0.36, 0.32, { s, 0, 0 }, FANG)
			-- A ruff of fur flaring back from each cheek.
			Common.tuft(
				head,
				place(H, { 1.7 * s, -0.4, -0.6 }),
				{ 0.6 * s, -0.2, -1 },
				{ 0, 1, 0 },
				3,
				0.3,
				1.4,
				0.45,
				{ s, 0, 0 },
				{ PALE, WHITE },
				12 + s
			)
		end
		local jaw = pet:limb("Jaw", place(H, { 0, -1.3, 0.4 }), "Head")
		seg(jaw, H, { 0, -1.6, 0.6 }, { 0, -2.6, 4.0 }, 1.8, 0.7, PALE)
		seg(jaw, H, { 0, -1.3, 1.0 }, { 0, -2.2, 3.8 }, 1.4, 0.25, MOUTH)
		for _, s in { 1, -1 } do
			spike(jaw, H, { 0.6 * s, -2.3, 3.6 }, { 0.58 * s, -1.4, 3.5 }, 0.32, 0.28, { s, 0, 0 }, FANG)
		end

		-- Long legs, white below, with claws of ice.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.3, 7.2, 3.6 }, function(leg)
			block(leg, W, { 1.45, 7.0, 3.6 }, { 1.6, 2.8, 2.2 }, PALE, nil, 0, 0, 0.06)
			seg(leg, W, { 1.5, 6.4, 3.7 }, { 1.5, 3.8, 3.9 }, 1.3, 1.4, PALE, nil, { 0, 0, 1 }, 0.4)
			Kit.crystalCluster(leg, T1, { 2.1, 7.8, 3.4 }, { 1, 0.7, -0.4 }, 1.3, 2, ICE, ICE_GLOW, nil, NEON, 5)
			Common.tuft(
				leg,
				{ 1.5, 5.4, 3.0 },
				{ 0, -1, -0.4 },
				{ 1, 0, 0 },
				2,
				0.4,
				1.0,
				0.4,
				{ 0, 0, 1 },
				{ PALE, WHITE },
				14
			)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 1.5, 3.8, 3.9 }, function(shin)
			seg(shin, W, { 1.5, 3.9, 3.9 }, { 1.5, 0.8, 4.1 }, 1.0, 1.1, WHITE, nil, { 0, 0, 1 }, 0.3)
			block(shin, W, { 1.5, 0.45, 4.5 }, { 1.3, 0.9, 1.6 }, WHITE)
			toes(shin, { 1.5, 0, 5.1 }, 3, 0.4, 0.4, 0.42, WHITE, ICE_GLOW, NEON)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 1.3, 7.2, -3.2 }, function(leg)
			local thigh = frame({ 1.5, 6.3, -3.2 }, 0, 0.28, 0.05)
			block(leg, thigh, { 0, 0, 0 }, { 1.6, 3.2, 2.6 }, PALE)
			block(leg, thigh, { 0.1, 1.1, 0 }, { 1.5, 0.9, 2.7 }, SLATE)
			seg(leg, W, { 1.5, 5.2, -3.0 }, { 1.5, 3.8, -2.6 }, 1.3, 1.4, PALE, nil, { 0, 0, 1 }, 0.4)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 1.5, 3.8, -2.6 }, function(shin)
			seg(shin, W, { 1.5, 3.9, -2.6 }, { 1.5, 1.8, -3.8 }, 1.1, 1.2, PALE, nil, { 0, 0, 1 }, 0.3)
			seg(shin, W, { 1.5, 2.0, -3.8 }, { 1.5, 0.7, -3.3 }, 0.9, 0.9, WHITE, nil, { 0, 0, 1 }, 0.3)
			block(shin, W, { 1.5, 0.45, -2.8 }, { 1.2, 0.9, 1.5 }, WHITE)
			toes(shin, { 1.5, 0, -2.2 }, 3, 0.38, 0.36, 0.4, WHITE, ICE_GLOW, NEON)
		end, "BackLeftLeg")

		-- The great bushy tail, slate above and pale beneath, white at the tip.
		local tail = pet:limb("Tail", { 0, 8.0, -3.8 })
		local tailBlocks = chain(tail, W, {
			{ 0, 8.0, -3.8, 1.6, 1.6 },
			{ 0, 7.4, -5.6, 1.9, 1.9 },
			{ 0, 6.4, -7.0, 1.6, 1.6 },
			{ 0, 5.2, -7.8, 1.1, 1.1 },
		}, { color = PALE, top = SLATE })
		Common.mane(tail, tailBlocks, 3, 0.9, 0.6, { SLATE, PALE }, 6)
		Common.fringe(tail, tailBlocks, 2, 0.6, 0.55, { PALE, WHITE }, 7)
		Common.tuft(tail, { 0, 5.2, -7.8 }, { 0, -1, -0.3 }, { 1, 0, 0 }, 3, 0.3, 1.2, 0.6, { 0, 0, 1 }, { WHITE }, 8)

		pet:light(ICE_GLOW, 1.4, 14)
		pet:particles("Snow", rgb(235, 245, 255), 10)
		pet:aura(rgb(120, 200, 255), rgb(230, 250, 255))
		pet:seat(0, 9.6, -0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Woolly Mammoth, new look: a mammoth with a towering hump, its shaggy brown wool hanging in long strands and capped
-- with snow, a domed head with small glowing eyes, a trunk curling forward at its tip, huge curling tusks banded with
-- glowing frost runes, glowing ice crystals growing from its back, and pillar legs with wool round them.

Snow.WoollyMammothNew = {
	name = "Woolly Mammoth (new look)",
	newLookOf = "WoollyMammoth",
	trueWedges = true,
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local WOOL = rgb(112, 72, 44)
		local WOOL_DARK = rgb(80, 50, 30)
		local WOOL_LIGHT = rgb(146, 100, 62)
		local SNOW = rgb(242, 247, 252)
		local SKIN = rgb(66, 50, 42)
		local TUSK = rgb(240, 230, 204)
		local FROST = rgb(110, 230, 255)
		local DARK = rgb(24, 20, 20)
		local WOOLS = { WOOL, WOOL_DARK, WOOL_LIGHT }

		local body = pet:limb("Body", { 0, 11.0, 0 })
		local trunk = chain(body, W, {
			{ 0, 11.8, 5.0, 7.0, 7.8 },
			{ 0, 11.6, 1.2, 7.8, 8.4 },
			{ 0, 11.0, -3.0, 7.6, 7.8 },
			{ 0, 10.8, -6.6, 6.6, 7.0 },
		}, { color = WOOL, top = SNOW, belly = WOOL_DARK })
		Common.fringe(body, trunk, 4, 0.8, 1.0, WOOLS, 1)
		Common.mane(body, trunk, 3, 0.35, 0.9, { SNOW, WOOL_LIGHT }, 2, function(i)
			return i == 1 or i == 4
		end)
		Common.crystals(body, trunk, 0.45, ICE, ICE_GLOW, 3, function(i)
			return i == 1 or i == 4
		end)

		-- The head: a high dome of wool capped with snow, small glowing eyes, little ears, a trunk curling forward,
		-- and great tusks sweeping out, down, forward and up, banded with glowing runes of frost.
		local head = pet:limb("Head", { 0, 13.4, 7.0 })
		local H = frame({ 0, 13.8, 8.0 }, 0, -0.1)
		block(head, H, { 0, 0.4, 0 }, { 5.4, 5.8, 4.4 }, WOOL)
		block(head, H, { 0, 3.6, -0.4 }, { 4.4, 1.4, 3.4 }, WOOL_LIGHT)
		block(head, H, { 0, 4.4, -0.4 }, { 3.6, 0.4, 2.8 }, SNOW)
		Common.tuft(
			head,
			place(H, { 0, 4.4, 0.6 }),
			{ 0, 0.6, -1 },
			{ 1, 0, 0 },
			4,
			0.8,
			2.0,
			0.8,
			{ 0, 1, 0 },
			WOOLS,
			9
		)
		for _, s in { 1, -1 } do
			glare(head, frame({ 2.75 * s, 0.9, 1.2 }, -0.3 * s, 0, 0, H), s, DARK, FROST, 0.8, 0.36)
			block(head, H, { 2.9 * s, 0.6, -1.0 }, { 0.6, 2.4, 2.0 }, WOOL_DARK, nil, 0.2 * s)
			Common.tuft(
				head,
				place(H, { 2.7 * s, 0.0, 0.2 }),
				{ 0.2 * s, -1, 0 },
				{ 0, 0, 1 },
				3,
				0.7,
				1.8,
				0.7,
				{ 1, 0, 0 },
				WOOLS,
				10 + s
			)
			local tusk = {
				place(H, { 1.6 * s, -1.6, 2.2 }),
				place(H, { 2.6 * s, -3.6, 4.0 }),
				place(H, { 3.2 * s, -5.2, 6.4 }),
				place(H, { 3.0 * s, -5.0, 9.2 }),
				place(H, { 2.0 * s, -3.2, 11.0 }),
				place(H, { 0.9 * s, -1.0, 11.4 }),
			}
			Common.branch(head, tusk, 1.3, TUSK, TUSK)
			for p = 2, 4 do
				band(
					head,
					tusk[p],
					tusk[p + 1],
					0.5,
					1.3 * (1 - 0.62 * (p - 1) / 5),
					1.3 * (1 - 0.62 * (p - 1) / 5),
					FROST
				)
			end
		end
		chain(head, H, {
			{ 0, -0.2, 2.4, 2.4, 2.4 },
			{ 0, -2.4, 3.4, 2.1, 2.1 },
			{ 0, -4.6, 3.8, 1.8, 1.8 },
			{ 0, -6.6, 3.6, 1.5, 1.5 },
			{ 0, -8.0, 4.4, 1.3, 1.3 },
			{ 0, -8.4, 5.6, 1.1, 1.1 },
		}, { color = SKIN, top = WOOL_DARK, stripe = WOOL_DARK, stripes = 2, glow = "SmoothPlastic" })

		-- Pillar legs with wool round their tops and pale toenails.
		local function leg(limb: Limb, top: Vec, bottom: Vec, w: number, seed: number)
			seg(limb, W, top, bottom, w, w, WOOL, nil, { 0, 0, 1 }, 0.6)
			Common.tuft(
				limb,
				vadd(top, { 0, -0.6, 0 }),
				{ 0, -1, 0 },
				{ 0, 0, 1 },
				3,
				w * 0.3,
				2.2,
				0.8,
				{ 1, 0, 0 },
				WOOLS,
				seed
			)
			Common.tuft(
				limb,
				vadd(top, { w * 0.5, -0.8, 0 }),
				{ 0.2, -1, 0 },
				{ 0, 0, 1 },
				3,
				w * 0.3,
				2.0,
				0.8,
				{ 1, 0, 0 },
				WOOLS,
				seed + 1
			)
		end
		local function foot(limb: Limb, at: Vec)
			block(limb, W, at, { 3.0, 1.2, 3.0 }, SKIN)
			for t = -1, 1 do
				block(limb, W, vadd(at, { t * 0.9, -0.2, 1.45 }), { 0.7, 0.6, 0.3 }, TUSK)
			end
		end
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 2.6, 10.2, 4.2 }, function(limb)
			leg(limb, { 2.8, 10.0, 4.2 }, { 2.9, 5.6, 4.4 }, 2.9, 20)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 2.9, 5.6, 4.4 }, function(limb)
			seg(limb, W, { 2.9, 5.6, 4.4 }, { 2.9, 1.0, 4.4 }, 2.6, 2.6, WOOL_DARK, nil, { 0, 0, 1 }, 0.6)
			foot(limb, { 2.9, 0.6, 4.5 })
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 2.6, 10.0, -5.6 }, function(limb)
			leg(limb, { 2.8, 9.8, -5.6 }, { 2.9, 5.6, -5.8 }, 2.8, 30)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 2.9, 5.6, -5.8 }, function(limb)
			seg(limb, W, { 2.9, 5.6, -5.8 }, { 2.9, 1.0, -5.8 }, 2.5, 2.5, WOOL_DARK, nil, { 0, 0, 1 }, 0.6)
			foot(limb, { 2.9, 0.6, -5.7 })
		end, "BackLeftLeg")

		local tail = pet:limb("Tail", { 0, 11.6, -7.0 })
		Common.tuft(tail, { 0, 11.8, -7.0 }, { 0, -1, -0.4 }, { 1, 0, 0 }, 3, 0.4, 2.4, 0.7, { 0, 0, 1 }, WOOLS, 4)

		pet:light(ICE_GLOW, 2, 22)
		pet:particles("Snow", rgb(235, 245, 255), 14)
		pet:aura(rgb(120, 200, 255), rgb(230, 250, 255))
		pet:seat(0, 16.2, -1.2)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Yeti, new look: the king of the mountains, more than five times a player's height. A great white mane over a navy
-- hide, shaggy fur falling from its shoulders, arms, back and legs, a broad navy chest, a navy face with ice-blue eyes
-- glaring from under a heavy brow and a roaring mouth full of fangs, great ram's horns curling round and tipped with
-- ice, glowing ice-crystal clusters bursting from its shoulders, forearms and spine, and huge navy fists and feet.

Snow.YetiNew = {
	name = "Yeti (new look)",
	newLookOf = "Yeti",
	trueWedges = true,
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local FUR = rgb(234, 240, 248)
		local FUR_SHADE = rgb(194, 208, 226)
		local FUR_BLUE = rgb(168, 186, 214)
		local HIDE = rgb(40, 54, 98)
		local HIDE_DARK = rgb(24, 30, 60)
		local HORN = rgb(84, 96, 130)
		local MOUTH = rgb(60, 20, 44)
		local FANG = rgb(246, 250, 255)
		local EYE = rgb(120, 230, 255)
		local FURS = { FUR, FUR_SHADE, FUR_BLUE }

		-- Shaggy fur falling from a line of points: `count` strands at each, hanging down and a little `out`.
		local function shag(
			limb: Limb,
			points: { Vec },
			out: Vec,
			count: number,
			long: number,
			width: number,
			seed: number
		)
			for k, p in points do
				Common.tuft(
					limb,
					p,
					vadd({ 0, -1, 0 }, vscale(out, 0.35)),
					vnorm({ out[3], 0, -out[1] }),
					count,
					width * 0.7,
					long,
					width,
					out,
					FURS,
					seed + k
				)
			end
		end

		-- The torso, standing upright and hunched: a great barrel of white fur rounded at the shoulders, chest and hips,
		-- a shaggy coat of it hanging in rows all round with icicles hanging from its hem, a broad navy chest and belly
		-- showing in front, crystals bursting from its spine.
		local body = pet:limb("Body", { 0, 10, 0 })
		local EGGS = {
			{ { 0, 15.6, 0.3 }, { 11.4, 14.0, 8.4 }, FUR },
			{ { 0, 20.6, -0.5 }, { 13.6, 6.4, 8.8 }, FUR_SHADE },
			{ { 0, 10.4, 0.1 }, { 9.6, 5.6, 7.2 }, FUR },
		}
		for _, e in EGGS do
			Kit.egg(body, e[1], e[2], nil, e[3])
		end
		-- How far the body reaches across (x) and front to back (z) at a height, and where its middle is.
		local function across(y: number): (number, number, number)
			local rx, rz, cz = 0, 0, 0.3
			for _, e in EGGS do
				local t = (y - e[1][2]) / (e[2][2] / 2)
				if math.abs(t) < 1 then
					local f = math.sqrt(1 - t * t)
					if e[2][1] / 2 * f > rx then
						rx, rz, cz = e[2][1] / 2 * f, e[2][3] / 2 * f, e[1][3]
					end
				end
			end
			return rx, rz, cz
		end
		local function front(y: number): number
			local _, rz, cz = across(y)
			return cz + rz
		end
		-- The chest and belly, navy hide following the curve of the body: broad pecs and rows of muscle.
		for k, row in { { 19.0, 6.4 }, { 17.4, 7.0 }, { 15.8, 6.8 }, { 14.2, 6.2 }, { 12.6, 5.6 }, { 11.0, 4.6 } } do
			local y = row[1]
			block(body, W, { 0, y, front(y) - 0.3 }, { row[2], 1.75, 1.0 }, HIDE_DARK, nil, 0, (k - 3.5) * 0.05)
		end
		for _, s in { 1, -1 } do
			block(body, W, { 1.65 * s, 17.9, front(17.9) + 0.15 }, { 3.0, 2.6, 0.8 }, HIDE, nil, 0.18 * s, 0.08)
			for _, y in { 15.0, 13.4, 11.8 } do
				block(body, W, { 0.95 * s, y, front(y) + 0.1 }, { 1.6, 1.3, 0.7 }, HIDE)
			end
		end
		-- The coat: rows of strands hanging all round it, but not over the chest, icicles hanging from its hem.
		for row = 0, 5 do
			local y = 21.6 - row * 2.3
			local rx, rz, cz = across(y)
			local count = 16
			for k = 0, count - 1 do
				local a = (k + (row % 2) * 0.5) / count * math.pi * 2
				local out = { math.sin(a), 0, math.cos(a) }
				local chest = out[3] > 0.55 and math.abs(out[1]) < 0.6 and row >= 1 and row <= 4
				if not chest then
					local at = { rx * 0.95 * out[1], y, cz + rz * 0.95 * out[3] }
					shag(body, { at }, out, 2, 2.8 + (row % 2) * 0.6, 1.0, row * 31 + k)
					if row == 5 and k % 2 == 0 then
						local drip = { rx * 1.0 * out[1], y - 1.6, cz + rz * 1.0 * out[3] }
						Kit.taper(body, vadd(drip, { 0, 0.6, 0 }), vadd(drip, { 0, -1.4, 0 }), 0.45, 0.4, out, ICE)
					end
				end
			end
		end
		for c, at in { { 0, 17.4, -3.6 }, { 0, 13.6, -3.4 } } do
			Kit.crystalCluster(body, T1, at, { 0, 0.5, -1 }, 3.6 - c * 0.4, 3, ICE, ICE_GLOW, nil, NEON, c * 2.3)
		end
		-- A great mane round the shoulders, behind the head.
		for a = 0, 8 do
			local angle = -math.pi * 0.6 + a * math.pi * 1.2 / 8
			local out = { math.sin(angle), math.cos(angle) * 0.6, -0.5 }
			Common.tuft(
				body,
				{ 3.6 * math.sin(angle), 21.4 + 1.4 * math.cos(angle), -0.4 },
				out,
				{ 0, 0, 1 },
				2,
				0.8,
				3.0,
				1.2,
				{ out[2], -out[1], 0 },
				FURS,
				30 + a
			)
		end

		-- The head, carried low and thrust forward between its hunched shoulders: a navy face in a white mane, made
		-- like a great ape's (the owner found the old one nearly all mouth): a heavy scowling brow under a fringe of
		-- fur, narrow eyes burning like ice, a scar down from the brow, high cheekbones, a broad flat nose, a muzzle
		-- with a snarling mouth (two fangs above, two below, ice glowing in its throat), a short tusk rising from
		-- each corner of its jaw, a white beard, and great curling ram's horns tipped with ice.
		local Y = frame({ 0, -1.6, 1.4 })
		local head = pet:limb("Head", place(Y, { 0, 22.4, 1.2 }))
		block(head, Y, { 0, 24.2, 1.2 }, { 5.8, 5.2, 5.0 }, FUR)
		block(head, Y, { 0, 23.7, 3.55 }, { 4.4, 4.0, 1.3 }, HIDE)
		-- The nose: a ridge down from the brow to a broad, flat nose with two nostrils.
		block(head, Y, { 0, 24.0, 4.45 }, { 0.9, 1.3, 0.6 }, HIDE)
		block(head, Y, { 0, 23.35, 4.8 }, { 1.6, 0.8, 0.6 }, HIDE_DARK)
		-- The muzzle, and the mouth in it, snarling.
		block(head, Y, { 0, 22.3, 4.35 }, { 3.2, 1.5, 1.2 }, HIDE)
		block(head, Y, { 0, 22.15, 4.92 }, { 2.2, 0.7, 0.16 }, MOUTH)
		block(head, Y, { 0, 22.15, 4.98 }, { 1.2, 0.3, 0.1 }, ICE_GLOW, NEON)
		block(head, Y, { 0, 21.35, 4.0 }, { 2.8, 0.8, 1.4 }, HIDE)
		seg(head, Y, { 1.95, 25.5, 4.24 }, { 1.75, 24.0, 4.24 }, 0.2, 0.18, rgb(150, 160, 190), nil, { 0, 0, 1 })
		for _, s in { 1, -1 } do
			block(head, Y, { 0.4 * s, 23.1, 5.12 }, { 0.42, 0.26, 0.1 }, rgb(10, 12, 24))
			spike(head, Y, { 0.75 * s, 22.5, 5.02 }, { 0.75 * s, 21.85, 5.05 }, 0.32, 0.24, { 0, 0, 1 }, FANG)
			spike(head, Y, { 0.45 * s, 21.8, 5.02 }, { 0.45 * s, 22.25, 5.05 }, 0.26, 0.22, { 0, 0, 1 }, FANG)
			-- The brow, the eyes under it, and the cheekbones.
			block(head, Y, { 1.05 * s, 25.1, 4.35 }, { 2.3, 0.75, 1.0 }, HIDE_DARK, nil, 0, -0.1, 0.3 * s)
			glare(head, frame({ 1.05 * s, 24.4, 4.25 }, -math.pi / 2 * s, -0.25, 0, Y), s, HIDE_DARK, EYE, 0.95, 0.38)
			block(head, Y, { 1.7 * s, 23.5, 4.0 }, { 1.0, 1.1, 0.9 }, HIDE)
			-- A short tusk rising from each corner of the jaw.
			spike(head, Y, { 1.25 * s, 21.4, 4.5 }, { 1.55 * s, 22.9, 5.05 }, 0.48, 0.4, { 0, 0, 1 }, FANG)
			-- Fur ringing the face.
			Common.tuft(
				head,
				place(Y, { 2.4 * s, 23.4, 3.2 }),
				{ s, -0.3, 0.2 },
				{ 0, 1, 0 },
				3,
				0.9,
				1.8,
				0.9,
				{ 0, 0, 1 },
				FURS,
				40 + s
			)
			-- A ram's horn, curling back, down and forward round the side of its head, tipped with ice.
			local horn = Common.spiral(
				place(Y, { 3.2 * s, 24.6, 0.4 }),
				{ -1, 0, 0 },
				{ 0, 1, 0.2 },
				1.05,
				-2.2 * s,
				2.2,
				0.9,
				10
			)
			Common.branch(head, horn, 1.6, HORN, ICE_GLOW, NEON)
			for p = 4, 8, 2 do
				band(
					head,
					horn[p],
					horn[p + 1],
					0.5,
					1.6 * (1 - 0.62 * (p - 1) / 10),
					1.6 * (1 - 0.62 * (p - 1) / 10),
					ICE_GLOW
				)
			end
		end
		Common.tuft(
			head,
			place(Y, { 0, 26.6, 1.6 }),
			{ 0, 0.6, -1 },
			{ 1, 0, 0 },
			5,
			0.9,
			2.4,
			1.0,
			{ 0, 1, 0 },
			FURS,
			50
		)
		-- A fringe of fur over the brow, and a white beard under the chin.
		Common.tuft(
			head,
			place(Y, { 0, 26.0, 3.7 }),
			{ 0, -0.25, 1 },
			{ 1, 0, 0 },
			5,
			0.85,
			0.9,
			0.8,
			{ 0, 1, 0 },
			FURS,
			46
		)
		Common.tuft(
			head,
			place(Y, { 0, 21.0, 3.9 }),
			{ 0, -1, 0.35 },
			{ 1, 0, 0 },
			5,
			0.6,
			1.6,
			0.8,
			{ 0, 0, 1 },
			FURS,
			44
		)

		-- A thick, rounded limb from `a` to `b`: a block with a second turned a quarter round inside it, so it reads
		-- as round rather than square.
		local function round(limb: Limb, a: Vec, b: Vec, w: number)
			seg(limb, W, a, b, w, w, FUR, nil, { 0, 0, 1 }, w * 0.25)
			seg(limb, W, a, b, w * 1.12, w * 1.12, FUR_SHADE, nil, { 1, 0, 1 }, w * 0.1)
		end

		-- Arms: thick and shaggy, ice crystals bursting from the shoulders, cuffs of glowing ice round the forearms
		-- with icicles hanging from them, and great clawed hands.
		pet:limbPair("LeftArm", "RightArm", { 6.2, 19.6, 0.4 }, function(arm)
			Kit.egg(arm, { 6.9, 19.8, 0.3 }, { 5.2, 5.0, 5.0 }, nil, FUR)
			round(arm, { 6.4, 20.2, 0.4 }, { 8.6, 13.6, 0.8 }, 3.6)
			shag(arm, { { 8.0, 19.4, 0.4 }, { 8.9, 16.6, 0.6 }, { 9.6, 14.2, 0.8 } }, { 1, 0, 0 }, 3, 2.6, 0.9, 60)
			shag(arm, { { 7.0, 19.0, 2.2 }, { 7.9, 16.2, 2.6 } }, { 0.3, 0, 1 }, 3, 2.2, 0.8, 63)
			shag(arm, { { 7.2, 19.2, -1.6 }, { 8.1, 16.4, -1.2 } }, { 0.3, 0, -1 }, 3, 2.4, 0.8, 66)
			Kit.crystalCluster(arm, T1, { 6.8, 22.0, 0.2 }, { 0.4, 1, -0.2 }, 4.0, 4, ICE, ICE_GLOW, nil, NEON, 1.1)
		end)
		pet:limbPair("LeftForearm", "RightForearm", { 8.6, 13.6, 0.8 }, function(forearm)
			local elbow, wrist = { 8.6, 13.6, 0.8 }, { 9.6, 6.6, 2.4 }
			round(forearm, elbow, wrist, 3.2)
			shag(forearm, { { 10.3, 12.0, 1.0 }, { 10.8, 9.6, 1.6 } }, { 1, 0, 0 }, 3, 2.2, 0.8, 70)
			-- Cuffs of ice, icicles hanging from them.
			band(forearm, elbow, wrist, 0.58, 3.6, 3.6, ICE, { 0, 0, 1 }, Common.SOLID)
			band(forearm, elbow, wrist, 0.66, 3.7, 3.7, ICE_GLOW, { 0, 0, 1 })
			for k = 0, 3 do
				local root =
					vadd(Kit.vlerp(elbow, wrist, 0.6), { 1.9 * math.cos(k * 1.6), -0.4, 1.9 * math.sin(k * 1.6) })
				Kit.taper(forearm, root, vadd(root, { 0, -1.3 - (k % 2) * 0.5, 0 }), 0.42, 0.38, { 1, 0, 0 }, ICE)
			end
			-- A shaggy cuff of fur over the wrist.
			Common.tuft(
				forearm,
				{ 9.6, 7.6, 3.6 },
				{ 0, -1, 0.3 },
				{ 1, 0, 0 },
				4,
				0.8,
				1.4,
				0.9,
				{ 0, 0, 1 },
				FURS,
				75
			)
			Common.tuft(
				forearm,
				{ 10.9, 7.6, 2.4 },
				{ 0.3, -1, 0 },
				{ 0, 0, 1 },
				3,
				0.8,
				1.4,
				0.9,
				{ 1, 0, 0 },
				FURS,
				77
			)
			-- A great hand hanging at its side the way a real one hangs, its palm turned in towards its leg (the owner
			-- found the old ones, palm forward with the thumb inside, back to front): a broad navy palm, knuckles along
			-- the back of the hand, four thick fingers curling in under it and a thumb in front, every claw ice.
			block(forearm, W, { 9.9, 5.0, 2.7 }, { 1.6, 2.8, 3.0 }, HIDE)
			block(forearm, W, { 10.55, 3.95, 2.7 }, { 0.5, 0.7, 3.0 }, HIDE_DARK)
			-- A claw of ice from a fingertip at `at`: reaching in the way the fingers curl, then hooking down, its point
			-- glowing.
			local function claw(at: Vec)
				local bend = vadd(at, { -0.55, -0.45, 0 })
				seg(forearm, W, at, bend, 0.5, 0.5, ICE, nil, { 0, 0, 1 }, 0.25)
				spike(
					forearm,
					W,
					vadd(bend, { 0.05, 0.1, 0 }),
					vadd(bend, { -0.15, -0.85, 0 }),
					0.5,
					0.44,
					{ 0, 0, -1 },
					ICE
				)
				spike(
					forearm,
					W,
					vadd(bend, { -0.07, -0.45, 0 }),
					vadd(bend, { -0.17, -0.95, 0 }),
					0.3,
					0.3,
					{ 0, 0, -1 },
					ICE_GLOW,
					NEON
				)
			end
			for t = 0, 3 do
				local z = 1.6 + t * 0.75
				local z2 = z + (t - 1.5) * 0.12
				local knuckle = { 10.0, 2.5, z2 }
				local tip = { 9.4, 1.75, z2 }
				seg(forearm, W, { 10.0, 3.9, z }, knuckle, 0.7, 0.7, HIDE, nil, { 1, 0, 0 }, 0.3)
				block(forearm, W, knuckle, { 0.78, 0.78, 0.8 }, HIDE_DARK)
				seg(forearm, W, knuckle, tip, 0.62, 0.62, HIDE, nil, { 1, 0, 0 }, 0.25)
				claw(tip)
			end
			seg(forearm, W, { 9.5, 5.0, 4.0 }, { 9.4, 4.0, 4.7 }, 0.78, 0.78, HIDE, nil, { 1, 0, 0 }, 0.3)
			seg(forearm, W, { 9.4, 4.0, 4.7 }, { 9.2, 3.3, 4.85 }, 0.66, 0.66, HIDE, nil, { 1, 0, 0 }, 0.25)
			claw({ 9.15, 3.35, 4.85 })
		end, "LeftArm")

		-- Legs: thick, rounded and shaggy, with broad navy feet and toes clawed in ice.
		pet:limbPair("LeftLeg", "RightLeg", { 3.0, 9.6, 0 }, function(leg)
			Kit.egg(leg, { 3.3, 8.4, 0.2 }, { 4.8, 5.6, 4.8 }, nil, FUR)
			round(leg, { 3.2, 10.0, 0 }, { 3.4, 5.0, 0.6 }, 3.8)
			shag(leg, { { 5.0, 9.4, 0.2 }, { 5.2, 7.0, 0.4 }, { 3.4, 8.0, -1.9 } }, { 0.8, 0, -0.6 }, 3, 2.4, 0.9, 80)
		end)
		pet:limbPair("LeftShin", "RightShin", { 3.4, 5.0, 0.6 }, function(shin)
			round(shin, { 3.4, 5.0, 0.6 }, { 3.4, 1.4, 0.6 }, 3.2)
			block(shin, W, { 3.4, 0.65, 1.3 }, { 3.4, 1.3, 3.8 }, HIDE)
			block(shin, W, { 3.4, 1.35, 1.6 }, { 2.8, 0.3, 2.8 }, HIDE_DARK)
			toes(shin, { 3.4, 0.12, 3.0 }, 4, 0.82, 1.0, 0.78, HIDE, ICE_GLOW, NEON)
			Common.tuft(shin, { 3.4, 2.4, 0.6 }, { 0, -1, 0.3 }, { 1, 0, 0 }, 4, 0.8, 1.6, 0.9, { 0, 0, 1 }, FURS, 90)
		end, "LeftLeg")

		pet:light(ICE_GLOW, 3, 32)
		pet:particles("Snow", rgb(235, 245, 255), 22)
		pet:aura(rgb(120, 200, 255), rgb(230, 250, 255))
		pet:seat(0, 22.4, -1.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Snow Hare, new look: a white hare tinged with frosty blue, long ears tipped in grey with frost glowing at their
-- points, big bright eyes, frosty whiskers, two little ice crystals on its back, big back feet, and a fluffy tail.

Snow.SnowHareNew = {
	name = "Snow Hare (new look)",
	newLookOf = "SnowHare",
	trueWedges = true,
	skeleton = "Quadruped",
	gait = "Hop",
	scale = 1,
	draw = function(pet)
		local WHITE = rgb(242, 246, 252)
		local FROST = rgb(214, 228, 246)
		local GREY = rgb(150, 160, 180)
		local DARK = rgb(30, 34, 50)
		local PINK = rgb(250, 190, 200)

		local body = pet:limb("Body", { 0, 1.7, -0.2 })
		local blocks = chain(
			body,
			W,
			{ { 0, 1.8, 0.6, 1.6, 1.6 }, { 0, 1.8, -0.8, 1.9, 1.9 }, { 0, 1.7, -1.5, 1.6, 1.6 } },
			{
				color = WHITE,
				top = FROST,
				belly = WHITE,
			}
		)
		Common.crystals(body, blocks, 0.45, ICE, ICE_GLOW, 3, function(i)
			return i == 2
		end)
		local head = pet:limb("Head", { 0, 2.4, 0.8 })
		block(head, W, { 0, 2.8, 1.2 }, { 1.6, 1.5, 1.5 }, WHITE)
		block(head, W, { 0, 2.5, 1.95 }, { 1.0, 0.8, 0.5 }, FROST)
		block(head, W, { 0, 2.75, 2.22 }, { 0.3, 0.22, 0.1 }, PINK)
		for _, s in { 1, -1 } do
			Common.eye(
				head,
				frame({ 0.78 * s, 2.95, 1.5 }, -0.4 * s, 0, 0, nil, 0.38),
				s,
				DARK,
				rgb(90, 140, 220),
				DARK
			)
			local ear = frame({ 0.4 * s, 4.7, 0.9 }, 0, -0.2, 0.18 * s)
			block(head, ear, { 0, 0, 0 }, { 0.55, 2.6, 0.3 }, WHITE)
			block(head, ear, { 0, 1.0, 0 }, { 0.6, 0.6, 0.34 }, GREY)
			Kit.taper(
				head,
				place(ear, { 0, 1.2, 0 }),
				place(ear, { 0, 1.8, 0 }),
				0.5,
				0.36,
				{ 0, 0, 1 },
				ICE_GLOW,
				NEON
			)
			for w = -1, 1, 2 do
				seg(head, W, { 0.5 * s, 2.55, 2.05 }, { 1.4 * s, 2.55 + w * 0.2, 2.2 }, 0.06, 0.06, ICE_GLOW, NEON)
			end
		end
		local function foot(at: Vec, size: Vec)
			return function(limb: Limb)
				block(limb, W, at, size, WHITE)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 0.5, 1.4, 0.6 },
			{ 0.5, 0.8, 0.8 },
			{ 0.5, 0.25, 0.9 },
			0.45,
			0.4,
			WHITE,
			foot({ 0.5, 0.2, 1.0 }, { 0.45, 0.4, 0.6 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 0.6, 1.7, -1.0 },
			{ 0.75, 0.9, -1.2 },
			{ 0.7, 0.25, -0.9 },
			0.9,
			0.5,
			WHITE,
			foot({ 0.7, 0.2, -0.4 }, { 0.55, 0.4, 1.5 })
		)
		local tail = pet:limb("Tail", { 0, 1.9, -1.9 })
		Kit.egg(tail, { 0, 1.95, -2.2 }, { 1.0, 1.0, 1.0 }, nil, WHITE)
		pet:seat(0, 2.9, -0.5)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Arctic Fox, new look: a white fox shaded in frosty blue, a thick ruff, a gem of glowing ice on its brow, frost
-- markings glowing back from its bright eyes, small rounded ears, and a huge fluffy tail.

Snow.ArcticFoxNew = {
	name = "Arctic Fox (new look)",
	newLookOf = "ArcticFox",
	trueWedges = true,
	skeleton = "Quadruped",
	scale = 1,
	draw = function(pet)
		local WHITE = rgb(246, 248, 252)
		local FROST = rgb(206, 222, 242)
		local DARK = rgb(30, 34, 50)
		local EYE = rgb(110, 180, 240)

		local body = pet:limb("Body", { 0, 2.2, 0 })
		local blocks = chain(
			body,
			W,
			{ { 0, 2.4, 1.4, 1.6, 1.7 }, { 0, 2.3, -0.2, 1.8, 1.8 }, { 0, 2.3, -1.6, 1.6, 1.7 } },
			{
				color = WHITE,
				top = FROST,
				belly = WHITE,
			}
		)
		Common.mane(body, blocks, 3, 0.4, 0.45, { WHITE, FROST }, 1, function(i)
			return i == 1
		end)
		Common.tuft(
			body,
			{ 0, 2.3, 1.5 },
			{ 0, -1, 0.3 },
			{ 1, 0, 0 },
			3,
			0.4,
			1.0,
			0.5,
			{ 0, 0, 1 },
			{ WHITE, FROST },
			2
		)
		local head = pet:limb("Head", { 0, 2.9, 1.8 })
		block(head, W, { 0, 3.2, 2.2 }, { 1.6, 1.4, 1.4 }, WHITE)
		block(head, W, { 0, 3.95, 2.1 }, { 1.2, 0.2, 1.0 }, FROST)
		block(head, W, { 0, 2.95, 3.2 }, { 0.8, 0.7, 1.2 }, WHITE)
		block(head, W, { 0, 3.1, 3.84 }, { 0.3, 0.24, 0.1 }, DARK)
		block(head, W, { 0, 3.7, 2.92 }, { 0.36, 0.36, 0.1 }, ICE_GLOW, NEON, 0, 0, math.pi / 4)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.78 * s, 3.35, 2.55 }, -0.4 * s, 0, 0, nil, 0.36), s, DARK, EYE, DARK)
			seg(head, W, { 0.82 * s, 3.55, 2.2 }, { 0.82 * s, 3.8, 1.6 }, 0.1, 0.1, ICE_GLOW, NEON, { s, 0, 0 })
			block(head, W, { 0.55 * s, 4.05, 1.9 }, { 0.5, 0.5, 0.3 }, WHITE, nil, 0, 0, 0.2 * s)
			Common.tuft(
				head,
				{ 0.85 * s, 2.9, 2.0 },
				{ s, -0.3, -0.3 },
				{ 0, 1, 0 },
				2,
				0.24,
				0.6,
				0.3,
				{ 0, 0, 1 },
				{ WHITE },
				s
			)
		end
		local function paw(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.5, 0.35, 0.6 }, WHITE)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 0.55, 1.9, 1.4 },
			{ 0.6, 1.0, 1.5 },
			{ 0.6, 0.25, 1.6 },
			0.5,
			0.42,
			WHITE,
			paw({ 0.6, 0.18, 1.75 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 0.6, 2.0, -1.6 },
			{ 0.65, 1.1, -1.85 },
			{ 0.65, 0.25, -1.6 },
			0.6,
			0.42,
			WHITE,
			paw({ 0.65, 0.18, -1.45 })
		)
		local tail = pet:limb("Tail", { 0, 2.5, -2.2 })
		local tailBlocks = chain(tail, W, {
			{ 0, 2.5, -2.2, 1.0, 1.0 },
			{ 0, 2.4, -3.3, 1.5, 1.5 },
			{ 0, 2.0, -4.4, 1.6, 1.6 },
			{ 0, 1.7, -5.3, 1.1, 1.1 },
		}, { color = WHITE, top = FROST })
		Common.mane(tail, tailBlocks, 3, 0.6, 0.4, { WHITE, FROST }, 4)
		Common.fringe(tail, tailBlocks, 1, 0.5, 0.4, { WHITE }, 5)
		pet:seat(0, 3.4, -0.3)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Reindeer, new look: a grey-brown reindeer with a shaggy white ruff, great branching antlers tipped with glowing
-- frost, a harness of red and gold hung with little golden bells, bright eyes, a dark muzzle, and dark hooves.

Snow.ReindeerNew = {
	name = "Reindeer (new look)",
	newLookOf = "Reindeer",
	trueWedges = true,
	skeleton = "Strider",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(126, 104, 84)
		local TOP = rgb(150, 128, 104)
		local WHITE = rgb(236, 232, 224)
		local DARK = rgb(40, 32, 28)
		local ANTLER = rgb(196, 176, 146)
		local RED = rgb(196, 40, 44)
		local GOLD = rgb(255, 194, 56)

		local body = pet:limb("Body", { 0, 6.0, 0 })
		local trunk = chain(body, W, {
			{ 0, 6.4, 3.4, 3.0, 3.4 },
			{ 0, 6.2, 1.0, 3.4, 3.6 },
			{ 0, 6.0, -1.6, 3.4, 3.4 },
			{ 0, 6.2, -3.6, 2.8, 3.0 },
		}, { color = HIDE, top = TOP, belly = WHITE })
		-- The harness: a red band round its chest edged in gold, bells hanging from it.
		local strap = trunk[1]
		body:part(strap[1], { strap[3][1] + 0.3, strap[3][2] + 0.3, 0.8 }, strap[2], RED)
		body:part(strap[1], { strap[3][1] + 0.4, strap[3][2] + 0.4, 0.25 }, strap[2], GOLD)
		for b = -1, 1 do
			Kit.egg(body, on(strap, b * 1.2, -strap[3][2] * 0.55 - 0.3, 0), { 0.5, 0.55, 0.5 }, nil, GOLD)
		end
		local neck = chain(body, W, {
			{ 0, 9.8, 5.0, 1.5, 1.6 },
			{ 0, 8.6, 4.6, 1.9, 2.0 },
			{ 0, 7.2, 3.8, 2.4, 2.6 },
		}, { color = HIDE, top = TOP, belly = WHITE, dorsal = { 0, 0.5, -1 } })
		Common.fringe(body, neck, 3, 0.7, 0.6, { WHITE }, 1)
		local head = pet:limb("Head", { 0, 10.0, 5.2 })
		local H = frame({ 0, 10.4, 5.8 }, 0, -0.25, nil, nil, 0.6)
		block(head, H, { 0, 0.2, 0 }, { 3.0, 2.8, 3.2 }, HIDE)
		block(head, H, { 0, 1.7, -0.1 }, { 2.2, 0.4, 2.8 }, TOP)
		block(head, H, { 0, -0.3, 3.0 }, { 2.2, 2.0, 3.2 }, HIDE)
		block(head, H, { 0, -0.3, 4.7 }, { 1.8, 1.6, 0.4 }, DARK)
		block(head, H, { 0, 0.4, 3.0 }, { 2.3, 0.4, 0.3 }, RED)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 1.55 * s, 0.6, 0.9 }, -0.3 * s, 0, 0, H, 0.55), s, DARK, DARK, DARK)
			spike(head, H, { 1.3 * s, 1.0, -0.8 }, { 3.0 * s, 1.4, -1.4 }, 1.0, 0.4, { 0, 1, 0 }, HIDE)
			-- The antlers: a main beam sweeping back and up, tines forward, glowing with frost at their points.
			local base = place(H, { 0.8 * s, 1.6, -0.6 })
			local beam = {
				base,
				vadd(base, { 0.8 * s, 1.4, -0.6 }),
				vadd(base, { 1.8 * s, 2.8, -1.0 }),
				vadd(base, { 2.4 * s, 4.2, -0.4 }),
				vadd(base, { 2.2 * s, 5.4, 0.6 }),
			}
			Common.branch(head, beam, 0.6, ANTLER, ICE_GLOW, NEON)
			for t, tine in { { 2, { 0.2 * s, 1.0, 1.4 } }, { 3, { 0.6 * s, 1.4, 1.0 } }, { 4, { 0.9 * s, 1.2, -0.4 } } } do
				local from = beam[tine[1]]
				local tip = vadd(from, tine[2])
				Common.branch(
					head,
					{ from, vadd(from, vscale(tine[2], 0.55)), tip },
					0.4 - t * 0.03,
					ANTLER,
					ICE_GLOW,
					NEON
				)
			end
		end
		local function hoof(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.9, 0.6, 1.0 }, DARK)
				block(limb, W, vadd(at, { 0, 0.5, -0.1 }), { 0.9, 0.4, 0.9 }, WHITE)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 1.1, 5.0, 3.2 },
			{ 1.2, 2.6, 3.4 },
			{ 1.2, 0.5, 3.5 },
			0.9,
			0.7,
			HIDE,
			hoof({ 1.2, 0.3, 3.6 }),
			"FrontLeftShin"
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 1.1, 5.2, -3.2 },
			{ 1.2, 2.8, -3.6 },
			{ 1.2, 0.5, -3.2 },
			1.0,
			0.7,
			HIDE,
			hoof({ 1.2, 0.3, -3.1 }),
			"BackLeftShin"
		)
		local tail = pet:limb("Tail", { 0, 7.0, -3.8 })
		Common.tuft(tail, { 0, 7.0, -3.8 }, { 0, 0.3, -1 }, { 1, 0, 0 }, 3, 0.3, 1.0, 0.5, { 0, 1, 0 }, { WHITE }, 3)
		pet:seat(0, 8.4, -0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Aurora Owl, new look: a great snowy owl of the polar night, white feathers flecked in silver, wings and tail whose
-- feathers fade into the glowing colours of the aurora (green, teal and violet), a crest of glowing stars on its
-- brow, huge pale glowing eyes in a round face, a hooked beak and frosted talons.

Snow.AuroraOwlNew = {
	name = "Aurora Owl (new look)",
	newLookOf = "AuroraOwl",
	trueWedges = true,
	skeleton = "Winged",
	gait = "Waddle",
	wingSpread = 1.35,
	scale = 1,
	draw = function(pet)
		local WHITE = rgb(244, 248, 252)
		local SILVER = rgb(196, 206, 224)
		local DARK = rgb(24, 26, 40)
		local GREEN = rgb(90, 255, 170)
		local TEAL = rgb(80, 220, 255)
		local VIOLET = rgb(190, 120, 255)
		local EYE = rgb(170, 240, 255)
		local BEAK = rgb(70, 80, 100)
		local AURORA = { GREEN, TEAL, VIOLET }

		local body = pet:limb("Body", { 0, 2.0, 0 })
		block(body, W, { 0, 4.6, 0 }, { 4.6, 5.6, 4.4 }, WHITE)
		block(body, W, { 0, 4.4, 1.8 }, { 3.6, 4.8, 0.9 }, WHITE)
		for r = 0, 4 do
			for _, s in { 1, -1 } do
				block(body, W, { 0.8 * s, 6.2 - r * 1.0, 2.28 }, { 0.6, 0.2, 0.1 }, SILVER)
			end
		end
		for r = 0, 3 do
			Common.tuft(
				body,
				{ 0, 7.0 - r * 1.4, -2.0 },
				{ 0, -1, -0.3 },
				{ 1, 0, 0 },
				5,
				0.8,
				1.6,
				0.8,
				{ 0, 0, 1 },
				{ WHITE, SILVER },
				r
			)
		end
		local head = pet:limb("Head", { 0, 7.4, 0.2 })
		block(head, W, { 0, 8.6, 0.2 }, { 4.6, 3.4, 3.8 }, WHITE)
		block(head, W, { 0, 8.5, 2.0 }, { 4.0, 3.0, 0.4 }, WHITE)
		for _, s in { 1, -1 } do
			block(head, W, { 1.0 * s, 8.7, 2.22 }, { 1.5, 1.5, 0.1 }, SILVER)
			block(head, W, { 1.0 * s, 8.7, 2.3 }, { 1.0, 1.0, 0.1 }, EYE, NEON)
			block(head, W, { 1.0 * s, 8.7, 2.38 }, { 0.5, 0.5, 0.1 }, DARK)
			block(head, W, { 0.8 * s, 8.95, 2.42 }, { 0.18, 0.18, 0.06 }, rgb(255, 255, 255), NEON)
			Kit.taper(head, { 1.5 * s, 10.0, 0.6 }, { 2.2 * s, 11.2, 0.0 }, 0.8, 0.4, { 0, 0, 1 }, SILVER)
		end
		spike(head, W, { 0, 8.3, 2.35 }, { 0, 7.4, 2.7 }, 0.5, 0.45, { 1, 0, 0 }, BEAK)
		-- A crest of glowing stars on its brow.
		for k = -2, 2 do
			local p = { k * 0.7, 10.2 + (2 - math.abs(k)) * 0.25, 1.0 - math.abs(k) * 0.3 }
			block(
				head,
				W,
				p,
				{ 0.7, 0.7, 0.24 },
				if k == 0 then rgb(255, 250, 200) else AURORA[(k + 3) % 3 + 1],
				NEON,
				0,
				0,
				math.pi / 4
			)
		end
		-- Wings whose feathers fade into the colours of the aurora.
		pet:limbPair("LeftWing", "RightWing", { 2.3, 6.4, 0 }, function(wing)
			for r = 0, 3 do
				for k = 0, 3 do
					Kit.feather(
						wing,
						{ 2.35 + r * 0.06, 6.8 - r * 0.6, 1.4 - k * 0.9 },
						{ 0.05, -0.8, -0.6 },
						2.6 + r * 0.7,
						0.9,
						0.3,
						{ 1, 0, 0 },
						{
							{ color = WHITE, to = 0.45 },
							{ color = SILVER, to = 0.6 },
							{ color = AURORA[(k + r) % 3 + 1], material = NEON, to = 1 },
						}
					)
				end
			end
		end)
		local function talons(limb: Limb)
			for t = -1, 1 do
				Kit.taper(
					limb,
					{ 1.0 + t * 0.4, 0.35, 1.2 },
					{ 1.0 + t * 0.5, 0.05, 1.9 },
					0.35,
					0.3,
					{ 0, 1, 0 },
					ICE_GLOW,
					NEON
				)
			end
		end
		Common.legPair(
			pet,
			"LeftLeg",
			{ 1.0, 2.2, 0.6 },
			{ 1.0, 1.2, 0.9 },
			{ 1.0, 0.35, 1.0 },
			1.0,
			0.6,
			WHITE,
			talons
		)
		local tail = pet:limb("Tail", { 0, 2.8, -2.0 })
		for k = -2, 2 do
			Kit.feather(tail, { k * 0.45, 2.8, -2.0 }, { k * 0.18, -0.5, -1 }, 2.6, 0.8, 0.3, { 0, 1, 0 }, {
				{ color = WHITE, to = 0.55 },
				{ color = AURORA[(k + 3) % 3 + 1], material = NEON, to = 1 },
			})
		end

		pet:light(TEAL, 2.4, 26)
		pet:particles("Snow", rgb(220, 255, 240), 16)
		pet:aura(rgb(90, 255, 170), rgb(190, 120, 255))
		pet:seat(0, 7.6, -1.2)
	end,
}

return Snow
