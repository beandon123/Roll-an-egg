--!strict
-- Pet models. Each pet is built from limbs (Body, Head, legs, wings, tail...) and each limb from parts (blocks,
-- wedges and balls) turned to any angle. A limb turns around its pivot, so the same few skeletons can share walk,
-- hop and flap animations (see SKELETONS). The output is plain data with no Roblox objects, so the tests and the
-- gallery (tools/egg-gallery.luau) can load it outside Studio; Shared/PetRig turns it into a rigged Model.
--
-- Designs are drawn in voxels (a unit of length, studs per voxel set by `scale`), facing +z, standing on y = 0:
--     x  left (+x) and right (-x) of the pet
--     y  up from the ground
--     z  forward
-- PetRig turns the pet round to face -Z, the way Roblox models face.

local Designs = require(script.Designs)
local GolemEgg = require(script.Parent.Config.GolemEgg)
local Rarities = require(script.Parent.Config.Rarities)
local Rewards = require(script.Parent.Config.Rewards)
local Zones = require(script.Parent.Config.Zones)

export type Color = { number }

export type Box = {
	-- Centre and size in voxels.
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color,
	material: string,
	transparency: number,
	-- "Block" (the default), "Wedge" (a Roblox wedge: full height at its back, +z, sloping down to an edge at its
	-- front, -z, along its bottom) or "Ball" (an egg shape filling the box).
	shape: string?,
	-- For a part turned at an angle: the directions of its own x, y and z axes, as the columns of a 3x3 matrix
	-- written row by row. Nil for a block lined up with the grid.
	rotation: { number }?,
}

-- A flame burning at a point on a limb (a Roblox Fire), in voxels.
export type Fire = { limb: string, position: { number }, size: number, color: Color, secondary: Color }

export type Limb = {
	name: string,
	-- The limb this one hangs from (nil for Body, which hangs from the pet's root).
	parent: string?,
	-- The point it turns around, in voxels.
	pivot: { number },
	boxes: { Box },
}

export type Light = { color: Color, brightness: number, range: number }
export type Particles = { color: Color, style: string, rate: number }
-- A swirl of light rising round the pet's feet (rare pets): `color`, and `accent` for the sparks in it.
export type Aura = { color: Color, accent: Color }

export type Model = {
	kind: string,
	name: string,
	-- The zone and rarity of the egg it hatches from: zone 0 for the Golem Egg's pets (their rarity in it) and for
	-- shelved pets (the rarity they last had).
	zone: number,
	rarity: string,
	skeleton: string,
	-- How it moves: "Walk", "Hop", "Waddle", "Stomp", "Swim" or "Crawl".
	gait: string,
	-- The move it plays running flat out, if its design picks one (PetAnimations.runFor).
	run: string?,
	-- How high it floats above the ground, in voxels (0 for pets that stand on it). Designs are drawn standing
	-- on y = 0; a floating pet is raised by this much when placed.
	hover: number,
	-- Studs per voxel.
	scale: number,
	-- For winged pets: how far each wing turns out to be spread for flight (see PetAnimations).
	wingSpread: number,
	limbs: { Limb },
	-- Where a rider sits, in voxels, and the limb they sit on (the one under the seat, or as the design says): the
	-- rider and their saddle move with it (PetRig, PetAnimationController).
	seat: { number },
	seatLimb: string,
	-- The size of the whole pet in voxels, and the centre of that box.
	size: { number },
	center: { number },
	light: Light?,
	particles: Particles?,
	aura: Aura?,
	fires: { Fire },
	-- Blocks not joined to the rest of the pet, which would float in the air. Should always be 0.
	loose: number,
}

local PetModels = {}

-- Studs per voxel unless a design says otherwise. Eggs use about the same.
PetModels.VOXEL = 0.5

-- The limbs each skeleton must have. Animations are written per skeleton, so every pet that shares one moves
-- the same way. Every limb except Body hangs from Body unless a design says otherwise.
PetModels.SKELETONS = {
	Quadruped = { "Body", "Head", "FrontLeftLeg", "FrontRightLeg", "BackLeftLeg", "BackRightLeg", "Tail" },
	-- Four legs that bend: each leg's lower half (the Shin, from the elbow or knee down) hangs from its upper half,
	-- so a paw folds up as it steps; and a Jaw hanging from the Head, so it can bare its teeth and roar. For the big
	-- hunters (wolves, great cats).
	Beast = {
		"Body",
		"Head",
		"Jaw",
		"FrontLeftLeg",
		"FrontRightLeg",
		"BackLeftLeg",
		"BackRightLeg",
		"FrontLeftShin",
		"FrontRightShin",
		"BackLeftShin",
		"BackRightShin",
		"Tail",
	},
	-- The beast with two more heads (Cerberus): each side head (with its neck) hangs from the Body, to move on its own.
	ThreeHeaded = {
		"Body",
		"Head",
		"Jaw",
		"LeftHead",
		"RightHead",
		"FrontLeftLeg",
		"FrontRightLeg",
		"BackLeftLeg",
		"BackRightLeg",
		"FrontLeftShin",
		"FrontRightShin",
		"BackLeftShin",
		"BackRightShin",
		"Tail",
	},
	-- Four long legs that bend: each leg's Shin hangs from its upper half, so a hoof or foot folds up as it steps
	-- (deer, camels, elephants, sauropods).
	Strider = {
		"Body",
		"Head",
		"FrontLeftLeg",
		"FrontRightLeg",
		"BackLeftLeg",
		"BackRightLeg",
		"FrontLeftShin",
		"FrontRightShin",
		"BackLeftShin",
		"BackRightShin",
		"Tail",
	},
	-- Short legs and a long body close to the ground (hedgehogs, lizards).
	LowSlung = { "Body", "Head", "FrontLeftLeg", "FrontRightLeg", "BackLeftLeg", "BackRightLeg", "Tail" },
	Winged = { "Body", "Head", "LeftWing", "RightWing", "LeftLeg", "RightLeg", "Tail" },
	Biped = { "Body", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg" },
	-- Two legs and two arms that bend: each Forearm hangs from its arm at the elbow, each Shin from its leg at the
	-- knee (the big walkers: yetis, treants, golems).
	Giant = {
		"Body",
		"Head",
		"LeftArm",
		"RightArm",
		"LeftForearm",
		"RightForearm",
		"LeftLeg",
		"RightLeg",
		"LeftShin",
		"RightShin",
	},
	-- Two legs, small arms and a long tail (raptors).
	Theropod = { "Body", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "Tail" },
	-- A theropod built to be huge: each leg's lower half (the Shin, from the knee down) hangs from its upper half, so
	-- a foot folds up as it steps, and a Jaw hangs from the Head, so it can roar (tyrannosaurs).
	Tyrant = {
		"Body",
		"Head",
		"Jaw",
		"LeftArm",
		"RightArm",
		"LeftLeg",
		"RightLeg",
		"LeftShin",
		"RightShin",
		"Tail",
	},
	-- Floats and swims: fins (or wings, or forelegs) and a tail.
	Swimmer = { "Body", "Head", "LeftFin", "RightFin", "Tail" },
	-- Eight tentacles round a body, with the head (mantle) on top.
	Tentacled = {
		"Body",
		"Head",
		"Tentacle1",
		"Tentacle2",
		"Tentacle3",
		"Tentacle4",
		"Tentacle5",
		"Tentacle6",
		"Tentacle7",
		"Tentacle8",
	},
	-- A long body in a chain of coils (Segment1 hangs from Body, Segment2 from Segment1, Tail from Segment2), so
	-- a ripple can run down it.
	Serpent = { "Body", "Head", "LeftFin", "RightFin", "Segment1", "Segment2", "Tail" },
	-- A great snake on land: its neck (Body) and head, and behind them a chain of eight lengths on the ground, each
	-- hanging from the one before, drawn coiled so it can uncoil to slither (see PetAnimations.SNAKE_COIL).
	Snake = {
		"Body",
		"Head",
		"Segment1",
		"Segment2",
		"Segment3",
		"Segment4",
		"Segment5",
		"Segment6",
		"Segment7",
		"Tail",
	},
	-- Four legs that bend at the knee (each Shin hanging from its leg) and a pair of wings (dragons).
	Dragon = {
		"Body",
		"Head",
		"FrontLeftLeg",
		"FrontRightLeg",
		"BackLeftLeg",
		"BackRightLeg",
		"FrontLeftShin",
		"FrontRightShin",
		"BackLeftShin",
		"BackRightShin",
		"LeftWing",
		"RightWing",
		"Tail",
	},
	-- Six legs (scorpions, beetles, crabs). Claws are part of the Head.
	ManyLegged = {
		"Body",
		"Head",
		"FrontLeftLeg",
		"FrontRightLeg",
		"MiddleLeftLeg",
		"MiddleRightLeg",
		"BackLeftLeg",
		"BackRightLeg",
		"Tail",
	},
} :: { [string]: { string } }

local DEFAULT_MATERIAL = "SmoothPlastic"

type Range = { number } -- { x0, y0, z0, x1, y1, z1 }: the box round a part, in voxels

type LimbBuild = {
	name: string,
	parent: string?,
	pivot: { number },
	boxes: { Box },
	-- The box round each part.
	ranges: { Range },
	fires: { Fire },
}

----------------------------------------------------------------------------------------------------------------
-- The builder a design draws with

local LimbBuilder = {}
LimbBuilder.__index = LimbBuilder

export type LimbBuilder = typeof(setmetatable({} :: { build: LimbBuild }, LimbBuilder))

-- The box round a part at an angle: from its centre, how far it reaches along each axis.
local function reach(size: { number }, rotation: { number }, round: boolean): { number }
	local out = {}
	for i = 0, 2 do
		local total = 0
		for j = 0, 2 do
			local r = rotation[i * 3 + j + 1] * size[j + 1] / 2
			total += if round then r * r else math.abs(r)
		end
		out[i + 1] = if round then math.sqrt(total) else total
	end
	return out
end

local function addPart(build: LimbBuild, box: Box)
	table.insert(build.boxes, box)
	local around = reach({ box.sx, box.sy, box.sz }, box.rotation or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }, box.shape == "Ball")
	local centre = { box.x, box.y, box.z }
	local range = {}
	for axis = 1, 3 do
		range[axis] = centre[axis] - around[axis]
		range[axis + 3] = centre[axis] + around[axis] - 1
	end
	table.insert(build.ranges, range)
end

-- A part of any shape, turned to any angle: `axes` are the directions its own x, y and z point in (at right angles
-- to each other, each of length 1), `size` its size along them, all in voxels. See Box for the shapes.
function LimbBuilder.part(
	self: LimbBuilder,
	center: { number },
	size: { number },
	axes: { { number } },
	color: Color,
	material: string?,
	transparency: number?,
	shape: string?
)
	local rotation = {}
	for i = 1, 3 do
		for j = 1, 3 do
			rotation[(i - 1) * 3 + j] = axes[j][i]
		end
	end
	addPart(self.build, {
		x = center[1],
		y = center[2],
		z = center[3],
		sx = size[1],
		sy = size[2],
		sz = size[3],
		color = color,
		material = material or DEFAULT_MATERIAL,
		transparency = transparency or 0,
		shape = shape or "Block",
		rotation = rotation,
	})
end

-- A flame burning at a point on the limb, in voxels, `size` voxels tall, shading from `color` to `secondary`.
function LimbBuilder.fire(self: LimbBuilder, position: { number }, size: number, color: Color, secondary: Color)
	table.insert(
		self.build.fires,
		{ limb = self.build.name, position = position, size = size, color = color, secondary = secondary }
	)
end

local PetBuilder = {}
PetBuilder.__index = PetBuilder

export type PetBuilder = typeof(setmetatable(
	{} :: {
		limbs: { LimbBuild },
		byName: { [string]: LimbBuild },
		seatPoint: { number }?,
		seatLimbName: string?,
		lightInfo: Light?,
		particleInfo: Particles?,
		auraInfo: Aura?,
	},
	PetBuilder
))

local function newPet(): PetBuilder
	return setmetatable({
		limbs = {},
		byName = {},
		seatPoint = nil,
		seatLimbName = nil,
		lightInfo = nil,
		particleInfo = nil,
		auraInfo = nil,
	}, PetBuilder)
end

-- Starts a limb that turns around `pivot` (x, y, z in voxels; halves are fine). `parent` defaults to Body.
function PetBuilder.limb(self: PetBuilder, name: string, pivot: { number }, parent: string?): LimbBuilder
	assert(self.byName[name] == nil, "limb drawn twice: " .. name)
	local build: LimbBuild = {
		name = name,
		parent = if name == "Body" then nil else (parent or "Body"),
		pivot = pivot,
		boxes = {},
		ranges = {},
		fires = {},
	}
	table.insert(self.limbs, build)
	self.byName[name] = build
	return setmetatable({ build = build }, LimbBuilder)
end

-- Draws a left limb with `draw`, then its mirror image as the right limb. The pivot is the left one's. A `parent`
-- on the left (such as "FrontLeftLeg", for a shin) is mirrored too: the right limb hangs from "FrontRightLeg".
function PetBuilder.limbPair(
	self: PetBuilder,
	leftName: string,
	rightName: string,
	pivot: { number },
	draw: (LimbBuilder) -> (),
	parent: string?
)
	local left = self:limb(leftName, pivot, parent)
	draw(left)
	local rightParent = if parent then (string.gsub(parent, "Left", "Right")) else nil
	local right = self:limb(rightName, { -pivot[1], pivot[2], pivot[3] }, rightParent)
	-- Replay the left limb's parts mirrored: each is turned the mirror-image way round; every shape is symmetrical
	-- across its own x, so it looks the same.
	for _, box in left.build.boxes do
		local r = box.rotation or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
		local copy = table.clone(box)
		copy.x = -box.x
		copy.rotation = { r[1], -r[2], -r[3], -r[4], r[5], r[6], -r[7], r[8], r[9] }
		addPart(right.build, copy)
	end
	for _, fire in left.build.fires do
		local p = fire.position
		table.insert(right.build.fires, {
			limb = rightName,
			position = { -p[1], p[2], p[3] },
			size = fire.size,
			color = fire.color,
			secondary = fire.secondary,
		})
	end
end

-- Where a rider sits on the pet's back, in voxels, and (if it is not the limb the seat is on) which limb carries
-- them, so they move with it.
function PetBuilder.seat(self: PetBuilder, x: number, y: number, z: number, limb: string?)
	self.seatPoint = { x, y, z }
	self.seatLimbName = limb
end

function PetBuilder.light(self: PetBuilder, color: Color, brightness: number?, range: number?)
	self.lightInfo = { color = color, brightness = brightness or 1.5, range = range or 12 }
end

function PetBuilder.particles(self: PetBuilder, style: string, color: Color, rate: number?)
	self.particleInfo = { style = style, color = color, rate = rate or 6 }
end

-- A swirl of light rising round its feet, in `color` with sparks of `accent` (white if left out).
function PetBuilder.aura(self: PetBuilder, color: Color, accent: Color?)
	self.auraInfo = { color = color, accent = accent or { 255, 255, 255 } }
end

----------------------------------------------------------------------------------------------------------------
-- Checks

-- Whether two blocks are joined: they overlap, share a face, or share an edge. Corners alone do not count.
local function joined(a: Range, b: Range): boolean
	local touching = 0
	for axis = 1, 3 do
		local low = math.max(a[axis], b[axis])
		local high = math.min(a[axis + 3], b[axis + 3]) + 1
		if high < low then
			return false
		elseif high == low then
			touching += 1
		end
	end
	return touching <= 2
end

-- Blocks not joined, through other blocks, to the first block of the Body.
local function countLoose(pet: PetBuilder): number
	local all: { Range } = {}
	for _, limb in pet.limbs do
		for _, range in limb.ranges do
			table.insert(all, range)
		end
	end
	local body = pet.byName.Body
	if body == nil or #body.ranges == 0 then
		return #all
	end
	local start = table.find(all, body.ranges[1]) :: number
	local reached = { [start] = true }
	local queue = { start }
	local head = 1
	while head <= #queue do
		local current = all[queue[head]]
		head += 1
		for index, other in all do
			if not reached[index] and joined(current, other) then
				reached[index] = true
				table.insert(queue, index)
			end
		end
	end
	local loose = 0
	for index in all do
		if not reached[index] then
			loose += 1
		end
	end
	return loose
end

----------------------------------------------------------------------------------------------------------------
-- Public

-- Which egg each pet hatches from: kind -> { zone, rarity }. The Golem Egg's pets and the Lucky Wheel's pet
-- (Config/Rewards) are zone 0; a pet in a zone's egg counts as that zone's, even if the Golem Egg lists it too.
local function hatchPlaces(): { [string]: { zone: number, rarity: string } }
	local map = {}
	map[Rewards.WHEEL_PET.kind] = { zone = 0, rarity = Rewards.WHEEL_PET.rarity }
	for _, entry in GolemEgg.pets do
		map[entry.pet] = { zone = 0, rarity = entry.rarity }
	end
	for zoneId, zone in Zones.List do
		for _, entry in zone.eggs do
			map[entry.pet] = { zone = zoneId, rarity = entry.rarity }
		end
	end
	return map
end

-- The limb a rider sits on: the one with the block nearest the seat, and of blocks the seat is on or in, the one
-- whose top is nearest it (the back it sits on, not a part deep inside under it).
local function seatLimbOf(limbs: { Limb }, seat: { number }): string
	local best, bestScore = "Body", math.huge
	for _, limb in limbs do
		for _, box in limb.boxes do
			local low, high = PetModels.extent(box)
			local outside = 0
			for axis = 1, 3 do
				local away = math.max(low[axis] - seat[axis], 0, seat[axis] - high[axis])
				outside += away * away
			end
			local score = math.sqrt(outside) * 10 + math.abs(high[2] - seat[2])
			if score < bestScore then
				best, bestScore = limb.name, score
			end
		end
	end
	return best
end

-- Secret's rarity colour is nearly black, which would make a dark light and invisible sparkles.
local SECRET_GLOW: Color = { 226, 214, 255 }

local cache: { [string]: Model } = {}

-- The model for a pet (a design name such as "MossStag"), or nil if that pet has no model yet.
function PetModels.get(kind: string): Model?
	local cached = cache[kind]
	if cached then
		return cached
	end
	local design = Designs[kind]
	if design == nil then
		return nil
	end
	local places = hatchPlaces()
	local place = places[kind]
	local original = if design.alternateOf then places[design.alternateOf] else nil
	local rarity = if place then place.rarity elseif original then original.rarity else (design.shelved or "Common")

	local pet = newPet()
	design.draw(pet)

	-- A design drawn with a gap under it (a swimmer drawn up off the ground) is moved down to stand on y = 0, and the
	-- gap added to its hover, so it floats just as high as it was drawn.
	local lowest = math.huge
	for _, build in pet.limbs do
		for _, box in build.boxes do
			lowest = math.min(lowest, (PetModels.extent(box))[2])
		end
	end
	-- Whole cells only, so blocks stay on the grid the checks below rely on.
	local gap = if lowest < math.huge then math.max(0, math.floor(lowest + 0.001)) else 0
	if gap > 0 then
		for _, build in pet.limbs do
			build.pivot = { build.pivot[1], build.pivot[2] - gap, build.pivot[3] }
			for _, box in build.boxes do
				box.y -= gap
			end
			for _, range in build.ranges do
				range[2] -= gap
				range[5] -= gap
			end
			for _, fire in build.fires do
				fire.position = { fire.position[1], fire.position[2] - gap, fire.position[3] }
			end
		end
		if pet.seatPoint then
			pet.seatPoint = { pet.seatPoint[1], pet.seatPoint[2] - gap, pet.seatPoint[3] }
		end
	end

	local info = Rarities.Info[rarity]
	local glow = if rarity == "Secret" then SECRET_GLOW else info.color
	if info.order >= 5 and pet.lightInfo == nil then
		pet:light(glow, 1 + (info.order - 5) * 0.4, 10 + (info.order - 5) * 2)
	end
	if info.order >= 6 and pet.particleInfo == nil then
		pet:particles("Sparkles", glow, 4 + (info.order - 6) * 3)
	end

	local low = { math.huge, math.huge, math.huge }
	local high = { -math.huge, -math.huge, -math.huge }
	local limbs: { Limb } = {}
	local fires: { Fire } = {}
	for _, build in pet.limbs do
		for _, fire in build.fires do
			table.insert(fires, fire)
		end
		for _, range in build.ranges do
			for axis = 1, 3 do
				low[axis] = math.min(low[axis], range[axis])
				high[axis] = math.max(high[axis], range[axis + 3] + 1)
			end
		end
		table.insert(limbs, { name = build.name, parent = build.parent, pivot = build.pivot, boxes = build.boxes })
	end

	local seat = pet.seatPoint or { 0, high[2], 0 }
	local model: Model = {
		kind = kind,
		name = design.name,
		zone = if place then place.zone else 0,
		rarity = rarity,
		skeleton = design.skeleton,
		gait = design.gait or "Walk",
		run = design.run,
		hover = (design.hover or 0) + gap,
		scale = design.scale or PetModels.VOXEL,
		wingSpread = design.wingSpread or 0,
		limbs = limbs,
		seat = seat,
		seatLimb = pet.seatLimbName or seatLimbOf(limbs, seat),
		size = { high[1] - low[1], high[2] - low[2], high[3] - low[3] },
		center = { (high[1] + low[1]) / 2, (high[2] + low[2]) / 2, (high[3] + low[3]) / 2 },
		light = pet.lightInfo,
		particles = pet.particleInfo,
		aura = pet.auraInfo,
		fires = fires,
		loose = countLoose(pet),
	}
	cache[kind] = model
	return model
end

-- The lowest and highest point a box reaches along each axis, in voxels, allowing for its angle and shape.
function PetModels.extent(box: Box): ({ number }, { number })
	local around = if box.rotation
		then reach({ box.sx, box.sy, box.sz }, box.rotation, box.shape == "Ball")
		else { box.sx / 2, box.sy / 2, box.sz / 2 }
	local centre = { box.x, box.y, box.z }
	local low, high = {}, {}
	for axis = 1, 3 do
		low[axis] = centre[axis] - around[axis]
		high[axis] = centre[axis] + around[axis]
	end
	return low, high
end

-- Every pet that has a model, in the order their eggs appear in the zones, then the Golem Egg's, then the Lucky
-- Wheel's.
function PetModels.all(): { string }
	local list = {}
	for _, zone in Zones.List do
		for _, entry in zone.eggs do
			if Designs[entry.pet] then
				table.insert(list, entry.pet)
			end
		end
	end
	for _, entry in GolemEgg.pets do
		if Designs[entry.pet] and not table.find(list, entry.pet) then
			table.insert(list, entry.pet)
		end
	end
	-- Last, the Lucky Wheel's pet (Config/Rewards).
	if Designs[Rewards.WHEEL_PET.kind] and not table.find(list, Rewards.WHEEL_PET.kind) then
		table.insert(list, Rewards.WHEEL_PET.kind)
	end
	return list
end

-- The new looks drawn for pets in the game, to compare with them until the owner picks one, by name.
function PetModels.alternates(): { string }
	local list = {}
	for kind, design in Designs do
		if design.alternateOf then
			table.insert(list, kind)
		end
	end
	table.sort(list)
	return list
end

-- The pets taken out of the game for now (no egg hatches them, but players keep theirs), by name.
function PetModels.shelved(): { string }
	local hatched = {}
	for _, kind in PetModels.all() do
		hatched[kind] = true
	end
	local list = {}
	for kind, design in Designs do
		if design.shelved and not hatched[kind] then
			table.insert(list, kind)
		end
	end
	table.sort(list)
	return list
end

-- A pet's name for people (e.g. "Moss Stag" for "MossStag"), without building its model, or nil if it has no
-- design.
function PetModels.describe(kind: string): { name: string }?
	local design = Designs[kind]
	if design == nil then
		return nil
	end
	return { name = design.name }
end

-- The pet that hatches from an egg (its design name), or nil. The Lucky Wheel's pet has an egg of its own
-- (Config/Rewards.WHEEL_PET).
function PetModels.fromEgg(eggKind: string): string?
	if eggKind == Rewards.WHEEL_PET.egg then
		return Rewards.WHEEL_PET.kind
	end
	for _, zone in Zones.List do
		for _, entry in zone.eggs do
			if entry.egg == eggKind then
				return entry.pet
			end
		end
	end
	return nil
end

return PetModels
