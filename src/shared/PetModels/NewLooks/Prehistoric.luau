--!strict
-- New looks for the Prehistoric zone's pets (see PetModels/NewLooks): the T-Rex, the Mosasaurus and the Lunar
-- Dragon, which in its new look is a different kind of dragon altogether, a serpent of the night sky.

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
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local plate = Segmented.plate
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place
local turn = Segmented.turn

local T1 = Common.T1
local band = Common.band
local toes = Common.toes
local glare = Common.glare
local on = Common.on

local Prehistoric: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- T-Rex, new look: a menacing tyrant. A near-black hide in heavy segments striped like a tiger's with glowing
-- orange, dark belly plates, clusters of fiery amber crystal bursting from its neck, hips and tail, a tail held out
-- stiff behind it ending in a crystal, a huge boxy skull carried low, trimmed in orange and crested with dark horns,
-- narrow eyes glaring red from under heavy horned brows, horns on its cheeks, three claw scars down its snout, jaws
-- gaping on rows of great teeth and a glowing throat, tiny clawed arms, and great striped thighs.

Prehistoric.TRexNew = {
	name = "T-Rex (new look)",
	newLookOf = "TRex",
	trueWedges = true,
	skeleton = "Tyrant",
	gait = "Stomp",
	scale = 0.95,
	draw = function(pet)
		local HIDE = rgb(56, 46, 44)
		local HIDE_TOP = rgb(84, 70, 62)
		local HIDE_DARK = rgb(22, 18, 18)
		local BELLY = rgb(150, 126, 98)
		local STRIPE = rgb(255, 110, 20)
		local AMBER = rgb(204, 92, 16)
		local AMBER_TIP = rgb(255, 160, 40)
		local TOOTH = rgb(250, 244, 226)
		local CLAW = rgb(26, 22, 22)
		local MOUTH = rgb(86, 20, 18)
		local TONGUE = rgb(130, 40, 36)
		local EYE = rgb(255, 70, 20)
		local SCAR = rgb(190, 160, 138)
		local THROAT = rgb(255, 90, 30)

		-- The body, from the neck to the hips: crystals on the neck and hips, knobs where a rider sits.
		local body = pet:limb("Body", { 0, 20.6, 0 })
		local back = chain(body, W, {
			{ 0, 24.6, 12.2, 6.2, 6.8 },
			{ 0, 22.8, 8.6, 7.6, 8.6 },
			{ 0, 21.2, 4.8, 9.0, 10.4 },
			{ 0, 20.4, 0.2, 9.8, 11.0 },
			{ 0, 20.6, -4.6, 9.6, 10.4 },
			{ 0, 21.0, -8.8, 8.8, 9.2 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY })
		Common.stripes(body, back, STRIPE, NEON)
		Common.crystals(body, back, 0.62, AMBER, AMBER_TIP, 1, function(i)
			return i ~= 3 and i ~= 4
		end)
		Common.scutes(body, back, HIDE_DARK, function(i)
			return i == 3 or i == 4
		end)

		-- The skull, carried low: big and boxy, orange trims along its top edges, a crest of dark horns, narrow eyes
		-- glaring red from deep under heavy horned brows, horns on its cheeks, a ridge of knobs down the snout, three
		-- claw scars across it, the upper jaw lined with great teeth hanging outside the lower jaw, and a glowing
		-- throat.
		local head = pet:limb("Head", { 0, 24.4, 12.2 })
		local H = frame({ 0, 26.0, 15.6 }, 0, -0.16, nil, nil, 1.1)
		block(head, H, { 0, 0.6, 0.2 }, { 6.6, 6.2, 5.8 }, HIDE)
		block(head, H, { 0, 0.4, 5.2 }, { 5.6, 4.6, 5.0 }, HIDE)
		block(head, H, { 0, 0.15, 8.7 }, { 4.8, 4.0, 2.4 }, HIDE)
		block(head, H, { 0, 0.3, 10.2 }, { 4.0, 3.2, 0.9 }, HIDE_DARK)
		block(head, H, { 0, 3.85, 0.4 }, { 5.4, 0.5, 5.2 }, HIDE_TOP)
		block(head, H, { 0, 2.8, 6.0 }, { 4.4, 0.5, 8.2 }, HIDE_TOP, nil, 0, -0.04)
		block(head, H, { 0, -1.95, 5.6 }, { 5.4, 0.5, 9.6 }, MOUTH)
		block(head, H, { 0, -2.9, 2.6 }, { 4.4, 1.8, 4.4 }, THROAT, NEON)
		for c = 0, 2 do
			spike(
				head,
				H,
				{ 0, 3.9, 1.4 - c * 1.5 },
				{ 0, 5.6 - c * 0.3, -0.4 - c * 1.5 },
				1.3,
				1.0,
				{ 1, 0, 0 },
				HIDE_DARK
			)
		end
		Kit.crystalCluster(
			head,
			T1,
			place(H, { 0, 3.6, -2.2 }),
			turn(H, { 0, 0.8, -1 }),
			2.4,
			2,
			AMBER,
			AMBER_TIP,
			nil,
			NEON,
			2.2
		)
		for _, s in { 1, -1 } do
			block(head, H, { 3.15 * s, -0.7, -0.4 }, { 1.0, 3.4, 4.0 }, HIDE, nil, 0.08 * s)
			spike(head, H, { 3.4 * s, -0.8, -1.4 }, { 5.0 * s, -1.9, -3.7 }, 1.5, 1.1, { 0, 1, 0 }, HIDE_DARK)
			seg(head, H, { 2.75 * s, 4.0, -2.3 }, { 2.75 * s, 4.0, 3.0 }, 0.32, 0.32, STRIPE, NEON)
			seg(head, H, { 2.25 * s, 2.95, 2.8 }, { 1.95 * s, 2.7, 9.9 }, 0.3, 0.3, STRIPE, NEON)
			-- Narrow red eyes deep under heavy brows that slope down to the snout, each with two horns.
			glare(head, frame({ 3.3 * s, 1.75, 2.0 }, -0.12 * s, 0, 0, H), s, HIDE_DARK, EYE, 1.6, 0.45)
			local brow = frame({ 2.45 * s, 2.95, 2.1 }, -0.18 * s, -0.3, -0.15 * s, H)
			block(head, brow, { 0, 0, 0 }, { 2.5, 1.3, 3.4 }, HIDE_TOP)
			block(head, brow, { 1.0 * s, -0.35, 0.1 }, { 0.5, 0.6, 3.2 }, HIDE_DARK)
			spike(head, H, { 2.7 * s, 3.6, 1.6 }, { 3.7 * s, 6.0, -0.5 }, 1.6, 1.3, { 0, 0, 1 }, HIDE_DARK)
			spike(head, H, { 2.2 * s, 3.9, -0.2 }, { 2.9 * s, 5.5, -2.1 }, 1.1, 1.0, { 0, 0, 1 }, HIDE_DARK)
			for n = 0, 2 do
				block(head, H, { 1.2 * s, 3.1 - n * 0.06, 4.2 + n * 1.8 }, { 0.8, 0.5, 1.1 }, HIDE_DARK)
			end
			block(head, H, { 1.0 * s, 1.2, 10.66 }, { 0.7, 0.4, 0.12 }, HIDE_DARK)
			-- Great teeth along the upper jaw, longest in the middle, and two at the front.
			for t = 0, 7 do
				local z = 2.4 + t * 1.0
				local long = 1.3 + 0.6 * (1 - math.abs(t - 3) / 4)
				local x = 2.45 - 0.05 * t
				spike(
					head,
					H,
					{ x * s, -2.0, z },
					{ (x - 0.05) * s, -2.0 - long, z + 0.2 },
					0.6,
					0.55,
					{ s, 0, 0 },
					TOOTH,
					NEON
				)
			end
			spike(head, H, { 1.0 * s, -1.8, 9.8 }, { 0.9 * s, -3.0, 10.0 }, 0.5, 0.45, { 0, 0, 1 }, TOOTH, NEON)
		end
		-- Three claw scars across the left of its snout.
		for c = 0, 2 do
			seg(
				head,
				H,
				{ 2.88, 2.4, 3.6 + c * 1.1 },
				{ 2.88, -0.6, 5.6 + c * 1.1 },
				0.26,
				0.24,
				SCAR,
				nil,
				{ 1, 0, 0 }
			)
		end

		-- The lower jaw, gaping, narrower than the upper so the upper teeth close outside it: pale underneath, a
		-- tongue, and its own row of great teeth.
		local hinge = place(H, { 0, -2.6, -2.2 })
		local jaw = pet:limb("Jaw", hinge, "Head")
		local jawBack, jawMid, jawFront = { 0, -2.8, -2.0 }, { 0, -4.8, 3.2 }, { 0, -6.8, 8.4 }
		seg(jaw, H, jawBack, jawMid, 4.6, 2.4, HIDE, nil, nil, 0.6)
		seg(jaw, H, jawMid, jawFront, 4.0, 2.0, HIDE, nil, nil, 0.6)
		seg(jaw, H, vadd(jawBack, { 0, -0.95, 0.3 }), vadd(jawFront, { 0, -0.75, -0.2 }), 3.6, 0.7, BELLY)
		seg(jaw, H, vadd(jawBack, { 0, 1.0, 1.4 }), vadd(jawFront, { 0, 0.85, -0.6 }), 3.0, 0.5, MOUTH)
		seg(jaw, H, vadd(jawBack, { 0, 1.15, 2.4 }), vadd(jawFront, { 0, 1.0, -1.8 }), 1.8, 0.5, TONGUE)
		for _, s in { 1, -1 } do
			for t = 0, 5 do
				local z = 2.4 + t * 1.05
				local f = (z - jawBack[3]) / (jawFront[3] - jawBack[3])
				local y = jawBack[2] + (jawFront[2] - jawBack[2]) * f + 1.0
				local long = if t == 5 then 1.7 else 1.15
				spike(jaw, H, { 1.7 * s, y, z }, { 1.65 * s, y + long, z - 0.1 }, 0.55, 0.5, { s, 0, 0 }, TOOTH, NEON)
			end
			seg(
				jaw,
				H,
				vadd(jawBack, { 2.3 * s, 0.6, 0.6 }),
				vadd(jawFront, { 2.0 * s, 0.5, -0.4 }),
				0.3,
				0.3,
				STRIPE,
				NEON
			)
		end

		-- Tiny arms with two claws each.
		pet:limbPair("LeftArm", "RightArm", { 4.0, 18.8, 8.2 }, function(arm)
			local shoulder, elbow, wrist = { 4.0, 18.8, 8.0 }, { 4.9, 16.0, 9.4 }, { 4.7, 15.3, 11.8 }
			seg(arm, W, shoulder, elbow, 1.5, 1.6, HIDE, nil, { 0, 0, 1 }, 0.4)
			seg(arm, W, elbow, wrist, 1.2, 1.3, HIDE, nil, nil, 0.4)
			band(arm, shoulder, elbow, 0.55, 1.5, 1.6, STRIPE, { 0, 0, 1 })
			for _, dx in { -0.3, 0.3 } do
				spike(arm, W, { 4.7 + dx, 15.3, 11.9 }, { 4.7 + dx * 1.2, 14.2, 13.0 }, 0.55, 0.5, { 0, 1, 0 }, CLAW)
			end
		end)

		-- Huge thighs striped down their sides; shins folding back to the ankle, and broad three-toed feet with
		-- great claws.
		pet:limbPair("LeftLeg", "RightLeg", { 5.0, 20.6, -3.0 }, function(leg)
			local thigh = frame({ 5.6, 16.2, -1.6 }, 0, 0.25, 0.05)
			block(leg, thigh, { 0, 0, 0 }, { 4.6, 9.4, 7.0 }, HIDE)
			block(leg, thigh, { 0.3, 3.3, -0.2 }, { 4.2, 2.6, 7.1 }, HIDE_TOP)
			for t, z in { 2.3, 0.2, -1.9 } do
				local long = if t == 2 then 6.4 else 4.6
				Kit.taper(
					leg,
					place(thigh, { 2.45, 4.4, z }),
					place(thigh, { 2.45, 4.4 - long, z - long * 0.3 }),
					1.3,
					0.4,
					turn(thigh, { 1, 0, 0 }),
					STRIPE,
					NEON
				)
			end
			seg(leg, W, { 5.8, 13.0, -1.0 }, { 6.2, 10.6, 0.8 }, 3.8, 4.4, HIDE, nil, { 0, 0, 1 }, 1.0)
		end)
		pet:limbPair("LeftShin", "RightShin", { 6.2, 10.6, 0.8 }, function(shin)
			local knee, ankle, foot = { 6.2, 10.8, 0.6 }, { 6.3, 4.2, -3.8 }, { 6.3, 1.3, -2.2 }
			seg(shin, W, knee, ankle, 3.0, 3.4, HIDE, nil, { 0, 0, 1 }, 0.8)
			band(shin, knee, ankle, 0.4, 3.0, 3.4, STRIPE, { 0, 0, 1 })
			seg(shin, W, vadd(ankle, { 0, 0.2, 0.1 }), foot, 2.4, 2.4, HIDE, nil, { 0, 0, 1 }, 0.6)
			block(shin, W, { 6.3, 0.75, -1.0 }, { 3.4, 1.5, 3.6 }, HIDE)
			block(shin, W, { 6.3, 1.6, -1.2 }, { 2.6, 0.3, 2.6 }, HIDE_TOP)
			toes(shin, { 6.3, 0, 0.4 }, 3, 1.1, 2.6, 1.3, HIDE, CLAW)
			spike(shin, W, { 7.4, 3.6, -3.4 }, { 7.9, 1.0, -5.2 }, 0.8, 0.7, { 1, 0, 0 }, CLAW)
		end, "LeftLeg")

		-- The tail, held out stiff behind it, striped all the way, crystals along it and a crystal at its tip.
		local tail = pet:limb("Tail", { 0, 21.0, -9.0 })
		local links = {
			{ 0, 21.0, -8.2, 8.8, 9.2 },
			{ 0, 20.6, -13.8, 7.4, 7.8 },
			{ 0.3, 20.1, -19.2, 6.1, 6.4 },
			{ 0.9, 19.6, -24.4, 5.0, 5.1 },
			{ 1.8, 19.2, -29.4, 4.0, 4.1 },
			{ 2.8, 18.9, -34.0, 3.1, 3.2 },
			{ 3.8, 18.7, -38.2, 2.3, 2.4 },
			{ 4.6, 18.6, -41.8, 1.6, 1.7 },
			{ 5.2, 18.6, -44.6, 1.0, 1.1 },
		}
		local tailBlocks = chain(tail, W, links, { color = HIDE, top = HIDE_TOP, belly = BELLY })
		Common.stripes(tail, tailBlocks, STRIPE, NEON)
		Common.crystals(tail, tailBlocks, 0.62, AMBER, AMBER_TIP, 5, function(i)
			return i % 2 == 1
		end)
		Common.scutes(tail, tailBlocks, HIDE_DARK, function(i)
			return i % 2 == 0
		end)
		local last, before = links[#links], links[#links - 1]
		Kit.crystalCluster(
			tail,
			T1,
			{ last[1], last[2], last[3] },
			{ last[1] - before[1], last[2] - before[2] + 0.6, last[3] - before[3] },
			3.4,
			3,
			AMBER,
			AMBER_TIP,
			nil,
			NEON,
			9.1
		)

		pet:light(rgb(255, 120, 40), 4, 50)
		pet:particles("Embers", rgb(255, 160, 60), 18)
		pet:aura(rgb(255, 100, 30), rgb(255, 200, 120))
		pet:seat(0, 26.0, -1.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Mosasaurus, new look: the tyrant of the ancient seas, swimming through the air, longer than twenty players. A
-- deep sea-blue hide over a pale belly in great segments, violet chevrons down its back, a line of violet light down
-- each flank with rows of glowing spots under it, a ridge of dark spines glowing at their points, a long crocodile
-- skull with jaws agape on rows of teeth and a glowing violet throat, eyes glowing pale blue, great paddle flippers
-- edged in light, and a tail bending down into a tall glowing fin.

Prehistoric.MosasaurusNew = {
	name = "Mosasaurus (new look)",
	newLookOf = "Mosasaurus",
	trueWedges = true,
	skeleton = "Swimmer",
	gait = "Swim",
	hover = 8,
	scale = 1,
	draw = function(pet)
		local TOP = rgb(24, 50, 100)
		local SIDE = rgb(38, 82, 138)
		local BELLY = rgb(214, 222, 232)
		local DARK = rgb(12, 24, 52)
		local VIOLET = rgb(176, 96, 255)
		local SPOT = rgb(120, 200, 255)
		local EYE = rgb(170, 230, 255)
		local TOOTH = rgb(246, 244, 236)
		local MOUTH = rgb(54, 18, 44)
		local FIN = rgb(30, 64, 118)
		local FIN_DARK = rgb(20, 44, 90)

		-- The patterns down a stretch of its body: chevrons of violet on its back, a line of violet light down each
		-- flank with a row of glowing spots beneath, and dark spines along the ridge glowing at their points (but
		-- not where `bare` says, where a rider sits).
		local function markings(limb: Limb, blocks: { Common.ChainBlock }, bare: ((number) -> boolean)?)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				local x, y = axes[1], axes[2]
				local top = size[2] * 0.57 + 0.05
				for _, s in { 1, -1 } do
					seg(
						limb,
						W,
						on(b, 0, top, -size[3] * 0.3),
						on(b, s * size[1] * 0.32, top - 0.15, size[3] * 0.3),
						0.4,
						0.2,
						VIOLET,
						NEON,
						y
					)
					seg(
						limb,
						W,
						on(b, s * size[1] * 0.5, size[2] * 0.08, -size[3] * 0.5),
						on(b, s * size[1] * 0.5, size[2] * 0.08, size[3] * 0.5),
						0.36,
						0.24,
						VIOLET,
						NEON,
						vscale(x, s),
						0.3
					)
					for d = 0, 1 do
						limb:part(
							on(b, s * (size[1] * 0.5 + 0.02), -size[2] * 0.12, (d - 0.5) * size[3] * 0.5),
							{ 0.24, 0.5, 0.5 },
							axes,
							SPOT,
							NEON
						)
					end
				end
				if not (bare and bare(i)) then
					local root = on(b, 0, size[2] * 0.5, size[3] * 0.1)
					local tip = vadd(root, vadd(vscale(y, size[2] * 0.45), vscale(axes[3], size[2] * 0.3)))
					Kit.taper(limb, root, vlerp(root, tip, 0.75), math.max(0.6, size[3] * 0.45), 0.5, x, DARK)
					Kit.taper(limb, vlerp(root, tip, 0.62), tip, math.max(0.3, size[3] * 0.2), 0.62, x, VIOLET, NEON)
				end
			end
		end

		-- The body, from the neck to the root of the tail.
		local body = pet:limb("Body", { 0, 10, 0 })
		local trunk = chain(body, W, {
			{ 0, 10.6, 14.0, 8.6, 8.6 },
			{ 0, 10.4, 8.0, 10.4, 10.6 },
			{ 0, 10.2, 1.0, 11.2, 11.4 },
			{ 0, 10.0, -6.0, 10.8, 11.0 },
			{ 0, 9.8, -13.0, 9.6, 9.8 },
			{ 0, 9.6, -19.0, 8.0, 8.2 },
		}, { color = SIDE, top = TOP, belly = BELLY })
		markings(body, trunk, function(i)
			return i == 2 or i == 3
		end)
		-- The hind flippers, smaller, swept back.
		for _, s in { 1, -1 } do
			local root = { 4.2 * s, 6.8, -12.0 }
			local points = { { 9.0 * s, 4.0, -15.0 }, { 10.4 * s, 3.4, -18.6 }, { 7.6 * s, 4.4, -19.6 } }
			plate(body, W, root, points[1], points[2], 0.5, FIN)
			plate(body, W, root, points[2], points[3], 0.5, FIN_DARK)
			for e = 1, 2 do
				seg(body, W, points[e], points[e + 1], 0.3, 0.6, SPOT, NEON, { 0, 1, 0 }, 0.3)
			end
		end

		-- The head: a long crocodile skull, its jaws agape on rows of teeth and a glowing violet throat.
		local head = pet:limb("Head", { 0, 10.6, 14.0 })
		local H = frame({ 0, 11.2, 16.0 }, 0, 0.06)
		block(head, H, { 0, 0.4, 2.0 }, { 8.0, 6.0, 6.0 }, SIDE)
		block(head, H, { 0, 3.5, 1.8 }, { 6.4, 0.5, 5.4 }, TOP)
		local snout = { { 7.0, 6.0, 3.6 }, { 12.0, 4.8, 3.0 }, { 16.0, 3.8, 2.6 } }
		for _, p in snout do
			block(head, H, { 0, 0.6 + p[3] * 0.1, p[1] }, { p[2], p[3], 5.2 }, SIDE)
			block(head, H, { 0, 0.6 + p[3] * 0.6 + 0.12, p[1] }, { p[2] * 0.76, 0.3, 5.0 }, TOP)
		end
		block(head, H, { 0, 0.8, 19.0 }, { 3.2, 2.4, 1.6 }, SIDE)
		block(head, H, { 0, -1.0, 9.0 }, { 5.6, 0.5, 18.0 }, MOUTH)
		block(head, H, { 0, -2.4, 4.0 }, { 5.0, 2.4, 6.0 }, VIOLET, NEON)
		local jawBack, jawFront = { 0, -2.6, 0.0 }, { 0, -7.6, 17.4 }
		seg(head, H, jawBack, jawFront, 5.4, 1.8, SIDE)
		seg(head, H, vadd(jawBack, { 0, -0.95, 0.4 }), vadd(jawFront, { 0, -0.9, -0.6 }), 4.6, 0.6, BELLY)
		seg(head, H, vadd(jawBack, { 0, 0.95, 1.8 }), vadd(jawFront, { 0, 0.9, -1.0 }), 4.0, 0.3, MOUTH)
		for _, s in { 1, -1 } do
			for t = 0, 11 do
				local z = 4.0 + t * 1.25
				local half = 2.8 - t * 0.09
				spike(
					head,
					H,
					{ half * s, -1.1, z },
					{ (half - 0.05) * s, -2.4 - (if t % 3 == 0 then 0.6 else 0), z + 0.2 },
					0.55,
					0.5,
					{ s, 0, 0 },
					TOOTH
				)
				local f = (z - jawBack[3]) / (jawFront[3] - jawBack[3])
				local y = jawBack[2] + (jawFront[2] - jawBack[2]) * f + 0.9
				if t < 11 then
					spike(
						head,
						H,
						{ (half - 0.4) * s, y, z + 0.5 },
						{ (half - 0.45) * s, y + 1.2, z + 0.4 },
						0.5,
						0.45,
						{ s, 0, 0 },
						TOOTH
					)
				end
			end
			glare(head, frame({ 4.05 * s, 2.0, 2.6 }, -0.1 * s, 0, 0, H), s, DARK, EYE, 1.8, 0.6)
			block(head, H, { 3.2 * s, 3.1, 2.6 }, { 1.8, 0.8, 3.4 }, TOP, nil, -0.15 * s, -0.2)
			seg(head, H, { 2.3 * s, 2.6, 6.0 }, { 1.5 * s, 2.0, 18.0 }, 0.3, 0.3, VIOLET, NEON)
			for d = 0, 3 do
				block(head, H, { (2.2 - d * 0.2) * s, 1.2, 8.0 + d * 2.6 }, { 0.2, 0.45, 0.45 }, SPOT, NEON)
			end
		end

		-- The great front paddles, edged in light.
		pet:limbPair("LeftFin", "RightFin", { 4.8, 7.0, 7.0 }, function(fin)
			local root = { 4.8, 7.0, 7.0 }
			local points =
				{ { 10.0, 5.6, 8.2 }, { 15.4, 3.4, 5.6 }, { 16.4, 2.6, 1.4 }, { 12.0, 3.6, 0.2 }, { 7.0, 5.4, 3.0 } }
			for e = 1, #points - 1 do
				plate(fin, W, root, points[e], points[e + 1], 0.6, if e % 2 == 1 then FIN else FIN_DARK)
			end
			seg(fin, W, root, points[2], 1.4, 1.0, SIDE, nil, { 0, 1, 0 }, 0.6)
			for e = 1, #points - 1 do
				seg(fin, W, points[e], points[e + 1], 0.34, 0.7, SPOT, NEON, { 0, 1, 0 }, 0.34)
			end
			for d = 1, 3 do
				seg(
					fin,
					W,
					vlerp(root, points[d + 1], 0.25),
					vlerp(root, points[d + 1], 0.85),
					0.2,
					0.7,
					VIOLET,
					NEON,
					{ 0, 1, 0 }
				)
			end
		end)

		-- The tail, long and tapering, bending down at its end into a tall fin, its lower lobe the bigger.
		local tail = pet:limb("Tail", { 0, 9.6, -19.0 })
		local links = {
			{ 0, 9.6, -19.0, 8.0, 8.2 },
			{ 0, 9.4, -26.0, 6.4, 6.8 },
			{ 0, 9.2, -33.0, 5.0, 5.4 },
			{ 0, 9.0, -40.0, 3.8, 4.2 },
			{ 0, 8.6, -47.0, 2.8, 3.2 },
			{ 0, 7.8, -53.0, 2.0, 2.4 },
		}
		local tailBlocks = chain(tail, W, links, { color = SIDE, top = TOP, belly = BELLY })
		markings(tail, tailBlocks)
		local endPoint = { 0, 7.8, -53.0 }
		local fluke = {
			{ 0, 13.4, -58.4 },
			{ 0, 9.0, -62.0 },
			{ 0, 1.4, -63.4 },
			{ 0, -0.6, -57.0 },
		}
		plate(tail, W, endPoint, fluke[1], fluke[2], 0.6, FIN)
		plate(tail, W, endPoint, fluke[2], fluke[3], 0.6, FIN_DARK)
		plate(tail, W, endPoint, fluke[3], fluke[4], 0.6, FIN)
		for e = 1, #fluke - 1 do
			seg(tail, W, fluke[e], fluke[e + 1], 0.36, 0.7, SPOT, NEON, { 1, 0, 0 }, 0.36)
		end
		seg(tail, W, endPoint, fluke[2], 0.3, 0.7, VIOLET, NEON, { 1, 0, 0 })

		pet:light(rgb(150, 120, 255), 3.6, 48)
		pet:particles("Bubbles", rgb(170, 220, 255), 22)
		pet:aura(rgb(120, 80, 255), rgb(140, 220, 255))
		pet:seat(0, 17.2, 0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Lunar Dragon, new look: a different kind of dragon, a serpent of the night sky that swims through the air with no
-- wings at all. A long body coiling in waves, midnight scales sprinkled with stars over silver belly plates, a
-- flowing silver mane all the way down its back with threads of moonlight in it, ribbons of violet fin along its
-- sides, moonstone crystals on its spine, a long elegant head with horns curved like crescent moons, long glowing
-- whiskers and beard, pale glowing eyes, a crescent moon rising behind its head like a halo, two clawed arms each
-- holding a glowing moon pearl, and a crescent blade of moonlight at the end of its tail.

-- An arc of glowing blocks round `centre` in the plane of `a` (angle 0) and `b` (a quarter turn), from angle `from`
-- to `to`, `radius` out, its width swelling from `thin` at the ends to `wide` in the middle, `deep` through along
-- `normal`: a crescent.
local function crescent(
	limb: Limb,
	centre: Vec,
	a: Vec,
	b: Vec,
	normal: Vec,
	radius: number,
	from: number,
	to: number,
	thin: number,
	wide: number,
	deep: number,
	color: Color,
	material: string?
)
	local steps = 10
	local function at(t: number): Vec
		local angle = from + (to - from) * t
		return vadd(centre, vadd(vscale(a, radius * math.cos(angle)), vscale(b, radius * math.sin(angle))))
	end
	for k = 0, steps - 1 do
		local t0, t1 = k / steps, (k + 1) / steps
		local mid = (t0 + t1) / 2
		local w = thin + (wide - thin) * math.sin(mid * math.pi)
		-- Pushed out by half its width, so the inner edge stays round and the crescent swells outwards.
		local out = vnorm(vsub(at(mid), centre))
		local shift = vscale(out, (w - thin) * 0.5)
		seg(limb, W, vadd(at(t0), shift), vadd(at(t1), shift), w, deep, color, material, normal, radius * 0.08)
	end
end

Prehistoric.LunarDragonNew = {
	name = "Lunar Dragon (new look)",
	newLookOf = "LunarDragon",
	trueWedges = true,
	skeleton = "Serpent",
	gait = "Swim",
	hover = 6,
	-- Drawn in studs, then shown a fifth bigger.
	scale = 1.2,
	draw = function(pet)
		local SCALE = rgb(26, 30, 76)
		local SCALE_TOP = rgb(44, 52, 116)
		local BELLY = rgb(196, 206, 232)
		local SILVER = rgb(214, 222, 242)
		local SILVER_DARK = rgb(150, 160, 196)
		local MOON = rgb(230, 238, 255)
		local GLOW = rgb(150, 210, 255)
		local VIOLET = rgb(132, 96, 230)
		local VIOLET_DARK = rgb(84, 60, 170)
		local STAR = rgb(255, 255, 255)
		local EYE = rgb(150, 236, 255)
		local MOUTH = rgb(40, 28, 74)
		local DARK = rgb(12, 12, 34)

		-- What every stretch of its body has: stars sprinkled over the scales, the silver mane down its back with a
		-- thread of moonlight in it, all the way along (the owner asked for no gap where a rider sits), and with
		-- `fins`, ribbons of violet fin trailing from its sides.
		local function starry(limb: Limb, blocks: { Common.ChainBlock }, seed: number, fins: boolean?)
			Common.mane(limb, blocks, 3, 0.75, 0.6, { SILVER, SILVER_DARK }, seed)
			Common.mane(limb, blocks, 1, 0.9, 0.4, { GLOW }, seed + 50, nil, NEON)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				for st = 1, 3 do
					local n1, n2 = Kit.noise({ seed, i, st }), Kit.noise({ i, st, seed + 4 })
					local s = if st % 2 == 0 then 1 else -1
					limb:part(
						on(b, s * (size[1] * 0.5 + 0.03), size[2] * (n1 * 0.6 - 0.15), (n2 - 0.5) * size[3] * 0.8),
						{ 0.22, 0.34, 0.34 },
						axes,
						STAR,
						NEON
					)
				end
				if fins then
					for _, s in { 1, -1 } do
						local root = on(b, s * size[1] * 0.45, -size[2] * 0.05, -size[3] * 0.3)
						local back = on(b, s * size[1] * 0.45, -size[2] * 0.05, size[3] * 0.45)
						local tip = vadd(
							back,
							vadd(
								vscale(axes[1], s * size[1] * 0.7),
								vadd(vscale(axes[2], -size[2] * 0.15), vscale(axes[3], size[3] * 0.25))
							)
						)
						plate(limb, W, root, back, tip, 0.25, if i % 2 == 0 then VIOLET else VIOLET_DARK)
						seg(limb, W, root, tip, 0.18, 0.3, GLOW, NEON, axes[2])
					end
				end
			end
		end
		local style = { color = SCALE, top = SCALE_TOP, belly = BELLY }

		-- The chest, and the neck rising from it to the head.
		local body = pet:limb("Body", { 0, 12, 0 })
		local chest = chain(body, W, {
			{ 0, 12.4, 4.0, 5.2, 5.4 },
			{ 0, 12.0, 0.0, 5.6, 5.8 },
			{ 0.6, 11.8, -3.6, 5.6, 5.8 },
			{ 1.2, 11.8, -6.0, 5.6, 5.8 },
		}, style)
		starry(body, chest, 1)
		local neck = chain(body, W, {
			{ 0, 25.0, 13.6, 3.0, 3.2 },
			{ 0, 23.0, 12.2, 3.4, 3.6 },
			{ 0, 20.6, 10.6, 3.9, 4.1 },
			{ 0, 18.0, 8.8, 4.4, 4.6 },
			{ 0, 15.4, 6.8, 4.8, 5.0 },
			{ 0, 13.2, 4.6, 5.2, 5.4 },
		}, {
			color = SCALE,
			top = SCALE_TOP,
			belly = BELLY,
			dorsal = { 0, 0.4, -1 },
		})
		starry(body, neck, 2)
		-- The crescent moon rising behind its head, and a few stars caught in it.
		local moon = { 0, 28.6, 8.4 }
		crescent(
			body,
			moon,
			{ 1, 0, 0 },
			{ 0, 1, 0 },
			{ 0, 0, 1 },
			6.4,
			-0.25 * math.pi,
			1.25 * math.pi,
			0.25,
			1.8,
			0.5,
			MOON,
			NEON
		)
		for _, a in { 0.18, 0.5, 0.82 } do
			local p = vadd(moon, { 6.9 * math.cos(a * math.pi), 6.9 * math.sin(a * math.pi), 0.35 })
			block(body, W, p, { 0.6, 0.6, 0.4 }, STAR, NEON, 0, 0, math.pi / 4)
		end
		-- Wisps of moonlight holding the moon to its neck.
		for _, s in { 1, -1 } do
			local foot = vadd(moon, { 6.4 * math.cos(0.25 * math.pi) * s, -6.4 * math.sin(0.25 * math.pi), 0 })
			seg(body, W, { 1.6 * s, 19.6, 9.6 }, foot, 0.3, 0.3, GLOW, NEON, nil, 0.3)
		end

		-- The head: a long elegant snout, horns curved like crescent moons, pale glowing eyes, long glowing whiskers
		-- and a beard, silver frills on its cheeks, and jaws a little open on silver fangs.
		local head = pet:limb("Head", { 0, 25.2, 13.8 })
		local H = frame({ 0, 26.2, 15.0 }, 0, -0.12)
		block(head, H, { 0, 0.3, 0 }, { 3.8, 3.2, 3.8 }, SCALE)
		block(head, H, { 0, 2.0, -0.2 }, { 3.0, 0.4, 3.2 }, SCALE_TOP)
		block(head, H, { 0, 0.1, 3.4 }, { 2.8, 2.2, 3.6 }, SCALE)
		block(head, H, { 0, 1.3, 3.2 }, { 2.0, 0.35, 3.4 }, SCALE_TOP, nil, 0, -0.05)
		block(head, H, { 0, 0.15, 5.5 }, { 2.4, 1.8, 1.0 }, SCALE)
		block(head, H, { 0, -0.95, 3.0 }, { 2.6, 0.4, 4.6 }, MOUTH)
		local jawBack, jawFront = { 0, -1.2, -0.4 }, { 0, -2.4, 5.2 }
		seg(head, H, jawBack, jawFront, 2.4, 0.9, SCALE)
		seg(head, H, vadd(jawBack, { 0, -0.45, 0.3 }), vadd(jawFront, { 0, -0.4, -0.3 }), 1.9, 0.35, BELLY)
		block(head, H, { 0, -1.3, 1.4 }, { 2.0, 0.8, 2.4 }, GLOW, NEON)
		Common.tuft(
			head,
			place(H, { 0, -2.6, 3.8 }),
			turn(H, { 0, -1, -0.5 }),
			turn(H, { 1, 0, 0 }),
			3,
			0.4,
			2.6,
			0.5,
			turn(H, { 0, 0, 1 }),
			{ SILVER, GLOW },
			3
		)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.98 * s, 0.85, 1.0 }, -0.22 * s, 0, 0, H), s, DARK, EYE, 1.2, 0.42)
			block(head, H, { 1.4 * s, 1.7, 1.2 }, { 1.4, 0.6, 2.4 }, SCALE_TOP, nil, -0.2 * s, -0.25, -0.1 * s)
			-- Silver fangs.
			spike(head, H, { 0.95 * s, -1.05, 4.6 }, { 0.92 * s, -2.1, 4.7 }, 0.35, 0.32, { s, 0, 0 }, SILVER)
			spike(head, H, { 0.8 * s, -2.0, 4.6 }, { 0.78 * s, -1.2, 4.5 }, 0.3, 0.28, { s, 0, 0 }, SILVER)
			-- Horns sweeping back and curving up like crescent moons, glowing at their points.
			Common.branch(head, {
				place(H, { 1.1 * s, 1.8, -0.6 }),
				place(H, { 1.7 * s, 3.0, -2.6 }),
				place(H, { 2.0 * s, 3.4, -4.8 }),
				place(H, { 2.0 * s, 4.6, -6.6 }),
				place(H, { 1.6 * s, 6.4, -7.4 }),
			}, 0.9, SILVER, GLOW, NEON)
			-- Silver frills fanning from its cheeks.
			for f = 0, 2 do
				local root = place(H, { 1.6 * s, 0.4 - f * 0.6, -1.0 })
				local tip = place(H, { (3.2 + f * 0.2) * s, 1.4 - f * 1.4, -3.4 + f * 0.4 })
				plate(
					head,
					W,
					root,
					tip,
					place(H, { 1.6 * s, 1.0 - f * 0.6, -2.4 }),
					0.22,
					if f == 1 then SILVER_DARK else SILVER
				)
				seg(head, W, vlerp(root, tip, 0.1), tip, 0.16, 0.3, GLOW, NEON)
			end
			-- Long whiskers from the snout, drooping and curling back up, glowing.
			local whisker = {
				place(H, { 1.2 * s, 0.4, 5.6 }),
				place(H, { 3.0 * s, -0.4, 6.6 }),
				place(H, { 5.2 * s, -2.2, 6.0 }),
				place(H, { 6.6 * s, -3.6, 4.0 }),
				place(H, { 7.0 * s, -3.0, 1.8 }),
			}
			for w = 1, #whisker - 1 do
				seg(
					head,
					W,
					whisker[w],
					whisker[w + 1],
					0.22,
					0.22,
					if w >= 3 then GLOW else SILVER,
					if w >= 3 then NEON else nil,
					nil,
					0.1
				)
			end
			block(head, H, { 0.6 * s, 0.75, 6.02 }, { 0.4, 0.25, 0.1 }, GLOW, NEON)
		end

		-- Two clawed arms reaching forward from the chest, each holding a glowing moon pearl.
		pet:limbPair("LeftFin", "RightFin", { 2.6, 11.0, 3.2 }, function(arm)
			local shoulder, elbow, wrist = { 2.6, 11.0, 3.2 }, { 3.8, 8.6, 4.2 }, { 3.4, 7.6, 6.8 }
			seg(arm, W, shoulder, elbow, 1.6, 1.7, SCALE, nil, { 0, 0, 1 }, 0.5)
			seg(arm, W, elbow, wrist, 1.3, 1.4, SCALE, nil, { 0, 1, 0 }, 0.5)
			band(arm, elbow, wrist, 0.5, 1.3, 1.4, GLOW, { 0, 1, 0 })
			Common.tuft(
				arm,
				elbow,
				{ 0.2, -0.3, -1 },
				{ 0, 1, 0 },
				3,
				0.3,
				1.6,
				0.45,
				{ 1, 0, 0 },
				{ SILVER, SILVER_DARK },
				11
			)
			block(arm, W, vadd(wrist, { 0, -0.1, 0.5 }), { 1.4, 1.0, 1.2 }, SCALE)
			Kit.egg(arm, vadd(wrist, { -0.3, -0.5, 1.9 }), { 1.6, 1.6, 1.6 }, nil, MOON, NEON)
			for c = -1, 1 do
				spike(
					arm,
					W,
					vadd(wrist, { c * 0.45, 0.1, 1.0 }),
					vadd(wrist, { c * 0.7 - 0.3, -0.6, 2.6 }),
					0.4,
					0.35,
					{ 0, 1, 0 },
					SILVER
				)
			end
		end)

		-- The body coiling back in waves: two stretches and the tail, each swaying on its own as it swims.
		local segment1 = pet:limb("Segment1", { 1.2, 11.8, -6.0 })
		local blocks1 = chain(segment1, W, {
			{ 1.2, 11.8, -6.0, 5.6, 5.8 },
			{ 2.6, 11.2, -10.5, 5.4, 5.6 },
			{ 3.0, 10.6, -15.0, 5.2, 5.4 },
			{ 2.0, 10.4, -19.5, 5.0, 5.2 },
			{ 0.0, 10.8, -23.5, 4.8, 5.0 },
		}, style)
		starry(segment1, blocks1, 3, true)
		Common.crystals(segment1, blocks1, 0.55, SILVER, GLOW, 3, function(i)
			return i % 2 == 0
		end)
		local segment2 = pet:limb("Segment2", { 0.0, 10.8, -23.5 }, "Segment1")
		local blocks2 = chain(segment2, W, {
			{ 0.0, 10.8, -23.5, 4.8, 5.0 },
			{ -2.0, 11.6, -27.5, 4.5, 4.7 },
			{ -3.2, 12.6, -31.5, 4.2, 4.4 },
			{ -3.0, 13.4, -35.5, 3.9, 4.0 },
			{ -1.6, 13.8, -39.5, 3.6, 3.7 },
		}, style)
		starry(segment2, blocks2, 4, true)
		Common.crystals(segment2, blocks2, 0.55, SILVER, GLOW, 7, function(i)
			return i % 2 == 1
		end)
		local tail = pet:limb("Tail", { -1.6, 13.8, -39.5 }, "Segment2")
		local tailLinks = {
			{ -1.6, 13.8, -39.5, 3.6, 3.7 },
			{ 0.2, 14.0, -43.5, 3.2, 3.3 },
			{ 1.6, 14.8, -47.0, 2.7, 2.8 },
			{ 2.2, 16.4, -50.0, 2.2, 2.3 },
			{ 2.0, 18.6, -52.2, 1.7, 1.8 },
			{ 1.2, 21.0, -53.2, 1.2, 1.3 },
		}
		local blocks3 = chain(tail, W, tailLinks, style)
		starry(tail, blocks3, 5, true)
		-- The crescent blade of moonlight at its tip.
		local tip = tailLinks[#tailLinks]
		local blade = { tip[1], tip[2] + 0.4, tip[3] + 0.6 }
		crescent(
			tail,
			blade,
			{ 0, 0, -1 },
			{ 0, 1, 0 },
			{ 1, 0, 0 },
			3.0,
			-0.7 * math.pi,
			0.7 * math.pi,
			0.2,
			1.3,
			0.4,
			MOON,
			NEON
		)
		seg(tail, W, { tip[1], tip[2], tip[3] }, vadd(blade, { 0, 0, -3.0 }), 0.5, 0.4, GLOW, NEON, { 1, 0, 0 }, 0.3)

		pet:light(rgb(160, 200, 255), 4, 52)
		pet:particles("Sparkles", rgb(210, 230, 255), 24)
		pet:aura(rgb(120, 140, 255), rgb(230, 240, 255))
		pet:seat(0, 15.8, -1.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Velociraptor, new look: a lean feathered hunter in dark teal scales striped with glowing amber, a crest and ruff
-- of orange and blue feathers, feathered arms with hooked claws, a long toothy snout and narrow eyes glaring amber,
-- a glowing sickle claw on each foot, and a long stiff tail ending in a fan of feathers.

Prehistoric.VelociraptorNew = {
	name = "Velociraptor (new look)",
	newLookOf = "Velociraptor",
	trueWedges = true,
	skeleton = "Theropod",
	scale = 1,
	draw = function(pet)
		local SCALE = rgb(56, 92, 82)
		local TOP = rgb(36, 62, 58)
		local BELLY = rgb(206, 196, 164)
		local STRIPE = rgb(255, 150, 40)
		local ORANGE = rgb(236, 122, 40)
		local BLUE = rgb(60, 124, 170)
		local DARK = rgb(20, 26, 26)
		local TOOTH = rgb(246, 242, 230)
		local EYE = rgb(255, 170, 40)
		local FEATHERS = { ORANGE, BLUE }

		local body = pet:limb("Body", { 0, 6.6, 0 })
		local trunk = chain(
			body,
			W,
			{ { 0, 7.4, 2.6, 1.8, 2.2 }, { 0, 7.0, 0.6, 2.4, 2.6 }, { 0, 6.8, -1.6, 2.2, 2.4 } },
			{
				color = SCALE,
				top = TOP,
				belly = BELLY,
			}
		)
		Common.stripes(body, trunk, STRIPE, NEON)
		Common.mane(body, trunk, 3, 0.5, 0.4, FEATHERS, 1)
		local neck = chain(
			body,
			W,
			{ { 0, 9.4, 3.8, 1.0, 1.1 }, { 0, 8.4, 3.4, 1.3, 1.4 }, { 0, 7.6, 2.6, 1.6, 1.8 } },
			{
				color = SCALE,
				top = TOP,
				belly = BELLY,
				dorsal = { 0, 0.5, -1 },
			}
		)
		Common.mane(body, neck, 3, 0.9, 0.4, FEATHERS, 2)
		local head = pet:limb("Head", { 0, 9.4, 3.9 })
		local H = frame({ 0, 9.8, 4.4 }, 0, -0.1, nil, nil, 0.5)
		block(head, H, { 0, 0.2, 0 }, { 2.4, 2.2, 2.4 }, SCALE)
		block(head, H, { 0, -0.2, 2.6 }, { 1.8, 1.6, 3.4 }, SCALE)
		block(head, H, { 0, 0.7, 2.4 }, { 1.4, 0.3, 3.2 }, TOP)
		block(head, H, { 0, -0.9, 2.6 }, { 1.6, 0.4, 3.0 }, BELLY)
		block(head, H, { 0, -0.55, 2.7 }, { 1.82, 0.2, 3.2 }, DARK)
		Common.tuft(
			head,
			place(H, { 0, 1.2, -0.4 }),
			turn(H, { 0, 0.6, -1 }),
			turn(H, { 1, 0, 0 }),
			4,
			0.3,
			2.4,
			0.4,
			turn(H, { 1, 0, 0 }),
			FEATHERS,
			3
		)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.22 * s, 0.4, 0.7 }, -0.25 * s, 0, 0, H), s, DARK, EYE, 0.9, 0.3)
			for t = 0, 4 do
				spike(
					head,
					H,
					{ 0.85 * s, -0.6, 1.4 + t * 0.7 },
					{ 0.82 * s, -1.2, 1.5 + t * 0.7 },
					0.3,
					0.26,
					{ s, 0, 0 },
					TOOTH
				)
			end
		end
		pet:limbPair("LeftArm", "RightArm", { 0.9, 6.6, 2.8 }, function(arm)
			local shoulder, elbow, wrist = { 0.9, 6.6, 2.8 }, { 1.3, 5.4, 3.0 }, { 1.2, 5.0, 4.4 }
			seg(arm, W, shoulder, elbow, 0.5, 0.5, SCALE, nil, nil, 0.2)
			seg(arm, W, elbow, wrist, 0.4, 0.4, SCALE, nil, nil, 0.2)
			for k = 0, 2 do
				Kit.feather(arm, vlerp(elbow, wrist, k / 2), { 0.2, -0.6, -1 }, 1.6 - k * 0.2, 0.5, 0.2, { 1, 0, 0 }, {
					{ color = BLUE, to = 0.6 },
					{ color = ORANGE, to = 1 },
				})
			end
			for c = -1, 1, 2 do
				Kit.taper(
					arm,
					vadd(wrist, { c * 0.12, 0, 0 }),
					vadd(wrist, { c * 0.15, -0.6, 0.6 }),
					0.24,
					0.2,
					{ 0, 1, 0 },
					DARK
				)
			end
		end)
		pet:limbPair("LeftLeg", "RightLeg", { 1.1, 6.6, -1.0 }, function(leg)
			local thigh = frame({ 1.3, 5.6, -0.8 }, 0, 0.3, 0.05)
			block(leg, thigh, { 0, 0, 0 }, { 1.4, 2.8, 2.2 }, SCALE)
			block(leg, thigh, { 0.1, 1.0, 0 }, { 1.3, 0.8, 2.3 }, TOP)
			local knee, ankle, foot = { 1.3, 4.4, 0.0 }, { 1.3, 1.6, -1.2 }, { 1.3, 0.4, -0.6 }
			seg(leg, W, knee, ankle, 0.8, 0.8, SCALE, nil, nil, 0.3)
			seg(leg, W, ankle, foot, 0.6, 0.6, SCALE, nil, nil, 0.3)
			Common.toes(leg, { 1.3, 0, -0.4 }, 2, 0.4, 0.8, 0.4, SCALE, DARK)
			Kit.taper(leg, { 1.45, 0.6, -0.2 }, { 1.45, 1.4, 0.6 }, 0.4, 0.34, { 1, 0, 0 }, STRIPE, NEON)
		end)
		local tail = pet:limb("Tail", { 0, 6.9, -1.8 })
		local tailBlocks = chain(tail, W, {
			{ 0, 6.9, -1.8, 1.9, 2.0 },
			{ 0, 6.9, -5.4, 1.4, 1.5 },
			{ 0, 6.8, -8.4, 1.0, 1.1 },
			{ 0, 6.7, -11.0, 0.6, 0.7 },
		}, { color = SCALE, top = TOP, belly = BELLY })
		Common.stripes(tail, tailBlocks, STRIPE, NEON)
		for k = -2, 2 do
			Kit.feather(tail, { k * 0.2, 6.7, -10.8 }, { k * 0.3, 0.1, -1 }, 2.0, 0.5, 0.2, { 0, 1, 0 }, {
				{ color = BLUE, to = 0.5 },
				{ color = ORANGE, to = 1 },
			})
		end
		pet:seat(0, 8.4, -0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Pteranodon, new look: a great flying reptile with wings of leathery membrane veined with glowing amber and edged
-- in light, a long sharp beak, a swept-back crest edged in glowing amber, narrow glaring eyes, a pale chest, and
-- small clawed feet.

Prehistoric.PteranodonNew = {
	name = "Pteranodon (new look)",
	newLookOf = "Pteranodon",
	trueWedges = true,
	skeleton = "Winged",
	scale = 1,
	draw = function(pet)
		local SKIN = rgb(96, 74, 62)
		local TOP = rgb(124, 98, 80)
		local BELLY = rgb(222, 204, 172)
		local MEMBRANE = rgb(176, 96, 62)
		local MEMBRANE_DARK = rgb(140, 72, 50)
		local AMBER = rgb(255, 150, 40)
		local CREST = rgb(214, 104, 40)
		local BEAK = rgb(214, 190, 140)
		local DARK = rgb(30, 24, 22)

		local body = pet:limb("Body", { 0, 5.0, 0 })
		chain(body, W, { { 0, 5.6, 1.8, 2.0, 2.2 }, { 0, 5.2, -0.6, 2.2, 2.4 }, { 0, 5.0, -2.2, 1.6, 1.8 } }, {
			color = SKIN,
			top = TOP,
			belly = BELLY,
		})
		chain(
			body,
			W,
			{ { 0, 7.0, 3.2, 1.0, 1.1 }, { 0, 6.2, 2.4, 1.4, 1.5 } },
			{ color = SKIN, top = TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } }
		)
		local head = pet:limb("Head", { 0, 7.2, 3.2 })
		local H = frame({ 0, 7.6, 3.8 }, 0, -0.08, nil, nil, 0.6)
		block(head, H, { 0, 0.2, 0 }, { 2.2, 2.2, 2.6 }, SKIN)
		Kit.taper(
			head,
			place(H, { 0, 0, 1.0 }),
			place(H, { 0, -0.3, 8.6 }),
			1.6 * 0.6,
			1.4 * 0.6,
			turn(H, { 1, 0, 0 }),
			BEAK
		)
		Kit.taper(
			head,
			place(H, { 0, -0.6, 1.0 }),
			place(H, { 0, -0.7, 7.8 }),
			1.2 * 0.6,
			1.0 * 0.6,
			turn(H, { 1, 0, 0 }),
			BEAK
		)
		plate(head, H, { 0, 1.2, 0.6 }, { 0, 1.0, -1.6 }, { 0, 4.4, -6.0 }, 0.4, CREST)
		seg(head, H, { 0, 1.2, 0.6 }, { 0, 4.4, -6.0 }, 0.3, 0.6, AMBER, NEON, { 1, 0, 0 }, 0.2)
		seg(head, H, { 0, 1.0, -1.6 }, { 0, 4.4, -6.0 }, 0.3, 0.6, AMBER, NEON, { 1, 0, 0 }, 0.2)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.12 * s, 0.5, 0.4 }, -0.25 * s, 0, 0, H), s, DARK, AMBER, 0.8, 0.28)
		end
		-- The wings: arm bones to a wrist, a long wing finger, and membrane from it to the body, veined and edged
		-- in light.
		pet:limbPair("LeftWing", "RightWing", { 1.0, 6.0, 1.0 }, function(wing)
			local shoulder, elbow, wrist, tip =
				{ 1.0, 6.0, 1.0 }, { 5.0, 7.4, 2.6 }, { 8.0, 6.6, 1.4 }, { 13.6, 5.6, -1.6 }
			local root, hip = { 1.0, 5.2, -1.6 }, { 4.6, 5.4, -2.6 }
			seg(wing, W, shoulder, elbow, 0.7, 0.6, SKIN, nil, nil, 0.3)
			seg(wing, W, elbow, wrist, 0.6, 0.5, SKIN, nil, nil, 0.3)
			seg(wing, W, wrist, tip, 0.45, 0.4, SKIN, nil, nil, 0.2)
			plate(wing, W, wrist, tip, hip, 0.3, MEMBRANE)
			plate(wing, W, wrist, hip, elbow, 0.3, MEMBRANE_DARK)
			plate(wing, W, elbow, hip, root, 0.3, MEMBRANE)
			plate(wing, W, elbow, root, shoulder, 0.3, MEMBRANE_DARK)
			for _, v in { { wrist, hip }, { elbow, vlerp(hip, root, 0.5) }, { vlerp(wrist, tip, 0.5), hip } } do
				seg(wing, W, vlerp(v[1], v[2], 0.05), vlerp(v[1], v[2], 0.9), 0.14, 0.4, AMBER, NEON, { 0, 1, 0 })
			end
			seg(wing, W, tip, hip, 0.2, 0.36, AMBER, NEON, { 0, 1, 0 }, 0.2)
			for c = -1, 1 do
				Kit.taper(wing, wrist, vadd(wrist, { 0.2, -0.6, 0.6 + c * 0.3 }), 0.22, 0.2, { 0, 1, 0 }, DARK)
			end
		end)
		local function claws(limb: Limb)
			for t = -1, 1 do
				Kit.taper(
					limb,
					{ 0.7 + t * 0.2, 0.25, -0.6 },
					{ 0.7 + t * 0.25, 0.05, -0.05 },
					0.2,
					0.18,
					{ 0, 1, 0 },
					DARK
				)
			end
		end
		Common.legPair(
			pet,
			"LeftLeg",
			{ 0.7, 4.4, -1.6 },
			{ 0.8, 2.6, -1.2 },
			{ 0.7, 0.3, -0.6 },
			0.6,
			0.4,
			SKIN,
			claws
		)
		local tail = pet:limb("Tail", { 0, 5.0, -2.2 })
		spike(tail, W, { 0, 5.0, -2.2 }, { 0, 4.8, -4.2 }, 0.6, 0.5, { 1, 0, 0 }, SKIN)
		pet:seat(0, 6.6, -0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Triceratops, new look: a massive horned dinosaur in heavy olive-grey segments over a pale belly, glowing amber
-- stripes down its sides, a great bony frill edged in spikes with two glowing amber eye-spots on it, three long
-- ivory horns, a hooked beak, glowing eyes, and pillar legs.

Prehistoric.TriceratopsNew = {
	name = "Triceratops (new look)",
	newLookOf = "Triceratops",
	trueWedges = true,
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(112, 120, 92)
		local TOP = rgb(140, 148, 112)
		local DARK = rgb(70, 76, 58)
		local BELLY = rgb(214, 202, 166)
		local AMBER = rgb(255, 150, 40)
		local FRILL = rgb(186, 110, 60)
		local FRILL_EDGE = rgb(120, 70, 40)
		local HORN = rgb(242, 232, 208)
		local BEAK = rgb(60, 52, 44)

		local body = pet:limb("Body", { 0, 8.6, 0 })
		local trunk = chain(body, W, {
			{ 0, 8.6, 6.0, 7.0, 7.6 },
			{ 0, 9.0, 1.4, 8.4, 8.4 },
			{ 0, 8.8, -3.6, 8.2, 8.0 },
			{ 0, 8.4, -8.0, 7.0, 7.0 },
		}, { color = HIDE, top = TOP, belly = BELLY })
		Common.stripes(body, trunk, AMBER, NEON)
		Common.scutes(body, trunk, DARK)
		-- The head: a hooked beak, three long horns, glowing eyes, and the great frill rising behind.
		local head = pet:limb("Head", { 0, 8.4, 8.8 })
		local H = frame({ 0, 8.0, 10.4 }, 0, -0.1)
		seg(head, W, { 0, 8.6, 7.4 }, place(H, { 0, 0.3, -1.6 }), 5.0, 5.0, HIDE, nil, nil, 0.6)
		block(head, H, { 0, 0.3, 0 }, { 5.0, 4.4, 4.4 }, HIDE)
		block(head, H, { 0, 2.6, -0.2 }, { 4.0, 0.4, 3.6 }, TOP)
		block(head, H, { 0, -0.5, 3.4 }, { 3.0, 2.6, 2.8 }, HIDE)
		spike(head, H, { 0, -0.6, 4.6 }, { 0, -2.0, 5.8 }, 2.2, 1.8, { 1, 0, 0 }, BEAK)
		Common.branch(
			head,
			{ place(H, { 0, 1.0, 4.4 }), place(H, { 0, 2.0, 5.4 }), place(H, { 0, 3.0, 5.8 }) },
			1.0,
			HORN,
			HORN
		)
		for _, s in { 1, -1 } do
			glare(head, frame({ 2.55 * s, 1.0, 0.8 }, -0.3 * s, 0, 0, H), s, DARK, AMBER, 1.0, 0.36)
			Common.branch(head, {
				place(H, { 1.4 * s, 2.4, 0.8 }),
				place(H, { 1.8 * s, 4.0, 3.0 }),
				place(H, { 2.0 * s, 4.8, 6.4 }),
				place(H, { 1.9 * s, 4.8, 8.6 }),
			}, 1.3, HORN, HORN)
		end
		-- The frill: a fan of bony plates rising behind the head, spiked round its edge, two glowing eye-spots on it.
		local frillCentre = place(H, { 0, 1.6, -2.4 })
		for k = 0, 8 do
			local a0, a1 = (k / 9 - 0.5) * math.pi * 1.2, ((k + 1) / 9 - 0.5) * math.pi * 1.2
			local p0 = vadd(frillCentre, { 7.0 * math.sin(a0), 6.4 * math.cos(a0), -2.6 * math.cos(a0) })
			local p1 = vadd(frillCentre, { 7.0 * math.sin(a1), 6.4 * math.cos(a1), -2.6 * math.cos(a1) })
			plate(head, W, frillCentre, p0, p1, 0.8, if k % 2 == 0 then FRILL else FRILL_EDGE)
			local out = vnorm(vsub(p0, frillCentre))
			spike(head, W, p0, vadd(p0, vscale(out, 1.4)), 0.9, 0.7, { 0, 0, 1 }, FRILL_EDGE)
		end
		for _, s in { 1, -1 } do
			local spot = vadd(frillCentre, { 3.4 * s, 3.4, -1.6 })
			block(head, W, spot, { 1.6, 1.6, 1.1 }, AMBER, NEON, 0, 0.35, math.pi / 4)
		end
		local function foot(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 2.8, 1.0, 2.8 }, DARK)
				for k = -1, 1 do
					block(limb, W, vadd(at, { k * 0.9, -0.1, 1.3 }), { 0.7, 0.7, 0.4 }, HORN)
				end
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 3.4, 7.0, 5.4 },
			{ 3.6, 3.8, 5.6 },
			{ 3.6, 0.6, 5.8 },
			2.6,
			2.3,
			HIDE,
			foot({ 3.6, 0.5, 5.9 }),
			"FrontLeftShin"
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 3.4, 7.4, -6.0 },
			{ 3.6, 4.2, -5.6 },
			{ 3.6, 0.6, -6.2 },
			3.0,
			2.5,
			HIDE,
			foot({ 3.6, 0.5, -6.0 }),
			"BackLeftShin"
		)
		local tail = pet:limb("Tail", { 0, 8.6, -9.0 })
		local tailBlocks = chain(tail, W, {
			{ 0, 8.6, -9.0, 5.6, 5.6 },
			{ 0, 7.6, -13.0, 4.0, 4.0 },
			{ 0, 6.4, -16.4, 2.6, 2.6 },
			{ 0, 5.4, -19.0, 1.2, 1.2 },
		}, { color = HIDE, top = TOP, belly = BELLY })
		Common.stripes(tail, tailBlocks, AMBER, NEON)
		Common.scutes(tail, tailBlocks, DARK)
		pet:light(AMBER, 2.4, 30)
		pet:particles("Sparkles", rgb(255, 200, 110), 14)
		pet:aura(rgb(255, 150, 40), rgb(255, 230, 160))
		pet:seat(0, 13.2, -1.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Stegosaurus, new look: an arched dinosaur in green-brown segments over a pale belly, two rows of great diamond
-- plates down its back glowing amber at their edges, a small low head with glowing eyes, and a tail swung low ending
-- in four long spikes glowing at their tips.

Prehistoric.StegosaurusNew = {
	name = "Stegosaurus (new look)",
	newLookOf = "Stegosaurus",
	trueWedges = true,
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(110, 118, 76)
		local TOP = rgb(136, 144, 96)
		local DARK = rgb(64, 70, 46)
		local BELLY = rgb(214, 204, 160)
		local PLATE = rgb(196, 110, 56)
		local PLATE_DARK = rgb(150, 80, 44)
		local AMBER = rgb(255, 150, 40)
		local SPIKE = rgb(236, 226, 200)

		-- Two staggered rows of diamond plates along a stretch of back, glowing at their edges, all the way along
		-- (the owner asked for no gap where a rider sits).
		local function plates(limb: Limb, blocks: { Common.ChainBlock }, tall: number)
			for _, b in blocks do
				local axes, size = b[2], b[3]
				for _, s in { 1, -1 } do
					local root = on(b, s * size[1] * 0.12, size[2] * 0.45, s * size[3] * 0.2)
					local up = vadd(vscale(axes[2], 1), vscale(axes[1], s * 0.15))
					local top = vadd(root, vscale(up, size[2] * tall))
					local front = vadd(root, vadd(vscale(up, size[2] * tall * 0.45), vscale(axes[3], -size[3] * 0.45)))
					local back = vadd(root, vadd(vscale(up, size[2] * tall * 0.45), vscale(axes[3], size[3] * 0.45)))
					plate(limb, W, root, front, top, 0.5, if s == 1 then PLATE else PLATE_DARK)
					plate(limb, W, root, top, back, 0.5, if s == 1 then PLATE_DARK else PLATE)
					seg(limb, W, front, top, 0.24, 0.6, AMBER, NEON, axes[1], 0.2)
					seg(limb, W, top, back, 0.24, 0.6, AMBER, NEON, axes[1], 0.2)
				end
			end
		end

		local body = pet:limb("Body", { 0, 9.0, 0 })
		local trunk = chain(body, W, {
			{ 0, 7.0, 6.0, 4.4, 4.4 },
			{ 0, 9.4, 2.4, 6.0, 6.4 },
			{ 0, 10.0, -1.8, 6.4, 7.0 },
			{ 0, 9.0, -6.0, 5.6, 6.0 },
			{ 0, 7.4, -9.0, 4.0, 4.4 },
		}, { color = HIDE, top = TOP, belly = BELLY })
		plates(body, trunk, 0.8)
		local neck = chain(
			body,
			W,
			{ { 0, 5.6, 9.4, 1.8, 2.0 }, { 0, 6.2, 7.6, 2.6, 2.8 } },
			{ color = HIDE, top = TOP, belly = BELLY }
		)
		plates(body, neck, 0.5)
		local head = pet:limb("Head", { 0, 5.6, 9.4 })
		block(head, W, { 0, 5.4, 10.6 }, { 1.8, 1.6, 2.6 }, HIDE)
		block(head, W, { 0, 6.25, 10.5 }, { 1.4, 0.2, 2.2 }, TOP)
		spike(head, W, { 0, 5.0, 11.6 }, { 0, 4.6, 12.4 }, 0.9, 0.7, { 1, 0, 0 }, DARK)
		for _, s in { 1, -1 } do
			glare(head, frame({ 0.92 * s, 5.7, 10.6 }, -0.25 * s, 0, 0, nil, 0.6), s, DARK, AMBER, 0.9, 0.36)
		end
		local function foot(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 2.0, 0.8, 2.2 }, DARK)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 2.2, 6.2, 5.0 },
			{ 2.4, 3.4, 5.2 },
			{ 2.4, 0.5, 5.4 },
			1.8,
			1.6,
			HIDE,
			foot({ 2.4, 0.4, 5.6 }),
			"FrontLeftShin"
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 2.4, 9.0, -6.0 },
			{ 2.6, 4.8, -5.4 },
			{ 2.6, 0.5, -6.0 },
			2.6,
			2.0,
			HIDE,
			foot({ 2.6, 0.4, -5.8 }),
			"BackLeftShin"
		)
		-- The tail, swung low, plated, ending in four long spikes glowing at their tips.
		local tail = pet:limb("Tail", { 0, 7.4, -9.4 })
		local tailBlocks = chain(tail, W, {
			{ 0, 7.4, -9.4, 3.8, 4.2 },
			{ 0, 6.6, -13.0, 2.8, 3.0 },
			{ 0, 6.0, -16.4, 1.8, 2.0 },
			{ 0, 5.8, -19.4, 1.0, 1.2 },
		}, { color = HIDE, top = TOP, belly = BELLY })
		plates(tail, tailBlocks, 0.7)
		for _, s in { 1, -1 } do
			for k = 0, 1 do
				local root = { 0.4 * s, 6.2, -17.6 - k * 1.6 }
				local tip = vadd(root, { 2.6 * s, 1.6 - k * 0.2, -1.0 })
				Kit.taper(tail, root, vlerp(root, tip, 0.8), 0.8, 0.7, { 0, 1, 0 }, SPIKE)
				Kit.taper(tail, vlerp(root, tip, 0.7), tip, 0.5, 0.75, { 0, 1, 0 }, AMBER, NEON)
			end
		end
		pet:light(AMBER, 2.4, 30)
		pet:particles("Sparkles", rgb(255, 200, 110), 14)
		pet:aura(rgb(255, 150, 40), rgb(255, 230, 160))
		pet:seat(0, 13.6, 1.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Brachiosaurus, new look: a towering long-necked giant, drawn half as big again (the owner asked for it bigger),
-- nine times a player's height, in blue-grey segments over a pale belly, glowing amber spots down its sides, clusters
-- of amber crystal along its back and up its neck, a neck that sways with its head, a small head with an arched crest
-- and glowing eyes, pillar legs and a long sweeping tail.

Prehistoric.BrachiosaurusNew = {
	name = "Brachiosaurus (new look)",
	newLookOf = "Brachiosaurus",
	trueWedges = true,
	skeleton = "Strider",
	gait = "Stomp",
	scale = 1.45,
	draw = function(pet)
		local HIDE = rgb(104, 118, 132)
		local TOP = rgb(130, 146, 160)
		local DARK = rgb(60, 70, 82)
		local BELLY = rgb(214, 210, 192)
		local AMBER = rgb(204, 100, 20)
		local AMBER_TIP = rgb(255, 170, 50)
		local SPOT = rgb(255, 170, 60)
		local style = { color = HIDE, top = TOP, belly = BELLY }

		local function spots(limb: Limb, blocks: { Common.ChainBlock }, seed: number)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				for _, s in { 1, -1 } do
					for d = 0, 1 do
						local n = Kit.noise({ seed, i, d + s })
						limb:part(
							on(b, s * (size[1] * 0.5 + 0.02), size[2] * (n * 0.5 - 0.1), (d - 0.5) * size[3] * 0.5),
							{ 0.16, 0.6, 0.6 },
							axes,
							SPOT,
							NEON
						)
					end
				end
			end
		end

		local body = pet:limb("Body", { 0, 12.4, 0 })
		local trunk = chain(body, W, {
			{ 0, 12.4, 5.0, 6.6, 7.6 },
			{ 0, 12.6, 1.0, 7.4, 8.2 },
			{ 0, 12.0, -3.4, 7.0, 7.4 },
			{ 0, 11.0, -7.0, 5.6, 6.0 },
		}, style)
		spots(body, trunk, 1)
		Common.crystals(body, trunk, 0.5, AMBER, AMBER_TIP, 1, function(i)
			return i ~= 2
		end)
		-- The neck, rising high, belonging to the head so it sways as the head moves.
		local head = pet:limb("Head", { 0, 13.6, 5.0 })
		local neck = chain(head, W, {
			{ 0, 29.0, 13.6, 1.8, 2.0 },
			{ 0, 26.0, 12.6, 2.2, 2.4 },
			{ 0, 22.6, 11.0, 2.8, 3.0 },
			{ 0, 19.0, 9.0, 3.6, 3.8 },
			{ 0, 15.6, 6.6, 4.6, 4.8 },
			{ 0, 13.6, 5.0, 5.6, 6.0 },
		}, {
			color = HIDE,
			top = TOP,
			belly = BELLY,
			stripe = DARK,
			stripeLean = 0.3,
			glow = Common.SOLID,
			dorsal = { 0, 0.5, -1 },
		})
		spots(head, neck, 2)
		Common.crystals(head, neck, 0.45, AMBER, AMBER_TIP, 4, function(i)
			return i % 2 == 0
		end)
		local H = frame({ 0, 29.8, 14.6 }, 0, -0.1)
		block(head, H, { 0, 0, 0 }, { 2.2, 1.8, 3.0 }, HIDE)
		block(head, H, { 0, 1.3, -0.3 }, { 1.6, 1.4, 1.8 }, HIDE)
		block(head, H, { 0, 2.05, -0.3 }, { 1.2, 0.2, 1.4 }, TOP)
		block(head, H, { 0, -0.55, 1.4 }, { 2.0, 0.2, 0.2 }, DARK)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.12 * s, 0.3, 0.1 }, -0.25 * s, 0, 0, H), s, DARK, AMBER_TIP, 0.8, 0.3)
		end
		local function foot(at: Vec)
			return function(limb: Limb)
				block(limb, W, at, { 2.8, 1.0, 2.8 }, DARK)
			end
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 2.6, 11.4, 4.0 },
			{ 2.8, 6.2, 4.4 },
			{ 2.8, 0.8, 4.4 },
			2.6,
			2.4,
			HIDE,
			foot({ 2.8, 0.5, 4.5 }),
			"FrontLeftShin"
		)
		Common.legPair(
			pet,
			"BackLeftLeg",
			{ 2.6, 11.0, -5.6 },
			{ 2.8, 6.0, -5.2 },
			{ 2.8, 0.8, -5.6 },
			2.8,
			2.5,
			HIDE,
			foot({ 2.8, 0.5, -5.5 }),
			"BackLeftShin"
		)
		local tail = pet:limb("Tail", { 0, 11.0, -7.4 })
		local tailBlocks = chain(tail, W, {
			{ 0, 11.0, -7.4, 5.0, 5.4 },
			{ 0, 9.6, -11.4, 3.8, 4.0 },
			{ 0.6, 8.0, -15.4, 2.6, 2.8 },
			{ 1.6, 6.8, -19.0, 1.6, 1.8 },
			{ 2.6, 6.0, -22.0, 0.8, 0.9 },
		}, style)
		spots(tail, tailBlocks, 3)
		pet:light(AMBER_TIP, 3, 40)
		pet:particles("Sparkles", rgb(255, 200, 110), 18)
		pet:aura(rgb(255, 150, 40), rgb(200, 220, 255))
		pet:seat(0, 17.6, -0.4)
	end,
}

return Prehistoric
