-- Animates the obstacles on this device, in time with Shared/Obstacles, so what a rider sees is exactly what the server
-- counts:
--   * Knocked (decided 26 Nov 2026: "they should also shake and then disappear after being hit"): an obstacle someone
--     ran into, on an egg or a pet, shakes, sinks into the ground in a puff of dust as it fades away, and later rises
--     back out of it (Obstacles.knockLook, Config/Obstacles KNOCK_*). The server says when each was hit
--     (Net.ObstacleKnocked, and the snapshot for a player who has just joined); the rider's own device starts it the
--     moment they hit it (Knock). This device's list is also what its hit checks use (Knocked).
--   * Timed: the ones that go off now and then (sand geysers, lava vents, giant flytraps, and the shelved giant
--     clams):
--         Warning  the vent puffs smoke or sand, or the flytrap's jaw trembles: get out of the way
--         Active   the geyser or lava shoots up, or the flytrap snaps shut
--         Idle     harmless
-- The map is built by the server (MapService); each obstacle is a Model with its ObstacleId, holding the parts named
-- in Map/ObstacleModels. With streaming on, obstacles far away may not be loaded, so the list is refreshed now and then.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local Obstacles = Load.shared("Obstacles")
local Runway = Load.shared("Runway")

local ObstacleController = {}

-- How the flytrap's (or clam's) lid sits: open when idle, shut when active.
local LID_OPEN = math.rad(60)
-- How long a burst takes to shoot up to full height, in seconds.
local BURST_RISE = 0.18
local REFRESH_INTERVAL = 1

-- A knocked obstacle's shake: how far it rocks side to side (studs, more for bigger ones) and how far it tilts.
local SHAKE_MIN, SHAKE_MAX, SHAKE_PER_STUD = 0.3, 2.2, 0.04
local SHAKE_TILT = math.rad(5)
-- How far it sinks into the ground as it fades: this many times its half-footprint, plus a little.
local SINK_DEPTH = 1.2
local DUST_COLOR = Color3.fromRGB(232, 222, 200)
local EFFECT_CLASSES = { "ParticleEmitter", "Light", "Fire", "Smoke", "Sparkles", "Beam", "Trail" }

type Animated = {
	model: Model,
	obstacle: any,
	burst: BasePart?,
	burstHeight: number,
	burstBase: CFrame?,
	light: PointLight?,
	warn: ParticleEmitter?,
	lid: BasePart?,
	shell: BasePart?,
}

local animated: { [Model]: Animated } = {}
local lastRefresh = -math.huge

-- Every obstacle model loaded on this device, by obstacle id (refreshed with the timed ones).
local models: { [number]: Model } = {}

-- When each knocked obstacle was hit (server time), by its original's id: this device's copy of the server's list.
local knocked: Obstacles.Knocked = {}

-- A knocked obstacle's model as it stood before it was hit: each part's place and how see-through it was, and whether
-- each of its effects (smoke, glows) was on, to put back when it returns. `phase` is how it was last drawn, and
-- `puffed` whether its dust has gone up.
type Knock = {
	parts: { [BasePart]: { cframe: CFrame, transparency: number } },
	effects: { [Instance]: boolean },
	phase: string?,
	puffed: boolean,
}
local knockedModels: { [Model]: Knock } = {}

local function isEffect(instance: Instance): boolean
	for _, class in EFFECT_CLASSES do
		if instance:IsA(class) then
			return true
		end
	end
	return false
end

local function track(model: Model)
	if animated[model] or model:GetAttribute("Timed") ~= true then
		return
	end
	local obstacle = Obstacles.get(model:GetAttribute("ObstacleId") :: number)
	if obstacle == nil then
		return
	end
	local burst = model:FindFirstChild("Burst") :: BasePart?
	local vent = model:FindFirstChild("Vent")
	local warnPoint = vent and vent:FindFirstChild("WarnPoint")
	animated[model] = {
		model = model,
		obstacle = obstacle,
		burst = burst,
		-- A burst column stands on the ground; it is a cylinder lying along its X axis, turned upright.
		burstHeight = if burst then burst.Size.X else 0,
		burstBase = if burst then burst.CFrame * CFrame.new(-burst.Size.X / 2, 0, 0) else nil,
		light = if burst then burst:FindFirstChildOfClass("PointLight") else nil,
		warn = if warnPoint then warnPoint:FindFirstChildOfClass("ParticleEmitter") else nil,
		lid = model:FindFirstChild("Lid") :: BasePart?,
		shell = model:FindFirstChild("Shell") :: BasePart?,
	}
end

local function folderOf(): Instance?
	local map = Workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Obstacles")
end

local function refresh()
	local folder = folderOf()
	for model in animated do
		if model.Parent == nil then
			animated[model] = nil
		end
	end
	for model in knockedModels do
		if model.Parent == nil then
			knockedModels[model] = nil
		end
	end
	models = {}
	if folder then
		for _, model in folder:GetChildren() do
			if model:IsA("Model") then
				local id = model:GetAttribute("ObstacleId")
				if typeof(id) == "number" then
					models[id] = model
				end
				track(model)
			end
		end
	end
end

local function animate(entry: Animated, now: number)
	local obstacle = entry.obstacle
	local activity = Obstacles.activity(obstacle, now)

	if entry.warn then
		entry.warn.Enabled = activity == "Warning"
	end

	local burst = entry.burst
	if burst and entry.burstBase then
		if activity == "Active" then
			-- Shoots up fast, then holds until it drops away.
			local timing = obstacle.timing
			local into = ((now + obstacle.offset) % timing.period) - timing.warn
			local height = entry.burstHeight * math.clamp(into / BURST_RISE, 0.05, 1)
			burst.Size = Vector3.new(height, burst.Size.Y, burst.Size.Z)
			burst.CFrame = entry.burstBase * CFrame.new(height / 2, 0, 0)
			burst.Transparency = 0.1
		else
			burst.Transparency = 1
		end
		if entry.light then
			entry.light.Enabled = activity == "Active"
		end
	end

	local lid, shell = entry.lid, entry.shell
	if lid and shell then
		local angle = LID_OPEN
		if activity == "Active" then
			angle = 0
		elseif activity == "Warning" then
			angle = LID_OPEN - math.rad(10) + math.sin(now * 40) * math.rad(6)
		end
		local hinge = shell.CFrame * CFrame.new(0, shell.Size.Y / 2, shell.Size.Z / 2)
		lid.CFrame = hinge * CFrame.Angles(angle, 0, 0) * CFrame.new(0, lid.Size.Y / 2, -lid.Size.Z / 2)
	end
end

----------------------------------------------------------------------------------------------------------------
-- Knocked obstacles

-- Notes how every part and effect of a knocked obstacle's model stood before it was hit (any streamed in since, too).
local function remember(model: Model, knock: Knock)
	for _, instance in model:GetDescendants() do
		if instance:IsA("BasePart") then
			if knock.parts[instance] == nil then
				knock.parts[instance] = { cframe = instance.CFrame, transparency = instance.Transparency }
			end
		elseif isEffect(instance) and knock.effects[instance] == nil then
			knock.effects[instance] = (instance :: any).Enabled
		end
	end
end

local function setEffects(knock: Knock, on: boolean)
	for effect, wasOn in knock.effects do
		(effect :: any).Enabled = on and wasOn
	end
end

-- Puts every part `move` (about the world) from where it stood, `fade` of the way from how see-through it was to
-- invisible.
local function place(knock: Knock, move: CFrame?, fade: number)
	for part, stood in knock.parts do
		part.CFrame = if move then move * stood.cframe else stood.cframe
		part.Transparency = stood.transparency + (1 - stood.transparency) * fade
	end
end

-- A puff of dust where an obstacle sinks away, `size` studs across.
local function puff(position: Vector3, size: number)
	local holder = Instance.new("Part")
	holder.Name = "KnockDust"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = CFrame.new(position)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(DUST_COLOR)
	local puffSize = math.clamp(size * 0.25, 2, 12)
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, puffSize),
		NumberSequenceKeypoint.new(1, puffSize * 2.2),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(0.6, 1.1)
	dust.Speed = NumberRange.new(size * 0.4, size * 0.9)
	dust.SpreadAngle = Vector2.new(70, 70)
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Drag = 3
	dust.Rate = 0
	dust.Parent = holder
	holder.Parent = Workspace
	dust:Emit(math.clamp(math.round(size), 10, 36))
	task.delay(2, function()
		holder:Destroy()
	end)
end

-- Draws one model of a knocked obstacle as it looks now (`phase` and `progress` from Obstacles.knockLook; nil phase:
-- back as it stood). `fresh`: look for parts streamed in since it was last drawn.
local function drawKnock(
	model: Model,
	obstacle: Obstacles.Obstacle,
	phase: Obstacles.KnockPhase?,
	progress: number,
	now: number,
	fresh: boolean
)
	local knock = knockedModels[model]
	if phase == nil then
		if knock then
			place(knock, nil, 0)
			setEffects(knock, true)
			knockedModels[model] = nil
		end
		return
	end
	if knock == nil then
		knock = { parts = {}, effects = {}, phase = nil, puffed = false }
		knockedModels[model] = knock
		remember(model, knock)
	elseif fresh then
		remember(model, knock)
	end

	local size = math.max(obstacle.hx, obstacle.hz)
	local base = Vector3.new(Runway.worldX(obstacle.x, obstacle.z), Runway.BASE_Y, obstacle.z)
	local depth = SINK_DEPTH * size + 2
	if phase == "Shaking" then
		-- Rocking about its foot, harder as it goes.
		local amount = math.clamp(SHAKE_MIN + SHAKE_PER_STUD * size, SHAKE_MIN, SHAKE_MAX) * (0.6 + 0.4 * progress)
		local tilt = SHAKE_TILT * (0.6 + 0.4 * progress)
		local foot = CFrame.new(base)
		local rock = foot
			* CFrame.new(math.sin(now * 55) * amount, 0, math.cos(now * 47) * amount * 0.6)
			* CFrame.Angles(math.cos(now * 53) * tilt * 0.6, 0, math.sin(now * 61) * tilt)
			* foot:Inverse()
		place(knock, rock, 0)
		setEffects(knock, true)
	elseif phase == "Sinking" then
		if not knock.puffed then
			knock.puffed = true
			puff(base + Vector3.new(0, 2, 0), size * 2)
		end
		place(knock, CFrame.new(0, -depth * progress * progress, 0), progress)
		setEffects(knock, false)
	elseif phase == "Gone" then
		-- Back where it stood, out of sight: nothing to do each frame, unless more of it has streamed in.
		if knock.phase ~= "Gone" or fresh then
			place(knock, nil, 1)
			setEffects(knock, false)
		end
	elseif phase == "Rising" then
		local below = 1 - progress
		place(knock, CFrame.new(0, -depth * below * below, 0), below)
		setEffects(knock, false)
	end
	knock.phase = phase
end

local function drawKnocks(now: number, fresh: boolean)
	for original, at in knocked do
		local phase, progress = Obstacles.knockLook(at, now)
		for _, obstacle in Obstacles.family(original) do
			local model = models[obstacle.id]
			if model and model.Parent then
				drawKnock(model, obstacle, phase, progress, now, fresh)
			end
		end
		if phase == nil then
			knocked[original] = nil
		end
	end
end

local function update()
	local now = Workspace:GetServerTimeNow()
	local fresh = false
	if os.clock() - lastRefresh >= REFRESH_INTERVAL then
		lastRefresh = os.clock()
		refresh()
		fresh = true
	end
	drawKnocks(now, fresh)
	for model, entry in animated do
		-- A knocked one is shaking or gone; its burst or jaw waits until it is back.
		if knockedModels[model] == nil then
			animate(entry, now)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- For other controllers

-- Someone ran into an obstacle (any of a family: `id` is the obstacle's, or its original's) at `time` (server time):
-- it shakes and goes. Hit again before it is back, it goes from the first hit.
function ObstacleController.Knock(id: number, time: number)
	local obstacle = Obstacles.get(id)
	if obstacle == nil or typeof(time) ~= "number" then
		return
	end
	if not Obstacles.isKnocked(obstacle, knocked, time) then
		knocked[obstacle.original] = time
	end
	-- Draw it from the next frame, without waiting for the next look for streamed-in models.
	lastRefresh = -math.huge
end

-- The obstacles knocked out of the way, for this device's hit checks (Obstacles.hitAt).
function ObstacleController.Knocked(): Obstacles.Knocked
	return knocked
end

-- The obstacles knocked when this player joined (the snapshot: { obstacle = original id, time }).
function ObstacleController.LoadKnocked(list: any)
	if typeof(list) ~= "table" then
		return
	end
	for _, entry in list do
		if typeof(entry) == "table" and typeof(entry.obstacle) == "number" then
			ObstacleController.Knock(entry.obstacle, entry.time)
		end
	end
end

function ObstacleController.Init()
	Net.ObstacleKnocked.OnClientEvent:Connect(function(original: number, time: number)
		if typeof(original) == "number" then
			ObstacleController.Knock(original, time)
		end
	end)
end

function ObstacleController.Start()
	RunService.RenderStepped:Connect(update)
end

return ObstacleController
