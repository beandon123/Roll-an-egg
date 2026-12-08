-- Builds each zone's stretch of runway and everything around it, in the chunky studded style of the owner's
-- references (decided 23 Nov 2026). The runway winds (Shared/Runway), and everything along it follows its bends.
-- Each zone is also longer and wider than the one before, so the banks step out at every gate:
--     Ground    the level runway: studded plastic checkered in the zone's two colours, in 20-stud squares, blending
--               into the next zone's colours over its last rows
--     Banks     blocky cliffs up both sides, in sections of their own shape: here terraces climbing away in steps,
--               there one tall cliff, there a low wall in front of a high one, so the walls never look the same for
--               long. Each step is studded blocks checkered in the zone's two colours, capped with its grass (or snow,
--               sand, rock) hanging over the edge, with the zone's plants and rocks on the ledges. Gaps in the banks
--               drop away into a deep chasm, with nothing across them (decided 25 Nov 2026: the railings are gone,
--               so anyone can fall off and die)
--     Dressing  what makes each zone its own (Map/ZoneDressing): frozen ponds, grass patches, vines strung across
--               the Jungle, the Ocean's walls of water, the Volcano's glowing cracks, the Prehistoric zone's footprints
--     Backdrop  big blocky hills, mesas, mountains or volcanoes in the distance
--     Gate      an arch over the start of the zone with its name and the stamina its eggs need (shelved 2 Dec 2026:
--               built only while Zones.GATES is on; players see a pop-up instead, Ui/ZoneBanner)
--     Repeats   the last zone again past the end of the runway, which never ends (Shared/Runway)
-- Nothing here affects play: eggs and obstacles are worked out from Shared/Runway and Shared/Obstacles. Invisible
-- walls along the banks keep leaps off them; the gaps are open.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local NumberFormat = require(Shared.NumberFormat)
local Rarities = require(Shared.Config.Rarities)
local Runway = require(Shared.Runway)
local Zones = require(Shared.Config.Zones)

local Along = require(script.Parent.Along)
local Build = require(script.Parent.Build)
local ObstacleModels = require(script.Parent.ObstacleModels)
local Props = require(script.Parent.Props)
local ZoneDressing = require(script.Parent.ZoneDressing)

local block, column = Build.block, Build.column
local shade, vary, between = Build.shade, Build.vary, Build.between
local edgeFrame, segmentLength, piecesOf = Along.edgeFrame, Along.segmentLength, Along.pieces
local SEGMENT, LONG_SEGMENT = Along.SEGMENT, Along.LONG_SEGMENT

type Rgb = Build.Rgb
type Random = Build.Random

local M = Enum.Material

local TILE = 20
local SLAB = 4

-- How much further out from the centre line a zone's backdrop stands than the first zone's does.
local function spreadOf(zoneId: number): number
	return (Runway.zoneWidth(zoneId) - Runway.START_WIDTH) / 2
end

export type Prop = Props.Prop

-- A kind of flat patch lying on a zone's ground (Map/ZoneDressing): about one for every `per` square studs of
-- runway, each a few overlapping pieces from `size[1]` to `size[2]` studs across.
export type Patch = {
	name: string,
	color: Rgb,
	per: number,
	size: { number },
	material: Enum.Material?,
	transparency: number?,
	reflectance: number?,
	studs: boolean?,
}

export type Palette = {
	-- The ground's two checkered colours.
	ground: { Rgb },
	kerb: Rgb,
	-- The cliffs' two checkered colours.
	cliff: { Rgb },
	-- The grass (or snow, sand, rock) on top of each step, and how thick it is.
	top: Rgb,
	cap: number?,
	-- How tall the cliffs are, as a multiple of the Forest's.
	wallScale: number,
	-- As tall as any step may stand, if the zone needs it lower (the Ocean's, under its water).
	maxTop: number?,
	-- Bits of something else showing in the cliff faces (dirt in the snow, fossils in the Prehistoric rock).
	inlays: { colors: { Rgb }, chance: number, bones: boolean? }?,
	-- Grass hanging down the cliff faces from the steps' tops (not where nothing grows).
	hanging: boolean,
	backdrop: Rgb,
	backdropTop: Rgb?,
	props: { Prop },
	-- Flat patches on the ground.
	patches: { Patch }?,
	-- The Ocean's old boardwalk over a reef, in place of banks: shelved (decided 23 Nov 2026: the Ocean is
	-- underwater now), but no palette sets it any more.
	sea: boolean?,
	-- Under the sea: walls of water at both ends, a water surface overhead, light rippling on the seabed and bubbles
	-- rising (the client tints the light blue in here; Shared/ZoneMoods).
	underwater: boolean?,
	-- Lava falling down the Volcano's cliffs, lava rivers along its ledges, and lava glowing through cracks in its
	-- ground.
	lava: boolean?,
	-- Vines trailing down the cliff faces and strung across the runway between them (the Jungle).
	vines: boolean?,
	-- Great footprints across the ground (the Prehistoric zone).
	footprints: boolean?,
	-- How crowded the ledges are with props, as a multiple of the usual (the dense Jungle's are packed).
	density: number?,
	-- The backdrop: tall flat-topped mesas (the Desert) rather than hills; and how likely each hill is to be a
	-- smoking volcano (1 in the Volcano).
	mesas: boolean?,
	volcanoes: number?,
}

-- Every zone's look, after the owner's references (decided 23 Nov 2026): bright studded ground checkered in two
-- close colours, and cliffs of big studded blocks checkered the same way under thick studded caps.
local PALETTES: { Palette } = {
	{ -- Forest: pale stone cliffs under bright grass, like the cliffs round the hub
		ground = { { 98, 176, 70 }, { 86, 160, 60 } },
		kerb = { 150, 120, 84 },
		cliff = { { 184, 186, 180 }, { 170, 172, 166 } },
		top = { 66, 166, 52 },
		wallScale = 1,
		hanging = true,
		backdrop = { 70, 132, 70 },
		patches = {
			{ name = "Clover", color = { 76, 150, 54 }, per = 5000, size = { 6, 14 }, studs = true },
		},
		props = {
			{ kind = "Oak", weight = 5, size = 3.2 },
			{ kind = "ForestPine", weight = 3, size = 4 },
			{ kind = "Bush", weight = 4, size = 3.6 },
			{ kind = "Boulder", weight = 2, size = 4.5 },
			{ kind = "Toadstools", weight = 2, size = 3 },
			{ kind = "Flowers", weight = 4, size = 4 },
		},
	},
	{ -- Desert: sandstone cliffs under drifts of sand
		ground = { { 236, 208, 146 }, { 224, 194, 130 } },
		kerb = { 196, 136, 84 },
		cliff = { { 216, 154, 98 }, { 198, 136, 84 } },
		top = { 238, 212, 152 },
		wallScale = 1.1,
		hanging = false,
		backdrop = { 210, 140, 86 },
		mesas = true,
		patches = {
			{ name = "Drift", color = { 244, 222, 166 }, per = 6000, size = { 8, 18 }, studs = true },
		},
		props = {
			{ kind = "Cactus", weight = 5, size = 2.6 },
			{ kind = "Sandstone", weight = 3, size = 5 },
			{ kind = "Palm", weight = 2, size = 4 },
			{ kind = "Skull", weight = 1, size = 3 },
			{ kind = "Tumbleweed", weight = 2, size = 2.2 },
		},
	},
	{ -- Snow, like the owner's reference: white ground with frozen ponds, icy blue cliffs under deep snow, snowy
		-- pines and great ice crystals
		ground = { { 226, 234, 244 }, { 206, 220, 238 } },
		kerb = { 150, 192, 228 },
		cliff = { { 150, 196, 232 }, { 126, 176, 220 } },
		top = { 236, 242, 250 },
		cap = 3,
		wallScale = 1.15,
		hanging = false,
		inlays = { colors = { { 104, 76, 58 }, { 88, 64, 50 } }, chance = 0.08 },
		backdrop = { 160, 184, 214 },
		backdropTop = { 248, 250, 255 },
		patches = {
			{
				name = "Pond",
				color = { 150, 208, 240 },
				per = 4000,
				size = { 8, 20 },
				material = M.SmoothPlastic,
				reflectance = 0.25,
			},
		},
		props = {
			{ kind = "Pine", weight = 7, size = 4 },
			{ kind = "IceCrystals", weight = 4, size = 4 },
			{ kind = "Snowdrift", weight = 2, size = 6 },
			{ kind = "IceCrystal", weight = 2, size = 3 },
		},
	},
	{ -- Jungle, like the owner's reference: a sandy floor patched with grass, brown earth cliffs under thick bright
		-- grass and blocky trees, vines strung across the runway
		ground = { { 224, 194, 136 }, { 210, 180, 122 } },
		kerb = { 122, 88, 56 },
		cliff = { { 154, 104, 62 }, { 134, 88, 52 } },
		top = { 86, 178, 58 },
		cap = 3,
		wallScale = 1.25,
		hanging = true,
		inlays = { colors = { { 116, 78, 46 }, { 170, 120, 76 } }, chance = 0.08 },
		backdrop = { 52, 120, 60 },
		vines = true,
		density = 1.4,
		patches = {
			{ name = "Grass", color = { 90, 170, 58 }, per = 2500, size = { 6, 16 }, studs = true },
		},
		props = {
			{ kind = "VoxelTree", weight = 7, size = 3.6 },
			{ kind = "GiantLeaves", weight = 3, size = 3.6 },
			{ kind = "Palm", weight = 2, size = 4 },
			{ kind = "Fern", weight = 3, size = 4 },
			{ kind = "TropicalFlowers", weight = 3, size = 4 },
			{ kind = "PurpleRocks", weight = 1, size = 4 },
		},
	},
	{ -- Ocean, like the owner's reference: under the sea, a pale blue seabed with light rippling over it between
		-- blue rock cliffs, through a wall of water at each end
		ground = { { 112, 182, 210 }, { 100, 170, 200 } },
		kerb = { 70, 120, 150 },
		cliff = { { 74, 114, 152 }, { 62, 100, 138 } },
		top = { 92, 156, 168 },
		wallScale = 1.35,
		hanging = false,
		backdrop = { 60, 96, 130 },
		underwater = true,
		-- Under the water's surface (Shared/ZoneMoods.WATER_TOP, 170).
		maxTop = 160,
		density = 0.7,
		props = {
			{ kind = "Coral", weight = 5, size = 4.5 },
			{ kind = "KelpBed", weight = 4, size = 3.4 },
			{ kind = "SeaRock", weight = 3, size = 5 },
			-- Sea stones where the giant clams were (decided 25 Nov 2026: "i dont like the clams").
			{ kind = "SeaBoulders", weight = 2, size = 3.6 },
		},
	},
	{ -- Volcano, like the owner's reference: dark ground split by glowing cracks, dark cliffs with lava pouring down
		-- them, trees of glowing orange leaves and smoke rising
		ground = { { 50, 48, 56 }, { 42, 40, 48 } },
		kerb = { 96, 46, 34 },
		cliff = { { 60, 56, 66 }, { 50, 47, 56 } },
		top = { 40, 38, 44 },
		wallScale = 1.5,
		hanging = false,
		lava = true,
		backdrop = { 60, 52, 58 },
		volcanoes = 1,
		props = {
			{ kind = "FlameTree", weight = 5, size = 4.6 },
			{ kind = "DeadTree", weight = 3, size = 3.8 },
			{ kind = "Basalt", weight = 2, size = 4.5 },
			{ kind = "MagmaRock", weight = 2, size = 4 },
			{ kind = "SmokeVent", weight = 2, size = 3 },
		},
	},
	{ -- Prehistoric: everything big. Towering cliffs of warm stone with fossils in them, giant ferns and trees,
		-- great footprints across the ground
		ground = { { 116, 150, 66 }, { 102, 134, 56 } },
		kerb = { 120, 92, 62 },
		cliff = { { 180, 142, 106 }, { 160, 124, 92 } },
		top = { 74, 154, 62 },
		cap = 3,
		wallScale = 1.7,
		hanging = true,
		inlays = { colors = { { 236, 226, 202 } }, chance = 0.1, bones = true },
		backdrop = { 84, 112, 70 },
		volcanoes = 0.4,
		footprints = true,
		patches = {
			{ name = "Dirt", color = { 150, 122, 82 }, per = 7000, size = { 10, 24 }, studs = true },
		},
		props = {
			{ kind = "Araucaria", weight = 4, size = 4 },
			{ kind = "TreeFern", weight = 4, size = 3.4 },
			{ kind = "Cycad", weight = 3, size = 4.5 },
			{ kind = "GiantRock", weight = 2, size = 6 },
			{ kind = "Bones", weight = 0.5, size = 7 },
			{ kind = "Fern", weight = 3, size = 5 },
		},
	},
}

-- Studded plastic: the top face only, or every face but the bottom.
local STUDDED = { material = M.Plastic, studs = true }
local STUDDED_ALL = { material = M.Plastic, studs = true, studSides = true }

----------------------------------------------------------------------------------------------------------------
-- Ground

-- Each row of the checkerboard is one slab of the zone's first colour, reaching one tile further than the runway is
-- wide (half a tile past each edge, under the banks, so no gap shows where a bend moves the banks across a row),
-- with thin squares of its second colour laid on every other tile. Each row is centred on the runway where it is,
-- so the checks follow the bends. Where a row reaches a gap in the banks it stops at the runway's edge on that side,
-- and so does its square there: nothing juts out over the drop to stand on (decided 25 Nov 2026: no railings).
local function buildGround(folder: Instance, zoneId: number, palette: Palette, nextPalette: Palette?, random: Random)
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = folder
	local startZ = Runway.zoneStartZ(zoneId)
	local rows = Runway.zoneLength(zoneId) // TILE
	local width = Runway.zoneWidth(zoneId)
	local columns = width // TILE + 1
	local gaps = { [-1] = Along.gaps(zoneId, -1), [1] = Along.gaps(zoneId, 1) }
	-- Whether the stretch from z0 to z1 reaches a gap on one side.
	local function atGap(side: number, z0: number, z1: number): boolean
		for _, gap in gaps[side] do
			if gap[1] < z1 and gap[2] > z0 then
				return true
			end
		end
		return false
	end
	for row = 0, rows - 1 do
		-- The last few rows blend into the next zone's colours.
		local blend = if nextPalette then math.clamp((row - (rows - 5)) / 5, 0, 1) else 0
		local function tone(index: number): Rgb
			local rgb = palette.ground[index]
			if nextPalette and blend > 0 then
				rgb = Build.mix(rgb, nextPalette.ground[index], blend)
			end
			return vary(random, rgb, 0.012)
		end
		local z = startZ + TILE * (row + 0.5)
		local frame = CFrame.new(Runway.centerX(z), Runway.BASE_Y, z)
		-- How far the row reaches past the edge on each side: half a tile, or nothing at a gap.
		local past = {
			[-1] = if atGap(-1, z - TILE / 2, z + TILE / 2) then 0 else TILE / 2,
			[1] = if atGap(1, z - TILE / 2, z + TILE / 2) then 0 else TILE / 2,
		}
		block(
			ground,
			Vector3.new(width + past[-1] + past[1], SLAB, TILE),
			frame * CFrame.new((past[1] - past[-1]) / 2, -SLAB / 2, 0),
			tone(1),
			STUDDED
		).Name =
			"Row"
		for col = 0, columns - 1 do
			if (row + col) % 2 == 1 then
				local x = TILE * (col - (columns - 1) / 2)
				local size = TILE
				-- The square on the edge, at a gap, stops at the edge.
				local side = if col == 0 then -1 elseif col == columns - 1 then 1 else 0
				if side ~= 0 and past[side] == 0 then
					size = TILE / 2
					x -= side * TILE / 4
				end
				block(
					ground,
					Vector3.new(size, 0.1, TILE),
					frame * CFrame.new(x, 0.05, 0),
					tone(2),
					{ material = M.Plastic, studs = true, collide = false }
				).Name =
					"Square"
			end
		end
	end

	-- A kerb along each edge, beside the banks (none across the gaps, which drop away from the edge).
	for _, side in { -1, 1 } do
		for _, piece in piecesOf(Along.stretches(zoneId, side), LONG_SEGMENT) do
			local z, length = piece[1], piece[2]
			block(
				ground,
				Vector3.new(2.4, 1, segmentLength(z, length, 2)),
				edgeFrame(zoneId, z, side) * CFrame.new(side * 1, 0.5, 0),
				palette.kerb,
				STUDDED
			).Name = if side
					> 0
				then "KerbLeft"
				else "KerbRight"
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Banks

-- How far the grass (or snow, sand, rock) on top of each step hangs out over its face, and how far below the runway
-- each step is buried so no gap shows at its foot.
local OVERHANG = 0.8
local BURY = 6
-- How high the invisible wall along the banks reaches: well above where a leap can carry anyone.
local EDGE_WALL_HEIGHT = 70
-- Near a gate no step stands taller than this, so the gate's sign (GATE_HEIGHT, 10 studs tall) passes clear over
-- the banks: within GATE_CLEAR_START studs after the zone's start and GATE_CLEAR_END before its end (where the next
-- zone's wider gate stands).
local GATE_CLEAR_TOP = 110
local GATE_CLEAR_START = 48
local GATE_CLEAR_END = 32
-- About how tall each block of a cliff face beside the runway is.
local FACE_BLOCK = 18

-- A ledge along the bank where a prop can stand: `from` to `to` studs out from the runway's edge, at height `y`
-- (world), at `z`, on step `step` (1 is nearest the runway).
type Top = ZoneDressing.Top

-- One step of a bank: `inner` to `inner + width` studs out from the runway's edge, its top `top` studs above the
-- runway.
type Tier = ZoneDressing.Tier
-- A stretch of bank with one shape: its steps, from the runway out.
type Section = ZoneDressing.Section

-- A height rounded to whole steps of `step` studs, for a blocky look.
local function steps(height: number, step: number): number
	return math.max(step, math.floor(height / step + 0.5) * step)
end

-- The shape of one section of bank: four or five steps climbing away from the runway, big and towering like the
-- owner's references (decided 24 Nov 2026: taller, with more layers and varying heights). Nearly half are terraces of
-- tall steps; some are one great cliff with lower steps behind it; the rest a lower wall in front of a towering
-- cliff; and in a third of them one step further back leaps up higher still. `scale` makes the zone's cliffs taller
-- or lower; `maxTop`, if given, is as tall as any step may stand (the Ocean's, under its water).
local function profile(random: Random, scale: number, nearGate: boolean, maxTop: number?): { Tier }
	local count = if random() < 0.55 then 4 else 5
	local roll = random()
	local first
	local rises = {}
	if roll < 0.45 then
		first = between(random, 44, 58)
		for index = 2, count do
			rises[index] = between(random, 14, 26)
		end
	elseif roll < 0.75 then
		first = between(random, 62, 78)
		for index = 2, count do
			rises[index] = between(random, 8, 18)
		end
	else
		first = between(random, 34, 44)
		rises[2] = between(random, 34, 50)
		for index = 3, count do
			rises[index] = between(random, 12, 24)
		end
	end
	if random() < 0.35 then
		local index = 2 + math.floor(random() * (count - 1))
		rises[index] += between(random, 12, 24)
	end
	local tops = { steps(first * scale, 2) }
	for index = 2, count do
		tops[index] = tops[index - 1] + steps(rises[index] * scale, 2)
	end
	-- Near a gate (or under the Ocean's water) the back step comes down, and every step in front of it stands lower
	-- still.
	local cap = if nearGate then GATE_CLEAR_TOP else (maxTop or math.huge)
	tops[count] = math.min(tops[count], cap)
	for index = count - 1, 1, -1 do
		tops[index] = math.min(tops[index], tops[index + 1] - 6)
	end
	local tiers: { Tier } = {}
	local inner = 2
	for index = 1, count do
		local width = if index == 1
			then steps(between(random, 10, 22), 2)
			elseif index == count then steps(between(random, 30, 46), 2)
			else steps(between(random, 10, 20), 2)
		table.insert(tiers, { inner = inner, width = width, top = tops[index] })
		inner += width
	end
	return tiers
end

-- How much one block of a step stands above or below the rest of its step, now and then, for a broken, blocky
-- skyline: the front step's blocks only ever rise.
local BUMPS = { -4, 0, 0, 0, 4 }
local FRONT_BUMPS = { 0, 0, 0, 0, 0, 0, 4, 4, 8 }

-- Cuts one side's banks (between its gaps) into sections of 48 to 112 studs, each with a shape of its own.
local function sectionsOf(zoneId: number, side: number, palette: Palette, random: Random): { Section }
	local startZ = Runway.zoneStartZ(zoneId)
	local endZ = startZ + Runway.zoneLength(zoneId)
	local list: { Section } = {}
	for _, stretch in Along.stretches(zoneId, side) do
		local z = stretch[1]
		while z < stretch[2] - 0.01 do
			local to = math.min(z + steps(between(random, 48, 112), SEGMENT), stretch[2])
			if stretch[2] - to < SEGMENT * 2 then
				to = stretch[2]
			end
			local nearGate = z < startZ + GATE_CLEAR_START or to > endZ - GATE_CLEAR_END
			table.insert(list, {
				from = z,
				to = to,
				tiers = profile(random, palette.wallScale, nearGate, palette.maxTop),
				river = random() < 0.45,
			})
			z = to
		end
	end
	return list
end

-- A block of cliff from `inner` to `inner + width` studs out from the edge, from `bottom` to `top` studs above the
-- runway.
local function cliffBlock(
	folder: Instance,
	frame: CFrame,
	side: number,
	length: number,
	inner: number,
	width: number,
	bottom: number,
	top: number,
	rgb: Rgb
): BasePart
	local part = block(
		folder,
		Vector3.new(width, top - bottom, length),
		frame * CFrame.new(side * (inner + width / 2), (top + bottom) / 2, 0),
		rgb,
		STUDDED_ALL
	)
	part.Name = "Cliff"
	return part
end

-- The grass (or snow, sand, rock) on top of a step, hanging a little over its face towards the runway.
local function capBlock(
	folder: Instance,
	frame: CFrame,
	side: number,
	length: number,
	inner: number,
	width: number,
	top: number,
	palette: Palette,
	random: Random
): BasePart
	local thickness = palette.cap or 2
	local part = block(
		folder,
		Vector3.new(width + OVERHANG, thickness, length + 0.2),
		frame * CFrame.new(side * (inner + width / 2) - side * OVERHANG / 2, top - thickness / 2, 0),
		vary(random, palette.top, 0.025),
		STUDDED
	)
	part.Name = "Cap"
	return part
end

-- Something showing in a cliff face: a lump of earth or rock, or a fossil bone.
local function inlay(
	folder: Instance,
	frame: CFrame,
	side: number,
	length: number,
	top: number,
	palette: Palette,
	random: Random
)
	local spec = palette.inlays
	if spec == nil or random() > spec.chance then
		return
	end
	local color = Build.pick(random, spec.colors)
	local along = (random() - 0.5) * (length - 6)
	local y = between(random, 3, math.max(4, top - 6))
	local face = frame * CFrame.new(side * 1.85, y, along)
	if spec.bones then
		-- A long bone with a knob at each end, lying in the rock.
		local long = between(random, 8, 14)
		local turn = CFrame.Angles((random() - 0.5) * 1.2, 0, 0)
		block(folder, Vector3.new(0.6, 1.6, long), face * turn, color, { collide = false })
		for _, endAt in { -1, 1 } do
			block(
				folder,
				Vector3.new(0.7, 2.8, 2.4),
				face * turn * CFrame.new(0, 0, endAt * long / 2),
				shade(color, -0.04),
				{ collide = false }
			)
		end
	else
		block(
			folder,
			Vector3.new(0.6, between(random, 3, 6), between(random, 4, 9)),
			face,
			color,
			{ material = M.Plastic, studSides = true, collide = false }
		)
	end
end

-- Lava pouring down a cliff face from its top to the runway's kerb, stepping out a little as it falls, glowing.
local function lavaFall(folder: Instance, frame: CFrame, side: number, inner: number, top: number, random: Random)
	local along = (random() - 0.5) * 6
	local width = between(random, 3, 5)
	local y = top
	local out = inner - 0.3
	while y > 0.5 do
		local drop = math.min(y, between(random, 7, 13))
		block(
			folder,
			Vector3.new(0.6, drop + 0.2, width),
			frame * CFrame.new(side * out, y - drop / 2, along),
			if random() < 0.5 then { 255, 132, 32 } else { 255, 170, 52 },
			{ material = M.Neon, collide = false }
		).Name =
			"LavaFall"
		y -= drop
		along += (random() - 0.5) * 2
		out -= 0.15
	end
	-- A glowing pool where it lands, on the kerb.
	block(
		folder,
		Vector3.new(2.6, 0.3, width + 2),
		frame * CFrame.new(side * 1, 1.05, along),
		{ 255, 150, 40 },
		{ material = M.Neon, collide = false }
	)
end

-- Grass hanging down a step's face from its top, `drop` studs at most.
local function hangingTuft(
	folder: Instance,
	frame: CFrame,
	side: number,
	inner: number,
	top: number,
	drop: number,
	length: number,
	palette: Palette,
	random: Random
)
	local thickness = palette.cap or 2
	local fall = math.min(between(random, 3, 10), drop)
	if fall <= 1 then
		return
	end
	local width = between(random, 3, math.min(7, length - 1))
	block(
		folder,
		Vector3.new(0.6, fall, width),
		frame
			* CFrame.new(
				side * (inner - OVERHANG + 0.2),
				top - thickness - fall / 2 + 0.2,
				(random() - 0.5) * (length - width)
			),
		shade(palette.top, -0.1),
		{ material = M.Plastic, collide = false }
	).Name =
		"Hanging"
end

-- Long vines trailing down a step's face from its top, a leaf every couple of studs.
local function faceVine(
	folder: Instance,
	frame: CFrame,
	side: number,
	inner: number,
	top: number,
	drop: number,
	length: number,
	palette: Palette,
	random: Random
)
	local fall = between(random, 0.35, 0.85) * (drop - 2)
	if fall < 2 then
		return
	end
	local along = (random() - 0.5) * (length - 1)
	local start = frame * CFrame.new(side * (inner - OVERHANG + 0.1), top - (palette.cap or 2), along)
	block(
		folder,
		Vector3.new(0.9, fall, 0.9),
		start * CFrame.new(0, -fall / 2, 0),
		vary(random, { 46, 112, 48 }, 0.08),
		{ collide = false }
	).Name =
		"Vine"
	local y = -1.5
	while y > -fall + 0.5 do
		block(
			folder,
			Vector3.new(0.6, 1.8, 1.6),
			start * CFrame.new(-side * 0.2, y, 0) * CFrame.Angles(0.4, 0, 0),
			vary(random, { 58, 146, 58 }, 0.1),
			{ collide = false }
		)
		y -= between(random, 2, 3.2)
	end
end

-- The banks up one side of the runway (side = -1 or 1), section by section: four or five steps of studded blocks
-- checkered in the zone's two colours (the face beside the runway built of big blocks stacked one above another, so it
-- is checkered up and along), each capped with the zone's grass (or snow, sand, rock), each block now and then a step
-- higher or lower than its neighbours. Returns the steps' tops, for the props.
local function buildBanks(
	folder: Instance,
	zoneId: number,
	palette: Palette,
	side: number,
	sections: { Section },
	random: Random
): { Top }
	local tops: { Top } = {}
	local blockIndex = 0
	local backColumn = 0
	local thickness = palette.cap or 2
	for _, section in sections do
		local tiers = section.tiers
		local count = #tiers
		-- The back step, out of reach, in long segments.
		for _, piece in piecesOf({ { section.from, section.to } }, LONG_SEGMENT) do
			backColumn += 1
			local z, length = piece[1], piece[2]
			local spec = tiers[count]
			local top = math.max(spec.top + Build.pick(random, BUMPS), tiers[count - 1].top + 8)
			local segment = segmentLength(z, length, spec.inner + spec.width)
			local frame = edgeFrame(zoneId, z, side)
			cliffBlock(
				folder,
				frame,
				side,
				segment,
				spec.inner,
				spec.width,
				-BURY,
				top - thickness,
				vary(random, palette.cliff[(backColumn + count) % 2 + 1], 0.02)
			)
			capBlock(folder, frame, side, segment, spec.inner, spec.width, top, palette, random)
			table.insert(
				tops,
				{ from = spec.inner, to = spec.inner + spec.width, y = Runway.BASE_Y + top, z = z, step = 3 }
			)
		end
		-- The steps in front of it, in short segments.
		for _, piece in piecesOf({ { section.from, section.to } }, SEGMENT) do
			blockIndex += 1
			local z, length = piece[1], piece[2]
			local frame = edgeFrame(zoneId, z, side)
			local front = tiers[1].top + Build.pick(random, FRONT_BUMPS)
			local riverWidth = if palette.lava and section.river then math.min(5, tiers[1].width - 4) else 0

			-- The front step: big blocks stacked one above another, about FACE_BLOCK studs tall each, checkered up
			-- and along like the references' cliffs.
			local spec = tiers[1]
			local segment = segmentLength(z, length, spec.inner + spec.width)
			local rows = math.max(2, math.round((front - thickness) / FACE_BLOCK))
			local bottom = -BURY
			for row = 1, rows do
				local rowTop = if row == rows then front - thickness else steps((front - thickness) * row / rows, 2)
				cliffBlock(
					folder,
					frame,
					side,
					segment,
					spec.inner,
					spec.width,
					bottom,
					rowTop,
					palette.cliff[(blockIndex + row) % 2 + 1]
				)
				bottom = rowTop
			end
			capBlock(folder, frame, side, segment, spec.inner, spec.width, front, palette, random)
			inlay(folder, frame, side, length, front - thickness, palette, random)
			table.insert(tops, {
				from = spec.inner,
				to = spec.inner + (if riverWidth > 0 then spec.width * 0.6 - riverWidth / 2 - 1 else spec.width),
				y = Runway.BASE_Y + front,
				z = z,
				step = 1,
			})

			-- What hangs down the front face, or pours down it.
			if palette.hanging and random() < 0.22 then
				hangingTuft(folder, frame, side, spec.inner, front, front - 3, length, palette, random)
			end
			if palette.vines and random() < 0.4 then
				faceVine(folder, frame, side, spec.inner, front, front, length, palette, random)
			end
			if palette.lava then
				if random() < 0.1 then
					lavaFall(folder, frame, side, spec.inner, front - thickness, random)
				end
				if riverWidth > 0 then
					-- A lava river along the top of the front step, set into the rock.
					block(
						folder,
						Vector3.new(riverWidth, 0.4, segment),
						frame * CFrame.new(side * (spec.inner + spec.width * 0.6), front + 0.1, 0),
						{ 255, 112, 28 },
						{ material = M.Neon, collide = false }
					).Name =
						"LavaRiver"
				end
			end

			-- The steps between it and the back step, each set back behind the one before, a little higher or lower
			-- block by block (but always above the one in front).
			local below = front
			for index = 2, count - 1 do
				local layer = tiers[index]
				local top = math.max(layer.top + Build.pick(random, BUMPS), below + 4)
				local segmentHere = segmentLength(z, length, layer.inner + layer.width)
				cliffBlock(
					folder,
					frame,
					side,
					segmentHere,
					layer.inner,
					layer.width,
					-BURY,
					top - thickness,
					-- The other colour from the block in front of it, below where it shows above it.
					palette.cliff[(blockIndex + rows + index - 1) % 2 + 1]
				)
				capBlock(folder, frame, side, segmentHere, layer.inner, layer.width, top, palette, random)
				if palette.hanging and random() < 0.16 then
					hangingTuft(folder, frame, side, layer.inner, top, top - below - 3, length, palette, random)
				end
				if palette.vines and random() < 0.25 then
					faceVine(folder, frame, side, layer.inner, top, top - below, length, palette, random)
				end
				table.insert(tops, {
					from = layer.inner,
					to = layer.inner + layer.width,
					y = Runway.BASE_Y + top,
					z = z,
					step = 2,
				})
				below = top
			end
		end
	end
	return tops
end

-- An invisible wall along the edge of the runway beside the banks ("EdgeWall", far above where a leap can carry
-- anyone), so no leap lands on them. The gaps are open (decided 25 Nov 2026: the railings and the invisible walls
-- across them are gone, so anyone can fall off).
local function buildEdgeWalls(folder: Instance, zoneId: number, side: number)
	for _, piece in piecesOf(Along.stretches(zoneId, side), LONG_SEGMENT) do
		local z, length = piece[1], piece[2]
		block(
			folder,
			Vector3.new(1, EDGE_WALL_HEIGHT, segmentLength(z, length, 2)),
			edgeFrame(zoneId, z, side) * CFrame.new(side * 1.2, EDGE_WALL_HEIGHT / 2, 0),
			{ 255, 255, 255 },
			{ transparency = 1 }
		).Name =
			"EdgeWall"
	end
end

-- What lies beyond a gap (decided 25 Nov 2026: no railing; anyone who goes over falls to their death): a sheer cliff
-- straight down from the runway's edge into a deep chasm, its floor stepping down away from the runway, far deeper
-- than anyone can fall and live (Tuning.FALL_KILL_DEPTH below the runway), and a rock wall closing it off under the
-- banks at each end. Returns the chasm's floors, for the props.
local CHASM = {
	{ inner = 0, width = 40, top = -84 },
	{ inner = 40, width = 50, top = -100 },
	{ inner = 90, width = 70, top = -116 },
}
local CHASM_BOTTOM = -150
-- How far under the runway the cliff below its edge reaches in.
local CHASM_LIP = 8
local function buildChasm(
	folder: Instance,
	zoneId: number,
	palette: Palette,
	side: number,
	from: number,
	to: number,
	random: Random
): { Top }
	local tops: { Top } = {}
	local thickness = palette.cap or 2
	for _, piece in piecesOf({ { from, to } }, LONG_SEGMENT) do
		local z, length = piece[1], piece[2]
		local frame = edgeFrame(zoneId, z, side)
		-- The cliff under the runway's edge, straight down to the floor of the chasm.
		cliffBlock(
			folder,
			frame,
			side,
			segmentLength(z, length, 0),
			-CHASM_LIP,
			CHASM_LIP,
			CHASM_BOTTOM,
			-SLAB,
			shade(palette.cliff[1], -0.12)
		).Name =
			"ChasmFace"
		for step, spec in CHASM do
			local segment = segmentLength(z, length, spec.inner + spec.width)
			cliffBlock(
				folder,
				frame,
				side,
				segment,
				spec.inner,
				spec.width,
				CHASM_BOTTOM,
				spec.top - thickness,
				shade(palette.cliff[step % 2 + 1], -0.1 - 0.05 * step)
			)
			capBlock(folder, frame, side, segment, spec.inner, spec.width, spec.top, palette, random).Name =
				"ChasmFloor"
			table.insert(tops, {
				from = spec.inner,
				to = spec.inner + spec.width,
				y = Runway.BASE_Y + spec.top,
				z = z,
				step = step,
			})
		end
	end
	-- A rock wall across each end, under the bank beside the gap.
	local reach = CHASM[#CHASM].inner + CHASM[#CHASM].width
	for _, ends in { { from, -1 }, { to, 1 } } do
		cliffBlock(
			folder,
			edgeFrame(zoneId, ends[1], side) * CFrame.new(0, 0, ends[2] * 6),
			side,
			12,
			-CHASM_LIP,
			reach + CHASM_LIP,
			CHASM_BOTTOM,
			-BURY,
			shade(palette.cliff[2], -0.15)
		).Name =
			"ChasmEnd"
	end
	return tops
end

-- Shelved (decided 23 Nov 2026: the Ocean is underwater now, like the owner's reference): the Ocean's old
-- boardwalk's edges, for a palette with `sea`. Posts and ropes (open at the gaps), and an invisible wall the whole way
-- so nobody walks off into the sea, over a reef that follows the boardwalk's bends.
local RAILING_HEIGHT = 7
local ROPE_HEIGHTS = { 2.4, 4.2, 6 }
local SEA_WALL_HEIGHT = 40
local function buildSea(folder: Instance, zoneId: number, palette: Palette, side: number, random: Random): { Top }
	local startZ = Runway.zoneStartZ(zoneId)
	local length = Runway.zoneLength(zoneId)
	local seabedY = Runway.BASE_Y - 7
	local waterY = Runway.BASE_Y - 1.5
	local outer = 200
	-- The seabed and the water over it, in strips that follow the bends.
	for _, piece in piecesOf({ { startZ, startZ + length } }, TILE * 2) do
		local z, span = piece[1], piece[2]
		local frame = edgeFrame(zoneId, z, side)
		local segment = segmentLength(z, span, outer)
		block(
			folder,
			Vector3.new(outer, 4, segment),
			frame * CFrame.new(side * outer / 2, seabedY - 2 - Runway.BASE_Y, 0),
			palette.cliff[1],
			{ material = M.Sand }
		)
		block(
			folder,
			Vector3.new(outer, 1, segment),
			frame * CFrame.new(side * outer / 2, waterY - 0.5 - Runway.BASE_Y, 0),
			{ 56, 168, 214 },
			{ material = M.Glass, transparency = 0.45, collide = false }
		)
	end
	-- Piles under the boardwalk, and the invisible wall, all the way down.
	for _, piece in piecesOf({ { startZ, startZ + length } }, SEGMENT) do
		local z, span = piece[1], piece[2]
		local frame = edgeFrame(zoneId, z, side)
		block(
			folder,
			Vector3.new(1, SEA_WALL_HEIGHT, segmentLength(z, span, 1)),
			frame * CFrame.new(side * 1.5, SEA_WALL_HEIGHT / 2 - 2, 0),
			{ 255, 255, 255 },
			{ transparency = 1 }
		).Name =
			"SeaWall"
		column(folder, 1.6, 9, frame * CFrame.new(0, seabedY - Runway.BASE_Y, 0), shade(palette.kerb, -0.15), {
			material = M.Wood,
			collide = false,
		})
	end
	-- Posts with ropes between them, open where the bank has a gap.
	for _, piece in piecesOf(Along.stretches(zoneId, side), SEGMENT) do
		local z, span = piece[1], piece[2]
		local frame = edgeFrame(zoneId, z, side)
		for _, height in ROPE_HEIGHTS do
			block(
				folder,
				Vector3.new(0.3, 0.3, segmentLength(z, span, 1)),
				frame * CFrame.new(side * 1, height, 0),
				{ 214, 190, 140 },
				{ material = M.Fabric, collide = false }
			)
		end
		block(
			folder,
			Vector3.new(1.2, RAILING_HEIGHT, 1.2),
			frame * CFrame.new(side * 1, RAILING_HEIGHT / 2, -span / 2 + 0.6),
			palette.kerb,
			{ material = M.Wood }
		)
	end
	-- A lighthouse on a rock off one side.
	if side > 0 then
		local z = startZ + length / 2 + 90
		Props.build(
			folder,
			"Lighthouse",
			edgeFrame(zoneId, z, side) * CFrame.new(side * 90, seabedY - Runway.BASE_Y, 0),
			5,
			random
		)
	end
	-- The seabed further out, where the scenery stands: twice over, for a busier reef.
	local tops: { Top } = {}
	for col = 0, length // TILE - 1 do
		for _ = 1, 2 do
			table.insert(tops, {
				from = 10,
				to = 130,
				y = seabedY,
				z = startZ + TILE * (col + 0.5) + (random() - 0.5) * 12,
				step = 1,
			})
		end
	end
	return tops
end

-- How much bigger the props on the banks are than their palettes say, to suit the towering cliffs (decided 24 Nov
-- 2026: the zones should look "big", like the references).
local PROP_SCALE = 1.6

local function dressBanks(
	folder: Instance,
	zoneId: number,
	palette: Palette,
	tops: { Top },
	side: number,
	random: Random
)
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = folder
	-- How likely each step is to get a prop.
	local chance = { 0.4, 0.32, 0.22 }
	local density = palette.density or 1
	for _, top in tops do
		if random() < math.min(0.95, chance[top.step] * density) then
			local prop = Props.pick(random, palette.props)
			local size = (prop.size or 3) * PROP_SCALE * math.sqrt(palette.wallScale) * between(random, 0.8, 1.3)
			local margin = math.min(size + 1, (top.to - top.from) / 2)
			local out = between(random, top.from + margin, top.to - margin)
			local z = top.z + (random() - 0.5) * 6
			local turn = CFrame.Angles(0, (random() - 0.5) * 0.8, 0)
			local base = edgeFrame(zoneId, z, side) * CFrame.new(side * out, top.y - Runway.BASE_Y, 0) * turn
			Props.build(props, prop.kind, base, size, random)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Backdrop

local function buildBackdrop(folder: Instance, zoneId: number, palette: Palette, random: Random)
	local backdrop = Instance.new("Folder")
	backdrop.Name = "Backdrop"
	backdrop.Parent = folder
	local startZ = Runway.zoneStartZ(zoneId)
	for _, side in { -1, 1 } do
		local z = startZ + random() * 60
		while z < startZ + Runway.zoneLength(zoneId) do
			local width = between(random, 70, 140)
			local x = Runway.centerX(z) + side * (between(random, 230, 350) + spreadOf(zoneId))
			local y = Runway.BASE_Y - 10
			local layers = if palette.mesas then 2 else 4
			local size = width
			local chance = palette.volcanoes or 0
			local volcano = chance >= 1 or (chance > 0 and random() < chance)
			for layer = 1, layers do
				local height = if palette.mesas then between(random, 40, 70) else between(random, 18, 34)
				local color = shade(palette.backdrop, (layer - 1) * 0.05)
				if palette.backdropTop and layer == layers then
					color = palette.backdropTop
				end
				block(
					backdrop,
					Vector3.new(size, height, size * between(random, 0.7, 1)),
					CFrame.new(x, y + height / 2, z) * CFrame.Angles(0, (random() - 0.5) * 0.3, 0),
					color,
					STUDDED
				)
				y += height
				size *= if palette.mesas then 0.85 else 0.66
			end
			if volcano then
				-- A glowing crater and a plume of smoke.
				local crater = block(
					backdrop,
					Vector3.new(size * 0.8, 1, size * 0.8),
					CFrame.new(x, y + 0.5, z),
					{ 255, 110, 30 },
					{ material = M.Neon }
				)
				ObstacleModels.emitter(crater, "Smoke", { 80, 74, 74 }, {
					size = 12,
					rate = 3,
					speed = 8,
					life = 8,
					lift = 2,
					spread = 15,
				})
			end
			z += width * between(random, 0.8, 1.3)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Gate

local function addSignText(part: BasePart, face: Enum.NormalId, title: string, subtitle: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = part

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.fromScale(1, 0.62)
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.Text = title
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.TextStrokeTransparency = 0.4
	titleLabel.TextScaled = true
	titleLabel.Parent = gui

	local subtitleLabel = Instance.new("TextLabel")
	subtitleLabel.BackgroundTransparency = 1
	subtitleLabel.Position = UDim2.fromScale(0, 0.62)
	subtitleLabel.Size = UDim2.fromScale(1, 0.34)
	subtitleLabel.Font = Enum.Font.GothamBold
	subtitleLabel.Text = subtitle
	subtitleLabel.TextColor3 = Color3.new(1, 1, 1)
	subtitleLabel.TextScaled = true
	subtitleLabel.Parent = gui
end

-- The lowest and highest stamina requirement of a zone's eggs.
local function staminaRange(zone): (number, number)
	local low, high = math.huge, 0
	for rarity in Rarities.Info do
		local requirement = zone.stamina[rarity]
		if requirement then
			low = math.min(low, requirement)
			high = math.max(high, requirement)
		end
	end
	return low, high
end

-- High enough that the arch stands well clear of the banks either side of it (near a gate no step stands taller than
-- GATE_CLEAR_TOP).
local GATE_HEIGHT = 120

local function buildGate(folder: Instance, zoneId: number)
	local zone = Zones.List[zoneId]
	local accent = zone.accent
	local startZ = Runway.zoneStartZ(zoneId)
	local width = Runway.zoneWidth(zoneId)
	local edge = width / 2 + 1
	for _, side in { -1, 1 } do
		local post = block(
			folder,
			Vector3.new(6, GATE_HEIGHT + 6, 6),
			CFrame.new(side * (edge + 3), Runway.BASE_Y + (GATE_HEIGHT + 6) / 2 - 2, startZ),
			accent,
			{ material = M.Wood }
		)
		post.Name = "SignPost"
		block(
			folder,
			Vector3.new(7.5, 2, 7.5),
			CFrame.new(side * (edge + 3), Runway.BASE_Y + GATE_HEIGHT + 5, startZ),
			shade(accent, 0.2),
			{ material = M.Wood }
		)
	end
	local sign = block(
		folder,
		Vector3.new(width + 12, 10, 2),
		CFrame.new(0, Runway.BASE_Y + GATE_HEIGHT, startZ),
		accent,
		{ material = M.WoodPlanks }
	)
	sign.Name = "Sign"
	block(
		folder,
		Vector3.new(width + 16, 1.2, 2.6),
		CFrame.new(0, Runway.BASE_Y + GATE_HEIGHT + 5.6, startZ),
		shade(accent, 0.25),
		{ material = M.Wood }
	)
	local low, high = staminaRange(zone)
	local subtitle = if high > 0
		then `Eggs need {NumberFormat.abbreviate(low)} - {NumberFormat.abbreviate(high)} stamina`
		else "Eggs coming soon"
	-- Front faces players coming from the hub; Back faces players walking home.
	addSignText(sign, Enum.NormalId.Front, string.upper(zone.name), subtitle)
	addSignText(sign, Enum.NormalId.Back, string.upper(zone.name), subtitle)
end

----------------------------------------------------------------------------------------------------------------

local Scenery = {}

Scenery.PALETTES = PALETTES

-- Builds one scenery prop (a tree, bush, rock, flowers...) standing at `base`, about `size` studs across. Any kind
-- from the zones' palettes, or any runway obstacle.
Scenery.buildProp = Props.build

function Scenery.buildZone(map: Instance, zoneId: number)
	local zone = Zones.List[zoneId]
	local palette = PALETTES[zoneId]
	local folder = Instance.new("Folder")
	folder.Name = zone.key
	folder.Parent = map
	local random = Build.random(4241 * zoneId + 17)

	buildGround(folder, zoneId, palette, PALETTES[zoneId + 1], random)
	-- (Shelved 2 Dec 2026 for the on-screen pop-up, Ui/ZoneBanner: built only while Zones.GATES is on.)
	if Zones.GATES then
		buildGate(folder, zoneId)
	end

	local banks = Instance.new("Folder")
	banks.Name = "Banks"
	banks.Parent = folder
	local sections: { [number]: { Section } } = {}
	for _, side in { -1, 1 } do
		local tops
		if palette.sea then
			tops = buildSea(banks, zoneId, palette, side, random)
		else
			sections[side] = sectionsOf(zoneId, side, palette, random)
			tops = buildBanks(banks, zoneId, palette, side, sections[side], random)
			buildEdgeWalls(banks, zoneId, side)
			for _, gap in Along.gaps(zoneId, side) do
				for _, top in buildChasm(banks, zoneId, palette, side, gap[1], gap[2], random) do
					table.insert(tops, top)
				end
			end
		end
		dressBanks(banks, zoneId, palette, tops, side, random)
	end
	ZoneDressing.dress(folder, zoneId, palette, sections, random)
	buildBackdrop(folder, zoneId, palette, random)
	return folder
end

-- The runway has no end: past it, the last zone again, Runway.REPEATS times (see Shared/Runway). Every scenery part is
-- anchored, so each copy is the last zone's finished folder moved one loop further on. The copies' obstacles are
-- built with the rest (Shared/Obstacles lays them out).
function Scenery.buildRepeats(map: Instance, lastZone: Instance)
	for copy = 1, Runway.REPEATS do
		local folder = lastZone:Clone()
		folder.Name = lastZone.Name .. "Repeat" .. copy
		local shift = Vector3.new(0, 0, copy * Runway.LOOP_LENGTH)
		for _, descendant in folder:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.CFrame += shift
			end
		end
		folder.Parent = map
	end
end

-- Builds one obstacle from Shared/Obstacles into `parent`, tagged with its id for the client.
function Scenery.buildObstacle(parent: Instance, obstacle): Model
	local model = Build.model(parent, obstacle.kind .. obstacle.id)
	model:SetAttribute("ObstacleId", obstacle.id)
	model:SetAttribute("Kind", obstacle.kind)
	model:SetAttribute("Timed", obstacle.timing ~= nil)
	-- Where it is across the runway, wherever the runway's bends have taken it, turned to face along the runway.
	ObstacleModels.build(
		model,
		obstacle.kind,
		CFrame.new(Runway.worldX(obstacle.x, obstacle.z), Runway.BASE_Y, obstacle.z)
			* CFrame.Angles(0, Runway.heading(obstacle.z), 0),
		obstacle.hx,
		obstacle.hz,
		obstacle.seed
	)
	return model
end

return Scenery
