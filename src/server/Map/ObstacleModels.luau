-- Builds each kind of obstacle out of parts, in the same blocky style as the eggs and pets.
--
-- Every builder fills a Model standing on the ground at `base` (a CFrame on the runway surface, facing down the
-- runway), sized to the obstacle's footprint: `hx` across the runway and `hz` along it, half-widths in studs, as in
-- Shared/Obstacles. What a rider can hit stays inside that footprint up to riding height; only things well above
-- the riders (tree canopies) reach past it. The same builders dress the banks beside the runway with scenery.
--
-- Obstacles that go off now and then (sand geysers, lava vents, flytraps, and the shelved giant clams) carry the parts
-- the client animates (see the client's ObstacleController):
--     Burst   a column that shoots up while the obstacle is active (hidden otherwise), maybe with a PointLight
--     Warn    a ParticleEmitter that puffs while it warns
--     Lid     the clam's top shell (or the flytrap's upper jaw), hinged on the back edge of Shell; open when idle,
--             shut when active

local Build = require(script.Parent.Build)

local block, wedge, ball, column, log = Build.block, Build.wedge, Build.ball, Build.column, Build.log
local shade, vary, between = Build.shade, Build.vary, Build.between

type Random = Build.Random
type Builder = (model: Model, base: CFrame, hx: number, hz: number, random: Random) -> ()

local M = Enum.Material

-- Shared colours.
local BARK = { 108, 76, 50 }
local WOOD_END = { 200, 162, 112 }
local LEAF = { 76, 150, 64 }
local MOSS = { 92, 150, 60 }
local STONE = { 134, 134, 128 }
local BONE = { 236, 226, 202 }
local SAND = { 226, 196, 132 }
local SNOW = { 244, 248, 252 }

local function at(base: CFrame, x: number, y: number, z: number): CFrame
	return base * CFrame.new(x, y, z)
end

-- A small random tilt and turn, for rocks.
local function tumble(random: Random, tilt: number, turn: number): CFrame
	return CFrame.Angles((random() * 2 - 1) * tilt, (random() * 2 - 1) * turn, (random() * 2 - 1) * tilt)
end

local function emitter(parent: BasePart, name: string, color: { number }, options: { [string]: any }): ParticleEmitter
	local attachment = Instance.new("Attachment")
	attachment.Name = name .. "Point"
	attachment.Position = options.offset or Vector3.zero
	attachment.Parent = parent
	local particles = Instance.new("ParticleEmitter")
	particles.Name = name
	particles.Texture = "rbxasset://textures/particles/smoke_main.dds"
	particles.Color = ColorSequence.new(Build.color(color))
	particles.LightEmission = options.glow or 0
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, options.size or 1.5),
		NumberSequenceKeypoint.new(1, (options.size or 1.5) * 2.5),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Lifetime = NumberRange.new(options.life or 1, (options.life or 1) * 1.6)
	particles.Rate = options.rate or 12
	particles.Speed = NumberRange.new(options.speed or 4, (options.speed or 4) * 1.6)
	particles.SpreadAngle = Vector2.new(options.spread or 25, options.spread or 25)
	particles.Acceleration = Vector3.new(0, options.lift or 2, 0)
	particles.EmissionDirection = Enum.NormalId.Top
	particles.Enabled = options.enabled ~= false
	particles.Parent = attachment
	return particles
end

local function glow(parent: BasePart, color: { number }, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = Build.color(color)
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

-- A toadstool: a stem and a stepped red cap with white spots.
local function toadstool(model: Model, base: CFrame, size: number, random: Random)
	local stemHeight = size * 1.4
	column(model, size * 0.5, stemHeight, base, { 240, 230, 206 }, { collide = false })
	local cap = vary(random, { 214, 48, 46 }, 0.08)
	block(model, Vector3.new(size * 1.5, size * 0.45, size * 1.5), at(base, 0, stemHeight, 0), cap)
	block(model, Vector3.new(size * 1.05, size * 0.4, size * 1.05), at(base, 0, stemHeight + size * 0.4, 0), cap)
	for index = 1, 4 do
		local angle = index * math.pi / 2 + random()
		block(
			model,
			Vector3.new(size * 0.22, size * 0.12, size * 0.22),
			at(base, math.cos(angle) * size * 0.45, stemHeight + size * 0.62, math.sin(angle) * size * 0.45),
			{ 252, 250, 244 },
			{ collide = false }
		)
	end
end

-- A blocky boulder from three tumbled stones, with something growing on top.
local function boulder(model: Model, base: CFrame, hx: number, hz: number, random: Random, rock, top, topMaterial)
	local height = math.min(hx, hz) * 1.45
	local main = vary(random, rock, 0.06)
	local stones = {
		{ Vector3.new(hx * 1.25, height * 0.8, hz * 1.3), Vector3.new(-hx * 0.08, height * 0.36, 0), 0 },
		{ Vector3.new(hx * 0.95, height * 0.7, hz * 0.95), Vector3.new(hx * 0.32, height * 0.68, -hz * 0.12), 0.08 },
		{ Vector3.new(hx * 0.75, height * 0.55, hz * 0.8), Vector3.new(-hx * 0.5, height * 0.28, hz * 0.38), -0.1 },
		{ Vector3.new(hx * 0.6, height * 0.45, hz * 0.6), Vector3.new(hx * 0.55, height * 0.22, hz * 0.45), -0.04 },
		{ Vector3.new(hx * 0.55, height * 0.4, hz * 0.55), Vector3.new(-hx * 0.2, height * 0.95, hz * 0.1), 0.12 },
	}
	for _, stone in stones do
		block(
			model,
			stone[1],
			at(base, stone[2].X, stone[2].Y, stone[2].Z) * tumble(random, 0.2, 0.6),
			shade(main, stone[3]),
			{ material = M.Slate }
		)
	end
	if top then
		block(
			model,
			Vector3.new(hx * 0.85, 0.5, hz * 0.8),
			at(base, hx * 0.2, height * 1.06, -hz * 0.08) * tumble(random, 0.05, 0.4),
			vary(random, top, 0.06),
			{ material = topMaterial or M.Grass, collide = false }
		)
		block(
			model,
			Vector3.new(hx * 0.5, 0.45, hz * 0.45),
			at(base, -hx * 0.25, height * 1.16, hz * 0.12) * tumble(random, 0.05, 0.4),
			shade(vary(random, top, 0.06), 0.08),
			{ material = topMaterial or M.Grass, collide = false }
		)
	end
	return height
end

-- A tumbleweed-like ball of crossed twigs.
local function twigBall(model: Model, center: CFrame, radius: number, random: Random, color)
	for _ = 1, 20 do
		block(
			model,
			Vector3.new(0.32, 0.32, radius * 2 * between(random, 0.8, 1)),
			center * CFrame.Angles(random() * math.pi, random() * math.pi, random() * math.pi),
			vary(random, color, 0.14),
			{ collide = false }
		)
	end
	ball(model, radius * 1.3, center.Position, shade(color, -0.2), { transparency = 0.35, collide = true })
end

local builders: { [string]: Builder } = {}

----------------------------------------------------------------------------------------------------------------
-- Forest

builders.Log = function(model, base, hx, hz, random)
	local diameter = hz * 2
	local bark = vary(random, BARK, 0.08)
	local center = at(base, 0, diameter / 2, 0)
	log(model, diameter, hx * 2 - 0.5, center, bark, { material = M.Wood })
	for _, side in { -1, 1 } do
		log(model, diameter * 0.86, 0.5, center * CFrame.new(side * (hx - 0.3), 0, 0), WOOD_END, { material = M.Wood })
		log(model, diameter * 0.42, 0.62, center * CFrame.new(side * (hx - 0.28), 0, 0), shade(WOOD_END, -0.18))
	end
	-- Moss along the top, a broken-off branch, and a toadstool.
	block(
		model,
		Vector3.new(hx * 0.9, 0.45, diameter * 0.45),
		at(base, (random() - 0.5) * hx * 0.5, diameter - 0.05, 0),
		vary(random, MOSS, 0.06),
		{ material = M.Grass, collide = false }
	)
	block(
		model,
		Vector3.new(0.7, 2.6, 0.7),
		at(base, hx * between(random, -0.5, 0.5), diameter + 0.9, 0) * CFrame.Angles(0, 0, -0.55),
		bark,
		{ material = M.Wood }
	)
	toadstool(model, at(base, hx * between(random, -0.6, 0.6), diameter - 0.2, 0), 0.7, random)
end

builders.Boulder = function(model, base, hx, hz, random)
	boulder(model, base, hx, hz, random, STONE, MOSS)
end

builders.Stump = function(model, base, hx, _hz, random)
	local diameter = hx * 1.55
	local height = between(random, 2.4, 3.6)
	local bark = vary(random, BARK, 0.08)
	column(model, diameter, height, base, bark, { material = M.Wood })
	column(model, diameter * 0.9, 0.3, at(base, 0, height, 0), WOOD_END, { material = M.Wood, collide = false })
	column(model, diameter * 0.5, 0.36, at(base, 0, height, 0), shade(WOOD_END, -0.15), { collide = false })
	-- Roots spreading out at the foot.
	for index = 1, 4 do
		local angle = index * math.pi / 2 + random() * 0.6
		local root = CFrame.new(math.cos(angle) * diameter * 0.55, 0.6, math.sin(angle) * diameter * 0.55)
		block(
			model,
			Vector3.new(1, 1.2, (hx - diameter * 0.45) * 2),
			base * root * CFrame.Angles(0, -angle + math.pi / 2, 0),
			shade(bark, -0.08),
			{ material = M.Wood, collide = false }
		)
	end
	toadstool(model, at(base, diameter * 0.45, 0, -diameter * 0.3), 0.6, random)
end

builders.Oak = function(model, base, hx, _hz, random)
	local trunk = hx * 1.5
	local height = between(random, 30, 36)
	local bark = vary(random, BARK, 0.08)
	block(model, Vector3.new(trunk, height, trunk), at(base, 0, height / 2, 0), bark, { material = M.Wood })
	-- Root flare.
	for _, side in { -1, 1 } do
		wedge(
			model,
			Vector3.new(trunk * 0.6, 2.4, hx - trunk / 2 + 0.1),
			-- Full height against the trunk, sloping away from it.
			at(base, 0, 1.2, side * (trunk / 2 + (hx - trunk / 2) / 2))
				* CFrame.Angles(0, if side > 0 then math.pi else 0, 0),
			shade(bark, -0.06),
			{ material = M.Wood, collide = false }
		)
	end
	-- Branches up into a big blocky canopy, well above anyone riding past.
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(1.4, 9, 1.4),
			at(base, side * 3, height - 3, 0) * CFrame.Angles(0, 0, side * -0.6),
			bark,
			{ material = M.Wood, collide = false }
		)
	end
	local leaf = vary(random, LEAF, 0.07)
	local width = between(random, 18, 23)
	local canopy = {
		{ Vector3.new(width, 7, width * 0.9), Vector3.new(0, height + 3, 0), 0 },
		{ Vector3.new(width * 0.75, 6, width * 0.8), Vector3.new(width * 0.12, height + 8.5, -width * 0.08), 0.12 },
		{ Vector3.new(width * 0.5, 4.5, width * 0.5), Vector3.new(-width * 0.06, height + 12.5, width * 0.05), -0.1 },
		{ Vector3.new(width * 0.55, 5, width * 0.5), Vector3.new(-width * 0.36, height + 1.5, width * 0.22), 0.08 },
		{ Vector3.new(width * 0.5, 4.5, width * 0.55), Vector3.new(width * 0.34, height + 0.8, -width * 0.3), -0.06 },
	}
	for index, piece in canopy do
		block(
			model,
			piece[1],
			at(base, piece[2].X, piece[2].Y, piece[2].Z) * CFrame.Angles(0, (random() - 0.5) * 0.5, 0),
			shade(leaf, piece[3] + (index % 2) * 0.03),
			{ material = M.Grass, collide = false }
		)
	end
	-- A few apples.
	for _ = 1, 4 do
		ball(
			model,
			0.9,
			(at(base, (random() - 0.5) * width * 0.8, height - 0.4, (random() - 0.5) * width * 0.7)).Position,
			{ 220, 52, 44 },
			{ collide = false }
		)
	end
end

builders.Bush = function(model, base, hx, hz, random)
	local leaf = vary(random, { 70, 146, 58 }, 0.06)
	local puffs = {
		{ 0, 0, hx * 1.25 },
		{ -hx * 0.45, -hz * 0.2, hx * 1.0 },
		{ hx * 0.45, hz * 0.15, hx * 1.05 },
		{ 0, hz * 0.35, hx * 0.85 },
	}
	for index, puff in puffs do
		local diameter = puff[3]
		ball(
			model,
			diameter,
			(at(base, puff[1], diameter * 0.42 + (if index == 1 then 0.6 else 0), puff[2])).Position,
			shade(leaf, (index - 2) * 0.05),
			{ material = M.Grass }
		)
	end
	-- Berries.
	for _ = 1, 6 do
		local angle = random() * math.pi * 2
		ball(
			model,
			0.55,
			(at(base, math.cos(angle) * hx * 0.6, between(random, 1.2, hx * 1.1), math.sin(angle) * hz * 0.6)).Position,
			Build.pick(random, { { 210, 40, 70 }, { 90, 60, 200 } }),
			{ collide = false }
		)
	end
end

builders.Toadstools = function(model, base, hx, hz, random)
	toadstool(model, base, hx * 0.62, random)
	toadstool(model, at(base, -hx * 0.55, 0, hz * 0.45), hx * 0.38, random)
	toadstool(model, at(base, hx * 0.5, 0, -hz * 0.5), hx * 0.3, random)
	block(
		model,
		Vector3.new(hx * 1.8, 0.3, hz * 1.8),
		at(base, 0, 0.15, 0),
		vary(random, MOSS, 0.05),
		{ material = M.Grass, collide = false }
	)
end

----------------------------------------------------------------------------------------------------------------
-- Desert

builders.Cactus = function(model, base, hx, _hz, random)
	local green = vary(random, { 82, 156, 80 }, 0.07)
	local height = between(random, 9, 14)
	local trunk = 2.3
	block(model, Vector3.new(trunk, height, trunk), at(base, 0, height / 2, 0), green, { material = M.Grass })
	block(model, Vector3.new(trunk * 0.75, 0.8, trunk * 0.75), at(base, 0, height + 0.4, 0), shade(green, 0.08))
	-- Ribs down two faces.
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(0.3, height * 0.95, 0.3),
			at(base, side * 0.55, height / 2, -trunk / 2 - 0.05),
			shade(green, -0.15),
			{ collide = false }
		)
	end
	-- Arms, kept inside the footprint.
	local reach = hx - 0.75
	for _, side in { -1, 1 } do
		if side < 0 or random() < 0.7 then
			local armY = height * between(random, 0.35, 0.55)
			block(model, Vector3.new(reach, 1.3, 1.3), at(base, side * reach / 2, armY, 0), green)
			local armHeight = between(random, 2.5, 4.5)
			block(model, Vector3.new(1.4, armHeight, 1.4), at(base, side * reach, armY + armHeight / 2, 0), green)
			block(model, Vector3.new(1, 0.5, 1), at(base, side * reach, armY + armHeight + 0.25, 0), shade(green, 0.08))
		end
	end
	block(model, Vector3.new(0.8, 0.6, 0.8), at(base, 0, height + 1.1, 0), { 250, 120, 170 }, { collide = false })
end

builders.Sandstone = function(model, base, hx, hz, random)
	local bands = { { 214, 152, 96 }, { 196, 130, 82 }, { 226, 172, 112 }, { 186, 120, 76 } }
	local y = 0
	local width, depth = hx * 1.9, hz * 1.9
	for index = 1, 4 do
		local height = between(random, 2.2, 3.6)
		block(
			model,
			Vector3.new(width, height, depth),
			at(base, (random() - 0.5) * 0.8, y + height / 2, (random() - 0.5) * 0.8)
				* CFrame.Angles(0, (random() - 0.5) * 0.25, 0),
			vary(random, bands[index], 0.04),
			{ material = M.Sandstone }
		)
		y += height
		width *= between(random, 0.72, 0.86)
		depth *= between(random, 0.72, 0.86)
	end
	block(
		model,
		Vector3.new(width * 1.5, 1.4, depth * 1.5),
		at(base, (random() - 0.5) * 0.6, y + 0.7, (random() - 0.5) * 0.6) * CFrame.Angles(0, random(), 0.06),
		{ 150, 92, 62 },
		{ material = M.Sandstone }
	)
	for _ = 1, 3 do
		local angle = random() * math.pi * 2
		block(
			model,
			Vector3.one * between(random, 0.9, 1.6),
			at(base, math.cos(angle) * hx * 0.9, 0.5, math.sin(angle) * hz * 0.9) * tumble(random, 0.5, 1),
			bands[2],
			{ material = M.Sandstone, collide = false }
		)
	end
end

builders.Tumbleweed = function(model, base, hx, _hz, random)
	twigBall(model, at(base, 0, hx * 0.95, 0), hx * 0.95, random, { 168, 128, 76 })
end

builders.SandGeyser = function(model, base, hx, _hz, random)
	column(model, hx * 2, 0.35, base, shade(SAND, -0.12), { material = M.Sand, collide = false })
	column(model, hx * 1.2, 0.45, base, shade(SAND, -0.25), { material = M.Sand, collide = false })
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2 + random() * 0.4
		block(
			model,
			Vector3.new(1.1, between(random, 0.6, 1.2), 1.1),
			at(base, math.cos(angle) * hx * 0.85, 0.4, math.sin(angle) * hx * 0.85) * tumble(random, 0.3, 1),
			vary(random, { 200, 160, 104 }, 0.08),
			{ material = M.Sandstone, collide = false }
		)
	end
	local vent = block(model, Vector3.new(1, 0.2, 1), at(base, 0, 0.3, 0), shade(SAND, -0.3), { collide = false })
	vent.Name = "Vent"
	emitter(vent, "Warn", SAND, { size = 1.2, rate = 22, speed = 6, spread = 30, life = 0.8, enabled = false })
	local burst = column(model, hx * 1.25, 20, base, { 232, 204, 146 }, { material = M.Sand, collide = false })
	burst.Name = "Burst"
	burst.Transparency = 1
end

builders.Skull = function(model, base, hx, hz, random)
	local bone = vary(random, BONE, 0.04)
	local turn = base * CFrame.Angles(0, (random() - 0.5) * 0.6, 0)
	block(model, Vector3.new(hx * 0.9, 2.2, hz * 0.9), at(turn, 0, 1.1, hz * 0.15), bone)
	block(model, Vector3.new(hx * 0.6, 1.6, hz * 0.8), at(turn, 0, 0.8, -hz * 0.55), bone)
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(0.6, 0.6, 0.3),
			at(turn, side * hx * 0.25, 1.5, -hz * 0.31),
			{ 62, 50, 40 },
			{ collide = false }
		)
		-- Horns curving out and up.
		block(
			model,
			Vector3.new(hx * 0.55, 0.6, 0.6),
			at(turn, side * hx * 0.62, 2.1, hz * 0.3) * CFrame.Angles(0, 0, side * 0.3),
			shade(bone, -0.08),
			{ collide = false }
		)
		block(
			model,
			Vector3.new(0.5, 1.4, 0.5),
			at(turn, side * hx * 0.86, 2.8, hz * 0.3),
			shade(bone, -0.12),
			{ collide = false }
		)
	end
end

----------------------------------------------------------------------------------------------------------------
-- Snow

-- A snowy pine is frosted almost white all over, like the owner's Snow reference (23 Nov 2026; it was dark green
-- under white caps), in studded plastic.
local function pine(model: Model, base: CFrame, hx: number, random: Random, tiers: number, snowy: boolean)
	local needle = if snowy then vary(random, { 196, 220, 230 }, 0.03) else vary(random, { 38, 96, 70 }, 0.06)
	local needles = if snowy then { material = M.Plastic, studs = true } else { material = M.Grass }
	local trunkHeight = 3
	column(model, 1.6, trunkHeight + 2, base, BARK, { material = M.Wood })
	local y = trunkHeight
	for tier = 0, tiers - 1 do
		local width = hx * 2 * (1 - tier * 0.17)
		local height = 3.6
		-- The two lowest tiers are square to the runway, so they stay inside the footprint.
		local turn = if tier >= 2 then CFrame.Angles(0, (tier % 2) * math.pi / 4, 0) else CFrame.identity
		block(
			model,
			Vector3.new(width, height, width),
			at(base, 0, y + height / 2, 0) * turn,
			shade(needle, tier * 0.025),
			needles
		)
		if snowy then
			block(
				model,
				Vector3.new(width * 0.78, 0.6, width * 0.78),
				at(base, 0, y + height + 0.3, 0) * turn,
				SNOW,
				{ material = M.Plastic, studs = true, collide = false }
			)
		end
		y += height * 0.92
	end
	block(model, Vector3.new(1.2, 2, 1.2), at(base, 0, y + 1, 0), if snowy then SNOW else needle, { collide = false })
end

builders.Pine = function(model, base, hx, _hz, random)
	pine(model, base, hx, random, 5, true)
end

builders.IceBoulder = function(model, base, hx, hz, random)
	local ice = vary(random, { 150, 204, 240 }, 0.05)
	local height = math.min(hx, hz) * 1.1
	block(
		model,
		Vector3.new(hx * 1.7, height, hz * 1.6),
		at(base, 0, height * 0.45, 0) * tumble(random, 0.08, 0.3),
		shade(ice, -0.12),
		{ material = M.Ice, reflectance = 0.1 }
	)
	block(
		model,
		Vector3.new(hx * 1.5, 0.8, hz * 1.4),
		at(base, 0, height * 0.98, 0) * tumble(random, 0.05, 0.3),
		SNOW,
		{ material = M.Snow, collide = false }
	)
	-- Shards of clear ice standing up out of it.
	for index = 1, 4 do
		local tall = between(random, 3, 7)
		local thick = between(random, 1.1, 1.8)
		local angle = index * math.pi / 2 + random()
		block(
			model,
			Vector3.new(thick, tall, thick),
			at(base, math.cos(angle) * hx * 0.45, height * 0.7 + tall * 0.35, math.sin(angle) * hz * 0.45)
				* CFrame.Angles(math.sin(angle) * 0.35, random() * 3, -math.cos(angle) * 0.35),
			shade(ice, 0.12),
			{ material = M.Ice, transparency = 0.15, reflectance = 0.15 }
		)
	end
end

builders.Snowdrift = function(model, base, hx, hz, random)
	-- Sloping off at the front and back, like snow blown into a bank.
	for _, side in { -1, 1 } do
		wedge(
			model,
			Vector3.new(hx * 1.7, 2.6, hz * 0.55),
			at(base, 0, 1.3, side * hz * 0.72) * CFrame.Angles(0, if side > 0 then 0 else math.pi, 0),
			{ 232, 240, 250 },
			{ material = M.Snow }
		)
	end
	local layers = { { 1.95, 2.2, 1.2 }, { 1.45, 1.8, 0.95 }, { 0.8, 1.3, 0.6 } }
	local y = 0
	for index, layer in layers do
		block(
			model,
			Vector3.new(hx * layer[1], layer[2], hz * layer[3]),
			at(base, (random() - 0.5) * hx * 0.3, y + layer[2] / 2, (random() - 0.5) * 0.5),
			shade({ 236, 244, 252 }, -0.03 * (3 - index)),
			{ material = M.Snow }
		)
		y += layer[2] * 0.9
	end
	-- Something half-buried: a red sled.
	if random() < 0.5 then
		wedge(
			model,
			Vector3.new(2, 1, 3.2),
			at(base, hx * 0.55, 1.6, -hz * 0.1) * CFrame.Angles(0.3, 0.5, 0),
			{ 200, 50, 50 },
			{ collide = false }
		)
	end
end

builders.Snowman = function(model, base, hx, hz, random)
	local size = math.min(hx, hz) * 1.85
	local white = { 248, 250, 255 }
	ball(model, size, (at(base, 0, size * 0.45, 0)).Position, white, { material = M.Snow })
	ball(model, size * 0.75, (at(base, 0, size * 1.15, 0)).Position, white, { material = M.Snow })
	local headY = size * 1.7
	ball(model, size * 0.55, (at(base, 0, headY, 0)).Position, white, { material = M.Snow })
	-- Facing up the runway, at whoever is coming.
	wedge(
		model,
		Vector3.new(0.45, 0.45, size * 0.4),
		at(base, 0, headY, -size * 0.38),
		{ 245, 130, 30 },
		{ collide = false }
	)
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(0.35, 0.35, 0.2),
			at(base, side * size * 0.11, headY + size * 0.08, -size * 0.27),
			{ 30, 30, 34 },
			{ collide = false }
		)
		block(
			model,
			Vector3.new(size * 0.7, 0.25, 0.25),
			at(base, side * size * 0.6, size * 1.25, 0) * CFrame.Angles(0, 0, side * 0.5),
			BARK,
			{ collide = false }
		)
	end
	for index = 0, 2 do
		block(
			model,
			Vector3.new(0.35, 0.35, 0.2),
			at(base, 0, size * (0.95 + index * 0.17), -size * 0.37),
			{ 30, 30, 34 },
			{ collide = false }
		)
	end
	local scarf = vary(random, { 210, 50, 60 }, 0.1)
	block(
		model,
		Vector3.new(size * 0.55, 0.5, size * 0.55),
		at(base, 0, headY - size * 0.25, 0),
		scarf,
		{ collide = false }
	)
	block(
		model,
		Vector3.new(0.5, 1.4, 0.3),
		at(base, size * 0.18, headY - size * 0.45, -size * 0.28),
		scarf,
		{ collide = false }
	)
	column(model, size * 0.5, 0.2, at(base, 0, headY + size * 0.22, 0), { 30, 30, 34 }, { collide = false })
	column(model, size * 0.34, size * 0.4, at(base, 0, headY + size * 0.22, 0), { 30, 30, 34 }, { collide = false })
end

----------------------------------------------------------------------------------------------------------------
-- Jungle

local JUNGLE_LEAF = { 52, 138, 56 }
local JUNGLE_DARK = { 34, 100, 44 }
local BAMBOO = { 156, 186, 74 }
local MUD = { 94, 68, 46 }
local RUIN_STONE = { 126, 132, 114 }
local VINE = { 46, 112, 48 }

-- A big flat leaf from `root`, `length` long and `width` across, turned `angle` round the vertical and tipped
-- `lean` down from upright, with a pale rib down its middle.
local function bigLeaf(
	model: Model,
	root: CFrame,
	angle: number,
	lean: number,
	length: number,
	width: number,
	color: { number }
)
	local frame = root * CFrame.Angles(0, angle, 0) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 0, -length / 2)
	block(model, Vector3.new(width, 0.3, length), frame, color, { material = M.Grass, collide = false })
	block(
		model,
		Vector3.new(0.25, 0.35, length * 0.92),
		frame * CFrame.new(0, 0.05, 0),
		shade(color, 0.25),
		{ material = M.Grass, collide = false }
	)
end

-- A vine hanging straight down from `top` for `length` studs, with a leaf every few studs.
local function vine(model: Model, top: CFrame, length: number, random: Random)
	block(
		model,
		Vector3.new(0.35, length, 0.35),
		top * CFrame.new(0, -length / 2, 0),
		vary(random, VINE, 0.08),
		{ material = M.Grass, collide = false }
	)
	local y = -1.5
	while y > -length + 0.5 do
		block(
			model,
			Vector3.new(0.9, 0.2, 0.6),
			top * CFrame.new(0.3, y, 0) * CFrame.Angles(0, random() * math.pi, 0.4),
			vary(random, JUNGLE_LEAF, 0.08),
			{ material = M.Grass, collide = false }
		)
		y -= between(random, 1.6, 2.6)
	end
end

-- Giant elephant-ear leaves, fanning out from a clump of stems.
builders.GiantLeaves = function(model, base, hx, hz, random)
	local reach = math.min(hx, hz)
	block(model, Vector3.new(1.6, 1.4, 1.6), at(base, 0, 0.7, 0), vary(random, JUNGLE_DARK, 0.06), {
		material = M.Grass,
	})
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2 + random() * 0.5
		local height = between(random, 1.8, 4.2)
		local stem = at(base, 0, 0, 0) * CFrame.Angles(0, angle, 0)
		block(
			model,
			Vector3.new(0.3, height, 0.3),
			stem * CFrame.new(0, height / 2, -0.4) * CFrame.Angles(-0.25, 0, 0),
			{ 86, 150, 70 },
			{ collide = false }
		)
		bigLeaf(
			model,
			stem * CFrame.new(0, height, -0.8),
			0,
			between(random, 0.9, 1.25),
			reach * between(random, 1.05, 1.35),
			reach * between(random, 0.6, 0.8),
			vary(random, if index % 2 == 0 then JUNGLE_LEAF else JUNGLE_DARK, 0.06)
		)
	end
end

-- A thicket of tall bamboo: green poles ringed at every joint, sprays of thin leaves high up.
builders.Bamboo = function(model, base, hx, hz, random)
	for _ = 1, 9 do
		local x, z = (random() - 0.5) * hx * 1.5, (random() - 0.5) * hz * 1.5
		local height = between(random, 14, 24)
		local thick = between(random, 0.8, 1.2)
		local green = vary(random, BAMBOO, 0.08)
		local tilt = CFrame.Angles((random() - 0.5) * 0.12, 0, (random() - 0.5) * 0.12)
		local foot = at(base, x, 0, z) * tilt
		column(model, thick, height, foot, green, { material = M.Wood })
		local y = between(random, 2, 3)
		while y < height - 1 do
			column(model, thick * 1.18, 0.3, foot * CFrame.new(0, y, 0), shade(green, -0.18), {
				material = M.Wood,
				collide = false,
			})
			y += between(random, 2.6, 3.4)
		end
		for _ = 1, 3 do
			local at2 = foot * CFrame.new(0, height * between(random, 0.7, 0.98), 0)
			bigLeaf(
				model,
				at2,
				random() * math.pi * 2,
				between(random, 1.1, 1.5),
				3,
				0.7,
				vary(random, JUNGLE_LEAF, 0.08)
			)
		end
	end
end

-- A tall jungle tree: a smooth pale trunk on great buttress roots, a wide canopy high above in layers, and vines
-- hanging from it (ending well above anyone riding past).
builders.JungleTree = function(model, base, hx, hz, random)
	local radius = math.min(hx, hz) * 0.42
	local height = between(random, 26, 34)
	local bark = vary(random, { 156, 140, 112 }, 0.06)
	column(model, radius * 2, height, base, bark, { material = M.Wood })
	-- Buttress roots: thin fins flaring out from the trunk down to the ground.
	for index = 1, 5 do
		local angle = (index + random() * 0.4) / 5 * math.pi * 2
		local out = math.min(hx, hz) - radius
		local tall = between(random, 5, 8)
		wedge(
			model,
			Vector3.new(0.8, tall, out + 0.6),
			base * CFrame.Angles(0, angle, 0) * CFrame.new(0, tall / 2 - 0.2, -(radius + out / 2 - 0.3)),
			shade(bark, -0.08),
			{ material = M.Wood }
		)
	end
	-- The canopy: wide slabs of leaves, each layer smaller and higher.
	local width = between(random, 16, 22)
	local y = height - 2
	for layer = 1, 3 do
		local slab = width * (1 - 0.25 * (layer - 1))
		block(
			model,
			Vector3.new(slab, 2.6, slab * between(random, 0.8, 1)),
			at(base, (random() - 0.5) * 2, y, (random() - 0.5) * 2) * CFrame.Angles(0, random() * math.pi, 0),
			vary(random, if layer % 2 == 0 then JUNGLE_LEAF else JUNGLE_DARK, 0.05),
			{ material = M.Grass, collide = false }
		)
		y += 2.2
	end
	-- Branches reaching out under the canopy, and vines hanging from its rim.
	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2 + random()
		block(
			model,
			Vector3.new(0.9, 0.9, width * 0.4),
			base * CFrame.Angles(0, angle, 0) * CFrame.new(0, height - 4, -width * 0.2) * CFrame.Angles(0.35, 0, 0),
			bark,
			{ material = M.Wood, collide = false }
		)
	end
	for _ = 1, 7 do
		local angle = random() * math.pi * 2
		local out = width * between(random, 0.25, 0.45)
		local hang = between(random, 4, height - 20)
		vine(model, at(base, math.cos(angle) * out, height - 3.3, math.sin(angle) * out), hang, random)
	end
end

-- A pool of thick brown mud, a few bubbles in it, clods round its rim and reeds at one end.
builders.MudPit = function(model, base, hx, hz, random)
	block(
		model,
		Vector3.new(hx * 1.85, 0.3, hz * 1.85),
		at(base, 0, 0.12, 0),
		vary(random, MUD, 0.04),
		{ material = M.Mud, collide = false }
	)
	for _ = 1, 6 do
		ball(
			model,
			between(random, 0.6, 1.4),
			(at(base, (random() - 0.5) * hx * 1.4, 0.25, (random() - 0.5) * hz * 1.4)).Position,
			shade(MUD, 0.12),
			{ material = M.Mud, collide = false }
		)
	end
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		block(
			model,
			Vector3.new(between(random, 2, 3.2), between(random, 0.5, 1.1), between(random, 1.4, 2)),
			at(base, math.cos(angle) * hx, 0.3, math.sin(angle) * hz) * CFrame.Angles(0, -angle, 0),
			vary(random, shade(MUD, -0.12), 0.08),
			{ material = M.Mud, collide = false }
		)
	end
	for _ = 1, 5 do
		local x, z = hx * between(random, 0.55, 0.85), (random() - 0.5) * hz
		local tall = between(random, 2, 4)
		block(
			model,
			Vector3.new(0.25, tall, 0.25),
			at(base, x, tall / 2, z) * CFrame.Angles((random() - 0.5) * 0.3, 0, (random() - 0.5) * 0.3),
			{ 104, 150, 70 },
			{ collide = false }
		)
	end
end

-- A giant flytrap: a rosette of leaves, its jaw lying open on the ground, lined with spines and red inside. It snaps
-- shut now and then (the client swings its Lid down onto its Shell, like the giant clam's).
builders.Flytrap = function(model, base, hx, hz, random)
	local green = vary(random, { 92, 168, 64 }, 0.05)
	local width, depth = hx * 1.8, hz * 1.75
	for index = 1, 6 do
		bigLeaf(
			model,
			at(base, 0, 0.3, 0),
			index / 6 * math.pi * 2 + random() * 0.3,
			1.45,
			math.min(hx, hz) * 1.05,
			1.6,
			vary(random, JUNGLE_DARK, 0.06)
		)
	end
	local shell = block(model, Vector3.new(width, 1.6, depth), at(base, 0, 0.8, 0), green, { material = M.Grass })
	shell.Name = "Shell"
	block(
		model,
		Vector3.new(width * 0.84, 0.3, depth * 0.84),
		at(base, 0, 1.65, 0),
		{ 214, 54, 64 },
		{ material = M.SmoothPlastic, collide = false }
	)
	-- Spines round the rim of the open jaw.
	local count = 7
	for index = 0, count - 1 do
		local x = (index / (count - 1) - 0.5) * width * 0.9
		for _, z in { -depth / 2 + 0.2, depth / 2 - 0.2 } do
			wedge(model, Vector3.new(0.35, 1.8, 0.35), at(base, x, 2.4, z), { 236, 236, 190 }, { collide = false })
		end
	end
	local lid =
		block(model, Vector3.new(width, 1.2, depth), at(base, 0, 2.2, 0), shade(green, 0.08), { material = M.Grass })
	lid.Name = "Lid"
	-- Open, hinged on the back edge of the jaw; the client snaps it shut when the flytrap goes off.
	local hinge = shell.CFrame * CFrame.new(0, 0.8, depth / 2)
	lid.CFrame = hinge * CFrame.Angles(math.rad(60), 0, 0) * CFrame.new(0, 0.6, -depth / 2)
end

----------------------------------------------------------------------------------------------------------------
-- Ocean

local CORAL = { { 250, 110, 140 }, { 250, 160, 80 }, { 170, 100, 210 }, { 80, 200, 190 }, { 250, 220, 90 } }

builders.Coral = function(model, base, hx, hz, random)
	for _ = 1, 7 do
		local color = Build.pick(random, CORAL)
		local x, z = (random() - 0.5) * hx * 1.5, (random() - 0.5) * hz * 1.5
		local height = between(random, 1.8, 5.5)
		local thick = between(random, 0.7, 1.2)
		block(
			model,
			Vector3.new(thick, height, thick),
			at(base, x, height / 2, z) * CFrame.Angles((random() - 0.5) * 0.4, 0, (random() - 0.5) * 0.4),
			color,
			{ material = M.Pebble }
		)
		ball(model, thick * 1.35, (at(base, x, height, z)).Position, shade(color, 0.12), { collide = false })
	end
	ball(
		model,
		hx * 0.9,
		(at(base, -hx * 0.3, hx * 0.3, hz * 0.3)).Position,
		Build.pick(random, CORAL),
		{ material = M.Pebble }
	)
	-- A sea fan.
	block(
		model,
		Vector3.new(hx * 0.9, hx * 0.9, 0.25),
		at(base, hx * 0.3, hx * 0.5, -hz * 0.2) * CFrame.Angles(0, 0.4, 0),
		{ 180, 90, 200 },
		{ material = M.Fabric, collide = false }
	)
end

local function starfish(model: Model, center: CFrame, size: number)
	for index = 0, 4 do
		block(
			model,
			Vector3.new(0.5, 0.25, size),
			center * CFrame.Angles(0, index * math.pi * 2 / 5, 0) * CFrame.new(0, 0, size / 2),
			{ 250, 120, 60 },
			{ collide = false }
		)
	end
end

-- A stepped pillar of blue-grey sea rock, like the owner's Ocean reference (23 Nov 2026; it was a tumbled boulder):
-- great studded blocks narrowing as they climb, barnacles and weed on them and a starfish on top.
builders.SeaRock = function(model, base, hx, hz, random)
	local rock = { { 74, 106, 138 }, { 62, 92, 124 } }
	local width, depth = hx * 1.9, hz * 1.9
	local height = 0
	for layer = 1, 3 do
		local tall = between(random, 3.4, 4.6) * (1 + 0.15 * (layer - 1)) * math.max(1, hx / 5)
		block(
			model,
			Vector3.new(width, tall, depth),
			at(base, (random() - 0.5) * 0.6, height + tall / 2, (random() - 0.5) * 0.6)
				* CFrame.Angles(0, (random() - 0.5) * 0.2, 0),
			vary(random, rock[layer % 2 + 1], 0.03),
			{ material = M.Plastic, studs = true }
		)
		height += tall
		width *= between(random, 0.68, 0.78)
		depth *= between(random, 0.68, 0.78)
	end
	for _ = 1, 6 do
		local angle = random() * math.pi * 2
		ball(
			model,
			between(random, 0.5, 0.9),
			(at(base, math.cos(angle) * hx * 0.6, between(random, 0.6, height * 0.9), math.sin(angle) * hz * 0.75)).Position,
			{ 236, 232, 220 },
			{ collide = false }
		)
	end
	for _ = 1, 3 do
		local x = (random() - 0.5) * hx * 1.6
		local tall = between(random, 3, 6)
		block(
			model,
			Vector3.new(0.35, tall, 0.35),
			at(base, x, tall / 2, -hz * 0.8) * CFrame.Angles((random() - 0.5) * 0.3, 0, (random() - 0.5) * 0.3),
			{ 60, 150, 80 },
			{ collide = false }
		)
	end
	starfish(model, at(base, hx * 0.2, height * 0.95, -hz * 0.2), 1.2)
end

builders.GiantClam = function(model, base, hx, hz, random)
	local shell = vary(random, { 160, 128, 204 }, 0.05)
	local width, depth = hx * 1.95, hz * 1.95
	local shellPart = block(model, Vector3.new(width, 1.7, depth), at(base, 0, 0.85, 0), shell, { material = M.Pebble })
	shellPart.Name = "Shell"
	for index = -2, 2 do
		block(
			model,
			Vector3.new(0.35, 0.3, depth * 0.95),
			at(base, index * width * 0.18, 1.75, 0),
			shade(shell, -0.12),
			{ collide = false }
		)
	end
	ball(model, 1.7, (at(base, 0, 2.3, 0)).Position, { 252, 250, 246 }, { reflectance = 0.25, collide = false })
	block(
		model,
		Vector3.new(width * 0.8, 0.3, depth * 0.8),
		at(base, 0, 1.75, 0),
		{ 250, 170, 180 },
		{ collide = false }
	)
	local lid =
		block(model, Vector3.new(width, 1.2, depth), at(base, 0, 2.3, 0), shade(shell, 0.08), { material = M.Pebble })
	lid.Name = "Lid"
	-- Open, hinged on the back edge of the shell; the client snaps it shut when the clam goes off.
	local hinge = shellPart.CFrame * CFrame.new(0, 0.85, depth / 2)
	lid.CFrame = hinge * CFrame.Angles(math.rad(60), 0, 0) * CFrame.new(0, 0.6, -depth / 2)
end

builders.Barrel = function(model, base, hx, _hz, random)
	local wood = vary(random, { 150, 98, 58 }, 0.06)
	local diameter = hx * 1.2
	local height = diameter * 1.25
	local function barrel(cframe: CFrame)
		column(model, diameter, height, cframe, wood, { material = M.WoodPlanks })
		for _, y in { 0.18, 0.82 } do
			column(
				model,
				diameter * 1.04,
				0.3,
				cframe * CFrame.new(0, height * y - 0.15, 0),
				{ 74, 74, 78 },
				{ material = M.Metal, collide = false }
			)
		end
		column(model, diameter * 0.9, 0.2, cframe * CFrame.new(0, height, 0), shade(wood, 0.12), { collide = false })
	end
	barrel(at(base, -hx * 0.35, 0, 0))
	if random() < 0.6 then
		barrel(at(base, hx * 0.4, 0, hx * 0.3))
	else
		block(
			model,
			Vector3.new(diameter, diameter, diameter),
			at(base, hx * 0.4, diameter / 2, hx * 0.2),
			{ 176, 136, 88 },
			{ material = M.WoodPlanks }
		)
	end
end

----------------------------------------------------------------------------------------------------------------
-- Volcano

local LAVA = { 255, 112, 24 }
local LAVA_HOT = { 255, 196, 60 }
local BASALT = { 58, 54, 62 }

builders.LavaPool = function(model, base, hx, hz, random)
	local lava = block(
		model,
		Vector3.new(hx * 1.85, 0.3, hz * 1.85),
		at(base, 0, 0.12, 0),
		LAVA,
		{ material = M.Neon, collide = false }
	)
	glow(lava, LAVA, 18, 2)
	for _ = 1, 4 do
		block(
			model,
			Vector3.new(between(random, 1, 2.5), 0.32, between(random, 1, 2.5)),
			at(base, (random() - 0.5) * hx * 1.3, 0.14, (random() - 0.5) * hz * 1.3) * CFrame.Angles(0, random() * 3, 0),
			LAVA_HOT,
			{ material = M.Neon, collide = false }
		)
	end
	-- A rim of cooled rock round the edge.
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		block(
			model,
			Vector3.new(between(random, 2, 3.2), between(random, 0.6, 1.3), between(random, 1.4, 2.2)),
			at(base, math.cos(angle) * hx, 0.4, math.sin(angle) * hz) * CFrame.Angles(0, -angle, 0),
			vary(random, BASALT, 0.08),
			{ material = M.Basalt, collide = false }
		)
	end
end

builders.Basalt = function(model, base, hx, hz, random)
	local columns = {}
	for gx = -1, 1 do
		for gz = -1, 1 do
			if random() < 0.8 then
				table.insert(columns, { gx * hx * 0.6, gz * hz * 0.6 })
			end
		end
	end
	for _, spot in columns do
		local height = between(random, 5, 13)
		local width = between(random, 1.9, 2.6)
		local color = vary(random, BASALT, 0.07)
		block(
			model,
			Vector3.new(width, height, width),
			at(base, spot[1], height / 2, spot[2]),
			color,
			{ material = M.Basalt }
		)
		block(
			model,
			Vector3.new(width * 0.9, 0.2, width * 0.9),
			at(base, spot[1], height + 0.1, spot[2]),
			shade(color, 0.15),
			{ collide = false }
		)
	end
	block(
		model,
		Vector3.new(hx * 1.6, 0.2, 0.3),
		at(base, 0, 0.1, 0) * CFrame.Angles(0, random(), 0),
		LAVA,
		{ material = M.Neon, collide = false }
	)
end

builders.LavaVent = function(model, base, hx, _hz, random)
	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2
		block(
			model,
			Vector3.new(1.8, between(random, 1, 1.7), 1.4),
			at(base, math.cos(angle) * hx * 0.82, 0.6, math.sin(angle) * hx * 0.82) * CFrame.Angles(0, -angle, 0.15),
			vary(random, BASALT, 0.08),
			{ material = M.Basalt, collide = false }
		)
	end
	local vent = column(model, hx * 1.3, 0.3, base, { 200, 70, 20 }, { material = M.Neon, collide = false })
	vent.Name = "Vent"
	emitter(
		vent,
		"Warn",
		{ 90, 80, 80 },
		{ size = 1.4, rate = 18, speed = 5, spread = 20, life = 1.2, enabled = false }
	)
	local burst = column(model, hx * 1.35, 24, base, LAVA, { material = M.Neon, collide = false })
	burst.Name = "Burst"
	burst.Transparency = 1
	glow(burst, LAVA, 24, 3).Enabled = false
end

builders.ObsidianSpikes = function(model, base, hx, hz, random)
	for _ = 1, 6 do
		local height = between(random, 3, 8)
		local width = between(random, 0.8, 1.5)
		local x, z = (random() - 0.5) * hx * 1.2, (random() - 0.5) * hz * 1.2
		block(
			model,
			Vector3.new(width, height, width),
			at(base, x, height * 0.45, z) * CFrame.Angles((random() - 0.5) * 0.5, random() * 3, (random() - 0.5) * 0.5),
			vary(random, { 36, 24, 52 }, 0.1),
			{ material = M.Glass, reflectance = 0.15 }
		)
	end
end

builders.MagmaRock = function(model, base, hx, hz, random)
	local height = boulder(model, base, hx, hz, random, { 64, 54, 54 }, nil)
	for _ = 1, 5 do
		block(
			model,
			Vector3.new(between(random, 1.5, 3), 0.25, 0.3),
			at(base, (random() - 0.5) * hx * 1.2, between(random, 0.5, height), -hz * 0.72)
				* CFrame.Angles(0, 0, random() * 2),
			LAVA,
			{ material = M.Neon, collide = false }
		)
	end
	local top = block(model, Vector3.new(0.5, 0.5, 0.5), at(base, 0, height, 0), { 64, 54, 54 }, { collide = false })
	emitter(top, "Smoke", { 70, 66, 66 }, { size = 2, rate = 4, speed = 3, life = 3, lift = 1 })
end

----------------------------------------------------------------------------------------------------------------
-- Prehistoric

local TAR = { 24, 22, 28 }

builders.TarPit = function(model, base, hx, hz, random)
	block(
		model,
		Vector3.new(hx * 1.85, 0.3, hz * 1.85),
		at(base, 0, 0.12, 0),
		TAR,
		{ material = M.Glass, reflectance = 0.12, collide = false }
	)
	for _ = 1, 5 do
		ball(
			model,
			between(random, 0.6, 1.3),
			(at(base, (random() - 0.5) * hx * 1.4, 0.2, (random() - 0.5) * hz * 1.4)).Position,
			shade(TAR, 0.08),
			{ material = M.Glass, collide = false }
		)
	end
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		block(
			model,
			Vector3.new(between(random, 2, 3.2), between(random, 0.5, 1), between(random, 1.4, 2)),
			at(base, math.cos(angle) * hx, 0.3, math.sin(angle) * hz) * CFrame.Angles(0, -angle, 0),
			vary(random, { 96, 74, 52 }, 0.08),
			{ material = M.Mud, collide = false }
		)
	end
	-- An old bone sticking out.
	block(
		model,
		Vector3.new(0.6, 3.5, 0.6),
		at(base, hx * 0.3, 1, -hz * 0.2) * CFrame.Angles(0.5, 0, 0.4),
		BONE,
		{ collide = false }
	)
end

local function fern(model: Model, base: CFrame, reach: number, random: Random, fronds: number)
	local green = vary(random, { 70, 146, 62 }, 0.06)
	for index = 1, fronds do
		local angle = index / fronds * math.pi * 2 + random() * 0.4
		local lean = between(random, 0.55, 0.95)
		local length = reach / math.cos(lean) * 0.95
		block(
			model,
			Vector3.new(1.5, 0.35, length),
			base
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0.6, 0)
				* CFrame.Angles(lean, 0, 0)
				* CFrame.new(0, 0, -length / 2),
			shade(green, (index % 3) * 0.05),
			{ material = M.Grass, collide = false }
		)
	end
	block(model, Vector3.new(1.4, 1.6, 1.4), at(base, 0, 0.8, 0), shade(green, -0.15), { material = M.Grass })
end

builders.Fern = function(model, base, hx, _hz, random)
	fern(model, base, hx, random, 8)
end

builders.Ribcage = function(model, base, hx, hz, random)
	local bone = vary(random, BONE, 0.03)
	local height = between(random, 8, 10)
	-- A great skeleton lying across the runway: the spine along the top, each rib arching down to the ground in
	-- front and behind.
	block(model, Vector3.new(hx * 1.9, 1.5, 1.5), at(base, 0, height, 0), bone)
	for index = -2, 2 do
		local x = index * hx * 0.38
		block(model, Vector3.new(1.3, 1.1, 1.3), at(base, x, height + 0.9, 0), shade(bone, -0.06))
		for _, side in { -1, 1 } do
			-- Out from the spine, down and round, and in a little at the foot.
			local segments = {
				{ z = 0.32, y = 0.96, length = hz * 0.62, angle = 1.25 },
				{ z = 0.72, y = 0.7, length = height * 0.42, angle = 0.45 },
				{ z = 0.82, y = 0.28, length = height * 0.5, angle = -0.15 },
			}
			for _, segment in segments do
				block(
					model,
					Vector3.new(0.75, segment.length, 0.75),
					at(base, x, height * segment.y, side * hz * segment.z) * CFrame.Angles(side * segment.angle, 0, 0),
					shade(bone, -0.03),
					{ collide = segment.y < 0.5 }
				)
			end
		end
	end
	-- The skull at one end, half sunk.
	block(model, Vector3.new(2.8, 2.6, 3.4), at(base, -hx * 0.95 + 1.4, 1.3, 0), bone)
	block(
		model,
		Vector3.new(0.7, 0.7, 0.3),
		at(base, -hx * 0.95 + 1.4, 1.8, -1.72),
		{ 50, 40, 34 },
		{ collide = false }
	)
end

builders.MossyBoulder = function(model, base, hx, hz, random)
	local height = boulder(model, base, hx, hz, random, { 120, 116, 104 }, { 96, 140, 60 })
	fern(model, at(base, hx * 0.4, height * 0.95, -hz * 0.1), 1.6, random, 5)
end

builders.DinoSkull = function(model, base, hx, hz, random)
	local bone = vary(random, BONE, 0.03)
	-- Facing up the runway, jaws open.
	block(model, Vector3.new(hx * 1.4, 3.2, hz * 0.9), at(base, 0, 1.8, hz * 0.4), bone)
	block(model, Vector3.new(hx * 0.95, 2.2, hz * 1.0), at(base, 0, 2.3, -hz * 0.45), bone)
	block(model, Vector3.new(hx * 0.85, 0.9, hz * 0.95), at(base, 0, 0.45, -hz * 0.4), shade(bone, -0.06))
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(0.9, 0.9, 0.3),
			at(base, side * hx * 0.38, 2.4, -hz * 0.06),
			{ 50, 40, 34 },
			{ collide = false }
		)
		for tooth = 0, 2 do
			wedge(
				model,
				Vector3.new(0.35, 0.8, 0.35),
				at(base, side * hx * 0.3, 0.95 + 0.4, -hz * (0.75 - tooth * 0.22)) * CFrame.Angles(math.pi, 0, 0),
				{ 250, 248, 240 },
				{ collide = false }
			)
		end
	end
	wedge(model, Vector3.new(0.7, 1.6, 1.4), at(base, 0, 4.1, -hz * 0.55), shade(bone, -0.04), { collide = false })
end

----------------------------------------------------------------------------------------------------------------
-- Big obstacles, like the owner's reference: things the size of a house that a rider has to steer well clear of.

-- Pale stone under thick grass, like the cliffs along the runway.
local PALE_STONE = { 182, 186, 178 }
local CLIFF_GRASS = { 104, 188, 72 }

-- A huge old tree stump: a wide trunk with ridged bark, rings on its flat top, roots spreading out round its foot,
-- moss and toadstools.
builders.GiantStump = function(model, base, hx, hz, random)
	local radius = math.min(hx, hz) * 0.78
	local height = between(random, 10, 13) * math.max(1, hx / 9)
	local bark = vary(random, BARK, 0.06)
	column(model, radius * 2, height, base, bark, { material = M.Wood })
	-- Ridges of bark standing proud of the trunk.
	local ridges = 12
	for index = 1, ridges do
		local angle = (index + random() * 0.4) / ridges * math.pi * 2
		local ridgeHeight = height * between(random, 0.75, 1)
		block(
			model,
			Vector3.new(1.4, ridgeHeight, 1.1),
			base * CFrame.Angles(0, -angle, 0) * CFrame.new(radius - 0.2, ridgeHeight / 2, 0),
			shade(bark, if index % 2 == 0 then -0.1 else 0.05),
			{ material = M.Wood, collide = false }
		)
	end
	-- The flat top: rings of lighter wood.
	for ring, size in { 0.96, 0.72, 0.48, 0.22 } do
		column(
			model,
			radius * 2 * size,
			0.25,
			at(base, 0, height + (ring - 1) * 0.02, 0),
			shade(WOOD_END, if ring % 2 == 0 then -0.14 else 0),
			{ material = M.Wood, collide = false }
		)
	end
	-- Roots: thick blocks spreading out and down from the foot, inside the footprint.
	for index = 1, 5 do
		local angle = (index + random() * 0.5) / 5 * math.pi * 2
		local reach = math.max(1.5, math.min(hx, hz) - radius)
		block(
			model,
			Vector3.new(reach + 1.5, 2.2, 2),
			base * CFrame.Angles(0, -angle, 0) * CFrame.new(radius + reach / 2 - 0.5, 1, 0) * CFrame.Angles(0, 0, -0.25),
			shade(bark, -0.06),
			{ material = M.Wood }
		)
	end
	-- Moss on the top and a cluster of toadstools.
	block(
		model,
		Vector3.new(radius * 0.8, 0.4, radius * 0.6),
		at(base, -radius * 0.3, height + 0.3, radius * 0.25) * CFrame.Angles(0, random(), 0),
		vary(random, MOSS, 0.06),
		{ material = M.Grass, collide = false }
	)
	toadstool(model, at(base, radius * 0.35, height + 0.2, -radius * 0.3), 1.1, random)
	toadstool(model, at(base, radius * 1.05, 0, radius * 0.5), 1.3, random)
end

-- A stepped outcrop of pale rock, each step capped with grass hanging over its edge, with loose boulders at its foot.
builders.Outcrop = function(model, base, hx, hz, random)
	local width, depth = hx * 1.8, hz * 1.75
	local y = 0
	local offsetX, offsetZ = 0, 0
	for step = 1, 3 do
		local height = between(random, 4.5, 6.5) * (1 - 0.12 * (step - 1)) * math.max(1, hx / 12)
		local center = at(base, offsetX, y + height / 2, offsetZ) * CFrame.Angles(0, (random() - 0.5) * 0.2, 0)
		block(
			model,
			Vector3.new(width, height, depth),
			center,
			vary(random, shade(PALE_STONE, -0.04 * (3 - step)), 0.04),
			{ material = M.Slate }
		)
		block(
			model,
			Vector3.new(width + 0.8, 1.2, depth + 0.8),
			center * CFrame.new(0, height / 2 + 0.6, 0),
			vary(random, CLIFF_GRASS, 0.04),
			{ material = M.Grass }
		)
		y += height + 1.2
		width *= between(random, 0.6, 0.72)
		depth *= between(random, 0.62, 0.75)
		offsetX += (random() - 0.5) * hx * 0.4
		offsetZ += (random() - 0.5) * hz * 0.3
	end
	-- A bush on top, and boulders tumbled round the foot.
	block(model, Vector3.new(3, 2.4, 3), at(base, offsetX, y + 1, offsetZ), vary(random, LEAF, 0.06), {
		material = M.Grass,
		collide = false,
	})
	for _ = 1, 4 do
		local angle = random() * math.pi * 2
		local size = between(random, 1.6, 2.8)
		block(
			model,
			Vector3.one * size,
			at(base, math.cos(angle) * (hx - size / 2), size * 0.4, math.sin(angle) * (hz - size / 2))
				* tumble(random, 0.4, 1),
			vary(random, PALE_STONE, 0.06),
			{ material = M.Slate, collide = false }
		)
	end
end

-- A sandstone butte: tall stripes of sandstone narrowing a little towards a flat top, with a cactus on it.
builders.Butte = function(model, base, hx, hz, random)
	local bands = { { 214, 152, 96 }, { 196, 130, 82 }, { 226, 172, 112 }, { 186, 120, 76 }, { 206, 146, 92 } }
	local width, depth = hx * 1.85, hz * 1.85
	local y = 0
	for index = 1, 6 do
		local height = between(random, 2.6, 3.8) * math.max(1, hx / 11)
		block(
			model,
			Vector3.new(width, height, depth),
			at(base, (random() - 0.5) * 0.6, y + height / 2, (random() - 0.5) * 0.6),
			vary(random, bands[(index - 1) % #bands + 1], 0.03),
			{ material = M.Sandstone }
		)
		y += height
		width *= between(random, 0.9, 0.96)
		depth *= between(random, 0.9, 0.96)
	end
	-- A darker rim round the top.
	block(model, Vector3.new(width * 1.06, 1, depth * 1.06), at(base, 0, y + 0.5, 0), { 150, 92, 62 }, {
		material = M.Sandstone,
	})
	builders.Cactus(model, at(base, width * 0.2, y + 1, -depth * 0.15), 2.4, 2.4, random)
	-- Rubble at the foot.
	for _ = 1, 4 do
		local angle = random() * math.pi * 2
		block(
			model,
			Vector3.one * between(random, 1.2, 2.2),
			at(base, math.cos(angle) * hx * 0.95, 0.6, math.sin(angle) * hz * 0.95) * tumble(random, 0.5, 1),
			bands[2],
			{ material = M.Sandstone, collide = false }
		)
	end
end

-- Great blocks of blue ice stacked in steps, snow on every ledge, with loose cubes of ice round them.
builders.IceBlocks = function(model, base, hx, hz, random)
	local ice = { 150, 204, 242 }
	local width, depth = hx * 1.2, hz * 1.5
	local stacks = {
		{ -hx * 0.4, 0, width, between(random, 7, 9) * math.max(1, hx / 12), depth },
		{
			hx * 0.45,
			(random() - 0.5) * hz * 0.4,
			width * 0.8,
			between(random, 4.5, 6) * math.max(1, hx / 12),
			depth * 0.8,
		},
		{
			-hx * 0.25,
			(random() - 0.5) * hz * 0.3,
			width * 0.65,
			between(random, 4, 5) * math.max(1, hx / 12),
			depth * 0.6,
		},
	}
	for index, stack in stacks do
		local y = if index == 3 then stacks[1][4] else 0
		local center = at(base, stack[1], y + stack[4] / 2, stack[2]) * CFrame.Angles(0, (random() - 0.5) * 0.25, 0)
		block(
			model,
			Vector3.new(stack[3], stack[4], stack[5]),
			center,
			vary(random, shade(ice, -0.05 * index), 0.04),
			{ material = M.Ice, transparency = 0.08, reflectance = 0.1 }
		)
		block(
			model,
			Vector3.new(stack[3] + 0.4, 0.9, stack[5] + 0.4),
			center * CFrame.new(0, stack[4] / 2 + 0.45, 0),
			SNOW,
			{ material = M.Snow }
		)
	end
	for _ = 1, 5 do
		local angle = random() * math.pi * 2
		local size = between(random, 1.4, 2.6)
		block(
			model,
			Vector3.one * size,
			at(base, math.cos(angle) * (hx - size / 2), size / 2, math.sin(angle) * (hz - size / 2))
				* CFrame.Angles(0, random() * 3, 0),
			vary(random, ice, 0.06),
			{ material = M.Ice, transparency = 0.1, collide = false }
		)
	end
end

-- A ruined jungle temple: stepped platforms of carved stone gone green with moss, a great stone head staring down
-- the runway, a broken pillar beside it, and vines trailing over the edges.
builders.TempleRuin = function(model, base, hx, hz, random)
	local width, depth = hx * 1.85, hz * 1.8
	local y = 0
	for _ = 1, 3 do
		local height = between(random, 3.2, 4.2)
		local center = at(base, 0, y + height / 2, 0)
		block(model, Vector3.new(width, height, depth), center, vary(random, RUIN_STONE, 0.04), { material = M.Slate })
		-- A carved band round each step, and moss on its edge.
		block(
			model,
			Vector3.new(width + 0.4, 0.6, depth + 0.4),
			center * CFrame.new(0, height * 0.15, 0),
			shade(RUIN_STONE, -0.12),
			{ material = M.Slate, collide = false }
		)
		block(
			model,
			Vector3.new(width + 0.6, 0.6, depth + 0.6),
			center * CFrame.new(0, height / 2 + 0.2, 0),
			vary(random, MOSS, 0.06),
			{ material = M.Grass, collide = false }
		)
		for _ = 1, 2 do
			local x = (random() - 0.5) * width * 0.8
			vine(model, center * CFrame.new(x, height / 2, -depth / 2 - 0.3), height * between(random, 0.6, 1), random)
		end
		y += height
		width *= 0.72
		depth *= 0.72
	end
	-- The stone head on top, facing back up the runway at the riders: brow, deep eyes, a broad nose and a slab mouth.
	local headSize = math.min(width, depth) * 1.1
	local head = at(base, 0, y + headSize / 2, 0)
	block(model, Vector3.one * headSize, head, vary(random, shade(RUIN_STONE, 0.04), 0.03), { material = M.Slate })
	local face = head * CFrame.new(0, 0, -headSize / 2 - 0.2)
	block(
		model,
		Vector3.new(headSize * 1.05, headSize * 0.16, 0.6),
		face * CFrame.new(0, headSize * 0.24, 0),
		shade(RUIN_STONE, -0.1),
		{
			material = M.Slate,
			collide = false,
		}
	)
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(headSize * 0.2, headSize * 0.12, 0.5),
			face * CFrame.new(side * headSize * 0.22, headSize * 0.08, 0.05),
			{ 30, 34, 30 },
			{ collide = false }
		)
	end
	block(
		model,
		Vector3.new(headSize * 0.2, headSize * 0.3, 0.8),
		face * CFrame.new(0, -headSize * 0.06, -0.1),
		shade(RUIN_STONE, -0.05),
		{
			material = M.Slate,
			collide = false,
		}
	)
	block(
		model,
		Vector3.new(headSize * 0.5, headSize * 0.1, 0.5),
		face * CFrame.new(0, -headSize * 0.3, 0.05),
		{ 40, 44, 38 },
		{
			collide = false,
		}
	)
	block(
		model,
		Vector3.new(headSize * 0.9, 0.5, headSize * 0.9),
		head * CFrame.new(0, headSize / 2 + 0.2, 0),
		vary(random, MOSS, 0.06),
		{ material = M.Grass, collide = false }
	)
	-- A broken pillar at one corner of the base, and a fallen drum of it lying beside.
	local px, pz = hx * 0.72, hz * 0.6
	local pillar = between(random, 9, 13)
	column(model, 2.6, pillar, at(base, px, 0, pz), vary(random, RUIN_STONE, 0.04), { material = M.Slate })
	block(model, Vector3.new(3.2, 0.8, 3.2), at(base, px, 0.4, pz), shade(RUIN_STONE, -0.1), { material = M.Slate })
	log(
		model,
		2.6,
		2.6,
		at(base, -hx * 0.7, 1.3, -hz * 0.65) * CFrame.Angles(0, 0.5, 0),
		vary(random, RUIN_STONE, 0.04),
		{
			material = M.Slate,
		}
	)
end

-- A shipwreck lying on the seabed: a broken wooden hull on its side, a snapped mast with a torn sail, and loose
-- planks (dressed with weed and barnacles further down, with the Ocean's other obstacles).
builders.Wreck = function(model, base, hx, hz, random)
	local plank = vary(random, { 132, 92, 58 }, 0.05)
	local length = hx * 1.7
	-- The hull, in planked bands, lying across the runway with its bow to one side.
	local bands = 4
	for band = 1, bands do
		local height = 1.6
		local shrink = 1 - 0.08 * math.abs(band - 2.5)
		block(
			model,
			Vector3.new(length * shrink, height, hz * 1.5 * shrink),
			at(base, -hx * 0.1, (band - 0.5) * height, 0) * CFrame.Angles(0, 0, 0.12),
			shade(plank, if band % 2 == 0 then -0.08 else 0.02),
			{ material = M.WoodPlanks }
		)
	end
	-- The bow: a wedge closing off one end.
	wedge(
		model,
		Vector3.new(hz * 1.3, bands * 1.6, hx * 0.5),
		at(base, hx * 0.72, bands * 0.8, 0) * CFrame.Angles(0, math.pi / 2, 0),
		shade(plank, -0.04),
		{ material = M.WoodPlanks }
	)
	-- The deck rail, broken off part way.
	block(model, Vector3.new(length * 0.6, 0.8, 0.6), at(base, -hx * 0.3, bands * 1.6 + 0.6, -hz * 0.6), plank, {
		material = M.Wood,
		collide = false,
	})
	-- The mast, snapped and leaning, with a torn sail.
	local mast = at(base, -hx * 0.15, bands * 1.6, 0) * CFrame.Angles(0, 0, 0.35)
	block(model, Vector3.new(1, 12, 1), mast * CFrame.new(0, 6, 0), { 108, 76, 50 }, { material = M.Wood })
	block(
		model,
		Vector3.new(6, 6, 0.2),
		mast * CFrame.new(3, 8, 0) * CFrame.Angles(0, 0, -0.1),
		{ 236, 226, 200 },
		{ material = M.Fabric, collide = false }
	)
	-- Loose planks and a barrel in the sand.
	for _ = 1, 3 do
		block(
			model,
			Vector3.new(between(random, 3, 5), 0.4, 0.9),
			at(base, (random() - 0.5) * hx * 1.6, 0.2, (random() - 0.5) * hz * 1.6) * CFrame.Angles(0, random() * 3, 0),
			plank,
			{ material = M.WoodPlanks, collide = false }
		)
	end
	column(model, 2.2, 2.6, at(base, -hx * 0.75, 0, hz * 0.55), { 140, 98, 60 }, { material = M.Wood })
end

-- A jagged crag of black obsidian, glowing through its cracks, with smoke curling off the top.
builders.Crag = function(model, base, hx, hz, random)
	local rock = { 46, 40, 48 }
	local spikes = {
		{ 0, 0, hx * 1.1, between(random, 11, 14), hz * 1.1, 0 },
		{ -hx * 0.5, hz * 0.2, hx * 0.8, between(random, 7, 9), hz * 0.9, -0.18 },
		{ hx * 0.55, -hz * 0.15, hx * 0.75, between(random, 6, 8), hz * 0.85, 0.2 },
		{ hx * 0.15, hz * 0.45, hx * 0.6, between(random, 4, 6), hz * 0.6, 0.1 },
	}
	local top: BasePart? = nil
	for index, spike in spikes do
		local part = block(
			model,
			Vector3.new(spike[3], spike[4], spike[5]),
			at(base, spike[1], spike[4] / 2 - 0.5, spike[2]) * CFrame.Angles(0, random() * 0.6, spike[6]),
			vary(random, shade(rock, 0.04 * (index - 1)), 0.05),
			{ material = M.Basalt }
		)
		if index == 1 then
			top = part
		end
		-- A glowing crack up its face.
		block(
			model,
			Vector3.new(0.35, spike[4] * 0.7, 0.35),
			at(base, spike[1] + (random() - 0.5) * spike[3] * 0.5, spike[4] * 0.4, spike[2] - spike[5] / 2 - 0.1)
				* CFrame.Angles(0, 0, (random() - 0.5) * 0.5),
			{ 255, 120, 30 },
			{ material = M.Neon, collide = false }
		)
	end
	if top then
		emitter(top, "Smoke", { 70, 64, 66 }, {
			offset = Vector3.new(0, top.Size.Y / 2, 0),
			size = 3,
			rate = 4,
			speed = 4,
			life = 3,
			lift = 2,
			spread = 18,
		})
	end
end

----------------------------------------------------------------------------------------------------------------
-- The owner's newer references (decided 23 Nov 2026: their look replaces some of each zone's old obstacles, which
-- are shelved, not deleted): chunky studded blocks in bright colours.

-- Studded plastic, like the ground in the references.
local STUDDED = { material = M.Plastic, studs = true }

-- A cluster of great ice crystals bursting out of a drift of snow: glassy cyan shards, the tallest in the middle,
-- the rest leaning out round it.
builders.IceCrystals = function(model, base, hx, hz, random)
	local ice = { { 120, 216, 255 }, { 150, 228, 255 }, { 96, 196, 246 } }
	local glass = { material = M.Glass, transparency = 0.18, reflectance = 0.2 }
	local reach = math.min(hx, hz)
	block(model, Vector3.new(hx * 1.7, 1.4, hz * 1.6), at(base, 0, 0.5, 0), SNOW, STUDDED)
	-- The middle shard, then a ring round it, each leaning out and turned.
	local shards = { { 0, 0, reach * 0.62, reach * 2.6, 0 } }
	local count = 5 + math.floor(random() * 2.99)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + random() * 0.5
		local out = between(random, 0.42, 0.62)
		table.insert(shards, {
			math.cos(angle) * hx * out,
			math.sin(angle) * hz * out,
			reach * between(random, 0.3, 0.46),
			reach * between(random, 1.1, 1.9),
			angle,
		})
	end
	for index, shard in shards do
		local thick, tall = shard[3], shard[4]
		local lean = if index == 1 then 0.08 else between(random, 0.2, 0.42)
		-- Lean away from the middle: tip the shard about the line at right angles to its direction from it.
		local tilt = CFrame.Angles(0, -shard[5], 0) * CFrame.Angles(0, 0, -lean) * CFrame.Angles(0, shard[5], 0)
		local foot = at(base, shard[1], 0.6, shard[2]) * tilt * CFrame.Angles(0, random() * 1.5, 0)
		local color = ice[(index - 1) % #ice + 1]
		local shaft = block(model, Vector3.new(thick, tall, thick), foot * CFrame.new(0, tall / 2, 0), color, glass)
		shaft.CanCollide = index == 1 or tall < 6
		-- A pointed tip: a smaller block turned 45 degrees on top.
		block(
			model,
			Vector3.new(thick * 0.7, thick * 0.9, thick * 0.7),
			foot * CFrame.new(0, tall + thick * 0.2, 0) * CFrame.Angles(0, math.pi / 4, 0),
			shade(color, 0.25),
			{ material = M.Glass, transparency = 0.12, reflectance = 0.2, collide = false }
		)
	end
	-- Little shards in the snow round the foot.
	for _ = 1, 4 do
		local angle = random() * math.pi * 2
		local size = between(random, 0.8, 1.6)
		block(
			model,
			Vector3.new(size, size * 2, size),
			at(base, math.cos(angle) * hx * 0.85, size * 0.8, math.sin(angle) * hz * 0.85) * tumble(random, 0.4, 1),
			ice[1],
			{ material = M.Glass, transparency = 0.2, collide = false }
		)
	end
end

-- A heap of chunky purple stones stacked in steps, like the owner's Jungle reference: big blocks at the bottom,
-- smaller ones climbing to a peak, loose stones tumbled round the foot.
local PURPLE = { { 132, 106, 176 }, { 112, 90, 154 }, { 150, 126, 194 } }
builders.PurpleRocks = function(model, base, hx, hz, random)
	local y = 0
	local width, depth = hx * 1.8, hz * 1.75
	local offsetX, offsetZ = 0, 0
	for layer = 1, 4 do
		local height = between(random, 3, 4.2) * (1 - 0.1 * (layer - 1)) * math.max(1, hx / 9)
		-- Each layer is two or three stones side by side.
		local stones = if layer < 3 then 3 else (if layer == 3 then 2 else 1)
		for stone = 1, stones do
			local w = width / stones * between(random, 1.02, 1.18)
			local x = offsetX + (stone - (stones + 1) / 2) * width / stones
			block(
				model,
				Vector3.new(w, height * between(random, 0.85, 1.1), depth * between(random, 0.85, 1)),
				at(base, x, y + height / 2, offsetZ + (random() - 0.5) * depth * 0.15)
					* CFrame.Angles(0, (random() - 0.5) * 0.25, 0),
				vary(random, PURPLE[(layer + stone) % #PURPLE + 1], 0.04),
				STUDDED
			)
		end
		y += height * 0.92
		width *= between(random, 0.6, 0.7)
		depth *= between(random, 0.62, 0.72)
		offsetX += (random() - 0.5) * hx * 0.3
		offsetZ += (random() - 0.5) * hz * 0.2
	end
	for _ = 1, 6 do
		local angle = random() * math.pi * 2
		local size = between(random, 1.4, 2.6)
		block(
			model,
			Vector3.one * size,
			at(base, math.cos(angle) * (hx - size / 2), size * 0.4, math.sin(angle) * (hz - size / 2))
				* tumble(random, 0.3, 1),
			vary(random, PURPLE[2], 0.06),
			{ material = M.Plastic, studs = true, collide = false }
		)
	end
end

-- Tall kelp swaying up from a rock on the seabed: a few stalks of green-brown blocks, each a little off the one
-- below, with leaves at the joints.
builders.Kelp = function(model, base, hx, hz, random)
	local stalk = { 84, 128, 56 }
	local leaf = { 104, 156, 62 }
	block(model, Vector3.new(hx * 1.1, 1.6, hz * 1.1), at(base, 0, 0.6, 0), { 90, 108, 124 }, STUDDED)
	for strand = 1, 4 do
		local x, z = (random() - 0.5) * hx * 1.2, (random() - 0.5) * hz * 1.2
		local height = between(random, 9, 16)
		local pieces = math.floor(height / 2)
		local sway = random() * math.pi * 2
		for piece = 0, pieces - 1 do
			local y = 1.2 + piece * 2
			local dx = math.sin(sway + piece * 0.6) * 0.5
			local part = block(
				model,
				Vector3.new(0.7, 2.1, 0.7),
				at(base, x + dx, y + 1, z),
				vary(random, stalk, 0.06),
				{ material = M.SmoothPlastic, collide = piece < 2 and strand <= 2 }
			)
			part.CanQuery = false
			if piece % 2 == 1 then
				block(
					model,
					Vector3.new(2.2, 0.3, 0.9),
					at(base, x + dx, y + 1.4, z) * CFrame.Angles(0, sway + piece, 0.5),
					vary(random, leaf, 0.06),
					{ collide = false }
				)
			end
		end
	end
end

-- The Ocean's stones, shipwrecks and anchor (decided 25 Nov 2026: "varying stones and maybe a couple different looking
-- shipwrecks, maybe an anchor"), under the sea: barnacles and weed on everything.

-- Stone colours, one picked for each rock so no two piles look alike: blue-grey, slate, sandstone, weedy teal.
local SEA_STONES = {
	{ { 86, 116, 146 }, { 72, 102, 132 } },
	{ { 118, 126, 138 }, { 102, 110, 122 } },
	{ { 160, 146, 120 }, { 140, 128, 104 } },
	{ { 72, 122, 122 }, { 60, 106, 108 } },
}
local BARNACLE = { 236, 232, 220 }
local SEAWEED = { 62, 150, 84 }
local SEABED_SAND = { 206, 198, 162 }

-- Barnacles dotted over something about `hx` by `hz` across and `height` tall.
local function barnacles(
	model: Model,
	base: CFrame,
	hx: number,
	hz: number,
	height: number,
	count: number,
	random: Random
)
	for _ = 1, count do
		local angle = random() * math.pi * 2
		ball(
			model,
			between(random, 0.5, 0.9),
			(at(base, math.cos(angle) * hx * 0.75, between(random, 0.6, height * 0.85), math.sin(angle) * hz * 0.75)).Position,
			BARNACLE,
			{ collide = false }
		)
	end
end

-- A strand of seaweed standing up from the seabed (or a ledge) at `foot`.
local function seaweed(model: Model, foot: CFrame, random: Random)
	local tall = between(random, 3, 6)
	block(
		model,
		Vector3.new(0.4, tall, 0.4),
		foot * CFrame.Angles((random() - 0.5) * 0.4, 0, (random() - 0.5) * 0.4) * CFrame.new(0, tall / 2, 0),
		vary(random, SEAWEED, 0.08),
		{ collide = false }
	)
end

-- A pile of sea stones: three to five chunky studded boulders of different sizes huddled together, each tumbled a
-- little, all of one stone colour, with barnacles and weed on them.
builders.SeaBoulders = function(model, base, hx, hz, random)
	local colors = Build.pick(random, SEA_STONES)
	local count = 3 + math.floor(random() * 2.99)
	local tallest = 0
	for index = 1, count do
		local share = if index == 1 then 1 else between(random, 0.45, 0.75)
		local w, d = hx * 1.15 * share, hz * 1.15 * share
		local h = math.min(hx, hz) * between(random, 1.1, 1.5) * share
		local angle = index / count * math.pi * 2 + random()
		local out = if index == 1 then 0.1 else 0.5
		local x = math.clamp(math.cos(angle) * hx * out, -hx + w / 2, hx - w / 2)
		local z = math.clamp(math.sin(angle) * hz * out, -hz + d / 2, hz - d / 2)
		block(
			model,
			Vector3.new(w, h, d),
			at(base, x, h / 2 - 0.3, z) * tumble(random, 0.12, 0.8),
			vary(random, colors[index % 2 + 1], 0.04),
			STUDDED
		)
		tallest = math.max(tallest, h)
	end
	-- A small stone balanced on top of the biggest.
	local top = math.min(hx, hz) * 0.45
	block(
		model,
		Vector3.new(top, top * 0.8, top),
		at(base, (random() - 0.5) * hx * 0.3, tallest - 0.2 + top * 0.3, 0) * tumble(random, 0.2, 1),
		vary(random, colors[2], 0.05),
		{ material = M.Plastic, studs = true, collide = false }
	)
	barnacles(model, base, hx, hz, tallest, 5, random)
	for _ = 1, 2 do
		seaweed(model, at(base, (random() - 0.5) * hx * 1.8, 0, -hz * 0.9), random)
	end
end

-- A great sea rock: a broad studded mound of stone climbing to two or three craggy peaks, with coral on its ledges,
-- weed, barnacles and a starfish.
builders.ReefRock = function(model, base, hx, hz, random)
	local colors = Build.pick(random, SEA_STONES)
	local scale = math.max(1, hx / 11)
	local baseHeight = between(random, 4, 5.5) * scale
	block(
		model,
		Vector3.new(hx * 1.95, baseHeight, hz * 1.9),
		at(base, 0, baseHeight / 2 - 0.4, 0) * CFrame.Angles(0, (random() - 0.5) * 0.08, 0),
		vary(random, colors[1], 0.03),
		STUDDED
	)
	local peaks = 2 + math.floor(random() * 1.99)
	local highest = baseHeight
	for peak = 1, peaks do
		local px = (peak - (peaks + 1) / 2) * hx * 1.5 / peaks + (random() - 0.5) * hx * 0.15
		local pz = (random() - 0.5) * hz * 0.5
		local w = hx * 2 / peaks * between(random, 0.7, 0.85)
		local d = hz * between(random, 1, 1.3)
		local y = baseHeight - 0.4
		for step = 1, 3 do
			local h = between(random, 3.5, 5.5) * scale * (if peak == 1 then 1.25 else 1)
			block(
				model,
				Vector3.new(w, h, d),
				at(base, px, y + h / 2, pz) * CFrame.Angles(0, (random() - 0.5) * 0.3, (random() - 0.5) * 0.06),
				vary(random, colors[(step + peak) % 2 + 1], 0.04),
				STUDDED
			)
			y += h
			w *= between(random, 0.6, 0.72)
			d *= between(random, 0.6, 0.72)
			px += (random() - 0.5) * w * 0.3
		end
		highest = math.max(highest, y)
		-- Coral growing on the ledge in front of the peak.
		for _ = 1, 3 do
			local tall = between(random, 1.2, 2.6) * scale
			local color = Build.pick(random, CORAL)
			local spot = at(base, px + (random() - 0.5) * hx * 0.5, baseHeight - 0.4, -hz * between(random, 0.6, 0.85))
			block(model, Vector3.new(0.9, tall, 0.9) * scale, spot * CFrame.new(0, tall / 2, 0), color, {
				material = M.Pebble,
				collide = false,
			})
			ball(model, 1.3 * scale, (spot * CFrame.new(0, tall, 0)).Position, shade(color, 0.12), { collide = false })
		end
	end
	barnacles(model, base, hx, hz, highest, 8, random)
	for _ = 1, 4 do
		seaweed(model, at(base, (random() - 0.5) * hx * 1.8, baseHeight - 0.4, (random() - 0.5) * hz * 1.6), random)
	end
	starfish(model, at(base, hx * 0.5, baseHeight - 0.2, -hz * 0.5), 1.2 * scale)
end

-- An old iron anchor standing where it sank, leaning a little in a mound of sand: a tall shank with a ring at the
-- top and a crossbar under it, two arms curving up from the crown to diamond flukes, patches of rust, and its chain
-- trailing off across the seabed.
local IRON = { 74, 78, 88 }
local RUST = { 158, 90, 48 }
builders.Anchor = function(model, base, hx, hz, random)
	local iron = vary(random, IRON, 0.05)
	local metal = { material = M.Metal }
	local thick = math.max(0.8, hx * 0.24)
	local height = hx * 2.6
	-- The anchor's own frame: sunk a little into the sand, leaning and turned a little.
	local frame = base
		* CFrame.new(0, -0.4, 0)
		* CFrame.Angles((random() - 0.5) * 0.12, (random() - 0.5) * 0.3, (random() - 0.5) * 0.24)
	local function bar(a: Vector3, b: Vector3, size: number)
		block(
			model,
			Vector3.new(size, size, (b - a).Magnitude + size * 0.6),
			frame * CFrame.lookAt((a + b) / 2, b),
			iron,
			metal
		)
	end
	-- The shank, with rust on it here and there.
	block(model, Vector3.new(thick, height, thick), frame * CFrame.new(0, height / 2, 0), iron, metal)
	for _ = 1, 3 do
		block(
			model,
			Vector3.new(thick * 1.06, between(random, 0.8, 1.8), thick * 1.06),
			frame * CFrame.new(0, between(random, 1.5, height - 2), 0),
			vary(random, RUST, 0.08),
			{ material = M.CorrodedMetal, collide = false }
		)
	end
	-- The ring at the top: eight short bars round a circle.
	local radius = thick * 1.4
	local ringY = height + radius * 0.8
	local piece = 2 * radius * math.tan(math.pi / 8) + thick * 0.5
	for index = 0, 7 do
		local angle = index * math.pi / 4
		block(
			model,
			Vector3.new(thick * 0.5, piece, thick * 0.5),
			frame * CFrame.new(0, ringY, 0) * CFrame.Angles(0, 0, angle) * CFrame.new(radius, 0, 0),
			iron,
			{ material = M.Metal, collide = false }
		)
	end
	-- The crossbar under the ring, along the runway, with a knob at each end.
	local stockY = height - thick * 0.9
	block(model, Vector3.new(thick * 0.8, thick * 0.8, hz * 1.7), frame * CFrame.new(0, stockY, 0), iron, metal)
	for _, side in { -1, 1 } do
		ball(model, thick * 1.2, (frame * CFrame.new(0, stockY, side * hz * 0.85)).Position, iron, metal)
	end
	-- The crown, and an arm curving up from it on each side to a diamond fluke.
	local crown = Vector3.new(0, thick * 1.2, 0)
	block(model, Vector3.new(thick * 1.7, thick * 1.5, thick * 1.5), frame * CFrame.new(crown), iron, metal)
	for _, side in { -1, 1 } do
		local elbow = Vector3.new(side * hx * 0.55, thick * 1.2 + hx * 0.15, 0)
		local tip = Vector3.new(side * hx * 0.82, hx * 0.95, 0)
		bar(crown, elbow, thick * 0.9)
		bar(elbow, tip, thick * 0.85)
		local direction = tip - elbow
		local angle = math.atan2(direction.Y, direction.X)
		block(
			model,
			Vector3.new(thick * 1.9, thick * 1.9, thick * 0.6),
			frame * CFrame.new(tip + direction.Unit * thick * 0.5) * CFrame.Angles(0, 0, angle + math.pi / 4),
			iron,
			metal
		)
	end
	-- The mound of sand it is sunk in.
	block(model, Vector3.new(hx * 1.5, 0.9, hz * 1.5), at(base, 0, 0.2, 0), SEABED_SAND, {
		material = M.Plastic,
		studs = true,
		collide = false,
	})
	-- The chain: from the ring down to the seabed, then trailing off along it, its links turned alternately.
	local side = if random() < 0.5 then -1 else 1
	local points = {
		(frame * CFrame.new(0, ringY - radius, 0)).Position,
		(at(base, side * hx * 0.9, 0.35, -hz * 0.4)).Position,
		(at(base, side * hx * 1.3, 0.35, -hz * 1.6)).Position,
		(at(base, side * hx * 1.1, 0.35, -hz * 2.8)).Position,
	}
	local link = math.max(1, thick * 1.3)
	local count = 0
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local steps = math.max(1, math.floor((b - a).Magnitude / link))
		for step = 0, steps - 1 do
			local position = a:Lerp(b, (step + 0.5) / steps)
			count += 1
			block(
				model,
				Vector3.new(thick * 0.35, thick * 0.8, link * 1.15),
				CFrame.lookAt(position, b) * CFrame.Angles(0, 0, if count % 2 == 0 then math.pi / 2 else 0),
				vary(random, if count % 3 == 0 then RUST else IRON, 0.05),
				{ material = M.Metal, collide = false }
			)
		end
	end
	barnacles(model, frame, thick, thick, height, 4, random)
end

-- The bow of a sunken ship, nosed up out of the seabed: the front of a planked wooden hull rising at a slant to a
-- pointed prow with a bowsprit, portholes down its sides, a broken rail along its top, the rest of it buried in a
-- mound of sand, and weed and barnacles all over it.
builders.SunkenBow = function(model, base, hx, hz, random)
	local plank = Build.mix(vary(random, { 132, 92, 58 }, 0.05), { 84, 120, 104 }, 0.15)
	local dark = shade(plank, -0.25)
	-- Pointing either way across the runway.
	local facing = if random() < 0.5 then base else base * CFrame.Angles(0, math.pi, 0)
	local pitch = between(random, 0.4, 0.6)
	local hullLength = hx * 1.2 / math.cos(pitch)
	local prowLength = hx * 0.55 / math.cos(pitch)
	local width = hz * 1.75
	local hullHeight = hz * 1.5
	-- The hull's own frame: its x axis along the hull, rising toward the prow; its tail buried in the sand.
	local hull = facing * CFrame.new(-hx * 0.75, -1.5, 0) * CFrame.Angles(0, 0, pitch)
	-- Three planked bands, the top one a little narrower, with a dark seam between each.
	local band = hullHeight / 3
	for index = 1, 3 do
		local shrink = if index == 3 then 0.9 else 1
		local y = -hullHeight / 2 + (index - 0.5) * band
		block(
			model,
			Vector3.new(hullLength, band, width * shrink),
			hull * CFrame.new(hullLength / 2, y, 0),
			shade(plank, if index % 2 == 0 then -0.08 else 0.02),
			{ material = M.WoodPlanks }
		)
		if index < 3 then
			block(
				model,
				Vector3.new(hullLength * 0.98, 0.3, width + 0.2),
				hull * CFrame.new(hullLength / 2, y + band / 2, 0),
				dark,
				{ material = M.Wood, collide = false }
			)
		end
	end
	-- The prow: a wedge on each side, closing the hull to a point (each wedge's slope is a side of the prow).
	local prowAt = hull * CFrame.new(hullLength + prowLength / 2, 0, 0)
	for _, side in { -1, 1 } do
		local orient =
			CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -side, 0), Vector3.new(0, 0, side), Vector3.new(-1, 0, 0))
		wedge(
			model,
			Vector3.new(hullHeight, width / 2, prowLength),
			prowAt * CFrame.new(0, 0, side * width / 4) * orient,
			shade(plank, -0.04),
			{ material = M.WoodPlanks }
		)
	end
	-- The stem up the front of the prow, and the bowsprit reaching out from it.
	local stemTop = hull * CFrame.new(hullLength + prowLength, hullHeight / 2, 0)
	block(model, Vector3.new(0.8, hullHeight, 0.8), stemTop * CFrame.new(-0.2, -hullHeight / 2, 0), dark, {
		material = M.Wood,
		collide = false,
	})
	local sprit = hx * 0.7
	Build.log(
		model,
		0.8,
		sprit,
		stemTop * CFrame.Angles(0, 0, 0.2) * CFrame.new(sprit / 2 - 0.4, 0, 0),
		{ 108, 76, 50 },
		{ material = M.Wood, collide = false }
	)
	-- Portholes down both sides: dark glass in a brass rim.
	for _, side in { -1, 1 } do
		for index = 1, 2 do
			local spot = hull
				* CFrame.new(hullLength * (0.35 + 0.3 * index), hullHeight * 0.1, side * (width / 2 + 0.1))
			block(model, Vector3.new(1.5, 1.5, 0.2), spot, { 196, 160, 74 }, { material = M.Metal, collide = false })
			block(
				model,
				Vector3.new(1, 1, 0.3),
				spot * CFrame.new(0, 0, side * 0.05),
				{ 30, 52, 66 },
				{ material = M.Glass, collide = false }
			)
		end
	end
	-- The rail along the top of each side, broken off part way, on a few posts.
	for _, side in { -1, 1 } do
		local length = hullLength * between(random, 0.45, 0.8)
		local railAt = hull * CFrame.new(hullLength - length / 2, hullHeight / 2 + 1.2, side * width * 0.42)
		block(model, Vector3.new(length, 0.5, 0.5), railAt, plank, { material = M.Wood, collide = false })
		for post = 0, 2 do
			block(
				model,
				Vector3.new(0.5, 1.2, 0.5),
				railAt * CFrame.new(-length / 2 + 0.3 + post * (length - 0.6) / 2, -0.6, 0),
				dark,
				{ material = M.Wood, collide = false }
			)
		end
	end
	-- The mound of sand the rest of it is buried in.
	block(model, Vector3.new(hx * 0.9, 1.4, hz * 2), facing * CFrame.new(-hx * 0.55, 0.3, 0), SEABED_SAND, {
		material = M.Plastic,
		studs = true,
		collide = false,
	})
	barnacles(model, facing, hx, hz, hullHeight, 6, random)
	for _ = 1, 3 do
		seaweed(model, facing * CFrame.new((random() - 0.5) * hx * 1.4, 0, (random() - 0.5) * hz * 1.8), random)
	end
end

-- The shipwreck lies on the seabed now: weed and barnacles on it too.
local plainWreck = builders.Wreck
builders.Wreck = function(model, base, hx, hz, random)
	plainWreck(model, base, hx, hz, random)
	barnacles(model, base, hx * 0.8, hz * 0.7, 6, 6, random)
	for _ = 1, 3 do
		seaweed(model, at(base, (random() - 0.5) * hx * 1.6, 0, (random() - 0.5) * hz * 1.6), random)
	end
end

-- A lava cone: a stepped mound of dark rock with a glowing crater on top, lava spilling down its sides in steps and
-- smoke rising from it.
builders.LavaCone = function(model, base, hx, hz, random)
	local rock = { 58, 54, 62 }
	local width, depth = hx * 1.8, hz * 1.8
	local y = 0
	local steps = 5
	local tiers = {}
	for tier = 1, steps do
		local height = between(random, 2.2, 2.8) * math.max(1, hx / 9)
		block(
			model,
			Vector3.new(width, height, depth),
			at(base, 0, y + height / 2, 0),
			vary(random, shade(rock, 0.03 * (tier % 2)), 0.03),
			STUDDED
		)
		table.insert(tiers, { y = y, height = height, width = width, depth = depth })
		y += height
		width *= 0.76
		depth *= 0.76
	end
	local crater = block(model, Vector3.new(width * 1.05, 0.6, depth * 1.05), at(base, 0, y + 0.1, 0), LAVA, {
		material = M.Neon,
		collide = false,
	})
	glow(crater, LAVA, 24, 2)
	emitter(crater, "Smoke", { 74, 68, 70 }, { size = 3, rate = 5, speed = 5, life = 3.5, lift = 2, spread = 16 })
	-- Lava down two or three sides, a strip down each tier's face and across its ledge.
	for _ = 1, 2 + math.floor(random() * 1.99) do
		local angle = math.floor(random() * 4) * math.pi / 2
		local face = CFrame.Angles(0, angle, 0)
		local along = (random() - 0.5) * 0.4
		for tier = steps, 1, -1 do
			local spec = tiers[tier]
			local half = if angle % math.pi == 0 then spec.depth / 2 else spec.width / 2
			local across = if angle % math.pi == 0 then spec.width else spec.depth
			block(
				model,
				Vector3.new(1.4, spec.height + 0.1, 0.3),
				base * face * CFrame.new(along * across, spec.y + spec.height / 2, -half - 0.1),
				if tier % 2 == 0 then LAVA_HOT else LAVA,
				{ material = M.Neon, collide = false }
			)
		end
	end
end

-- A giant mossy rock, the size of a house: great tumbled blocks of warm grey stone, moss on every top and ferns
-- growing out of it.
builders.GiantRock = function(model, base, hx, hz, random)
	local stone = { 138, 130, 116 }
	local moss = { 92, 150, 60 }
	local pieces = {
		{ 0, 0, 1.7, between(random, 8, 10) * math.max(1, hx / 10), 1.6, 0 },
		{ -hx * 0.45, hz * 0.25, 1.0, between(random, 11, 14) * math.max(1, hx / 10), 1.0, -0.06 },
		{ hx * 0.5, -hz * 0.2, 0.8, between(random, 6, 8) * math.max(1, hx / 10), 0.9, 0.08 },
	}
	for index, piece in pieces do
		local size = Vector3.new(hx * piece[3], piece[4], hz * piece[5])
		local center = at(base, piece[1], piece[4] / 2 - 0.4, piece[2])
			* CFrame.Angles(0, (random() - 0.5) * 0.4, piece[6])
		block(model, size, center, vary(random, shade(stone, -0.04 * (index - 1)), 0.04), STUDDED)
		block(
			model,
			Vector3.new(size.X * 0.92, 1.1, size.Z * 0.9),
			center * CFrame.new(0, piece[4] / 2 + 0.5, 0),
			vary(random, moss, 0.05),
			{ material = M.Plastic, studs = true, collide = false }
		)
	end
	fern(model, at(base, -hx * 0.45, pieces[2][4] + 0.6, hz * 0.25), 3, random, 7)
	fern(model, at(base, hx * 0.7, 0, hz * 0.7), 2.4, random, 6)
end

-- A giant prehistoric tree (decided 25 Nov 2026: "giant trees that can be wide and tall"): a massive trunk of stacked
-- studded blocks, each a little narrower and turned, flaring at its foot into buttress roots out to the edge of its
-- footprint, with moss on it and ferns round its foot; and far above the riders a great crown, thick branches
-- reaching out to clumps of leaves under layer on layer of broad flat leaf slabs, like the zone's monkey-puzzle trees,
-- vines hanging from them. Some are stout and some slender; the bigger the tree, the taller.
builders.GiantTree = function(model, base, hx, hz, random)
	local bark = vary(random, { 118, 86, 58 }, 0.05)
	local barkDark = shade(bark, -0.16)
	local greens = { { 58, 132, 56 }, { 72, 150, 64 }, { 50, 116, 50 } }
	local trunkStyle = { material = M.Plastic, studs = true, studSides = true }
	local leafStyle = { material = M.Plastic, studs = true, collide = false }
	local reach = math.min(hx, hz)
	local trunk = reach * between(random, 0.8, 1.2)
	local height = 40 + reach * between(random, 2.5, 4.5)
	-- The trunk: five stacked blocks, narrowing as they climb.
	local pieces = 5
	local piece = height / pieces
	for index = 1, pieces do
		local width = trunk * (1 - 0.08 * (index - 1))
		block(
			model,
			Vector3.new(width, piece + 0.4, width),
			at(base, 0, (index - 0.5) * piece, 0) * CFrame.Angles(0, (random() - 0.5) * 0.35, 0),
			if index % 2 == 0 then barkDark else bark,
			trunkStyle
		)
	end
	-- Buttress roots: great fins flaring out from the trunk down to the edge of the footprint.
	local roots = 4 + math.floor(random() * 2.99)
	local out = math.max(1, reach - trunk / 2)
	for index = 1, roots do
		local angle = (index + random() * 0.4) / roots * math.pi * 2
		local tall = trunk * between(random, 0.8, 1.3)
		wedge(
			model,
			Vector3.new(trunk * 0.22, tall, out + 0.8),
			base * CFrame.Angles(0, angle, 0) * CFrame.new(0, tall / 2 - 0.3, -(trunk / 2 + out / 2 - 0.4)),
			barkDark,
			{ material = M.Plastic }
		)
	end
	-- Moss up the trunk here and there.
	for _ = 1, 3 do
		local angle = math.floor(random() * 4) * math.pi / 2
		local y = between(random, height * 0.1, height * 0.6)
		local size = trunk * between(random, 0.4, 0.7)
		block(
			model,
			Vector3.new(size, size * 0.8, 0.6),
			base * CFrame.Angles(0, angle, 0) * CFrame.new(0, y, -trunk * 0.45),
			vary(random, { 92, 150, 60 }, 0.05),
			{ material = M.Plastic, studs = true, collide = false }
		)
	end
	-- The crown: thick branches reaching out and up to clumps of leaves...
	local crownY = height * 0.78
	local spread = reach * between(random, 2.2, 3)
	local branches = 4 + math.floor(random() * 1.99)
	for index = 1, branches do
		local angle = (index + random() * 0.5) / branches * math.pi * 2
		local length = spread * between(random, 0.8, 1)
		local y = crownY + between(random, -0.08, 0.1) * height
		local thick = math.max(1.2, trunk * 0.28)
		local arm = base * CFrame.new(0, y, 0) * CFrame.Angles(0, angle, 0) * CFrame.Angles(0.3, 0, 0)
		block(model, Vector3.new(thick, thick, length), arm * CFrame.new(0, 0, -length / 2), bark, {
			material = M.Plastic,
			collide = false,
		})
		local clump = reach * between(random, 1, 1.5)
		local tip = arm * CFrame.new(0, 0, -length)
		block(
			model,
			Vector3.new(clump * 1.6, clump * 0.8, clump * 1.6),
			CFrame.new(tip.Position) * CFrame.Angles(0, random() * math.pi, 0),
			vary(random, greens[index % 3 + 1], 0.03),
			leafStyle
		)
		if index % 2 == 1 then
			vine(model, CFrame.new(tip.Position - Vector3.new(0, clump * 0.4, 0)), between(random, 6, 14), random)
		end
	end
	-- ...under layer on layer of broad flat leaf slabs.
	local y = crownY + height * 0.08
	local slab = spread * 2.1
	for layer = 1, 4 do
		block(
			model,
			Vector3.new(slab, reach * 0.4 + 1, slab * between(random, 0.85, 1)),
			at(base, (random() - 0.5) * reach * 0.3, y, (random() - 0.5) * reach * 0.3)
				* CFrame.Angles(0, layer * 0.45 + random() * 0.3, 0),
			vary(random, greens[layer % 3 + 1], 0.03),
			leafStyle
		)
		y += reach * 0.45 + 1.5
		slab *= 0.7
	end
	-- Ferns round its foot, between the roots.
	for _ = 1, 2 do
		local angle = random() * math.pi * 2
		fern(model, at(base, math.cos(angle) * reach * 0.8, 0, math.sin(angle) * reach * 0.8), reach * 0.35, random, 6)
	end
end

----------------------------------------------------------------------------------------------------------------

local ObstacleModels = {}

-- Fills `model` with an obstacle of this kind standing at `base`. Returns false for a kind with no builder.
function ObstacleModels.build(model: Model, kind: string, base: CFrame, hx: number, hz: number, seed: number): boolean
	local builder = builders[kind]
	if builder == nil then
		return false
	end
	builder(model, base, hx, hz, Build.random(1 + seed * 2147483000))
	return true
end

function ObstacleModels.has(kind: string): boolean
	return builders[kind] ~= nil
end

-- Scenery pieces for the banks that are not runway obstacles.
ObstacleModels.pine = pine
ObstacleModels.fern = fern
ObstacleModels.toadstool = toadstool
ObstacleModels.boulder = boulder
ObstacleModels.glow = glow
ObstacleModels.emitter = emitter

return ObstacleModels
