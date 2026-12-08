--!strict
-- Pets won as prizes, which no zone's egg hatches: the Obsidian Drake, the Lucky Wheel's own pet
-- (Config/Rewards.WHEEL_PET), which comes in an egg of its own (EggModels/Designs.ObsidianDrake), and the shelved
-- Jackpot Jackalope, the wheel's pet before it (both drawn 5 Dec 2026, when the owner swapped the hare for the drake:
-- "make the pet obtainable from the wheel an obsidian drake"). See PetModels/Designs for the style they are drawn in,
-- and PetModels/Segmented and PetModels/Common for the drawing tools.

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
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local horn = Segmented.horn
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place

local band = Common.band
local toes = Common.toes
local glare = Common.glare
local on = Common.on

local Prizes: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Obsidian Drake: a wingless drake of volcanic glass (the owner, 5 Dec 2026: "an obsidian drake ... it should be
-- dark", from reference pictures of prowling, spiked drakes), drawn in the game's own style. Its fourth design, drawn
-- the same day after a slim one and a sleek one, from the owner's first picture of a drake on the prowl ("make one
-- more iteration or change or new deisgn more akin to the first pic i sent"). It prowls low: high, heavy shoulders,
-- its back sloping down to its hips, a short thick neck dropping to a head held low and forward, and a long tail
-- sweeping back and curling up. Scales of near-black obsidian with a violet sheen, split by seams of violet light,
-- with raised bands of armour across its back, flanks and legs like a crocodile's, and banded plates underneath. A
-- ridge of great black glass spines runs from its brow to the tip of its tail, tallest over the shoulders, with a
-- frill of smaller ones down each side of its neck (and dark studs, no spines, where a rider sits). Its head, unlike
-- the Lava Dragon's (no horn on its nose, no crown curling up, no cheek fans), is broad and heavy-browed, with small
-- violet eyes glaring from under the brow, a crest of spines down its middle, two ridged horns sweeping straight
-- back along its neck and a shorter pair under them, spikes under its jaw, and its jaws open on white fangs and a
-- violet glow deep in its throat. Thick legs, the front ones reaching forward on great four-clawed hands, the hind
-- ones folding to a high hock, and long black claws. As a Molten pet (a magma egg won during Magma Rain) its glows
-- turn to fire.

Prizes.ObsidianDrake = {
	name = "Obsidian Drake",
	skeleton = "Beast",
	gait = "Walk",
	scale = 1,
	draw = function(pet)
		local HIDE = rgb(30, 26, 40)
		local HIDE_TOP = rgb(50, 44, 68)
		local HIDE_DARK = rgb(14, 11, 20)
		local BELLY = rgb(46, 40, 60)
		local BAND = rgb(22, 19, 30)
		local SHARD = rgb(18, 15, 24)
		local GLASS_FACE = rgb(44, 38, 64)
		local MOUTH = rgb(40, 16, 52)
		local VEIN = rgb(166, 84, 255)
		local VEIN_HOT = rgb(226, 184, 255)
		local EYE = rgb(200, 126, 255)
		local FANG = rgb(236, 230, 242)

		-- A great spine of black glass on top of a chain block, `tall` high and raking back, `dz` along the block: a
		-- glassy face on each side of it, and a seam of violet light where it grows from the scales.
		local function spine(limb: Limb, b: any, tall: number, dz: number?)
			local axes, size = b[2], b[3]
			local root = on(b, 0, size[2] * 0.5, dz or 0)
			local tip = vadd(root, vadd(vscale(axes[2], tall), vscale(axes[3], tall * 0.55)))
			local long = math.max(1.0, math.min(size[3] * 0.8, tall * 0.95))
			local thick = math.max(0.5, size[1] * 0.15)
			Kit.taper(limb, root, tip, long, thick, axes[1], SHARD)
			Kit.taper(
				limb,
				vadd(root, vscale(axes[2], 0.12)),
				vlerp(root, tip, 0.6),
				long * 0.6,
				thick + 0.16,
				axes[1],
				GLASS_FACE
			)
			limb:part(vadd(root, vscale(axes[2], 0.05)), { thick + 0.3, 0.3, long * 0.9 }, axes, VEIN, NEON)
		end

		-- Raised bands of armour across the back and down the flanks of each block of a chain, `count` to a block.
		local function armour(limb: Limb, blocks: { any }, count: number)
			for _, b in blocks do
				local size = b[3]
				for k = 1, count do
					local t = (k / (count + 1) - 0.5) * size[3]
					limb:part(on(b, 0, size[2] * 0.18, t), { size[1] + 0.4, size[2] * 0.82, 0.45 }, b[2], HIDE_TOP)
				end
			end
		end

		-- Dark bands across the plates under each block of a chain, as on a crocodile's underside.
		local function bands(limb: Limb, blocks: { any })
			for _, b in blocks do
				local size = b[3]
				for _, t in { -0.24, 0.18 } do
					limb:part(on(b, 0, -size[2] * 0.6, t * size[3]), { size[1] * 0.86, 0.3, 0.4 }, b[2], BAND)
				end
			end
		end

		-- Raised bands of armour round a leg from `a` to `b`, at each of `at` (how far along it).
		local function rings(limb: Limb, a: Vec, b: Vec, at: { number }, w: number, h: number)
			for _, t in at do
				band(limb, a, b, t, w + 0.1, h + 0.1, HIDE_TOP, { 0, 0, 1 }, "SmoothPlastic")
			end
		end

		-- The body: high, heavy shoulders, a deep chest and a back sloping down to strong hips, seams of violet light
		-- down each flank, bands of armour across it, great spines over the shoulders and hips, dark studs where a
		-- rider sits.
		local body = pet:limb("Body", { 0, 13.8, 0 })
		local trunk = chain(body, W, {
			{ 0, 14.8, 9.8, 7.0, 8.0 },
			{ 0, 14.6, 5.6, 8.4, 9.0 },
			{ 0, 14.0, 1.2, 7.6, 7.8 },
			{ 0, 13.6, -3.2, 6.6, 6.8 },
			{ 0, 13.4, -7.2, 7.4, 7.4 },
			{ 0, 13.4, -10.6, 6.6, 6.6 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY })
		Common.cracks(body, trunk, VEIN, 0.22, 5)
		armour(body, trunk, 2)
		bands(body, trunk)
		Common.scutes(body, trunk, SHARD, function(i)
			return i == 3
		end)
		spine(body, trunk[1], 4.6)
		spine(body, trunk[2], 1.8, -0.8)
		spine(body, trunk[4], 2.6, 0.4)
		spine(body, trunk[5], 3.2)

		-- The neck, short and thick, dropping from the shoulders to hold the head low: spines down its top, a frill of
		-- smaller ones down each side, armour bands across it and banded plates under it.
		local neck = chain(body, W, {
			{ 0, 11.0, 17.8, 4.0, 4.2 },
			{ 0, 11.8, 16.0, 4.8, 5.2 },
			{ 0, 12.8, 14.2, 5.6, 6.2 },
			{ 0, 13.8, 12.2, 6.4, 7.2 },
			{ 0, 14.8, 10.0, 7.0, 8.0 },
		}, { color = HIDE, top = HIDE_TOP, belly = BELLY, spikes = SHARD, spikeSize = 0.36 })
		armour(body, neck, 1)
		bands(body, neck)
		for i, b in neck do
			spine(body, b, 2.2 + i * 0.5)
		end

		-- The head, broad and heavy, held low and tipped nose-down: a heavy brow over small glaring violet eyes, a crest
		-- of spines down its middle, two ridged horns sweeping straight back along the neck and a shorter pair under
		-- them, spikes under the jaw, and its jaws open on white fangs and a violet glow deep in its throat.
		local head = pet:limb("Head", { 0, 11.0, 17.8 })
		local H = frame({ 0, 11.2, 19.6 }, 0, -0.2, nil, nil, 1.2)
		block(head, H, { 0, 0.5, -0.4 }, { 4.0, 3.2, 3.8 }, HIDE)
		block(head, H, { 0, 2.2, -0.5 }, { 3.0, 0.4, 3.4 }, HIDE_TOP)
		block(head, H, { 0, 0.35, 3.0 }, { 3.0, 2.2, 3.4 }, HIDE)
		block(head, H, { 0, 0.2, 5.4 }, { 2.5, 1.9, 1.8 }, HIDE)
		block(head, H, { 0, 1.5, 3.4 }, { 2.2, 0.35, 4.4 }, HIDE_TOP, nil, 0, -0.08)
		for t = 0, 1 do
			block(head, H, { 0, 0.4, 2.2 + t * 2.0 }, { 3.1 - t * 0.5, 2.3, 0.4 }, HIDE_TOP)
		end
		-- The mouth: dark inside, a violet glow deep in the throat, white fangs down the upper jaw.
		block(head, H, { 0, -0.95, 3.0 }, { 2.7, 0.5, 5.2 }, MOUTH)
		block(head, H, { 0, -1.2, 0.6 }, { 2.4, 0.9, 2.0 }, VEIN, NEON)
		-- The crest of spines down the middle of the skull, leading into the ridge down its neck.
		spike(head, H, { 0, 2.3, 1.8 }, { 0, 3.3, 0.6 }, 1.2, 0.6, { 1, 0, 0 }, SHARD)
		spike(head, H, { 0, 2.4, 0.3 }, { 0, 4.1, -1.5 }, 1.6, 0.7, { 1, 0, 0 }, SHARD)
		spike(head, H, { 0, 2.3, -1.5 }, { 0, 4.6, -3.6 }, 1.8, 0.8, { 1, 0, 0 }, SHARD)
		for _, s in { 1, -1 } do
			for t = 0, 4 do
				local z = 2.0 + t * 0.95
				local long = if t == 4 then 1.5 elseif t == 2 then 1.0 else 0.7
				spike(head, H, { 1.2 * s, -1.1, z }, { 1.16 * s, -1.1 - long, z + 0.12 }, 0.45, 0.4, { s, 0, 0 }, FANG)
			end
			-- Small violet eyes glaring from under a heavy brow.
			glare(head, frame({ 2.0 * s, 1.0, 0.9 }, -0.2 * s, 0, 0, H), s, HIDE_DARK, EYE, 1.5, 0.45)
			block(head, H, { 1.6 * s, 1.85, 0.9 }, { 1.5, 0.8, 2.8 }, HIDE_TOP, nil, -0.15 * s, -0.25, -0.25 * s)
			-- Glowing nostrils.
			block(head, H, { 0.7 * s, 0.8, 6.32 }, { 0.45, 0.28, 0.12 }, VEIN, NEON)
			-- Two ridged horns sweeping straight back along the neck, and a shorter pair under them.
			horn(head, H, {
				{ 1.7 * s, 1.9, -1.4 },
				{ 2.8 * s, 2.8, -3.4 },
				{ 3.6 * s, 3.4, -5.6 },
				{ 4.1 * s, 3.6, -8.4 },
			}, 1.8, SHARD, HIDE_TOP)
			horn(
				head,
				H,
				{ { 2.0 * s, 0.4, -1.8 }, { 3.0 * s, 0.5, -3.4 }, { 3.6 * s, 0.2, -5.0 } },
				1.0,
				SHARD,
				HIDE_TOP
			)
			-- Spikes raking back from the hinge of the jaw.
			spike(head, H, { 1.9 * s, -0.6, -1.6 }, { 2.9 * s, -1.6, -3.2 }, 0.8, 0.5, { 0, 1, 0 }, SHARD)
			spike(head, H, { 1.7 * s, -1.2, -0.8 }, { 2.4 * s, -2.6, -2.0 }, 0.7, 0.45, { 0, 1, 0 }, SHARD)
		end

		-- The lower jaw, open: fangs along it, a pale plate under it, and spikes along its underside.
		local jaw = pet:limb("Jaw", place(H, { 0, -1.0, -1.0 }), "Head")
		local J = frame({ 0, -1.0, -1.0 }, 0, -0.32, nil, H)
		block(jaw, J, { 0, -0.5, 2.8 }, { 2.9, 1.0, 5.8 }, HIDE)
		block(jaw, J, { 0, -1.05, 2.8 }, { 2.4, 0.3, 5.4 }, BELLY)
		block(jaw, J, { 0, 0.05, 2.4 }, { 2.3, 0.12, 4.4 }, MOUTH)
		for _, s in { 1, -1 } do
			for t = 0, 3 do
				local z = 1.6 + t * 1.0
				local long = if t == 3 then 0.9 else 0.6
				spike(jaw, J, { 1.1 * s, 0, z }, { 1.06 * s, long, z - 0.1 }, 0.42, 0.36, { s, 0, 0 }, FANG)
			end
			for t = 0, 1 do
				spike(
					jaw,
					J,
					{ 1.0 * s, -0.9, 1.4 + t * 2.0 },
					{ 1.5 * s, -2.0, 0.4 + t * 2.0 },
					0.6,
					0.4,
					{ 1, 0, 0 },
					SHARD
				)
			end
		end

		-- Legs, thick and banded with armour: a heavy shoulder rising over the back, an upper arm to the elbow and a
		-- forearm reaching forward to a great hand with four long black claws; hind legs with heavy haunches, shins
		-- folding back to a high hock and a long clawed foot. A spike at each shoulder, elbow and hock.
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 4.0, 15.0, 7.4 }, function(leg)
			block(leg, W, { 4.2, 14.6, 7.2 }, { 3.4, 5.6, 4.8 }, HIDE, nil, 0, 0, 0.1)
			block(leg, W, { 4.5, 17.5, 7.2 }, { 2.4, 0.4, 4.0 }, HIDE_TOP, nil, 0, 0, 0.1)
			for k = 0, 1 do
				block(leg, W, { 4.3, 15.4 - k * 2.2, 7.2 }, { 3.7, 0.45, 5.0 }, HIDE_TOP, nil, 0, 0, 0.1)
			end
			spike(leg, W, { 5.2, 16.6, 6.8 }, { 6.0, 18.8, 4.6 }, 1.2, 0.8, { 0, 0, 1 }, SHARD)
			local a, b = { 4.4, 13.0, 7.4 }, { 4.8, 7.8, 5.4 }
			seg(leg, W, a, b, 3.0, 3.2, HIDE, nil, { 0, 0, 1 }, 0.8)
			rings(leg, a, b, { 0.45, 0.8 }, 3.0, 3.2)
			band(leg, a, b, 0.97, 3.1, 3.3, VEIN, { 0, 0, 1 })
		end)
		pet:limbPair("FrontLeftShin", "FrontRightShin", { 4.8, 7.8, 5.4 }, function(shin)
			local a, b = { 4.8, 8.0, 5.3 }, { 4.7, 2.0, 8.4 }
			seg(shin, W, a, b, 2.5, 2.6, HIDE, nil, { 0, 0, 1 }, 0.8)
			rings(shin, a, b, { 0.3, 0.6 }, 2.5, 2.6)
			spike(shin, W, { 4.9, 7.6, 4.3 }, { 5.0, 6.8, 2.4 }, 1.0, 0.7, { 1, 0, 0 }, SHARD)
			block(shin, W, { 4.7, 0.9, 9.4 }, { 3.2, 1.8, 3.4 }, HIDE)
			block(shin, W, { 4.7, 1.9, 9.2 }, { 2.4, 0.3, 2.6 }, HIDE_TOP)
			toes(shin, { 4.7, 0, 10.6 }, 4, 0.8, 1.6, 1.0, HIDE, SHARD)
		end, "FrontLeftLeg")
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 3.8, 14.0, -7.8 }, function(leg)
			local thigh = frame({ 4.2, 11.8, -7.0 }, 0, 0.3, 0.06)
			block(leg, thigh, { 0, 0, 0 }, { 3.8, 7.6, 5.8 }, HIDE)
			block(leg, thigh, { 0.3, 2.6, 0 }, { 3.3, 2.0, 6.0 }, HIDE_TOP)
			for k = 0, 1 do
				block(leg, thigh, { 0.05, 0.8 - k * 2.2, 0 }, { 4.1, 0.45, 6.1 }, HIDE_TOP)
			end
			spike(leg, thigh, { 1.4, 3.2, -1.6 }, { 2.2, 5.4, -4.0 }, 1.2, 0.8, { 0, 0, 1 }, SHARD)
			seg(leg, W, { 4.4, 9.6, -7.0 }, { 4.5, 7.6, -4.6 }, 3.0, 3.2, HIDE, nil, { 0, 0, 1 }, 0.9)
		end)
		pet:limbPair("BackLeftShin", "BackRightShin", { 4.5, 7.6, -4.6 }, function(shin)
			local a, b = { 4.5, 7.8, -4.5 }, { 4.6, 3.6, -8.6 }
			seg(shin, W, a, b, 2.4, 2.6, HIDE, nil, { 0, 0, 1 }, 0.7)
			rings(shin, a, b, { 0.4 }, 2.4, 2.6)
			band(shin, a, b, 0.92, 2.5, 2.7, VEIN, { 0, 0, 1 })
			seg(shin, W, { 4.6, 3.9, -8.5 }, { 4.6, 1.3, -7.0 }, 2.0, 2.0, HIDE, nil, { 0, 0, 1 }, 0.6)
			spike(shin, W, { 4.6, 4.0, -9.4 }, { 4.7, 3.8, -11.6 }, 1.0, 0.8, { 1, 0, 0 }, SHARD)
			block(shin, W, { 4.6, 0.8, -6.4 }, { 3.0, 1.6, 3.4 }, HIDE)
			block(shin, W, { 4.6, 1.7, -6.6 }, { 2.2, 0.3, 2.4 }, HIDE_TOP)
			toes(shin, { 4.6, 0, -5.2 }, 3, 0.9, 1.6, 1.0, HIDE, SHARD)
		end, "BackLeftLeg")

		-- The tail, thick at its root, sweeping back and curling up to a point: armour bands across it, banded plates
		-- under it, spines down its top shrinking to its tip and small spikes down its sides.
		local tail = pet:limb("Tail", { 0, 13.4, -10.6 })
		local links = {
			{ 0, 13.6, -10.0, 6.0, 6.0 },
			{ 0, 13.4, -14.4, 5.0, 5.0 },
			{ 0, 13.4, -18.8, 4.2, 4.1 },
			{ 0.4, 13.8, -23.0, 3.4, 3.3 },
			{ 0.8, 14.8, -26.8, 2.8, 2.7 },
			{ 0.8, 16.4, -30.0, 2.2, 2.2 },
			{ 0.4, 18.4, -32.4, 1.7, 1.7 },
			{ 0, 20.6, -33.8, 1.3, 1.3 },
		}
		local tailBlocks =
			chain(tail, W, links, { color = HIDE, top = HIDE_TOP, belly = BELLY, spikes = SHARD, spikeSize = 0.3 })
		armour(tail, tailBlocks, 1)
		bands(tail, tailBlocks)
		Common.cracks(tail, { tailBlocks[1], tailBlocks[2] }, VEIN, 0.2, 11)
		for i, b in tailBlocks do
			spine(tail, b, math.max(0.9, 3.0 - i * 0.32))
		end
		local last, before = links[#links], links[#links - 1]
		local tip = { last[1], last[2], last[3] }
		local ahead = vnorm(vsub(tip, { before[1], before[2], before[3] }))
		spike(tail, W, vsub(tip, vscale(ahead, 0.3)), vadd(tip, vscale(ahead, 2.6)), 1.3, 1.3, { 1, 0, 0 }, HIDE)

		pet:light(VEIN, 3.4, 44)
		pet:particles("Embers", VEIN_HOT, 18)
		pet:aura(VEIN, rgb(96, 44, 170))
		pet:seat(0, 17.8, -1.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Jackpot Jackalope: a great golden hare of the Lucky Wheel. Polished gold fur with a cream belly and chest, a
-- jewelled collar with a golden bell, a glowing four-leaf clover on its chest, red and white prize-wheel diamonds
-- along its flanks and a spinning-wheel medallion on each haunch, a row of gold coins down its back, long ears lined
-- in pink and rimmed with glowing gold, ruby eyes with a glint, buck teeth, gold whiskers, and great branching
-- antlers of glowing emerald hung with gold coins; a white cotton tail holding a glowing star. The wheel's pet for a
-- few hours (5 Dec 2026), then shelved when the Obsidian Drake took its place: players who won one keep it.

Prizes.JackpotJackalope = {
	name = "Jackpot Jackalope",
	shelved = "Secret",
	skeleton = "Quadruped",
	gait = "Hop",
	scale = 1,
	draw = function(pet)
		local GOLD = rgb(246, 186, 46)
		local GOLD_TOP = rgb(255, 214, 92)
		local GOLD_DEEP = rgb(214, 140, 24)
		local CREAM = rgb(255, 240, 200)
		local PINK = rgb(255, 150, 176)
		local GLOW_GOLD = rgb(255, 226, 110)
		local EMERALD = rgb(40, 230, 120)
		local EMERALD_DEEP = rgb(20, 160, 80)
		local RUBY = rgb(240, 30, 70)
		local WHEEL_RED = rgb(230, 40, 60)
		local WHEEL_WHITE = rgb(255, 250, 240)
		local DARK = rgb(50, 26, 20)
		local COTTON = rgb(255, 255, 255)

		-- The body: a deep chest, a long back and a round rump, gold above and cream below.
		local body = pet:limb("Body", { 0, 10.6, 0 })
		local trunk = chain(body, W, {
			{ 0, 11.2, 6.4, 7.0, 8.2 },
			{ 0, 10.6, 2.4, 8.4, 9.0 },
			{ 0, 10.4, -1.6, 9.0, 9.2 },
			{ 0, 10.8, -5.4, 8.8, 8.8 },
			{ 0, 11.6, -8.2, 6.6, 6.8 },
		}, { color = GOLD, top = GOLD_TOP, belly = CREAM })
		-- Gold coins down the spine, but where a rider sits (the middle blocks).
		for i, b in trunk do
			if i == 1 or i >= 4 then
				local size = b[3]
				for _, t in { -0.25, 0.25 } do
					local c = on(b, 0, size[2] * 0.5 + 0.3, t * size[3])
					block(body, W, c, { 1.6, 0.4, 1.6 }, GLOW_GOLD, NEON)
					block(body, W, { c[1], c[2] + 0.25, c[3] }, { 1.0, 0.2, 1.0 }, GOLD_DEEP)
				end
			end
		end
		-- Prize-wheel diamonds along each flank: red and white in turn, each rimmed in glowing gold.
		for i, b in trunk do
			local size = b[3]
			for _, s in { 1, -1 } do
				local c = on(b, s * size[1] * 0.5, size[2] * 0.05, 0)
				local color = if i % 2 == 0 then WHEEL_RED else WHEEL_WHITE
				block(body, W, c, { 0.5, 2.6, 2.6 }, GLOW_GOLD, NEON, 0, math.rad(45), 0)
				block(body, W, { c[1] + s * 0.15, c[2], c[3] }, { 0.5, 2.0, 2.0 }, color, nil, 0, math.rad(45), 0)
			end
		end

		-- The neck, rising to the head, and its collar: gold links set with rubies, a golden bell hanging in front.
		local neck = chain(body, W, {
			{ 0, 16.0, 9.6, 4.8, 5.2 },
			{ 0, 14.0, 8.4, 5.8, 6.4 },
			{ 0, 12.2, 6.8, 6.6, 7.6 },
		}, { color = GOLD, top = GOLD_TOP, belly = CREAM, dorsal = { 0, 0.4, -1 } })
		-- A fluffy cream ruff round the front of the neck, under the collar.
		local ruff = neck[2]
		local ruffSize = ruff[3]
		for k = 0, 6 do
			local angle = math.pi * (1.1 + k / 6 * 0.8)
			Kit.egg(
				body,
				on(ruff, math.cos(angle) * ruffSize[1] * 0.45, math.sin(angle) * ruffSize[2] * 0.4, ruffSize[3] * 0.35),
				{ 2.2, 2.2, 2.2 },
				nil,
				CREAM
			)
		end
		local collar = neck[2]
		local collarSize = collar[3]
		for k = 0, 7 do
			local angle = k / 8 * math.pi * 2
			local c = on(collar, math.cos(angle) * collarSize[1] * 0.52, math.sin(angle) * collarSize[2] * 0.52, 0)
			block(body, W, c, { 1.3, 1.3, 1.1 }, if k % 2 == 0 then GLOW_GOLD else RUBY, NEON)
		end
		local bellTop = on(collar, 0, -collarSize[2] * 0.55, 0.6)
		Kit.egg(body, { bellTop[1], bellTop[2] - 1.0, bellTop[3] + 0.4 }, { 1.9, 1.9, 1.9 }, nil, GOLD_TOP)
		block(body, W, { bellTop[1], bellTop[2] - 1.7, bellTop[3] + 0.5 }, { 2.3, 0.4, 2.3 }, GOLD_DEEP)
		block(body, W, { bellTop[1], bellTop[2] - 2.0, bellTop[3] + 0.5 }, { 0.6, 0.6, 0.6 }, DARK)

		-- A glowing four-leaf clover on the chest, under the collar.
		local chest = trunk[1]
		local chestSize = chest[3]
		local heart = on(chest, 0, chestSize[2] * 0.05, chestSize[3] * 0.5 + 0.1)
		for k = 0, 3 do
			local angle = k / 4 * math.pi * 2 + math.pi / 4
			Kit.egg(
				body,
				{ heart[1] + math.cos(angle) * 0.9, heart[2] + math.sin(angle) * 0.9, heart[3] },
				{ 1.5, 1.5, 0.5 },
				nil,
				EMERALD,
				NEON
			)
		end
		block(body, W, heart, { 0.6, 0.6, 0.7 }, CREAM, NEON)
		seg(body, W, heart, { heart[1] + 0.4, heart[2] - 1.9, heart[3] }, 0.3, 0.3, EMERALD_DEEP, NEON)

		-- The head: a round gold head, cream muzzle and cheeks, pink nose, buck teeth, ruby eyes, gold whiskers.
		local head = pet:limb("Head", { 0, 16.4, 9.8 })
		local H = frame({ 0, 18.0, 11.6 }, 0, -0.08)
		block(head, H, { 0, 0, 0 }, { 6.0, 5.2, 6.0 }, GOLD)
		block(head, H, { 0, 2.6, -0.4 }, { 4.6, 0.6, 4.8 }, GOLD_TOP)
		block(head, H, { 0, -1.2, 2.6 }, { 4.2, 2.8, 2.4 }, CREAM)
		for _, s in { 1, -1 } do
			block(head, H, { s * 2.2, -1.4, 1.4 }, { 2.0, 2.4, 2.8 }, CREAM)
			-- Whiskers, glowing gold.
			for k, lift in { 0.4, 0, -0.4 } do
				seg(
					head,
					H,
					{ s * 1.6, -0.9 + lift, 3.4 },
					{ s * (4.6 + k * 0.3), -0.6 + lift * 2.2, 3.0 },
					0.16,
					0.16,
					GLOW_GOLD,
					NEON
				)
			end
			-- Ruby eyes with a white glint, under a gold brow.
			local e = frame({ s * 2.95, 0.7, 1.0 }, -0.35 * s, 0, 0, H, 0.9)
			Common.eye(head, e, s, DARK, RUBY, DARK)
			block(head, H, { s * 2.2, 2.0, 1.2 }, { 2.0, 0.5, 1.6 }, GOLD_DEEP, nil, 0, 0, -0.2 * s)
		end
		block(head, H, { 0, -0.3, 3.9 }, { 1.4, 0.9, 0.5 }, PINK)
		block(head, H, { 0, -2.6, 3.6 }, { 1.4, 1.2, 0.4 }, WHEEL_WHITE)
		block(head, H, { 0, -2.6, 3.7 }, { 0.12, 1.2, 0.3 }, DARK)

		-- Ears: tall and pointed, pink inside, rimmed in glowing gold.
		for _, s in { 1, -1 } do
			local base, mid, tip = { s * 1.5, 2.2, -0.6 }, { s * 2.0, 6.0, -1.2 }, { s * 2.3, 9.4, -1.6 }
			seg(head, H, base, mid, 1.9, 1.0, GOLD, nil, { 0, 0, 1 }, 0.5)
			seg(head, H, mid, tip, 1.5, 0.9, GOLD, nil, { 0, 0, 1 }, 0.4)
			seg(head, H, { base[1], base[2] + 0.6, base[3] + 0.4 }, mid, 1.1, 0.4, PINK, nil, { 0, 0, 1 })
			seg(head, H, { mid[1], mid[2], mid[3] + 0.36 }, { tip[1], tip[2] - 0.6, tip[3] + 0.3 }, 0.8, 0.4, PINK)
			seg(head, H, { tip[1], tip[2] - 0.8, tip[3] }, { tip[1], tip[2] + 0.6, tip[3] }, 1.2, 1.0, GLOW_GOLD, NEON)
		end

		-- Antlers of glowing emerald, branching out above the ears, gold coins hanging from their tines.
		for _, s in { 1, -1 } do
			local root = { s * 2.4, 2.4, 0.4 }
			local elbow = { s * 4.2, 5.0, 0.6 }
			local top = { s * 5.4, 8.6, 0.0 }
			seg(head, H, root, elbow, 1.2, 1.2, EMERALD_DEEP, NEON, nil, 0.5)
			-- A gold cuff where each antler grows from the head.
			seg(head, H, root, vlerp(root, elbow, 0.25), 1.7, 1.7, GOLD_DEEP)
			seg(head, H, vlerp(root, elbow, 0.25), vlerp(root, elbow, 0.32), 1.8, 1.8, GLOW_GOLD, NEON)
			seg(head, H, elbow, top, 1.0, 1.0, EMERALD, NEON, nil, 0.4)
			local tines = {
				{ elbow, { s * 6.8, 6.2, 1.4 } },
				{ vlerp(elbow, top, 0.5), { s * 4.0, 9.0, 1.6 } },
				{ vlerp(elbow, top, 0.7), { s * 7.4, 9.4, -0.4 } },
				{ top, { s * 5.0, 10.8, -0.6 } },
				{ top, { s * 6.6, 10.6, 0.6 } },
			}
			for k, tine in tines do
				seg(head, H, tine[1], tine[2], 0.7, 0.7, EMERALD, NEON, nil, 0.3)
				block(head, H, tine[2], { 0.9, 0.9, 0.9 }, WHEEL_WHITE, NEON, 0.6, 0.6, 0)
				-- A coin on every other tine, hanging from its tip on a short gold link.
				if k % 2 == 1 then
					local hang = { tine[2][1], tine[2][2] - 1.1, tine[2][3] }
					block(head, H, { hang[1], hang[2] + 0.5, hang[3] }, { 0.2, 0.7, 0.2 }, GOLD_DEEP)
					block(head, H, hang, { 1.3, 1.3, 0.3 }, GLOW_GOLD, NEON)
					block(head, H, { hang[1], hang[2], hang[3] + 0.1 }, { 0.8, 0.8, 0.25 }, GOLD_DEEP)
				end
			end
		end

		-- Front legs: slim, with glowing gold cuffs and cream paws.
		local function frontPaw(limb: Limb)
			block(limb, W, { 2.8, 0.8, 7.4 }, { 2.6, 1.6, 3.4 }, CREAM)
			block(limb, W, { 2.8, 1.7, 7.2 }, { 2.4, 0.3, 2.4 }, GOLD_TOP)
			Common.toes(limb, { 2.8, 0, 8.6 }, 3, 0.8, 0.8, 0.7, CREAM, GOLD_DEEP)
		end
		Common.legPair(
			pet,
			"FrontLeftLeg",
			{ 2.8, 10.0, 6.4 },
			{ 3.0, 5.4, 6.8 },
			{ 2.8, 1.2, 7.2 },
			2.6,
			2.0,
			GOLD,
			function(leg)
				frontPaw(leg)
				Common.band(leg, { 3.0, 5.4, 6.8 }, { 2.8, 1.2, 7.2 }, 0.35, 2.0, 2.0, GLOW_GOLD, { 0, 0, 1 })
			end
		)

		-- Back legs: big haunches, each with a prize-wheel medallion on its side, and long hind feet.
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 3.6, 10.6, -4.4 }, function(leg)
			local thigh = frame({ 3.9, 8.8, -4.8 }, 0, 0.25, 0.05)
			block(leg, thigh, { 0, 0, 0 }, { 3.6, 8.0, 7.6 }, GOLD)
			block(leg, thigh, { -0.2, 3.6, 0 }, { 3.2, 1.2, 7.0 }, GOLD_TOP)
			seg(leg, W, { 4.0, 6.0, -7.2 }, { 4.0, 1.6, -6.0 }, 2.6, 2.8, GOLD, nil, { 0, 0, 1 }, 0.8)
			block(leg, W, { 4.0, 0.8, -3.6 }, { 3.0, 1.6, 7.6 }, CREAM)
			block(leg, W, { 4.0, 1.7, -4.0 }, { 2.6, 0.3, 5.0 }, GOLD_TOP)
			Common.toes(leg, { 4.0, 0, -0.4 }, 3, 0.9, 0.9, 0.75, CREAM, GOLD_DEEP)
			Common.band(leg, { 4.0, 6.0, -7.2 }, { 4.0, 1.6, -6.0 }, 0.6, 2.6, 2.8, GLOW_GOLD, { 0, 0, 1 })
			-- The medallion: eight slices in red and white round a ruby, inside a ring of glowing gold studs.
			local m = frame({ 5.85, 9.0, -4.6 }, 0, 0.25, 0.05)
			block(leg, m, { 0, 0, 0 }, { 0.4, 5.6, 5.6 }, GOLD_DEEP)
			for k = 0, 7 do
				local angle = (k + 0.5) / 8 * math.pi * 2
				local c = { 0.25, math.cos(angle) * 1.3, math.sin(angle) * 1.3 }
				block(
					leg,
					m,
					c,
					{ 0.2, 1.0, 2.4 },
					if k % 2 == 0 then WHEEL_RED else WHEEL_WHITE,
					nil,
					0,
					math.pi / 2 - angle,
					0
				)
				local stud = { 0.3, math.cos(angle - math.pi / 8) * 2.5, math.sin(angle - math.pi / 8) * 2.5 }
				block(leg, m, stud, { 0.3, 0.6, 0.6 }, GLOW_GOLD, NEON)
			end
			Kit.egg(leg, Segmented.place(m, { 0.4, 0, 0 }), { 0.6, 1.2, 1.2 }, { m.x, m.y, m.z }, RUBY, NEON)
		end)

		-- The tail: a big white cotton puff holding a glowing golden star.
		local tail = pet:limb("Tail", { 0, 12.0, -9.6 })
		Kit.egg(tail, { 0, 12.4, -11.0 }, { 4.2, 4.0, 3.6 }, nil, COTTON)
		for k = 0, 5 do
			local angle = k / 6 * math.pi * 2
			Kit.egg(
				tail,
				{ math.cos(angle) * 1.6, 12.4 + math.sin(angle) * 1.5, -11.6 },
				{ 2.0, 2.0, 2.0 },
				nil,
				COTTON
			)
		end
		local star = { 0, 12.4, -13.0 }
		for k = 0, 4 do
			local angle = k / 5 * math.pi * 2 + math.pi / 2
			seg(
				tail,
				W,
				star,
				{ math.cos(angle) * 1.6, 12.4 + math.sin(angle) * 1.6, -13.0 },
				0.7,
				0.4,
				GLOW_GOLD,
				NEON,
				{ 0, 0, 1 },
				0.2
			)
		end
		Kit.egg(tail, star, { 1.1, 1.1, 0.7 }, nil, WHEEL_WHITE, NEON)

		pet:light(GLOW_GOLD, 3, 36)
		pet:particles("Sparkles", rgb(255, 236, 140), 18)
		pet:aura(EMERALD, GLOW_GOLD)
		pet:seat(0, 15.4, -0.8)
	end,
}

return Prizes
