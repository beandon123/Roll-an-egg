--!strict
-- The Jungle's pets: the Poison Dart Frog, Giant Leafcutter Ant, Giant Centipede, Hercules Beetle, Titan Anaconda,
-- Mantis Empress, Vine Hydra and Eclipse Jaguar. (The Jade Temple Guardian, once the Jungle's, moved to the Golem Egg
-- and is drawn in PetModels/Golems.) See PetModels/Designs for the style they are drawn in.

local Kit = require(script.Parent.Kit)
local Segmented = require(script.Parent.Segmented)
local Common = require(script.Parent.Common)
local PetAnimations = require(script.Parent.Parent.PetAnimations)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb
type Frame = Segmented.Frame
type Tile = Segmented.Tile

local rgb = Kit.rgb
local NEON = Kit.NEON
local vadd = Kit.vadd
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm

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

local Jungle: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Poison Dart Frog: a plump, glossy frog of bright blue, rounded over its back with a shine along the top,
-- deep cobalt legs, black spots all over it and a few that glow, big bulging black eyes with a glint, a wide mouth
-- running round its face, a pale throat, little nostrils, and long splayed fingers and toes ending in round pads.

Jungle.PoisonDartFrog = {
	name = "Poison Dart Frog",
	skeleton = "LowSlung",
	gait = "Hop",
	scale = 1,
	draw = function(pet)
		local BLUE = rgb(30, 110, 240)
		local LIGHT = rgb(110, 184, 255)
		local LEG = rgb(22, 70, 196)
		local BELLY = rgb(176, 214, 255)
		local BLACK = rgb(16, 18, 30)
		local GLOW = rgb(120, 255, 255)
		local PAD = rgb(150, 200, 255)
		local WHITE = rgb(255, 255, 255)

		-- A plump body, rounded over the back with a shine along its top.
		local body = pet:limb("Body", { 0, 2.0, -0.2 })
		block(body, W, { 0, 2.1, -0.3 }, { 3.6, 2.4, 4.2 }, BLUE)
		block(body, W, { 0, 1.95, -0.3 }, { 4.0, 1.6, 3.6 }, BLUE)
		block(body, W, { 0, 3.0, -0.3 }, { 3.0, 0.8, 4.0 }, BLUE)
		block(body, W, { 0, 3.45, -0.1 }, { 2.2, 0.2, 3.0 }, LIGHT)
		block(body, W, { 0, 2.2, -2.3 }, { 3.0, 2.0, 1.2 }, BLUE)
		block(body, W, { 0, 0.95, -0.2 }, { 3.0, 0.5, 3.6 }, BELLY)
		-- Black spots all over, a few of them glowing.
		for k, p in
			{
				{ 0.6, 3.58, 0.8, 0.7, 0.6 },
				{ -0.5, 3.58, 0.1, 0.6, 0.8 },
				{ 0.3, 3.58, -0.9, 0.8, 0.6 },
				{ -0.7, 3.58, -1.3, 0.5, 0.5 },
				{ 1.3, 3.43, -0.4, 0.4, 0.7 },
				{ -1.3, 3.43, 0.9, 0.4, 0.5 },
				{ 1.25, 3.43, -1.9, 0.4, 0.4 },
			}
		do
			local glow = k == 3 or k == 6
			block(
				body,
				W,
				{ p[1], p[2], p[3] },
				{ p[4], 0.12, p[5] },
				if glow then GLOW else BLACK,
				if glow then NEON else nil
			)
		end
		for k, p in { { 1, 2.2, 0.6 }, { -1, 1.9, -0.8 }, { 1, 1.8, -1.4 }, { -1, 2.4, 1.0 }, { 1, 2.5, -0.4 } } do
			local glow = k == 3
			block(
				body,
				W,
				{ 2.04 * p[1], p[2], p[3] },
				{ 0.1, 0.45, 0.55 },
				if glow then GLOW else BLACK,
				if glow then NEON else nil
			)
		end

		-- A broad head: a wide mouth running round it, a pale throat, nostrils, and great bulging eyes.
		local head = pet:limb("Head", { 0, 2.3, 1.6 })
		block(head, W, { 0, 2.4, 2.5 }, { 3.4, 1.6, 2.2 }, BLUE)
		block(head, W, { 0, 2.2, 3.85 }, { 2.6, 1.1, 0.7 }, BLUE)
		block(head, W, { 0, 3.25, 2.3 }, { 2.4, 0.3, 1.6 }, LIGHT)
		block(head, W, { 0, 1.85, 2.8 }, { 3.45, 0.1, 2.9 }, BLACK)
		block(head, W, { 0, 1.55, 2.6 }, { 2.8, 0.4, 2.0 }, BELLY)
		block(head, W, { 0.2, 3.42, 2.0 }, { 0.5, 0.12, 0.45 }, BLACK)
		for _, s in { 1, -1 } do
			block(head, W, { 0.45 * s, 2.6, 4.22 }, { 0.18, 0.12, 0.08 }, BLACK)
			block(head, W, { 1.25 * s, 3.35, 2.4 }, { 1.1, 1.0, 1.2 }, BLUE)
			Kit.egg(head, { 1.35 * s, 3.55, 2.55 }, { 1.05, 1.05, 1.05 }, nil, BLACK)
			block(head, W, { 1.62 * s, 3.86, 2.86 }, { 0.22, 0.22, 0.22 }, WHITE, NEON)
			block(head, W, { 1.2 * s, 4.0, 2.35 }, { 0.9, 0.2, 0.8 }, LEG)
		end

		-- Splayed fingers and toes, each ending in a round pad (some glowing).
		local function digits(limb: Limb, at: Vec, dirs: { { number } }, long: number)
			for k, d in dirs do
				local tip = vadd(at, { d[1] * long, -0.02, d[2] * long })
				seg(limb, W, at, tip, 0.22, 0.2, LEG, nil, nil, 0.1)
				local glow = k == 2
				block(
					limb,
					W,
					vadd(tip, { 0, 0.04, 0 }),
					{ 0.36, 0.26, 0.36 },
					if glow then GLOW else PAD,
					if glow then NEON else nil
				)
			end
		end
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.5, 1.8, 1.6 }, function(leg)
			seg(leg, W, { 1.5, 1.8, 1.6 }, { 2.2, 1.1, 2.1 }, 0.75, 0.75, LEG, nil, nil, 0.3)
			seg(leg, W, { 2.2, 1.1, 2.1 }, { 2.4, 0.3, 2.5 }, 0.65, 0.65, LEG, nil, { 0, 0, 1 }, 0.3)
			Kit.egg(leg, { 1.95, 1.62, 1.85 }, { 0.42, 0.42, 0.42 }, nil, BLACK)
			digits(leg, { 2.4, 0.15, 2.5 }, { { -0.5, 0.6 }, { 0.1, 0.8 }, { 0.6, 0.5 }, { 0.8, -0.1 } }, 0.8)
		end)
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 1.6, 1.9, -1.5 }, function(leg)
			seg(leg, W, { 1.6, 1.9, -1.5 }, { 2.9, 1.5, -0.6 }, 1.2, 1.2, LEG, nil, nil, 0.4)
			seg(leg, W, { 2.9, 1.5, -0.6 }, { 2.5, 0.7, -2.4 }, 0.9, 0.9, LEG, nil, nil, 0.4)
			seg(leg, W, { 2.5, 0.45, -2.4 }, { 2.7, 0.3, -1.5 }, 0.7, 0.5, LEG, nil, nil, 0.3)
			Kit.egg(leg, { 2.3, 2.15, -1.05 }, { 0.5, 0.42, 0.5 }, nil, BLACK)
			Kit.egg(leg, { 2.75, 1.6, -1.75 }, { 0.42, 0.42, 0.42 }, nil, BLACK)
			digits(leg, { 2.7, 0.15, -1.5 }, { { -0.4, 0.9 }, { 0.2, 1.0 }, { 0.7, 0.7 }, { 1.0, 0.1 } }, 1.0)
		end)

		-- Its round rump.
		local tail = pet:limb("Tail", { 0, 1.9, -2.6 })
		block(tail, W, { 0, 1.9, -2.95 }, { 1.8, 1.3, 0.7 }, BLUE)
		block(tail, W, { 0.4, 2.2, -3.32 }, { 0.5, 0.45, 0.1 }, BLACK)
		pet:seat(0, 3.9, -0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Giant Leafcutter Ant: a glossy red-brown ant (the owner asked for its leaf to go) with great jagged
-- mandibles, a ridged brow over shining black eyes, long elbowed antennae, spined shoulders and six jointed legs.

Jungle.GiantLeafcutterAnt = {
	name = "Giant Leafcutter Ant",
	skeleton = "ManyLegged",
	scale = 1.2,
	draw = function(pet)
		local RED = rgb(168, 66, 30)
		local TOP = rgb(204, 98, 46)
		local DARK = rgb(86, 32, 16)
		local EYE = rgb(20, 14, 12)
		local SHINE = rgb(255, 255, 255)

		local body = pet:limb("Body", { 0, 2.8, 0 })
		local thorax = chain(
			body,
			W,
			{ { 0, 3.0, 1.6, 1.6, 1.6 }, { 0, 2.8, -0.8, 1.4, 1.4 } },
			{ color = RED, top = TOP, belly = DARK }
		)
		for _, s in { 1, -1 } do
			spike(
				body,
				W,
				on(thorax[1], s * 0.4, 0.6, 0),
				on(thorax[1], s * 0.8, 1.4, 0.4),
				0.4,
				0.3,
				{ 0, 0, 1 },
				DARK
			)
		end
		local head = pet:limb("Head", { 0, 3.2, 2.0 })
		block(head, W, { 0, 3.4, 2.8 }, { 2.2, 1.9, 2.0 }, RED)
		block(head, W, { 0, 4.4, 2.7 }, { 1.6, 0.2, 1.6 }, TOP)
		block(head, W, { 0, 2.65, 3.75 }, { 1.4, 0.5, 0.3 }, DARK)
		for _, s in { 1, -1 } do
			-- Shining black eyes under a ridged brow.
			block(head, W, { 1.05 * s, 3.6, 3.1 }, { 0.3, 0.7, 0.7 }, EYE)
			block(head, W, { 1.16 * s, 3.8, 3.3 }, { 0.12, 0.16, 0.16 }, SHINE, NEON)
			block(head, W, { 0.75 * s, 4.25, 3.25 }, { 0.8, 0.3, 0.9 }, TOP, nil, 0, 0, 0.3 * s)
			-- Great jagged mandibles, curving in to meet in front.
			seg(head, W, { 0.65 * s, 2.75, 3.5 }, { 0.75 * s, 2.65, 4.5 }, 0.42, 0.34, DARK, nil, nil, 0.2)
			seg(head, W, { 0.75 * s, 2.65, 4.5 }, { 0.2 * s, 2.6, 5.1 }, 0.36, 0.3, DARK, nil, nil, 0.15)
			for _, t in { 0.3, 0.7 } do
				local root = vlerp({ 0.75 * s, 2.65, 4.5 }, { 0.2 * s, 2.6, 5.1 }, t)
				spike(head, W, root, vadd(root, { -0.25 * s, 0, -0.3 }), 0.22, 0.2, { 0, 1, 0 }, DARK)
			end
			-- Long elbowed antennae.
			local a, b, c = { 0.5 * s, 4.2, 3.4 }, { 1.0 * s, 5.4, 4.0 }, { 1.6 * s, 6.0, 5.0 }
			seg(head, W, a, b, 0.2, 0.2, DARK, nil, nil, 0.1)
			seg(head, W, b, c, 0.18, 0.18, DARK, nil, nil, 0.1)
			block(head, W, c, { 0.26, 0.26, 0.26 }, DARK)
		end
		local tail = pet:limb("Tail", { 0, 2.8, -1.2 })
		local gaster = chain(tail, W, {
			{ 0, 2.9, -1.2, 1.2, 1.2 },
			{ 0, 3.2, -2.2, 2.6, 2.4 },
			{ 0, 3.4, -4.6, 2.9, 2.7 },
			{ 0, 3.1, -6.0, 1.6, 1.6 },
		}, { color = RED, top = TOP, belly = DARK, stripe = DARK, glow = Common.SOLID })
		Common.scutes(tail, gaster, DARK, function(i)
			return i == 2
		end)
		local function leg(name: string, hip: Vec, knee: Vec, foot: Vec)
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), hip, function(limb)
				Common.insectLeg(limb, { hip, knee, foot }, 0.4, RED, DARK, DARK)
			end)
		end
		leg("FrontLeftLeg", { 0.6, 2.8, 1.4 }, { 2.0, 3.6, 2.6 }, { 3.0, 0.2, 3.6 })
		leg("MiddleLeftLeg", { 0.7, 2.6, 0.2 }, { 2.4, 3.4, 0.4 }, { 3.6, 0.2, 0.6 })
		leg("BackLeftLeg", { 0.7, 2.6, -0.8 }, { 2.4, 3.4, -2.2 }, { 3.4, 0.2, -3.6 })
		pet:seat(0, 4.8, -3.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Giant Centipede: a long body of armoured plates, each one clearly its own: plates of red in two tones
-- with a glossy orange top and a dark band across the back of each, dark joints between them, a gold stripe down
-- its spine, glowing turquoise spots down its sides, a pair of legs to every plate in yellow and orange by turns, a
-- flat red head with long gold antennae and glowing eyes, venom claws glowing at their points, and two long feelers
-- trailing from its tail. Its body ripples as it crawls.

Jungle.GiantCentipede = {
	name = "Giant Centipede",
	skeleton = "Serpent",
	gait = "Crawl",
	scale = 1,
	draw = function(pet)
		local PLATES = { rgb(196, 52, 34), rgb(166, 38, 30) }
		local TOP = rgb(236, 104, 52)
		local BAND = rgb(28, 22, 44)
		local JOINT = rgb(48, 30, 36)
		local UNDER = rgb(120, 60, 40)
		local STRIPE = rgb(255, 196, 64)
		local LEGS = { rgb(255, 204, 64), rgb(240, 128, 40) }
		local LEG_DARK = rgb(120, 50, 20)
		local SPOT = rgb(90, 240, 255)
		local EYE = rgb(255, 220, 80)
		local FANG = rgb(30, 20, 26)

		-- The path its body follows, swaying from side to side.
		local function at(z: number): Vec
			return { 0.9 * math.sin(z * 0.28), 1.5 + 0.1 * math.sin(z * 0.5), z }
		end
		-- Plates from `z0` back to `z1`, every 1.7 studs, `w` wide, each with a pair of legs, a dark joint behind it.
		local function plates(limb: Limb, z0: number, z1: number, w0: number, w1: number)
			local count = math.max(1, math.floor((z0 - z1) / 1.7 + 0.5))
			for k = 0, count - 1 do
				local za, zb = z0 - (z0 - z1) * k / count, z0 - (z0 - z1) * (k + 1) / count
				local w = w0 + (w1 - w0) * (k + 0.5) / count
				local n = math.floor(-za / 1.7 + 0.5) % 2 + 1
				local a, b = at(za - 0.2), at(zb + 0.2)
				local plate = chain(limb, W, { { a[1], a[2], a[3], w, 1.2 }, { b[1], b[2], b[3], w, 1.2 } }, {
					color = PLATES[n],
					top = TOP,
					belly = UNDER,
				})[1]
				local axes, long = plate[2], plate[3][3]
				-- A dark band across the back of the plate, a gold stripe down its middle, and the joint behind it.
				limb:part(on(plate, 0, 0.03, long * 0.5 + 0.01), { w + 0.1, 1.42, 0.3 }, axes, BAND)
				limb:part(on(plate, 0, 0.72, -0.1), { 0.4, 0.1, long * 0.66 }, axes, STRIPE)
				seg(limb, W, at(zb + 0.3), at(zb - 0.3), w * 0.74, 0.96, JOINT)
				for _, s in { 1, -1 } do
					limb:part(on(plate, s * (w * 0.5 + 0.02), 0, -0.1), { 0.12, 0.44, 0.5 }, axes, SPOT, NEON)
					local hip = on(plate, s * w * 0.45, -0.1, 0)
					local knee = vadd(hip, vadd(vscale(axes[1], s * w * 0.55), { 0, 0.7, 0 }))
					local foot = { knee[1] + s * w * 0.35, 0.05, knee[3] + 0.3 }
					seg(limb, W, hip, knee, 0.32, 0.32, LEGS[n], nil, nil, 0.15)
					block(limb, W, knee, { 0.4, 0.4, 0.4 }, LEG_DARK)
					seg(limb, W, knee, foot, 0.27, 0.27, LEGS[n], nil, nil, 0.12)
					Kit.taper(limb, foot, vadd(foot, { s * 0.2, -0.05, 0.4 }), 0.24, 0.2, { 0, 1, 0 }, LEG_DARK)
				end
			end
		end

		local body = pet:limb("Body", { 0, 1.6, 0.7 })
		plates(body, 1.6, -3.6, 3.0, 3.2)
		local head = pet:limb("Head", { 0, 1.7, 1.2 })
		block(head, W, { 0, 1.8, 2.4 }, { 2.8, 0.9, 1.8 }, PLATES[1])
		block(head, W, { 0, 2.3, 2.4 }, { 2.2, 0.2, 1.4 }, TOP)
		block(head, W, { 0, 1.85, 1.62 }, { 2.9, 1.0, 0.3 }, BAND)
		block(head, W, { 0, 2.42, 2.2 }, { 0.36, 0.1, 1.0 }, STRIPE)
		for _, s in { 1, -1 } do
			block(head, W, { 0.9 * s, 2.32, 3.0 }, { 0.4, 0.14, 0.3 }, EYE, NEON)
			local a, b, c = { 0.6 * s, 2.0, 3.2 }, { 1.6 * s, 3.6, 4.6 }, { 2.8 * s, 4.6, 5.4 }
			seg(head, W, a, b, 0.2, 0.2, STRIPE, nil, nil, 0.1)
			seg(head, W, b, c, 0.16, 0.16, STRIPE, nil, nil, 0.1)
		end
		pet:limbPair("LeftFin", "RightFin", { 0.8, 1.5, 2.6 }, function(fin)
			seg(fin, W, { 0.8, 1.5, 2.6 }, { 1.2, 1.1, 3.6 }, 0.42, 0.42, FANG, nil, nil, 0.2)
			Kit.taper(fin, { 1.2, 1.1, 3.5 }, { 0.3, 1.0, 4.6 }, 0.4, 0.34, { 0, 1, 0 }, EYE, NEON)
		end)
		local s1 = pet:limb("Segment1", { at(-3.6)[1], 1.5, -3.6 })
		plates(s1, -3.6, -7.9, 3.2, 3.1)
		local s2 = pet:limb("Segment2", { at(-7.9)[1], 1.5, -7.9 }, "Segment1")
		plates(s2, -7.9, -11.9, 3.1, 2.8)
		local tail = pet:limb("Tail", { at(-11.9)[1], 1.5, -11.9 }, "Segment2")
		plates(tail, -11.9, -19.0, 2.8, 1.8)
		local last = at(-19.0)
		for _, s in { 1, -1 } do
			local a = vadd(last, { 0.5 * s, 0.1, 0 })
			local b = vadd(a, { 1.2 * s, 0.6, -2.4 })
			local c = vadd(b, { 0.6 * s, 0.2, -1.8 })
			seg(tail, W, a, b, 0.24, 0.24, LEGS[1], nil, nil, 0.1)
			seg(tail, W, b, c, 0.2, 0.2, LEGS[2], nil, nil, 0.1)
		end
		pet:seat(0, 2.6, -1.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Hercules Beetle: a great beetle with a glossy black head and shoulders, a huge horn sweeping forward over
-- its head from its shoulders (golden hair beneath it) and a second horn curving up to meet it, a rounded shell of
-- olive-gold plates spotted in black with a seam of green light, small glowing eyes, and six spiny black legs.

Jungle.HerculesBeetle = {
	name = "Hercules Beetle",
	skeleton = "ManyLegged",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local BLACK = rgb(22, 22, 28)
		local SHINE = rgb(64, 64, 78)
		local OLIVE = rgb(176, 164, 72)
		local OLIVE_TOP = rgb(206, 194, 104)
		local OLIVE_DARK = rgb(124, 112, 44)
		local SPOT = rgb(28, 26, 20)
		local GLOW = rgb(140, 255, 80)
		local HAIR = rgb(214, 160, 64)

		local body = pet:limb("Body", { 0, 5.0, 0 })
		block(body, W, { 0, 5.6, 2.6 }, { 6.0, 3.8, 4.6 }, BLACK)
		block(body, W, { 0, 7.55, 2.4 }, { 4.8, 0.3, 3.8 }, SHINE)
		-- The great horn from its shoulders, golden hair along its underside, teeth along it.
		local horn = { { 0, 6.6, 3.6 }, { 0, 8.8, 7.0 }, { 0, 8.8, 10.6 }, { 0, 7.6, 13.6 }, { 0, 6.4, 14.6 } }
		Common.branch(body, horn, 1.6, BLACK, SHINE)
		for k = 2, 3 do
			Common.tuft(
				body,
				vadd(vlerp(horn[k], horn[k + 1], 0.5), { 0, -0.6, 0 }),
				{ 0, -1, 0 },
				{ 0, 0, 1 },
				3,
				0.4,
				0.9,
				0.35,
				{ 1, 0, 0 },
				{ HAIR },
				k
			)
			spike(body, W, vadd(horn[k], { 0, -0.5, 0 }), vadd(horn[k], { 0, -1.3, 0.3 }), 0.5, 0.4, { 1, 0, 0 }, BLACK)
		end
		-- The shell, rounded plates with green light at the seams, spotted in black.
		local tail = pet:limb("Tail", { 0, 5.4, 0.4 })
		Segmented.boulder(tail, W, { 0, 5.4, -4.4 }, { 4.8, 3.4, 6.2 }, 5, 12, {
			thick = 0.7,
			gap = 0.14,
			core = rgb(80, 150, 40),
			seed = 3,
			pick = function(t: Tile): (Color?, string?)
				if Kit.noise({ math.floor(t.at[1]), math.floor(t.at[3]), 3 }) > 0.82 then
					return SPOT, nil
				elseif t.normal[2] > 0.6 then
					return OLIVE_TOP, nil
				elseif t.normal[2] < -0.4 then
					return OLIVE_DARK, nil
				end
				return OLIVE, nil
			end,
		})
		seg(tail, W, { 0, 8.85, 1.0 }, { 0, 8.85, -9.6 }, 0.3, 0.3, GLOW, NEON, nil, 0.2)
		-- The head, small under the great horn, a second horn curving up from it.
		local head = pet:limb("Head", { 0, 5.0, 4.8 })
		block(head, W, { 0, 4.6, 5.8 }, { 3.2, 2.4, 2.6 }, BLACK)
		Common.branch(head, { { 0, 4.6, 6.8 }, { 0, 5.2, 9.6 }, { 0, 6.4, 11.6 }, { 0, 7.4, 12.4 } }, 1.2, BLACK, SHINE)
		for _, s in { 1, -1 } do
			block(head, W, { 1.6 * s, 5.0, 6.4 }, { 0.2, 0.5, 0.6 }, GLOW, NEON)
			seg(head, W, { 1.2 * s, 4.0, 7.0 }, { 1.8 * s, 3.8, 8.2 }, 0.16, 0.16, SHINE, nil, nil, 0.1)
		end
		local function leg(name: string, points: { Vec })
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), points[1], function(limb)
				Common.insectLeg(limb, points, 0.9, BLACK, SHINE, BLACK)
				for t = 0.35, 0.8, 0.22 do
					local p = vlerp(points[2], points[3], t)
					spike(limb, W, p, vadd(p, { 0.5, 0.2, 0 }), 0.3, 0.26, { 0, 1, 0 }, SHINE)
				end
			end)
		end
		leg("FrontLeftLeg", { { 2.6, 4.6, 3.6 }, { 5.4, 5.8, 6.0 }, { 7.2, 0.3, 8.4 } })
		leg("MiddleLeftLeg", { { 2.8, 4.4, 0.4 }, { 6.6, 5.6, 0.8 }, { 8.6, 0.3, 1.0 } })
		leg("BackLeftLeg", { { 2.8, 4.4, -2.6 }, { 6.2, 5.6, -5.4 }, { 8.0, 0.3, -8.6 } })

		pet:light(GLOW, 1.6, 18)
		pet:particles("Sparkles", rgb(200, 255, 140), 10)
		pet:aura(rgb(120, 220, 60), rgb(240, 220, 120))
		pet:seat(0, 9.4, -3.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Titan Anaconda: a colossal anaconda lying in great coils, its neck rearing up: olive scales ringed in
-- black, spots glowing gold down its sides, a pale banded belly, moss and ferns growing on its coils, a broad heavy
-- head with glowing slit eyes and a glowing orange stripe back from each, and a forked tongue. The coils open into an
-- S as it slithers (PetAnimations.SNAKE_COIL).

Jungle.TitanAnaconda = {
	name = "Titan Anaconda",
	skeleton = "Snake",
	gait = "Slither",
	scale = 1,
	draw = function(pet)
		local OLIVE = rgb(112, 128, 58)
		local OLIVE_TOP = rgb(148, 164, 82)
		local BELLY = rgb(226, 210, 136)
		local RING = rgb(30, 32, 24)
		local GOLD = rgb(255, 196, 60)
		local MOSS = rgb(72, 144, 60)
		local MOSS_DARK = rgb(48, 106, 42)
		local FERN = rgb(80, 160, 64)
		local STRIPE = rgb(255, 140, 40)
		local EYE = rgb(255, 196, 40)
		local TONGUE = rgb(214, 40, 56)
		local DARK = rgb(20, 22, 16)
		local style = { color = OLIVE, top = OLIVE_TOP, belly = BELLY, stripe = RING, stripes = 2, glow = Common.SOLID }

		-- Gold spots glowing down both sides of a stretch, moss on its back here and there, ferns sprouting.
		local function scales(limb: Limb, blocks: { Common.ChainBlock }, seed: number)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				for _, s in { 1, -1 } do
					for d = 0, 1 do
						limb:part(
							on(b, s * (size[1] * 0.5 + 0.02), -size[2] * 0.12, (d - 0.5) * size[3] * 0.5),
							{ 0.16, 0.6, 0.6 },
							axes,
							GOLD,
							NEON
						)
					end
				end
				if Kit.noise({ seed, i, 2 }) > 0.4 then
					Common.tuft(
						limb,
						on(b, 0, size[2] * 0.45, 0),
						{ 0, 1, 0.3 },
						axes[1],
						3,
						size[1] * 0.2,
						size[2] * 0.4,
						0.6,
						axes[3],
						{ MOSS, MOSS_DARK },
						seed + i
					)
					Common.leaf(
						limb,
						on(b, size[1] * 0.25, size[2] * 0.45, 0),
						vadd(on(b, size[1] * 0.25, size[2] * 0.45, 0), vadd(vscale(axes[1], 1.4), { 0, 1.6, 0 })),
						0.9,
						axes[3],
						FERN
					)
				end
			end
		end

		-- The coils, each length straight, joined to the next at an angle, lying on the ground.
		local LENGTH = 5.2
		local RADII = { 2.7, 2.65, 2.5, 2.3, 2.1, 1.85, 1.55, 1.2, 0.55 }
		local joints = { { 0, RADII[1], -1.8 } }
		for k, heading in PetAnimations.SNAKE_COIL do
			local last = joints[k]
			joints[k + 1] = { last[1] + math.sin(heading) * LENGTH, RADII[k + 1], last[3] + math.cos(heading) * LENGTH }
		end

		-- The neck, rearing from the front of the coils.
		local body = pet:limb("Body", joints[1])
		local neck = chain(body, W, {
			{ 0, 13.0, 6.4, 3.2, 3.2 },
			{ 0, 10.4, 5.6, 3.8, 3.8 },
			{ 0, 6.8, 4.2, 4.3, 4.3 },
			{ 0, 3.4, 1.8, 4.8, 4.6 },
			{ 0, 2.8, -1.8, 5.4, 4.9 },
		}, {
			color = OLIVE,
			top = OLIVE_TOP,
			belly = BELLY,
			stripe = RING,
			stripes = 2,
			glow = Common.SOLID,
			dorsal = { 0, 0.5, -1 },
		})
		scales(body, neck, 1)
		local parent = "Body"
		for k, name in { "Segment1", "Segment2", "Segment3", "Segment4", "Segment5", "Segment6", "Segment7", "Tail" } do
			local limb = pet:limb(name, joints[k], parent)
			local a, b = joints[k], joints[k + 1]
			local blocks = chain(limb, W, {
				{ a[1], a[2], a[3], RADII[k] * 2, RADII[k] * 1.8 },
				{ b[1], b[2], b[3], RADII[k + 1] * 2, RADII[k + 1] * 1.8 },
			}, style)
			scales(limb, blocks, k * 7)
			parent = name
		end

		-- The head: broad and heavy, glowing slit eyes with a glowing orange stripe back from each, a forked tongue.
		local head = pet:limb("Head", { 0, 13.0, 6.4 })
		local H = frame({ 0, 13.8, 8.0 }, 0, -0.06)
		block(head, H, { 0, 0, 0 }, { 4.4, 2.6, 4.6 }, OLIVE)
		block(head, H, { 0, 1.4, -0.1 }, { 3.4, 0.3, 4.0 }, OLIVE_TOP)
		block(head, H, { 0, -0.3, 3.2 }, { 3.2, 2.0, 2.4 }, OLIVE)
		block(head, H, { 0, 0.82, 3.0 }, { 2.4, 0.3, 2.0 }, OLIVE_TOP)
		block(head, H, { 0, -1.36, 1.6 }, { 3.6, 0.3, 5.2 }, BELLY)
		block(head, H, { 0, -0.75, 3.6 }, { 3.24, 0.12, 1.6 }, DARK)
		for _, s in { 1, -1 } do
			glare(head, frame({ 2.15 * s, 0.4, 1.0 }, -0.2 * s, 0, 0, H), s, DARK, EYE, 1.1, 0.4)
			seg(head, H, { 2.23 * s, 0.1, 0.2 }, { 2.23 * s, -0.2, -2.0 }, 0.3, 0.2, STRIPE, NEON, { s, 0, 0 })
			block(head, H, { 0.6 * s, 0.4, 4.42 }, { 0.3, 0.3, 0.1 }, DARK)
		end
		seg(head, H, { 0, -0.8, 3.8 }, { 0, -0.9, 6.4 }, 0.3, 0.16, TONGUE)
		for _, s in { 1, -1 } do
			Kit.taper(
				head,
				place(H, { 0, -0.9, 6.3 }),
				place(H, { 0.5 * s, -1.0, 7.2 }),
				0.24,
				0.16,
				{ 0, 1, 0 },
				TONGUE
			)
		end

		pet:light(GOLD, 2.4, 28)
		pet:particles("Fireflies", rgb(255, 220, 120), 12)
		pet:aura(rgb(160, 220, 80), rgb(255, 230, 140))
		pet:seat(0, 6.6, -1.8)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Mantis Empress: an orchid mantis of imperial grandeur, more than six times a player's height. Pale pink
-- and white plates trimmed in gold, petal-shaped lobes on her legs and down her sides, a gown of great petals fanning
-- from her back, her raptorial arms raised and spiked in gold, a triangular head with huge glowing jade eyes, long
-- antennae, a gold crown set with glowing jade, and a jade glow in every seam.

Jungle.MantisEmpress = {
	name = "Mantis Empress",
	skeleton = "ManyLegged",
	scale = 1,
	draw = function(pet)
		local SHELL = rgb(246, 222, 234)
		local SHELL_TOP = rgb(255, 242, 250)
		local PINK = rgb(240, 144, 194)
		local PINK_DEEP = rgb(212, 92, 162)
		local GOLD = rgb(255, 196, 60)
		local JADE = rgb(70, 255, 170)
		local DARK = rgb(70, 40, 60)
		local style = { color = SHELL, top = SHELL_TOP, belly = PINK, stripe = GOLD, glow = Common.SOLID }

		-- A petal lobe from `root` to `tip`, its face towards `up`, pink with a deeper edge.
		local function lobe(limb: Limb, root: Vec, tip: Vec, width: number, up: Vec)
			Common.leaf(limb, root, tip, width, up, PINK)
			Common.leaf(limb, vlerp(root, tip, 0.15), vlerp(root, tip, 0.85), width * 0.55, up, SHELL_TOP)
		end

		-- The thorax, rising tall to the head, gold seams, petal lobes at its sides.
		local body = pet:limb("Body", { 0, 10.5, 0 })
		local thorax = chain(body, W, {
			{ 0, 18.0, 6.2, 2.6, 2.8 },
			{ 0, 15.6, 4.4, 3.0, 3.2 },
			{ 0, 13.0, 1.8, 3.6, 3.8 },
			{ 0, 11.0, -1.6, 4.4, 4.4 },
		}, {
			color = SHELL,
			top = SHELL_TOP,
			belly = PINK,
			stripe = GOLD,
			glow = Common.SOLID,
			dorsal = { 0, 0.6, -1 },
		})
		for i, b in thorax do
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				lobe(
					body,
					on(b, s * size[1] * 0.45, 0, 0),
					vadd(on(b, s * size[1] * 0.45, 0, 0), vadd(vscale(axes[1], s * 3.0), vscale(axes[3], 1.6))),
					1.8 + i * 0.2,
					axes[2]
				)
				body:part(
					on(b, s * (size[1] * 0.5 + 0.02), size[2] * 0.2, 0),
					{ 0.14, 0.5, size[3] * 0.6 },
					axes,
					JADE,
					NEON
				)
			end
		end
		-- A collar of gold at the neck.
		body:part(thorax[1][1], { 3.6, 3.8, 0.6 }, thorax[1][2], GOLD)

		-- The head: triangular, huge glowing eyes at its corners, mouthparts, long antennae and a jeweled crown.
		local head = pet:limb("Head", { 0, 19.4, 6.8 })
		local H = frame({ 0, 20.6, 7.8 }, 0, -0.2)
		block(head, H, { 0, 0.2, 0 }, { 5.4, 2.2, 2.4 }, SHELL)
		block(head, H, { 0, -1.0, 0.4 }, { 3.0, 2.0, 2.0 }, SHELL)
		block(head, H, { 0, -2.2, 0.8 }, { 1.4, 1.4, 1.4 }, PINK)
		block(head, H, { 0, 1.36, -0.2 }, { 4.2, 0.3, 2.0 }, SHELL_TOP)
		for _, s in { 1, -1 } do
			block(head, H, { 2.6 * s, 0.4, 0.3 }, { 1.4, 1.8, 2.0 }, JADE, NEON)
			block(head, H, { 2.9 * s, 0.5, 0.9 }, { 0.5, 0.5, 0.5 }, DARK)
			local a = place(H, { 0.5 * s, 1.4, 0.8 })
			local b = vadd(a, { 1.4 * s, 3.6, 2.4 })
			local c = vadd(b, { 1.8 * s, 2.8, 3.6 })
			seg(head, W, a, b, 0.22, 0.22, DARK, nil, nil, 0.1)
			seg(head, W, b, c, 0.18, 0.18, DARK, nil, nil, 0.1)
			block(head, W, c, { 0.4, 0.4, 0.4 }, JADE, NEON)
			spike(head, H, { 0.5 * s, -2.6, 1.2 }, { 0.2 * s, -3.4, 1.8 }, 0.4, 0.3, { 1, 0, 0 }, DARK)
		end
		-- The crown: a ring of gold points set with glowing jade.
		for k = -2, 2 do
			local x = k * 0.9
			spike(head, H, { x, 1.4, 0 }, { x * 1.1, 3.0 - math.abs(k) * 0.4, -0.3 }, 0.7, 0.4, { 0, 0, 1 }, GOLD)
			block(head, H, { x, 1.8, 0.25 }, { 0.36, 0.36, 0.2 }, JADE, NEON, 0, 0, math.pi / 4)
		end
		block(head, H, { 0, 1.6, 0 }, { 4.8, 0.5, 2.2 }, GOLD)

		-- The raptorial arms, raised and folded as if in prayer, spiked in gold, petal lobes on them.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 1.6, 16.6, 5.4 }, function(arm)
			local shoulder, elbow, wrist, claw =
				{ 1.6, 16.6, 5.4 }, { 2.6, 14.0, 9.4 }, { 2.4, 19.6, 11.6 }, { 2.2, 16.4, 13.4 }
			seg(arm, W, shoulder, elbow, 1.4, 1.4, SHELL, nil, nil, 0.5)
			seg(arm, W, elbow, wrist, 1.5, 1.6, SHELL, nil, nil, 0.5)
			seg(arm, W, wrist, claw, 1.0, 1.1, SHELL, nil, nil, 0.4)
			block(arm, W, elbow, { 1.7, 1.7, 1.7 }, GOLD, nil, 0.4, 0.3, 0.2)
			for t = 0.2, 0.85, 0.16 do
				local p = vlerp(elbow, wrist, t)
				spike(arm, W, p, vadd(p, { -0.1, 0.1, 1.2 }), 0.4, 0.34, { 1, 0, 0 }, GOLD)
				local q = vlerp(wrist, claw, t)
				spike(arm, W, q, vadd(q, { -0.1, -0.6, -0.8 }), 0.34, 0.3, { 1, 0, 0 }, GOLD)
			end
			lobe(arm, vlerp(elbow, wrist, 0.3), vadd(vlerp(elbow, wrist, 0.3), { 2.6, 0.4, -1.0 }), 1.8, { 0, 0, 1 })
			spike(arm, W, claw, vadd(claw, { 0, -1.6, -0.6 }), 0.6, 0.5, { 1, 0, 0 }, JADE, NEON)
		end)
		-- Long legs, a petal lobe on each.
		local function leg(name: string, points: { Vec })
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), points[1], function(limb)
				Common.insectLeg(limb, points, 0.9, SHELL, GOLD, PINK_DEEP)
				lobe(
					limb,
					vlerp(points[2], points[3], 0.2),
					vadd(vlerp(points[2], points[3], 0.2), { 2.4, 0.6, 0 }),
					1.6,
					{ 0, 0, 1 }
				)
				lobe(
					limb,
					vlerp(points[1], points[2], 0.5),
					vadd(vlerp(points[1], points[2], 0.5), { 0.4, 2.4, -0.6 }),
					1.4,
					{ 1, 0, 0 }
				)
			end)
		end
		leg("MiddleLeftLeg", { { 2.2, 10.4, 0.8 }, { 7.6, 13.6, 3.0 }, { 10.8, 0.3, 4.8 } })
		leg("BackLeftLeg", { { 2.2, 10.2, -2.0 }, { 8.0, 13.2, -5.6 }, { 11.6, 0.3, -8.6 } })

		-- The abdomen, curling up at its end, banded in gold, and the gown of great petals fanning from her back.
		local tail = pet:limb("Tail", { 0, 10.6, -2.6 })
		local abdomen = chain(tail, W, {
			{ 0, 10.8, -2.6, 5.0, 5.2 },
			{ 0, 10.4, -7.0, 6.6, 6.0 },
			{ 0, 10.4, -11.6, 7.0, 6.2 },
			{ 0, 11.2, -15.8, 6.0, 5.4 },
			{ 0, 12.6, -19.2, 4.2, 4.0 },
			{ 0, 14.4, -21.4, 2.4, 2.4 },
		}, style)
		for i, b in abdomen do
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				lobe(
					tail,
					on(b, s * size[1] * 0.45, -size[2] * 0.1, 0),
					vadd(on(b, s * size[1] * 0.45, -size[2] * 0.1, 0), vadd(vscale(axes[1], s * 2.4), { 0, -0.8, 0 })),
					1.8,
					axes[2]
				)
				tail:part(on(b, s * (size[1] * 0.5 + 0.02), 0, 0), { 0.14, 0.4, size[3] * 0.7 }, axes, JADE, NEON)
			end
			if i == 2 or i == 3 then
				for _, s in { 1, -1 } do
					local root = on(b, s * size[1] * 0.35, size[2] * 0.4, 0)
					local tip = vadd(root, { s * 9.0, 6.0 - i, -5.0 - i })
					Common.leaf(
						tail,
						root,
						tip,
						6.0,
						vnorm({ -s * 0.3, 1, 0.2 }),
						if i == 2 then PINK else SHELL_TOP,
						JADE
					)
				end
			end
		end

		pet:light(JADE, 3.4, 44)
		pet:particles("Sparkles", rgb(255, 200, 230), 22)
		pet:aura(rgb(240, 140, 200), rgb(140, 255, 200))
		pet:seat(0, 14.0, -7.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Vine Hydra: a colossal monster grown from roots and vines. A great bulb of bark plates split by glowing
-- green light, wrapped in spiralling vines hung with leaves and glowing seed pods, orchids blooming on it, giant
-- leaves fanning round its foot, vines trailing from it, and a crown of huge red petals opening on top (where a rider
-- sits, as in a flower); three flytrap heads on long necks that wind and coil like vines, thorny and leafy, tendrils
-- dangling from them, the lobes edged in white spines and glowing red inside, each head swinging on its whole neck;
-- four root legs spreading roots over the ground; and a long thorny tail ending in a glowing bud.

-- A flytrap's two lobes, modelled straight in frame `F` (+z forward), opened wide: the upper on `upper`, the lower on
-- `lower`; each a thick green lobe with a dark ridge, glowing red inside, edged in long white spines.
local function flytrap(upper: Limb, lower: Limb, F: Frame, c: any)
	block(upper, F, { 0, -0.2, -0.4 }, { 3.4, 3.2, 3.2 }, c.dark)
	for _, lobe in { { upper, 0.38, 1 }, { lower, -0.38, -1 } } do
		local limb, pitch, side = lobe[1], lobe[2], lobe[3]
		local L = frame({ 0, -0.3, 0.4 }, 0, pitch, nil, F)
		block(limb, L, { 0, 0.4 * side, 3.0 }, { 6.2, 1.2, 6.4 }, c.vine)
		block(limb, L, { 0, 1.0 * side, 2.8 }, { 3.6, 0.3, 5.0 }, c.dark)
		block(limb, L, { 0, -0.27 * side, 3.0 }, { 5.4, 0.2, 5.6 }, c.inside, NEON)
		for k = 0, 8 do
			local a = (k / 8 - 0.5) * math.pi * 1.1
			local rim = { 3.1 * math.sin(a), 0.1 * side, 3.0 + 3.2 * math.cos(a) }
			local out = { math.sin(a), -0.55 * side, math.cos(a) }
			spike(limb, L, rim, vadd(rim, vscale(out, 2.0)), 0.36, 0.3, { 0, 1, 0 }, c.spine)
		end
	end
	Kit.egg(upper, place(F, { 0, -0.3, 3.2 }), { 1.6, 1.6, 1.6 }, nil, c.inside, NEON)
end

Jungle.VineHydra = {
	name = "Vine Hydra",
	skeleton = "ThreeHeaded",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local BARK = rgb(94, 68, 46)
		local BARK_DARK = rgb(64, 46, 34)
		local BARK_LIGHT = rgb(124, 92, 62)
		local VINE = rgb(60, 134, 50)
		local VINE_DARK = rgb(36, 92, 34)
		local VINE_LIGHT = rgb(104, 176, 74)
		local MOSS = rgb(80, 142, 54)
		local GLOW = rgb(120, 255, 110)
		local POD = rgb(200, 255, 100)
		local PETAL = rgb(222, 40, 52)
		local PETAL_DARK = rgb(170, 24, 40)
		local PETAL_GLOW = rgb(255, 100, 120)
		local ORCHID = rgb(232, 124, 232)
		local ORCHID_CORE = rgb(255, 224, 120)
		local THORN = rgb(54, 40, 28)
		local colors = {
			vine = VINE,
			dark = VINE_DARK,
			inside = rgb(255, 60, 80),
			spine = rgb(246, 246, 236),
		}
		local function bark(t: Tile): (Color?, string?)
			local n = Kit.patches(t.at, 4)
			if t.normal[2] > 0.65 then
				return if n > 0.45 then MOSS else BARK_LIGHT, nil
			elseif n < 0.32 then
				return BARK_DARK, nil
			end
			return BARK, nil
		end
		local function barkStyle(thick: number, seed: number): Segmented.RockStyle
			return { thick = thick, gap = 0.3, core = GLOW, crack = GLOW, crackShare = 0.25, seed = seed, pick = bark }
		end
		local vineStyle = { color = VINE, top = VINE_DARK, belly = VINE_LIGHT, spikes = THORN, spikeSize = 0.45 }
		-- Along a neck: leaves on alternate sides, and tendrils dangling from every other block.
		local function overgrown(limb: Limb, blocks: { Common.ChainBlock }, seed: number)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				local s = if i % 2 == 0 then 1 else -1
				local root = on(b, s * size[1] * 0.45, size[2] * 0.2, 0)
				local tip = vadd(
					root,
					vadd(
						vscale(axes[1], s * size[1] * 1.1),
						vadd(vscale(axes[2], size[2] * 0.4), vscale(axes[3], size[3] * 0.4))
					)
				)
				Common.leaf(
					limb,
					root,
					tip,
					size[2] * 0.7,
					axes[2],
					if (i + seed) % 3 == 0 then VINE_LIGHT else VINE,
					GLOW
				)
				if i % 2 == 1 then
					Common.tendril(
						limb,
						on(b, -s * size[1] * 0.4, -size[2] * 0.3, 0),
						vscale(axes[1], -s),
						size[2] * 1.4,
						0.4,
						VINE_DARK,
						VINE_LIGHT,
						seed + i
					)
				end
			end
		end

		-- The bulb, of bark plates split by glowing light.
		local body = pet:limb("Body", { 0, 14, -4 })
		local centre, r = { 0, 14.0, -4.0 }, { 9.0, 7.5, 10.0 }
		Segmented.boulder(body, W, centre, r, 7, 18, barkStyle(1.0, 1))
		local function onBulb(theta: number, phi: number, out: number): Vec
			return vadd(centre, {
				r[1] * math.cos(theta) * math.sin(phi) * out,
				r[2] * math.sin(theta) * out,
				r[3] * math.cos(theta) * math.cos(phi) * out,
			})
		end
		-- Vines spiralling up round it, hung with leaves and glowing seed pods; orchids among them; vines trailing
		-- from its flanks.
		for v = 0, 2 do
			local last: Vec? = nil
			for k = 0, 12 do
				local theta = -0.7 + k * 0.14
				local phi = v * math.pi * 2 / 3 + k * 0.42
				local p = onBulb(theta, phi, 1.06)
				if last then
					seg(body, W, last, p, 0.9, 0.9, VINE_DARK, nil, nil, 0.4)
				end
				if k % 3 == 1 then
					local out = vnorm(vadd(vnorm(vsub(p, centre)), { 0, 0.6, 0 }))
					Common.leaf(body, p, vadd(p, vscale(out, 3.2)), 1.8, { 0, 1, 0 }, VINE_LIGHT, GLOW)
				elseif k % 3 == 2 then
					Kit.egg(body, onBulb(theta, phi, 1.1), { 1.2, 1.6, 1.2 }, nil, POD, NEON)
				end
				last = p
			end
		end
		for f = 0, 5 do
			local theta, phi = 0.1 + (f % 2) * 0.35, f * math.pi / 3 + 0.5
			local p = onBulb(theta, phi, 1.04)
			Common.flower(body, p, vsub(p, centre), 5, 1.6, 1.0, ORCHID, ORCHID_CORE, f)
		end
		for t = 0, 5 do
			local phi = t * math.pi / 3 + 0.2
			local p = onBulb(0.2, phi, 1.0)
			Common.tendril(body, p, { math.sin(phi), 0, math.cos(phi) }, 6.0, 0.6, VINE_DARK, VINE_LIGHT, t)
		end
		-- Giant leaves fanning round its foot.
		for f = 0, 7 do
			local phi = f * math.pi / 4 + 0.2
			local root = onBulb(-0.55, phi, 1.0)
			local out = { math.sin(phi), 0, math.cos(phi) }
			local tip = vadd(root, vadd(vscale(out, 7.0), { 0, -3.6, 0 }))
			Common.leaf(body, root, tip, 4.2, { 0, 1, 0 }, if f % 2 == 0 then VINE else VINE_DARK, GLOW)
		end
		-- The crown of huge red petals opening on top, glowing at its heart.
		local top = { 0, 21.0, -4.0 }
		for p = 0, 6 do
			local phi = p * math.pi * 2 / 7
			local out = { math.sin(phi), 0, math.cos(phi) }
			local root = vadd(top, vscale(out, 2.2))
			local tip = vadd(root, vadd(vscale(out, 5.4), { 0, 5.2, 0 }))
			Common.leaf(
				body,
				root,
				tip,
				4.0,
				vnorm({ -out[1], 0.8, -out[3] }),
				if p % 2 == 0 then PETAL else PETAL_DARK,
				PETAL_GLOW
			)
		end
		Kit.egg(body, vadd(top, { 0, -0.2, 0 }), { 3.6, 1.4, 3.6 }, nil, PETAL_GLOW, NEON)

		-- The middle head on its long winding neck: the whole neck belongs to the head, so it sways as the head moves.
		local head = pet:limb("Head", { 0, 18.8, 5.0 })
		local neck = chain(head, W, {
			{ 0, 29.6, 14.2, 2.6, 2.8 },
			{ 1.4, 27.6, 13.6, 2.8, 3.0 },
			{ 1.8, 25.2, 11.8, 3.1, 3.3 },
			{ 0.4, 23.2, 10.0, 3.5, 3.7 },
			{ -1.2, 21.0, 8.2, 3.9, 4.1 },
			{ -0.8, 18.8, 5.0, 4.2, 4.4 },
		}, vineStyle)
		overgrown(head, neck, 0)
		local H = frame({ 0, 30.4, 15.2 }, 0.12, 0.16, -0.14)
		local jaw = pet:limb("Jaw", place(H, { 0, -0.3, 0.4 }), "Head")
		flytrap(head, jaw, H, colors)

		-- The side heads, each on its own winding neck from a shoulder of the bulb, turned out and tilted.
		pet:limbPair("LeftHead", "RightHead", { 5.0, 17.0, 2.0 }, function(side)
			local sideNeck = chain(side, W, {
				{ 11.8, 24.8, 10.8, 2.4, 2.6 },
				{ 11.4, 23.6, 8.4, 2.7, 2.9 },
				{ 9.6, 22.4, 7.0, 3.0, 3.2 },
				{ 8.2, 20.2, 5.6, 3.4, 3.6 },
				{ 6.4, 18.4, 3.6, 3.7, 3.9 },
				{ 5.0, 17.0, 2.2, 4.0, 4.2 },
			}, vineStyle)
			overgrown(side, sideNeck, 1)
			flytrap(side, side, frame({ 12.4, 25.6, 12.0 }, 0.45, 0.18, -0.22), colors)
		end)

		-- Root legs: bark, knees bent, roots spreading over the ground from each foot, vines wound round them.
		local function legs(front: number, name: string, shin: string)
			local dir = if front > 0 then 1 else -1
			local hip, knee = { 6.0, 10.0, front }, { 9.6, 5.6, front + 3.0 * dir }
			local foot = { 10.4, 1.0, knee[3] + 1.0 * dir }
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), hip, function(leg)
				Segmented.pillar(leg, W, hip, knee, 1.9, 1.7, 2, 8, barkStyle(0.55, 10 + front))
				seg(
					leg,
					W,
					vadd(hip, { 0.8, 0.6, 1.4 }),
					vadd(knee, { 1.0, 0.4, 1.0 }),
					0.6,
					0.6,
					VINE_DARK,
					nil,
					nil,
					0.3
				)
			end)
			pet:limbPair(shin, (string.gsub(shin, "Left", "Right")), knee, function(limb)
				Segmented.pillar(limb, W, knee, foot, 1.7, 2.2, 2, 8, barkStyle(0.55, 20 + front))
				for k, d in { { 1, 0, 0.5 }, { 0.4, 0, 1 }, { -0.5, 0, 0.9 }, { 1, 0, -0.6 }, { -0.3, 0, -1 } } do
					local u = vnorm(d)
					local from = vadd({ foot[1], 1.4, foot[3] }, vscale(u, 1.6))
					local mid = vadd(from, vadd(vscale(u, 2.0), { 0, -0.8, 0 }))
					local tip = vadd(mid, vadd(vscale(u, 1.8 - k * 0.1), { 0, -0.5, 0 }))
					Common.branch(limb, { from, mid, tip }, 1.1, BARK_DARK)
				end
			end, name)
		end
		legs(3.0, "FrontLeftLeg", "FrontLeftShin")
		legs(-11.0, "BackLeftLeg", "BackLeftShin")

		-- The tail, a thorny vine trailing back and curling up, leaves along it and a glowing bud at its end.
		local tail = pet:limb("Tail", { 0, 12.0, -13.6 })
		local tailBlocks = chain(tail, W, {
			{ 0, 12.0, -13.4, 3.6, 3.8 },
			{ 0.6, 10.6, -18.0, 3.0, 3.2 },
			{ 1.6, 9.4, -22.4, 2.5, 2.6 },
			{ 2.2, 9.0, -26.8, 2.0, 2.1 },
			{ 2.0, 9.8, -30.6, 1.6, 1.7 },
			{ 1.2, 11.4, -33.4, 1.2, 1.3 },
		}, vineStyle)
		overgrown(tail, tailBlocks, 2)
		local bud = { 1.0, 12.8, -35.0 }
		Kit.egg(tail, bud, { 2.4, 3.0, 2.4 }, nil, PETAL_GLOW, NEON)
		for p = 0, 3 do
			local phi = p * math.pi / 2
			local out = { math.sin(phi), 0, math.cos(phi) }
			local root = vadd(bud, vadd(vscale(out, 1.0), { 0, -1.4, 0 }))
			Common.leaf(tail, root, vadd(bud, vadd(vscale(out, 0.3), { 0, 2.4, 0 })), 1.8, out, PETAL, PETAL_GLOW)
		end

		pet:light(GLOW, 3.4, 44)
		pet:particles("Fireflies", rgb(200, 255, 120), 24)
		pet:aura(rgb(90, 230, 90), rgb(255, 120, 140))
		pet:seat(0, 22.4, -4.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Eclipse Jaguar: a towering black jaguar of the temple, its coat dark with a blue sheen and spotted all over with
-- rosettes glowing gold round jade hearts, a gold collar hung with jade gems, gold armour on its shoulders and gold
-- cuffs on its legs, a gold diadem with a jade gem on its brow, gold-and-jade eyes glaring, fangs tipped with jade,
-- jade claws, and behind its head the eclipse: a black sun ringed with blazing gold, its rays bursting outward. A long
-- tail ringed with jade light, ending in a gold tip set with a jade gem.

Jungle.EclipseJaguar = {
	name = "Eclipse Jaguar",
	skeleton = "Beast",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local COAT = rgb(30, 28, 40)
		local COAT_TOP = rgb(58, 54, 78)
		local BELLY = rgb(50, 46, 62)
		local DARK = rgb(14, 12, 18)
		local MOUTH = rgb(90, 30, 50)
		local FANG = rgb(240, 236, 226)
		local GOLD = rgb(255, 196, 52)
		local GOLD_DARK = rgb(200, 140, 30)
		local SUN = rgb(255, 214, 90)
		local JADE = rgb(60, 255, 170)
		local JADE_DEEP = rgb(30, 160, 110)
		local EYE = rgb(255, 220, 80)
		local SOLID = Common.SOLID

		-- Drawn on the Sabertooth's lines, nearly twice as big.
		local S = 1.85
		local G = frame({ 0, 0, 0 }, nil, nil, nil, nil, S)
		local function at(p: Vec): Vec
			return place(G, p)
		end

		-- A rosette: a broken ring of gold light round a jade heart, on a face of a chain block, `r` across, at `dy`
		-- up it and `dz` along it.
		local function rosette(limb: Limb, b: any, s: number, dy: number, dz: number, r: number, seed: number)
			local axes, size = b[2], b[3]
			local out = s * (size[1] * 0.5 + 0.06)
			local centre = on(b, out, dy, dz)
			local count = 5
			for k = 1, count do
				local a0 = (k + Kit.noise({ seed, k, 2 }) * 0.3) / count * math.pi * 2
				local a1 = a0 + math.pi * 2 / count * 0.62
				local p0 = vadd(centre, vadd(vscale(axes[2], math.cos(a0) * r), vscale(axes[3], math.sin(a0) * r)))
				local p1 = vadd(centre, vadd(vscale(axes[2], math.cos(a1) * r), vscale(axes[3], math.sin(a1) * r)))
				seg(limb, W, p0, p1, 0.16, r * 0.42, GOLD, NEON, vscale(axes[1], s), 0.1)
			end
			limb:part(vadd(centre, vscale(axes[1], s * 0.02)), { 0.2, r * 0.7, r * 0.7 }, axes, JADE_DEEP, NEON)
		end
		local function rosettes(limb: Limb, blocks: { any }, perSide: number, scale: number, seed: number)
			for i, b in blocks do
				local size = b[3]
				for _, s in { 1, -1 } do
					for k = 1, perSide do
						local n1, n2 = Kit.noise({ seed + i, k, s }), Kit.noise({ k, seed + i, s * 3 })
						local dz = ((k - 0.5) / perSide - 0.5) * size[3] * 0.8 + (n1 - 0.5) * size[3] * 0.15
						local dy = (n2 - 0.4) * size[2] * 0.5
						rosette(
							limb,
							b,
							s,
							dy,
							dz,
							math.min(size[2], size[3]) * scale * (0.85 + 0.3 * n1),
							seed + i * 7 + k
						)
					end
				end
			end
		end

		local body = pet:limb("Body", at({ 0, 8.4, 0 }))
		local trunk = chain(body, G, {
			{ 0, 9.2, 5.0, 4.4, 5.0 },
			{ 0, 9.0, 2.0, 4.8, 5.0 },
			{ 0, 8.6, -1.2, 4.6, 4.6 },
			{ 0, 8.4, -4.0, 4.4, 4.4 },
			{ 0, 8.5, -5.8, 3.8, 3.8 },
		}, { color = COAT, top = COAT_TOP, belly = BELLY })
		rosettes(body, trunk, 2, 0.17, 3)
		local neck = chain(body, G, {
			{ 0, 11.4, 6.8, 3.2, 3.4 },
			{ 0, 10.4, 6.0, 3.8, 4.2 },
			{ 0, 9.4, 5.0, 4.4, 5.0 },
		}, { color = COAT, top = COAT_TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } })
		rosettes(body, neck, 1, 0.2, 9)
		-- The gold collar, hung with jade gems, a gold plate on its chest.
		do
			local b = neck[2]
			local axes, size = b[2], b[3]
			body:part(b[1], { size[1] + 0.7, size[2] + 0.7, size[3] * 0.42 }, axes, GOLD, SOLID)
			body:part(b[1], { size[1] + 0.9, size[2] * 0.3, size[3] * 0.18 }, axes, GOLD_DARK, SOLID)
			for k = -2, 2 do
				local gem = on(b, k * size[1] * 0.2, -size[2] * 0.5 - 0.6, -size[3] * 0.1)
				body:part(gem, { 0.8, 0.8, 0.5 }, { axes[1], axes[2], axes[3] }, GOLD, SOLID)
				Kit.egg(
					body,
					vadd(gem, vadd(vscale(axes[2], -0.65), vscale(axes[3], -0.2))),
					{ 0.7, 0.95, 0.6 },
					axes,
					JADE,
					NEON
				)
			end
			body:part(
				on(b, 0, -size[2] * 0.2, -size[3] * 0.55),
				{ size[1] * 0.6, size[2] * 0.6, 0.4 },
				axes,
				GOLD,
				SOLID
			)
			Kit.egg(body, on(b, 0, -size[2] * 0.2, -size[3] * 0.62), { 1.4, 1.4, 0.6 }, axes, JADE, NEON)
		end

		-- The head: broad under a heavy brow, a gold diadem with a jade gem, glaring eyes, round ears, fangs tipped
		-- with jade, and the eclipse behind it.
		local head = pet:limb("Head", at({ 0, 11.6, 6.8 }))
		local H = frame({ 0, 11.9, 7.4 }, 0, -0.1, nil, G, 0.8)
		seg(head, G, { 0, 11.4, 6.6 }, { 0, 11.8, 7.2 }, 3.2, 3.4, COAT)
		block(head, H, { 0, 0.3, 0 }, { 4.6, 3.8, 4.0 }, COAT)
		block(head, H, { 0, 2.3, -0.1 }, { 3.6, 0.4, 3.4 }, COAT_TOP)
		block(head, H, { 0, -0.4, 3.0 }, { 3.2, 2.4, 2.8 }, COAT)
		block(head, H, { 0, 0.85, 2.9 }, { 2.4, 0.4, 2.6 }, COAT_TOP, nil, 0, -0.08)
		block(head, H, { 0, 0.3, 4.45 }, { 1.4, 0.8, 0.5 }, DARK)
		block(head, H, { 0, -1.2, 3.2 }, { 2.8, 0.6, 2.4 }, BELLY)
		block(head, H, { 0, 1.85, 1.7 }, { 4.0, 0.9, 1.4 }, COAT_TOP, nil, 0, -0.3)
		block(head, H, { 0, 2.55, 0.9 }, { 4.2, 0.55, 0.6 }, GOLD, SOLID)
		block(head, H, { 0, 2.9, 1.0 }, { 1.2, 1.0, 0.5 }, GOLD, SOLID, 0, 0, math.pi / 4)
		block(head, H, { 0, 2.9, 1.3 }, { 0.75, 0.75, 0.3 }, JADE, NEON, 0, 0, math.pi / 4)
		seg(head, H, { 0, 2.2, 2.3 }, { 0, 1.0, 4.0 }, 0.3, 0.22, GOLD, NEON, { 0, 0.5, 1 })
		for _, s in { 1, -1 } do
			glare(head, frame({ 2.15 * s, 0.7, 1.4 }, -0.3 * s, 0, 0, H), s, DARK, EYE, 1.2, 0.48)
			block(head, H, { 2.2 * s, -0.4, 0.6 }, { 1.0, 2.6, 2.8 }, COAT)
			block(head, H, { 1.7 * s, 2.5, -1.0 }, { 1.4, 1.4, 0.6 }, COAT)
			block(head, H, { 1.7 * s, 2.5, -0.68 }, { 0.8, 0.8, 0.12 }, JADE_DEEP, NEON)
			block(head, H, { 1.7 * s, 3.25, -1.0 }, { 0.8, 0.3, 0.7 }, GOLD, SOLID)
			seg(head, H, { 2.3 * s, -0.1, 1.2 }, { 2.4 * s, -0.4, -1.0 }, 0.2, 0.2, GOLD, NEON, { s, 0, 0 })
			spike(head, H, { 0.85 * s, -1.4, 3.6 }, { 0.9 * s, -3.0, 3.7 }, 0.6, 0.4, { s, 0, 0 }, FANG)
			spike(head, H, { 0.88 * s, -2.4, 3.65 }, { 0.9 * s, -3.1, 3.72 }, 0.36, 0.34, { s, 0, 0 }, JADE, NEON)
		end
		local jaw = pet:limb("Jaw", place(H, { 0, -1.2, 0.2 }), "Head")
		seg(jaw, H, { 0, -1.5, 0.4 }, { 0, -2.8, 3.2 }, 2.6, 0.9, COAT)
		seg(jaw, H, { 0, -1.1, 0.8 }, { 0, -2.3, 3.0 }, 2.0, 0.3, MOUTH)
		for _, s in { 1, -1 } do
			spike(jaw, H, { 0.75 * s, -2.4, 2.8 }, { 0.75 * s, -1.5, 2.9 }, 0.36, 0.3, { s, 0, 0 }, FANG)
		end

		-- The eclipse behind the head: a black sun, a blazing ring of gold round it and rays bursting out.
		do
			local E = frame({ 0, 4.4, -2.6 }, 0, 0, 0, H)
			block(head, H, { 0, 1.9, -2.1 }, { 1.4, 2.4, 0.9 }, GOLD, SOLID)
			Segmented.ball(head, E, { 0, 0, 0 }, { 5.0, 5.0, 0.6 }, DARK)
			local ring, rays = 18, 12
			for k = 1, ring do
				local a0, a1 = (k - 1) / ring * math.pi * 2, k / ring * math.pi * 2
				seg(
					head,
					E,
					{ 2.7 * math.cos(a0), 2.7 * math.sin(a0), 0 },
					{ 2.7 * math.cos(a1), 2.7 * math.sin(a1), 0 },
					0.5,
					0.7,
					SUN,
					NEON,
					{ 0, 0, 1 },
					0.2
				)
				seg(
					head,
					E,
					{ 3.15 * math.cos(a0), 3.15 * math.sin(a0), -0.1 },
					{ 3.15 * math.cos(a1), 3.15 * math.sin(a1), -0.1 },
					0.4,
					0.5,
					GOLD_DARK,
					SOLID,
					{ 0, 0, 1 },
					0.2
				)
			end
			for k = 1, rays do
				local a = (k - 0.5) / rays * math.pi * 2
				local long = if k % 2 == 0 then 2.2 else 1.4
				spike(
					head,
					E,
					{ 3.0 * math.cos(a), 3.0 * math.sin(a), -0.05 },
					{ (3.2 + long) * math.cos(a), (3.2 + long) * math.sin(a), -0.05 },
					0.7,
					0.3,
					{ 0, 0, 1 },
					GOLD,
					NEON
				)
			end
			Segmented.ball(head, E, { 0, 0, 0.32 }, { 3.4, 3.4, 0.1 }, rgb(26, 22, 40))
		end

		-- Massive forelegs under gold shoulder armour set with jade, gold cuffs, and jade claws.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", at({ 2.2, 8.6, 4.6 }), function(leg)
			block(leg, G, { 2.4, 8.1, 4.6 }, { 2.4, 3.8, 3.2 }, COAT, nil, 0, 0, 0.08)
			block(leg, G, { 2.55, 10.0, 4.6 }, { 1.6, 0.4, 2.6 }, COAT_TOP, nil, 0, 0, 0.08)
			seg(leg, G, { 2.5, 7.0, 4.8 }, { 2.6, 4.0, 4.4 }, 2.2, 2.4, COAT, nil, { 0, 0, 1 }, 0.6)
			-- Layered gold plates over the shoulder, a jade gem set in the top one.
			for k = 0, 2 do
				block(
					leg,
					G,
					{ 3.2 + k * 0.32, 9.9 - k * 0.75, 4.6 },
					{ 0.32, 1.3, 2.9 - k * 0.3 },
					if k == 1 then GOLD_DARK else GOLD,
					SOLID,
					0,
					0,
					0.75 - k * 0.22
				)
			end
			block(leg, G, { 3.42, 10.05, 4.6 }, { 0.16, 0.7, 0.7 }, JADE, NEON, 0, 0, 0.75)
			band(leg, at({ 2.5, 7.0, 4.8 }), at({ 2.6, 4.0, 4.4 }), 0.75, 2.2 * S, 2.4 * S, GOLD, { 0, 0, 1 }, SOLID)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", at({ 2.6, 4.0, 4.4 }), function(shin)
			seg(shin, G, { 2.6, 4.1, 4.4 }, { 2.6, 1.0, 4.8 }, 1.9, 2.0, COAT, nil, { 0, 0, 1 }, 0.5)
			band(shin, at({ 2.6, 4.1, 4.4 }), at({ 2.6, 1.0, 4.8 }), 0.7, 1.9 * S, 2.0 * S, GOLD, { 0, 0, 1 }, SOLID)
			block(shin, G, { 2.6, 0.6, 5.3 }, { 2.6, 1.2, 2.6 }, COAT)
			toes(shin, at({ 2.6, 0, 6.2 }), 4, 0.6 * S, 0.6 * S, 0.6 * S, BELLY, JADE, NEON)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", at({ 2.0, 8.2, -4.2 }), function(leg)
			local thigh = frame({ 2.3, 7.2, -4.2 }, 0, 0.3, 0.06, G)
			block(leg, thigh, { 0, 0, 0 }, { 2.2, 4.0, 3.2 }, COAT)
			block(leg, thigh, { 0.15, 1.4, 0 }, { 2.0, 1.0, 3.3 }, COAT_TOP)
			seg(leg, G, { 2.3, 5.8, -3.8 }, { 2.3, 4.4, -3.4 }, 1.9, 2.0, COAT, nil, { 0, 0, 1 }, 0.5)
			block(leg, thigh, { 1.15, 0.2, 0 }, { 0.3, 1.6, 1.6 }, GOLD, SOLID, 0, 0, math.pi / 4)
			block(leg, thigh, { 1.3, 0.2, 0 }, { 0.15, 0.9, 0.9 }, JADE, NEON, 0, 0, math.pi / 4)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", at({ 2.3, 4.4, -3.4 }), function(shin)
			seg(shin, G, { 2.3, 4.5, -3.4 }, { 2.3, 2.2, -4.8 }, 1.7, 1.8, COAT, nil, { 0, 0, 1 }, 0.5)
			seg(shin, G, { 2.3, 2.4, -4.8 }, { 2.3, 0.8, -4.2 }, 1.4, 1.4, COAT, nil, { 0, 0, 1 }, 0.5)
			band(shin, at({ 2.3, 2.4, -4.8 }), at({ 2.3, 0.8, -4.2 }), 0.5, 1.4 * S, 1.4 * S, GOLD, { 0, 0, 1 }, SOLID)
			block(shin, G, { 2.3, 0.5, -3.6 }, { 2.0, 1.0, 2.2 }, COAT)
			toes(shin, at({ 2.3, 0, -2.6 }), 4, 0.48 * S, 0.5 * S, 0.5 * S, BELLY, JADE, NEON)
		end, "BackLeftLeg")

		-- A long tail curling up at its end, ringed with jade light, its tip gold set with a jade gem.
		local tail = pet:limb("Tail", at({ 0, 8.8, -6.0 }))
		local tailBlocks = chain(tail, G, {
			{ 0, 9.0, -5.6, 1.5, 1.5 },
			{ 0, 8.2, -8.4, 1.3, 1.3 },
			{ 0, 7.8, -11.0, 1.15, 1.15 },
			{ 0, 8.6, -13.2, 1.0, 1.0 },
			{ 0, 10.2, -14.4, 0.9, 0.9 },
			{ 0, 11.8, -14.2, 0.8, 0.8 },
		}, { color = COAT, top = COAT_TOP, stripe = JADE, stripes = 1 })
		rosettes(tail, { tailBlocks[1], tailBlocks[2] }, 1, 0.3, 17)
		do
			local b = tailBlocks[#tailBlocks]
			local axes = b[2]
			local tip = on(b, 0, 0, -b[3][3] * 0.5)
			local up = vscale(axes[3], -1)
			Segmented.spike(tail, W, tip, vadd(tip, vscale(up, 2.4)), 1.6, 1.6, axes[1], GOLD, SOLID)
			Kit.egg(tail, vadd(tip, vscale(up, 0.6)), { 1.0, 1.0, 1.0 }, nil, JADE, NEON)
		end

		pet:light(rgb(255, 210, 90), 3.4, 44)
		pet:particles("Sparkles", rgb(255, 220, 110), 20)
		pet:aura(JADE, GOLD)
		pet:seat(0, 10.6 * S, -0.8 * S)
	end,
}

return Jungle
