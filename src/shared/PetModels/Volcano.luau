--!strict
-- The Volcano's pets: the Obsidian Goat, Blaze Stallion, Volcano Tortoise, Fire Salamander, Chimera, Molten Rhino,
-- Cerberus and Lava Dragon, and the shelved Cinder Boar. The Lava Golem went to the Golem Egg (Config/GolemEgg) and is
-- drawn with its golems in PetModels/Golems. See PetModels/Designs for the style they are drawn in.

local Kit = require(script.Parent.Kit)
local Segmented = require(script.Parent.Segmented)
local Common = require(script.Parent.Common)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb
type Tile = Segmented.Tile
type RockStyle = Segmented.RockStyle
type Frame = Segmented.Frame

local rgb = Kit.rgb
local NEON = Kit.NEON
local vadd = Kit.vadd
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm
local vcross = Kit.vcross

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local plate = Segmented.plate
local horn = Segmented.horn
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place
local turn = Segmented.turn

local band = Common.band
local toes = Common.toes
local flame = Common.flame
local glare = Common.glare
local on = Common.on

local Volcano: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Lava Dragon: a menacing dragon of dark crimson scales split by glowing lava cracks, molten belly plates,
-- a mane of fire down its neck and tail, two little volcanoes smoking on its hips, a long cruel head with a horn on
-- its nose, a crown of horns curling up at their tips, a fan of spikes on each cheek, narrow eyes glaring from under
-- a heavy spiked brow, jaws gaping on rows of white-hot fangs and a molten throat, a row of spikes down each side of
-- its jaw, and bat wings deeply scalloped between their clawed fingers.

Volcano.LavaDragon = {
	name = "Lava Dragon",
	skeleton = "Dragon",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(92, 22, 28)
		local HIDE_TOP = rgb(128, 34, 36)
		local HIDE_DARK = rgb(34, 10, 14)
		local BELLY = rgb(214, 88, 32)
		local LAVA = rgb(255, 104, 24)
		local HOT = rgb(255, 200, 90)
		local WHITE_HOT = rgb(255, 240, 200)
		local OBSIDIAN = rgb(26, 16, 24)
		local MEMBRANE = rgb(124, 24, 22)
		local MEMBRANE_DARK = rgb(86, 16, 18)
		local MOUTH = rgb(80, 14, 12)
		local EYE = rgb(255, 120, 20)
		local FLAME = rgb(255, 96, 20)
		local FLAME_HOT = rgb(255, 214, 70)
		local FIRE = { LAVA, HOT, WHITE_HOT }

		-- The body: a deep chest, a long belly and strong hips, the scales split by cracks of lava down each flank,
		-- obsidian spines over the chest.
		local body = pet:limb("Body", { 0, 13.4, 0 })
		local trunk = chain(body, W, {
			{ 0, 14.4, 9.2, 8.0, 8.4 },
			{ 0, 13.6, 4.2, 9.4, 9.4 },
			{ 0, 13.1, -0.8, 9.8, 9.3 },
			{ 0, 13.2, -5.8, 9.3, 8.9 },
			{ 0, 13.8, -10.4, 8.4, 8.4 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY })
		Common.cracks(body, trunk, LAVA, 0.5, 0)
		Common.spines(body, trunk, 0.5, OBSIDIAN, nil, function(i)
			return i == 1
		end)
		-- A breastplate of molten scales over the chest, between the front legs.
		local chest = frame({ 0, 11.4, 11.4 }, 0, 0.5)
		for k = 0, 2 do
			block(body, chest, { 0, 1.6 - k * 1.7, 0 }, { 5.2 - k * 0.6, 1.5, 0.8 }, BELLY)
			block(body, chest, { 0, 0.85 - k * 1.7, -0.05 }, { 4.6 - k * 0.6, 0.3, 0.75 }, LAVA, NEON)
		end
		-- Two little volcanoes on its hips, behind where a rider sits, leaning out, their craters glowing and burning.
		for _, s in { 1, -1 } do
			local v = frame({ 2.3 * s, 18.2, -9.0 }, 0, 0.12, -0.24 * s)
			block(body, v, { 0, 0.4, 0 }, { 3.0, 1.4, 3.0 }, OBSIDIAN)
			block(body, v, { 0, 1.5, 0 }, { 2.2, 1.0, 2.2 }, OBSIDIAN, nil, 0.4)
			block(body, v, { 0, 2.05, 0 }, { 1.5, 0.4, 1.5 }, LAVA, NEON, 0.4)
			for _, a in { 0.3, 2.4, 4.5 } do
				local out = { math.sin(a), 0, math.cos(a) }
				seg(
					body,
					v,
					vadd({ 0, 1.0, 0 }, vscale(out, 1.12)),
					vadd({ 0, -0.2, 0 }, vscale(out, 1.5)),
					0.24,
					0.2,
					LAVA,
					NEON,
					out
				)
			end
			body:fire(place(v, { 0, 2.8, 0 }), 2.6, FLAME, FLAME_HOT)
		end
		-- The neck rising high, banded with lava, a mane of fire all the way up it, real fire licking from it.
		local neck = chain(body, W, {
			{ 0, 27.8, 15.8, 3.8, 3.9 },
			{ 0, 25.5, 16.0, 4.2, 4.4 },
			{ 0, 23.2, 15.4, 4.7, 4.9 },
			{ 0, 20.9, 14.2, 5.3, 5.5 },
			{ 0, 18.7, 12.4, 6.0, 6.2 },
			{ 0, 16.7, 10.0, 6.8, 7.0 },
			{ 0, 15.2, 7.0, 7.4, 7.6 },
		}, {
			color = HIDE,
			top = HIDE_TOP,
			belly = BELLY,
			stripe = LAVA,
			stripeLean = 0.35,
			dorsal = { 0, 0.5, -1 },
		})
		for i, b in neck do
			local axes, size = b[2], b[3]
			flame(
				body,
				on(b, 0, size[2] * 0.45, 0),
				axes[3],
				axes[2],
				size[3] * 1.6,
				size[2] * (if i % 2 == 1 then 1.5 else 1.1),
				math.max(0.35, size[1] * 0.08),
				FIRE
			)
		end
		for _, i in { 2, 5 } do
			body:fire(on(neck[i], 0, neck[i][3][2] * 1.1, 0), 3, FLAME, FLAME_HOT)
		end

		-- The head, modelled straight and tipped nose-down: a broad skull, a long cruel snout with a horn on its nose,
		-- narrow eyes glaring from deep under heavy spiked brows, a crown of horns curling up at their tips, a fan of
		-- spikes on each cheek, a flame crest, and jaws gaping on rows of white-hot fangs and a molten throat.
		local head = pet:limb("Head", { 0, 27.2, 15.8 })
		local H = frame({ 0, 29.6, 17.4 }, 0, -0.22, nil, nil, 1.3)
		local k = 1.3
		block(head, H, { 0, 0.3, -0.3 }, { 5.0, 4.2, 5.2 }, HIDE)
		block(head, H, { 0, 2.5, -0.5 }, { 4.0, 0.5, 4.4 }, HIDE_TOP)
		block(head, H, { 0, 0.45, 4.6 }, { 3.6, 2.5, 5.0 }, HIDE)
		block(head, H, { 0, 1.78, 4.4 }, { 2.6, 0.4, 4.8 }, HIDE_TOP, nil, 0, -0.05)
		block(head, H, { 0, 0.35, 7.8 }, { 3.0, 2.2, 1.6 }, HIDE)
		block(head, H, { 0, -0.95, 5.0 }, { 3.3, 0.6, 6.4 }, MOUTH)
		block(head, H, { 0, -1.6, 2.6 }, { 2.9, 1.5, 4.2 }, LAVA, NEON)
		-- The lower jaw, gaping, with a molten plate under it and a beard of spikes.
		local jawBack, jawFront = { 0, -2.0, -0.6 }, { 0, -4.6, 7.4 }
		seg(head, H, jawBack, jawFront, 3.3, 1.2, HIDE)
		seg(head, H, vadd(jawBack, { 0, -0.65, 0.3 }), vadd(jawFront, { 0, -0.6, -0.4 }), 2.7, 0.5, BELLY)
		spike(head, H, { 0, -5.0, 6.4 }, { 0, -6.4, 5.2 }, 0.9, 0.6, { 1, 0, 0 }, OBSIDIAN)
		-- The horn on its nose, curving back, and a little one behind it.
		horn(head, H, { { 0, 1.2, 7.4 }, { 0, 2.7, 7.8 }, { 0, 4.1, 7.1 } }, 1.3, OBSIDIAN, nil, HOT, NEON)
		spike(head, H, { 0, 1.8, 5.6 }, { 0, 2.9, 4.9 }, 0.9, 0.7, { 1, 0, 0 }, OBSIDIAN)
		-- A crest of flame down the back of the skull.
		for c = 0, 2 do
			flame(
				head,
				place(H, { 0, 2.6, 0.7 - c * 1.6 }),
				vnorm(turn(H, { 0, -0.12, -1 })),
				turn(H, { 0, 1, 0 }),
				2.2 * k,
				(3.4 - c * 0.5) * k,
				0.35,
				FIRE
			)
		end
		for _, s in { 1, -1 } do
			-- Rows of white-hot fangs in both jaws, the longest at the front.
			for t = 0, 6 do
				local z = 2.4 + t * 0.9
				local long = if t == 6 then 1.8 elseif t == 3 then 1.3 else 0.85
				spike(
					head,
					H,
					{ 1.38 * s, -1.15, z },
					{ 1.34 * s, -1.15 - long, z + 0.15 },
					0.5,
					0.42,
					{ s, 0, 0 },
					WHITE_HOT,
					NEON
				)
			end
			for t = 0, 5 do
				local z = 2.4 + t * 0.95
				local f = (z - jawBack[3]) / (jawFront[3] - jawBack[3])
				local y = jawBack[2] + (jawFront[2] - jawBack[2]) * f + 0.55
				local long = if t == 5 then 1.4 else 0.8
				spike(
					head,
					H,
					{ 1.18 * s, y, z },
					{ 1.14 * s, y + long, z - 0.1 },
					0.45,
					0.4,
					{ s, 0, 0 },
					WHITE_HOT,
					NEON
				)
				-- And spikes down the side of the jaw.
				if t % 2 == 0 then
					spike(
						head,
						H,
						{ 1.5 * s, y - 1.0, z - 0.3 },
						{ 2.3 * s, y - 1.9, z - 1.5 },
						0.65,
						0.45,
						{ 0, 1, 0 },
						OBSIDIAN
					)
				end
			end
			-- Narrow eyes glaring from deep sockets under heavy brows that jut out over them, spiked along the top.
			glare(head, frame({ 2.55 * s, 1.05, 1.2 }, -0.2 * s, 0, 0, H), s, HIDE_DARK, EYE, 1.8, 0.5)
			local brow = frame({ 1.85 * s, 2.0, 1.3 }, -0.18 * s, -0.32, -0.15 * s, H)
			block(head, brow, { 0, 0, 0 }, { 1.95, 1.0, 3.6 }, HIDE_TOP)
			block(head, brow, { 0.8 * s, -0.22, 0.2 }, { 0.36, 0.36, 3.2 }, LAVA, NEON)
			for t = 0, 2 do
				spike(
					head,
					brow,
					{ 0.6 * s, 0.35, 1.0 - t * 1.1 },
					{ 1.1 * s, 1.5 - t * 0.1, -0.4 - t * 1.1 },
					0.7,
					0.5,
					{ 1, 0, 0 },
					OBSIDIAN
				)
			end
			-- Glowing trims along the snout, glowing nostrils, and a glowing line along the jaw.
			seg(head, H, { 1.7 * s, 1.72, 2.4 }, { 1.45 * s, 1.5, 8.3 }, 0.26, 0.26, HOT, NEON)
			block(head, H, { 0.75 * s, 0.95, 8.62 }, { 0.5, 0.3, 0.12 }, LAVA, NEON)
			seg(
				head,
				H,
				vadd(jawBack, { 1.65 * s, 0.35, 0.6 }),
				vadd(jawFront, { 1.55 * s, 0.35, -0.4 }),
				0.2,
				0.25,
				HOT,
				NEON
			)
			-- A crown of great horns swept back and curling up at their tips, ringed with lava; a smaller pair below.
			horn(head, H, {
				{ 1.7 * s, 2.3, -1.4 },
				{ 2.5 * s, 3.6, -3.2 },
				{ 3.1 * s, 4.6, -5.2 },
				{ 3.3 * s, 5.9, -6.8 },
				{ 3.0 * s, 7.5, -7.5 },
			}, 1.6, OBSIDIAN, LAVA, HOT, NEON)
			horn(
				head,
				H,
				{ { 2.4 * s, 0.7, -1.8 }, { 3.5 * s, 1.1, -3.3 }, { 4.1 * s, 1.5, -4.9 } },
				1.0,
				OBSIDIAN,
				nil,
				HOT,
				NEON
			)
			-- A fan of spikes on each cheek, glowing at their tips.
			for f, tip in { { 4.6, 1.2, -3.6 }, { 5.2, -0.5, -3.1 }, { 4.5, -2.2, -2.4 } } do
				local root = { 2.3 * s, -0.4 - (f - 2) * 0.6, -1.4 }
				local far = { tip[1] * s, tip[2], tip[3] }
				horn(head, H, { root, vlerp(root, far, 0.62), far }, 1.0 - f * 0.1, OBSIDIAN, nil, HOT, NEON)
			end
		end
		head:fire(place(H, { 0, -2.0, 7.8 }), 4.4, FLAME, FLAME_HOT)

		-- Legs: a big shoulder and upper arm, a forearm to a broad clawed foot; hind legs with great thighs, shins
		-- folding back to the hock; spikes at shoulder, elbow and hock. Bands of lava round each.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 4.8, 14, 6.6 }, function(leg)
			block(leg, W, { 5.2, 13.2, 6.4 }, { 4.0, 5.2, 5.2 }, HIDE, nil, 0, 0, 0.12)
			block(leg, W, { 5.5, 15.7, 6.4 }, { 2.8, 0.4, 4.2 }, HIDE_TOP, nil, 0, 0, 0.12)
			spike(leg, W, { 6.4, 15.0, 6.0 }, { 7.8, 17.4, 4.4 }, 1.4, 1.1, { 0, 0, 1 }, OBSIDIAN)
			local a, b = { 5.2, 12.6, 6.6 }, { 5.4, 7.6, 4.8 }
			seg(leg, W, a, b, 4.0, 4.2, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(leg, a, b, 0.5, 4.0, 4.2, LAVA, { 0, 0, 1 })
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 5.3, 7.6, 4.8 }, function(shin)
			local a, b = { 5.4, 7.9, 4.7 }, { 5.5, 1.9, 6.6 }
			seg(shin, W, a, b, 3.2, 3.4, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(shin, a, b, 0.45, 3.2, 3.4, LAVA, { 0, 0, 1 })
			spike(shin, W, { 5.5, 7.4, 3.4 }, { 5.6, 6.4, 1.0 }, 1.3, 1.0, { 1, 0, 0 }, OBSIDIAN)
			block(shin, W, { 5.5, 0.9, 7.8 }, { 3.6, 1.8, 4.0 }, HIDE)
			block(shin, W, { 5.5, 1.9, 7.5 }, { 2.6, 0.3, 2.8 }, HIDE_TOP)
			toes(shin, { 5.5, 0, 9.0 }, 3, 1.15, 1.7, 1.2, HIDE, OBSIDIAN)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 5.0, 14.4, -9.6 }, function(leg)
			local thigh = frame({ 5.3, 12.0, -8.8 }, 0, 0.3, 0.08)
			block(leg, thigh, { 0, 0, 0 }, { 4.4, 8.0, 6.4 }, HIDE)
			block(leg, thigh, { 0, 1.2, 0 }, { 4.64, 0.45, 6.64 }, LAVA, NEON)
			block(leg, thigh, { 0.4, 2.6, 0 }, { 3.8, 2.4, 6.7 }, HIDE_TOP)
			seg(leg, W, { 5.4, 10.5, -8.2 }, { 5.6, 6.6, -6.0 }, 4.0, 4.4, HIDE, nil, { 0, 0, 1 }, 1.0)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 5.6, 6.6, -6.0 }, function(shin)
			local a, b = { 5.6, 6.8, -5.9 }, { 5.7, 3.0, -9.6 }
			seg(shin, W, a, b, 3.2, 3.4, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(shin, a, b, 0.5, 3.2, 3.4, LAVA, { 0, 0, 1 })
			seg(shin, W, { 5.7, 3.3, -9.5 }, { 5.7, 1.3, -8.0 }, 2.6, 2.6, HIDE, nil, { 0, 0, 1 }, 0.8)
			spike(shin, W, { 5.7, 3.6, -10.4 }, { 5.8, 3.2, -12.8 }, 1.2, 1.0, { 1, 0, 0 }, OBSIDIAN)
			block(shin, W, { 5.7, 0.9, -6.9 }, { 3.6, 1.8, 4.2 }, HIDE)
			block(shin, W, { 5.7, 1.9, -7.1 }, { 2.6, 0.3, 3.0 }, HIDE_TOP)
			toes(shin, { 5.7, 0, -5.2 }, 3, 1.15, 1.6, 1.2, HIDE, OBSIDIAN)
		end, "BackLeftLeg")

		-- The tail sweeping back and to one side, the mane of fire running down it and shrinking, spikes out of its
		-- sides, ending in an arrowhead of obsidian edged in lava, burning.
		local tail = pet:limb("Tail", { 0, 13.8, -11 })
		local links = {
			{ 0, 13.8, -10.0, 8.0, 8.0 },
			{ 0, 13.0, -15.0, 6.6, 6.6 },
			{ 0.4, 11.8, -19.8, 5.5, 5.5 },
			{ 1.2, 10.4, -24.2, 4.6, 4.6 },
			{ 2.4, 9.0, -28.4, 3.8, 3.8 },
			{ 3.8, 7.8, -32.2, 3.1, 3.1 },
			{ 5.2, 6.8, -35.6, 2.5, 2.5 },
			{ 6.4, 6.1, -38.6, 2.0, 2.0 },
			{ 7.2, 5.7, -41.2, 1.5, 1.5 },
		}
		local tailBlocks = chain(tail, W, links, {
			color = HIDE,
			top = HIDE_TOP,
			belly = BELLY,
			stripe = LAVA,
			stripeLean = 0.35,
			spikes = OBSIDIAN,
			spikeSize = 0.5,
		})
		for i, b in tailBlocks do
			local axes, size = b[2], b[3]
			flame(
				tail,
				on(b, 0, size[2] * 0.5, 0),
				axes[3],
				axes[2],
				size[3] * 1.2,
				size[2] * (if i % 2 == 1 then 1.1 else 0.8),
				math.max(0.3, size[1] * 0.08),
				FIRE
			)
		end
		local p = links[#links]
		local base = { p[1], p[2], p[3] }
		local ahead = vnorm({ 1.3, -0.1, -4.6 })
		local across = vnorm(vcross({ 0, 1, 0 }, ahead))
		local tip = vadd(base, vscale(ahead, 6.0))
		local blades = {
			vadd(base, { 0.6, 2.4, -2.0 }),
			vadd(base, { 0.9, -2.2, -1.7 }),
			vadd(base, vadd(vscale(across, 2.2), vscale(ahead, 1.4))),
			vadd(base, vadd(vscale(across, -2.2), vscale(ahead, 1.4))),
		}
		for _, edge in blades do
			plate(tail, W, base, edge, tip, 0.45, OBSIDIAN)
			seg(tail, W, edge, tip, 0.3, 0.6, HOT, NEON, nil, 0.3)
		end
		tail:fire(vadd(tip, { -0.4, 0.3, 1.4 }), 4, FLAME, FLAME_HOT)

		-- The wings: arm bones from the shoulder to a clawed wrist, four long fingers ending in claws, webbed in deep
		-- red and scalloped deep between them, a glowing vein along each finger and a glowing trailing edge, flames
		-- at the two outer tips.
		pet:limbPair("LeftWing", "RightWing", { 4.4, 17.2, 4.2 }, function(wing)
			local shoulder, elbow, wrist = { 4.4, 17.2, 4.2 }, { 10.6, 23.4, 0.6 }, { 16.6, 27.4, -2.4 }
			local tips = { { 29, 30, -5 }, { 32.4, 22.6, -9.4 }, { 28.4, 14.6, -12.4 }, { 20.4, 10.4, -12.0 } }
			local root = { 5.4, 15.6, -7.0 }
			local n = vnorm(vcross(vsub(tips[3], wrist), vsub(tips[1], wrist)))
			if n[2] < 0 then
				n = vscale(n, -1)
			end
			local function scallop(a: Vec, b: Vec, toward: Vec): Vec
				return vlerp(vlerp(a, b, 0.5), toward, 0.32)
			end
			local edge = {
				tips[1],
				scallop(tips[1], tips[2], wrist),
				tips[2],
				scallop(tips[2], tips[3], wrist),
				tips[3],
				scallop(tips[3], tips[4], wrist),
				tips[4],
				scallop(tips[4], root, elbow),
				root,
			}
			for e = 1, 6 do
				plate(
					wing,
					W,
					wrist,
					edge[e],
					edge[e + 1],
					0.4,
					if (e + 1) // 2 % 2 == 1 then MEMBRANE else MEMBRANE_DARK
				)
			end
			plate(wing, W, wrist, tips[4], elbow, 0.4, MEMBRANE_DARK)
			plate(wing, W, elbow, tips[4], edge[8], 0.4, MEMBRANE)
			plate(wing, W, elbow, edge[8], root, 0.4, MEMBRANE)
			plate(wing, W, elbow, root, shoulder, 0.4, MEMBRANE_DARK)
			seg(wing, W, shoulder, elbow, 1.8, 1.5, HIDE, nil, n, 0.8)
			seg(wing, W, elbow, wrist, 1.5, 1.3, HIDE, nil, n, 0.6)
			seg(wing, W, vlerp(shoulder, elbow, 0.05), vlerp(shoulder, elbow, 0.95), 1.0, 1.62, HIDE_TOP, nil, n)
			block(wing, frame(elbow), { 0, 0, 0 }, { 1.9, 1.9, 1.9 }, HIDE_DARK, nil, 0.4, 0.3, 0.2)
			block(wing, frame(wrist), { 0, 0, 0 }, { 1.7, 1.7, 1.7 }, HIDE_DARK, nil, 0.4, 0.3, 0.2)
			spike(wing, W, wrist, vadd(wrist, { 0.4, 3.2, 1.8 }), 1.2, 1.0, { 0, 0, 1 }, OBSIDIAN)
			spike(wing, W, elbow, vadd(elbow, { 0.2, 2.2, 1.6 }), 1.0, 0.8, { 0, 0, 1 }, OBSIDIAN)
			for f, t in tips do
				local w = 0.8 - f * 0.08
				local along = vnorm(vsub(t, wrist))
				seg(wing, W, wrist, t, w, 0.8, OBSIDIAN, nil, n, 0.3)
				seg(wing, W, vlerp(wrist, t, 0.08), vlerp(wrist, t, 0.96), 0.22, 1.0, LAVA, NEON, n)
				spike(wing, W, vsub(t, vscale(along, 0.3)), vadd(t, vscale(along, 2.4)), 0.8, 0.6, n, OBSIDIAN)
			end
			for e = 1, #edge - 1 do
				seg(wing, W, edge[e], edge[e + 1], 0.32, 0.6, HOT, NEON, n, 0.3)
			end
			wing:fire(tips[1], 3.5, FLAME, FLAME_HOT)
			wing:fire(tips[2], 3, FLAME, FLAME_HOT)
		end)

		pet:light(rgb(255, 150, 40), 4.4, 56)
		pet:particles("Embers", rgb(255, 200, 70), 26)
		pet:aura(rgb(255, 110, 30), rgb(255, 230, 140))
		pet:seat(0, 18.4, -1.5)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Cerberus: the colossal hound of the underworld. A charcoal hide in heavy segments split by glowing lava,
-- an ember-dark belly and obsidian spines down its back; three heads on three thick necks, each wreathed in a mane of
-- fire, with narrow eyes glaring from under spiked brows, ears swept back and burning, bared fangs, a glowing throat,
-- and a spiked iron collar trailing broken chain; huge legs with molten claws; a tail of fire.

-- A hound's head, modelled straight in frame `H` (+z forward); its lower jaw goes on `jawLimb` (the head itself for
-- the side heads, whose jaws do not move on their own).
local function houndHead(head: Limb, jawLimb: Limb, H: Frame, c: any)
	local k = H.s or 1
	block(head, H, { 0, 0.4, -0.2 }, { 5.0, 4.4, 5.0 }, c.hide)
	block(head, H, { 0, 2.65, -0.4 }, { 3.8, 0.5, 4.2 }, c.top)
	block(head, H, { 0, 0.2, 4.0 }, { 3.4, 2.6, 4.2 }, c.hide)
	block(head, H, { 0, 1.55, 3.8 }, { 2.4, 0.4, 4.0 }, c.top, nil, 0, -0.06)
	block(head, H, { 0, 0.6, 6.15 }, { 2.0, 1.2, 0.6 }, c.dark)
	block(head, H, { 0, -1.15, 3.9 }, { 3.2, 0.5, 4.4 }, c.mouth)
	block(head, H, { 0, -1.5, 1.6 }, { 2.8, 1.2, 3.0 }, c.lava, NEON)
	local jawBack, jawFront = { 0, -1.9, -0.4 }, { 0, -3.6, 5.6 }
	seg(jawLimb, H, jawBack, jawFront, 3.0, 1.1, c.hide)
	seg(jawLimb, H, vadd(jawBack, { 0, 0.5, 0.8 }), vadd(jawFront, { 0, 0.45, -0.6 }), 2.4, 0.3, c.mouth)
	for _, s in { 1, -1 } do
		for t = 0, 4 do
			local z = 2.3 + t * 0.85
			local long = if t == 4 then 1.7 else 0.8
			spike(head, H, { 1.45 * s, -1.3, z }, { 1.4 * s, -1.3 - long, z + 0.1 }, 0.45, 0.4, { s, 0, 0 }, c.tooth)
		end
		for t = 0, 3 do
			local z = 2.2 + t * 0.95
			local f = (z - jawBack[3]) / (jawFront[3] - jawBack[3])
			local y = jawBack[2] + (jawFront[2] - jawBack[2]) * f + 0.5
			local long = if t == 3 then 1.3 else 0.75
			spike(jawLimb, H, { 1.2 * s, y, z }, { 1.15 * s, y + long, z - 0.1 }, 0.42, 0.38, { s, 0, 0 }, c.tooth)
		end
		seg(
			jawLimb,
			H,
			vadd(jawBack, { 1.52 * s, 0.1, 0.6 }),
			vadd(jawFront, { 1.48 * s, 0.1, -0.3 }),
			0.2,
			0.24,
			c.lava,
			NEON
		)
		-- Narrow eyes glaring from under spiked brows.
		glare(head, frame({ 2.45 * s, 1.0, 1.4 }, -0.25 * s, 0, 0, H), s, c.dark, c.eye, 1.4, 0.45)
		local brow = frame({ 1.75 * s, 1.95, 1.3 }, -0.2 * s, -0.3, -0.12 * s, H)
		block(head, brow, { 0, 0, 0 }, { 1.7, 0.8, 2.8 }, c.top)
		spike(head, brow, { 0.4 * s, 0.3, -0.4 }, { 0.9 * s, 1.6, -1.7 }, 0.7, 0.5, { 1, 0, 0 }, c.spine)
		-- Ears swept back, burning inside.
		spike(head, H, { 1.6 * s, 2.3, -1.4 }, { 2.7 * s, 5.4, -3.8 }, 1.7, 0.5, { 1, 0, 0.3 * s }, c.hide)
		spike(head, H, { 1.78 * s, 2.7, -1.6 }, { 2.55 * s, 4.9, -3.3 }, 1.0, 0.64, { 1, 0, 0.3 * s }, c.lava, NEON)
	end
	-- A mane of fire round the back of the skull, its flames fanning out from one side over the top to the other.
	for a = 0, 6 do
		local angle = -math.pi * 0.55 + a * math.pi * 1.1 / 6
		local out = { math.sin(angle), math.cos(angle), 0 }
		flame(
			head,
			place(H, { 2.1 * out[1], 0.4 + 2.0 * out[2], -2.0 }),
			vnorm(turn(H, { 0, 0, -1 })),
			turn(H, out),
			2.8 * k,
			(if a % 2 == 0 then 3.6 else 2.8) * k,
			0.4,
			c.fire
		)
	end
end

-- A spiked iron collar round a block of a neck, trailing three links of broken chain from its front.
local function collar(limb: Limb, b: Common.ChainBlock, iron: Color, spikeColor: Color)
	local axes, size = b[2], b[3]
	limb:part(b[1], { size[1] + 0.7, size[2] + 0.7, math.max(1.2, size[3] * 0.4) }, axes, iron)
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } } do
		local out = vnorm(vadd(vscale(axes[1], d[1]), vscale(axes[2], d[2])))
		local root = on(b, d[1] * (size[1] / 2 + 0.2), d[2] * (size[2] / 2 + 0.2), 0)
		Kit.taper(limb, root, vadd(root, vscale(out, 1.6)), 0.8, 0.7, axes[3], spikeColor)
	end
	local hang = on(b, 0, -size[2] / 2 - 0.6, -size[3] * 0.25)
	for link = 0, 2 do
		local c = vadd(hang, vadd(vscale(axes[2], -link * 1.1), vscale(axes[3], -link * 0.35)))
		local ax = if link % 2 == 0 then axes else { axes[3], axes[2], vscale(axes[1], -1) }
		limb:part(c, { 0.3, 1.4, 0.9 }, ax, iron)
	end
end

Volcano.Cerberus = {
	name = "Cerberus",
	skeleton = "ThreeHeaded",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(48, 42, 46)
		local HIDE_TOP = rgb(74, 64, 66)
		local DARK = rgb(18, 14, 16)
		local BELLY = rgb(96, 40, 28)
		local LAVA = rgb(255, 96, 20)
		local HOT = rgb(255, 196, 80)
		local WHITE_HOT = rgb(255, 240, 200)
		local OBSIDIAN = rgb(26, 18, 26)
		local IRON = rgb(62, 60, 66)
		local STEEL = rgb(120, 116, 122)
		local FLAME = rgb(255, 90, 20)
		local FLAME_HOT = rgb(255, 210, 70)
		local colors = {
			hide = HIDE,
			top = HIDE_TOP,
			dark = DARK,
			mouth = rgb(70, 14, 12),
			lava = LAVA,
			tooth = rgb(240, 230, 214),
			eye = rgb(255, 60, 20),
			spine = OBSIDIAN,
			fire = { LAVA, HOT, WHITE_HOT },
		}
		local FIRE = colors.fire

		-- The body: a huge chest and haunches, the hide split by lava, obsidian spines down its back but where a rider
		-- sits.
		local body = pet:limb("Body", { 0, 15, 0 })
		local trunk = chain(body, W, {
			{ 0, 15.6, 9.4, 9.4, 10.4 },
			{ 0, 15.0, 4.6, 10.6, 11.0 },
			{ 0, 14.6, -0.6, 10.8, 10.6 },
			{ 0, 14.8, -5.8, 10.2, 10.0 },
			{ 0, 15.4, -10.6, 9.2, 9.4 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY })
		Common.cracks(body, trunk, LAVA, 0.55, 3)
		Common.spines(body, trunk, 0.4, OBSIDIAN, nil, function(i)
			return i == 1 or i == 4
		end)
		-- The middle neck, maned in fire, collared in iron.
		local neck = chain(body, W, {
			{ 0, 25.2, 15.4, 4.8, 5.2 },
			{ 0, 22.6, 14.0, 5.8, 6.4 },
			{ 0, 20.0, 11.8, 7.2, 8.0 },
			{ 0, 17.8, 9.6, 8.4, 9.4 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } })
		Common.cracks(body, neck, LAVA, 0.4, 9)
		for _, b in neck do
			local axes, size = b[2], b[3]
			flame(body, on(b, 0, size[2] * 0.45, 0), axes[3], axes[2], size[3] * 1.5, size[2] * 1.1, 0.4, FIRE)
		end
		collar(body, neck[2], IRON, STEEL)

		-- The middle head, its jaw free to roar.
		local head = pet:limb("Head", { 0, 25.4, 15.6 })
		local H = frame({ 0, 26.8, 17.4 }, 0, -0.12, nil, nil, 1.25)
		local jaw = pet:limb("Jaw", place(H, { 0, -1.9, -0.6 }), "Head")
		houndHead(head, jaw, H, colors)
		head:fire(place(H, { 0, -1.6, 5.4 }), 3.2, FLAME, FLAME_HOT)

		-- The side heads, each on its own neck rising from a shoulder, turned a little out.
		pet:limbPair("LeftHead", "RightHead", { 4.0, 18.6, 10.0 }, function(side)
			local sideNeck = chain(side, W, {
				{ 6.8, 23.4, 13.8, 4.4, 4.8 },
				{ 5.8, 21.2, 12.8, 5.2, 5.8 },
				{ 4.6, 19.0, 11.0, 6.2, 7.0 },
				{ 3.4, 17.0, 9.4, 7.0, 7.8 },
			}, { color = HIDE, top = HIDE_TOP, belly = BELLY, dorsal = { 0.4, 0.5, -1 } })
			for _, b in sideNeck do
				local axes, size = b[2], b[3]
				flame(side, on(b, 0, size[2] * 0.45, 0), axes[3], axes[2], size[3] * 1.4, size[2] * 1.0, 0.36, FIRE)
			end
			collar(side, sideNeck[2], IRON, STEEL)
			local S = frame({ 7.6, 24.4, 15.4 }, 0.32, -0.1, 0, nil, 1.08)
			houndHead(side, side, S, colors)
		end)

		-- Legs: great shoulders and forearms, haunches folding to the hock, broad paws with molten claws, obsidian
		-- spikes at elbow and hock, bands of lava.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 4.8, 14.6, 8.4 }, function(leg)
			block(leg, W, { 5.4, 14.0, 8.2 }, { 4.6, 6.4, 6.2 }, HIDE, nil, 0, 0, 0.1)
			block(leg, W, { 5.7, 17.0, 8.2 }, { 3.2, 0.5, 5.0 }, HIDE_TOP, nil, 0, 0, 0.1)
			local a, b = { 5.6, 12.8, 8.4 }, { 5.8, 7.6, 7.4 }
			seg(leg, W, a, b, 4.4, 4.6, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(leg, a, b, 0.55, 4.4, 4.6, LAVA, { 0, 0, 1 })
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 5.8, 7.6, 7.4 }, function(shin)
			local a, b = { 5.8, 7.8, 7.3 }, { 5.9, 1.8, 8.6 }
			seg(shin, W, a, b, 3.6, 3.8, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(shin, a, b, 0.45, 3.6, 3.8, LAVA, { 0, 0, 1 })
			spike(shin, W, { 6.0, 7.4, 5.8 }, { 6.2, 6.6, 3.4 }, 1.3, 1.0, { 1, 0, 0 }, OBSIDIAN)
			block(shin, W, { 5.9, 1.0, 9.4 }, { 4.2, 2.0, 4.4 }, HIDE)
			block(shin, W, { 5.9, 2.05, 9.2 }, { 3.0, 0.3, 3.0 }, HIDE_TOP)
			toes(shin, { 5.9, 0, 10.8 }, 4, 1.0, 1.4, 1.1, HIDE, LAVA, NEON)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 5.0, 15.0, -9.6 }, function(leg)
			local thigh = frame({ 5.6, 12.8, -9.4 }, 0, 0.3, 0.08)
			block(leg, thigh, { 0, 0, 0 }, { 4.8, 8.6, 7.0 }, HIDE)
			block(leg, thigh, { 0.4, 2.9, 0 }, { 4.2, 2.6, 7.3 }, HIDE_TOP)
			block(leg, thigh, { 0, 1.2, 0 }, { 5.04, 0.45, 7.24 }, LAVA, NEON)
			seg(leg, W, { 5.8, 11.0, -8.6 }, { 5.9, 7.0, -7.0 }, 4.2, 4.6, HIDE, nil, { 0, 0, 1 }, 1.0)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 5.9, 7.0, -7.0 }, function(shin)
			local a, b = { 5.9, 7.2, -6.9 }, { 6.0, 3.2, -10.6 }
			seg(shin, W, a, b, 3.4, 3.6, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(shin, a, b, 0.5, 3.4, 3.6, LAVA, { 0, 0, 1 })
			seg(shin, W, { 6.0, 3.5, -10.5 }, { 6.0, 1.4, -9.0 }, 2.8, 2.8, HIDE, nil, { 0, 0, 1 }, 0.8)
			spike(shin, W, { 6.0, 3.8, -11.4 }, { 6.1, 3.4, -13.8 }, 1.2, 1.0, { 1, 0, 0 }, OBSIDIAN)
			block(shin, W, { 6.0, 1.0, -7.8 }, { 4.0, 2.0, 4.4 }, HIDE)
			block(shin, W, { 6.0, 2.05, -8.0 }, { 2.8, 0.3, 3.0 }, HIDE_TOP)
			toes(shin, { 6.0, 0, -6.2 }, 4, 1.0, 1.3, 1.05, HIDE, LAVA, NEON)
		end, "BackLeftLeg")

		-- The tail, rising behind it, all fire and spikes, burning at its end.
		local tail = pet:limb("Tail", { 0, 15.6, -11 })
		local tailBlocks = chain(tail, W, {
			{ 0, 15.8, -11.0, 7.0, 7.0 },
			{ 0, 16.4, -15.0, 5.6, 5.6 },
			{ 0, 17.8, -18.6, 4.4, 4.4 },
			{ 0, 19.8, -21.4, 3.4, 3.4 },
			{ 0, 22.2, -23.0, 2.6, 2.6 },
			{ 0, 24.4, -23.6, 1.8, 1.8 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY, stripe = LAVA, spikes = OBSIDIAN, spikeSize = 0.45 })
		for _, b in tailBlocks do
			local axes, size = b[2], b[3]
			flame(tail, on(b, 0, size[2] * 0.45, 0), axes[3], axes[2], size[3] * 1.2, size[2] * 1.1, 0.34, FIRE)
		end
		tail:fire({ 0, 25.6, -23.6 }, 4.5, FLAME, FLAME_HOT)

		pet:light(rgb(255, 120, 40), 4, 50)
		pet:particles("Embers", rgb(255, 170, 60), 24)
		pet:aura(rgb(255, 80, 20), rgb(255, 200, 100))
		pet:seat(0, 21.4, -3.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Chimera: a great tawny lion with a mane of living fire round its head and down its neck and jaws that
-- open on flames; a black goat's head with spiral horns and glowing violet eyes rising from its haunches; and a
-- serpent for a tail, rearing over its back with glowing green eyes and bared fangs.

Volcano.Chimera = {
	name = "Chimera",
	skeleton = "Beast",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local LION = rgb(196, 140, 72)
		local LION_TOP = rgb(222, 168, 96)
		local BELLY = rgb(236, 210, 164)
		local DARK = rgb(52, 34, 26)
		local MOUTH = rgb(92, 26, 22)
		local TOOTH = rgb(250, 244, 230)
		local GOLD_EYE = rgb(255, 180, 30)
		local LAVA = rgb(255, 104, 24)
		local HOT = rgb(255, 200, 90)
		local WHITE_HOT = rgb(255, 240, 200)
		local FIRE = { LAVA, HOT, WHITE_HOT }
		local GOAT = rgb(36, 32, 38)
		local GOAT_TOP = rgb(62, 56, 64)
		local HORN = rgb(84, 72, 62)
		local VIOLET = rgb(190, 100, 255)
		local SNAKE = rgb(46, 96, 52)
		local SNAKE_TOP = rgb(24, 52, 32)
		local SNAKE_BELLY = rgb(206, 214, 150)
		local VENOM = rgb(150, 255, 70)
		local CLAW = rgb(40, 30, 26)
		local FLAME = rgb(255, 96, 20)
		local FLAME_HOT = rgb(255, 214, 70)

		-- The lion's body.
		local body = pet:limb("Body", { 0, 9, 0 })
		chain(body, W, {
			{ 0, 9.2, 5.2, 4.8, 5.4 },
			{ 0, 8.8, 2.0, 5.2, 5.6 },
			{ 0, 8.5, -1.4, 5.0, 5.2 },
			{ 0, 8.8, -4.6, 4.6, 4.8 },
			{ 0, 9.2, -6.6, 4.0, 4.2 },
		}, { color = LION, top = LION_TOP, belly = BELLY })
		-- Its neck, maned in fire.
		local neck = chain(body, W, {
			{ 0, 12.6, 7.6, 3.0, 3.2 },
			{ 0, 11.2, 6.6, 3.8, 4.2 },
			{ 0, 10.0, 5.2, 4.6, 5.0 },
		}, { color = LION, top = LION_TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } })
		for _, b in neck do
			local axes, size = b[2], b[3]
			flame(body, on(b, 0, size[2] * 0.4, 0), axes[3], axes[2], size[3] * 1.6, size[2] * 0.9, 0.3, FIRE)
			for _, s in { 1, -1 } do
				flame(
					body,
					on(b, s * size[1] * 0.45, size[2] * 0.1, 0),
					axes[3],
					vnorm(vadd(vscale(axes[1], s), vscale(axes[2], 0.4))),
					size[3] * 1.4,
					size[2] * 0.6,
					0.3,
					FIRE
				)
			end
		end
		body:fire(on(neck[2], 0, 2.6, 0), 3, FLAME, FLAME_HOT)

		-- The goat, rising from its haunches behind where a rider sits: a black neck with a shaggy mane, a long face
		-- with a beard, glowing violet eyes, and horns curling back in spirals ringed with violet light.
		local goatNeck = chain(body, W, {
			{ 0, 15.8, -3.8, 1.8, 2.0 },
			{ 0, 14.0, -4.8, 2.2, 2.4 },
			{ 0, 11.8, -5.4, 2.6, 2.8 },
		}, { color = GOAT, top = GOAT_TOP, dorsal = { 0, 0.4, -1 } })
		Common.mane(body, goatNeck, 3, 0.7, 0.5, { GOAT, GOAT_TOP }, 31)
		local G = frame({ 0, 16.4, -3.0 }, 0, -0.35, nil, nil, 0.62)
		block(body, G, { 0, 0.3, 0 }, { 3.2, 3.2, 3.4 }, GOAT)
		block(body, G, { 0, 2.0, -0.2 }, { 2.4, 0.4, 2.8 }, GOAT_TOP)
		block(body, G, { 0, -0.2, 3.0 }, { 2.2, 2.2, 3.4 }, GOAT)
		block(body, G, { 0, 0.95, 2.9 }, { 1.6, 0.35, 3.0 }, GOAT_TOP)
		block(body, G, { 0, -0.4, 4.8 }, { 1.6, 1.2, 0.3 }, DARK)
		Common.tuft(
			body,
			place(G, { 0, -1.3, 3.6 }),
			turn(G, { 0, -1, -0.3 }),
			turn(G, { 1, 0, 0 }),
			3,
			0.35,
			1.8,
			0.5,
			turn(G, { 0, 0, 1 }),
			{ GOAT, GOAT_TOP },
			7
		)
		for _, s in { 1, -1 } do
			glare(body, frame({ 1.65 * s, 0.6, 0.9 }, -0.3 * s, 0, 0, G), s, DARK, VIOLET, 1.1, 0.4)
			spike(body, G, { 1.5 * s, 1.0, -0.8 }, { 3.2 * s, 0.2, -1.6 }, 1.0, 0.4, { 0, 1, 0 }, GOAT)
			-- Winding up, back, down and forward again as they spread out sideways.
			local points = Common.spiral(
				place(G, { 1.3 * s, 0.9, -1.2 }),
				turn(G, { -1, 0, 0 }),
				turn(G, { 0, 1, 0 }),
				1.1,
				-1.6 * s,
				1.5,
				0.5,
				9
			)
			Common.branch(body, points, 1.0, HORN, VIOLET, NEON)
			for p = 3, 7, 2 do
				Common.band(body, points[p], points[p + 1], 0.5, 0.8 - p * 0.05, 0.8 - p * 0.05, VIOLET)
			end
		end

		-- The lion's head: a broad skull and muzzle, golden eyes glaring from under a heavy brow, a mane of fire all
		-- round it, and its jaw (a limb of its own) open on fangs and flames.
		local head = pet:limb("Head", { 0, 12.6, 7.8 })
		local H = frame({ 0, 13.4, 8.8 }, 0, -0.08, nil, nil, 0.85)
		block(head, H, { 0, 0.4, 0 }, { 5.0, 4.4, 4.6 }, LION)
		block(head, H, { 0, 2.65, -0.2 }, { 3.8, 0.5, 3.8 }, LION_TOP)
		block(head, H, { 0, -0.2, 3.4 }, { 3.6, 2.6, 3.0 }, LION)
		block(head, H, { 0, 1.15, 3.2 }, { 2.6, 0.4, 2.8 }, LION_TOP, nil, 0, -0.08)
		block(head, H, { 0, 0.55, 5.0 }, { 1.8, 1.0, 0.6 }, DARK)
		block(head, H, { 0, -1.4, 3.2 }, { 3.2, 0.5, 3.0 }, MOUTH)
		block(head, H, { 0, -1.7, 1.4 }, { 2.6, 1.0, 2.4 }, LAVA, NEON)
		local jaw = pet:limb("Jaw", place(H, { 0, -1.8, 0 }), "Head")
		local jawBack, jawFront = { 0, -2.0, 0.2 }, { 0, -3.4, 4.6 }
		seg(jaw, H, jawBack, jawFront, 3.0, 1.1, LION)
		seg(jaw, H, vadd(jawBack, { 0, -0.5, 0.3 }), vadd(jawFront, { 0, -0.45, -0.3 }), 2.4, 0.4, BELLY)
		for _, s in { 1, -1 } do
			for t = 0, 2 do
				local z = 2.6 + t * 0.9
				local long = if t == 2 then 1.5 else 0.7
				spike(
					head,
					H,
					{ 1.5 * s, -1.55, z },
					{ 1.45 * s, -1.55 - long, z + 0.1 },
					0.42,
					0.38,
					{ s, 0, 0 },
					TOOTH
				)
			end
			spike(jaw, H, { 1.2 * s, -2.6, 4.2 }, { 1.15 * s, -1.6, 4.1 }, 0.42, 0.38, { s, 0, 0 }, TOOTH)
			glare(head, frame({ 2.45 * s, 1.0, 1.6 }, -0.25 * s, 0, 0, H), s, DARK, GOLD_EYE, 1.2, 0.45)
			local brow = frame({ 1.6 * s, 1.85, 1.6 }, -0.2 * s, -0.3, -0.1 * s, H)
			block(head, brow, { 0, 0, 0 }, { 1.8, 0.8, 2.4 }, LION_TOP)
			spike(head, H, { 1.8 * s, 2.4, -0.8 }, { 2.4 * s, 3.8, -1.4 }, 1.2, 0.5, { 0, 0, 1 }, LION)
		end
		-- The mane of fire, all round the head.
		for a = 0, 9 do
			local angle = a * math.pi * 2 / 10
			local out = { math.sin(angle), math.cos(angle), 0 }
			flame(
				head,
				place(H, { 2.2 * out[1], 0.3 + 2.0 * out[2], -1.6 }),
				vnorm(turn(H, { 0, 0, -1 })),
				turn(H, out),
				2.6 * 0.85,
				(if a % 2 == 0 then 3.4 else 2.6) * 0.85,
				0.34,
				FIRE
			)
		end
		jaw:fire(place(H, { 0, -2.0, 3.4 }), 2.4, FLAME, FLAME_HOT)

		-- Legs: heavy forelegs, haunches, and broad paws with dark claws.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 2.0, 8.8, 4.6 }, function(leg)
			block(leg, W, { 2.3, 8.4, 4.6 }, { 2.4, 3.8, 3.4 }, LION, nil, 0, 0, 0.08)
			seg(leg, W, { 2.3, 7.6, 4.8 }, { 2.4, 4.4, 4.2 }, 2.2, 2.4, LION, nil, { 0, 0, 1 }, 0.6)
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 2.4, 4.4, 4.2 }, function(shin)
			seg(shin, W, { 2.4, 4.6, 4.2 }, { 2.4, 1.0, 4.8 }, 1.9, 2.0, LION, nil, { 0, 0, 1 }, 0.5)
			block(shin, W, { 2.4, 0.6, 5.4 }, { 2.4, 1.2, 2.6 }, LION)
			toes(shin, { 2.4, 0, 6.4 }, 3, 0.75, 0.9, 0.75, LION, CLAW)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 2.0, 8.8, -4.6 }, function(leg)
			local thigh = frame({ 2.4, 7.6, -4.4 }, 0, 0.3, 0.06)
			block(leg, thigh, { 0, 0, 0 }, { 2.4, 4.6, 3.8 }, LION)
			block(leg, thigh, { 0.2, 1.6, 0 }, { 2.2, 1.4, 3.9 }, LION_TOP)
			seg(leg, W, { 2.5, 6.0, -4.0 }, { 2.5, 4.0, -3.0 }, 2.0, 2.2, LION, nil, { 0, 0, 1 }, 0.6)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 2.5, 4.0, -3.0 }, function(shin)
			seg(shin, W, { 2.5, 4.2, -3.0 }, { 2.5, 1.6, -5.0 }, 1.8, 1.9, LION, nil, { 0, 0, 1 }, 0.5)
			seg(shin, W, { 2.5, 1.8, -5.0 }, { 2.5, 0.8, -4.2 }, 1.5, 1.5, LION, nil, { 0, 0, 1 }, 0.5)
			block(shin, W, { 2.5, 0.55, -3.6 }, { 2.2, 1.1, 2.4 }, LION)
			toes(shin, { 2.5, 0, -2.6 }, 3, 0.7, 0.8, 0.7, LION, CLAW)
		end, "BackLeftLeg")

		-- The serpent tail, rearing up over its back, scaled in green and black, a snake's head at its end.
		local tail = pet:limb("Tail", { 0, 9.4, -7.0 })
		local links = {
			{ 0, 9.4, -6.8, 1.8, 1.8 },
			{ 0.3, 10.2, -9.2, 1.6, 1.6 },
			{ 0.8, 12.0, -10.8, 1.45, 1.45 },
			{ 1.2, 14.2, -11.2, 1.3, 1.3 },
			{ 1.2, 16.0, -10.2, 1.2, 1.2 },
			{ 1.0, 16.8, -8.6, 1.1, 1.1 },
		}
		local snake = chain(tail, W, links, { color = SNAKE, top = SNAKE_TOP, belly = SNAKE_BELLY, stripe = SNAKE_TOP })
		Common.spines(tail, snake, 0.35, SNAKE_TOP)
		local Sn = frame({ 1.0, 16.9, -7.6 }, 0, -0.5, nil, nil, 0.5)
		block(tail, Sn, { 0, 0, 0 }, { 2.6, 1.8, 3.0 }, SNAKE)
		block(tail, Sn, { 0, 1.0, -0.1 }, { 2.0, 0.3, 2.6 }, SNAKE_TOP)
		block(tail, Sn, { 0, -0.2, 2.2 }, { 2.0, 1.3, 1.8 }, SNAKE)
		block(tail, Sn, { 0, -0.95, 1.4 }, { 1.8, 0.3, 2.6 }, MOUTH)
		for _, s in { 1, -1 } do
			glare(tail, frame({ 1.3 * s, 0.35, 0.6 }, -0.3 * s, 0, 0, Sn), s, DARK, VENOM, 1.0, 0.35)
			spike(tail, Sn, { 0.6 * s, -1.0, 2.4 }, { 0.6 * s, -2.4, 2.6 }, 0.45, 0.4, { 0, 0, 1 }, TOOTH)
		end
		seg(tail, Sn, { 0, -0.8, 2.6 }, { 0, -1.0, 4.6 }, 0.3, 0.15, rgb(200, 40, 60))

		pet:light(rgb(255, 150, 50), 2.6, 26)
		pet:particles("Embers", rgb(255, 190, 70), 16)
		pet:aura(rgb(255, 120, 40), rgb(200, 120, 255))
		pet:seat(0, 11.8, 0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Obsidian Goat: a mountain goat of glossy black obsidian split by glowing lava cracks, a shaggy coat of
-- obsidian shards hanging down its flanks and a mane of them down its neck, glassy facets catching the light on its
-- shoulders and haunches, a crest of obsidian crystals glowing at their points over its withers, a lava fissure down
-- its chest, great horns curling back ringed in lava, a lava blaze down its face, slitted eyes glowing orange, glowing
-- nostrils, a long beard of shards, lava bands at its knees, hooves glowing at their rims, and a flame-tipped tail.

Volcano.ObsidianGoat = {
	name = "Obsidian Goat",
	skeleton = "Quadruped",
	gait = "Hop",
	run = "GallopRun",
	scale = 1,
	draw = function(pet)
		local OBSIDIAN = rgb(30, 24, 34)
		local SHEEN = rgb(64, 54, 74)
		local GLASS = rgb(96, 84, 112)
		local LAVA = rgb(255, 110, 24)
		local EMBER = rgb(255, 200, 80)
		local EYE = rgb(255, 150, 30)
		local HORN = rgb(46, 36, 50)

		local body = pet:limb("Body", { 0, 4.6, 0 })
		local trunk = chain(
			body,
			W,
			{ { 0, 4.7, 1.8, 2.2, 2.6 }, { 0, 4.6, 0, 2.6, 2.8 }, { 0, 4.6, -1.8, 2.4, 2.6 } },
			{
				color = OBSIDIAN,
				top = SHEEN,
				belly = OBSIDIAN,
			}
		)
		Common.cracks(body, trunk, LAVA, 0.3, 1)
		-- A shaggy coat of shards hanging down its flanks, and glassy facets on its shoulders and haunches.
		Common.fringe(body, trunk, 3, 0.42, 0.5, { OBSIDIAN, SHEEN, OBSIDIAN }, 2)
		for _, s in { 1, -1 } do
			for _, i in { 1, 2 } do
				local b = trunk[i]
				local w, h, len = b[3][1], b[3][2], b[3][3]
				block(
					body,
					W,
					on(b, s * w * 0.42, h * 0.22, 0),
					{ 0.4, h * 0.5, len * 0.55 },
					GLASS,
					nil,
					0.3 * s,
					0.15,
					0.25 * s
				)
			end
		end
		-- A crest of obsidian crystals over its withers, glowing at their points.
		Common.crystals(body, trunk, 0.55, OBSIDIAN, LAVA, 3, function(i)
			return i == 1
		end)
		-- A lava fissure down its chest.
		local chest = { 0, 5.4, 2.98 }
		seg(body, W, chest, { 0.2, 4.4, 2.98 }, 0.26, 0.2, LAVA, NEON, { 0, 0, 1 }, 0.15)
		seg(body, W, { 0.2, 4.4, 2.98 }, { -0.1, 3.7, 2.9 }, 0.24, 0.2, LAVA, NEON, { 0, 0, 1 }, 0.15)
		seg(body, W, { 0.2, 4.8, 2.98 }, { 0.6, 4.3, 2.94 }, 0.2, 0.2, LAVA, NEON, { 0, 0, 1 }, 0.12)
		-- The neck, a mane of shards down it.
		local neck = chain(
			body,
			W,
			{ { 0, 6.6, 2.8, 1.2, 1.3 }, { 0, 5.6, 2.4, 1.6, 1.8 } },
			{ color = OBSIDIAN, top = SHEEN, dorsal = { 0, 0.5, -1 } }
		)
		Common.mane(body, neck, 3, 0.7, 0.4, { SHEEN, OBSIDIAN }, 5)

		-- The head: a lava blaze down the face, slitted eyes, glowing nostrils, a long beard, and great horns.
		local head = pet:limb("Head", { 0, 6.6, 2.8 })
		local H = frame({ 0, 7.0, 3.3 }, 0, -0.35, nil, nil, 0.5)
		block(head, H, { 0, 0.2, 0 }, { 2.6, 2.4, 2.6 }, OBSIDIAN)
		block(head, H, { 0, -0.4, 2.4 }, { 1.8, 1.6, 2.6 }, OBSIDIAN)
		block(head, H, { 0, 0.5, 2.4 }, { 1.4, 0.3, 2.4 }, SHEEN)
		seg(head, H, { 0, 1.42, -0.2 }, { 0, 0.72, 2.6 }, 0.4, 0.2, LAVA, NEON, nil, 0.2)
		for _, s in { 1, -1 } do
			block(head, H, { 0.4 * s, -0.3, 3.72 }, { 0.35, 0.3, 0.12 }, EMBER, NEON)
		end
		Common.tuft(
			head,
			place(H, { 0, -1.3, 2.6 }),
			turn(H, { 0, -1, -0.15 }),
			turn(H, { 1, 0, 0 }),
			3,
			0.28,
			2.0,
			0.4,
			turn(H, { 0, 0, 1 }),
			{ SHEEN, OBSIDIAN, SHEEN },
			1
		)
		block(head, H, { 0, -1.1, 2.4 }, { 1.2, 0.4, 1.0 }, OBSIDIAN)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.33 * s, 0.4, 0.7 }, -0.3 * s, 0, 0, H), s, OBSIDIAN, EYE, 0.9, 0.3)
			spike(head, H, { 1.2 * s, 0.6, -0.6 }, { 2.6 * s, 0.2, -1.2 }, 0.8, 0.3, { 0, 1, 0 }, OBSIDIAN)
			block(head, H, { 1.75 * s, 0.45, -0.85 }, { 0.6, 0.3, 0.1 }, LAVA, NEON)
			local coil = Common.spiral(
				place(H, { 1.0 * s, 0.8, -1.0 }),
				{ -1, 0, 0 },
				{ 0, 1, 0.2 },
				0.9,
				-1.0 * s,
				1.1,
				0.4,
				8
			)
			Common.branch(head, coil, 0.6, HORN, LAVA, NEON)
			for p = 2, 6, 2 do
				band(head, coil[p], coil[p + 1], 0.5, 0.5 - p * 0.03, 0.5 - p * 0.03, LAVA)
			end
		end

		-- Legs: lava bands at the knees, hooves glowing at their rims.
		local function hoof(at: Vec, knee: Vec, foot: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 0.7, 0.5, 0.8 }, OBSIDIAN)
				block(limb, W, vadd(at, { 0, -0.16, 0 }), { 0.76, 0.16, 0.86 }, LAVA, NEON)
				band(limb, knee, foot, 0.08, 0.5, 0.5, LAVA)
				block(limb, W, vadd(at, { 0, 0.05, -0.5 }), { 0.3, 0.3, 0.3 }, SHEEN)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 0.8, 3.8, 1.8 },
			{ 0.85, 1.8, 1.9 },
			{ 0.85, 0.4, 2.0 },
			0.7,
			0.55,
			OBSIDIAN,
			hoof({ 0.85, 0.3, 2.05 }, { 0.85, 1.8, 1.9 }, { 0.85, 0.4, 2.0 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 0.8, 4.0, -1.8 },
			{ 0.85, 2.0, -2.1 },
			{ 0.85, 0.4, -1.9 },
			0.8,
			0.55,
			OBSIDIAN,
			hoof({ 0.85, 0.3, -1.85 }, { 0.85, 2.0, -2.1 }, { 0.85, 0.4, -1.9 })
		)

		-- A short tail, tipped with flame.
		local tail = pet:limb("Tail", { 0, 5.2, -2.2 })
		spike(tail, W, { 0, 5.2, -2.2 }, { 0, 6.0, -3.4 }, 0.6, 0.4, { 1, 0, 0 }, OBSIDIAN)
		flame(tail, { 0, 5.85, -3.2 }, { 0, 0, -1 }, { 0, 1, 0 }, 0.5, 0.9, 0.16, { LAVA, EMBER })
		pet:seat(0, 6.3, -0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Cinder Boar: a hulking charcoal boar split by glowing lava, a crest of fire along its neck and a tuft
-- of it on its rump, coarse bristles, great curving tusks tipped with lava, a broad snout, small eyes glaring orange,
-- and heavy hooves. Shelved when the Blaze Stallion took its place (decided 26 Nov 2026): players keep theirs.

Volcano.CinderBoar = {
	name = "Cinder Boar",
	shelved = "Epic",
	skeleton = "Quadruped",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local CHAR = rgb(54, 44, 44)
		local TOP = rgb(80, 66, 64)
		local DARK = rgb(24, 20, 20)
		local LAVA = rgb(255, 100, 24)
		local HOT = rgb(255, 200, 90)
		local TUSK = rgb(240, 230, 210)
		local SNOUT = rgb(120, 70, 70)
		local EYE = rgb(255, 130, 30)
		local FIRE = { LAVA, HOT, rgb(255, 240, 200) }

		local body = pet:limb("Body", { 0, 5.2, 0 })
		local trunk = chain(body, W, {
			{ 0, 6.0, 3.4, 3.6, 4.4 },
			{ 0, 5.8, 1.0, 4.0, 4.6 },
			{ 0, 5.4, -1.8, 3.8, 4.0 },
			{ 0, 5.4, -3.8, 3.2, 3.6 },
		}, { color = CHAR, top = TOP, belly = DARK })
		Common.cracks(body, trunk, LAVA, 0.36, 2)
		Common.mane(body, trunk, 3, 0.3, 0.5, { DARK, TOP }, 3)
		Common.fringe(body, trunk, 3, 0.25, 0.5, { CHAR, DARK }, 4)
		-- Fire along the crest of its neck and on its rump.
		for _, b in { trunk[1], trunk[3] } do
			local axes, size = b[2], b[3]
			flame(body, on(b, 0, size[2] * 0.5, 0), axes[3], axes[2], size[3] * 1.0, size[2] * 0.8, 0.3, FIRE)
		end
		body:fire(on(trunk[1], 0, trunk[1][3][2] * 0.9, 0), 2.6, rgb(255, 96, 20), rgb(255, 214, 70))
		local head = pet:limb("Head", { 0, 6.0, 4.6 })
		local H = frame({ 0, 5.6, 5.8 }, 0, -0.25, nil, nil, 0.7)
		seg(head, W, { 0, 6.0, 3.4 }, place(H, { 0, 0.3, -0.6 }), 3.0, 3.0, CHAR, nil, nil, 0.4)
		block(head, H, { 0, 0.3, 0 }, { 3.6, 3.2, 3.0 }, CHAR)
		block(head, H, { 0, -0.3, 2.4 }, { 2.6, 2.2, 2.4 }, CHAR)
		block(head, H, { 0, -0.5, 3.8 }, { 2.2, 1.6, 0.6 }, SNOUT)
		for _, s in { 1, -1 } do
			block(head, H, { 0.5 * s, -0.4, 4.12 }, { 0.4, 0.5, 0.1 }, DARK)
			glare(head, frame({ 1.55 * s, 0.8, 0.9 }, -0.3 * s, 0, 0, H), s, DARK, EYE, 0.8, 0.3)
			spike(head, H, { 1.3 * s, 1.6, -0.6 }, { 2.4 * s, 2.6, -1.4 }, 1.0, 0.4, { 0, 0, 1 }, CHAR)
			local tusk = {
				place(H, { 1.1 * s, -1.0, 2.8 }),
				place(H, { 1.8 * s, -0.6, 3.8 }),
				place(H, { 2.0 * s, 0.8, 4.4 }),
				place(H, { 1.6 * s, 2.0, 4.2 }),
			}
			Common.branch(head, tusk, 0.7, TUSK, LAVA, NEON)
		end
		local function hoof(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 1.2, 0.7, 1.3 }, DARK)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 1.3, 4.4, 3.2 },
			{ 1.4, 2.2, 3.4 },
			{ 1.4, 0.5, 3.4 },
			1.3,
			1.0,
			CHAR,
			hoof({ 1.4, 0.35, 3.5 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 1.3, 4.4, -3.2 },
			{ 1.4, 2.4, -3.6 },
			{ 1.4, 0.5, -3.3 },
			1.4,
			1.0,
			CHAR,
			hoof({ 1.4, 0.35, -3.2 })
		)
		local tail = pet:limb("Tail", { 0, 6.2, -4.4 })
		seg(tail, W, { 0, 6.2, -4.3 }, { 0.3, 5.0, -5.0 }, 0.3, 0.3, CHAR, nil, nil, 0.2)
		Common.tuft(
			tail,
			{ 0.3, 5.0, -5.0 },
			{ 0, -1, -0.3 },
			{ 1, 0, 0 },
			2,
			0.2,
			0.7,
			0.3,
			{ 0, 0, 1 },
			{ LAVA },
			1,
			NEON
		)
		pet:seat(0, 8.4, -0.7)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Volcano Tortoise: a great tortoise whose shell is a volcano: plates of basalt with lava glowing through
-- every crack, rivers of lava running down from a cone of rock on its back whose crater glows and burns, a scaly
-- head with a hooked beak and glowing eyes, and stumpy legs plated in rock.

Volcano.VolcanoTortoise = {
	name = "Volcano Tortoise",
	skeleton = "Quadruped",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local ROCK = rgb(78, 68, 64)
		local ROCK_TOP = rgb(110, 98, 92)
		local ROCK_DARK = rgb(50, 44, 44)
		local MAGMA = rgb(140, 40, 22)
		local LAVA = rgb(255, 110, 26)
		local HOT = rgb(255, 210, 90)
		local SKIN = rgb(96, 80, 64)
		local SKIN_DARK = rgb(64, 52, 44)
		local EYE = rgb(255, 160, 40)

		local function stone(t: Tile): (Color?, string?)
			local n = Kit.patches(t.at, 3)
			if n > 0.75 then
				return MAGMA, nil
			elseif t.normal[2] > 0.6 then
				return ROCK_TOP, nil
			elseif n < 0.3 then
				return ROCK_DARK, nil
			end
			return ROCK, nil
		end

		-- The shell: a dome of basalt plates over molten rock, the volcano rising from its back.
		local body = pet:limb("Body", { 0, 4.6, -1.0 })
		Segmented.boulder(body, W, { 0, 4.8, -1.2 }, { 5.0, 4.2, 7.0 }, 6, 16, {
			thick = 0.8,
			gap = 0.24,
			core = LAVA,
			crack = LAVA,
			crackShare = 0.35,
			seed = 2,
			pick = stone,
		})
		local cone = { 0, 8.4, -2.4 }
		for k, step in { { 5.0, 1.6, 0 }, { 3.8, 1.6, 0.4 }, { 2.8, 1.4, 0.8 } } do
			block(
				body,
				W,
				vadd(cone, { 0, (k - 1) * 1.4, 0 }),
				{ step[1], step[2], step[1] },
				if k == 2 then ROCK_DARK else ROCK,
				nil,
				step[3]
			)
		end
		block(body, W, vadd(cone, { 0, 3.5, 0 }), { 2.0, 0.4, 2.0 }, LAVA, NEON, 0.8)
		body:fire(vadd(cone, { 0, 4.4, 0 }), 4, rgb(255, 96, 20), rgb(255, 214, 70))
		-- Rivers of lava running down the shell from the crater.
		for r = 0, 3 do
			local a = r * math.pi / 2 + 0.4
			local points = {}
			for k = 0, 4 do
				local theta = 1.2 - k * 0.28
				local phi = a + (Kit.noise({ r, k, 2 }) - 0.5) * 0.4
				table.insert(points, {
					5.0 * math.cos(theta) * math.sin(phi) * 1.04,
					4.8 + 4.2 * math.sin(theta) * 1.04,
					-1.2 + 7.0 * math.cos(theta) * math.cos(phi) * 1.04,
				})
			end
			for k = 1, #points - 1 do
				seg(body, W, points[k], points[k + 1], 0.5, 0.4, if k == 1 then HOT else LAVA, NEON, nil, 0.3)
			end
		end
		-- The head: scaly, a hooked beak, eyes glowing.
		local head = pet:limb("Head", { 0, 4.2, 5.2 })
		local H = frame({ 0, 4.6, 6.8 }, 0, 0.1, nil, nil, 0.9)
		seg(head, W, { 0, 4.0, 4.6 }, place(H, { 0, -0.2, -0.8 }), 2.0, 2.0, SKIN, nil, nil, 0.4)
		block(head, H, { 0, 0, 0 }, { 2.4, 2.0, 2.6 }, SKIN)
		block(head, H, { 0, 1.05, 0 }, { 1.8, 0.2, 2.0 }, SKIN_DARK)
		spike(head, H, { 0, -0.1, 1.2 }, { 0, -0.9, 1.9 }, 1.4, 1.0, { 1, 0, 0 }, ROCK_DARK)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.22 * s, 0.35, 0.4 }, -0.3 * s, 0, 0, H), s, SKIN_DARK, EYE, 0.7, 0.3)
		end
		local function foot(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 2.2, 0.8, 2.2 }, SKIN_DARK)
				for k = -1, 1 do
					block(limb, W, vadd(at, { k * 0.7, -0.1, 1.05 }), { 0.5, 0.5, 0.3 }, ROCK_DARK)
				end
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 3.6, 3.4, 3.6 },
			{ 4.4, 2.0, 4.0 },
			{ 4.4, 0.5, 4.2 },
			2.0,
			1.8,
			SKIN,
			foot({ 4.4, 0.4, 4.3 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 3.6, 3.4, -6.0 },
			{ 4.4, 2.0, -6.4 },
			{ 4.4, 0.5, -6.6 },
			2.0,
			1.8,
			SKIN,
			foot({ 4.4, 0.4, -6.4 })
		)
		local tail = pet:limb("Tail", { 0, 3.2, -8.0 })
		spike(tail, W, { 0, 3.2, -7.8 }, { 0, 2.0, -9.6 }, 1.0, 0.8, { 1, 0, 0 }, SKIN)
		pet:light(LAVA, 2.4, 28)
		pet:particles("Embers", rgb(255, 180, 60), 16)
		pet:aura(rgb(255, 110, 30), rgb(255, 220, 120))
		pet:seat(0, 9.2, 2.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Fire Salamander: a long glossy black salamander, drawn at twice the scale of the zone's others (the owner
-- asked for it), with bright spots glowing orange and gold along its back and flanks, ridged sides, lava cracks
-- down them, a row of dark red knobs either side of its spine, a crest of flames down its back and tail, a broad
-- flat head with glowing eyes, glowing glands swelling behind them, ember nostrils and a red jaw, and splayed,
-- spotted legs with glowing toes.

Volcano.FireSalamander = {
	name = "Fire Salamander",
	skeleton = "LowSlung",
	gait = "Crawl",
	scale = 2,
	draw = function(pet)
		local BLACK = rgb(28, 24, 30)
		local SHEEN = rgb(60, 54, 66)
		local BELLY = rgb(100, 40, 30)
		local KNOB = rgb(140, 40, 30)
		local SPOT = rgb(255, 160, 30)
		local SPOT_2 = rgb(255, 220, 80)
		local LAVA = rgb(255, 100, 24)
		local HOT = rgb(255, 200, 90)
		local FIRE = { LAVA, HOT, rgb(255, 240, 200) }

		-- Spots glowing along the back and flanks of a stretch, ridges down its sides, and flames along its spine.
		local function spots(limb: Limb, blocks: { Common.ChainBlock }, seed: number)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				for _, s in { 1, -1 } do
					local n = Kit.noise({ seed, i, s })
					limb:part(
						on(b, s * size[1] * 0.3, size[2] * 0.5 + 0.02, (n - 0.5) * size[3] * 0.6),
						{ size[1] * 0.3, 0.12, size[3] * 0.3 },
						axes,
						if (i + s) % 2 == 0 then SPOT else SPOT_2,
						NEON
					)
					limb:part(
						on(b, s * (size[1] * 0.5 + 0.02), size[2] * 0.1, (0.5 - n) * size[3] * 0.5),
						{ 0.12, size[2] * 0.3, size[3] * 0.22 },
						axes,
						if (i + s) % 2 == 0 then SPOT_2 else SPOT,
						NEON
					)
					for g = 1, 2 do
						limb:part(
							on(b, s * (size[1] * 0.5 + 0.01), -size[2] * 0.12, (g / 3 - 0.5) * size[3]),
							{ 0.1, size[2] * 0.5, 0.14 },
							axes,
							SHEEN
						)
					end
				end
				flame(limb, on(b, 0, size[2] * 0.45, 0), axes[3], axes[2], size[3] * 1.0, size[2] * 1.2, 0.26, FIRE)
			end
		end

		local body = pet:limb("Body", { 0, 1.8, 0 })
		local trunk = chain(body, W, {
			{ 0, 1.8, 4.0, 2.6, 1.8 },
			{ 0, 1.9, 1.4, 3.0, 2.0 },
			{ 0, 1.9, -1.4, 3.0, 2.0 },
			{ 0, 1.8, -3.8, 2.6, 1.8 },
		}, { color = BLACK, top = SHEEN, belly = BELLY })
		spots(body, trunk, 1)
		Common.scutes(body, trunk, KNOB)
		Common.cracks(body, trunk, LAVA, 0.16, 4)
		body:fire(on(trunk[2], 0, 2.4, 0), 2.4, rgb(255, 96, 20), rgb(255, 214, 70))

		-- A broad, flat head: glowing eyes with glands swelling behind them, ember nostrils and a red jaw.
		local head = pet:limb("Head", { 0, 1.8, 4.6 })
		block(head, W, { 0, 1.8, 5.6 }, { 3.0, 1.4, 2.6 }, BLACK)
		seg(head, W, { 0, 1.8, 3.8 }, { 0, 1.8, 4.9 }, 2.6, 1.5, BLACK, nil, nil, 0.3)
		block(head, W, { 0, 2.55, 5.5 }, { 2.4, 0.2, 2.0 }, SHEEN)
		block(head, W, { 0, 1.35, 6.92 }, { 2.2, 0.12, 0.1 }, BELLY)
		block(head, W, { 0, 1.18, 5.5 }, { 2.8, 0.3, 2.4 }, BELLY)
		for _, s in { 1, -1 } do
			block(head, W, { 0.9 * s, 2.7, 5.6 }, { 0.6, 0.4, 0.6 }, BLACK)
			block(head, W, { 0.9 * s, 2.85, 5.75 }, { 0.4, 0.2, 0.4 }, HOT, NEON)
			block(head, W, { 1.0 * s, 2.58, 4.6 }, { 0.8, 0.4, 1.2 }, SPOT, NEON)
			block(head, W, { 1.0 * s, 2.5, 4.6 }, { 1.0, 0.3, 1.4 }, BLACK)
			block(head, W, { 0.45 * s, 2.05, 6.94 }, { 0.22, 0.16, 0.1 }, HOT, NEON)
			block(head, W, { 0.5 * s, 2.58, 6.4 }, { 0.36, 0.1, 0.36 }, SPOT_2, NEON)
		end

		-- Splayed legs, spotted, with glowing toes.
		local function foot(at: Vec, spot: Vec)
			return function(limb: Limb)
				for t = -1, 1 do
					Kit.taper(
						limb,
						vadd(at, { t * 0.3, 0.1, 0 }),
						vadd(at, { t * 0.55, 0.05, 0.8 }),
						0.3,
						0.24,
						{ 0, 1, 0 },
						SPOT,
						NEON
					)
				end
				Kit.egg(limb, spot, { 0.5, 0.5, 0.5 }, nil, SPOT_2, NEON)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 1.2, 1.6, 2.6 },
			{ 2.8, 1.8, 3.0 },
			{ 3.4, 0.3, 3.4 },
			0.8,
			0.7,
			BLACK,
			foot({ 3.4, 0.2, 3.6 }, { 2.0, 2.15, 2.8 })
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 1.2, 1.6, -2.6 },
			{ 2.8, 1.8, -3.0 },
			{ 3.4, 0.3, -2.8 },
			0.9,
			0.7,
			BLACK,
			foot({ 3.4, 0.2, -2.6 }, { 2.0, 2.2, -2.8 })
		)
		local tail = pet:limb("Tail", { 0, 1.8, -4.2 })
		local tailBlocks = chain(tail, W, {
			{ 0, 1.8, -4.2, 2.4, 1.7 },
			{ 0.6, 1.6, -7.4, 2.0, 1.5 },
			{ 1.6, 1.4, -10.4, 1.6, 1.3 },
			{ 1.8, 1.2, -13.2, 1.2, 1.0 },
			{ 1.0, 1.0, -15.6, 0.7, 0.6 },
		}, { color = BLACK, top = SHEEN, belly = BELLY })
		spots(tail, tailBlocks, 2)
		Common.scutes(tail, tailBlocks, KNOB, function(i)
			return i <= 2
		end)
		tail:fire({ 1.0, 1.8, -15.4 }, 2.4, rgb(255, 96, 20), rgb(255, 214, 70))
		pet:light(LAVA, 2.2, 24)
		pet:particles("Embers", rgb(255, 180, 60), 14)
		pet:aura(rgb(255, 110, 30), rgb(255, 220, 120))
		pet:seat(0, 4.0, 0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Molten Rhino: a great armoured rhino of dark basalt, its hide in heavy plates of black obsidian with molten rock
-- glowing in the seams between them and in cracks across them, a belly of magma, a towering curved horn of
-- obsidian ringed with lava and white-hot at its tip with a second horn behind it, small fierce eyes, lava dripping
-- from its mouth, obsidian crystals bursting from its shoulder hump, a little volcano smoking on its rump, armoured
-- shoulders and pillar legs on three-toed hooves, and a short tail ending in fire.

Volcano.MoltenRhino = {
	name = "Molten Rhino",
	skeleton = "Strider",
	gait = "Stomp",
	run = "HeavyRun",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(50, 42, 46)
		local TOP = rgb(84, 72, 72)
		local PLATE = rgb(30, 24, 34)
		local PLATE_TOP = rgb(74, 58, 82)
		local DARK = rgb(20, 16, 20)
		local LAVA = rgb(255, 110, 26)
		local HOT = rgb(255, 214, 80)
		local MAGMA = rgb(232, 76, 20)
		local HORN = rgb(46, 36, 52)
		local NAIL = rgb(126, 112, 108)
		local EYE = rgb(255, 170, 40)
		local CRYSTAL = rgb(44, 34, 54)

		local body = pet:limb("Body", { 0, 9.4, 0 })
		local trunk = chain(body, W, {
			{ 0, 10.6, 7.6, 7.6, 8.2 },
			{ 0, 11.0, 3.6, 9.4, 9.6 },
			{ 0, 10.2, -1.4, 9.8, 9.0 },
			{ 0, 9.6, -6.2, 9.2, 8.2 },
			{ 0, 9.2, -9.8, 7.2, 6.6 },
		}, {
			color = HIDE,
			top = TOP,
			belly = MAGMA,
			bellyMaterial = NEON,
		})
		-- A great plate of obsidian on each flank of each block, bevelled top and bottom, lava glowing in the seams
		-- sunk between the plates and in a crack zigzagging down each.
		for i, b in trunk do
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				local out = s * (size[1] * 0.5 + 0.16)
				body:part(on(b, out, size[2] * 0.04, 0), { 0.66, size[2] * 0.62, size[3] * 0.84 }, axes, PLATE)
				body:part(on(b, out + s * 0.04, size[2] * 0.37, 0), { 0.74, 0.4, size[3] * 0.86 }, axes, PLATE_TOP)
				body:part(on(b, out - s * 0.06, -size[2] * 0.29, 0), { 0.6, 0.36, size[3] * 0.8 }, axes, DARK)
				body:part(
					on(b, s * (size[1] * 0.5 + 0.08), size[2] * 0.04, -size[3] * 0.47),
					{ 0.4, size[2] * 0.56, size[3] * 0.14 },
					axes,
					LAVA,
					NEON
				)
				local points = {}
				for k = 0, 3 do
					local sway = (Kit.noise({ i * 3, k, s }) - 0.5) * size[3] * 0.5
					table.insert(points, on(b, out + s * 0.36, size[2] * (0.3 - k * 0.17), sway))
				end
				for k = 1, 3 do
					seg(body, W, points[k], points[k + 1], 0.3, 0.2, LAVA, NEON, vscale(axes[1], s), 0.22)
				end
			end
		end
		Common.scutes(body, trunk, PLATE, function(i)
			return i == 2 or i == 3
		end)
		-- Obsidian crystals bursting from the shoulder hump.
		Common.crystals(body, trunk, 0.34, CRYSTAL, LAVA, 5, function(i)
			return i == 1
		end)
		-- A little volcano on its rump, its crater full of lava and on fire.
		do
			local b = trunk[4]
			local axes, size = b[2], b[3]
			for k = 0, 3 do
				body:part(
					on(b, 0, size[2] * 0.5 + 0.4 + k * 0.8, size[3] * 0.1),
					{ 5.2 - k * 1.1, 0.9, 4.6 - k * 1.0 },
					axes,
					if k == 3 then PLATE_TOP else PLATE
				)
			end
			local crater = on(b, 0, size[2] * 0.5 + 0.4 + 3 * 0.8 + 0.48, size[3] * 0.1)
			body:part(crater, { 1.6, 0.24, 1.4 }, axes, HOT, NEON)
			for _, s in { 1, -1 } do
				for _, d in { { 1, 0 }, { 0, 1 } } do
					local dir = vadd(vscale(axes[1], s * d[1]), vscale(axes[3], s * d[2]))
					spike(
						body,
						W,
						vadd(crater, vscale(dir, 0.6)),
						vadd(on(b, 0, size[2] * 0.5 + 0.5, size[3] * 0.1), vscale(dir, 2.4)),
						0.42,
						0.3,
						vcross(dir, axes[2]),
						LAVA,
						NEON
					)
				end
			end
			body:fire(vadd(crater, { 0, 0.4, 0 }), 3.2, rgb(255, 96, 20), rgb(255, 214, 70))
		end

		-- The head, long and low: a towering curved horn ringed with lava and a second behind it, small fierce eyes,
		-- tall ears glowing inside, armoured cheeks, and lava in its mouth dripping from its lips.
		local head = pet:limb("Head", { 0, 9.8, 9.4 })
		local H = frame({ 0, 8.4, 12.2 }, 0, -0.22)
		seg(head, W, { 0, 10.4, 7.6 }, place(H, { 0, 0.9, -2.0 }), 6.0, 6.4, HIDE, nil, nil, 0.8)
		seg(head, W, { 0, 13.0, 7.4 }, place(H, { 0, 3.0, -2.2 }), 3.6, 0.6, TOP, nil, nil, 0.4)
		band(head, { 0, 10.4, 7.6 }, place(H, { 0, 0.9, -2.0 }), 0.5, 6.0, 6.4, LAVA)
		block(head, H, { 0, 0.6, 0 }, { 5.0, 4.6, 5.0 }, HIDE)
		block(head, H, { 0, 2.95, -0.3 }, { 4.0, 0.4, 4.2 }, TOP)
		block(head, H, { 0, 2.1, 2.3 }, { 4.6, 1.0, 1.0 }, PLATE, nil, 0, -0.2)
		block(head, H, { 0, -0.2, 4.0 }, { 4.0, 3.6, 3.6 }, HIDE)
		block(head, H, { 0, 1.65, 3.9 }, { 3.2, 0.3, 3.2 }, TOP)
		block(head, H, { 0, -0.6, 6.2 }, { 3.4, 2.8, 1.4 }, HIDE)
		block(head, H, { 0, -1.55, 6.7 }, { 2.0, 1.0, 1.0 }, DARK)
		block(head, H, { 0, -1.8, 4.6 }, { 3.6, 0.32, 3.6 }, LAVA, NEON)
		block(head, H, { 0, -2.4, 4.2 }, { 3.4, 1.0, 3.4 }, HIDE)
		for _, s in { 1, -1 } do
			block(head, H, { 0.8 * s, -0.2, 6.95 }, { 0.5, 0.6, 0.14 }, DARK)
			glare(head, frame({ 2.55 * s, 0.9, 1.4 }, -0.25 * s, 0, 0, H), s, DARK, EYE, 0.9, 0.34)
			block(head, H, { 2.5 * s, -0.7, 2.2 }, { 0.5, 2.6, 3.6 }, PLATE)
			seg(head, H, { 2.75 * s, 0.2, 1.0 }, { 2.75 * s, -1.4, 2.8 }, 0.24, 0.2, LAVA, NEON, { s, 0, 0 })
			seg(head, H, { 0.9 * s, 3.18, -1.4 }, { 1.6 * s, 3.0, 1.2 }, 0.26, 0.2, LAVA, NEON, { 0, 1, 0 })
			spike(head, H, { 1.6 * s, 2.8, -1.8 }, { 2.5 * s, 5.2, -2.6 }, 1.3, 0.5, { 0, 0, 1 }, HIDE)
			spike(head, H, { 1.65 * s, 3.0, -1.5 }, { 2.4 * s, 4.7, -2.2 }, 0.7, 0.3, { 0, 0, 1 }, LAVA, NEON)
			spike(head, H, { 1.0 * s, -2.0, 5.8 }, { 1.05 * s, -3.4, 5.9 }, 0.45, 0.4, { 0, 0, 1 }, LAVA, NEON)
		end
		horn(
			head,
			H,
			{ { 0, 1.4, 5.0 }, { 0, 3.6, 6.2 }, { 0, 6.0, 6.5 }, { 0, 8.2, 5.8 }, { 0, 9.6, 4.4 } },
			2.6,
			HORN,
			LAVA,
			HOT,
			NEON
		)
		horn(head, H, { { 0, 2.2, 2.6 }, { 0, 3.8, 3.1 }, { 0, 5.1, 2.6 } }, 1.6, HORN, nil, HOT, NEON)

		-- Pillar legs under armoured shoulders and hips, lava glowing at the knees and ankles, on three-toed hooves.
		local function leg(name: string, hip: Vec, knee: Vec, foot: Vec, w: number, w2: number)
			pet:limbPair(name, (string.gsub(name, "Left", "Right")), hip, function(limb)
				seg(limb, W, vadd(hip, { 0, 1.2, 0 }), knee, w, w, HIDE, nil, { 0, 0, 1 }, w * 0.4)
				block(limb, W, vadd(hip, { 1.55, -0.8, 0.2 }), { 0.6, 4.4, w + 1.0 }, PLATE, nil, 0, 0, 0.12)
				block(limb, W, vadd(hip, { 1.75, 1.4, 0.2 }), { 0.7, 0.36, w + 1.1 }, PLATE_TOP, nil, 0, 0, 0.12)
				seg(
					limb,
					W,
					vadd(hip, { 1.9, 0.6, -0.8 }),
					vadd(hip, { 1.9, -2.2, 0.9 }),
					0.26,
					0.2,
					LAVA,
					NEON,
					{ 1, 0, 0 }
				)
				band(limb, vadd(hip, { 0, 1.2, 0 }), knee, 0.94, w, w, LAVA, { 0, 0, 1 })
			end)
			pet:limbPair(
				(string.gsub(name, "Leg", "Shin")),
				(string.gsub((string.gsub(name, "Leg", "Shin")), "Left", "Right")),
				knee,
				function(limb)
					seg(limb, W, knee, foot, w2, w2, HIDE, nil, { 0, 0, 1 }, w2 * 0.4)
					band(limb, knee, foot, 0.78, w2, w2, LAVA, { 0, 0, 1 })
					block(limb, W, { foot[1], 0.6, foot[3] + 0.3 }, { w2 + 0.8, 1.2, w2 + 0.8 }, DARK)
					for k = -1, 1 do
						block(
							limb,
							W,
							{ foot[1] + k * 1.1, 0.45, foot[3] + 0.3 + (w2 + 0.8) / 2 },
							{ 0.9, 0.9, 0.7 },
							NAIL
						)
					end
				end,
				name
			)
		end
		leg("FrontLeftLeg", { 3.2, 8.4, 6.4 }, { 3.5, 4.4, 6.8 }, { 3.5, 1.2, 6.9 }, 3.2, 2.8)
		leg("BackLeftLeg", { 3.2, 8.4, -7.6 }, { 3.5, 4.6, -8.2 }, { 3.5, 1.2, -7.6 }, 3.6, 3.0)

		-- A short tail ending in a tuft of fire.
		local tail = pet:limb("Tail", { 0, 10.2, -10.4 })
		seg(tail, W, { 0, 10.6, -10.0 }, { 0, 9.0, -11.6 }, 1.2, 1.2, HIDE, nil, nil, 0.4)
		seg(tail, W, { 0, 9.0, -11.6 }, { 0, 7.5, -12.0 }, 0.9, 0.9, HIDE, nil, nil, 0.3)
		Common.tuft(
			tail,
			{ 0, 7.6, -12.0 },
			{ 0, -1, -0.4 },
			{ 1, 0, 0 },
			3,
			0.3,
			1.2,
			0.5,
			{ 0, 0, 1 },
			{ LAVA, HOT },
			9,
			NEON
		)
		tail:fire({ 0, 7.2, -12.2 }, 1.6, rgb(255, 96, 20), rgb(255, 214, 70))

		pet:light(LAVA, 2.4, 26)
		pet:particles("Embers", rgb(255, 180, 60), 14)
		pet:aura(rgb(255, 100, 30), rgb(255, 220, 120))
		pet:seat(0, 15.0, -1.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Blaze Stallion: a powerful coal-black horse, its mane and tail streaming fire, a white-hot blaze down its face,
-- glowing eyes and nostrils, a few cracks of lava across its coat, muscled shoulders and hindquarters, and hooves
-- burning at the fetlock. An Epic: no light, sparkles or aura of its own (those are for Legendary and rarer).

Volcano.BlazeStallion = {
	name = "Blaze Stallion",
	skeleton = "Strider",
	run = "GallopRun",
	scale = 1,
	draw = function(pet)
		local COAT = rgb(38, 32, 36)
		local COAT_TOP = rgb(68, 58, 62)
		local BELLY = rgb(26, 22, 26)
		local MUZZLE = rgb(20, 16, 18)
		local HOOF = rgb(30, 24, 26)
		local LAVA = rgb(255, 110, 26)
		local HOT = rgb(255, 214, 80)
		local RED = rgb(255, 64, 20)
		local EYE = rgb(255, 180, 40)
		local FIRE = { RED, LAVA, HOT }

		local body = pet:limb("Body", { 0, 8.6, 0 })
		local trunk = chain(body, W, {
			{ 0, 9.2, 4.6, 3.4, 4.0 },
			{ 0, 9.0, 1.6, 4.0, 4.4 },
			{ 0, 8.8, -1.8, 4.0, 4.2 },
			{ 0, 9.0, -4.8, 3.8, 4.0 },
		}, { color = COAT, top = COAT_TOP, belly = BELLY })
		Common.cracks(body, trunk, LAVA, 0.3, 7, function(i)
			return i == 1 or i == 3
		end)
		-- The neck rising to the head, a mane of fire streaming back along it.
		local neck = chain(body, W, {
			{ 0, 13.0, 7.4, 2.0, 2.6 },
			{ 0, 11.6, 6.4, 2.6, 3.2 },
			{ 0, 10.0, 5.2, 3.2, 3.8 },
		}, { color = COAT, top = COAT_TOP, belly = BELLY, dorsal = { 0, 0.6, -1 } })
		Common.mane(body, neck, 4, 1.7, 0.8, { RED, LAVA, RED, LAVA }, 5, nil, NEON)
		for _, b in neck do
			local axes, size = b[2], b[3]
			flame(body, on(b, 0, size[2] * 0.5, 0), axes[3], axes[2], size[3] * 1.6, size[2] * 1.4, 0.4, FIRE)
		end
		body:fire(on(neck[1], 0, neck[1][3][2] * 0.6, 0), 3.0, rgb(255, 96, 20), rgb(255, 214, 70))
		body:fire(on(neck[2], 0, neck[2][3][2] * 0.6, 0), 2.6, rgb(255, 96, 20), rgb(255, 214, 70))
		-- Muscled shoulders and hindquarters.
		for _, s in { 1, -1 } do
			block(body, W, { 1.5 * s, 8.4, 4.0 }, { 1.2, 3.4, 2.8 }, COAT, nil, 0, 0, 0.1 * s)
			block(body, W, { 1.5 * s, 8.6, -4.4 }, { 1.4, 3.6, 3.2 }, COAT, nil, 0, 0, 0.08 * s)
			block(body, W, { 1.7 * s, 10.0, -4.4 }, { 1.0, 0.4, 3.0 }, COAT_TOP, nil, 0, 0, 0.08 * s)
		end

		-- The head, long and drooping to the nose: a white-hot blaze down its face, glowing eyes, nostrils of fire,
		-- pricked ears and a forelock of flame.
		local head = pet:limb("Head", { 0, 13.4, 7.6 })
		local H = frame({ 0, 14.2, 8.6 }, 0, -0.9)
		seg(head, W, { 0, 13.0, 7.2 }, place(H, { 0, 0, -0.4 }), 2.2, 2.6, COAT, nil, nil, 0.4)
		block(head, H, { 0, 0, 0 }, { 2.4, 2.6, 2.8 }, COAT)
		block(head, H, { 0, 1.35, -0.1 }, { 1.8, 0.3, 2.4 }, COAT_TOP)
		block(head, H, { 0, -0.2, 2.6 }, { 2.0, 2.1, 2.8 }, COAT)
		block(head, H, { 0, -0.3, 4.2 }, { 1.8, 1.8, 0.7 }, MUZZLE)
		block(head, H, { 0, -1.15, 3.1 }, { 1.7, 0.24, 2.0 }, MUZZLE)
		block(head, H, { 0, 1.32, 1.7 }, { 0.5, 0.14, 4.2 }, HOT, NEON)
		block(head, H, { 0, 0.85, 4.25 }, { 0.6, 0.6, 0.6 }, HOT, NEON)
		for _, s in { 1, -1 } do
			block(head, H, { 0.5 * s, -0.1, 4.6 }, { 0.36, 0.44, 0.12 }, LAVA, NEON)
			glare(head, frame({ 1.25 * s, 0.5, 0.4 }, -0.2 * s, 0, 0, H), s, MUZZLE, EYE, 0.7, 0.3)
			block(head, H, { 1.1 * s, -0.5, 0.6 }, { 0.3, 1.4, 1.6 }, COAT_TOP)
			spike(head, H, { 0.6 * s, 1.2, -1.2 }, { 0.75 * s, 2.5, -2.8 }, 0.8, 0.4, { 0, 0, 1 }, COAT)
			spike(head, H, { 0.6 * s, 1.25, -1.05 }, { 0.72 * s, 2.25, -2.3 }, 0.4, 0.2, { 0, 0, 1 }, LAVA, NEON)
		end
		flame(head, place(H, { 0, 1.4, -0.6 }), H.z, vadd(H.y, vscale(H.z, -0.5)), 1.6, 1.8, 0.3, FIRE)
		head:fire(place(H, { 0, 1.8, -0.8 }), 1.4, rgb(255, 96, 20), rgb(255, 214, 70))

		-- Long legs, the hind ones bending at the hock, on hooves burning at the fetlock.
		local function hoof(foot: Vec)
			return function(limb: Limb)
				block(limb, W, { foot[1], 0.45, foot[3] + 0.1 }, { 1.4, 0.9, 1.5 }, HOOF)
				band(limb, { foot[1], 2.0, foot[3] }, { foot[1], 0.8, foot[3] }, 0.8, 1.1, 1.1, LAVA)
				flame(limb, { foot[1], 1.2, foot[3] - 0.2 }, { 0, 0, -1 }, { 0, 1, 0 }, 1.2, 1.3, 0.24, FIRE)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 1.4, 8.2, 4.4 },
			{ 1.5, 4.4, 4.8 },
			{ 1.5, 0.9, 4.5 },
			1.5,
			1.0,
			COAT,
			hoof({ 1.5, 0.9, 4.5 }),
			"FrontLeftShin"
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 1.4, 8.6, -4.4 },
			{ 1.5, 4.8, -5.4 },
			{ 1.5, 0.9, -4.6 },
			1.8,
			1.0,
			COAT,
			hoof({ 1.5, 0.9, -4.6 }),
			"BackLeftShin"
		)

		-- A tail of fire streaming back.
		local tail = pet:limb("Tail", { 0, 9.6, -6.4 })
		seg(tail, W, { 0, 10.2, -4.8 }, { 0, 9.2, -7.4 }, 1.0, 1.0, COAT, nil, nil, 0.3)
		Common.tuft(
			tail,
			{ 0, 9.2, -7.3 },
			{ 0, -0.6, -1 },
			{ 1, 0, 0 },
			4,
			0.45,
			4.4,
			1.5,
			{ 0, 1, 0 },
			{ RED, LAVA, RED, LAVA },
			11,
			NEON
		)
		Common.tuft(
			tail,
			{ 0, 9.4, -7.2 },
			{ 0, -0.2, -1 },
			{ 1, 0, 0 },
			3,
			0.5,
			3.2,
			1.2,
			{ 0, 1, 0 },
			{ LAVA, RED, HOT },
			12,
			NEON
		)
		Common.tuft(
			tail,
			{ 0, 9.0, -7.2 },
			{ 0, -1, -0.6 },
			{ 1, 0, 0 },
			2,
			0.6,
			3.0,
			1.0,
			{ 0, 1, 0 },
			{ RED, LAVA },
			13,
			NEON
		)
		tail:fire({ 0, 8.6, -8.6 }, 3.0, rgb(255, 96, 20), rgb(255, 214, 70))

		pet:seat(0, 11.2, -0.8)
	end,
}

return Volcano
