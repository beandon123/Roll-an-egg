--!strict
-- The Forest's pets: the Squirrel, Bunny, Hedgehog, Fox, Owl, Bear, Moss Stag and Toadstool King. See
-- PetModels/Designs for the style they are drawn in, and PetModels/Segmented and PetModels/Common for the drawing
-- tools. The Treant, the Forest's Mythic before the Toadstool King, hatches from the Golem Egg now and is drawn in
-- PetModels/Golems.

local Kit = require(script.Parent.Kit)
local Segmented = require(script.Parent.Segmented)
local Common = require(script.Parent.Common)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb

local rgb = Kit.rgb
local NEON = Kit.NEON
local vadd = Kit.vadd
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm
local vsub = Kit.vsub
local vcross = Kit.vcross

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place

local glare = Common.glare
local on = Common.on

local Forest: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Moss Stag: a tall, noble stag in warm brown segments with a cream belly, a shaggy mane of moss down its
-- neck and a beard of moss on its chest, a glowing vine winding along each flank with glowing leaves on it, calm
-- glowing green eyes, long ears, and great branching antlers hung with moss and tipped with glowing leaves.

Forest.MossStag = {
	name = "Moss Stag",
	skeleton = "Strider",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(118, 88, 58)
		local HIDE_TOP = rgb(146, 112, 74)
		local BELLY = rgb(226, 210, 172)
		local MOSS = rgb(76, 140, 52)
		local MOSS_DARK = rgb(50, 104, 38)
		local GLOW = rgb(130, 255, 110)
		local ANTLER = rgb(116, 90, 62)
		local ANTLER_LIGHT = rgb(150, 122, 88)
		local HOOF = rgb(42, 34, 30)
		local DARK = rgb(34, 26, 22)

		local body = pet:limb("Body", { 0, 8.6, 0 })
		local trunk = chain(body, W, {
			{ 0, 8.9, 4.6, 3.4, 3.8 },
			{ 0, 8.6, 2.0, 3.9, 4.3 },
			{ 0, 8.4, -1.0, 3.9, 4.1 },
			{ 0, 8.6, -3.8, 3.5, 3.8 },
			{ 0, 9.0, -5.4, 2.8, 3.0 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY })
		-- A glowing vine winding along each flank, glowing leaves sprouting from it.
		for i, b in trunk do
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				local wave = if i % 2 == 0 then 0.18 else -0.18
				local a = on(b, s * size[1] * 0.5, size[2] * wave, -size[3] * 0.5)
				local c = on(b, s * size[1] * 0.5, -size[2] * wave, size[3] * 0.5)
				seg(body, W, a, c, 0.3, 0.2, GLOW, NEON, vscale(axes[1], s), 0.3)
				if i > 1 and i < #trunk then
					local root = on(b, s * (size[1] * 0.5 + 0.05), 0, 0)
					Common.leaf(
						body,
						root,
						vadd(root, vadd(vscale(axes[2], size[2] * 0.3), vscale(axes[3], -size[3] * 0.3))),
						0.8,
						vscale(axes[1], s),
						MOSS,
						GLOW
					)
				end
			end
		end
		-- The neck, a shaggy mane of moss down it and a beard of moss under it.
		local neck = chain(body, W, {
			{ 0, 12.4, 6.6, 1.9, 2.1 },
			{ 0, 11.2, 5.9, 2.3, 2.5 },
			{ 0, 9.9, 5.0, 2.9, 3.2 },
			{ 0, 9.0, 4.2, 3.3, 3.6 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } })
		Common.mane(body, neck, 3, 0.7, 0.5, { MOSS, MOSS_DARK }, 3)
		Common.fringe(body, neck, 2, 0.6, 0.55, { MOSS, MOSS_DARK }, 4, function(i)
			return i >= 2
		end)
		for k = 0, 2 do
			Common.tuft(
				body,
				{ 0, 8.6 - k * 0.7, 5.9 - k * 0.2 },
				{ 0, -1, -0.15 },
				{ 1, 0, 0 },
				3,
				0.55,
				1.4,
				0.6,
				{ 0, 0, 1 },
				{ MOSS, MOSS_DARK },
				20 + k
			)
		end

		-- The head: a long face, calm glowing eyes, long ears, and great antlers hung with moss, their tines tipped
		-- with glowing leaves.
		local head = pet:limb("Head", { 0, 12.6, 6.8 })
		local H = frame({ 0, 13.1, 7.3 }, 0, -0.3, nil, nil, 0.62)
		block(head, H, { 0, 0.2, 0 }, { 3.2, 3.0, 3.4 }, HIDE)
		block(head, H, { 0, 1.8, -0.1 }, { 2.4, 0.4, 3.0 }, HIDE_TOP)
		block(head, H, { 0, -0.3, 3.2 }, { 2.4, 2.2, 3.4 }, HIDE)
		block(head, H, { 0, 0.9, 3.0 }, { 1.8, 0.35, 3.0 }, HIDE_TOP, nil, 0, -0.06)
		block(head, H, { 0, -0.4, 5.0 }, { 2.0, 1.8, 0.6 }, DARK)
		block(head, H, { 0, -1.45, 3.0 }, { 2.0, 0.4, 3.0 }, BELLY)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.65 * s, 0.6, 1.0 }, -0.3 * s, 0, 0, H), s, DARK, GLOW, 1.0, 0.45)
			-- Ears.
			spike(head, H, { 1.4 * s, 1.4, -0.8 }, { 3.6 * s, 2.0, -1.6 }, 1.2, 0.4, { 0, 1, 0 }, HIDE)
			spike(head, H, { 1.6 * s, 1.5, -0.8 }, { 3.2 * s, 1.95, -1.4 }, 0.6, 0.5, { 0, 1, 0 }, BELLY)
			-- The antlers: a main beam sweeping up, back and out, three tines forward off it, moss hanging from it.
			local base = place(H, { 0.9 * s, 1.6, -0.6 })
			local beam = {
				base,
				vadd(base, { 0.7 * s, 1.5, -0.4 }),
				vadd(base, { 1.6 * s, 3.0, -0.8 }),
				vadd(base, { 2.4 * s, 4.4, -0.6 }),
				vadd(base, { 2.8 * s, 5.8, 0.2 }),
			}
			Common.branch(head, beam, 0.6, ANTLER, ANTLER_LIGHT)
			local tines = {
				{ beam[2], vadd(beam[2], { 0.3 * s, 1.2, 1.2 }) },
				{ beam[3], vadd(beam[3], { 0.2 * s, 1.6, 1.4 }) },
				{ beam[4], vadd(beam[4], { 0.9 * s, 1.4, 0.8 }) },
			}
			for t, tine in tines do
				Common.branch(head, { tine[1], vlerp(tine[1], tine[2], 0.55), tine[2] }, 0.42, ANTLER, ANTLER_LIGHT)
				Common.leaf(head, tine[2], vadd(tine[2], { 0.2 * s, 0.9, 0.4 }), 0.6, { s, 0, 0 }, MOSS, GLOW)
				Common.tuft(
					head,
					vlerp(beam[t], beam[t + 1], 0.5),
					{ 0, -1, 0 },
					{ 0, 0, 1 },
					2,
					0.35,
					1.1,
					0.4,
					{ 1, 0, 0 },
					{ MOSS, MOSS_DARK },
					t * s
				)
			end
			Common.leaf(head, beam[5], vadd(beam[5], { 0.4 * s, 1.0, 0.5 }), 0.7, { s, 0, 0 }, MOSS, GLOW)
		end

		-- Long legs: a shoulder and upper leg to the knee, a slender shin to a dark hoof, moss at the fetlock.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.4, 7.6, 3.8 }, function(leg)
			block(leg, W, { 1.5, 7.6, 3.8 }, { 1.6, 2.6, 2.2 }, HIDE, nil, 0, 0, 0.08)
			seg(leg, W, { 1.5, 7.0, 3.9 }, { 1.5, 4.0, 4.2 }, 1.3, 1.4, HIDE, nil, { 0, 0, 1 }, 0.4)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 1.5, 4.0, 4.2 }, function(shin)
			seg(shin, W, { 1.5, 4.1, 4.2 }, { 1.5, 0.9, 4.3 }, 0.9, 1.0, HIDE, nil, { 0, 0, 1 }, 0.3)
			Common.tuft(
				shin,
				{ 1.5, 1.4, 4.2 },
				{ 0, -1, -0.4 },
				{ 1, 0, 0 },
				2,
				0.4,
				0.8,
				0.4,
				{ 0, 0, 1 },
				{ MOSS, MOSS_DARK },
				9
			)
			block(shin, W, { 1.5, 0.4, 4.45 }, { 1.0, 0.8, 1.2 }, HOOF)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 1.4, 7.8, -3.6 }, function(leg)
			local thigh = frame({ 1.6, 6.8, -3.6 }, 0, 0.25, 0.05)
			block(leg, thigh, { 0, 0, 0 }, { 1.8, 3.6, 2.8 }, HIDE)
			block(leg, thigh, { 0.15, 1.3, 0 }, { 1.6, 1.0, 2.9 }, HIDE_TOP)
			seg(leg, W, { 1.6, 5.6, -3.4 }, { 1.5, 3.6, -4.4 }, 1.2, 1.3, HIDE, nil, { 0, 0, 1 }, 0.4)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 1.5, 3.6, -4.4 }, function(shin)
			seg(shin, W, { 1.5, 3.7, -4.4 }, { 1.5, 0.9, -3.9 }, 0.9, 1.0, HIDE, nil, { 0, 0, 1 }, 0.3)
			Common.tuft(
				shin,
				{ 1.5, 1.4, -4.0 },
				{ 0, -1, -0.4 },
				{ 1, 0, 0 },
				2,
				0.4,
				0.8,
				0.4,
				{ 0, 0, 1 },
				{ MOSS, MOSS_DARK },
				13
			)
			block(shin, W, { 1.5, 0.4, -3.75 }, { 1.0, 0.8, 1.2 }, HOOF)
		end, "BackLeftLeg")

		-- A short tail, cream underneath.
		local tail = pet:limb("Tail", { 0, 9.6, -5.8 })
		Common.tuft(
			tail,
			{ 0, 9.8, -5.8 },
			{ 0, 0.3, -1 },
			{ 1, 0, 0 },
			3,
			0.35,
			1.2,
			0.6,
			{ 0, 1, 0 },
			{ HIDE, BELLY },
			5
		)

		pet:light(GLOW, 1.6, 18)
		pet:particles("Fireflies", rgb(190, 255, 120), 10)
		pet:aura(rgb(90, 220, 90), rgb(200, 255, 160))
		pet:seat(0, 11.0, -0.8)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Toadstool King: a huge, powerful toad (redrawn 28 Nov 2026: the owner wanted "a large brownish greenish toad
-- without all the warts and mushrooms", keeping a crown, to "make it look cool", and then for it to "closely resemble
-- the style of all current pets", so it is drawn in chunky blocks like them). Olive-brown, a darker brown back domed
-- over its shoulders with a few dark blotches and a row of knobs down each side of its spine, a cream throat and belly
-- plates, a broad flat head with a wide mouth turned up at the corners, fierce glowing golden eyes under heavy brows,
-- and softly glowing glands behind them. It wears a crown of golden toadstools set with glowing jewels round a glowing
-- toadstool, a gold collar with a glowing jewel on its chest and gold cuffs on its wrists; a small red toadstool grows
-- on each haunch. It took the Treant's place as the Forest's Mythic (decided 27 Nov 2026).

Forest.ToadstoolKing = {
	name = "Toadstool King",
	skeleton = "LowSlung",
	gait = "Hop",
	scale = 1,
	draw = function(pet)
		local SKIN = rgb(116, 112, 60)
		local SKIN_SIDE = rgb(138, 130, 74)
		local SKIN_BACK = rgb(86, 78, 42)
		local SKIN_DARK = rgb(70, 62, 34)
		local BLOTCH = rgb(82, 72, 40)
		local BELLY = rgb(228, 208, 152)
		local BELLY_DARK = rgb(198, 176, 122)
		local CAP = rgb(220, 50, 42)
		local SPOT = rgb(255, 248, 234)
		local STEM = rgb(242, 232, 206)
		local GILL = rgb(216, 192, 158)
		local GLOW = rgb(80, 240, 214)
		local GLOW_STEM = rgb(196, 255, 238)
		local GOLD = rgb(255, 196, 56)
		local GOLD_DEEP = rgb(222, 148, 30)
		local EYE = rgb(255, 204, 60)
		local DARK = rgb(42, 32, 26)
		local WHITE = rgb(255, 255, 255)
		local style = { color = SKIN, top = SKIN_BACK, belly = BELLY }

		-- A toadstool in blocks, growing from `base` along `up`: a stout stem `tall` long and a cap `wide` across (a
		-- broad block under a smaller one, pale gills under it), dotted with `spot` if given.
		local function toadstool(
			limb: Limb,
			base: Vec,
			up: Vec,
			tall: number,
			wide: number,
			cap: Color,
			material: string?,
			spot: Color?,
			stem: Color?
		)
			local u = vnorm(up)
			local a = Kit.squareTo(u)
			local axes = { a, u, vcross(a, u) }
			local glowing = material == NEON
			local top = vadd(base, vscale(u, tall))
			local function at(x: number, y: number, z: number): Vec
				return vadd(top, vadd(vscale(a, x), vadd(vscale(u, y), vscale(axes[3], z))))
			end
			seg(limb, W, base, top, wide * 0.36, wide * 0.36, stem or if glowing then GLOW_STEM else STEM, nil, a, 0.1)
			limb:part(
				at(0, 0, 0),
				{ wide * 0.82, wide * 0.1, wide * 0.82 },
				axes,
				stem or if glowing then GLOW_STEM else GILL
			)
			limb:part(at(0, wide * 0.15, 0), { wide, wide * 0.26, wide }, axes, cap, material)
			limb:part(at(0, wide * 0.36, 0), { wide * 0.62, wide * 0.2, wide * 0.62 }, axes, cap, material)
			if spot then
				local spotMaterial = if spot == GLOW then NEON else nil
				for _, p in { { 0.38, 0 }, { -0.38, 0.1 }, { 0.05, 0.38 }, { -0.08, -0.38 } } do
					limb:part(
						at(p[1] * wide, wide * 0.29, p[2] * wide),
						vscale({ 0.17, 0.05, 0.17 }, wide),
						axes,
						spot,
						spotMaterial
					)
				end
				limb:part(
					at(0.1 * wide, wide * 0.46, 0.08 * wide),
					vscale({ 0.2, 0.04, 0.2 }, wide),
					axes,
					spot,
					spotMaterial
				)
			end
		end

		-- The body: broad and squat, darker brown over its back, domed over its shoulders, cream belly plates under it.
		local body = pet:limb("Body", { 0, 5.2, -1.0 })
		local trunk = chain(body, W, {
			{ 0, 5.0, 4.6, 8.0, 5.6 },
			{ 0, 5.4, 2.0, 11.0, 7.4 },
			{ 0, 5.5, -1.5, 12.0, 7.8 },
			{ 0, 5.2, -4.8, 11.0, 7.0 },
			{ 0, 4.8, -7.0, 8.0, 5.4 },
		}, style)
		local dome = chain(body, W, {
			{ 0, 9.0, 3.0, 6.6, 1.6 },
			{ 0, 9.5, -1.5, 8.4, 1.9 },
			{ 0, 9.0, -5.6, 6.4, 1.4 },
		}, { color = SKIN_BACK, top = SKIN_DARK })
		-- Its flanks bulging out low on each side.
		for _, s in { 1, -1 } do
			block(body, W, { 5.4 * s, 3.9, -1.0 }, { 2.2, 3.8, 8.2 }, SKIN_SIDE)
			block(body, W, { 5.1 * s, 2.3, -1.0 }, { 2.4, 1.0, 7.6 }, BELLY_DARK)
		end
		-- A row of knobs down each side of its spine, and a few dark blotches.
		Common.scutes(body, trunk, SKIN_SIDE, function(i)
			return i >= 2
		end)
		for _, p in { { trunk[2], 2.6, 0.6, 0.4 }, { trunk[3], -2.9, -0.5, -0.3 }, { trunk[4], 2.2, 0.4, 0.6 } } do
			local b = p[1]
			block(body, W, on(b, p[2], b[3][2] * 0.5 + 0.12, p[3]), { 2.0, 0.24, 1.6 }, BLOTCH, nil, p[4])
		end
		block(body, W, on(dome[2], 1.2, dome[2][3][2] * 0.5 + 0.26, 1.2), { 1.6, 0.2, 1.4 }, SKIN_DARK, nil, 0.5)

		-- The head: broad and flat, a cream throat under a wide mouth, fierce golden eyes, and its crown.
		local head = pet:limb("Head", { 0, 5.6, 3.6 })
		block(head, W, { 0, 6.6, 6.2 }, { 10.0, 3.4, 5.6 }, SKIN)
		block(head, W, { 0, 8.45, 6.0 }, { 8.0, 0.4, 4.8 }, SKIN_BACK)
		block(head, W, { 0, 6.4, 9.5 }, { 8.2, 2.8, 1.4 }, SKIN)
		block(head, W, { 0, 6.6, 10.4 }, { 6.2, 2.0, 0.6 }, SKIN)
		block(head, W, { 0, 7.9, 9.4 }, { 6.6, 0.3, 1.6 }, SKIN_BACK)
		-- The throat, and the wide mouth round the front from cheek to cheek, turned up at the corners.
		block(head, W, { 0, 4.2, 6.6 }, { 9.6, 2.0, 6.0 }, BELLY)
		block(head, W, { 0, 4.3, 9.9 }, { 7.6, 1.6, 1.0 }, BELLY)
		block(head, W, { 0, 5.15, 6.9 }, { 10.16, 0.28, 6.7 }, DARK)
		block(head, W, { 0, 5.15, 10.25 }, { 6.0, 0.28, 0.2 }, DARK)
		for _, s in { 1, -1 } do
			block(head, W, { 5.04 * s, 5.45, 4.1 }, { 0.12, 0.28, 1.3 }, DARK, nil, 0, -0.45)
			-- Nostrils.
			block(head, W, { 0.9 * s, 7.55, 10.45 }, { 0.45, 0.25, 0.4 }, DARK)
			-- A big bulging eye on a mound: glowing gold, a dark bar of a pupil and a glint, under a heavy brow that
			-- slopes down towards the middle, so it glares.
			block(head, W, { 2.8 * s, 8.6, 7.4 }, { 2.8, 2.0, 2.8 }, SKIN, nil, math.pi / 4)
			local eye = { 2.85 * s, 9.1, 8.1 }
			Kit.egg(head, eye, { 2.2, 2.2, 2.2 }, nil, EYE, NEON)
			local look = vnorm({ 0.45 * s, -0.15, 1 })
			block(head, W, vadd(eye, vscale(look, 1.05)), { 1.1, 0.3, 0.24 }, DARK, nil, math.atan2(look[1], look[3]))
			block(
				head,
				W,
				vadd(eye, vscale(vnorm({ 0.2 * s, 0.25, 1 }), 1.02)),
				{ 0.32, 0.32, 0.16 },
				WHITE,
				NEON,
				0.15 * s
			)
			block(head, W, { 2.75 * s, 10.05, 7.7 }, { 3.0, 0.7, 2.4 }, SKIN_BACK, nil, 0, 0.12, 0.35 * s)
			-- A long gland behind the eye, glowing softly.
			block(head, W, { 4.0 * s, 8.4, 4.8 }, { 1.5, 1.0, 2.8 }, SKIN_SIDE)
			block(head, W, { 4.05 * s, 8.95, 4.8 }, { 0.6, 0.2, 2.0 }, GLOW, NEON)
		end
		block(head, W, { -1.6, 8.7, 4.2 }, { 1.4, 0.2, 1.2 }, BLOTCH, nil, 0.4)
		-- A gold collar round its throat, a glowing jewel set in gold hanging from it on its chest.
		for _, s in { 1, -1 } do
			block(head, W, { 4.92 * s, 3.9, 6.7 }, { 0.3, 0.55, 6.0 }, GOLD)
			block(head, W, { 4.3 * s, 3.9, 10.0 }, { 0.3, 0.55, 1.5 }, GOLD, nil, -math.pi / 4 * s)
			block(head, W, { 4.93 * s, 3.55, 6.7 }, { 0.26, 0.18, 6.0 }, GOLD_DEEP)
		end
		block(head, W, { 0, 3.9, 10.5 }, { 7.9, 0.55, 0.3 }, GOLD)
		block(head, W, { 0, 3.55, 10.51 }, { 7.9, 0.18, 0.26 }, GOLD_DEEP)
		block(head, W, { 0, 2.95, 10.6 }, { 1.4, 1.4, 0.35 }, GOLD, nil, 0, 0, math.pi / 4)
		block(head, W, { 0, 2.95, 10.82 }, { 0.7, 0.7, 0.2 }, GLOW, NEON, 0, 0, math.pi / 4)
		-- The crown: a golden band set with glowing jewels, golden toadstools for its points, the front one tallest,
		-- round a glowing toadstool in the middle.
		local crown = { 0, 9.1, 5.0 }
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			local p = vadd(crown, { math.sin(a) * 2.1, 0, math.cos(a) * 2.1 })
			block(head, W, p, { 1.0, 1.2, 0.42 }, if k % 2 == 0 then GOLD else GOLD_DEEP, nil, a)
		end
		for k = 0, 6 do
			local a = k / 7 * math.pi * 2
			local out = { math.sin(a), 0, math.cos(a) }
			local rim = vadd(crown, vscale(out, 2.1))
			toadstool(
				head,
				vadd(rim, { 0, 0.4, 0 }),
				vadd({ 0, 1, 0 }, vscale(out, 0.3)),
				0.6 + 0.35 * (1 + math.cos(a)),
				1.4,
				GOLD,
				nil,
				GLOW,
				GOLD_DEEP
			)
			local between = a + math.pi / 7
			block(
				head,
				W,
				vadd(crown, { math.sin(between) * 2.32, 0, math.cos(between) * 2.32 }),
				{ 0.5, 0.5, 0.2 },
				GLOW,
				NEON,
				between,
				0,
				math.pi / 4
			)
		end
		block(head, W, vadd(crown, { 0, -0.45, 0 }), { 3.6, 0.3, 3.6 }, GOLD_DEEP)
		toadstool(head, vadd(crown, { 0, -0.4, 0 }), { 0, 1, 0 }, 1.9, 2.4, GLOW, NEON)

		-- Front legs: short and stout, splayed, a gold cuff at each wrist, stubby fingers ending in round pads.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 3.6, 3.8, 3.4 }, function(leg)
			local shoulder, elbow, wrist = { 3.6, 3.8, 3.4 }, { 5.0, 2.2, 4.4 }, { 5.2, 0.7, 5.3 }
			seg(leg, W, shoulder, elbow, 2.2, 2.2, SKIN, nil, nil, 0.6)
			block(leg, W, elbow, { 1.9, 1.9, 1.9 }, SKIN, nil, math.pi / 4)
			seg(leg, W, elbow, wrist, 1.7, 1.7, SKIN, nil, { 0, 0, 1 }, 0.5)
			Common.band(leg, elbow, wrist, 0.62, 1.7, 1.7, GOLD, { 0, 0, 1 }, Common.SOLID)
			block(leg, W, { 5.2, 0.4, 5.6 }, { 2.0, 0.7, 1.8 }, SKIN_BACK)
			for _, d in { { -0.5, 0.85 }, { 0.05, 1 }, { 0.55, 0.85 }, { 0.95, 0.3 } } do
				local tip = { 5.2 + d[1] * 1.6, 0.3, 5.6 + d[2] * 1.6 }
				seg(leg, W, { 5.2 + d[1] * 0.5, 0.35, 5.6 + d[2] * 0.5 }, tip, 0.5, 0.5, SKIN, nil, nil, 0.2)
				block(leg, W, tip, { 0.62, 0.42, 0.62 }, BELLY_DARK)
			end
		end)

		-- Back legs: great haunches, a small toadstool on each, the shins folded forward under them and long feet with
		-- long toes.
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 4.4, 4.0, -3.4 }, function(leg)
			local haunch = chain(leg, W, {
				{ 5.0, 4.4, -1.0, 3.0, 3.4 },
				{ 5.3, 4.0, -3.6, 4.0, 4.8 },
				{ 5.1, 3.2, -6.0, 3.0, 3.6 },
			}, style)
			seg(leg, W, { 5.8, 1.9, -5.6 }, { 6.5, 0.9, -2.4 }, 1.4, 1.2, SKIN, nil, nil, 0.5)
			seg(leg, W, { 6.5, 0.55, -2.6 }, { 6.8, 0.4, -0.8 }, 1.1, 0.7, SKIN_BACK, nil, nil, 0.4)
			for _, d in { { -0.35, 1 }, { 0.15, 1 }, { 0.6, 0.8 }, { 0.95, 0.35 } } do
				local tip = { 6.8 + d[1] * 1.7, 0.3, -0.8 + d[2] * 1.7 }
				seg(leg, W, { 6.8 + d[1] * 0.3, 0.35, -0.8 + d[2] * 0.3 }, tip, 0.48, 0.45, SKIN, nil, nil, 0.2)
				block(leg, W, tip, { 0.58, 0.4, 0.58 }, BELLY_DARK)
			end
			local b = haunch[2]
			block(leg, W, on(b, 0.6, b[3][2] * 0.5 + 0.1, 0.8), { 1.4, 0.2, 1.2 }, BLOTCH, nil, 0.3)
			toadstool(leg, on(b, 0.2, b[3][2] * 0.5, -0.6), { 0.3, 1, 0 }, 0.9, 1.5, CAP, nil, SPOT)
		end)

		-- Its round rump.
		local tail = pet:limb("Tail", { 0, 4.4, -6.4 })
		chain(tail, W, {
			{ 0, 4.8, -6.0, 7.0, 5.2 },
			{ 0, 4.4, -8.4, 4.8, 3.6 },
		}, style)

		pet:light(rgb(255, 236, 190), 1.5, 20)
		pet:particles("Fireflies", rgb(170, 255, 226), 14)
		pet:aura(rgb(70, 220, 190), GOLD)
		pet:seat(0, 10.5, -1.5)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Squirrel: a rust-red squirrel with a cream belly and cheeks, tufted ears, big bright eyes, an acorn held
-- to its chest, and a huge bushy tail curling up over its back, a leaf glowing at its tip.

Forest.Squirrel = {
	name = "Squirrel",
	skeleton = "Quadruped",
	gait = "Hop",
	scale = 1,
	draw = function(pet)
		local RUST = rgb(190, 96, 44)
		local TOP = rgb(214, 122, 62)
		local CREAM = rgb(246, 228, 196)
		local DARK = rgb(40, 26, 20)
		local ACORN = rgb(150, 100, 50)
		local CAP = rgb(110, 76, 40)
		local LEAF = rgb(90, 180, 70)
		local GLOW = rgb(150, 255, 110)

		local body = pet:limb("Body", { 0, 1.9, 0 })
		chain(body, W, { { 0, 2.0, 1.0, 1.5, 1.7 }, { 0, 1.9, -0.4, 1.8, 1.9 }, { 0, 2.0, -1.5, 1.6, 1.7 } }, {
			color = RUST,
			top = TOP,
			belly = CREAM,
		})
		Kit.egg(body, { 0, 1.5, 1.55 }, { 0.6, 0.7, 0.6 }, nil, ACORN)
		block(body, W, { 0, 1.85, 1.55 }, { 0.6, 0.24, 0.6 }, CAP)
		local head = pet:limb("Head", { 0, 2.6, 1.2 })
		block(head, W, { 0, 2.9, 1.8 }, { 1.8, 1.6, 1.6 }, RUST)
		block(head, W, { 0, 3.75, 1.7 }, { 1.4, 0.2, 1.2 }, TOP)
		block(head, W, { 0, 2.55, 2.7 }, { 1.0, 0.8, 0.8 }, CREAM)
		block(head, W, { 0, 2.8, 3.12 }, { 0.32, 0.24, 0.1 }, DARK)
		for _, s in { 1, -1 } do
			block(head, W, { 0.75 * s, 2.5, 2.3 }, { 0.5, 0.6, 0.7 }, CREAM)
			Common.eye(head, frame({ 0.88 * s, 3.1, 2.1 }, -0.4 * s, 0, 0, nil, 0.4), s, DARK, DARK, DARK)
			spike(head, W, { 0.55 * s, 3.6, 1.5 }, { 0.75 * s, 4.5, 1.3 }, 0.5, 0.3, { 0, 0, 1 }, RUST)
			Common.tuft(
				head,
				{ 0.75 * s, 4.4, 1.3 },
				{ 0.2 * s, 1, -0.3 },
				{ 0, 0, 1 },
				2,
				0.12,
				0.5,
				0.2,
				{ 1, 0, 0 },
				{ TOP },
				s
			)
		end
		local function paw(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.5, 0.4, 0.7 }, CREAM)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 0.55, 1.5, 1.0 },
			{ 0.6, 0.8, 1.3 },
			{ 0.6, 0.25, 1.5 },
			0.5,
			0.4,
			RUST,
			paw({ 0.6, 0.2, 1.6 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 0.6, 1.8, -1.0 },
			{ 0.75, 0.9, -1.1 },
			{ 0.7, 0.25, -0.7 },
			0.8,
			0.5,
			RUST,
			paw({ 0.7, 0.2, -0.5 })
		)
		-- The bushy tail, curling up over its back.
		local tail = pet:limb("Tail", { 0, 2.0, -2.0 })
		local blocks = chain(tail, W, {
			{ 0, 2.2, -2.0, 1.0, 1.0 },
			{ 0, 3.4, -3.0, 1.6, 1.6 },
			{ 0, 5.0, -2.8, 1.8, 1.8 },
			{ 0, 5.9, -1.8, 1.4, 1.4 },
		}, { color = RUST, top = TOP, belly = CREAM })
		Common.mane(tail, blocks, 3, 0.7, 0.4, { RUST, TOP }, 3)
		Common.fringe(tail, blocks, 1, 0.5, 0.4, { TOP, CREAM }, 4)
		Common.leaf(tail, { 0, 6.3, -1.5 }, { 0, 6.9, -0.4 }, 0.6, { 0, 1, 0.2 }, LEAF, GLOW)
		pet:seat(0, 3.1, -0.2)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Bunny: a soft white bunny with long ears, pink inside, a pink nose, big bright eyes, a crown of little
-- flowers between its ears, big back feet, and a cotton tail.

Forest.Bunny = {
	name = "Bunny",
	skeleton = "Quadruped",
	gait = "Hop",
	scale = 1,
	draw = function(pet)
		local WHITE = rgb(246, 246, 250)
		local TOP = rgb(232, 232, 240)
		local BELLY = rgb(255, 242, 246)
		local PINK = rgb(255, 170, 192)
		local DARK = rgb(40, 30, 40)
		local FLOWER = rgb(255, 214, 90)
		local FLOWER_2 = rgb(170, 200, 255)

		local body = pet:limb("Body", { 0, 1.7, -0.2 })
		chain(body, W, { { 0, 1.8, 0.6, 1.6, 1.6 }, { 0, 1.8, -0.8, 1.9, 1.9 }, { 0, 1.7, -1.5, 1.6, 1.6 } }, {
			color = WHITE,
			top = TOP,
			belly = BELLY,
		})
		local head = pet:limb("Head", { 0, 2.4, 0.8 })
		block(head, W, { 0, 2.8, 1.2 }, { 1.6, 1.5, 1.5 }, WHITE)
		block(head, W, { 0, 2.5, 1.95 }, { 1.0, 0.8, 0.5 }, BELLY)
		block(head, W, { 0, 2.75, 2.22 }, { 0.3, 0.22, 0.1 }, PINK)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.78 * s, 2.95, 1.5 }, -0.4 * s, 0, 0, nil, 0.38), s, DARK, DARK, DARK)
			local ear = frame({ 0.38 * s, 4.6, 0.95 }, 0, -0.1, 0.12 * s)
			block(head, ear, { 0, 0, 0 }, { 0.55, 2.4, 0.3 }, WHITE)
			block(head, ear, { 0, -0.1, 0.06 }, { 0.3, 1.9, 0.24 }, PINK)
		end
		for k, x in { -0.5, 0, 0.5 } do
			Common.flower(
				head,
				{ x, 3.6, 1.1 + math.abs(x) * -0.4 },
				{ 0, 1, 0.3 },
				5,
				0.35,
				0.28,
				if k == 2 then FLOWER_2 else FLOWER,
				PINK,
				k
			)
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
			foot({ 0.7, 0.2, -0.5 }, { 0.5, 0.4, 1.3 })
		)
		local tail = pet:limb("Tail", { 0, 1.9, -1.9 })
		Kit.egg(tail, { 0, 1.95, -2.2 }, { 1.0, 1.0, 1.0 }, nil, WHITE)
		pet:seat(0, 2.9, -0.5)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Hedgehog: a plump, round hedgehog under a dome of quills laid in neat rows like shingles, banded in
-- browns and tipped with cream, bristling out a little. A soft cream face narrowing to a long pointed snout with a
-- shiny black nose, bright black eyes with a glint, fluffy cheeks with pink blush, little round ears, pink paws, and
-- an acorn and an orange oak leaf caught on its spines.

Forest.Hedgehog = {
	name = "Hedgehog",
	skeleton = "LowSlung",
	scale = 1,
	draw = function(pet)
		local SPINES = { rgb(92, 64, 44), rgb(128, 92, 62), rgb(70, 50, 36), rgb(150, 112, 76) }
		local CORE = rgb(66, 48, 34)
		local TIP = rgb(244, 230, 200)
		local FACE = rgb(238, 214, 176)
		local FACE_SHADE = rgb(214, 184, 142)
		local FUR = rgb(176, 138, 100)
		local DARK = rgb(28, 22, 22)
		local PINK = rgb(246, 156, 166)
		local PAW = rgb(232, 170, 150)
		local WHITE = rgb(255, 255, 255)
		local NUT = rgb(186, 128, 62)
		local CAP = rgb(110, 78, 46)
		local LEAF = rgb(232, 128, 44)

		-- A round body, and a skirt of soft fur under the quills.
		local C, R = { 0, 2.9, -0.3 }, { 2.8, 2.6, 3.4 }
		local body = pet:limb("Body", { 0, 2.4, -0.3 })
		Kit.egg(body, C, { 5.2, 4.8, 6.4 }, nil, CORE)
		block(body, W, { 0, 1.35, -0.3 }, { 4.2, 1.5, 5.8 }, FUR)

		-- Rows of quills from the skirt to the crown, each laid back along the body like a shingle and bristling out
		-- a little, the rows banded in browns, every quill tipped with cream. The face is left bare.
		for row = 0, 8 do
			local theta = -0.12 + row * 0.19
			local count = math.max(5, math.floor(20 * math.cos(theta) + 0.5))
			for k = 0, count - 1 do
				local phi = (k + (row % 2) * 0.5) / count * 2 * math.pi - math.pi
				if theta < 0.3 and math.abs(phi) < 0.62 then
					continue
				end
				local n = { math.cos(theta) * math.sin(phi), math.sin(theta), math.cos(theta) * math.cos(phi) }
				local root = vadd(C, { R[1] * n[1] * 0.94, R[2] * n[2] * 0.94, R[3] * n[3] * 0.94 })
				local normal = vnorm({ n[1] / R[1], n[2] / R[2], n[3] / R[3] })
				local back = { 0, 0.3, -1 }
				local along = vsub(back, vscale(normal, Kit.vdot(back, normal)))
				local dir = if Kit.vdot(along, along) < 0.05
					then normal
					else vnorm(vadd(vscale(vnorm(along), 0.88), vscale(normal, 0.36)))
				local long = 1.5 + 0.3 * Kit.noise({ row, k, 3.1 })
				local tip = vadd(root, vscale(dir, long))
				Kit.taper(body, root, tip, 0.95, 0.3, normal, SPINES[(row + k % 2) % #SPINES + 1])
				Kit.taper(body, vlerp(root, tip, 0.62), vadd(tip, vscale(dir, 0.1)), 0.46, 0.28, normal, TIP)
			end
		end
		-- An acorn and an orange oak leaf caught on its spines.
		Kit.egg(body, { 0.9, 5.95, -1.2 }, { 0.95, 1.1, 0.95 }, nil, NUT)
		block(body, W, { 0.9, 6.5, -1.2 }, { 1.05, 0.42, 1.05 }, CAP, nil, 0.3)
		block(body, W, { 0.9, 6.85, -1.2 }, { 0.2, 0.35, 0.2 }, CAP, nil, 0.3)
		Common.leaf(body, { -0.4, 5.7, -0.2 }, { -1.7, 6.1, -2.0 }, 1.2, { 0.2, 1, 0.1 }, LEAF, rgb(255, 196, 110))

		-- The face: soft cream, narrowing to a long pointed snout with a shiny black nose.
		local head = pet:limb("Head", { 0, 2.4, 2.4 })
		block(head, W, { 0, 2.3, 2.6 }, { 3.0, 2.5, 1.6 }, FACE)
		block(head, W, { 0, 2.1, 3.65 }, { 2.3, 1.9, 1.2 }, FACE)
		block(head, W, { 0, 1.9, 4.6 }, { 1.6, 1.35, 1.0 }, FACE)
		block(head, W, { 0, 1.8, 5.35 }, { 1.0, 0.95, 0.8 }, FACE)
		Kit.egg(head, { 0, 1.88, 5.85 }, { 0.75, 0.62, 0.5 }, nil, DARK)
		block(head, W, { 0.13, 2.06, 6.03 }, { 0.16, 0.12, 0.12 }, WHITE, NEON)
		for _, s in { 1, -1 } do
			-- Fluffy cheeks with a pink blush.
			block(head, W, { 1.4 * s, 1.7, 3.0 }, { 0.6, 1.2, 1.4 }, FACE_SHADE)
			block(head, W, { 1.72 * s, 1.8, 3.25 }, { 0.1, 0.45, 0.6 }, PINK)
			-- Bright black eyes, each with a glint.
			Kit.egg(head, { 1.0 * s, 2.6, 3.95 }, { 0.6, 0.78, 0.62 }, nil, DARK)
			block(head, W, { 1.22 * s, 2.82, 4.12 }, { 0.16, 0.18, 0.16 }, WHITE, NEON)
			-- Little round ears.
			block(head, W, { 1.25 * s, 3.6, 2.15 }, { 0.7, 0.7, 0.32 }, FACE_SHADE)
			block(head, W, { 1.25 * s, 3.6, 2.35 }, { 0.4, 0.4, 0.1 }, PINK)
		end

		-- Short legs and pink paws, each with little claws.
		local function leg(x: number, z: number)
			return function(limb: Limb)
				block(limb, W, { x, 0.85, z }, { 0.95, 1.3, 1.0 }, FUR)
				block(limb, W, { x + 0.05, 0.25, z + 0.35 }, { 1.05, 0.5, 1.2 }, PAW)
				for _, dx in { -0.3, 0, 0.3 } do
					spike(limb, W, { x + dx, 0.2, z + 0.85 }, { x + dx, 0.05, z + 1.25 }, 0.18, 0.16, { 0, 1, 0 }, DARK)
				end
			end
		end
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.5, 1.4, 1.8 }, leg(1.5, 1.8))
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 1.5, 1.4, -2.6 }, leg(1.5, -2.6))

		-- A little stub of a tail, under the quills.
		local tail = pet:limb("Tail", { 0, 1.8, -3.4 })
		block(tail, W, { 0, 1.8, -3.7 }, { 0.6, 0.5, 0.7 }, FUR)
		pet:seat(0, 6.0, -0.6)
	end,
}

-- Fox: a sleek orange fox with a white chest, cheeks and tail tip, black socks and ear tips, a long
-- muzzle, bright amber eyes, a little glowing leaf mark on its brow, and a great bushy tail.

Forest.Fox = {
	name = "Fox",
	skeleton = "Quadruped",
	scale = 1,
	draw = function(pet)
		local ORANGE = rgb(232, 118, 40)
		local TOP = rgb(246, 142, 62)
		local WHITE = rgb(250, 244, 236)
		local BLACK = rgb(36, 28, 26)
		local EYE = rgb(255, 170, 40)
		local GLOW = rgb(150, 255, 110)

		local body = pet:limb("Body", { 0, 2.5, 0 })
		chain(body, W, { { 0, 2.7, 1.6, 1.4, 1.6 }, { 0, 2.6, 0.0, 1.6, 1.7 }, { 0, 2.6, -1.6, 1.5, 1.6 } }, {
			color = ORANGE,
			top = TOP,
			belly = WHITE,
		})
		Common.tuft(body, { 0, 2.5, 1.7 }, { 0, -1, 0.3 }, { 1, 0, 0 }, 3, 0.35, 1.0, 0.45, { 0, 0, 1 }, { WHITE }, 1)
		local head = pet:limb("Head", { 0, 3.3, 2.0 })
		block(head, W, { 0, 3.6, 2.4 }, { 1.6, 1.4, 1.4 }, ORANGE)
		block(head, W, { 0, 4.35, 2.3 }, { 1.2, 0.2, 1.0 }, TOP)
		block(head, W, { 0, 3.35, 3.5 }, { 0.8, 0.7, 1.4 }, ORANGE)
		block(head, W, { 0, 3.1, 3.5 }, { 0.7, 0.3, 1.3 }, WHITE)
		block(head, W, { 0, 3.5, 4.24 }, { 0.32, 0.26, 0.1 }, BLACK)
		Common.leaf(head, { 0, 4.0, 3.12 }, { 0, 4.45, 3.0 }, 0.3, { 0, 0, 1 }, GLOW)
		for _, s in { 1, -1 } do
			block(head, W, { 0.7 * s, 3.25, 2.7 }, { 0.4, 0.6, 0.9 }, WHITE)
			Common.eye(head, frame({ 0.78 * s, 3.75, 2.75 }, -0.4 * s, 0, 0, nil, 0.36), s, BLACK, EYE, BLACK)
			spike(head, W, { 0.5 * s, 4.1, 2.1 }, { 0.65 * s, 5.2, 1.9 }, 0.6, 0.3, { 0, 0, 1 }, ORANGE)
			spike(head, W, { 0.6 * s, 4.8, 1.97 }, { 0.65 * s, 5.25, 1.9 }, 0.3, 0.34, { 0, 0, 1 }, BLACK)
		end
		local function paw(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.45, 0.35, 0.65 }, BLACK)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 0.55, 2.2, 1.6 },
			{ 0.6, 1.2, 1.7 },
			{ 0.6, 0.25, 1.8 },
			0.5,
			0.42,
			ORANGE,
			paw({ 0.6, 0.18, 1.95 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 0.6, 2.3, -1.6 },
			{ 0.65, 1.2, -1.9 },
			{ 0.65, 0.25, -1.6 },
			0.6,
			0.42,
			ORANGE,
			paw({ 0.65, 0.18, -1.45 })
		)
		local tail = pet:limb("Tail", { 0, 2.8, -2.2 })
		local blocks = chain(tail, W, {
			{ 0, 2.8, -2.2, 0.9, 0.9 },
			{ 0, 2.6, -3.5, 1.4, 1.4 },
			{ 0, 2.2, -4.8, 1.5, 1.5 },
			{ 0, 2.0, -5.9, 1.0, 1.0 },
		}, { color = ORANGE, top = TOP, belly = WHITE })
		Common.mane(tail, blocks, 3, 0.6, 0.4, { ORANGE, TOP }, 2)
		Common.tuft(tail, { 0, 2.0, -5.9 }, { 0, -0.2, -1 }, { 1, 0, 0 }, 3, 0.3, 1.0, 0.5, { 0, 1, 0 }, { WHITE }, 3)
		pet:seat(0, 3.6, -0.3)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Owl: a plump brown owl in layered feathers, its chest pale and barred, a round face of soft feathers
-- with huge glowing amber eyes and a hooked beak, tufted ears, folded wings barred in brown, a fan of tail feathers,
-- and yellow talons.

Forest.Owl = {
	name = "Owl",
	skeleton = "Winged",
	gait = "Waddle",
	wingSpread = 1.35,
	scale = 1,
	draw = function(pet)
		local BROWN = rgb(124, 86, 54)
		local BROWN_DARK = rgb(84, 56, 36)
		local TAN = rgb(206, 170, 120)
		local CREAM = rgb(238, 220, 186)
		local EYE = rgb(255, 170, 40)
		local DARK = rgb(24, 18, 14)
		local BEAK = rgb(230, 190, 80)

		local body = pet:limb("Body", { 0, 1.6, 0 })
		block(body, W, { 0, 3.6, 0 }, { 3.6, 4.4, 3.4 }, BROWN)
		block(body, W, { 0, 3.4, 1.4 }, { 2.8, 3.8, 0.8 }, CREAM)
		for r = 0, 3 do
			for _, s in { 1, -1 } do
				seg(
					body,
					W,
					{ 0, 4.6 - r * 0.9, 1.82 },
					{ 0.6 * s, 4.3 - r * 0.9, 1.82 },
					0.2,
					0.12,
					BROWN_DARK,
					nil,
					{ 0, 0, 1 }
				)
			end
		end
		for r = 0, 2 do
			Common.tuft(
				body,
				{ 0, 5.4 - r * 1.3, -1.6 },
				{ 0, -1, -0.3 },
				{ 1, 0, 0 },
				4,
				0.7,
				1.4,
				0.7,
				{ 0, 0, 1 },
				{ BROWN, BROWN_DARK },
				r
			)
		end
		local head = pet:limb("Head", { 0, 5.8, 0.2 })
		block(head, W, { 0, 6.8, 0.2 }, { 3.6, 2.8, 3.0 }, BROWN)
		block(head, W, { 0, 6.7, 1.6 }, { 3.2, 2.4, 0.4 }, TAN)
		for _, s in { 1, -1 } do
			block(head, W, { 0.8 * s, 6.85, 1.82 }, { 1.2, 1.2, 0.1 }, CREAM)
			block(head, W, { 0.8 * s, 6.85, 1.9 }, { 0.8, 0.8, 0.1 }, EYE, NEON)
			block(head, W, { 0.8 * s, 6.85, 1.98 }, { 0.42, 0.42, 0.1 }, DARK)
			block(head, W, { 0.65 * s, 7.05, 2.02 }, { 0.16, 0.16, 0.06 }, rgb(255, 255, 255), NEON)
			spike(head, W, { 1.2 * s, 8.0, 0.4 }, { 1.6 * s, 9.0, 0.0 }, 0.7, 0.4, { 0, 0, 1 }, BROWN_DARK)
			block(head, W, { 0.9 * s, 7.7, 1.85 }, { 1.4, 0.3, 0.2 }, BROWN_DARK, nil, 0, 0, 0.2 * s)
		end
		spike(head, W, { 0, 6.5, 1.85 }, { 0, 5.7, 2.2 }, 0.45, 0.4, { 1, 0, 0 }, BEAK)
		-- Folded wings of barred feathers.
		pet:limbPair("LeftWing", "RightWing", { 1.8, 5.2, 0 }, function(wing)
			for r = 0, 2 do
				for k = 0, 2 do
					Kit.feather(
						wing,
						{ 1.85 + r * 0.06, 5.2 - r * 0.6, 0.8 - k * 0.8 },
						{ 0.05, -0.8, -0.6 },
						2.4 + r * 0.6,
						0.8,
						0.3,
						{ 1, 0, 0 },
						{
							{ color = BROWN, to = 0.45 },
							{ color = TAN, to = 0.6 },
							{ color = BROWN_DARK, to = 1 },
						}
					)
				end
			end
		end)
		local function talons(limb: Limb)
			for t = -1, 1 do
				Kit.taper(
					limb,
					{ 0.8 + t * 0.35, 0.3, 1.0 },
					{ 0.8 + t * 0.45, 0.05, 1.6 },
					0.3,
					0.26,
					{ 0, 1, 0 },
					BEAK
				)
			end
		end
		Common.legPair(pet, "LeftLeg", { 0.8, 1.8, 0.6 }, { 0.8, 1.0, 0.8 }, { 0.8, 0.3, 0.9 }, 0.8, 0.5, CREAM, talons)
		local tail = pet:limb("Tail", { 0, 2.2, -1.6 })
		for k = -2, 2 do
			Kit.feather(tail, { k * 0.35, 2.2, -1.6 }, { k * 0.15, -0.6, -1 }, 2.0, 0.7, 0.3, { 0, 1, 0 }, {
				{ color = BROWN, to = 0.6 },
				{ color = BROWN_DARK, to = 1 },
			})
		end
		pet:seat(0, 5.9, -1.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Bear: a massive brown bear with a great hump over its
-- shoulders under a grizzled, silver-tipped mane, a deep chest and a heavy rump, moss growing over its back with four
-- glowing teal mushrooms in it, three glowing claw-mark runes raked across each shoulder, a broad head held low
-- with round ears, small deep-set amber eyes under a scowling brow, an open snarling mouth with fangs, teeth and a
-- tongue, dark lower legs and long pale claws.

Forest.Bear = {
	name = "Bear",
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local FUR = rgb(120, 80, 50)
		local FUR_TOP = rgb(148, 102, 64)
		local FUR_UNDER = rgb(80, 52, 34)
		local FUR_LOW = rgb(86, 58, 38)
		local GRIZZLE = rgb(170, 128, 88)
		local GRIZZLE_TOP = rgb(200, 160, 116)
		local MUZZLE = rgb(176, 134, 92)
		local MUZZLE_SHADE = rgb(138, 100, 66)
		local MOSS = rgb(86, 140, 56)
		local MOSS_TOP = rgb(118, 172, 72)
		local MOSS_DARK = rgb(60, 104, 44)
		local MOUTH = rgb(120, 34, 42)
		local NOSE = rgb(34, 26, 24)
		local TONGUE = rgb(206, 90, 104)
		local TOOTH = rgb(246, 240, 224)
		local CLAW = rgb(232, 222, 200)
		local EYE_GLOW = rgb(255, 172, 40)
		local RUNE = rgb(80, 255, 196)
		local STALK = rgb(226, 236, 214)

		-- A massive body: a great hump over the shoulders, a deep chest and a heavy rump.
		local body = pet:limb("Body", { 0, 6.8, 0 })
		local trunk = chain(body, W, {
			{ 0, 6.9, 4.4, 4.6, 5.2 },
			{ 0, 7.3, 2.0, 5.8, 6.4 },
			{ 0, 7.0, -1.0, 5.8, 5.8 },
			{ 0, 6.7, -4.0, 5.6, 5.4 },
			{ 0, 6.5, -6.2, 4.6, 4.4 },
		}, { color = FUR, top = FUR_TOP, belly = FUR_UNDER })
		local neck = chain(body, W, {
			{ 0, 7.3, 6.0, 3.8, 3.8 },
			{ 0, 7.8, 3.8, 4.8, 5.2 },
		}, { color = FUR, top = FUR_TOP, belly = FUR_UNDER })
		-- The hump itself, and silver-tipped fur over it.
		local hump = trunk[2]
		block(body, W, on(hump, 0, hump[3][2] * 0.5 + 0.4, 0.2), { 4.6, 1.2, 3.6 }, FUR_TOP)
		block(body, W, on(hump, 0.7, hump[3][2] * 0.5 + 1.1, 0.6), { 2.2, 0.5, 2.0 }, GRIZZLE, nil, 0.3)
		block(body, W, on(hump, -0.9, hump[3][2] * 0.5 + 1.05, -0.3), { 1.8, 0.5, 1.6 }, GRIZZLE_TOP, nil, -0.4)
		-- A shaggy mane of thick grizzled tufts over the neck and hump, lying back.
		Common.mane(body, neck, 4, 0.32, 0.9, { GRIZZLE, GRIZZLE_TOP, FUR_TOP }, 1)
		Common.mane(body, trunk, 4, 0.24, 0.9, { GRIZZLE_TOP, FUR_TOP, GRIZZLE }, 4, function(i)
			return i <= 2
		end)
		Common.fringe(body, neck, 3, 0.4, 0.6, { FUR, GRIZZLE, FUR_UNDER }, 2)
		-- Moss growing over its back and rump, with glowing teal mushrooms in it.
		local mid, rump = trunk[3], trunk[4]
		Common.foliage(
			body,
			on(mid, 1.7, mid[3][2] * 0.5 + 0.05, 0.6),
			{ 1.3, 0.5, 1.4 },
			5,
			{ MOSS_DARK, MOSS, MOSS_TOP },
			3
		)
		Common.foliage(
			body,
			on(mid, -1.8, mid[3][2] * 0.5 + 0.05, -0.3),
			{ 1.2, 0.5, 1.3 },
			4,
			{ MOSS_DARK, MOSS_TOP, MOSS },
			5
		)
		Common.foliage(
			body,
			on(rump, 0.9, rump[3][2] * 0.5 + 0.1, 0.1),
			{ 1.8, 0.5, 1.6 },
			6,
			{ MOSS_DARK, MOSS, MOSS_TOP },
			7
		)
		Common.foliage(
			body,
			on(rump, -1.4, rump[3][2] * 0.5 + 0.05, 0.7),
			{ 1.3, 0.5, 1.2 },
			4,
			{ MOSS_DARK, MOSS_TOP, MOSS },
			9
		)
		for _, m in
			{
				{ mid, 2.1, 0.7, 1.0 },
				{ rump, 1.5, 0.4, 0.8 },
				{ rump, -1.6, 0.9, 0.9 },
				{ mid, -2.2, -0.4, 0.65 },
			}
		do
			local b, k = m[1], m[4]
			local root = on(b, m[2], b[3][2] * 0.5 + 0.2, m[3])
			local top = vadd(root, { 0, 1.0 * k, 0 })
			seg(body, W, root, top, 0.4 * k, 0.4 * k, STALK)
			block(body, W, vadd(top, { 0, 0.12 * k, 0 }), { 1.3 * k, 0.4 * k, 1.3 * k }, RUNE, NEON, 0.4)
			block(body, W, vadd(top, { 0, 0.4 * k, 0 }), { 0.7 * k, 0.3 * k, 0.7 * k }, RUNE, NEON, 0.4)
		end
		-- A broad head held low, with an open snarling mouth.
		local head = pet:limb("Head", { 0, 7.2, 5.4 })
		local H = frame({ 0, 7.1, 6.9 }, 0, -0.1)
		block(head, H, { 0, 0, 0 }, { 4.2, 3.6, 3.6 }, FUR)
		block(head, H, { 0, 1.85, -0.2 }, { 3.4, 0.25, 3.0 }, FUR_TOP)
		block(head, H, { -0.6, 1.95, 0.4 }, { 1.2, 0.2, 1.0 }, GRIZZLE)
		block(head, H, { 0.8, 1.93, -0.6 }, { 1.0, 0.2, 1.2 }, GRIZZLE_TOP)
		-- Round ears.
		for _, s in { 1, -1 } do
			block(head, H, { 1.45 * s, 1.95, -0.7 }, { 1.2, 1.2, 0.7 }, FUR)
			block(head, H, { 1.45 * s, 1.95, -0.32 }, { 0.65, 0.65, 0.12 }, NOSE)
			-- Heavy cheeks with tufts of fur.
			block(head, H, { 1.6 * s, -0.4, 0.4 }, { 1.4, 2.4, 2.6 }, FUR)
			Common.tuft(
				head,
				place(H, { 2.2 * s, -0.7, 0.3 }),
				{ s * 0.5, -1, -0.6 },
				{ 0, 0, 1 },
				3,
				0.6,
				0.9,
				0.5,
				{ s, 0, 0 },
				{ FUR, GRIZZLE },
				7
			)
			-- Small, deep-set glowing eyes under a scowling brow.
			glare(head, frame({ 1.05 * s, 0.5, 1.78 }, -math.pi / 2 * s, -0.25, 0, H), s, NOSE, EYE_GLOW, 0.75, 0.42)
			block(head, H, { 0.95 * s, 1.15, 1.85 }, { 1.7, 0.55, 0.8 }, FUR_UNDER, nil, 0, 0, 0.35 * s)
		end
		-- The muzzle, a big dark nose and a snarl wrinkling the bridge.
		block(head, H, { 0, -0.4, 2.7 }, { 2.5, 1.5, 2.2 }, MUZZLE)
		block(head, H, { 0, 0.2, 2.4 }, { 1.6, 0.6, 2.4 }, FUR_TOP)
		for k = 0, 2 do
			block(head, H, { 0, 0.52, 1.7 + k * 0.45 }, { 1.2, 0.1, 0.14 }, MUZZLE_SHADE)
		end
		block(head, H, { 0, 0.25, 3.85 }, { 1.3, 0.8, 0.6 }, NOSE)
		-- The open mouth: dark inside, a tongue lolling out, the lower jaw dropped.
		block(head, H, { 0, -1.5, 2.5 }, { 2.2, 0.9, 2.4 }, MOUTH)
		block(head, H, { 0, -1.85, 3.4 }, { 1.4, 0.3, 1.2 }, TONGUE)
		block(head, H, { 0, -2.3, 2.3 }, { 2.3, 0.8, 2.6 }, MUZZLE, nil, 0, -0.18)
		block(head, H, { 0, -2.3, 1.0 }, { 2.8, 1.4, 2.0 }, FUR)
		-- Fangs, teeth along each side, and fangs in the lower jaw.
		for _, s in { 1, -1 } do
			spike(head, H, { 0.8 * s, -1.0, 3.45 }, { 0.78 * s, -2.05, 3.55 }, 0.38, 0.32, { 0, 0, 1 }, TOOTH)
			spike(head, H, { 0.85 * s, -2.0, 3.2 }, { 0.83 * s, -1.2, 3.25 }, 0.32, 0.28, { 0, 0, 1 }, TOOTH)
			for _, z in { 2.9, 2.3 } do
				spike(head, H, { 1.18 * s, -1.05, z }, { 1.16 * s, -1.55, z }, 0.26, 0.24, { s, 0, 0 }, TOOTH)
			end
		end

		-- Pillar legs, dark below, with broad paws and four long pale claws on each.
		local function paw(x: number, z: number)
			return function(limb: Limb)
				block(limb, W, { x, 0.6, z }, { 2.6, 1.2, 3.0 }, FUR_LOW)
				for _, dx in { -0.9, -0.3, 0.3, 0.9 } do
					block(limb, W, { x + dx, 0.45, z + 1.6 }, { 0.55, 0.7, 0.5 }, FUR_LOW)
					spike(
						limb,
						W,
						{ x + dx, 0.55, z + 1.7 },
						{ x + dx * 1.1, 0.05, z + 2.9 },
						0.42,
						0.36,
						{ 0, 1, 0 },
						CLAW
					)
				end
			end
		end
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.95, 7.0, 2.8 }, function(leg)
			block(leg, W, { 2.05, 6.9, 2.8 }, { 2.6, 3.4, 3.2 }, FUR)
			seg(leg, W, { 1.95, 7.0, 2.8 }, { 2.15, 3.6, 3.1 }, 2.4, 2.4, FUR, nil, { 0, 0, 1 }, 0.9)
			-- Three glowing claw-mark runes raked across the shoulder.
			for i = -1, 1 do
				local z = 2.8 + i * 0.75
				seg(leg, W, { 3.34, 8.2, z + 0.45 }, { 3.34, 5.7, z - 0.45 }, 0.34, 0.3, RUNE, NEON, { 1, 0, 0 })
			end
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 2.15, 3.6, 3.1 }, function(shin)
			seg(shin, W, { 2.15, 3.7, 3.1 }, { 2.15, 1.2, 3.4 }, 2.1, 2.1, FUR_LOW, nil, { 0, 0, 1 }, 0.8)
			paw(2.15, 3.8)(shin)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 1.95, 6.6, -4.4 }, function(leg)
			block(leg, W, { 1.95, 6.2, -4.4 }, { 2.7, 4.4, 3.8 }, FUR, nil, 0, 0.1)
			seg(leg, W, { 2.05, 4.6, -4.6 }, { 2.1, 2.7, -4.9 }, 2.3, 2.3, FUR, nil, { 0, 0, 1 }, 0.9)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 2.1, 2.7, -4.9 }, function(shin)
			seg(shin, W, { 2.1, 2.8, -4.9 }, { 2.1, 1.1, -4.5 }, 2.0, 2.0, FUR_LOW, nil, { 0, 0, 1 }, 0.8)
			paw(2.1, -4.0)(shin)
		end, "BackLeftLeg")

		-- A short, stubby tail tipped with grizzled fur.
		local tail = pet:limb("Tail", { 0, 8.0, -6.2 })
		block(tail, W, { 0, 8.0, -6.6 }, { 1.4, 1.4, 1.2 }, FUR)
		block(tail, W, { 0, 8.15, -7.15 }, { 0.9, 0.9, 0.5 }, GRIZZLE)
		pet:seat(0, 9.8, -1.8)
	end,
}

return Forest
