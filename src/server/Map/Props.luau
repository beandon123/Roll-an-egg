-- Scenery props: the trees, plants, rocks, crystals and bones that dress the banks beside the runway and the cliffs
-- round the hub. They are not runway obstacles, though any obstacle kind (Map/ObstacleModels) can stand in as one.
-- Each is built standing at `base` (a CFrame on the ground it stands on), about `size` studs across, in the same
-- blocky style as the eggs and pets.

local Build = require(script.Parent.Build)
local ObstacleModels = require(script.Parent.ObstacleModels)

local block, ball, column = Build.block, Build.ball, Build.column
local shade, vary, between, pick = Build.shade, Build.vary, Build.between, Build.pick

type Random = Build.Random

local M = Enum.Material

export type Prop = { kind: string, weight: number, size: number? }

-- Studded plastic, like the ground in the owner's references; and the same for leaves and the like that nobody
-- should bump into.
local STUDDED = { material = M.Plastic, studs = true }
local STUDDED_LOOSE = { material = M.Plastic, studs = true, collide = false }

local Props = {}

-- How far the shelved boardwalk's sea surface was above its seabed, where its sea props stood.
Props.SEA_DEPTH = 5.5

local extras: { [string]: (model: Model, base: CFrame, size: number, random: Random) -> () } = {}

extras.ForestPine = function(model, base, size, random)
	ObstacleModels.pine(model, base, size, random, 6, false)
end

extras.Flowers = function(model, base, size, random)
	local colors = { { 250, 220, 60 }, { 250, 120, 160 }, { 250, 250, 250 }, { 160, 120, 250 } }
	for _ = 1, 9 do
		local x, z = (random() - 0.5) * size * 2, (random() - 0.5) * size * 2
		block(model, Vector3.new(0.25, 1.2, 0.25), base * CFrame.new(x, 0.6, z), { 70, 140, 60 }, { collide = false })
		block(
			model,
			Vector3.new(0.8, 0.5, 0.8),
			base * CFrame.new(x, 1.35, z),
			pick(random, colors),
			{ collide = false }
		)
	end
end

-- Bright tropical flowers among broad leaves: bromeliads' red and orange spikes, orchids in pink and purple.
extras.TropicalFlowers = function(model, base, size, random)
	local colors = { { 236, 60, 70 }, { 250, 140, 40 }, { 240, 110, 200 }, { 170, 90, 230 }, { 250, 220, 70 } }
	for _ = 1, 7 do
		local x, z = (random() - 0.5) * size * 2, (random() - 0.5) * size * 2
		local tall = between(random, 1.2, 2.6)
		block(
			model,
			Vector3.new(1.8, 0.25, 0.7),
			base * CFrame.new(x, 0.4, z) * CFrame.Angles(0, random() * math.pi, 0.5),
			{ 52, 138, 56 },
			{ collide = false }
		)
		block(
			model,
			Vector3.new(0.3, tall, 0.3),
			base * CFrame.new(x, tall / 2, z),
			{ 70, 140, 60 },
			{ collide = false }
		)
		block(
			model,
			Vector3.new(0.6, 1, 0.6),
			base * CFrame.new(x, tall + 0.4, z) * CFrame.Angles(0, random() * math.pi, 0),
			pick(random, colors),
			{ collide = false }
		)
	end
end

local function palm(model: Model, base: CFrame, size: number, random: Random)
	local trunk = { 150, 112, 70 }
	local height = size * between(random, 3.5, 4.5)
	local lean = between(random, -0.25, 0.25)
	local top = base
	for index = 1, 6 do
		local piece = height / 6
		top = top * CFrame.Angles(0, 0, lean / 6) * CFrame.new(0, piece / 2, 0)
		block(model, Vector3.new(1.2, piece, 1.2), top, shade(trunk, (index % 2) * 0.08), { material = M.Wood })
		top = top * CFrame.new(0, piece / 2, 0)
	end
	local leaf = vary(random, { 70, 156, 60 }, 0.06)
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2
		local length = size * between(random, 1.4, 1.8)
		block(
			model,
			Vector3.new(1.6, 0.3, length),
			top * CFrame.Angles(0, angle, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.new(0, 0, -length / 2),
			shade(leaf, (index % 2) * 0.06),
			{ material = M.Grass, collide = false }
		)
	end
	for index = 1, 3 do
		ball(
			model,
			0.9,
			(top * CFrame.Angles(0, index * 2.1, 0) * CFrame.new(0, -0.6, -0.7)).Position,
			{ 110, 74, 40 },
			{
				collide = false,
			}
		)
	end
end
extras.Palm = palm

extras.IceCrystal = function(model, base, size, random)
	for _ = 1, 4 do
		local height = size * between(random, 1.5, 3)
		block(
			model,
			Vector3.new(size * 0.6, height, size * 0.6),
			base
				* CFrame.new((random() - 0.5) * size, height * 0.4, (random() - 0.5) * size)
				* CFrame.Angles((random() - 0.5) * 0.6, random() * 3, (random() - 0.5) * 0.6),
			vary(random, { 160, 220, 250 }, 0.06),
			{ material = M.Ice, transparency = 0.2, reflectance = 0.15 }
		)
	end
end

-- The shelved boardwalk's sea props (the Ocean was a boardwalk over a reef until 23 Nov 2026).
extras.Islet = function(model, base, size, random)
	-- A sandy island rising out of the water, with a palm.
	local sand = { 232, 218, 170 }
	local top = Props.SEA_DEPTH + 2.5
	block(model, Vector3.new(size * 2, top, size * 1.6), base * CFrame.new(0, top / 2, 0), sand, { material = M.Sand })
	block(model, Vector3.new(size * 1.4, 1.6, size * 1.1), base * CFrame.new(0, top + 0.8, 0), shade(sand, 0.05), {
		material = M.Sand,
	})
	palm(model, base * CFrame.new(size * 0.2, top + 1.6, 0), 4, random)
	block(
		model,
		Vector3.new(2.4, 1.6, 1.6),
		base * CFrame.new(-size * 0.45, top + 1.2, size * 0.2),
		{ 150, 150, 140 },
		{
			material = M.Slate,
		}
	)
end

extras.Lighthouse = function(model, base, size, _random)
	local rock = { 110, 112, 118 }
	local depth = Props.SEA_DEPTH
	block(model, Vector3.new(size * 3, depth + 4, size * 2.6), base * CFrame.new(0, (depth + 4) / 2, 0), rock, {
		material = M.Slate,
	})
	local y = depth + 4
	for index = 0, 5 do
		local color = if index % 2 == 0 then { 245, 245, 245 } else { 214, 52, 52 }
		column(model, size * (1.6 - index * 0.1), 5, base * CFrame.new(0, y, 0), color)
		y += 5
	end
	column(model, size * 1.5, 1, base * CFrame.new(0, y, 0), { 60, 60, 66 })
	local lamp = column(model, size * 0.9, 3, base * CFrame.new(0, y + 1, 0), { 255, 236, 150 }, { material = M.Neon })
	ObstacleModels.glow(lamp, { 255, 236, 160 }, 40, 2)
	column(model, size * 1.3, 1.6, base * CFrame.new(0, y + 4, 0), { 214, 52, 52 })
end

extras.Buoy = function(model, base, size, random)
	base = base * CFrame.new(0, Props.SEA_DEPTH, 0)
	local color = pick(random, { { 220, 50, 50 }, { 250, 200, 40 } })
	column(model, size * 1.6, 2.2, base * CFrame.new(0, -1, 0), color)
	column(model, size * 1.2, 0.5, base * CFrame.new(0, 1.2, 0), { 250, 250, 250 })
	column(model, size * 0.5, 2.6, base * CFrame.new(0, 1.7, 0), color, { collide = false })
	ball(
		model,
		size * 0.7,
		(base * CFrame.new(0, 4.6, 0)).Position,
		{ 255, 240, 160 },
		{ material = M.Neon, collide = false }
	)
end

extras.Cycad = function(model, base, size, random)
	local trunk = { 120, 94, 60 }
	local height = size * between(random, 1.2, 2.2)
	block(model, Vector3.new(2.2, height, 2.2), base * CFrame.new(0, height / 2, 0), trunk, { material = M.Wood })
	for y = 0.4, height - 0.4, 0.9 do
		block(
			model,
			Vector3.new(2.5, 0.3, 2.5),
			base * CFrame.new(0, y, 0) * CFrame.Angles(0, y, 0),
			shade(trunk, -0.1),
			{
				collide = false,
			}
		)
	end
	ObstacleModels.fern(model, base * CFrame.new(0, height, 0), size * 1.3, random, 9)
end

extras.TreeFern = function(model, base, size, random)
	local height = size * between(random, 4, 6)
	block(
		model,
		Vector3.new(1.3, height, 1.3),
		base * CFrame.new(0, height / 2, 0),
		{ 96, 70, 46 },
		{ material = M.Wood }
	)
	ObstacleModels.fern(model, base * CFrame.new(0, height, 0), size * 2.2, random, 10)
end

----------------------------------------------------------------------------------------------------------------
-- The owner's newer references (23 Nov 2026): chunky studded blocks in bright colours.

-- A blocky jungle tree, like the owner's Jungle reference: a studded brown trunk under a crown of big green cubes in
-- three greens, piled round and over each other.
extras.VoxelTree = function(model, base, size, random)
	local greens = { { 78, 168, 52 }, { 98, 188, 64 }, { 62, 146, 46 } }
	local height = size * between(random, 2.4, 3.4)
	local thick = math.max(1.4, size * 0.45)
	block(model, Vector3.new(thick, height, thick), base * CFrame.new(0, height / 2, 0), { 122, 86, 52 }, STUDDED)
	local crown = size * between(random, 1.5, 1.9)
	local top = base * CFrame.new(0, height, 0) * CFrame.Angles(0, random() * 0.8, 0)
	block(
		model,
		Vector3.new(crown * 2, crown * 1.2, crown * 2),
		top * CFrame.new(0, crown * 0.3, 0),
		pick(random, greens),
		STUDDED_LOOSE
	)
	for _ = 1, 3 + math.floor(random() * 2.99) do
		local angle = random() * math.pi * 2
		local piece = crown * between(random, 0.7, 1.05)
		block(
			model,
			Vector3.new(piece * 1.4, piece, piece * 1.4),
			top
				* CFrame.new(
					math.cos(angle) * crown * 0.95,
					crown * between(random, 0, 0.8),
					math.sin(angle) * crown * 0.95
				),
			vary(random, pick(random, greens), 0.03),
			STUDDED_LOOSE
		)
	end
	block(
		model,
		Vector3.new(crown * 1.1, crown * 0.8, crown * 1.1),
		top * CFrame.new(0, crown * 1.2, 0),
		pick(random, greens),
		STUDDED_LOOSE
	)
end

-- A tree of glowing orange leaves on a charred trunk, like the owner's Volcano reference: a forked trunk under
-- clumps of orange blocks, some of them glowing like embers.
extras.FlameTree = function(model, base, size, random)
	local bark = { 56, 44, 42 }
	local leaves = { { 255, 150, 64 }, { 255, 178, 96 }, { 250, 124, 50 } }
	local height = size * between(random, 1.8, 2.6)
	local thick = math.max(1, size * 0.32)
	block(model, Vector3.new(thick, height, thick), base * CFrame.new(0, height / 2, 0), bark, STUDDED)
	for branch = 1, 3 do
		local angle = branch / 3 * math.pi * 2 + random()
		local reach = size * between(random, 0.8, 1.3)
		local turn = base * CFrame.new(0, height * between(random, 0.7, 0.95), 0) * CFrame.Angles(0, angle, 0)
		block(
			model,
			Vector3.new(thick * 0.6, thick * 0.6, reach),
			turn * CFrame.Angles(0.6, 0, 0) * CFrame.new(0, 0, -reach / 2),
			bark,
			{ collide = false }
		)
		local tip = turn * CFrame.Angles(0.6, 0, 0) * CFrame.new(0, 0, -reach)
		local clump = size * between(random, 0.8, 1.15)
		block(
			model,
			Vector3.new(clump * 1.3, clump, clump * 1.3),
			CFrame.new(tip.Position) * CFrame.new(0, clump * 0.3, 0) * CFrame.Angles(0, random(), 0),
			pick(random, leaves),
			{ material = if branch == 1 then M.Neon else M.Plastic, studs = true, collide = false }
		)
	end
	local crown = size * between(random, 1, 1.3)
	block(
		model,
		Vector3.new(crown * 1.4, crown, crown * 1.4),
		base * CFrame.new(0, height + crown * 0.3, 0) * CFrame.Angles(0, random(), 0),
		pick(random, leaves),
		STUDDED_LOOSE
	)
end

-- A dead, charred tree: a bare trunk with crooked branches.
extras.DeadTree = function(model, base, size, random)
	local bark = { 46, 40, 40 }
	local height = size * between(random, 2, 3)
	local thick = math.max(0.8, size * 0.25)
	local lean = CFrame.Angles((random() - 0.5) * 0.2, 0, (random() - 0.5) * 0.2)
	block(model, Vector3.new(thick, height, thick), base * lean * CFrame.new(0, height / 2, 0), bark)
	for _ = 1, 3 do
		local reach = size * between(random, 0.6, 1.1)
		block(
			model,
			Vector3.new(thick * 0.5, thick * 0.5, reach),
			base
				* lean
				* CFrame.new(0, height * between(random, 0.5, 0.95), 0)
				* CFrame.Angles(0, random() * math.pi * 2, 0)
				* CFrame.Angles(between(random, 0.3, 0.9), 0, 0)
				* CFrame.new(0, 0, -reach / 2),
			bark,
			{ collide = false }
		)
	end
end

-- A vent of grey smoke curling up out of a dark mound of rock.
extras.SmokeVent = function(model, base, size, random)
	local rock = block(
		model,
		Vector3.new(size * 1.4, size * 0.5, size * 1.2),
		base * CFrame.new(0, size * 0.2, 0) * CFrame.Angles(0, random(), 0),
		{ 62, 58, 64 },
		STUDDED
	)
	block(
		model,
		Vector3.new(size * 0.6, 0.3, size * 0.6),
		base * CFrame.new(0, size * 0.46, 0),
		{ 255, 120, 30 },
		{ material = M.Neon, collide = false }
	)
	ObstacleModels.emitter(rock, "Smoke", { 92, 86, 88 }, {
		offset = Vector3.new(0, size * 0.3, 0),
		size = size * 1.2,
		rate = 2,
		speed = 5,
		life = 5,
		lift = 2,
		spread = 12,
	})
end

-- A giant monkey-puzzle tree for the Prehistoric zone: a towering bare trunk with layer on layer of flat green
-- branches at its top, like a stack of umbrellas.
extras.Araucaria = function(model, base, size, random)
	local bark = { 112, 82, 58 }
	local greens = { { 58, 124, 60 }, { 70, 140, 66 } }
	local height = size * between(random, 6, 8)
	local thick = math.max(1.6, size * 0.4)
	block(model, Vector3.new(thick, height, thick), base * CFrame.new(0, height / 2, 0), bark, STUDDED)
	local spread = size * 2.2
	local y = height * 0.72
	for layer = 1, 4 do
		block(
			model,
			Vector3.new(spread, size * 0.45, spread),
			base * CFrame.new(0, y, 0) * CFrame.Angles(0, layer * 0.4, 0),
			greens[layer % 2 + 1],
			STUDDED_LOOSE
		)
		y += size * 0.5
		spread *= 0.72
	end
end

-- Great bones lying where a giant died: a ribcage, half sunk.
extras.Bones = function(model, base, size, random)
	ObstacleModels.build(model, "Ribcage", base, size, size * 0.75, random())
end

-- Seabed props: kelp and stepped rock pillars, as on the runway.
extras.KelpBed = function(model, base, size, random)
	ObstacleModels.build(model, "Kelp", base, size, size, random())
end

----------------------------------------------------------------------------------------------------------------

-- Builds one prop of `kind` standing at `base`, about `size` studs across, into a model of its own in `parent`.
-- Any kind above, or any runway obstacle.
function Props.build(parent: Instance, kind: string, base: CFrame, size: number, random: Random)
	local model = Build.model(parent, kind)
	local extra = extras[kind]
	if extra then
		extra(model, base, size, random)
	else
		ObstacleModels.build(model, kind, base, size, size * 0.9, random())
	end
end

-- Picks one of a list of props, each as likely as its weight.
function Props.pick(random: Random, props: { Prop }): Prop
	local total = 0
	for _, prop in props do
		total += prop.weight
	end
	local target = random() * total
	for _, prop in props do
		target -= prop.weight
		if target < 0 then
			return prop
		end
	end
	return props[#props]
end

return Props
