--!strict
-- New looks for the Forest's pets (see PetModels/NewLooks): the Moss Stag and the Treant.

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
local vnorm = Kit.vnorm
local vsub = Kit.vsub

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
-- Moss Stag, new look: a tall, noble stag in warm brown segments with a cream belly, a shaggy mane of moss down its
-- neck and a beard of moss on its chest, a glowing vine winding along each flank with glowing leaves on it, calm
-- glowing green eyes, long ears, and great branching antlers hung with moss and tipped with glowing leaves.

Forest.MossStagNew = {
	name = "Moss Stag (new look)",
	newLookOf = "MossStag",
	trueWedges = true,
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
-- Treant, new look: a walking oak, grander than before, built of plates of bark split by glowing green cracks. A
-- glowing heart in a hollow of its chest; broad mossy shoulders; a head grown from the trunk with a scowling face
-- (glowing eyes deep under a heavy brow, a gnarled nose and a crooked glowing mouth); a great crown of leaves on
-- branches, in blossom, with glowing sap knots; long branching arms with twig fingers and leafy sprigs; vines and
-- flowers trailing from its shoulders; and legs that end in roots spreading over the ground.

Forest.TreantNew = {
	name = "Treant (new look)",
	newLookOf = "Treant",
	trueWedges = true,
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local BARK = rgb(96, 68, 46)
		local BARK_DARK = rgb(66, 46, 34)
		local BARK_LIGHT = rgb(128, 96, 64)
		local MOSS = rgb(78, 140, 52)
		local MOSS_DARK = rgb(52, 104, 40)
		local GLOW = rgb(110, 255, 110)
		local SAP = rgb(200, 255, 130)
		local LEAF = rgb(56, 138, 56)
		local LEAF_DARK = rgb(36, 100, 42)
		local LEAF_LIGHT = rgb(104, 180, 74)
		local BLOSSOM = rgb(255, 176, 206)
		local BLOSSOM_DEEP = rgb(240, 120, 170)
		local DARK = rgb(30, 22, 18)

		-- Bark: tall plates, lighter where they face up, in patches of darker bark, mossy here and there.
		local function bark(t: Tile): (Color?, string?)
			local n = Kit.patches(t.at, 3)
			if t.normal[2] > 0.6 then
				return if n > 0.5 then MOSS else BARK_LIGHT, nil
			elseif n < 0.32 then
				return BARK_DARK, nil
			elseif n > 0.8 then
				return MOSS_DARK, nil
			end
			return BARK, nil
		end
		local function style(thick: number, seed: number, pick: ((Tile) -> (Color?, string?))?): Segmented.RockStyle
			return {
				thick = thick,
				gap = 0.24,
				core = GLOW,
				coreSize = 0.86,
				crack = GLOW,
				crackShare = 0.22,
				seed = seed,
				pick = pick or bark,
			}
		end
		-- A sprig of leaves at the end of a twig from `from` along `dir`.
		local function sprig(limb: Limb, from: Vec, dir: Vec, long: number, seed: number)
			local tip = vadd(from, vscale(vnorm(dir), long))
			Common.branch(limb, { from, vlerp(from, tip, 0.5), tip }, 0.4, BARK_DARK)
			for l = 0, 2 do
				local root = vlerp(from, tip, 0.45 + l * 0.22)
				local out = vnorm(vadd(dir, { (l - 1) * 0.8, 0.6, (Kit.noise({ seed, l, 2 }) - 0.5) }))
				Common.leaf(
					limb,
					root,
					vadd(root, vscale(out, 1.2)),
					0.8,
					{ 0, 1, 0 },
					if l == 1 then LEAF_LIGHT else LEAF
				)
			end
		end

		-- The trunk, with a hollow in its chest where its heart glows, broad shoulders and hips of bark, moss on its
		-- shoulders and vines trailing from them.
		local body = pet:limb("Body", { 0, 10, 0 })
		Segmented.pillar(
			body,
			W,
			{ 0, 8.6, 0 },
			{ 0, 19.0, 0.2 },
			3.6,
			4.4,
			3,
			12,
			style(0.7, 1, function(t)
				if t.normal[3] > 0.6 and math.abs(t.at[1]) < 1.6 and t.at[2] > 13.0 and t.at[2] < 17.5 then
					return nil, nil
				end
				return bark(t)
			end)
		)
		Kit.egg(body, { 0, 15.2, 2.4 }, { 3.0, 3.4, 2.2 }, nil, GLOW, NEON)
		Kit.egg(body, { 0, 15.2, 2.9 }, { 1.6, 1.9, 1.2 }, nil, SAP, NEON)
		Segmented.boulder(body, W, { 0, 19.6, 0.1 }, { 5.8, 2.6, 4.0 }, 5, 14, style(0.7, 2))
		Segmented.boulder(body, W, { 0, 8.4, 0 }, { 4.4, 2.0, 3.4 }, 4, 12, style(0.6, 3))
		for _, s in { 1, -1 } do
			-- Moss over the shoulder.
			Common.tuft(
				body,
				{ 4.0 * s, 22.0, 0 },
				{ 0.7 * s, -1, 0 },
				{ 0, 0, 1 },
				5,
				0.8,
				2.0,
				0.8,
				{ 1, 0, 0 },
				{ MOSS, MOSS_DARK },
				40 + s
			)
			-- A vine trailing from the shoulder, leaves along it and a glowing flower at its end.
			local vine =
				{ { 4.6 * s, 20.6, 2.6 }, { 5.0 * s, 18.0, 3.6 }, { 4.6 * s, 15.2, 3.8 }, { 4.9 * s, 12.6, 3.4 } }
			for v = 1, #vine - 1 do
				seg(body, W, vine[v], vine[v + 1], 0.32, 0.32, MOSS_DARK, nil, nil, 0.2)
				Common.leaf(body, vine[v + 1], vadd(vine[v + 1], { 0.8 * s, 0.4, 0.6 }), 0.7, { 0, 0, 1 }, LEAF)
			end
			Common.flower(body, vine[#vine], { s * 0.3, -0.2, 1 }, 5, 0.9, 0.6, BLOSSOM, SAP, 7 + s)
			-- Glowing knots of sap in the bark.
			Kit.egg(body, { 3.4 * s, 11.4, 2.6 }, { 0.9, 0.9, 0.9 }, nil, SAP, NEON)
		end
		Kit.egg(body, { -2.2, 18.4, 3.6 }, { 0.8, 0.8, 0.8 }, nil, SAP, NEON)

		-- The head, grown from the top of the trunk: a scowling face and a great crown of leaves on branches.
		local head = pet:limb("Head", { 0, 21.4, 0.6 })
		Segmented.pillar(
			head,
			W,
			{ 0, 20.8, 0.4 },
			{ 0, 25.4, 0.6 },
			2.8,
			2.3,
			2,
			10,
			style(0.55, 4, function(t)
				if t.normal[3] > 0.7 and t.at[2] < 24.0 then
					return BARK_DARK, nil
				end
				return bark(t)
			end)
		)
		-- The face: a heavy brow of bark over glowing eyes, a gnarled nose and a crooked mouth glowing inside.
		block(head, W, { 0, 24.0, 3.3 }, { 4.6, 0.9, 1.4 }, BARK_LIGHT, nil, 0, -0.25)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.15 * s, 23.2, 3.3 }, -math.pi / 2 * s, 0, 0), s, DARK, GLOW, 0.9, 0.45)
			block(head, W, { 1.35 * s, 23.75, 3.6 }, { 1.6, 0.5, 0.8 }, BARK_DARK, nil, 0, 0, 0.3 * s)
		end
		block(head, W, { 0, 22.5, 3.6 }, { 1.0, 1.4, 1.2 }, BARK, nil, 0, 0.2)
		block(head, W, { 0.1, 21.4, 3.25 }, { 2.6, 0.45, 0.5 }, SAP, NEON, 0, 0, 0.08)
		block(head, W, { 0.1, 21.4, 3.15 }, { 2.9, 0.7, 0.4 }, DARK, nil, 0, 0, 0.08)
		for t = -1, 1 do
			spike(head, W, { t * 0.8, 21.75, 3.55 }, { t * 0.8, 21.15, 3.6 }, 0.35, 0.3, { 0, 0, 1 }, BARK_LIGHT)
		end
		-- Branches rising from its head into the crown.
		local crown = { 0, 30.0, 0.8 }
		for b, dir in { { 0, 1, 0 }, { 1, 0.8, 0.2 }, { -1, 0.8, 0.2 }, { 0.4, 0.8, -0.8 }, { -0.4, 0.8, 0.8 } } do
			local d = vnorm(dir)
			local from = { d[1] * 1.2, 25.0, 0.6 + d[3] }
			local to = vadd(from, vscale(d, 4.6))
			Common.branch(head, { from, vlerp(from, to, 0.5), to }, 1.0, BARK_DARK)
			if b > 1 then
				Kit.egg(head, vlerp(from, to, 0.55), { 0.7, 0.7, 0.7 }, nil, SAP, NEON)
			end
		end
		-- The crown: masses of leaf, in blossom.
		Common.foliage(head, crown, { 6.2, 3.2, 4.0 }, 26, { LEAF_DARK, LEAF, LEAF_LIGHT, LEAF }, 1)
		Common.foliage(head, vadd(crown, { 4.2, -0.6, 0.2 }), { 3.2, 2.4, 2.8 }, 10, { LEAF_DARK, LEAF, LEAF_LIGHT }, 2)
		Common.foliage(
			head,
			vadd(crown, { -4.2, -0.6, 0.2 }),
			{ 3.2, 2.4, 2.8 },
			10,
			{ LEAF_DARK, LEAF_LIGHT, LEAF },
			3
		)
		Common.foliage(head, vadd(crown, { 0, 2.6, 0 }), { 3.6, 2.0, 3.0 }, 10, { LEAF, LEAF_LIGHT, LEAF_DARK }, 4)
		for f = 1, 9 do
			local a = f / 9 * math.pi * 2
			local p =
				vadd(crown, { 6.0 * math.cos(a) * 0.9, 1.2 + Kit.noise({ f, 2, 9 }) * 2, 3.6 * math.sin(a) * 0.9 })
			local normal = vnorm({ math.cos(a), 0.9, math.sin(a) })
			Common.flower(head, p, normal, 5, 0.9, 0.6, if f % 2 == 0 then BLOSSOM else BLOSSOM_DEEP, SAP, f)
		end

		-- Arms: mossy shoulders, long branching arms of bark, and hands of twigs.
		pet:limbPair("LeftArm", "RightArm", { 6.0, 19.6, 0.2 }, function(arm)
			Segmented.boulder(arm, W, { 6.6, 19.8, 0.2 }, { 2.4, 2.2, 2.4 }, 4, 9, style(0.6, 5))
			Common.tuft(
				arm,
				{ 6.8, 22.0, 0.2 },
				{ 0.4, 1, -0.2 },
				{ 0, 0, 1 },
				4,
				0.7,
				1.4,
				0.7,
				{ 1, 0, 0 },
				{ MOSS, MOSS_DARK },
				6
			)
			Segmented.pillar(arm, W, { 7.2, 18.4, 0.3 }, { 8.6, 13.4, 0.8 }, 1.8, 1.6, 2, 8, style(0.5, 6))
			sprig(arm, { 8.6, 16.6, 0.6 }, { 1, 0.6, -0.2 }, 2.4, 1)
		end)
		pet:limbPair("LeftForearm", "RightForearm", { 8.6, 13.4, 0.8 }, function(forearm)
			Segmented.pillar(forearm, W, { 8.6, 13.4, 0.8 }, { 9.4, 7.8, 2.0 }, 1.7, 1.5, 3, 8, style(0.5, 7))
			Kit.egg(forearm, { 10.2, 11.4, 1.6 }, { 0.8, 0.8, 0.8 }, nil, SAP, NEON)
			sprig(forearm, { 10.0, 11.0, 1.0 }, { 1, 0.2, -0.4 }, 2.2, 2)
			-- Twig fingers, splayed, glowing at their tips.
			local wrist = { 9.5, 7.6, 2.1 }
			for f, dir in { { 0.5, -1, 0.6 }, { 0.1, -1, 0.9 }, { -0.3, -1, 0.7 }, { -0.6, -0.8, 0.1 } } do
				local d = vnorm(dir)
				local mid = vadd(wrist, vscale(d, 1.6))
				local tip = vadd(mid, vscale(vnorm(vadd(d, { 0, 0.4, 0.3 })), 1.4 - f * 0.1))
				Common.branch(forearm, { wrist, mid, tip }, 0.55, BARK_DARK, GLOW, NEON)
			end
		end, "LeftArm")

		-- Legs of bark, flaring into roots that spread over the ground.
		pet:limbPair("LeftLeg", "RightLeg", { 3.0, 9.0, 0 }, function(leg)
			Segmented.pillar(leg, W, { 3.0, 9.0, 0 }, { 3.2, 4.6, 0.2 }, 2.4, 2.2, 2, 10, style(0.55, 8))
		end)
		pet:limbPair("LeftShin", "RightShin", { 3.2, 4.6, 0.2 }, function(shin)
			Segmented.pillar(shin, W, { 3.2, 4.6, 0.2 }, { 3.3, 1.0, 0.4 }, 2.2, 2.7, 2, 10, style(0.55, 9))
			for r, dir in { { 1, 0, 0.5 }, { 0.3, 0, 1 }, { -0.4, 0, 1 }, { 1, 0, -0.6 }, { -0.2, 0, -1 } } do
				local d = vnorm(dir)
				local from = vadd({ 3.3, 1.4, 0.4 }, vscale(d, 1.8))
				local mid = vadd(from, vadd(vscale(d, 1.8), { 0, -0.8, 0 }))
				local tip = vadd(mid, vadd(vscale(d, 1.6 - r * 0.1), { 0, -0.5, 0 }))
				Common.branch(shin, { from, mid, tip }, 1.0, BARK_DARK)
			end
		end, "LeftLeg")

		pet:light(GLOW, 2.4, 26)
		pet:particles("Fireflies", rgb(190, 255, 120), 18)
		pet:aura(rgb(80, 220, 90), rgb(220, 255, 170))
		pet:seat(0, 22.4, -2.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Squirrel, new look: a rust-red squirrel with a cream belly and cheeks, tufted ears, big bright eyes, an acorn held
-- to its chest, and a huge bushy tail curling up over its back, a leaf glowing at its tip.

Forest.SquirrelNew = {
	name = "Squirrel (new look)",
	newLookOf = "Squirrel",
	trueWedges = true,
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
-- Bunny, new look: a soft white bunny with long ears, pink inside, a pink nose, big bright eyes, a crown of little
-- flowers between its ears, big back feet, and a cotton tail.

Forest.BunnyNew = {
	name = "Bunny (new look)",
	newLookOf = "Bunny",
	trueWedges = true,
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
-- Hedgehog, new look: a plump, round hedgehog under a dome of quills laid in neat rows like shingles, banded in
-- browns and tipped with cream, bristling out a little. A soft cream face narrowing to a long pointed snout with a
-- shiny black nose, bright black eyes with a glint, fluffy cheeks with pink blush, little round ears, pink paws, and
-- an acorn and an orange oak leaf caught on its spines.

Forest.HedgehogNew = {
	name = "Hedgehog (new look)",
	newLookOf = "Hedgehog",
	trueWedges = true,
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

-- Fox, new look: a sleek orange fox with a white chest, cheeks and tail tip, black socks and ear tips, a long
-- muzzle, bright amber eyes, a little glowing leaf mark on its brow, and a great bushy tail.

Forest.FoxNew = {
	name = "Fox (new look)",
	newLookOf = "Fox",
	trueWedges = true,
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
-- Owl, new look: a plump brown owl in layered feathers, its chest pale and barred, a round face of soft feathers
-- with huge glowing amber eyes and a hooked beak, tufted ears, folded wings barred in brown, a fan of tail feathers,
-- and yellow talons.

Forest.OwlNew = {
	name = "Owl (new look)",
	newLookOf = "Owl",
	trueWedges = true,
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
-- Bear, new look: the old bear's build and temper in the new style. A massive brown bear with a great hump over its
-- shoulders under a grizzled, silver-tipped mane, a deep chest and a heavy rump, moss growing over its back with four
-- glowing teal mushrooms in it, three glowing claw-mark runes raked across each shoulder, a broad head held low
-- with round ears, small deep-set amber eyes under a scowling brow, an open snarling mouth with fangs, teeth and a
-- tongue, dark lower legs and long pale claws.

Forest.BearNew = {
	name = "Bear (new look)",
	newLookOf = "Bear",
	trueWedges = true,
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
