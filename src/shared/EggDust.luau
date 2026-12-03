--!strict
-- The cloud a rolling egg kicks up behind it, themed for the zone it rolls through (decided 27 Nov 2026: the owner
-- asked for the cloud to "follow the theme of the environment, dust and bubbles for ocean, white snow dust for snow
-- area", "a bit more visible", and to "scale with the size of the egg"). Every zone has two layers, drawn by
-- EggController with a ParticleEmitter each:
--     the cloud   soft puffs billowing up and drifting back up the runway: earth in the Forest, pale sand in the
--                 Desert and Jungle, white powder in the Snow, silt in the Ocean, grey ash in the Volcano, dirt in the
--                 Prehistoric zone
--     its bits    flung out of the cloud: leaves and grass in the Forest, sand grains in the Desert, clumps of snow,
--                 jungle leaves, bubbles rising in the Ocean, glowing embers in the Volcano, pebbles in the
--                 Prehistoric zone. They are little blocks (the game's blocky style), except the round bubbles.
-- Everything scales with the egg (its rolling radius, Shared/EggSpec): a giant egg's cloud is as many times bigger,
-- spreads as many times faster, and shows from further off. Particles grow with the egg, so the count only grows
-- with the square root of its size, up to a cap. The tiniest eggs get the cloud of one MIN_RADIUS across, so it still
-- shows.
-- Pure numbers (no Roblox APIs) so the test runner can load it outside Studio.

local Zones = require(script.Parent.Config.Zones)

local EggDust = {}

export type Rgb = { number }
-- One point along a particle's life (0 when it appears, 1 when it is gone) and a value there.
export type Point = { number }
export type Layer = {
	-- What it is, for reading (the emitters are named "Dust" and "Bits" whatever the zone).
	name: string,
	texture: string,
	-- Its colour through its life, evenly spaced (one colour: the same all its life).
	colors: { Rgb },
	-- How much it glows (ParticleEmitter.LightEmission) and how much the light falling on it shades it
	-- (LightInfluence: less than 1 keeps it showing in shadow and at night).
	glow: number,
	lightInfluence: number,
	-- Particles a second, how many burst out when the egg first appears, and how long each lasts (seconds).
	rate: number,
	puff: number,
	life: { number },
	-- How fast they leave (studs a second), how wide the cone they leave in (degrees from straight up), and how they
	-- are pushed while they live: { across, up, along the runway } (negative along: back up the runway, the way the
	-- egg came; negative up: they fall).
	speed: { number },
	spread: number,
	acceleration: { number },
	drag: number,
	-- Size through its life (studs) and how see-through (0 solid, 1 gone).
	size: { Point },
	transparency: { Point },
	-- How fast each turns, degrees a second either way.
	spin: number,
	-- Drawn this many studs nearer the camera than it is, so the bits show in front of the cloud.
	zOffset: number,
}

-- The egg radius the numbers below are written for: a typical egg (Config/Weights, 50,000 kg).
EggDust.REFERENCE_RADIUS = 3.5
-- Eggs smaller than this get the cloud of one this size, so the tiniest still kick up a cloud you can see.
EggDust.MIN_RADIUS = 2
-- No egg makes more particles a second than this in a layer, however big it is (big particles cost the most).
EggDust.MAX_RATE = { cloud = 110, bits = 60 }
-- No cloud for eggs further than this from the camera: BASE_DISTANCE, plus DISTANCE_PER_RADIUS for every stud of the
-- egg's radius, so giant eggs' clouds show from further off, up to MAX_DISTANCE.
EggDust.BASE_DISTANCE = 260
EggDust.DISTANCE_PER_RADIUS = 14
EggDust.MAX_DISTANCE = 640

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
-- A soft ring, which reads as a bubble.
local RING = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
-- A plain square, for little blocks.
local BLOCK = "rbxasset://textures/particles/SquareParticle.png"

-- Written for a REFERENCE_RADIUS egg. Sizes are in egg radii; speeds and pushes in studs a second for that egg.
type Look = {
	name: string,
	texture: string?,
	colors: { Rgb },
	glow: number?,
	lightInfluence: number?,
	rate: number?,
	puff: number?,
	life: { number }?,
	speed: { number }?,
	spread: number?,
	acceleration: { number }?,
	drag: number?,
	size: { Point }?,
	transparency: { Point }?,
	spin: number?,
	zOffset: number?,
}

-- What every zone's cloud starts from: thicker and more solid than before (decided 27 Nov 2026: "a bit more
-- visible"; it started 20% see-through, now 5%, grows half as big again and lasts longer).
local CLOUD: Look = {
	name = "Cloud",
	texture = SMOKE,
	colors = { { 255, 255, 255 } },
	glow = 0,
	lightInfluence = 0.6,
	rate = 40,
	puff = 14,
	life = { 1.3, 2.4 },
	speed = { 2.5, 6 },
	spread = 45,
	acceleration = { 0, 1.5, -3 },
	drag = 1.6,
	size = { { 0, 0.8 }, { 0.35, 1.8 }, { 1, 2.7 } },
	transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
	spin = 40,
	zOffset = 0,
}

-- What every zone's bits start from: little blocks flicked up out of the cloud that tumble and fall.
local BITS: Look = {
	name = "Bits",
	texture = BLOCK,
	colors = { { 255, 255, 255 } },
	glow = 0,
	lightInfluence = 1,
	rate = 20,
	puff = 10,
	life = { 0.6, 1.1 },
	speed = { 6, 12 },
	spread = 55,
	acceleration = { 0, -26, -2 },
	drag = 1,
	size = { { 0, 0.13 }, { 1, 0.09 } },
	transparency = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } },
	spin = 300,
	zOffset = 1,
}

-- Each zone's cloud and bits, by zone name (Config/Zones): only what differs from CLOUD and BITS.
local LOOKS: { [string]: { cloud: Look, bits: Look } } = {
	Forest = {
		cloud = { name = "Earth", colors = { { 186, 160, 116 }, { 208, 190, 152 } } },
		bits = { name = "Leaves", colors = { { 104, 186, 70 }, { 72, 148, 50 } }, size = { { 0, 0.14 }, { 1, 0.1 } } },
	},
	Desert = {
		cloud = { name = "Sand", colors = { { 246, 226, 176 }, { 252, 240, 206 } }, rate = 48, life = { 1.5, 2.7 } },
		bits = {
			name = "Grains",
			colors = { { 232, 196, 124 }, { 212, 170, 100 } },
			rate = 30,
			speed = { 7, 13 },
			acceleration = { 0, -30, -2 },
			drag = 0.8,
			life = { 0.5, 0.9 },
			size = { { 0, 0.08 }, { 1, 0.06 } },
		},
	},
	Snow = {
		-- White powder (the owner: "white snow dust"), glowing a touch so it stays white in the Snow's dimmed light.
		cloud = {
			name = "Powder",
			colors = { { 250, 252, 255 }, { 236, 244, 255 } },
			glow = 0.15,
			lightInfluence = 0.4,
			rate = 46,
			speed = { 3, 7.5 },
		},
		bits = {
			name = "Snow",
			colors = { { 255, 255, 255 }, { 226, 238, 252 } },
			glow = 0.2,
			lightInfluence = 0.5,
			rate = 26,
			spread = 60,
			acceleration = { 0, -22, -2 },
			drag = 1.2,
			life = { 0.6, 1.2 },
			size = { { 0, 0.12 }, { 1, 0.08 } },
		},
	},
	Jungle = {
		cloud = { name = "Sand", colors = { { 228, 202, 148 }, { 216, 198, 152 } } },
		-- Leaves that flutter down slowly.
		bits = {
			name = "Leaves",
			colors = { { 86, 182, 62 }, { 56, 136, 44 } },
			rate = 16,
			speed = { 4, 9 },
			spread = 70,
			acceleration = { 0, -8, -1 },
			drag = 2.4,
			life = { 0.9, 1.6 },
			size = { { 0, 0.16 }, { 1, 0.13 } },
			spin = 360,
		},
	},
	Ocean = {
		-- Silt off the seabed, hanging in the water longer (the owner: "dust and bubbles for ocean").
		cloud = {
			name = "Silt",
			colors = { { 206, 220, 206 }, { 168, 206, 220 } },
			rate = 36,
			life = { 1.8, 3 },
			speed = { 2, 5 },
			acceleration = { 0, 0.8, -1.5 },
			drag = 2.6,
		},
		-- Bubbles that rise up through the water, growing a little.
		bits = {
			name = "Bubbles",
			texture = RING,
			colors = { { 226, 248, 255 } },
			glow = 0.6,
			lightInfluence = 0.3,
			rate = 22,
			puff = 12,
			life = { 1.6, 2.8 },
			speed = { 3, 7 },
			spread = 35,
			acceleration = { 0, 10, 0 },
			drag = 1.4,
			size = { { 0, 0.12 }, { 0.2, 0.22 }, { 1, 0.3 } },
			transparency = { { 0, 0.05 }, { 0.85, 0.15 }, { 1, 1 } },
			spin = 30,
		},
	},
	Volcano = {
		-- Grey ash, lighter than the dark ground so it shows, rising on the heat.
		cloud = {
			name = "Ash",
			colors = { { 150, 138, 134 }, { 96, 90, 92 } },
			lightInfluence = 0.5,
			acceleration = { 0, 3, -3 },
		},
		-- Glowing embers that float up, cool and shrink.
		bits = {
			name = "Embers",
			colors = { { 255, 200, 90 }, { 255, 120, 30 }, { 190, 40, 16 } },
			glow = 1,
			lightInfluence = 0,
			rate = 24,
			speed = { 5, 11 },
			spread = 50,
			acceleration = { 0, 6, -2 },
			drag = 1.2,
			life = { 0.7, 1.4 },
			size = { { 0, 0.12 }, { 1, 0.04 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			spin = 200,
		},
	},
	Prehistoric = {
		cloud = { name = "Dirt", colors = { { 176, 146, 100 }, { 198, 176, 138 } } },
		bits = {
			name = "Pebbles",
			colors = { { 124, 98, 66 }, { 104, 82, 56 } },
			rate = 16,
			speed = { 6, 11 },
			acceleration = { 0, -32, -2 },
			drag = 0.6,
			life = { 0.5, 0.9 },
			size = { { 0, 0.16 }, { 1, 0.14 } },
			spin = 240,
		},
	},
}

-- The size the egg's cloud is drawn for: its radius, but never less than MIN_RADIUS.
function EggDust.scaleRadius(radius: number): number
	return math.max(radius, EggDust.MIN_RADIUS)
end

-- Studs from the camera beyond which an egg of this radius makes no cloud.
function EggDust.maxDistance(radius: number): number
	return math.min(EggDust.BASE_DISTANCE + EggDust.DISTANCE_PER_RADIUS * radius, EggDust.MAX_DISTANCE)
end

-- The look of one layer for an egg of this radius: `look` filled in from `base`, sizes in studs, speeds and pushes
-- scaled to the egg.
local function resolve(base: Look, look: Look, radius: number, maxRate: number): Layer
	local scale = EggDust.scaleRadius(radius)
	-- Sizes are in radii; speeds grow as the egg does, so a giant egg's cloud spreads just as a small one's does,
	-- only bigger. Particles grow with it too, so their count grows only with the square root of its size.
	local grow = scale / EggDust.REFERENCE_RADIUS
	local function pick<T>(key: string): T
		local value = (look :: any)[key]
		if value == nil then
			value = (base :: any)[key]
		end
		return value
	end
	local size = {}
	for _, point in pick("size") :: { Point } do
		table.insert(size, { point[1], point[2] * scale })
	end
	local speed = pick("speed") :: { number }
	local acceleration = pick("acceleration") :: { number }
	return {
		name = look.name,
		texture = pick("texture"),
		colors = look.colors,
		glow = pick("glow"),
		lightInfluence = pick("lightInfluence"),
		rate = math.min((pick("rate") :: number) * math.sqrt(grow), maxRate),
		puff = math.round((pick("puff") :: number) * math.clamp(math.sqrt(grow), 0.8, 2)),
		life = pick("life"),
		speed = { speed[1] * grow, speed[2] * grow },
		spread = pick("spread"),
		acceleration = { acceleration[1] * grow, acceleration[2] * grow, acceleration[3] * grow },
		drag = pick("drag"),
		size = size,
		transparency = pick("transparency"),
		spin = pick("spin"),
		zOffset = (pick("zOffset") :: number) * grow,
	}
end

-- The zones' names that have a look of their own (every zone should).
function EggDust.zoneNames(): { string }
	local names = {}
	for name in LOOKS do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

-- The cloud and its bits for an egg of `radius` rolling through zone `zoneId` (the Forest's for a zone without a
-- look of its own).
function EggDust.layers(zoneId: number, radius: number): { Layer }
	local zone = Zones.List[zoneId]
	local looks = (zone and LOOKS[zone.name]) or LOOKS.Forest
	return {
		resolve(CLOUD, looks.cloud, radius, EggDust.MAX_RATE.cloud),
		resolve(BITS, looks.bits, radius, EggDust.MAX_RATE.bits),
	}
end

return EggDust
