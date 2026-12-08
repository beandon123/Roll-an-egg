-- Magma Rain on this device (decided 1 Dec 2026; Config/Events.MAGMA; made "much cooler" 2 Dec 2026, at the owner's
-- request: the meteors, their landings and the colour of the sky).
--
--     The sky       While it is on, the sky turns volcanic: near black crimson overhead, glowing ember red towards
--                   the horizon, with dark blocky ash clouds drifting across it. Roblox's own sky can only change colour
--                   with the time of day, so this device hangs a shell of parts round its camera (MagmaSky: a ceiling
--                   high above and walls far off, out past the fog). The fog colours whatever is far away, so the walls
--                   take the fog's ember red and the ceiling fades from dark crimson overhead into it.
--                   DayNightController blends the warm, smoky light in by Weight(), over a few seconds, and ash and
--                   embers drift down round the camera.
--     The marker    Every meteor the server sends (Net.MeteorFalling) shows a marker on the ground where it will land:
--                   a scorched disc with a glowing rim and a ring of glowing blocks turning round it, filling with
--                   glowing orange as the moment comes, pulsing faster, with embers rising from it.
--     The meteor    A lumpy blocky rock cracked with glowing magma, wrapped in a hot glow, streaking down out of the
--                   clouds for its last seconds with a ribbon of fire behind it and a trail of smoke that hangs in the sky.
--     The landing   A blinding flash, a shockwave rolling out across the ground, a pillar of fire, embers and chunks of rock
--                   flung out in every direction, and a crater: a ring of broken rock round a pool of lava that cools from
--                   white-hot to black and smokes, then sinks away. The camera shakes for anyone near.
--
-- What it does to riders and eggs is the server's (Logic/RunwaySim); this only shows it. Each device works out when
-- from the shared clock, so everyone sees the same meteor land at the same moment.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local CycleClock = Load.shared("CycleClock")
local Events = Load.shared("Config", "Events")
local Net = Load.shared("Net")
local Runway = Load.shared("Runway")

local EggController = require(script.Parent.EggController)
local PerformanceController = require(script.Parent.PerformanceController)

local MagmaRainController = {}

-- Seconds the sky takes to turn, as Magma Rain begins and ends.
local FADE_TIME = 3
-- Meteors further than this from the camera are not drawn (they still land).
local DRAW_RANGE = 900

-- The sky: a ceiling this high above the camera, and walls this far off round it (past where the fog hides everything,
-- so they are all fog). The ceiling's own colour shows overhead, where it is nearest; further off it fades into the fog.
local SKY_HEIGHT = 230
local SKY_REACH = 1000
local SKY_CEILING = Color3.fromRGB(30, 4, 8)
-- Ash clouds: how many, how high above the camera, how far round it they spread, and how fast they drift.
local CLOUDS = 18
local CLOUD_LOW, CLOUD_HIGH = 125, 195
local CLOUD_SPREAD = 900
local CLOUD_DRIFT = Vector3.new(7, 0, 4)
local CLOUD_COLOR = Color3.fromRGB(52, 36, 36)
local CLOUD_DARK = Color3.fromRGB(32, 22, 26)

-- The marker: its scorched disc, its glowing rim, the glow that fills it as the meteor comes, and the ring of glowing
-- blocks turning round it.
local MARKER_DARK = Color3.fromRGB(58, 8, 6)
local MARKER_RIM = Color3.fromRGB(255, 56, 20)
local MARKER_FILL = Color3.fromRGB(255, 140, 36)
local RIM_WIDTH = 1.2
local RING_BLOCKS = 10
local RING_SPIN = 1.6
-- The marker sits this far above the ground, and lights it up round it, brighter as the meteor comes.
local MARKER_LIFT = 0.25
local MARKER_LIGHT = 4

-- The meteor: how big it is (studs), where it comes from (high up and ahead, down the runway, so players looking ahead
-- see it streak in), and how far away it starts falling (decided 1 Dec 2026: the owner could not see them, so they were
-- made bigger, and fall from higher for longer).
local ROCK_SIZE = 7
local FALL_FROM = Vector3.new(0.15, 1, 0.38).Unit
local FALL_DISTANCE = 330
local ROCK_COLOR = Color3.fromRGB(42, 28, 26)
local ROCK_DARK = Color3.fromRGB(26, 18, 18)
local ROCK_GLOW = Color3.fromRGB(255, 110, 24)
local ROCK_HOT = Color3.fromRGB(255, 214, 90)

-- The landing: the flash, the shockwave (how far it spreads, times the hit radius), the rocks thrown out, and the
-- crater, whose lava cools over COOL_TIME and which sinks away after CRATER_TIME.
local FLASH_COLOR = Color3.fromRGB(255, 226, 150)
local WAVE_COLOR = Color3.fromRGB(255, 120, 40)
local IMPACT_TIME = 0.7
local WAVE_REACH = 4.5
local DEBRIS = 12
local DEBRIS_TIME = 2.4
local GRAVITY = 110
local CRATER_TIME = 8
local COOL_TIME = 6
local LAVA_HOT = Color3.fromRGB(255, 236, 140)
local LAVA_WARM = Color3.fromRGB(255, 92, 24)
local LAVA_COOL = Color3.fromRGB(60, 14, 10)
local SHAKE_RANGE = 120

-- Ash and embers drifting down round the camera: how many a second at full strength (fewer in Performance Mode).
local ASH_RATE = 70
local EMBER_RATE = 18
local ASH_COLOR = Color3.fromRGB(70, 62, 60)
local EMBER_COLOR = Color3.fromRGB(255, 120, 40)

local FLAT = CFrame.Angles(0, 0, math.pi / 2)

type Shown = {
	meteor: { id: number, lateral: number, z: number, landAt: number, radius: number },
	marker: Model?,
	fill: BasePart?,
	rim: BasePart?,
	dark: BasePart?,
	ring: { BasePart }?,
	rock: Model?,
	head: BasePart?,
	landed: boolean,
}

-- A chunk of rock thrown out by a landing, flying until it lands, then fading.
type Chunk = { part: BasePart, from: Vector3, velocity: Vector3, spin: Vector3, born: number, ground: number }

-- A block of an ash cloud: where it sits in the cloud field (it drifts, and wraps round the camera).
type CloudBlock = { part: BasePart, offset: Vector3 }

local weight = 0
local folder: Folder
local shown: { [number]: Shown } = {}
local chunks: { Chunk } = {}
local ashPart: Part? = nil
local ash: ParticleEmitter? = nil
local embers: ParticleEmitter? = nil
local sky: Model? = nil
local skyParts: { BasePart } = {}
local ceiling: BasePart? = nil
local walls: { { part: BasePart, direction: Vector3 } } = {}
local cloudBlocks: { CloudBlock } = {}

-- How far the sky has turned (0 = the usual light, 1 = Magma Rain's): DayNightController blends by this.
function MagmaRainController.Weight(): number
	return weight
end

local function newPart(name: string, parent: Instance?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- A flat disc lying on the ground, `diameter` studs across.
local function disc(name: string, parent: Instance, diameter: number, color: Color3, neon: boolean): Part
	local part = newPart(name, parent)
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.12, diameter, diameter)
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	return part
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- A small random number generator of this device's own, so the sky's clouds are laid out the same every time.
local function seeded(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

----------------------------------------------------------------------------------------------------------------
-- The sky

local function buildSky()
	local model = Instance.new("Model")
	model.Name = "MagmaSky"
	local top = newPart("Ceiling", model)
	top.Size = Vector3.new(2048, 2, 2048)
	top.Color = SKY_CEILING
	top.Material = Enum.Material.Neon
	ceiling = top
	table.insert(skyParts, top)
	for _, direction in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local wall = newPart("Wall", model)
		wall.Size = Vector3.new(2048, 1200, 2)
		wall.Color = SKY_CEILING
		wall.Material = Enum.Material.Neon
		table.insert(walls, { part = wall, direction = direction })
		table.insert(skyParts, wall)
	end
	-- Blocky ash clouds: a few dark slabs heaped together.
	local random = seeded(424242)
	for _ = 1, CLOUDS do
		local centre = Vector3.new(
			(random() * 2 - 1) * CLOUD_SPREAD,
			CLOUD_LOW + random() * (CLOUD_HIGH - CLOUD_LOW),
			(random() * 2 - 1) * CLOUD_SPREAD
		)
		local width, depth = 90 + random() * 120, 70 + random() * 90
		for piece = 1, 5 do
			local block = newPart("Cloud", model)
			local scale = if piece == 1 then 1 else 0.4 + random() * 0.4
			block.Size = Vector3.new(width * scale, 12 + random() * 18, depth * scale)
			block.Color = if piece % 2 == 0 then CLOUD_DARK else CLOUD_COLOR
			block.Material = Enum.Material.SmoothPlastic
			local offset = centre
				+ Vector3.new((random() * 2 - 1) * width * 0.45, random() * 14 - 4, (random() * 2 - 1) * depth * 0.45)
			table.insert(cloudBlocks, { part = block, offset = offset })
			table.insert(skyParts, block)
		end
	end
	sky = model
end

-- Keeps the sky round the camera: the ceiling and walls move with it, and the clouds drift over the world, wrapping
-- round so there are always some overhead.
local function updateSky()
	local camera = Workspace.CurrentCamera
	if weight <= 0.001 or camera == nil then
		if sky and sky.Parent then
			sky.Parent = nil
		end
		return
	end
	if sky == nil then
		buildSky()
	end
	local model = sky :: Model
	local at = camera.CFrame.Position
	local fade = 1 - weight
	local top = ceiling :: BasePart
	top.CFrame = CFrame.new(at + Vector3.new(0, SKY_HEIGHT, 0))
	for _, wall in walls do
		wall.part.CFrame = CFrame.lookAt(at + wall.direction * SKY_REACH, at) * CFrame.new(0, SKY_HEIGHT - 600, 0)
	end
	local drift = CLOUD_DRIFT * now()
	local span = CLOUD_SPREAD * 2
	for _, block in cloudBlocks do
		local x = (block.offset.X + drift.X - at.X + CLOUD_SPREAD) % span - CLOUD_SPREAD
		local z = (block.offset.Z + drift.Z - at.Z + CLOUD_SPREAD) % span - CLOUD_SPREAD
		block.part.CFrame = CFrame.new(at.X + x, at.Y + block.offset.Y, at.Z + z)
	end
	for _, part in skyParts do
		part.Transparency = fade
	end
	if model.Parent ~= folder then
		model.Parent = folder
	end
end

----------------------------------------------------------------------------------------------------------------
-- Meteors

-- Where a meteor lands, at its copy nearest the camera (the endless last zone repeats).
local function landingPoint(meteor, cameraZ: number): Vector3
	local z = Runway.nearestImage(meteor.z, cameraZ)
	return Vector3.new(Runway.worldX(meteor.lateral, z), Runway.surfaceY(z), z)
end

local function buildMarker(entry: Shown)
	local model = Instance.new("Model")
	model.Name = "MeteorMarker"
	local diameter = entry.meteor.radius * 2
	local rim = disc("Rim", model, diameter, MARKER_RIM, true)
	rim.Transparency = 0.25
	local dark = disc("Dark", model, diameter - RIM_WIDTH * 2, MARKER_DARK, false)
	dark.Transparency = 0.15
	local fill = disc("Fill", model, 0.1, MARKER_FILL, true)
	fill.Transparency = 0.1
	-- A ring of glowing blocks turning round the rim.
	local ring = {}
	for index = 1, RING_BLOCKS do
		local block = newPart("Ring" .. index, model)
		block.Size = Vector3.new(1.1, 0.5, 2.4)
		block.Color = MARKER_RIM
		block.Material = Enum.Material.Neon
		table.insert(ring, block)
	end
	-- It lights up the ground round it, brighter as the meteor comes (updateMeteors).
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = MARKER_RIM
	light.Range = diameter * 1.3
	light.Brightness = 0
	light.Parent = rim
	-- Embers rising off it, more as the meteor comes.
	local rising = Instance.new("ParticleEmitter")
	rising.Name = "Rising"
	rising.Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 60, 20))
	rising.LightEmission = 1
	rising.Size = NumberSequence.new(0.5, 0)
	rising.Lifetime = NumberRange.new(0.8, 1.4)
	rising.Speed = NumberRange.new(6, 14)
	rising.SpreadAngle = Vector2.new(12, 12)
	rising.EmissionDirection = Enum.NormalId.Right
	rising.Rate = 0
	rising.Parent = fill
	model.Parent = folder
	entry.marker, entry.fill, entry.rim, entry.dark, entry.ring = model, fill, rim, dark, ring
end

local function buildRock(entry: Shown)
	local model = Instance.new("Model")
	model.Name = "Meteor"
	-- The rock tumbles; its glow, light, trails and fire go on a part that does not (Head), so the trails stay wide.
	local core = newPart("Core", model)
	core.Size = Vector3.one * ROCK_SIZE
	core.Color = ROCK_COLOR
	core.Material = Enum.Material.Basalt
	model.PrimaryPart = core
	-- Lumps of dark rock, and glowing magma between them.
	local lumps = {
		{ Vector3.new(0.55, 0.3, 0.1), 0.6, false },
		{ Vector3.new(-0.5, -0.35, 0.3), 0.65, false },
		{ Vector3.new(0.1, 0.55, -0.45), 0.55, false },
		{ Vector3.new(-0.2, -0.5, -0.5), 0.5, false },
		{ Vector3.new(0.45, -0.45, 0.4), 0.45, true },
		{ Vector3.new(-0.55, 0.45, -0.1), 0.45, true },
		{ Vector3.new(0.05, 0.1, 0.62), 0.42, true },
		{ Vector3.new(0.3, 0.6, 0.35), 0.35, true },
	}
	for index, lump in lumps do
		local piece = newPart(if lump[3] then "Magma" else "Lump", model)
		piece.Size = Vector3.one * ROCK_SIZE * lump[2]
		piece.Color = if lump[3] then ROCK_GLOW elseif index % 2 == 0 then ROCK_DARK else ROCK_COLOR
		piece.Material = if lump[3] then Enum.Material.Neon else Enum.Material.Basalt
		piece.CFrame = CFrame.new(lump[1] * ROCK_SIZE) * CFrame.Angles(index, index * 0.7, index * 0.3)
	end

	local head = newPart("Head", model)
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.one * ROCK_SIZE * 1.9
	head.Color = ROCK_GLOW
	head.Material = Enum.Material.Neon
	head.Transparency = 0.72
	local light = Instance.new("PointLight")
	light.Color = ROCK_GLOW
	light.Brightness = 6
	light.Range = 55
	light.Parent = head
	-- A ribbon of fire behind it, and a trail of smoke that hangs in the sky after it has gone.
	local low = Instance.new("Attachment")
	low.Position = Vector3.new(-ROCK_SIZE * 0.55, 0, 0)
	low.Parent = head
	local high = Instance.new("Attachment")
	high.Position = Vector3.new(ROCK_SIZE * 0.55, 0, 0)
	high.Parent = head
	local fire = Instance.new("Trail")
	fire.Name = "FireTrail"
	fire.Attachment0, fire.Attachment1 = low, high
	fire.FaceCamera = true
	fire.LightEmission = 1
	fire.Lifetime = 0.45
	fire.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, ROCK_HOT),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 120, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 24, 10)),
	})
	fire.Transparency = NumberSequence.new(0, 1)
	fire.WidthScale = NumberSequence.new(1.2, 0.15)
	fire.Parent = head
	if not PerformanceController.IsOn() then
		local wideLow = Instance.new("Attachment")
		wideLow.Position = Vector3.new(-ROCK_SIZE * 0.9, 0, 0)
		wideLow.Parent = head
		local wideHigh = Instance.new("Attachment")
		wideHigh.Position = Vector3.new(ROCK_SIZE * 0.9, 0, 0)
		wideHigh.Parent = head
		local smoke = Instance.new("Trail")
		smoke.Name = "SmokeTrail"
		smoke.Attachment0, smoke.Attachment1 = wideLow, wideHigh
		smoke.FaceCamera = true
		smoke.Lifetime = 1.8
		smoke.Color = ColorSequence.new(Color3.fromRGB(80, 62, 58), Color3.fromRGB(40, 32, 32))
		smoke.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.08, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		smoke.WidthScale = NumberSequence.new(0.6, 1.6)
		smoke.Parent = head
	end
	local flames = Instance.new("ParticleEmitter")
	flames.Name = "Flames"
	flames.Color = ColorSequence.new(ROCK_HOT, Color3.fromRGB(255, 70, 20))
	flames.LightEmission = 1
	flames.Size = NumberSequence.new(ROCK_SIZE * 1.1, 0)
	flames.Transparency = NumberSequence.new(0.1, 1)
	flames.Lifetime = NumberRange.new(0.3, 0.6)
	flames.Rate = if PerformanceController.IsOn() then 50 else 120
	flames.Speed = NumberRange.new(2, 6)
	flames.SpreadAngle = Vector2.new(25, 25)
	flames.Parent = head
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Color = ColorSequence.new(ROCK_HOT)
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Lifetime = NumberRange.new(0.4, 0.9)
	sparks.Rate = if PerformanceController.IsOn() then 15 else 45
	sparks.Speed = NumberRange.new(15, 30)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 2
	sparks.Parent = head

	model.Parent = folder
	entry.rock, entry.head = model, head
end

-- A chunk of rock flung out of the crater.
local function throwChunk(at: Vector3, radius: number, hot: boolean)
	local part = newPart(if hot then "Ember" else "Chunk", folder)
	part.Size = Vector3.one * (0.9 + math.random() * 1.6)
	part.Color = if hot then ROCK_GLOW else ROCK_COLOR
	part.Material = if hot then Enum.Material.Neon else Enum.Material.Basalt
	local angle = math.random() * math.pi * 2
	local out = radius * (2 + math.random() * 3)
	local velocity = Vector3.new(math.cos(angle) * out, 35 + math.random() * 35, math.sin(angle) * out)
	local from = at + Vector3.new(0, 1.5, 0)
	part.CFrame = CFrame.new(from)
	table.insert(chunks, {
		part = part,
		from = from,
		velocity = velocity,
		spin = Vector3.new(math.random() * 8 - 4, math.random() * 8 - 4, math.random() * 8 - 4),
		born = now(),
		ground = at.Y,
	})
end

-- Flies the thrown rocks on, lands them, and fades them away.
local function updateChunks()
	local time = now()
	for index = #chunks, 1, -1 do
		local chunk = chunks[index]
		local age = time - chunk.born
		if age >= DEBRIS_TIME then
			chunk.part:Destroy()
			table.remove(chunks, index)
			continue
		end
		local position = chunk.from + chunk.velocity * age - Vector3.new(0, GRAVITY * 0.5 * age * age, 0)
		local rest = chunk.ground + chunk.part.Size.Y / 2
		local spin = chunk.spin * math.min(age, 1.2)
		if position.Y < rest then
			position = Vector3.new(position.X, rest, position.Z)
		end
		chunk.part.CFrame = CFrame.new(position) * CFrame.Angles(spin.X, spin.Y, spin.Z)
		chunk.part.Transparency = math.clamp((age - (DEBRIS_TIME - 0.7)) / 0.7, 0, 1)
	end
end

-- The crater a meteor leaves: a ring of broken rock round a pool of lava that cools from white-hot to black and smokes,
-- then the whole thing sinks into the ground. Named "Scorch".
local function buildCrater(at: Vector3, radius: number)
	local crater = Instance.new("Model")
	crater.Name = "Scorch"
	local performance = PerformanceController.IsOn()
	local scorch = disc("Burn", crater, radius * 2.6, Color3.fromRGB(26, 16, 14), false)
	scorch.CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * FLAT
	scorch.Transparency = 0.15
	local pool = disc("Lava", crater, radius * 1.3, LAVA_HOT, true)
	pool.CFrame = CFrame.new(at + Vector3.new(0, 0.22, 0)) * FLAT
	local light = Instance.new("PointLight")
	light.Color = LAVA_WARM
	light.Range = radius * 3
	light.Brightness = 4
	light.Parent = pool
	-- The rim: blocks of rock pushed up and tipped outwards.
	local rocks = if performance then 7 else 11
	for index = 1, rocks do
		local angle = (index / rocks) * math.pi * 2 + math.random() * 0.3
		local size = Vector3.new(1.8 + math.random() * 1.6, 1.4 + math.random() * 1.8, 1.8 + math.random() * 1.4)
		local block = newPart("Rim", crater)
		block.Size = size
		block.Color = if index % 3 == 0 then ROCK_DARK else ROCK_COLOR
		block.Material = Enum.Material.Basalt
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		block.CFrame = CFrame.lookAt(at + out * radius * 0.85, at + out * radius * 2)
			* CFrame.new(0, size.Y * 0.25, 0)
			* CFrame.Angles(math.rad(-25 - math.random() * 20), 0, 0)
	end
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Color = ColorSequence.new(Color3.fromRGB(70, 56, 52), Color3.fromRGB(40, 34, 34))
	smoke.Size = NumberSequence.new(radius * 0.5, radius * 1.4)
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(2.5, 3.5)
	smoke.Speed = NumberRange.new(5, 10)
	smoke.SpreadAngle = Vector2.new(15, 15)
	smoke.EmissionDirection = Enum.NormalId.Right
	smoke.Rate = if performance then 4 else 10
	smoke.Parent = pool
	crater.Parent = folder

	-- The lava cools: white-hot, then orange, then dark; the smoke dies down as it does.
	TweenService:Create(pool, TweenInfo.new(COOL_TIME * 0.3, Enum.EasingStyle.Quad), { Color = LAVA_WARM }):Play()
	task.delay(COOL_TIME * 0.3, function()
		if pool.Parent then
			TweenService:Create(pool, TweenInfo.new(COOL_TIME * 0.7, Enum.EasingStyle.Linear), { Color = LAVA_COOL })
				:Play()
			TweenService:Create(light, TweenInfo.new(COOL_TIME * 0.7, Enum.EasingStyle.Linear), { Brightness = 0 })
				:Play()
		end
	end)
	task.delay(COOL_TIME, function()
		smoke.Enabled = false
	end)
	-- Then it all sinks away.
	task.delay(CRATER_TIME - 1.2, function()
		for _, part in crater:GetChildren() do
			if part:IsA("BasePart") then
				TweenService:Create(part, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = part.CFrame - Vector3.new(0, 2.5, 0),
					Transparency = 1,
				}):Play()
			end
		end
	end)
	task.delay(CRATER_TIME + 0.1, function()
		crater:Destroy()
	end)
end

-- The meteor hits the ground at `at`: a flash, a shockwave, a pillar of fire, embers and rocks thrown out, a crater,
-- and a shake for anyone near.
local function impact(entry: Shown, at: Vector3)
	local radius = entry.meteor.radius
	local performance = PerformanceController.IsOn()
	local flash = newPart("Flash", folder)
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Color = FLASH_COLOR
	flash.Size = Vector3.one * radius
	flash.Transparency = 0.05
	flash.CFrame = CFrame.new(at + Vector3.new(0, radius * 0.3, 0))
	TweenService
		:Create(flash, TweenInfo.new(IMPACT_TIME * 0.5), { Size = Vector3.one * radius * 3.4, Transparency = 1 })
		:Play()
	local blaze = Instance.new("PointLight")
	blaze.Color = Color3.fromRGB(255, 160, 70)
	blaze.Range = 60
	blaze.Brightness = 10
	blaze.Parent = flash
	TweenService:Create(blaze, TweenInfo.new(IMPACT_TIME), { Brightness = 0 }):Play()

	-- The shockwave: a glowing ring racing out across the ground, and a ring of dust behind it.
	local wave = disc("Shockwave", folder, radius * 1.2, WAVE_COLOR, true)
	wave.CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0)) * FLAT
	wave.Transparency = 0.2
	local reach = radius * WAVE_REACH
	TweenService:Create(
		wave,
		TweenInfo.new(IMPACT_TIME, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.12, reach, reach), Transparency = 1 }
	):Play()
	local ring = Instance.new("ParticleEmitter")
	ring.Name = "Ring"
	ring.Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
	ring.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ring.Color = ColorSequence.new(Color3.fromRGB(255, 180, 90), Color3.fromRGB(150, 110, 90))
	ring.LightEmission = 0.6
	ring.Size = NumberSequence.new(radius, reach * 0.75)
	ring.Transparency = NumberSequence.new(0.1, 1)
	ring.Lifetime = NumberRange.new(IMPACT_TIME)
	ring.Speed = NumberRange.new(0.01)
	ring.EmissionDirection = Enum.NormalId.Top
	ring.Rate = 0
	ring.Parent = flash
	ring:Emit(1)

	-- A pillar of fire, and embers sprayed out.
	local pillar = Instance.new("ParticleEmitter")
	pillar.Name = "Pillar"
	pillar.Color = ColorSequence.new(LAVA_HOT, Color3.fromRGB(255, 70, 20))
	pillar.LightEmission = 1
	pillar.Size = NumberSequence.new(radius * 0.9, 0)
	pillar.Transparency = NumberSequence.new(0.05, 1)
	pillar.Lifetime = NumberRange.new(0.4, 0.8)
	pillar.Speed = NumberRange.new(30, 60)
	pillar.SpreadAngle = Vector2.new(14, 14)
	pillar.EmissionDirection = Enum.NormalId.Top
	pillar.Rate = 0
	pillar.Parent = flash
	pillar:Emit(if performance then 10 else 26)
	local burst = Instance.new("ParticleEmitter")
	burst.Name = "Embers"
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 210, 90), Color3.fromRGB(255, 70, 20))
	burst.LightEmission = 1
	burst.Size = NumberSequence.new(1.2, 0)
	burst.Lifetime = NumberRange.new(0.6, 1.3)
	burst.Speed = NumberRange.new(30, 60)
	burst.SpreadAngle = Vector2.new(75, 75)
	burst.Acceleration = Vector3.new(0, -70, 0)
	burst.Rate = 0
	burst.EmissionDirection = Enum.NormalId.Top
	burst.Parent = flash
	burst:Emit(if performance then 16 else 44)
	task.delay(IMPACT_TIME + 1.4, function()
		flash:Destroy()
		wave:Destroy()
	end)

	-- Rocks thrown out, some still glowing.
	for index = 1, if performance then DEBRIS // 2 else DEBRIS do
		throwChunk(at, radius, index % 3 == 0)
	end
	buildCrater(at, radius)

	local camera = Workspace.CurrentCamera
	if camera then
		local distance = (camera.CFrame.Position - at).Magnitude
		if distance < SHAKE_RANGE then
			EggController.ShakeCamera(1.8 * (1 - distance / SHAKE_RANGE), 0.55)
		end
	end
end

local function clear(entry: Shown)
	if entry.marker then
		entry.marker:Destroy()
	end
	if entry.rock then
		entry.rock:Destroy()
	end
	entry.marker, entry.fill, entry.rim, entry.dark, entry.ring, entry.rock, entry.head =
		nil, nil, nil, nil, nil, nil, nil
end

local function addMeteor(meteor)
	if typeof(meteor) ~= "table" or typeof(meteor.id) ~= "number" or shown[meteor.id] then
		return
	end
	for _, key in { "lateral", "z", "landAt", "radius" } do
		if typeof(meteor[key]) ~= "number" or meteor[key] ~= meteor[key] then
			return
		end
	end
	shown[meteor.id] = { meteor = meteor, landed = false }
end

-- The meteors still falling when this player joined (the runway snapshot).
function MagmaRainController.LoadSnapshot(list)
	if typeof(list) ~= "table" then
		return
	end
	for _, meteor in list do
		addMeteor(meteor)
	end
end

local function updateMarker(entry: Shown, at: Vector3, left: number, time: number)
	local meteor = entry.meteor
	local progress = math.clamp(1 - left / Events.MAGMA.warning, 0, 1)
	local diameter = meteor.radius * 2
	local flat = CFrame.new(at + Vector3.new(0, MARKER_LIFT, 0)) * FLAT
	local rim, fill, dark = entry.rim :: BasePart, entry.fill :: BasePart, entry.dark :: BasePart
	rim.CFrame = flat * CFrame.new(0.06, 0, 0)
	dark.CFrame = flat * CFrame.new(0.1, 0, 0)
	local filled = math.max(0.1, (diameter - RIM_WIDTH * 2) * progress)
	fill.Size = Vector3.new(0.12, filled, filled)
	fill.CFrame = flat * CFrame.new(0.14, 0, 0)
	local pulse = 0.5 + 0.5 * math.sin(time * (6 + 18 * progress))
	rim.Transparency = 0.1 + 0.35 * pulse
	local glow = rim:FindFirstChild("Glow")
	if glow and glow:IsA("PointLight") then
		glow.Brightness = MARKER_LIGHT * progress * (0.6 + 0.4 * pulse)
	end
	local rising = fill:FindFirstChild("Rising")
	if rising and rising:IsA("ParticleEmitter") then
		rising.Rate = 6 + 30 * progress
	end
	-- The ring of blocks turns round the rim, faster as the meteor comes, and closes in a little.
	local spin = time * RING_SPIN * (1 + progress * 2)
	local ringRadius = meteor.radius + 1.2 - progress * 0.8
	for index, block in entry.ring :: { BasePart } do
		local angle = spin + (index / RING_BLOCKS) * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local spot = at + out * ringRadius + Vector3.new(0, 0.4 + 0.25 * pulse, 0)
		block.CFrame = CFrame.lookAt(spot, spot + Vector3.new(-out.Z, 0, out.X))
		block.Transparency = 0.25 * (1 - progress)
	end
end

local function updateMeteors()
	local time = now()
	local camera = Workspace.CurrentCamera
	local cameraPosition = if camera then camera.CFrame.Position else Vector3.zero
	for id, entry in shown do
		local meteor = entry.meteor
		local left = meteor.landAt - time
		if left <= 0 then
			if not entry.landed then
				entry.landed = true
				local at = landingPoint(meteor, cameraPosition.Z)
				local near = (at - cameraPosition).Magnitude <= DRAW_RANGE
				clear(entry)
				if near then
					impact(entry, at)
				end
			end
			shown[id] = nil
			continue
		end
		local at = landingPoint(meteor, cameraPosition.Z)
		if (at - cameraPosition).Magnitude > DRAW_RANGE then
			clear(entry)
			continue
		end
		if entry.marker == nil then
			buildMarker(entry)
		end
		updateMarker(entry, at, left, time)
		-- The meteor streaks in for its last seconds, faster as it comes.
		if left <= Events.MAGMA.fallTime then
			if entry.rock == nil then
				buildRock(entry)
			end
			local rock, head = entry.rock :: Model, entry.head :: BasePart
			local along = left / Events.MAGMA.fallTime
			local eased = along ^ 1.25
			local position = at + Vector3.new(0, ROCK_SIZE * 0.5, 0) + FALL_FROM * FALL_DISTANCE * eased
			rock:PivotTo(CFrame.lookAt(position, at) * CFrame.Angles(time * 5, time * 3, 0))
			head.CFrame = CFrame.lookAt(position, at)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Ash and embers

local function buildAsh()
	local part = newPart("MagmaAsh", folder)
	part.Transparency = 1
	part.Size = Vector3.new(160, 1, 160)
	local function emitter(name: string, color: Color3, size: number, light: number): ParticleEmitter
		local particles = Instance.new("ParticleEmitter")
		particles.Name = name
		particles.Color = ColorSequence.new(color)
		particles.LightEmission = light
		particles.Size = NumberSequence.new(size)
		particles.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.2),
			NumberSequenceKeypoint.new(0.85, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		particles.Lifetime = NumberRange.new(5, 8)
		particles.Speed = NumberRange.new(5, 11)
		particles.EmissionDirection = Enum.NormalId.Bottom
		particles.SpreadAngle = Vector2.new(25, 25)
		particles.RotSpeed = NumberRange.new(-60, 60)
		particles.Rotation = NumberRange.new(0, 360)
		particles.Rate = 0
		particles.Enabled = false
		particles.Parent = part
		return particles
	end
	ash = emitter("Ash", ASH_COLOR, 0.35, 0)
	embers = emitter("Embers", EMBER_COLOR, 0.25, 1)
	ashPart = part
end

local function updateAsh()
	if weight <= 0.02 then
		if ash and ash.Enabled then
			ash.Enabled = false
			(embers :: ParticleEmitter).Enabled = false
		end
		return
	end
	if ashPart == nil then
		buildAsh()
	end
	local camera = Workspace.CurrentCamera
	if camera and ashPart then
		ashPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 40, 0))
	end
	local scale = weight * (if PerformanceController.IsOn() then 0.35 else 1)
	local ashEmitter, emberEmitter = ash :: ParticleEmitter, embers :: ParticleEmitter
	ashEmitter.Rate = ASH_RATE * scale
	emberEmitter.Rate = EMBER_RATE * scale
	ashEmitter.Enabled = true
	emberEmitter.Enabled = true
end

local function update(deltaTime: number)
	local on = CycleClock.eventsOn(Workspace:GetAttribute(CycleClock.EVENT_ATTRIBUTE)).MagmaRain == true
	local target = if on then 1 else 0
	local step = deltaTime / FADE_TIME
	weight = if weight < target then math.min(target, weight + step) else math.max(target, weight - step)
	updateSky()
	updateAsh()
	updateMeteors()
	updateChunks()
end

function MagmaRainController.Init()
	folder = Instance.new("Folder")
	folder.Name = "MagmaRain"
	folder.Parent = Workspace
	Net.MeteorFalling.OnClientEvent:Connect(addMeteor)
end

function MagmaRainController.Start()
	RunService.RenderStepped:Connect(update)
end

return MagmaRainController
