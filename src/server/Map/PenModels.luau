-- Builds a plot's pen at a level (Map/PlotModels.sizePen calls it): its sandy floor, its fence and everything that
-- dresses it up, and restyles the gate posts and the name board over the gate to match. Every level is its own kind
-- of pen, each grander and more detailed than the last (decided 23 Nov 2026; Config/PenLooks names them):
--     1 Starter Pen        a plain wooden fence, like the owner's reference
--     2 Farm Pen           a ranch fence of boards on capped posts, hay bales, water troughs, cart wheels
--     3 Picket Pen         a white picket fence round a border of grass and flowers
--     4 Garden Pen         the picket fence inside a hedge, lamp posts, flower boxes, a stepping-stone path
--     5 Stone Paddock      a low stone wall with mossy stones, lantern pillars, a rail and a cobbled edge
--     6 Castle Yard        battlements, banners and torches, a tower with a blue roof and a flag at each corner
--     7 Royal Garden       a marble balustrade, gold-capped pillars with red banners, golden urns, a red carpet
--     8 Crystal Sanctuary  marble walls grown over with crystals, glowing clusters on the pillars and at the corners
--     9 Golden Palace      golden railings, gem-topped pillars, palace towers, a crowned golden arch, a rainbow trim
-- Everything stands on or just outside the fence line, or lies flat on the floor, so nothing gets in the way of the
-- eggs (which keep Plots.EGG_MARGIN studs from the fence) or the gate. Each look keeps to a part budget (tests).
--
-- A pen is built in its plot's own terms: (inward, along) as in Shared/Plots, and heights above the pen's floor.
-- Plots on the left of the plaza are mirror images of the others in those terms, so every piece is built facing a
-- direction worked out on the spot, never by turning one plot's frame, and everything is symmetrical.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PenLooks = require(Shared.Config.PenLooks)
local Plots = require(Shared.Plots)
local Runway = require(Shared.Runway)

local Build = require(script.Parent.Build)

type Rgb = Build.Rgb
type PartOptions = Build.PartOptions

local M = Enum.Material
local V = Vector3.new
local CF = CFrame.new

local PenModels = {}

local HALF = Plots.DEPTH / 2
local GATE = Plots.GATE_HALF_WIDTH
-- The top of the plot's land, and of the pen's floor laid on it. Heights below are above the floor's top.
local LAND_TOP = Runway.BASE_Y + 0.4
PenModels.FLOOR_TOP = LAND_TOP + 0.1
-- The plaza and the gaps between plots are the hub's ground, this far below the floor: uprights on the fence line
-- reach down to it, so nothing floats over the plaza.
local GROUND = Runway.BASE_Y - PenModels.FLOOR_TOP
-- The gate posts and the name board over the gate (Map/PlotModels builds them; the looks dress them up).
PenModels.GATE_POST_ALONG = GATE + 0.8
PenModels.GATE_POST_TOP = 13.9
local SIGN_HALF = GATE + 3

-- Colours.
local SAND = { 206, 174, 114 }
local WOOD = { 150, 104, 62 }
local WOOD_DARK = { 112, 76, 46 }
local WOOD_LIGHT = { 178, 130, 82 }
local WHITE = { 246, 246, 242 }
local HAY = { 236, 200, 92 }
local HAY_BAND = { 190, 150, 64 }
local WATER = { 84, 178, 236 }
local STEM = { 60, 140, 52 }
local HEDGE = { 46, 132, 48 }
local STEPPING = { 178, 178, 172 }
local IRON = { 52, 56, 62 }
local LAMP = { 255, 214, 120 }
local STONE = { 164, 166, 160 }
local STONE_LIGHT = { 198, 200, 194 }
local COBBLE = { 150, 150, 146 }
local MOSS = { 70, 150, 54 }
local CASTLE = { 190, 188, 180 }
local CASTLE_ALT = { 172, 170, 162 }
local FLAGSTONE = { 184, 180, 168 }
local ROOF_BLUE = { 54, 96, 206 }
local BANNER_RED = { 206, 44, 52 }
local FLAME = { 255, 150, 40 }
local MARBLE = { 242, 240, 234 }
local GOLD = { 240, 176, 32 }
local CARPET = { 186, 30, 44 }
local LAVENDER = { 234, 228, 248 }
local LILAC = { 196, 176, 240 }
local GLOW_CYAN = { 40, 200, 255 }
local PALACE_ROOF = { 124, 66, 206 }
local WINDOW = { 60, 90, 190 }
local FLOWERS: { Rgb } = {
	{ 250, 220, 60 },
	{ 250, 110, 150 },
	{ 250, 250, 250 },
	{ 170, 120, 250 },
	{ 255, 140, 60 },
}
-- Strong colours, so they still glow cyan, pink and purple (not white) through the bloom.
local CRYSTALS: { Rgb } = { { 50, 196, 255 }, { 255, 80, 196 }, { 146, 90, 255 } }
local RAINBOW: { Rgb } = {
	{ 255, 72, 72 },
	{ 255, 160, 50 },
	{ 255, 230, 60 },
	{ 80, 220, 90 },
	{ 70, 160, 255 },
	{ 170, 90, 255 },
}

local WOODEN: PartOptions = { material = M.Wood }
local GILT: PartOptions = { reflectance = 0.12 }
local GILT_FLAT: PartOptions = { reflectance = 0.12, collide = false }
local GLOW: PartOptions = { material = M.Neon, collide = false }
local FLAT: PartOptions = { collide = false }
local GLASS: PartOptions = { material = M.Glass, transparency = 0.1, reflectance = 0.15 }

-- One side of the fence, from one corner to the other in (inward, along), with the way out of the pen there. The
-- two runs either side of the gate are marked at their gate end ("from" or "to"), where the gate posts stand.
type Side = { from: { number }, to: { number }, out: { number }, gate: string? }

type Pen = {
	folder: Instance,
	index: number,
	width: number,
	sides: { Side },
	random: Build.Random,
}

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

----------------------------------------------------------------------------------------------------------------
-- Where things go

-- A point on the plot in the world, `height` above the pen's floor.
local function spot(pen: Pen, inward: number, along: number, height: number): Vector3
	local x, z = Plots.point(pen.index, inward, along)
	return V(x, PenModels.FLOOR_TOP + height, z)
end

-- A direction on the plot, (inward, along), in the world.
local function direction(pen: Pen, inward: number, along: number): Vector3
	local frame = Plots.frame(pen.index)
	return V(frame.inX * inward + frame.alongX * along, 0, frame.inZ * inward + frame.alongZ * along)
end

-- A frame standing at (inward, along), `height` above the floor, its front (-Z) facing the plot direction
-- (outInward, outAlong); X runs sideways, Y is up.
local function facing(pen: Pen, inward: number, along: number, height: number, outInward: number, outAlong: number)
	local at = spot(pen, inward, along, height)
	return CFrame.lookAt(at, at + direction(pen, outInward, outAlong))
end

-- A frame at (inward, along) whose X axis runs inward and Z axis along the fence (either way round), so sizes can be
-- given as (inward, height, along).
local function flat(pen: Pen, inward: number, along: number, height: number): CFrame
	return facing(pen, inward, along, height, 0, 1)
end

local function sideLength(side: Side): number
	return math.abs(side.to[1] - side.from[1]) + math.abs(side.to[2] - side.from[2])
end

-- A frame on a side of the fence, `t` of the way along it (0 to 1), facing out of the pen: X runs along the fence,
-- -Z points out of the pen and +Z into it.
local function onSide(pen: Pen, side: Side, t: number, height: number): CFrame
	return facing(
		pen,
		lerp(side.from[1], side.to[1], t),
		lerp(side.from[2], side.to[2], t),
		height,
		side.out[1],
		side.out[2]
	)
end

local function part(pen: Pen, size: Vector3, cframe: CFrame, rgb: Rgb, options: PartOptions?): BasePart
	return Build.block(pen.folder, size, cframe, rgb, options)
end

-- A block standing on the hub's ground up to `top` above the floor, at a frame on the ground.
local function upright(
	pen: Pen,
	frame: CFrame,
	width: number,
	top: number,
	depth: number,
	rgb: Rgb,
	options: PartOptions?
): BasePart
	return part(pen, V(width, top - GROUND, depth), frame * CF(0, (top + GROUND) / 2, 0), rgb, options)
end

-- A square turned 45 degrees about its frame's Z axis: a diamond, for picket points, gems and pennant tips.
local function diamond(pen: Pen, frame: CFrame, size: number, thick: number, rgb: Rgb, options: PartOptions?): BasePart
	return part(pen, V(size, size, thick), frame * CFrame.Angles(0, 0, math.pi / 4), rgb, options)
end

-- Calls `build` at every `gap` studs or so round the fence, once per spot (the corners are shared), with a frame on
-- the ground facing out of the pen. The two spots at the gate are left out: the gate posts stand there.
local function eachPost(pen: Pen, gap: number, build: (CFrame, Side) -> ())
	local seen = {}
	for _, side in pen.sides do
		local count = math.max(1, math.round(sideLength(side) / gap))
		for step = 0, count do
			local atGate = (side.gate == "from" and step == 0) or (side.gate == "to" and step == count)
			local t = step / count
			local inward, along = lerp(side.from[1], side.to[1], t), lerp(side.from[2], side.to[2], t)
			local key = `{math.round(inward)}:{math.round(along)}`
			if not atGate and not seen[key] then
				seen[key] = true
				build(facing(pen, inward, along, 0, side.out[1], side.out[2]), side)
			end
		end
	end
end

-- Calls `build` in the middle of every stretch of about `gap` studs round the fence, with a frame on the ground
-- facing out of the pen, the side, and which stretch of the side it is (from 1).
local function eachBay(pen: Pen, gap: number, build: (CFrame, Side, number) -> ())
	for _, side in pen.sides do
		local count = math.max(1, math.round(sideLength(side) / gap))
		for step = 1, count do
			build(onSide(pen, side, (step - 0.5) / count, 0), side, step)
		end
	end
end

-- A long block the whole length of a side (a rail, a wall, a coping), `height` above the floor at its middle,
-- `inset` studs into the pen (negative: out of it), reaching `extend` studs past each corner so the sides meet.
local function span(
	pen: Pen,
	side: Side,
	height: number,
	tall: number,
	thick: number,
	rgb: Rgb,
	options: PartOptions?,
	inset: number?,
	extend: number?
): BasePart
	local length = sideLength(side)
	local before = if side.gate == "from" then 0 else extend or 0
	local after = if side.gate == "to" then 0 else extend or 0
	local t = (length + after - before) / 2 / length
	return part(
		pen,
		V(length + before + after, tall, thick),
		onSide(pen, side, t, height) * CF(0, 0, inset or 0),
		rgb,
		options
	)
end

local function spanAll(
	pen: Pen,
	height: number,
	tall: number,
	thick: number,
	rgb: Rgb,
	options: PartOptions?,
	inset: number?,
	extend: number?
)
	for _, side in pen.sides do
		span(pen, side, height, tall, thick, rgb, options, inset, extend)
	end
end

-- A wall built of blocks along every side, each from `low` to `high` studs long, from the ground up to `top`.
-- `colour` picks each block's colour from its place round the fence.
local function blockWall(
	pen: Pen,
	top: number,
	thick: number,
	low: number,
	high: number,
	colour: (number) -> Rgb,
	options: PartOptions?
)
	local count = 0
	for _, side in pen.sides do
		local length = sideLength(side)
		local at = 0
		while at < length - 0.01 do
			local size = math.min(Build.between(pen.random, low, high), length - at)
			if length - at - size < low * 0.6 then
				size = length - at
			end
			count += 1
			upright(pen, onSide(pen, side, (at + size / 2) / length, 0), size, top, thick, colour(count), options)
			at += size
		end
	end
end

-- A flat strip round the inside of the fence, `wide` studs across and `inset` studs in from it, lying on the floor
-- (raised by `lift` above other flat strips so the two never flicker).
local function border(pen: Pen, wide: number, inset: number, lift: number, rgb: Rgb, options: PartOptions?)
	local width = pen.width
	local length = Plots.DEPTH - inset * 2
	local height = lift + 0.05
	part(pen, V(wide, 0.1, length), flat(pen, inset + wide / 2, 0, height), rgb, options)
	part(pen, V(wide, 0.1, length), flat(pen, width - inset - wide / 2, 0, height), rgb, options)
	local sideLong = width - (inset + wide) * 2
	for _, sign in { -1, 1 } do
		part(pen, V(sideLong, 0.1, wide), flat(pen, width / 2, sign * (HALF - inset - wide / 2), height), rgb, options)
	end
end

-- A thin line round the inside of the fence, `inset` studs in from it, each side cut into one piece per colour.
local function trimLine(pen: Pen, inset: number, lift: number, colours: { Rgb }, options: PartOptions?)
	local width = pen.width
	local lines = {
		{ { inset, -(HALF - inset) }, { inset, HALF - inset } },
		{ { width - inset, -(HALF - inset) }, { width - inset, HALF - inset } },
		{ { inset, -(HALF - inset) }, { width - inset, -(HALF - inset) } },
		{ { inset, HALF - inset }, { width - inset, HALF - inset } },
	}
	for _, line in lines do
		local from, to = line[1], line[2]
		local length = math.abs(to[1] - from[1]) + math.abs(to[2] - from[2])
		for index, colour in colours do
			local t = (index - 0.5) / #colours
			local frame = facing(
				pen,
				lerp(from[1], to[1], t),
				lerp(from[2], to[2], t),
				lift + 0.04,
				to[1] - from[1],
				to[2] - from[2]
			)
			part(pen, V(0.4, 0.08, length / #colours + 0.4), frame, colour, options)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Pieces the looks share

-- A flower: a stem and a bloom, `height` above the floor.
local function flower(pen: Pen, frame: CFrame, height: number, colour: Rgb)
	part(pen, V(0.25, 0.9, 0.25), frame * CF(0, height + 0.45, 0), STEM, FLAT)
	part(pen, V(0.7, 0.45, 0.7), frame * CF(0, height + 1.1, 0), colour, FLAT)
end

-- A strip of studded grass round the inside of the fence, with a flower every `gap` studs or so.
local function flowerBorder(pen: Pen, gap: number)
	border(pen, 2.6, 0, 0, Build.GRASS, { material = M.Plastic, studs = true, collide = false })
	eachBay(pen, gap, function(frame, _, step)
		flower(pen, frame * CF(0, 0, 1.3), 0.1, FLOWERS[(step + pen.index) % #FLOWERS + 1])
	end)
end

-- A white picket fence: posts with round caps every 12 studs, two rails, and pointed pickets in front of them.
local function picketFence(pen: Pen)
	eachPost(pen, 12, function(frame)
		upright(pen, frame, 0.9, 4.4, 0.9, WHITE)
		Build.ball(pen.folder, 1.2, (frame * CF(0, 4.9, 0)).Position, WHITE)
	end)
	for _, height in { 1.2, 2.9 } do
		spanAll(pen, height, 0.45, 0.3, WHITE, nil, 0.3, 0.45)
	end
	eachBay(pen, 2.4, function(frame)
		upright(pen, frame, 1, 3.6, 0.25, WHITE)
		diamond(pen, frame * CF(0, 3.6, 0), 0.7, 0.25, WHITE)
	end)
end

-- A lamp post on the ground at (inward, along): an iron pole with a glowing lantern.
local function lampPost(pen: Pen, inward: number, along: number, ground: number)
	local frame = flat(pen, inward, along, ground)
	part(pen, V(1.1, 0.6, 1.1), frame * CF(0, 0.3, 0), IRON)
	part(pen, V(0.45, 6, 0.45), frame * CF(0, 3.6, 0), IRON)
	part(pen, V(1.1, 1.3, 1.1), frame * CF(0, 7.2, 0), LAMP, GLOW)
	part(pen, V(1.5, 0.35, 1.5), frame * CF(0, 8, 0), IRON)
end

-- A little iron lantern sitting at a frame (on top of a pillar, say).
local function lantern(pen: Pen, frame: CFrame)
	part(pen, V(1.1, 0.3, 1.1), frame * CF(0, 0.15, 0), IRON)
	part(pen, V(0.8, 1, 0.8), frame * CF(0, 0.8, 0), LAMP, GLOW)
	part(pen, V(1.2, 0.3, 1.2), frame * CF(0, 1.45, 0), IRON)
end

-- A hanging banner on a rod, `width` wide, its top `top` above the floor: cloth, a stripe down the middle and a
-- pointed tip.
local function banner(pen: Pen, frame: CFrame, top: number, width: number, cloth: Rgb, trim: Rgb)
	local long = width * 1.2
	part(pen, V(width + 0.4, 0.3, 0.3), frame * CF(0, top, 0), trim, GILT)
	part(pen, V(width, long, 0.15), frame * CF(0, top - long / 2, 0), cloth, FLAT)
	part(pen, V(width * 0.25, long, 0.17), frame * CF(0, top - long / 2, 0), trim, FLAT)
	diamond(pen, frame * CF(0, top - long, 0), width * 0.7, 0.15, cloth, FLAT)
end

-- A golden urn full of flowers, standing on the floor at (inward, along).
local function urn(pen: Pen, inward: number, along: number)
	local frame = flat(pen, inward, along, 0.1)
	part(pen, V(1.1, 0.4, 1.1), frame * CF(0, 0.2, 0), GOLD, GILT)
	part(pen, V(1.6, 1, 1.6), frame * CF(0, 0.9, 0), GOLD, GILT)
	part(pen, V(1.9, 0.25, 1.9), frame * CF(0, 1.5, 0), GOLD, GILT)
	Build.ball(pen.folder, 1.8, (frame * CF(0, 2.1, 0)).Position, HEDGE)
	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2
		part(
			pen,
			V(0.5, 0.5, 0.5),
			frame * CF(math.cos(angle) * 0.65, 2.6, math.sin(angle) * 0.65),
			FLOWERS[index + 1],
			FLAT
		)
	end
end

-- A pointed crystal, standing at a frame and leaning `lean` radians.
local function crystal(
	pen: Pen,
	frame: CFrame,
	wide: number,
	tall: number,
	lean: number,
	rgb: Rgb,
	options: PartOptions
)
	part(
		pen,
		V(wide, tall, wide),
		frame * CFrame.Angles(lean, 0, lean * 0.6) * CF(0, tall / 2, 0) * CFrame.Angles(0, math.pi / 4, 0),
		rgb,
		options
	)
	-- Its point: a smaller block turned to a diamond on top.
	part(
		pen,
		V(wide * 0.72, wide * 0.72, wide * 0.72),
		frame
			* CFrame.Angles(lean, 0, lean * 0.6)
			* CF(0, tall, 0)
			* CFrame.Angles(0, math.pi / 4, 0)
			* CFrame.Angles(math.pi / 4, 0, 0),
		rgb,
		options
	)
end

-- A cluster of glowing crystals at a frame: one tall one in the middle and two smaller ones leaning out.
local function crystalCluster(pen: Pen, frame: CFrame, scale: number, first: number)
	local function colour(offset: number): Rgb
		return CRYSTALS[(first + offset) % #CRYSTALS + 1]
	end
	crystal(pen, frame, 0.9 * scale, 2.6 * scale, 0, colour(0), GLOW)
	crystal(pen, frame * CF(0.35 * scale, 0, 0.2 * scale), 0.6 * scale, 1.6 * scale, -0.4, colour(1), GLOW)
	crystal(pen, frame * CF(-0.35 * scale, 0, -0.2 * scale), 0.6 * scale, 1.5 * scale, 0.45, colour(2), GLOW)
end

-- Gold sparkles drifting up from a part.
local function sparkles(holder: BasePart, rgb: Rgb)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Sparkles"
	emitter.Color = ColorSequence.new(Build.color(rgb))
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(1.2, 2)
	emitter.Rate = 4
	emitter.Speed = NumberRange.new(1, 2.5)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.Size = NumberSequence.new(0.5, 0)
	emitter.Parent = holder
end

-- A stepped roof: `tiers` blocks, each narrower than the one below, from `base` up, `wide` across at the bottom.
local function steppedRoof(pen: Pen, frame: CFrame, base: number, wide: number, tiers: number, rgb: Rgb)
	local step = wide / (tiers + 0.5)
	for tier = 0, tiers - 1 do
		local size = wide - step * tier
		part(pen, V(size, 1.5, size), frame * CF(0, base + 0.75 + tier * 1.5, 0), rgb)
	end
	return base + tiers * 1.5
end

-- A tower standing on a corner of the pen: a square body, a ring of trim, windows, a stepped roof and a flag.
type Tower = {
	wide: number,
	tall: number,
	body: Rgb,
	trim: Rgb,
	trimOptions: PartOptions?,
	roof: Rgb,
	flag: Rgb,
	pole: Rgb,
	window: Rgb,
	sparkle: boolean?,
}

local function tower(pen: Pen, inward: number, along: number, look: Tower)
	-- Square to the walls, its front facing out of the pen; its flag flies along the fence.
	local frame = facing(pen, inward, along, 0, if inward > pen.width / 2 then 1 else -1, 0)
	local wide, tall = look.wide, look.tall
	upright(pen, frame, wide, tall, wide, look.body)
	part(pen, V(wide + 0.8, 0.8, wide + 0.8), frame * CF(0, tall + 0.4, 0), look.trim, look.trimOptions)
	part(pen, V(wide + 0.3, 0.5, wide + 0.3), frame * CF(0, tall * 0.45, 0), look.trim, look.trimOptions)
	for turn = 0, 3 do
		part(
			pen,
			V(1.1, 2, 0.2),
			frame * CFrame.Angles(0, turn * math.pi / 2, 0) * CF(0, tall * 0.7, -wide / 2 - 0.05),
			look.window
		)
	end
	local top = steppedRoof(pen, frame, tall + 0.8, wide + 0.4, 4, look.roof)
	part(pen, V(0.25, 4, 0.25), frame * CF(0, top + 2, 0), look.pole, GILT)
	part(pen, V(2.6, 1.6, 0.15), frame * CF(1.35, top + 3.1, 0), look.flag, FLAT)
	if look.sparkle then
		local tip = Build.ball(pen.folder, 0.8, (frame * CF(0, top + 4.2, 0)).Position, look.pole, GILT)
		sparkles(tip :: BasePart, GOLD)
	end
end

local function cornerTowers(pen: Pen, look: Tower)
	for _, inward in { 0, pen.width } do
		for _, along in { -HALF, HALF } do
			tower(pen, inward, along, look)
		end
	end
end

-- Things that hang on a wall face the way someone looks at them: the front wall's out to the plaza, the rest in
-- across the pen. The offset (along the frame's Z) of the face of a wall `thick` studs thick that faces them.
local function viewedFace(side: Side, thick: number): number
	return if side.out[1] < 0 then -(thick / 2 + 0.1) else thick / 2 + 0.1
end

----------------------------------------------------------------------------------------------------------------
-- The looks

local looks: { (Pen) -> () } = {}

-- 1 Starter Pen: a plain wooden fence, posts every 8 studs and two rails.
looks[1] = function(pen)
	eachPost(pen, 8, function(frame)
		upright(pen, frame, 1, 4, 1, WOOD, WOODEN)
	end)
	for _, height in { 1.6, 3.2 } do
		spanAll(pen, height, 0.5, 0.5, WOOD, WOODEN)
	end
end

-- 2 Farm Pen: a ranch fence of three boards on thick capped posts, hay bales stacked in the back corners, a water
-- trough down each side and cart wheels leaning on the fence by the front corners.
looks[2] = function(pen)
	eachPost(pen, 8, function(frame)
		upright(pen, frame, 1.2, 4.6, 1.2, WOOD_DARK, WOODEN)
		part(pen, V(1.6, 0.4, 1.6), frame * CF(0, 4.8, 0), WOOD_LIGHT, WOODEN)
	end)
	for _, height in { 1.1, 2.3, 3.5 } do
		spanAll(pen, height, 0.8, 0.3, WOOD_LIGHT, WOODEN, -0.75, 0.9)
	end
	for _, sign in { -1, 1 } do
		-- Three bales: two side by side and one on top.
		local corner = pen.width - 1.95
		for _, bale in { { -0.85, 0.7 }, { 0.85, 0.7 }, { 0, 2.1 } } do
			local frame = flat(pen, corner + bale[1], sign * (HALF - 3), bale[2])
			part(pen, V(1.6, 1.4, 2.6), frame, HAY, { material = M.Fabric })
			for _, band in { -0.7, 0.7 } do
				part(pen, V(1.66, 1.46, 0.2), frame * CF(0, 0, band), HAY_BAND, FLAT)
			end
		end
		-- The trough, along the side fence.
		local trough = flat(pen, pen.width * 0.55, sign * (HALF - 1.6), 0)
		part(pen, V(6, 1.3, 1.8), trough * CF(0, 0.65, 0), WOOD, WOODEN)
		part(pen, V(5.4, 0.1, 1.3), trough * CF(0, 1.33, 0), WATER, FLAT)
		-- The wheel, outside the front fence on the plaza.
		local fence = facing(pen, 0, sign * (HALF - 6), GROUND + 1.6, -1, 0)
		local wheel = fence * CF(0, 0, -1.3) * CFrame.Angles(0.15, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
		Build.log(pen.folder, 3.2, 0.4, wheel, WOOD_DARK, WOODEN)
		Build.log(pen.folder, 1, 0.6, wheel, WOOD_LIGHT, WOODEN)
	end
end

-- 3 Picket Pen: a white picket fence round a border of grass with flowers along it.
looks[3] = function(pen)
	picketFence(pen)
	flowerBorder(pen, 6)
end

-- 4 Garden Pen: the picket fence and flower border, a hedge round the back and sides, lamp posts by the gate and at
-- the front corners, flower boxes on the plaza side and a stepping-stone path in from the gate.
looks[4] = function(pen)
	picketFence(pen)
	flowerBorder(pen, 7)
	for _, side in pen.sides do
		if side.gate == nil then
			local length = sideLength(side)
			local count = math.max(1, math.round(length / 6))
			for step = 1, count do
				upright(
					pen,
					onSide(pen, side, (step - 0.5) / count, 0) * CF(0, 0, -1.75),
					length / count + 0.05,
					if step % 2 == 0 then 3 else 3.5,
					2.3,
					Build.vary(pen.random, HEDGE, 0.05),
					{ material = M.Plastic }
				)
			end
		end
	end
	for _, sign in { -1, 1 } do
		upright(
			pen,
			flat(pen, pen.width + 1.75, sign * (HALF + 1.75), 0),
			2.3,
			3.5,
			2.3,
			HEDGE,
			{ material = M.Plastic }
		)
		lampPost(pen, 1.8, sign * (GATE + 3.5), 0)
		lampPost(pen, -1.6, sign * (HALF + 1.6), GROUND)
		-- A flower box on the plaza side of the front fence.
		local box = facing(pen, 0, sign * (HALF - 10), GROUND, -1, 0) * CF(0, 0, -1.2)
		part(pen, V(4.4, 1.2, 1.3), box * CF(0, 0.6, 0), WOOD_LIGHT, WOODEN)
		part(pen, V(4, 0.2, 1), box * CF(0, 1.22, 0), WOOD_DARK, FLAT)
		for slot = 1, 4 do
			flower(
				pen,
				box * CF(-2 + slot * 0.8, 0, 0),
				1.2,
				FLOWERS[(slot + (if sign > 0 then 2 else 0)) % #FLOWERS + 1]
			)
		end
	end
	local stones = math.floor((pen.width * 0.55 - 3.5) / 4.5)
	for step = 0, stones do
		Build.column(
			pen.folder,
			3.2,
			0.15,
			flat(pen, 3.5 + step * 4.5, if step % 2 == 0 then -0.9 else 0.9, 0.02),
			STEPPING,
			FLAT
		)
	end
end

-- 5 Stone Paddock: a low wall of mossy stones, pillars with lanterns on top and a wooden rail between them, potted
-- bushes by the gate and a cobbled edge round the floor.
looks[5] = function(pen)
	blockWall(pen, 2.2, 1.8, 3.5, 6, function()
		return Build.vary(pen.random, STONE, 0.07)
	end)
	spanAll(pen, 2.4, 0.4, 2.2, STONE_LIGHT, nil, 0, 1.1)
	eachPost(pen, 14, function(frame)
		upright(pen, frame, 2.4, 4.6, 2.4, STONE_LIGHT)
		part(pen, V(2.9, 0.5, 2.9), frame * CF(0, 4.85, 0), STONE)
		lantern(pen, frame * CF(0, 5.1, 0))
	end)
	spanAll(pen, 3.7, 0.5, 0.5, WOOD, WOODEN)
	eachBay(pen, 7, function(frame, side, step)
		if (step + pen.index) % 3 ~= 0 then
			local wide = Build.between(pen.random, 1.4, 3)
			local drop = Build.between(pen.random, 0.5, 1.1)
			part(pen, V(wide, drop, 0.3), frame * CF(0, 2.2 - drop / 2 + 0.25, viewedFace(side, 2.2)), MOSS, FLAT)
		end
	end)
	border(pen, 3, 0, 0, COBBLE, { material = M.Plastic, studs = true, collide = false })
	eachBay(pen, 3.2, function(frame, _, step)
		part(
			pen,
			V(1.4, 0.06, 1.3),
			frame * CF(0, 0.13, if step % 2 == 0 then 0.8 else 2.2),
			STONE_LIGHT,
			{ material = M.Plastic, studs = true, collide = false }
		)
	end)
	for _, sign in { -1, 1 } do
		local pot = flat(pen, 1.8, sign * (GATE + 3.5), 0.1)
		part(pen, V(1.6, 1.1, 1.6), pot * CF(0, 0.55, 0), STONE)
		Build.ball(pen.folder, 2.2, (pot * CF(0, 1.8, 0)).Position, HEDGE)
	end
end

-- 6 Castle Yard: a stone wall with battlements, a tower with a blue roof and a red flag at every corner, banners
-- hanging on the walls, torches out front, and a flagstone edge round the floor.
looks[6] = function(pen)
	blockWall(pen, 3.2, 2.2, 6, 6, function(count)
		return if count % 2 == 0 then CASTLE else CASTLE_ALT
	end)
	eachBay(pen, 3.2, function(frame)
		part(pen, V(1.6, 1.2, 2.2), frame * CF(0, 3.8, 0), CASTLE)
	end)
	cornerTowers(pen, {
		wide = 6,
		tall = 10,
		body = CASTLE_ALT,
		trim = CASTLE,
		roof = ROOF_BLUE,
		flag = BANNER_RED,
		pole = IRON,
		window = IRON,
	})
	eachBay(pen, 20, function(frame, side)
		banner(pen, frame * CF(0, 0, viewedFace(side, 2.2)), 3.1, 1.8, BANNER_RED, GOLD)
	end)
	for _, along in { -(GATE + 4), GATE + 4, -(HALF - 6.5), HALF - 6.5 } do
		local torch = facing(pen, 0, along, 0, -1, 0) * CF(0, 0, -1.4)
		part(pen, V(0.5, 0.4, 0.6), torch * CF(0, 2.2, 0.2), IRON)
		part(pen, V(0.3, 1.2, 0.3), torch * CF(0, 2.9, 0), WOOD_DARK)
		part(pen, V(0.6, 0.8, 0.6), torch * CF(0, 3.8, 0), FLAME, GLOW)
	end
	border(pen, 3, 0, 0, FLAGSTONE, { material = M.Plastic, studs = true, collide = false })
	trimLine(pen, 3.2, 0, { CASTLE_ALT }, FLAT)
end

-- 7 Royal Garden: a white marble balustrade with gold trim, marble pillars with gold caps and balls, red banners,
-- golden urns of flowers in the corners, a marble edge round the floor and a red carpet in from the gate.
looks[7] = function(pen)
	spanAll(pen, (0.8 + GROUND) / 2, 0.8 - GROUND, 2, MARBLE, nil, 0, 1)
	eachBay(pen, 2.2, function(frame)
		part(pen, V(0.7, 2.2, 0.7), frame * CF(0, 1.9, 0) * CFrame.Angles(0, math.pi / 4, 0), MARBLE)
	end)
	spanAll(pen, 3.25, 0.5, 1.6, MARBLE, nil, 0, 0.8)
	spanAll(pen, 3.56, 0.12, 1.7, GOLD, GILT, 0, 0.85)
	local count = 0
	eachPost(pen, 15, function(frame, side)
		count += 1
		upright(pen, frame, 2.9, 0.8, 2.9, MARBLE)
		upright(pen, frame, 2.3, 5.4, 2.3, MARBLE)
		part(pen, V(2.8, 0.5, 2.8), frame * CF(0, 5.65, 0), GOLD, GILT)
		Build.ball(pen.folder, 1.5, (frame * CF(0, 6.5, 0)).Position, GOLD, GILT)
		if count % 2 == 0 then
			banner(pen, frame * CF(0, 0, viewedFace(side, 2.3)), 5, 1.6, BANNER_RED, GOLD)
		end
	end)
	border(pen, 3, 0, 0, MARBLE, FLAT)
	trimLine(pen, 3.2, 0, { GOLD }, GILT_FLAT)
	part(pen, V(pen.width * 0.5, 0.1, 5), flat(pen, pen.width * 0.25, 0, 0.07), CARPET, FLAT)
	for _, sign in { -1, 1 } do
		part(pen, V(pen.width * 0.5, 0.1, 0.4), flat(pen, pen.width * 0.25, sign * 2.7, 0.08), GOLD, GILT_FLAT)
		urn(pen, 3, sign * (HALF - 3))
		urn(pen, pen.width - 3, sign * (HALF - 3))
	end
end

-- 8 Crystal Sanctuary: a low lavender marble wall grown over with glassy crystals, pillars topped with glowing
-- clusters, great crystal clusters at the corners with sparkles drifting off them, and a glowing trim round the
-- floor.
looks[8] = function(pen)
	spanAll(pen, (1.8 + GROUND) / 2, 1.8 - GROUND, 2, LAVENDER, nil, 0, 1)
	spanAll(pen, 1.95, 0.3, 2.3, LILAC, nil, 0, 1.15)
	eachBay(pen, 2.6, function(frame, _, step)
		local tall = Build.between(pen.random, 1.4, 3.2)
		local lean = (pen.random() - 0.5) * 0.5
		crystal(pen, frame * CF(0, 2.1, 0), 0.75, tall, lean, CRYSTALS[step % #CRYSTALS + 1], GLASS)
	end)
	local count = 0
	eachPost(pen, 16, function(frame)
		count += 1
		upright(pen, frame, 2.4, 4.2, 2.4, LAVENDER)
		part(pen, V(2.8, 0.4, 2.8), frame * CF(0, 4.4, 0), LILAC)
		crystalCluster(pen, frame * CF(0, 4.6, 0), 1, count)
	end)
	for _, inward in { 0, pen.width } do
		for _, along in { -HALF, HALF } do
			local corner = facing(pen, inward, along, GROUND, if inward > 0 then 1 else -1, 0)
			part(pen, V(4, 0.8 - GROUND, 4), corner * CF(0, (0.8 - GROUND) / 2, 0), LAVENDER)
			crystalCluster(pen, corner * CF(0, 0.8 - GROUND, 0), 2.6, count)
			local glow = part(pen, V(0.5, 0.5, 0.5), corner * CF(0, 8, 0), GLOW_CYAN, GLOW)
			glow.Transparency = 1
			sparkles(glow, GLOW_CYAN)
		end
	end
	border(pen, 3, 0, 0, LAVENDER, { material = M.Plastic, studs = true, collide = false })
	trimLine(pen, 3.2, 0, { GLOW_CYAN }, GLOW)
end

-- 9 Golden Palace: a white marble base with golden railings on it, marble pillars with gold bands and a glowing gem
-- on top, palace towers in white, gold and purple at the corners, a marble edge round the floor with a rainbow trim,
-- a red carpet with gold edges in from the gate, golden urns, and (on the gate) a golden arch with a crown.
looks[9] = function(pen)
	spanAll(pen, (1 + GROUND) / 2, 1 - GROUND, 2.2, MARBLE, nil, 0, 1.1)
	spanAll(pen, 1.1, 0.2, 2.4, GOLD, GILT, 0, 1.2)
	for _, height in { 2.6, 4.2 } do
		spanAll(pen, height, 0.3, 0.3, GOLD, GILT, 0, 0.15)
	end
	eachBay(pen, 2.4, function(frame, _, step)
		part(pen, V(0.35, 3.4, 0.35), frame * CF(0, 2.9, 0), GOLD, GILT)
		if step % 2 == 0 then
			diamond(pen, frame * CF(0, 4.75, 0), 0.5, 0.35, GOLD, GILT)
		end
	end)
	local count = 0
	eachPost(pen, 14, function(frame)
		count += 1
		upright(pen, frame, 2.6, 6, 2.6, MARBLE)
		part(pen, V(3, 0.5, 3), frame * CF(0, 1.35, 0), GOLD, GILT)
		part(pen, V(3, 0.6, 3), frame * CF(0, 6.3, 0), GOLD, GILT)
		part(
			pen,
			V(1.1, 1.1, 1.1),
			frame * CF(0, 7.4, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4),
			RAINBOW[count % #RAINBOW + 1],
			GLOW
		)
	end)
	cornerTowers(pen, {
		wide = 7,
		tall = 12,
		body = MARBLE,
		trim = GOLD,
		trimOptions = GILT,
		roof = PALACE_ROOF,
		flag = PALACE_ROOF,
		pole = GOLD,
		window = WINDOW,
		sparkle = true,
	})
	border(pen, 3, 0, 0, MARBLE, FLAT)
	trimLine(pen, 3.2, 0, RAINBOW, GLOW)
	part(pen, V(pen.width * 0.5, 0.1, 5), flat(pen, pen.width * 0.25, 0, 0.07), CARPET, FLAT)
	for _, sign in { -1, 1 } do
		part(pen, V(pen.width * 0.5, 0.1, 0.4), flat(pen, pen.width * 0.25, sign * 2.7, 0.08), GOLD, GILT_FLAT)
		urn(pen, 3, sign * (GATE + 4))
	end
end

----------------------------------------------------------------------------------------------------------------
-- The gate

-- How the gate posts and the board over the gate look at each level, and what dresses them up.
type Gate = { post: Rgb, postMaterial: Enum.Material?, board: Rgb, boardMaterial: Enum.Material? }

local GATES: { Gate } = {
	{ post = WOOD, postMaterial = M.Wood, board = { 96, 66, 40 }, boardMaterial = M.WoodPlanks },
	{ post = WOOD_DARK, postMaterial = M.Wood, board = { 96, 66, 40 }, boardMaterial = M.WoodPlanks },
	{ post = WHITE, board = { 52, 120, 70 } },
	{ post = WHITE, board = { 52, 120, 70 } },
	{ post = STONE_LIGHT, board = { 96, 66, 40 }, boardMaterial = M.WoodPlanks },
	{ post = CASTLE_ALT, board = { 128, 40, 46 } },
	{ post = MARBLE, board = { 172, 30, 44 } },
	{ post = LAVENDER, board = { 100, 62, 176 } },
	{ post = GOLD, board = { 44, 66, 176 } },
}

local function dressGate(pen: Pen, level: number)
	local top = PenModels.GATE_POST_TOP
	for _, sign in { -1, 1 } do
		local post = flat(pen, 0, sign * PenModels.GATE_POST_ALONG, top)
		if level == 2 then
			part(pen, V(2.2, 0.5, 2.2), post * CF(0, 0.25, 0), WOOD_LIGHT, WOODEN)
		elseif level == 3 or level == 4 then
			Build.ball(pen.folder, 1.9, (post * CF(0, 0.7, 0)).Position, WHITE)
		elseif level == 5 then
			part(pen, V(2.4, 0.5, 2.4), post * CF(0, 0.25, 0), STONE)
			lantern(pen, post * CF(0, 0.5, 0))
		elseif level == 6 then
			part(pen, V(2.6, 0.7, 2.6), post * CF(0, 0.35, 0), CASTLE)
			for _, corner in { { -0.85, -0.85 }, { 0.85, -0.85 }, { -0.85, 0.85 }, { 0.85, 0.85 } } do
				part(pen, V(0.8, 0.9, 0.8), post * CF(corner[1], 1.15, corner[2]), CASTLE)
			end
		elseif level == 7 then
			part(pen, V(2.4, 0.5, 2.4), post * CF(0, 0.25, 0), GOLD, GILT)
			Build.ball(pen.folder, 1.7, (post * CF(0, 1.3, 0)).Position, GOLD, GILT)
		elseif level == 8 then
			part(pen, V(2.4, 0.4, 2.4), post * CF(0, 0.2, 0), LILAC)
			crystalCluster(pen, post * CF(0, 0.4, 0), 1.3, sign + 2)
		elseif level == 9 then
			part(pen, V(2.6, 0.6, 2.6), post * CF(0, 0.3, 0), GOLD, GILT)
		end
	end
	-- From the Royal Garden up, the board over the gate is framed in gold.
	if level >= 7 then
		for _, height in { top - 4.1, top + 0.1 } do
			part(pen, V(0.9, 0.35, SIGN_HALF * 2 + 0.4), flat(pen, 0, 0, height), GOLD, GILT)
		end
	end
	-- The Golden Palace's arch: a golden beam over the board, stepping up to a crown with sparkles.
	if level == 9 then
		local gate = flat(pen, 0, 0, top)
		part(pen, V(1.4, 1.2, SIGN_HALF * 2 + 4), gate * CF(0, 1.2, 0), GOLD, GILT)
		part(pen, V(1.2, 1, SIGN_HALF * 2 - 4), gate * CF(0, 2.3, 0), GOLD, GILT)
		part(pen, V(1, 1, SIGN_HALF), gate * CF(0, 3.3, 0), GOLD, GILT)
		local crown = gate * CF(0, 4.3, 0)
		local band = part(pen, V(1.6, 1, 3.6), crown, GOLD, GILT)
		for index, offset in { -1.3, 0, 1.3 } do
			part(pen, V(0.8, 0.8, 0.8), crown * CF(0, 0.9, offset) * CFrame.Angles(math.pi / 4, 0, 0), GOLD, GILT)
			for _, face in { -0.82, 0.82 } do
				part(pen, V(0.1, 0.45, 0.45), crown * CF(face, 0, offset), RAINBOW[index * 2 - 1], GLOW)
			end
		end
		sparkles(band, GOLD)
	end
end

-- Restyles a plot's gate posts and the board over its gate for a pen level.
function PenModels.styleGate(plot: Model, level: number)
	local look = GATES[math.clamp(level, 1, #GATES)]
	for _, child in plot:GetChildren() do
		if child:IsA("BasePart") and child.Name == "GatePost" then
			child.Color = Build.color(look.post)
			child.Material = look.postMaterial or M.SmoothPlastic
			child.Reflectance = if level == 9 then 0.12 else 0
		elseif child:IsA("BasePart") and child.Name == "Sign" then
			child.Color = Build.color(look.board)
			child.Material = look.boardMaterial or M.SmoothPlastic
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- The pen

-- Fills a plot's (empty) Pen folder with the pen at a level: its floor, the look's fence and dressing, the gate's
-- dressing, and the checkered grass of the plot behind the pen (the room it grows into).
function PenModels.build(folder: Instance, index: number, level: number)
	level = math.clamp(level, 1, #looks)
	local width = Plots.penWidth(level)
	local pen: Pen = {
		folder = folder,
		index = index,
		width = width,
		sides = {
			{ from = { width, -HALF }, to = { width, HALF }, out = { 1, 0 } },
			{ from = { 0, -HALF }, to = { width, -HALF }, out = { 0, -1 } },
			{ from = { 0, HALF }, to = { width, HALF }, out = { 0, 1 } },
			{ from = { 0, -HALF }, to = { 0, -GATE }, out = { -1, 0 }, gate = "to" },
			{ from = { 0, GATE }, to = { 0, HALF }, out = { -1, 0 }, gate = "from" },
		},
		-- The same plot and level always come out the same.
		random = Build.random(index * 131 + level * 17),
	}

	-- The floor: sand with studs, like the pens in the owner's reference. Its X axis runs inward.
	local floor = part(
		pen,
		V(width, 0.2, Plots.DEPTH),
		facing(pen, width / 2, 0, -0.1, 0, 1),
		SAND,
		{ material = M.Plastic, studs = true }
	)
	floor.Name = "Floor"

	looks[level](pen)
	dressGate(pen, level)

	-- The grass behind the pen, checkered like the hub's.
	if width < Plots.WIDTH - 0.5 then
		local x0, z0 = Plots.point(index, width, -HALF)
		local x1, z1 = Plots.point(index, Plots.WIDTH, HALF)
		Build.checker(folder, math.min(x0, x1), math.max(x0, x1), math.min(z0, z1), math.max(z0, z1), LAND_TOP)
	end
	folder:SetAttribute("Look", PenLooks.get(level).name)
end

return PenModels
