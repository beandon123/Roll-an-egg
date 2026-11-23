--!strict
-- New looks for the Desert's pets (see PetModels/NewLooks), and the Horned Lizard, the first pet in the game drawn in
-- the new style from the start (it took the Meerkat's place).

local Kit = require(script.Parent.Parent.Kit)
local Segmented = require(script.Parent.Parent.Segmented)
local Common = require(script.Parent.Common)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb
type Tile = Segmented.Tile

local rgb = Kit.rgb
local NEON = Kit.NEON
local vadd = Kit.vadd
local vscale = Kit.vscale
local vlerp = Kit.vlerp

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place

local band = Common.band
local toes = Common.toes
local glare = Common.glare
local on = Common.on

local Desert: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Sphinx, new look: an imposing living colossus of dark, weathered sandstone with turquoise light shining through
-- every crack, a lion's body, the striped gold-and-lapis headdress and beard of a pharaoh with a cobra rearing at its
-- brow, its hood flared and its eyes alight, a calm, stern face (the owner asked for a neutral one) with level
-- turquoise eyes under a straight brow, lined in lapis, its mouth closed, a gold collar, great wings of gold, lapis
-- and turquoise feathers raised up and back from its shoulders, a glowing ankh on its chest, glowing inscriptions
-- down its flanks, and great clawed paws.

Desert.SphinxNew = {
	name = "Sphinx (new look)",
	newLookOf = "Sphinx",
	trueWedges = true,
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local SAND = rgb(176, 138, 88)
		local SAND_TOP = rgb(204, 166, 112)
		local SAND_DARK = rgb(128, 96, 60)
		local GOLD = rgb(255, 194, 56)
		local LAPIS = rgb(36, 60, 156)
		local TURQUOISE = rgb(44, 186, 176)
		local GLOW = rgb(70, 255, 230)
		local DARK = rgb(26, 18, 14)
		local FANG = rgb(246, 236, 214)

		local function stone(t: Tile): (Color?, string?)
			local n = Kit.patches(t.at, 2.6)
			if t.normal[2] > 0.55 then
				return SAND_TOP, nil
			elseif n < 0.3 then
				return SAND_DARK, nil
			end
			return SAND, nil
		end
		local function style(thick: number, seed: number): Segmented.RockStyle
			return { thick = thick, gap = 0.22, core = GLOW, crack = GLOW, crackShare = 0.25, seed = seed, pick = stone }
		end

		-- The lion's body in blocks of sandstone: a deep chest, a long belly, haunches.
		local body = pet:limb("Body", { 0, 9.6, 0 })
		Segmented.boulder(body, W, { 0, 10.0, 4.0 }, { 3.6, 3.6, 3.2 }, 5, 11, style(0.7, 1))
		Segmented.pillar(body, W, { 0, 9.8, 2.4 }, { 0, 10.0, -4.6 }, 3.2, 3.0, 3, 10, style(0.6, 2))
		Segmented.boulder(body, W, { 0, 10.2, -5.4 }, { 3.4, 3.2, 3.0 }, 5, 10, style(0.7, 3))
		-- The glowing ankh on its chest, and inscriptions glowing in a band down each flank.
		Common.ankh(body, { 0, 10.2, 7.32 }, { 0, 1, 0 }, { 0, 0, 1 }, 2.8, GLOW)
		for _, s in { 1, -1 } do
			for k = 1, 7 do
				local z = 2.8 - k * 1.0
				local x = 3.3 * s
				if k % 3 == 1 then
					seg(body, W, { x, 8.4, z }, { x, 9.6, z }, 0.22, 0.2, GLOW, NEON, { s, 0, 0 })
				elseif k % 3 == 2 then
					block(body, W, { x, 9.0, z }, { 0.2, 0.55, 0.55 }, GLOW, NEON, 0, 0, math.pi / 4)
				else
					seg(body, W, { x, 8.5, z - 0.25 }, { x, 9.0, z + 0.25 }, 0.2, 0.2, GLOW, NEON, { s, 0, 0 })
					seg(body, W, { x, 9.0, z + 0.25 }, { x, 9.5, z - 0.25 }, 0.2, 0.2, GLOW, NEON, { s, 0, 0 })
				end
			end
			seg(body, W, { 3.42 * s, 10.0, 3.2 }, { 3.42 * s, 10.0, -5.8 }, 0.16, 0.18, GOLD, nil, { s, 0, 0 })
			seg(body, W, { 3.42 * s, 8.0, 3.2 }, { 3.42 * s, 8.0, -5.8 }, 0.16, 0.18, GOLD, nil, { s, 0, 0 })
			-- A great wing raised up and back from the shoulder: a gold leading edge, and rows of gold, then lapis, then
			-- long turquoise feathers hanging from it, glowing at their tips.
			local root, elbow, tip = { 3.0 * s, 12.6, 3.0 }, { 4.6 * s, 17.4, 0.4 }, { 5.6 * s, 21.6, -4.6 }
			Common.branch(body, { root, elbow, tip }, 1.1, GOLD, GOLD)
			for row, look in { { GOLD, 1.8, 0 }, { LAPIS, 3.2, 0.55 }, { TURQUOISE, 5.2, 1.1 } } do
				local color, long, drop = look[1], look[2], look[3]
				for k = 0, 7 do
					local t = 0.08 + k / 7 * 0.9
					local along = if t < 0.5 then vlerp(root, elbow, t * 2) else vlerp(elbow, tip, t * 2 - 1)
					local base = vadd(along, { 0.12 * s * row, -drop, -drop * 0.4 })
					local length = long * (0.7 + 0.5 * t)
					Kit.feather(body, base, { 0.08 * s, -0.75, -1 }, length, 0.9, 0.3 + row * 0.04, { s, 0, 0 }, {
						{ color = color, to = 0.8 },
						{ color = if row == 3 then GLOW else color, material = if row == 3 then NEON else nil, to = 1 },
					})
				end
			end
		end
		-- The neck, a broad collar of gold and lapis at its foot.
		Segmented.pillar(body, W, { 0, 12.0, 5.2 }, { 0, 14.2, 6.4 }, 2.4, 2.1, 2, 9, style(0.5, 4))
		band(body, { 0, 12.4, 5.4 }, { 0, 15.2, 6.8 }, 0.18, 5.0, 4.8, GOLD, { 0, 0.4, -1 }, Common.SOLID)
		seg(body, W, { 0, 12.95, 5.65 }, { 0, 13.25, 5.8 }, 5.5, 5.3, LAPIS, nil, { 0, 0.4, -1 })
		band(body, { 0, 12.4, 5.4 }, { 0, 15.2, 6.8 }, 0.36, 5.8, 5.6, GOLD, { 0, 0.4, -1 }, Common.SOLID)

		-- The head: a stern carved face with glowing turquoise eyes, the striped headdress with its lappets falling
		-- to the chest, the golden cobra at its brow, and the plaited beard of a pharaoh.
		local head = pet:limb("Head", { 0, 14.2, 6.4 })
		local H = frame({ 0, 15.6, 7.6 }, 0, 0, nil, nil, 0.9)
		block(head, H, { 0, 0, 0.5 }, { 3.2, 3.6, 3.0 }, SAND)
		block(head, H, { 0, -0.1, 2.25 }, { 0.7, 1.1, 0.6 }, SAND_DARK, nil, 0, 0.3)
		-- A closed mouth, calm and stern, full lips carved under it.
		block(head, H, { 0, -1.0, 2.02 }, { 1.3, 0.12, 0.12 }, DARK)
		block(head, H, { 0, -1.22, 2.06 }, { 0.9, 0.22, 0.14 }, SAND_DARK)
		for _, s in { 1, -1 } do
			-- A straight brow over level eyes, lined out to the side in lapis.
			block(head, H, { 0.75 * s, 0.95, 2.1 }, { 1.3, 0.3, 0.4 }, SAND_DARK)
			glare(head, frame({ 0.75 * s, 0.45, 2.05 }, -math.pi / 2 * s, 0.18, 0, H), s, DARK, GLOW, 0.9, 0.36)
			block(head, H, { 1.35 * s, 0.45, 2.0 }, { 0.9, 0.12, 0.16 }, LAPIS)
		end
		-- The headdress: a crown of lapis striped in gold over the head, lappets falling down beside the face.
		block(head, H, { 0, 2.15, 0.2 }, { 4.2, 1.2, 3.9 }, LAPIS)
		for k = -3, 3, 2 do
			block(head, H, { k * 0.55, 2.15, 0.2 }, { 0.5, 1.28, 3.98 }, GOLD)
		end
		block(head, H, { 0, 2.82, 0.2 }, { 3.6, 0.2, 3.4 }, GOLD)
		block(head, H, { 0, 0.4, -1.7 }, { 3.8, 3.4, 1.4 }, LAPIS)
		for _, s in { 1, -1 } do
			block(head, H, { 2.05 * s, -1.0, 0.6 }, { 0.8, 4.6, 2.8 }, LAPIS, nil, 0, 0, 0.1 * s)
			for k = 0, 4 do
				block(head, H, { 2.05 * s, 0.8 - k * 0.9, 0.6 }, { 0.86, 0.34, 2.86 }, GOLD, nil, 0, 0, 0.1 * s)
			end
		end
		-- The golden cobra rearing at its brow, its hood flared, its eyes and the marks on its hood glowing, fanged.
		seg(head, H, { 0, 2.6, 2.15 }, { 0, 4.2, 2.4 }, 0.5, 0.5, GOLD)
		block(head, H, { 0, 3.8, 2.42 }, { 1.8, 1.6, 0.24 }, GOLD)
		block(head, H, { 0, 3.8, 2.56 }, { 0.9, 0.9, 0.1 }, GLOW, NEON, 0, 0, math.pi / 4)
		block(head, H, { 0, 4.5, 2.62 }, { 0.5, 0.36, 0.5 }, GOLD)
		for _, s in { 1, -1 } do
			block(head, H, { 0.14 * s, 4.58, 2.82 }, { 0.14, 0.14, 0.16 }, GLOW, NEON)
			spike(head, H, { 0.12 * s, 4.34, 2.82 }, { 0.12 * s, 4.0, 2.86 }, 0.12, 0.1, { 0, 0, 1 }, FANG)
		end
		-- The beard, plaited in gold and lapis.
		seg(head, H, { 0, -1.6, 1.7 }, { 0, -3.4, 1.9 }, 0.8, 0.8, GOLD)
		for k = 0, 2 do
			band(
				head,
				place(H, { 0, -1.6, 1.7 }),
				place(H, { 0, -3.4, 1.9 }),
				0.2 + k * 0.3,
				0.6,
				0.6,
				LAPIS,
				nil,
				Common.SOLID
			)
		end

		-- Legs of sandstone and great paws with golden claws.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 2.2, 9.0, 4.4 }, function(leg)
			Segmented.pillar(leg, W, { 2.4, 9.6, 4.4 }, { 2.6, 5.0, 4.8 }, 1.5, 1.3, 2, 7, style(0.45, 5))
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 2.6, 5.0, 4.8 }, function(shin)
			Segmented.pillar(shin, W, { 2.6, 5.0, 4.8 }, { 2.6, 1.6, 5.0 }, 1.3, 1.3, 2, 7, style(0.45, 6))
			block(shin, W, { 2.6, 0.8, 5.8 }, { 2.8, 1.6, 3.2 }, SAND)
			block(shin, W, { 2.6, 1.65, 5.6 }, { 2.2, 0.2, 2.4 }, SAND_TOP)
			band(shin, { 2.6, 5.0, 4.8 }, { 2.6, 1.6, 5.0 }, 0.75, 2.6, 2.6, GOLD, nil, Common.SOLID)
			toes(shin, { 2.6, 0, 7.2 }, 4, 0.66, 0.6, 0.62, SAND, GOLD)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 2.2, 9.4, -5.2 }, function(leg)
			Segmented.boulder(leg, W, { 2.6, 8.6, -5.4 }, { 1.6, 2.4, 2.0 }, 4, 8, style(0.5, 7))
			Segmented.pillar(leg, W, { 2.6, 7.0, -5.6 }, { 2.6, 4.4, -6.2 }, 1.3, 1.2, 1, 7, style(0.45, 8))
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 2.6, 4.4, -6.2 }, function(shin)
			Segmented.pillar(shin, W, { 2.6, 4.4, -6.2 }, { 2.6, 1.4, -5.6 }, 1.2, 1.2, 2, 7, style(0.45, 9))
			block(shin, W, { 2.6, 0.7, -4.8 }, { 2.6, 1.4, 3.0 }, SAND)
			band(shin, { 2.6, 4.4, -6.2 }, { 2.6, 1.4, -5.6 }, 0.75, 2.4, 2.4, GOLD, nil, Common.SOLID)
			toes(shin, { 2.6, 0, -3.6 }, 4, 0.62, 0.5, 0.58, SAND, GOLD)
		end, "BackLeftLeg")

		-- A long lion's tail with a tuft of lapis and gold.
		local tail = pet:limb("Tail", { 0, 10.4, -8.2 })
		local tailBlocks = chain(tail, W, {
			{ 0, 10.4, -8.2, 0.9, 0.9 },
			{ 0.4, 8.4, -10.0, 0.8, 0.8 },
			{ 0.8, 6.6, -10.4, 0.7, 0.7 },
			{ 1.0, 5.4, -9.6, 0.6, 0.6 },
		}, { color = SAND, top = SAND_TOP })
		local last = tailBlocks[#tailBlocks]
		Common.tuft(
			tail,
			on(last, 0, 0, last[3][3] * 0.5),
			{ 0.2, -1, 0.6 },
			{ 1, 0, 0 },
			3,
			0.25,
			1.4,
			0.5,
			{ 0, 0, 1 },
			{ LAPIS, GOLD },
			4
		)

		pet:light(GLOW, 2.2, 24)
		pet:particles("Sparkles", rgb(255, 220, 120), 14)
		pet:aura(rgb(60, 230, 210), rgb(255, 214, 110))
		pet:seat(0, 14.0, -1.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Pharaoh Jackal, new look: a tall, sleek black jackal of the pharaohs' tombs with a blue sheen down its back, a broad
-- collar of gold, lapis and turquoise rings with an ankh hanging from it, a long muzzle, glowing gold eyes lined in
-- gold, tall ears cuffed in gold, a golden cobra at its brow, gold cuffs on its legs, a glowing gold ankh on each
-- flank, and a long tail ringed with gold at its tip.

Desert.PharaohJackalNew = {
	name = "Pharaoh Jackal (new look)",
	newLookOf = "PharaohJackal",
	trueWedges = true,
	skeleton = "Strider",
	scale = 1,
	draw = function(pet)
		local BLACK = rgb(30, 28, 36)
		local SHEEN = rgb(52, 54, 76)
		local BELLY = rgb(48, 44, 56)
		local GOLD = rgb(255, 194, 56)
		local GOLD_GLOW = rgb(255, 210, 90)
		local LAPIS = rgb(40, 70, 172)
		local TURQUOISE = rgb(50, 200, 190)
		local EYE = rgb(255, 200, 60)
		local RED = rgb(220, 40, 40)
		local CLAW = rgb(20, 18, 24)

		local body = pet:limb("Body", { 0, 7.2, 0 })
		local trunk = chain(body, W, {
			{ 0, 7.4, 3.4, 2.6, 3.0 },
			{ 0, 7.2, 1.2, 2.9, 3.2 },
			{ 0, 7.1, -1.2, 2.8, 3.0 },
			{ 0, 7.3, -3.4, 2.5, 2.8 },
		}, { color = BLACK, top = SHEEN, belly = BELLY })
		-- A glowing ankh on each flank.
		for _, s in { 1, -1 } do
			Common.ankh(
				body,
				on(trunk[2], s * (trunk[2][3][1] * 0.5 + 0.08), 0.1, 0.4),
				{ 0, 1, 0 },
				{ s, 0, 0 },
				2.0,
				GOLD_GLOW
			)
			-- A row of glowing glyphs down each flank behind the ankh, and a gold line along the top of the back.
			local b = trunk[#trunk]
			for g = 0, 3 do
				local at = on(b, s * (b[3][1] * 0.5 + 0.06), -0.4 + (g % 2) * 0.8, b[3][3] * (-0.36 + g * 0.24))
				if g % 2 == 0 then
					seg(
						body,
						W,
						vadd(at, { 0, -0.35, 0 }),
						vadd(at, { 0, 0.35, 0 }),
						0.18,
						0.18,
						GOLD_GLOW,
						NEON,
						{ s, 0, 0 }
					)
				else
					block(body, W, at, { 0.16, 0.4, 0.4 }, GOLD_GLOW, NEON, 0, 0, math.pi / 4)
				end
			end
		end
		for _, b in trunk do
			body:part(on(b, 0, b[3][2] * 0.57 + 0.04, 0), { 0.3, 0.1, b[3][3] * 0.9 }, b[2], GOLD)
		end
		-- The neck, the broad collar of rings round its foot and an ankh hanging from it.
		local neck = chain(body, W, {
			{ 0, 10.8, 4.9, 1.6, 1.8 },
			{ 0, 9.6, 4.5, 2.0, 2.2 },
			{ 0, 8.4, 3.8, 2.4, 2.8 },
		}, { color = BLACK, top = SHEEN, belly = BELLY, dorsal = { 0, 0.6, -1 } })
		local collarBlock = neck[2]
		local axes, size = collarBlock[2], collarBlock[3]
		-- Rings stacked down the neck, each wider than the last, so the collar flares over the shoulders.
		for r, color in { GOLD, LAPIS, TURQUOISE, GOLD, LAPIS, GOLD } do
			local grow = 0.2 + r * 0.17
			body:part(
				on(collarBlock, 0, -r * 0.04, size[3] * (-0.45 + r * 0.17)),
				{ size[1] + grow, size[2] + grow, 0.3 },
				axes,
				color
			)
		end
		-- Beads of turquoise and gold hanging in a fringe from the collar's lowest ring.
		local edge = size[2] / 2 + (0.2 + 6 * 0.17) / 2
		for k = 0, 13 do
			local a = (k / 13 - 0.5) * math.pi * 0.9
			local at = on(
				collarBlock,
				math.sin(a) * (size[1] / 2 + 0.6),
				-math.cos(a) * edge,
				size[3] * (-0.45 + 6 * 0.17) + 0.1
			)
			body:part(vadd(at, vscale(axes[3], 0.25)), { 0.3, 0.3, 0.5 }, axes, if k % 2 == 0 then TURQUOISE else GOLD)
		end
		Common.ankh(body, { 0, 7.0, 3.78 }, { 0, 1, 0 }, { 0, 0, 1 }, 1.6, GOLD_GLOW)

		-- The head: a long muzzle, glowing gold eyes lined in gold, tall ears cuffed in gold, and the golden cobra.
		local head = pet:limb("Head", { 0, 11.0, 5.0 })
		local H = frame({ 0, 11.5, 5.5 }, 0, -0.2, nil, nil, 0.55)
		block(head, H, { 0, 0.2, 0 }, { 3.2, 3.0, 3.2 }, BLACK)
		block(head, H, { 0, 1.8, -0.1 }, { 2.4, 0.4, 2.8 }, SHEEN)
		block(head, H, { 0, -0.3, 2.9 }, { 2.0, 1.8, 3.0 }, BLACK)
		block(head, H, { 0, -0.5, 5.2 }, { 1.4, 1.4, 2.0 }, BLACK)
		block(head, H, { 0, 0.5, 3.6 }, { 1.4, 0.3, 4.2 }, SHEEN, nil, 0, -0.08)
		block(head, H, { 0, -0.2, 6.3 }, { 1.0, 0.8, 0.3 }, CLAW)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.65 * s, 0.55, 1.1 }, -0.25 * s, 0, 0, H), s, CLAW, EYE, 1.1, 0.42)
			seg(head, H, { 1.7 * s, 0.4, 0.3 }, { 1.65 * s, 0.25, -1.4 }, 0.22, 0.2, GOLD, nil, { s, 0, 0 })
			-- Tall ears, lapis inside, cuffed in gold.
			local root, tip = place(H, { 1.0 * s, 1.5, -0.7 }), place(H, { 1.5 * s, 6.4, -1.5 })
			Kit.taper(head, root, tip, 1.2, 0.35, { 0, 0, 1 }, BLACK)
			Kit.taper(head, vadd(root, { 0, 0.3, 0.12 }), vlerp(root, tip, 0.8), 0.6, 0.45, { 0, 0, 1 }, LAPIS)
			band(head, root, tip, 0.3, 1.0, 0.36, GOLD, { 0, 0, 1 }, Common.SOLID)
			band(head, root, tip, 0.45, 0.85, 0.32, GOLD, { 0, 0, 1 }, Common.SOLID)
		end
		seg(head, H, { 0, 1.9, 0.9 }, { 0, 3.0, 1.2 }, 0.4, 0.4, GOLD)
		block(head, H, { 0, 2.8, 1.25 }, { 0.8, 0.8, 0.2 }, GOLD)
		for _, s in { 1, -1 } do
			block(head, H, { 0.12 * s, 3.05, 1.4 }, { 0.12, 0.12, 0.1 }, RED, NEON)
		end

		-- Long slender legs, cuffed in gold above the paw.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.1, 6.6, 3.2 }, function(leg)
			block(leg, W, { 1.2, 6.6, 3.2 }, { 1.2, 2.2, 1.8 }, BLACK, nil, 0, 0, 0.06)
			seg(leg, W, { 1.2, 6.2, 3.3 }, { 1.2, 3.6, 3.5 }, 1.0, 1.1, BLACK, nil, { 0, 0, 1 }, 0.3)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 1.2, 3.6, 3.5 }, function(shin)
			seg(shin, W, { 1.2, 3.7, 3.5 }, { 1.2, 0.7, 3.6 }, 0.75, 0.8, BLACK, nil, { 0, 0, 1 }, 0.3)
			band(shin, { 1.2, 3.7, 3.5 }, { 1.2, 0.7, 3.6 }, 0.62, 0.75, 0.8, GOLD, { 0, 0, 1 }, Common.SOLID)
			band(shin, { 1.2, 3.7, 3.5 }, { 1.2, 0.7, 3.6 }, 0.72, 0.75, 0.8, LAPIS, { 0, 0, 1 }, Common.SOLID)
			block(shin, W, { 1.2, 0.35, 3.9 }, { 0.9, 0.7, 1.3 }, BLACK)
			toes(shin, { 1.2, 0, 4.4 }, 3, 0.28, 0.3, 0.3, BLACK, GOLD)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 1.1, 6.8, -3.2 }, function(leg)
			local thigh = frame({ 1.25, 6.0, -3.2 }, 0, 0.25, 0.05)
			block(leg, thigh, { 0, 0, 0 }, { 1.3, 3.0, 2.2 }, BLACK)
			block(leg, thigh, { 0.1, 1.0, 0 }, { 1.2, 0.8, 2.3 }, SHEEN)
			seg(leg, W, { 1.25, 5.0, -3.0 }, { 1.2, 3.2, -3.8 }, 0.95, 1.0, BLACK, nil, { 0, 0, 1 }, 0.3)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 1.2, 3.2, -3.8 }, function(shin)
			seg(shin, W, { 1.2, 3.3, -3.8 }, { 1.2, 0.7, -3.4 }, 0.75, 0.8, BLACK, nil, { 0, 0, 1 }, 0.3)
			band(shin, { 1.2, 3.3, -3.8 }, { 1.2, 0.7, -3.4 }, 0.6, 0.75, 0.8, GOLD, { 0, 0, 1 }, Common.SOLID)
			band(shin, { 1.2, 3.3, -3.8 }, { 1.2, 0.7, -3.4 }, 0.7, 0.75, 0.8, LAPIS, { 0, 0, 1 }, Common.SOLID)
			block(shin, W, { 1.2, 0.35, -3.0 }, { 0.9, 0.7, 1.3 }, BLACK)
			toes(shin, { 1.2, 0, -2.5 }, 3, 0.28, 0.3, 0.3, BLACK, GOLD)
		end, "BackLeftLeg")

		-- A long tail, ringed with gold near its tip.
		local tail = pet:limb("Tail", { 0, 7.8, -3.6 })
		local tailLinks = {
			{ 0, 7.8, -3.6, 1.0, 1.0 },
			{ 0, 6.6, -6.0, 0.9, 0.9 },
			{ 0, 5.4, -7.0, 0.8, 0.8 },
			{ 0, 4.0, -7.4, 0.7, 0.7 },
		}
		chain(tail, W, tailLinks, { color = BLACK, top = SHEEN })
		band(tail, { 0, 5.4, -7.0 }, { 0, 4.0, -7.4 }, 0.3, 0.8, 0.8, GOLD, nil, Common.SOLID)
		band(tail, { 0, 5.4, -7.0 }, { 0, 4.0, -7.4 }, 0.5, 0.75, 0.75, LAPIS, nil, Common.SOLID)

		pet:light(GOLD_GLOW, 1.8, 18)
		pet:particles("Sparkles", rgb(255, 220, 110), 12)
		pet:aura(rgb(255, 190, 60), rgb(255, 240, 170))
		pet:seat(0, 9.2, -0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Horned Lizard (Uncommon): the owner found the meerkat too small for the game, so it was replaced by a different,
-- bigger desert animal (decided 23 Nov 2026), which hatches from the Sandy egg in its place and swapped rarities with
-- the Fennec Fox. It is drawn in the new style and has no older look. Low and broad enough to ride: a wide, flat body
-- in sandy tan with a cream belly, pairs of dark blotches edged in cream down its back between rows of little spiky
-- scales, a rust-orange stripe and a fringe of pale spikes down each flank, a broad head with a crown of horns, spiny
-- brows over bright amber eyes, splayed, clawed legs and a short, banded tail.

Desert.HornedLizard = {
	name = "Horned Lizard",
	trueWedges = true,
	skeleton = "LowSlung",
	gait = "Crawl",
	scale = 1,
	draw = function(pet)
		local SAND = rgb(214, 170, 112)
		local SAND_TOP = rgb(230, 192, 136)
		local CREAM = rgb(244, 228, 190)
		local BLOTCH = rgb(112, 74, 46)
		local RUST = rgb(204, 112, 60)
		local HORN = rgb(244, 232, 206)
		local HORN_BASE = rgb(186, 140, 92)
		local DARK = rgb(40, 30, 24)
		local AMBER = rgb(255, 176, 50)

		-- A wide, flat body, a fringe of pale spikes down each side.
		local body = pet:limb("Body", { 0, 2.0, 0 })
		local trunk = chain(body, W, {
			{ 0, 2.1, 3.4, 4.4, 2.2 },
			{ 0, 2.4, 1.0, 6.6, 2.8 },
			{ 0, 2.3, -1.6, 6.4, 2.6 },
			{ 0, 1.9, -3.6, 4.4, 2.0 },
		}, { color = SAND, top = SAND_TOP, belly = CREAM, spikes = HORN, spikeSize = 0.4 })
		for i, b in trunk do
			local w, h, len = b[3][1], b[3][2], b[3][3]
			for _, s in { 1, -1 } do
				-- Dark blotches edged in cream, in pairs down the back.
				block(body, W, on(b, s * w * 0.24, h * 0.58, -len * 0.05), { w * 0.2, 0.16, len * 0.38 }, BLOTCH)
				block(body, W, on(b, s * w * 0.24, h * 0.58, len * 0.2), { w * 0.2, 0.14, 0.22 }, CREAM)
				-- A rust-orange stripe down each flank.
				block(body, W, on(b, s * w * 0.5, h * 0.12, 0), { 0.14, h * 0.22, len * 0.9 }, RUST)
				-- Little spiky scales across the back.
				for _, dx in { 0.4, 0.08 } do
					local base = on(b, s * w * dx, h * 0.46, len * 0.1 * (i % 2))
					spike(body, W, base, vadd(base, { 0, 0.65, -0.14 }), 0.36, 0.32, { 0, 0, 1 }, HORN)
				end
			end
		end

		-- A broad head with a crown of horns.
		local head = pet:limb("Head", { 0, 2.3, 3.6 })
		block(head, W, { 0, 2.4, 4.8 }, { 3.6, 1.7, 2.4 }, SAND)
		block(head, W, { 0, 3.3, 4.6 }, { 3.0, 0.2, 2.0 }, SAND_TOP)
		block(head, W, { 0, 2.15, 6.4 }, { 2.4, 1.2, 1.0 }, SAND)
		block(head, W, { 0, 2.55, 6.3 }, { 1.8, 0.5, 0.9 }, SAND_TOP)
		block(head, W, { 0, 1.65, 6.0 }, { 2.6, 0.5, 1.8 }, CREAM)
		block(head, W, { 0, 1.93, 6.0 }, { 2.45, 0.1, 1.85 }, DARK)
		for _, s in { 1, -1 } do
			block(head, W, { 0.45 * s, 2.4, 6.92 }, { 0.2, 0.14, 0.1 }, DARK)
			-- Bright amber eyes under spiny brows.
			Common.eye(head, frame({ 1.75 * s, 2.75, 5.1 }, 0, 0, 0, nil, 0.34), s, DARK, AMBER, DARK)
			block(head, W, { 1.55 * s, 3.3, 5.1 }, { 0.8, 0.32, 1.1 }, SAND_TOP, nil, 0, 0, 0.25 * s)
			spike(head, W, { 1.6 * s, 3.4, 5.0 }, { 1.9 * s, 3.9, 4.6 }, 0.3, 0.28, { s, 0, 0 }, HORN)
			-- The crown: two great horns at the back, and smaller ones round the back of the head and the jaw.
			seg(head, W, { 0.55 * s, 2.9, 3.9 }, { 0.62 * s, 3.5, 3.3 }, 0.62, 0.62, HORN_BASE, nil, { 0, 1, 0 }, 0.2)
			spike(head, W, { 0.62 * s, 3.4, 3.4 }, { 0.8 * s, 4.5, 2.3 }, 0.56, 0.5, { 1, 0, 0 }, HORN)
			spike(head, W, { 1.2 * s, 3.0, 3.8 }, { 1.65 * s, 3.8, 2.6 }, 0.48, 0.44, { 1, 0, 0 }, HORN)
			spike(head, W, { 1.65 * s, 2.7, 4.0 }, { 2.45 * s, 3.1, 3.0 }, 0.44, 0.4, { 0, 1, 0 }, HORN)
			spike(head, W, { 1.75 * s, 2.2, 4.4 }, { 2.6 * s, 2.25, 3.6 }, 0.4, 0.36, { 0, 1, 0 }, HORN)
			spike(head, W, { 1.6 * s, 1.75, 5.0 }, { 2.15 * s, 1.6, 4.3 }, 0.32, 0.3, { 0, 1, 0 }, HORN)
		end

		-- Splayed, clawed legs.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 2.4, 2.0, 2.4 }, function(leg)
			seg(leg, W, { 2.4, 2.0, 2.4 }, { 3.6, 1.4, 2.8 }, 1.0, 1.0, SAND, nil, nil, 0.4)
			seg(leg, W, { 3.6, 1.4, 2.8 }, { 3.7, 0.45, 3.0 }, 0.9, 0.9, SAND, nil, { 0, 0, 1 }, 0.4)
			block(leg, W, { 3.7, 0.25, 3.1 }, { 1.1, 0.5, 1.1 }, SAND_TOP)
			toes(leg, { 3.75, 0, 3.4 }, 4, 0.3, 0.55, 0.3, SAND, DARK)
		end)
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 2.3, 1.9, -2.6 }, function(leg)
			seg(leg, W, { 2.3, 1.9, -2.6 }, { 3.5, 1.3, -2.9 }, 1.1, 1.1, SAND, nil, nil, 0.4)
			seg(leg, W, { 3.5, 1.3, -2.9 }, { 3.6, 0.45, -2.7 }, 0.95, 0.95, SAND, nil, { 0, 0, 1 }, 0.4)
			block(leg, W, { 3.6, 0.25, -2.6 }, { 1.15, 0.5, 1.15 }, SAND_TOP)
			toes(leg, { 3.65, 0, -2.3 }, 4, 0.3, 0.55, 0.3, SAND, DARK)
		end)

		-- A short tail, broad at its root and banded.
		local tail = pet:limb("Tail", { 0, 1.8, -4.2 })
		chain(tail, W, {
			{ 0, 1.85, -4.0, 2.6, 1.5 },
			{ 0, 1.45, -5.6, 1.5, 1.0 },
			{ 0, 1.0, -6.9, 0.7, 0.6 },
		}, { color = SAND, top = SAND_TOP, belly = CREAM, stripe = BLOTCH, stripes = 2, glow = Common.SOLID })
		pet:seat(0, 4.0, -0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Armadillo, new look: a domed shell of sandy plates banded in dark rings, a glowing turquoise gem set in the plate
-- on its brow, a long snout, tall ears, small bright eyes, clawed feet, and an armoured, ringed tail.

Desert.ArmadilloNew = {
	name = "Armadillo (new look)",
	newLookOf = "Armadillo",
	trueWedges = true,
	skeleton = "LowSlung",
	scale = 1,
	draw = function(pet)
		local SHELL = rgb(176, 140, 104)
		local SHELL_TOP = rgb(204, 170, 130)
		local BAND = rgb(110, 82, 60)
		local SKIN = rgb(226, 186, 160)
		local DARK = rgb(40, 30, 26)
		local GLOW = rgb(70, 255, 230)

		local body = pet:limb("Body", { 0, 2.2, 0 })
		chain(body, W, {
			{ 0, 2.0, 3.0, 2.6, 2.0 },
			{ 0, 2.6, 1.6, 3.4, 2.8 },
			{ 0, 2.8, -0.2, 3.6, 3.0 },
			{ 0, 2.6, -2.0, 3.4, 2.8 },
			{ 0, 2.1, -3.4, 2.6, 2.0 },
		}, { color = SHELL, top = SHELL_TOP, belly = SKIN, stripe = BAND, stripes = 2, glow = Common.SOLID })
		local head = pet:limb("Head", { 0, 1.8, 3.4 })
		block(head, W, { 0, 1.8, 3.9 }, { 1.4, 1.2, 1.4 }, SKIN)
		block(head, W, { 0, 2.45, 3.9 }, { 1.4, 0.3, 1.4 }, SHELL)
		block(head, W, { 0, 2.62, 4.1 }, { 0.4, 0.1, 0.4 }, GLOW, NEON, 0.785)
		block(head, W, { 0, 1.5, 5.0 }, { 0.6, 0.6, 1.4 }, SKIN)
		block(head, W, { 0, 1.55, 5.72 }, { 0.3, 0.26, 0.1 }, DARK)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.7 * s, 2.0, 4.2 }, -0.4 * s, 0, 0, nil, 0.28), s, DARK, DARK, DARK)
			spike(head, W, { 0.5 * s, 2.3, 3.5 }, { 0.75 * s, 3.4, 3.3 }, 0.6, 0.2, { 0, 0, 1 }, SKIN)
		end
		local function foot(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.6, 0.4, 0.8 }, SKIN)
				Common.toes(limb, vadd(at, { 0, -0.2, 0.3 }), 3, 0.18, 0.25, 0.18, SKIN, DARK)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 1.2, 1.4, 2.2 },
			{ 1.3, 0.8, 2.3 },
			{ 1.3, 0.3, 2.4 },
			0.6,
			0.5,
			SKIN,
			foot({ 1.3, 0.2, 2.5 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 1.2, 1.4, -2.2 },
			{ 1.3, 0.8, -2.3 },
			{ 1.3, 0.3, -2.4 },
			0.7,
			0.55,
			SKIN,
			foot({ 1.3, 0.2, -2.3 })
		)
		local tail = pet:limb("Tail", { 0, 1.8, -3.6 })
		chain(tail, W, { { 0, 1.8, -3.6, 1.0, 1.0 }, { 0, 1.2, -5.2, 0.7, 0.7 }, { 0, 0.6, -6.2, 0.4, 0.4 } }, {
			color = SHELL,
			top = SHELL_TOP,
			stripe = BAND,
			stripes = 2,
			glow = Common.SOLID,
		})
		pet:seat(0, 4.4, -0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Fennec Fox, new look: a tiny sand-coloured fox with enormous ears, pink inside, big dark eyes with a glint, a
-- black nose, a collar of gold with a glowing turquoise gem, and a bushy tail tipped in black.

Desert.FennecFoxNew = {
	name = "Fennec Fox (new look)",
	newLookOf = "FennecFox",
	trueWedges = true,
	skeleton = "Quadruped",
	scale = 1,
	draw = function(pet)
		local SAND = rgb(238, 208, 158)
		local TOP = rgb(246, 222, 180)
		local WHITE = rgb(252, 246, 236)
		local PINK = rgb(250, 190, 190)
		local DARK = rgb(36, 28, 26)
		local GOLD = rgb(255, 194, 56)
		local GLOW = rgb(70, 255, 230)

		local body = pet:limb("Body", { 0, 1.9, 0 })
		chain(body, W, { { 0, 2.0, 1.2, 1.2, 1.4 }, { 0, 1.9, -0.2, 1.4, 1.5 }, { 0, 1.9, -1.4, 1.3, 1.4 } }, {
			color = SAND,
			top = TOP,
			belly = WHITE,
		})
		local head = pet:limb("Head", { 0, 2.5, 1.5 })
		block(head, W, { 0, 2.8, 1.9 }, { 1.4, 1.2, 1.2 }, SAND)
		block(head, W, { 0, 2.55, 2.75 }, { 0.6, 0.55, 0.8 }, WHITE)
		block(head, W, { 0, 2.7, 3.18 }, { 0.26, 0.2, 0.1 }, DARK)
		block(head, W, { 0, 2.1, 1.75 }, { 1.2, 0.26, 1.0 }, GOLD)
		block(head, W, { 0, 2.1, 2.3 }, { 0.3, 0.3, 0.1 }, GLOW, NEON, 0, 0, math.pi / 4)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.66 * s, 2.95, 2.25 }, -0.4 * s, 0, 0, nil, 0.34), s, DARK, DARK, DARK)
			local ear = frame({ 0.75 * s, 4.1, 1.7 }, 0, -0.1, -0.35 * s)
			Kit.taper(head, place(ear, { 0, -1.2, 0 }), place(ear, { 0, 1.4, 0 }), 1.5, 0.25, { 0, 0, 1 }, SAND)
			Kit.taper(head, place(ear, { 0, -0.9, 0.1 }), place(ear, { 0, 1.0, 0.1 }), 0.9, 0.3, { 0, 0, 1 }, PINK)
		end
		local function paw(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.4, 0.3, 0.55 }, WHITE)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 0.45, 1.6, 1.1 },
			{ 0.5, 0.9, 1.2 },
			{ 0.5, 0.25, 1.3 },
			0.42,
			0.36,
			SAND,
			paw({ 0.5, 0.15, 1.42 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 0.5, 1.7, -1.2 },
			{ 0.55, 0.9, -1.45 },
			{ 0.55, 0.25, -1.2 },
			0.52,
			0.36,
			SAND,
			paw({ 0.55, 0.15, -1.05 })
		)
		local tail = pet:limb("Tail", { 0, 2.0, -1.8 })
		local blocks = chain(tail, W, {
			{ 0, 2.0, -1.8, 0.7, 0.7 },
			{ 0, 1.9, -2.8, 1.0, 1.0 },
			{ 0, 1.6, -3.6, 0.8, 0.8 },
		}, { color = SAND, top = TOP })
		Common.mane(tail, blocks, 2, 0.6, 0.35, { SAND, TOP }, 2)
		Common.tuft(tail, { 0, 1.6, -3.6 }, { 0, -0.3, -1 }, { 1, 0, 0 }, 2, 0.24, 0.7, 0.4, { 0, 1, 0 }, { DARK }, 3)
		pet:seat(0, 2.9, -0.3)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Camel, new look: a tall camel with two humps and a long curving neck, a saddle blanket of lapis edged in gold
-- slung between its humps with red and gold tassels, a bridle of gold set with turquoise, long-lashed eyes, and broad
-- padded feet.

Desert.CamelNew = {
	name = "Camel (new look)",
	newLookOf = "Camel",
	trueWedges = true,
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local TAN = rgb(198, 160, 108)
		local TOP = rgb(216, 182, 130)
		local BELLY = rgb(176, 140, 94)
		local LAPIS = rgb(40, 70, 172)
		local GOLD = rgb(255, 194, 56)
		local RED = rgb(200, 50, 50)
		local TURQUOISE = rgb(50, 200, 190)
		local DARK = rgb(40, 30, 24)

		local body = pet:limb("Body", { 0, 6.6, 0 })
		chain(body, W, {
			{ 0, 6.6, 2.8, 3.0, 3.2 },
			{ 0, 6.8, 0.4, 3.4, 3.6 },
			{ 0, 6.6, -2.4, 3.2, 3.4 },
			{ 0, 6.4, -4.0, 2.6, 2.8 },
		}, { color = TAN, top = TOP, belly = BELLY })
		for _, z in { 1.8, -2.4 } do
			Kit.egg(body, { 0, 8.6, z }, { 2.6, 2.4, 2.4 }, nil, TAN)
			Kit.egg(body, { 0, 9.3, z }, { 1.8, 1.2, 1.6 }, nil, TOP)
		end
		-- The saddle blanket between the humps, tassels hanging from its corners.
		block(body, W, { 0, 8.5, -0.3 }, { 3.8, 0.3, 2.4 }, LAPIS)
		block(body, W, { 0, 8.45, -0.3 }, { 4.0, 0.24, 2.6 }, GOLD)
		for _, s in { 1, -1 } do
			block(body, W, { 1.85 * s, 7.6, -0.3 }, { 0.2, 1.8, 2.4 }, LAPIS)
			block(body, W, { 1.88 * s, 6.7, -0.3 }, { 0.2, 0.2, 2.6 }, GOLD)
			for t = -1, 1 do
				Common.tuft(
					body,
					{ 1.88 * s, 6.85, -0.3 + t * 0.9 },
					{ 0, -1, 0 },
					{ 0, 0, 1 },
					1,
					0,
					0.8,
					0.3,
					{ 1, 0, 0 },
					{ if t == 0 then GOLD else RED },
					t + s
				)
			end
		end
		-- The long neck, curving up to the head.
		chain(body, W, {
			{ 0, 9.6, 6.0, 1.1, 1.2 },
			{ 0, 9.0, 5.7, 1.3, 1.4 },
			{ 0, 7.8, 5.2, 1.6, 1.7 },
			{ 0, 6.8, 4.0, 2.0, 2.2 },
		}, { color = TAN, top = TOP, belly = BELLY, dorsal = { 0, 0.4, -1 } })
		local head = pet:limb("Head", { 0, 9.6, 6.0 })
		block(head, W, { 0, 10.1, 6.6 }, { 1.2, 1.1, 1.6 }, TAN)
		block(head, W, { 0, 9.8, 7.7 }, { 0.9, 0.9, 1.2 }, TAN)
		block(head, W, { 0, 9.45, 7.9 }, { 0.8, 0.3, 1.0 }, BELLY)
		block(head, W, { 0, 9.9, 7.4 }, { 1.0, 0.16, 0.16 }, GOLD)
		block(head, W, { 0, 10.0, 7.3 }, { 0.2, 0.2, 0.1 }, TURQUOISE, NEON)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.6 * s, 10.3, 6.9 }, -0.3 * s, 0, 0, nil, 0.3), s, DARK, DARK, DARK)
			block(head, W, { 0.62 * s, 10.58, 6.95 }, { 0.1, 0.06, 0.5 }, DARK)
			block(head, W, { 0.5 * s, 10.75, 6.2 }, { 0.2, 0.4, 0.3 }, TAN)
			seg(head, W, { 0.5 * s, 9.9, 7.4 }, { 0.62 * s, 10.1, 6.4 }, 0.12, 0.12, GOLD)
		end
		local function pad(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 1.0, 0.4, 1.2 }, BELLY)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 1.1, 5.4, 2.8 },
			{ 1.2, 2.8, 3.0 },
			{ 1.2, 0.4, 3.0 },
			0.9,
			0.7,
			TAN,
			pad({ 1.2, 0.2, 3.1 }),
			"FrontLeftShin"
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 1.1, 5.4, -3.4 },
			{ 1.2, 2.8, -3.0 },
			{ 1.2, 0.4, -3.2 },
			1.0,
			0.7,
			TAN,
			pad({ 1.2, 0.2, -3.1 }),
			"BackLeftShin"
		)
		local tail = pet:limb("Tail", { 0, 6.8, -4.4 })
		seg(tail, W, { 0, 6.8, -4.4 }, { 0, 4.8, -5.0 }, 0.3, 0.3, TAN, nil, nil, 0.2)
		Common.tuft(tail, { 0, 4.8, -5.0 }, { 0, -1, -0.2 }, { 1, 0, 0 }, 2, 0.2, 0.8, 0.3, { 0, 0, 1 }, { DARK }, 2)
		pet:seat(0, 8.9, -0.3)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Giant Scorpion, new look: a menacing desert scorpion in plates of amber and dark bronze, glowing turquoise light in
-- its seams and eyes, great serrated pincers held forward, eight legs, and a segmented tail curling high over its
-- back to a bulbous sting glowing turquoise.

Desert.GiantScorpionNew = {
	name = "Giant Scorpion (new look)",
	newLookOf = "GiantScorpion",
	trueWedges = true,
	skeleton = "ManyLegged",
	scale = 1,
	draw = function(pet)
		local AMBER = rgb(196, 138, 60)
		local AMBER_TOP = rgb(222, 168, 86)
		local BRONZE = rgb(110, 70, 36)
		local DARK = rgb(44, 28, 18)
		local GLOW = rgb(70, 255, 230)
		local style = { color = AMBER, top = AMBER_TOP, belly = BRONZE, stripe = BRONZE, glow = Common.SOLID }

		local body = pet:limb("Body", { 0, 2.6, 0 })
		local plates = chain(body, W, {
			{ 0, 2.8, 3.2, 3.2, 1.4 },
			{ 0, 2.9, 0.8, 3.8, 1.6 },
			{ 0, 2.9, -1.6, 3.8, 1.6 },
			{ 0, 2.8, -3.8, 3.2, 1.4 },
		}, style)
		for _, b in plates do
			for _, s in { 1, -1 } do
				body:part(on(b, s * (b[3][1] * 0.5 + 0.02), 0.1, 0), { 0.1, 0.3, b[3][3] * 0.7 }, b[2], GLOW, NEON)
			end
		end
		-- A fourth pair of legs, behind the others.
		for _, s in { 1, -1 } do
			Common.insectLeg(
				body,
				{ { 1.4 * s, 2.4, -3.4 }, { 4.0 * s, 3.6, -5.2 }, { 5.0 * s, 0.2, -6.4 } },
				0.5,
				AMBER,
				BRONZE,
				DARK
			)
		end
		-- The head end: eyes glowing, and the great pincers.
		local head = pet:limb("Head", { 0, 2.8, 3.4 })
		block(head, W, { 0, 2.8, 4.4 }, { 2.4, 1.2, 1.6 }, AMBER)
		for _, s in { 1, -1 } do
			block(head, W, { 0.4 * s, 3.45, 4.4 }, { 0.3, 0.14, 0.3 }, GLOW, NEON)
			local arm = { { 1.0 * s, 2.7, 4.6 }, { 3.2 * s, 3.2, 6.0 }, { 3.6 * s, 3.2, 8.2 } }
			seg(head, W, arm[1], arm[2], 0.8, 0.7, AMBER, nil, nil, 0.3)
			seg(head, W, arm[2], arm[3], 0.9, 0.8, AMBER, nil, nil, 0.3)
			block(head, W, arm[3], { 1.6, 1.2, 1.8 }, AMBER_TOP)
			local fixed = { arm[3], vadd(arm[3], { 0.3 * s, 0.1, 2.6 }) }
			local moving = { vadd(arm[3], { -0.5 * s, 0, 0.4 }), vadd(arm[3], { -0.8 * s, 0.1, 2.4 }) }
			Kit.taper(head, fixed[1], fixed[2], 0.8, 0.6, { 0, 1, 0 }, BRONZE)
			Kit.taper(head, moving[1], moving[2], 0.6, 0.5, { 0, 1, 0 }, BRONZE)
			for t = 0.3, 0.8, 0.25 do
				local p = vlerp(fixed[1], fixed[2], t)
				spike(head, W, p, vadd(p, { -0.4 * s, 0, 0.1 }), 0.2, 0.2, { 0, 1, 0 }, DARK)
			end
		end
		local function leg(name: string, points: { Vec })
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), points[1], function(limb)
				Common.insectLeg(limb, points, 0.55, AMBER, BRONZE, DARK)
			end)
		end
		leg("FrontLeftLeg", { { 1.4, 2.4, 2.4 }, { 4.2, 3.8, 3.4 }, { 5.2, 0.2, 4.2 } })
		leg("MiddleLeftLeg", { { 1.6, 2.4, 0.8 }, { 4.6, 3.8, 0.8 }, { 5.8, 0.2, 0.8 } })
		leg("BackLeftLeg", { { 1.6, 2.4, -1.2 }, { 4.4, 3.8, -2.2 }, { 5.6, 0.2, -3.0 } })
		-- The tail, curling high over its back to the sting.
		local tail = pet:limb("Tail", { 0, 2.8, -4.2 })
		chain(tail, W, {
			{ 0, 2.8, -4.2, 1.8, 1.4 },
			{ 0, 3.6, -5.6, 1.6, 1.4 },
			{ 0, 5.2, -6.6, 1.5, 1.3 },
			{ 0, 7.0, -6.6, 1.4, 1.2 },
			{ 0, 8.4, -5.6, 1.3, 1.1 },
			{ 0, 8.9, -4.0, 1.2, 1.0 },
		}, style)
		Kit.egg(tail, { 0, 8.7, -3.2 }, { 1.4, 1.2, 1.6 }, nil, AMBER_TOP)
		Kit.egg(tail, { 0, 8.6, -3.0 }, { 0.8, 0.7, 1.0 }, nil, GLOW, NEON)
		Kit.taper(tail, { 0, 8.4, -2.6 }, { 0, 7.4, -1.6 }, 0.5, 0.45, { 1, 0, 0 }, GLOW, NEON)
		pet:seat(0, 4.0, -1.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Golden Scarab, new look: a great sacred beetle of gold, its shell inlaid with bands of lapis and turquoise light
-- shining in its seams, a serrated golden head with glowing eyes, wings of gold, lapis and turquoise feathers spread
-- wide from its sides, and a blazing sun disc held up over its head in a ring of gold.

Desert.GoldenScarabNew = {
	name = "Golden Scarab (new look)",
	newLookOf = "GoldenScarab",
	trueWedges = true,
	skeleton = "ManyLegged",
	scale = 1,
	draw = function(pet)
		local GOLD = rgb(255, 196, 60)
		local GOLD_TOP = rgb(255, 222, 120)
		local GOLD_DARK = rgb(196, 134, 30)
		local LAPIS = rgb(36, 64, 168)
		local TURQUOISE = rgb(44, 190, 180)
		local GLOW = rgb(70, 255, 230)
		local SUN = rgb(255, 150, 40)
		local SUN_CORE = rgb(255, 230, 140)

		local body = pet:limb("Body", { 0, 4.2, 0 })
		block(body, W, { 0, 4.4, 2.6 }, { 4.6, 2.6, 3.0 }, GOLD)
		block(body, W, { 0, 5.75, 2.5 }, { 3.6, 0.3, 2.4 }, GOLD_TOP)
		block(body, W, { 0, 5.0, 4.12 }, { 2.4, 1.0, 0.2 }, LAPIS)
		-- The shell: plates of gold in bands of lapis, turquoise light in the seams.
		Segmented.boulder(body, W, { 0, 4.6, -2.2 }, { 4.4, 3.2, 4.8 }, 6, 14, {
			thick = 0.7,
			gap = 0.16,
			core = GLOW,
			seed = 5,
			pick = function(t: Tile): (Color?, string?)
				if t.row == 3 then
					return LAPIS, nil
				elseif t.normal[2] > 0.7 then
					return GOLD_TOP, nil
				elseif t.normal[2] < -0.4 then
					return GOLD_DARK, nil
				end
				return GOLD, nil
			end,
		})
		seg(body, W, { 0, 7.85, 0.6 }, { 0, 7.85, -5.4 }, 0.3, 0.3, GLOW, NEON, nil, 0.2)
		-- The wings, spread wide: a gold edge, rows of gold, lapis and turquoise feathers.
		for _, s in { 1, -1 } do
			local root, tip = { 3.4 * s, 6.0, 1.0 }, { 10.6 * s, 7.6, -2.2 }
			Common.branch(body, { root, vlerp(root, tip, 0.5), tip }, 0.7, GOLD, GOLD_TOP)
			for row, look in { { GOLD, 1.4 }, { LAPIS, 2.4 }, { TURQUOISE, 3.6 } } do
				for k = 0, 6 do
					local t = 0.08 + k / 6 * 0.9
					local base = vadd(vlerp(root, tip, t), { 0, -(row - 1) * 0.4, -(row - 1) * 0.5 })
					Kit.feather(body, base, { 0.1 * s, -0.25, -1 }, look[2] * (0.7 + 0.5 * t), 0.8, 0.26, { 0, 1, 0 }, {
						{ color = look[1], to = 0.85 },
						{
							color = if row == 3 then GLOW else look[1],
							material = if row == 3 then NEON else nil,
							to = 1,
						},
					})
				end
			end
		end
		-- The head: serrated gold, glowing eyes, and the sun disc held up over it.
		local head = pet:limb("Head", { 0, 4.4, 4.0 })
		block(head, W, { 0, 4.2, 4.9 }, { 3.0, 1.4, 1.8 }, GOLD)
		for k = -2, 2 do
			spike(head, W, { k * 0.6, 4.4, 5.6 }, { k * 0.7, 4.6, 6.6 }, 0.5, 0.3, { 0, 1, 0 }, GOLD_TOP)
		end
		for _, s in { 1, -1 } do
			block(head, W, { 1.45 * s, 4.5, 5.0 }, { 0.2, 0.5, 0.6 }, GLOW, NEON)
		end
		local sun = { 0, 11.6, 4.0 }
		Kit.egg(head, sun, { 4.0, 4.0, 1.6 }, nil, SUN, NEON)
		Kit.egg(head, vadd(sun, { 0, 0, 0.5 }), { 2.4, 2.4, 1.0 }, nil, SUN_CORE, NEON)
		for k = 0, 11 do
			local a0, a1 = k / 12 * math.pi * 2, (k + 1) / 12 * math.pi * 2
			seg(
				head,
				W,
				vadd(sun, { 2.4 * math.cos(a0), 2.4 * math.sin(a0), 0 }),
				vadd(sun, { 2.4 * math.cos(a1), 2.4 * math.sin(a1), 0 }),
				0.5,
				0.6,
				GOLD,
				nil,
				{ 0, 0, 1 },
				0.2
			)
			if k % 2 == 0 then
				Kit.taper(
					head,
					vadd(sun, { 2.6 * math.cos(a0), 2.6 * math.sin(a0), 0 }),
					vadd(sun, { 3.8 * math.cos(a0), 3.8 * math.sin(a0), 0 }),
					0.6,
					0.3,
					{ 0, 0, 1 },
					GOLD
				)
			end
		end
		seg(head, W, { 0, 4.9, 4.6 }, vadd(sun, { 0, -2.4, 0 }), 0.6, 0.6, GOLD_DARK)
		-- Legs of gold jointed in lapis, the front pair raised to hold up the sun.
		local function leg(name: string, points: { Vec })
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), points[1], function(limb)
				Common.insectLeg(limb, points, 0.7, GOLD, LAPIS, GOLD_DARK)
			end)
		end
		leg("FrontLeftLeg", { { 1.8, 4.0, 3.6 }, { 3.4, 6.4, 4.6 }, { 2.4, 9.4, 4.2 } })
		leg("MiddleLeftLeg", { { 2.2, 3.6, 0.6 }, { 5.0, 5.0, 0.8 }, { 6.2, 0.2, 1.2 } })
		leg("BackLeftLeg", { { 2.2, 3.6, -2.0 }, { 4.8, 5.0, -4.0 }, { 5.8, 0.2, -5.4 } })
		local tail = pet:limb("Tail", { 0, 4.0, -6.6 })
		block(tail, W, { 0, 3.6, -6.8 }, { 2.6, 1.4, 1.2 }, GOLD_DARK)

		pet:light(SUN, 3, 32)
		pet:particles("Sparkles", rgb(255, 220, 120), 18)
		pet:aura(rgb(255, 190, 60), rgb(70, 255, 230))
		pet:seat(0, 8.2, -2.0)
	end,
}

return Desert
