-- Magma Rain on this device (decided 1 Dec 2026; Config/Events.MAGMA). While it is on, the sky turns dark and volcanic
-- (DayNightController blends its light in by Weight(), fading in and out over a few seconds), and ash and embers drift
-- down round the camera. Every meteor the server sends (Net.MeteorFalling) shows a marker on the ground where it will
-- land: a dark red disc with a glowing rim, filling with glowing orange as the moment comes and pulsing faster. The
-- meteor itself is seen streaking down for its last second, trailing fire, and lands with a flash, a ring of fire, a
-- burst of embers and a scorch mark that fades; the camera shakes for anyone near.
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
-- The marker: its dark disc, its glowing rim, and the glow that fills it as the meteor comes.
local MARKER_DARK = Color3.fromRGB(70, 10, 6)
local MARKER_RIM = Color3.fromRGB(255, 60, 20)
local MARKER_FILL = Color3.fromRGB(255, 130, 30)
local RIM_WIDTH = 1.2
-- The marker sits this far above the ground, and lights it up round it, brighter as the meteor comes.
local MARKER_LIFT = 0.25
local MARKER_LIGHT = 3
-- The meteor: how big it is (studs), where it comes from (high up and ahead, down the runway, so players looking ahead
-- see it streak in), and how far away it starts falling (decided 1 Dec 2026: the owner could not see them, so they were
-- made bigger, and fall from higher for longer).
local ROCK_SIZE = 6
local FALL_FROM = Vector3.new(0.15, 1, 0.45).Unit
local FALL_DISTANCE = 420
local ROCK_COLOR = Color3.fromRGB(40, 26, 22)
local ROCK_GLOW = Color3.fromRGB(255, 96, 20)
-- Its landing: the flash, the ring of fire (how far it spreads, times the hit radius) and the scorch mark.
local FLASH_COLOR = Color3.fromRGB(255, 190, 90)
local FIRE_RING_COLOR = Color3.fromRGB(255, 90, 24)
local SCORCH_COLOR = Color3.fromRGB(28, 18, 16)
local IMPACT_TIME = 0.6
local SCORCH_TIME = 5
local SHAKE_RANGE = 90
-- Ash and embers drifting down round the camera: how many a second at full strength (fewer in Performance Mode).
local ASH_RATE = 70
local EMBER_RATE = 14
local ASH_COLOR = Color3.fromRGB(70, 62, 60)
local EMBER_COLOR = Color3.fromRGB(255, 120, 40)

type Shown = {
	meteor: { id: number, lateral: number, z: number, landAt: number, radius: number },
	marker: Model?,
	fill: BasePart?,
	rim: BasePart?,
	rock: Model?,
	landed: boolean,
}

local weight = 0
local folder: Folder
local shown: { [number]: Shown } = {}
local ashPart: Part? = nil
local ash: ParticleEmitter? = nil
local embers: ParticleEmitter? = nil

-- How far the sky has turned (0 = the usual light, 1 = Magma Rain's): DayNightController blends by this.
function MagmaRainController.Weight(): number
	return weight
end

local function newPart(name: string, parent: Instance): Part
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

local FLAT = CFrame.Angles(0, 0, math.pi / 2)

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
	dark.Transparency = 0.2
	local fill = disc("Fill", model, 0.1, MARKER_FILL, true)
	fill.Transparency = 0.15
	-- It lights up the ground round it, brighter as the meteor comes (updateMeteors).
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = MARKER_RIM
	light.Range = diameter * 1.2
	light.Brightness = 0
	light.Parent = rim
	model.Parent = folder
	entry.marker, entry.fill, entry.rim = model, fill, rim
end

local function buildRock(entry: Shown)
	local model = Instance.new("Model")
	model.Name = "Meteor"
	local core = newPart("Core", model)
	core.Size = Vector3.one * ROCK_SIZE
	core.Color = ROCK_COLOR
	core.Material = Enum.Material.Basalt
	model.PrimaryPart = core
	-- Glowing cracks: a few smaller glowing blocks poking out of it.
	for index, offset in { Vector3.new(0.9, 0.6, 0), Vector3.new(-0.7, -0.4, 0.8), Vector3.new(0, 0.8, -0.9) } do
		local glow = newPart("Glow" .. index, model)
		glow.Size = Vector3.one * ROCK_SIZE * 0.55
		glow.Color = ROCK_GLOW
		glow.Material = Enum.Material.Neon
		glow.CFrame = CFrame.new(offset * ROCK_SIZE * 0.35) * CFrame.Angles(index, index * 0.7, 0)
	end
	local light = Instance.new("PointLight")
	light.Color = ROCK_GLOW
	light.Brightness = 5
	light.Range = 40
	light.Parent = core
	-- Its long trail of fire and smoke.
	local fire = Instance.new("ParticleEmitter")
	fire.Name = "Trail"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 70, 20))
	fire.LightEmission = 1
	fire.Size = NumberSequence.new(ROCK_SIZE * 1.2, 0)
	fire.Transparency = NumberSequence.new(0.05, 1)
	fire.Lifetime = NumberRange.new(0.5, 0.9)
	fire.Rate = 140
	fire.Speed = NumberRange.new(2, 5)
	fire.SpreadAngle = Vector2.new(20, 20)
	fire.Parent = core
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Color = ColorSequence.new(Color3.fromRGB(60, 50, 48))
	smoke.Size = NumberSequence.new(ROCK_SIZE * 0.8, ROCK_SIZE * 2.2)
	smoke.Transparency = NumberSequence.new(0.35, 1)
	smoke.Lifetime = NumberRange.new(0.8, 1.3)
	smoke.Rate = 30
	smoke.Speed = NumberRange.new(1, 3)
	smoke.Parent = core
	model.Parent = folder
	entry.rock = model
end

-- The meteor hits the ground at `at`: a flash, a ring of fire, embers and a scorch mark, and a shake for anyone near.
local function impact(entry: Shown, at: Vector3)
	local radius = entry.meteor.radius
	local flash = newPart("Flash", folder)
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Color = FLASH_COLOR
	flash.Size = Vector3.one * radius
	flash.Transparency = 0.1
	flash.CFrame = CFrame.new(at + Vector3.new(0, radius * 0.3, 0))
	TweenService
		:Create(flash, TweenInfo.new(IMPACT_TIME * 0.6), { Size = Vector3.one * radius * 3.2, Transparency = 1 })
		:Play()
	local ring = disc("FireRing", folder, radius * 1.4, FIRE_RING_COLOR, true)
	ring.CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)) * FLAT
	ring.Transparency = 0.15
	local reach = radius * 4
	TweenService:Create(
		ring,
		TweenInfo.new(IMPACT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.12, reach, reach), Transparency = 1 }
	):Play()
	local scorch = disc("Scorch", folder, radius * 1.6, SCORCH_COLOR, false)
	scorch.CFrame = CFrame.new(at + Vector3.new(0, 0.08, 0)) * FLAT
	scorch.Transparency = 0.1
	TweenService:Create(scorch, TweenInfo.new(SCORCH_TIME, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
	local burst = Instance.new("ParticleEmitter")
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 210, 90), Color3.fromRGB(255, 70, 20))
	burst.LightEmission = 1
	burst.Size = NumberSequence.new(1.2, 0)
	burst.Lifetime = NumberRange.new(0.5, 1.1)
	burst.Speed = NumberRange.new(25, 55)
	burst.SpreadAngle = Vector2.new(70, 70)
	burst.Acceleration = Vector3.new(0, -60, 0)
	burst.Rate = 0
	burst.EmissionDirection = Enum.NormalId.Top
	burst.Parent = flash
	burst:Emit(if PerformanceController.IsOn() then 14 else 36)
	task.delay(IMPACT_TIME + 0.6, function()
		flash:Destroy()
		ring:Destroy()
	end)
	task.delay(SCORCH_TIME + 0.1, function()
		scorch:Destroy()
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		local distance = (camera.CFrame.Position - at).Magnitude
		if distance < SHAKE_RANGE then
			EggController.ShakeCamera(1.4 * (1 - distance / SHAKE_RANGE), 0.45)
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
	entry.marker, entry.fill, entry.rim, entry.rock = nil, nil, nil, nil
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

local function updateMeteors()
	local now = Workspace:GetServerTimeNow()
	local camera = Workspace.CurrentCamera
	local cameraPosition = if camera then camera.CFrame.Position else Vector3.zero
	for id, entry in shown do
		local meteor = entry.meteor
		local left = meteor.landAt - now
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
		-- The marker fills with glow as the moment comes, pulsing faster.
		local progress = math.clamp(1 - left / Events.MAGMA.warning, 0, 1)
		local diameter = meteor.radius * 2
		local flat = CFrame.new(at + Vector3.new(0, MARKER_LIFT, 0)) * FLAT
		local rim, fill = entry.rim :: BasePart, entry.fill :: BasePart
		local marker = entry.marker :: Model
		local dark = marker:FindFirstChild("Dark") :: BasePart
		rim.CFrame = flat * CFrame.new(0.06, 0, 0)
		dark.CFrame = flat * CFrame.new(0.1, 0, 0)
		local filled = math.max(0.1, (diameter - RIM_WIDTH * 2) * progress)
		fill.Size = Vector3.new(0.12, filled, filled)
		fill.CFrame = flat * CFrame.new(0.14, 0, 0)
		local pulse = 0.5 + 0.5 * math.sin(now * (6 + 18 * progress))
		rim.Transparency = 0.1 + 0.35 * pulse
		local glow = rim:FindFirstChild("Glow")
		if glow and glow:IsA("PointLight") then
			glow.Brightness = MARKER_LIGHT * progress * (0.6 + 0.4 * pulse)
		end
		-- The meteor streaks in for its last seconds.
		if left <= Events.MAGMA.fallTime then
			if entry.rock == nil then
				buildRock(entry)
			end
			local rock = entry.rock :: Model
			local along = left / Events.MAGMA.fallTime
			local position = at + Vector3.new(0, ROCK_SIZE * 0.5, 0) + FALL_FROM * FALL_DISTANCE * along
			rock:PivotTo(CFrame.lookAt(position, at) * CFrame.Angles(now * 5, now * 3, 0))
		end
	end
end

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
	updateAsh()
	updateMeteors()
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
