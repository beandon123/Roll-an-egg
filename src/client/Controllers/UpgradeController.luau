-- Plays the upgrade shows (Shared/UpgradeShow has their timings and the maths of every movement): when a player
-- upgrades their pen or their training stick, every device near it sees the new one spring up with sparks, light and
-- fireworks, and the owner's device also gets a splash on the screen.
--
--     Marks    the server marks an upgrade with the server time it happened: "PenUpgradedAt" on the plot
--              (PlotService), "UpgradedAt" on its stand (TrainingService). This device looks at them every frame; a
--              mark that changes while it watches, and is fresh, starts a show. One already there when it first sees
--              the plot does not.
--     Pen      the new pen's pieces and the gate posts are moved under the ground on this device only, then brought up
--              behind two sparks running round the fence from the gate (Workspace:BulkMoveTo), and put back exactly
--              where the server built them; the sandy floor spreads out to its new size. A golden shockwave,
--              fireworks, confetti and a banner with the pen's new name.
--     Stick    a flash and a geyser in the pool; the stand's posts are brought up the same way, and the new roller
--              bursts up out of the water spinning (the roller is TrainingController's to turn, so it asks
--              RollerShow where the roller is in the show). A beam of light in the tier's colour, sparkles, a banner.
--     Effects  parts made on this device in Workspace.UpgradeFx, each gone when it is done. Fewer in Performance Mode.
--     Splash   on the owner's screen (ScreenGui "UpgradeSplash"): the title in rainbow letters over turning rays, the
--              new name, its level and what it gives, and confetti falling down the screen.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Plots = Load.shared("Plots")
local Runway = Load.shared("Runway")
local StickModels = Load.shared("StickModels")
local Sticks = Load.shared("Config", "Sticks")
local UpgradeShow = Load.shared("UpgradeShow")

local PerformanceController = require(script.Parent.PerformanceController)
local Theme = require(script.Parent.Parent.Ui.Theme)
local UiState = require(script.Parent.Parent.Ui.UiState)

local localPlayer = Players.LocalPlayer

local UpgradeController = {}

local STAND_NAME = "TrainingStick"
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SQUARE = "rbxasset://textures/particles/SquareParticle.png"

local WHITE = Color3.new(1, 1, 1)
local WATER = Color3.fromRGB(170, 225, 255)
local DUST = Color3.fromRGB(222, 196, 142)
-- The top of a pen's floor, and how high above it a piece must reach to spring up (lower ones lie flat and stay).
local FLOOR_Y = Runway.HUB_Y + 0.5
local FLAT = 0.35
-- How many pieces a shockwave ring is made of.
local RING_SEGMENTS = 20
-- Rays behind the splash's title (each bar is two rays, one either side of the middle).
local RAY_BARS = 12
local RAY_SHINE = 0.65

-- What a banner and the splash say (Shared/UpgradeShow's penLines and stickLines).
type Lines = { title: string, name: string, level: string, detail: string, color: { number } }

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function lite(): boolean
	return PerformanceController.IsOn()
end

-- Seconds since this device started, moved on each rendered frame: every show is timed by it.
local clock = 0
local fxFolder: Folder
local random = Random.new()

----------------------------------------------------------------------------------------------------------------
-- Effects: each one a step for every frame it lasts, and a finish

type Effect = { born: number, life: number, step: (t: number, u: number) -> (), finish: () -> () }

local effects: { Effect } = {}
local pending: { { at: number, run: () -> () } } = {}

local function addEffect(life: number, step: (t: number, u: number) -> (), finish: () -> ())
	table.insert(effects, { born = clock, life = life, step = step, finish = finish })
	step(0, 0)
end

-- Runs `run` `delay` seconds from now (in step with the shows, unlike task.delay).
local function later(delay: number, run: () -> ())
	if delay <= 0 then
		run()
	else
		table.insert(pending, { at = clock + delay, run = run })
	end
end

local function stepEffects()
	local index = 1
	while index <= #pending do
		local entry = pending[index]
		if clock >= entry.at then
			table.remove(pending, index)
			entry.run()
		else
			index += 1
		end
	end
	index = 1
	while index <= #effects do
		local effect = effects[index]
		local t = clock - effect.born
		if t >= effect.life then
			table.remove(effects, index)
			effect.finish()
		else
			effect.step(t, t / effect.life)
			index += 1
		end
	end
end

local function fxPart(name: string, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	if shape then
		part.Shape = shape
	end
	part.Parent = fxFolder
	return part
end

-- An invisible part to emit particles from or hang a banner on.
local function holder(cframe: CFrame, size: Vector3?): Part
	local part = fxPart("Holder", size or Vector3.one, cframe, WHITE)
	part.Transparency = 1
	return part
end

local function light(parent: Instance, color: Color3, brightness: number, range: number): PointLight
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Brightness = brightness
	glow.Range = range
	glow.Shadows = false
	glow.Parent = parent
	return glow
end

-- A ball of light that swells and fades.
local function flash(position: Vector3, color: Color3, size: number, life: number)
	local ball = fxPart("Flash", Vector3.one * size * 0.2, CFrame.new(position), color, Enum.PartType.Ball)
	local glow = light(ball, color, 8, math.min(size * 3, 60))
	addEffect(life, function(_, u)
		ball.Size = Vector3.one * size * (0.2 + 0.8 * UpgradeShow.easeOut(u))
		ball.Transparency = 0.15 + 0.85 * u
		glow.Brightness = 8 * (1 - u)
	end, function()
		ball:Destroy()
	end)
end

-- A shockwave: a glowing ring on the ground racing out from `center` and fading.
local function ring(center: Vector3, color: Color3, from: number, to: number, life: number, thickness: number)
	local segments = {}
	for index = 1, RING_SEGMENTS do
		segments[index] = fxPart("Ring", Vector3.new(1, thickness, thickness), CFrame.new(center), color)
	end
	addEffect(life, function(_, u)
		local radius = from + (to - from) * UpgradeShow.easeOut(u)
		local width = thickness * (1 - 0.6 * u)
		local length = 2 * math.pi * radius / RING_SEGMENTS * 1.1
		for index, part in segments do
			local angle = (index - 1) / RING_SEGMENTS * 2 * math.pi
			part.Size = Vector3.new(length, width, width)
			part.CFrame = CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius)
			part.Transparency = u
		end
	end, function()
		for _, part in segments do
			part:Destroy()
		end
	end)
end

-- A beam of light shooting up from `base`, then thinning and fading.
local function beam(base: Vector3, color: Color3, height: number, width: number, life: number)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local outer =
		fxPart("Beam", Vector3.new(0.1, width, width), CFrame.new(base) * upright, color, Enum.PartType.Cylinder)
	local core =
		fxPart("BeamCore", Vector3.new(0.1, width * 0.4, width * 0.4), outer.CFrame, WHITE, Enum.PartType.Cylinder)
	local glow = light(outer, color, 6, 40)
	addEffect(life, function(t, u)
		local tall = math.max(height * UpgradeShow.easeOut(t / 0.25), 0.1)
		local thin = 1 - 0.8 * math.clamp((u - 0.3) / 0.7, 0, 1)
		local at = CFrame.new(base + Vector3.new(0, tall / 2, 0)) * upright
		outer.Size = Vector3.new(tall, width * thin, width * thin)
		outer.CFrame = at
		outer.Transparency = 0.35 + 0.65 * u
		core.Size = Vector3.new(tall, width * 0.4 * thin, width * 0.4 * thin)
		core.CFrame = at
		core.Transparency = 0.1 + 0.9 * u
		glow.Brightness = 6 * (1 - u)
	end, function()
		outer:Destroy()
		core:Destroy()
	end)
end

type Burst = {
	texture: string,
	colors: { Color3 },
	count: number,
	speed: NumberRange,
	lifetime: NumberRange,
	size: NumberSequence,
	spread: Vector2?,
	acceleration: Vector3?,
	drag: number?,
	glow: number?,
	direction: Enum.NormalId?,
	area: Vector3?,
}

-- Particles thrown out all at once from a spot (or from all over a box, `area`): one emitter for each colour, so
-- confetti comes out in every colour at once.
local function burst(cframe: CFrame, options: Burst)
	local part = holder(cframe, options.area)
	local each = math.max(1, math.floor(options.count / #options.colors))
	for index, color in options.colors do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Burst" .. index
		emitter.Enabled = false
		emitter.Texture = options.texture
		emitter.Color = ColorSequence.new(color)
		emitter.LightEmission = options.glow or 0.6
		emitter.Speed = options.speed
		emitter.Lifetime = options.lifetime
		emitter.Size = options.size
		emitter.SpreadAngle = options.spread or Vector2.new(180, 180)
		emitter.Acceleration = options.acceleration or Vector3.zero
		emitter.Drag = options.drag or 0
		emitter.EmissionDirection = options.direction or Enum.NormalId.Top
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-260, 260)
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Parent = part
		emitter:Emit(each)
	end
	-- Kept until its last particle has gone.
	addEffect(options.lifetime.Max + 0.1, function() end, function()
		part:Destroy()
	end)
end

local function sparkleBurst(cframe: CFrame, colors: { Color3 }, count: number, speed: number, area: Vector3?)
	burst(cframe, {
		texture = SPARKLES,
		colors = colors,
		count = if lite() then math.ceil(count / 2) else count,
		speed = NumberRange.new(speed * 0.5, speed),
		lifetime = NumberRange.new(0.7, 1.3),
		size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.3, 1.1),
			NumberSequenceKeypoint.new(1, 0),
		}),
		drag = 2.5,
		acceleration = Vector3.new(0, -6, 0),
		glow = 1,
		area = area,
	})
end

local function rainbowColors(): { Color3 }
	local colors = {}
	for _, color in UpgradeShow.RAINBOW do
		table.insert(colors, rgb(color))
	end
	return colors
end

-- Confetti fluttering down over a box of the world.
local function confetti(cframe: CFrame, area: Vector3, count: number)
	burst(cframe, {
		texture = SQUARE,
		colors = rainbowColors(),
		count = if lite() then math.ceil(count / 3) else count,
		speed = NumberRange.new(4, 14),
		lifetime = NumberRange.new(2.2, 3.2),
		size = NumberSequence.new(0.45),
		spread = Vector2.new(60, 60),
		acceleration = Vector3.new(0, -14, 0),
		drag = 1.2,
		glow = 0.2,
		area = area,
	})
end

-- A rocket that whistles up from `from` to `to`, trailing sparks, and bursts there in its colour.
local function firework(from: Vector3, to: Vector3, color: Color3)
	local rocket = fxPart("Rocket", Vector3.one * 0.9, CFrame.new(from), color, Enum.PartType.Ball)
	local trail = Instance.new("ParticleEmitter")
	trail.Name = "Trail"
	trail.Texture = SPARKLES
	trail.Color = ColorSequence.new(WHITE, color)
	trail.LightEmission = 1
	trail.Rate = if lite() then 30 else 70
	trail.Lifetime = NumberRange.new(0.3, 0.6)
	trail.Speed = NumberRange.new(1, 3)
	trail.SpreadAngle = Vector2.new(25, 25)
	trail.EmissionDirection = Enum.NormalId.Bottom
	trail.Acceleration = Vector3.new(0, -10, 0)
	trail.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	trail.Parent = rocket
	local flight = 0.7
	addEffect(flight, function(_, u)
		rocket.CFrame = CFrame.new(from:Lerp(to, UpgradeShow.easeOut(u)))
	end, function()
		rocket.Transparency = 1
		trail.Enabled = false
		flash(to, color, 7, 0.4)
		sparkleBurst(CFrame.new(to), { color, WHITE, color }, 75, 30)
		-- The rocket's trail fades out before the rocket goes.
		addEffect(0.7, function() end, function()
			rocket:Destroy()
		end)
	end)
end

-- A banner floating over the world: the title in rainbow letters, the new name in its colour, and its level and
-- what it gives. It pops up, bobs a little, and fades.
local function banner(position: Vector3, lines: Lines, life: number)
	local part = holder(CFrame.new(position))
	local gui = Instance.new("BillboardGui")
	gui.Name = "UpgradeBanner"
	gui.Size = UDim2.fromScale(24, 9.5)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = 300
	gui.Parent = part
	local frame = Instance.new("Frame")
	frame.Name = "Card"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = frame

	local labels: { TextLabel } = {}
	local strokes: { UIStroke } = {}
	local function line(
		name: string,
		text: string,
		font: Enum.Font,
		color: Color3,
		y: number,
		height: number,
		ink: number
	)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, height)
		label.Font = font
		label.RichText = true
		label.Text = text
		label.TextColor3 = color
		label.TextScaled = true
		label.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.INK
		stroke.Thickness = ink
		stroke.Parent = label
		table.insert(labels, label)
		table.insert(strokes, stroke)
	end
	line("Title", UpgradeShow.rainbowText(lines.title), Theme.TITLE_FONT, WHITE, 0, 0.44, 4)
	line("Subtitle", lines.name, Theme.FONT, rgb(lines.color), 0.44, 0.32, 3)
	line("Detail", `{lines.level}  •  {lines.detail}`, Theme.SMALL_FONT, WHITE, 0.77, 0.2, 2)

	addEffect(life, function(t, _)
		scale.Scale = if t < 0.4 then UpgradeShow.pop(t / 0.4) else 1 + 0.03 * math.sin((t - 0.4) * 5)
		gui.StudsOffsetWorldSpace = Vector3.new(0, math.sin(t * 2.2) * 0.6 + t * 0.4, 0)
		local fade = math.clamp((t - (life - 0.5)) / 0.5, 0, 1)
		for index, label in labels do
			label.TextTransparency = fade
			strokes[index].Transparency = fade
		end
	end, function()
		part:Destroy()
	end)
end

----------------------------------------------------------------------------------------------------------------
-- The splash on the owner's screen

type Confetto = { frame: Frame, x: number, y: number, vx: number, vy: number, spin: number }

local splash = {
	gui = nil :: ScreenGui?,
	card = nil :: Frame?,
	scale = nil :: UIScale?,
	rays = {} :: { Frame },
	texts = {} :: { TextLabel },
	strokes = {} :: { UIStroke },
	pill = nil :: Frame?,
	confettiFolder = nil :: Frame?,
	confetti = {} :: { Confetto },
	startedAt = -math.huge,
	running = false,
}

local function label(parent: Instance, name: string, font: Enum.Font, ink: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = font
	text.RichText = true
	text.Text = ""
	text.TextColor3 = WHITE
	text.TextScaled = true
	text.ZIndex = 3
	text.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.INK
	stroke.Thickness = ink
	stroke.Parent = text
	table.insert(splash.texts, text)
	table.insert(splash.strokes, stroke)
	return text
end

local function buildSplash(playerGui: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeSplash"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- Over the HUD and any panel open (an upgrade is often bought in the shop).
	gui.DisplayOrder = 40
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	splash.gui = gui

	local fall = Instance.new("Frame")
	fall.Name = "Confetti"
	fall.BackgroundTransparency = 1
	fall.Size = UDim2.fromScale(1, 1)
	fall.ZIndex = 1
	fall.Parent = gui
	splash.confettiFolder = fall

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, UpgradeShow.SPLASH.cardY)
	card.Size = UDim2.fromScale(0.62, 0.3)
	card.BackgroundTransparency = 1
	card.Visible = false
	card.ZIndex = 2
	card.Parent = gui
	splash.card = card
	local fit = Instance.new("UISizeConstraint")
	fit.MaxSize = Vector2.new(620, 270)
	fit.Parent = card
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 2.3
	aspect.Parent = card
	local scale = Instance.new("UIScale")
	scale.Name = "Pop"
	scale.Scale = 0
	scale.Parent = card
	splash.scale = scale

	-- Rays turning behind the title: bars through the middle, fading towards their ends.
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.45)
	rays.Size = UDim2.fromScale(1.3, 1.3)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeXX
	rays.BackgroundTransparency = 1
	rays.ZIndex = 1
	rays.Parent = card
	for index = 1, RAY_BARS do
		local bar = Instance.new("Frame")
		bar.Name = "Ray" .. index
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromScale(1, 0.06)
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = WHITE
		bar.ZIndex = 1
		bar.Parent = rays
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.55),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.65, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = bar
		table.insert(splash.rays, bar)
	end

	local title = label(card, "Title", Theme.TITLE_FONT, 5)
	title.Position = UDim2.fromScale(0, 0)
	title.Size = UDim2.fromScale(1, 0.42)
	local subtitle = label(card, "Subtitle", Theme.FONT, 3.5)
	subtitle.AnchorPoint = Vector2.new(0.5, 0)
	subtitle.Position = UDim2.fromScale(0.5, 0.43)
	subtitle.Size = UDim2.fromScale(0.9, 0.25)

	local pill = Instance.new("Frame")
	pill.Name = "Level"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromScale(0.5, 0.7)
	pill.Size = UDim2.fromScale(0.26, 0.14)
	pill.BackgroundColor3 = Theme.VIOLET
	pill.ZIndex = 3
	pill.Parent = card
	splash.pill = pill
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	local rim = Instance.new("UIStroke")
	rim.Color = WHITE
	rim.Thickness = 2.5
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = pill
	table.insert(splash.strokes, rim)
	local levelText = label(pill, "Text", Theme.TITLE_FONT, 2)
	levelText.Position = UDim2.fromScale(0.08, 0.1)
	levelText.Size = UDim2.fromScale(0.84, 0.8)

	local detail = label(card, "Detail", Theme.SMALL_FONT, 2.5)
	detail.AnchorPoint = Vector2.new(0.5, 0)
	detail.Position = UDim2.fromScale(0.5, 0.86)
	detail.Size = UDim2.fromScale(0.9, 0.13)
end

local function clearConfetti()
	for _, piece in splash.confetti do
		piece.frame:Destroy()
	end
	table.clear(splash.confetti)
end

-- Shows the splash: what was upgraded, and what it is now.
local function showSplash(lines: Lines)
	local card = splash.card
	if card == nil then
		return
	end
	local color = rgb(lines.color)
	local texts = card :: any
	texts.Title.Text = UpgradeShow.rainbowText(lines.title)
	texts.Subtitle.Text = lines.name
	texts.Subtitle.TextColor3 = color
	texts.Level.Text.Text = lines.level
	texts.Detail.Text = lines.detail
	local pill = splash.pill :: Frame
	pill.BackgroundColor3 = color:Lerp(Theme.INK, 0.35)
	local rayColor = WHITE:Lerp(color, 0.45)
	for _, ray in splash.rays do
		ray.BackgroundColor3 = rayColor
	end
	card.Visible = true
	splash.startedAt = clock
	splash.running = true
	UiState.hideToast(UpgradeShow.SPLASH.hushToasts)

	clearConfetti()
	local colors = rainbowColors()
	for index = 1, if lite() then UpgradeShow.SPLASH.confettiLite else UpgradeShow.SPLASH.confetti do
		local piece = Instance.new("Frame")
		piece.Name = "Confetto"
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Size = UDim2.fromOffset(random:NextNumber(8, 13), random:NextNumber(12, 20))
		piece.BorderSizePixel = 0
		piece.BackgroundColor3 = colors[(index - 1) % #colors + 1]
		piece.Parent = splash.confettiFolder
		table.insert(splash.confetti, {
			frame = piece,
			x = random:NextNumber(0.05, 0.95),
			y = random:NextNumber(-0.35, -0.02),
			vx = random:NextNumber(-0.08, 0.08),
			vy = random:NextNumber(0.05, 0.25),
			spin = random:NextNumber(-400, 400),
		})
	end
end

local function hideSplash()
	splash.running = false
	if splash.card then
		splash.card.Visible = false
	end
	clearConfetti()
end

local function stepSplash(deltaTime: number)
	if not splash.running then
		return
	end
	local timing = UpgradeShow.SPLASH
	local t = clock - splash.startedAt
	if t >= timing.length then
		hideSplash()
		return
	end
	local fade = math.clamp((t - (timing.length - timing.fadeOut)) / timing.fadeOut, 0, 1)
	local scale = splash.scale :: UIScale
	if t < timing.popIn then
		scale.Scale = UpgradeShow.pop(t / timing.popIn)
	else
		scale.Scale = 1 + 0.025 * math.sin((t - timing.popIn) * 6) + 0.12 * fade
	end
	local card = splash.card :: any
	-- The title wobbles as it lands, and settles.
	card.Title.Rotation = math.sin(t * 22) * 7 * math.clamp(1 - t / 0.7, 0, 1)
	for _, text in splash.texts do
		text.TextTransparency = fade
	end
	for _, stroke in splash.strokes do
		stroke.Transparency = fade
	end
	local pill = splash.pill :: Frame
	pill.BackgroundTransparency = fade
	local turn = t * 30
	-- The rays shine softly behind the title (at most RAY_SHINE), fading in and out with it.
	local shine = 1 - RAY_SHINE * math.clamp(t / 0.3, 0, 1) * (1 - fade)
	for index, ray in splash.rays do
		ray.Rotation = turn + (index - 1) * 180 / RAY_BARS
		ray.BackgroundTransparency = shine
	end
	-- Confetti tumbling down the screen.
	for _, piece in splash.confetti do
		piece.vy += 0.5 * deltaTime
		piece.x += piece.vx * deltaTime
		piece.y += piece.vy * deltaTime
		piece.frame.Position = UDim2.fromScale(piece.x, piece.y)
		piece.frame.Rotation = (piece.frame.Rotation + piece.spin * deltaTime) % 360
		piece.frame.BackgroundTransparency = fade
	end
end

----------------------------------------------------------------------------------------------------------------
-- Pieces brought up out of the ground

-- A piece brought up: where it belongs, when it starts up, and whether it is solid (it is not while it comes up, so it
-- never shoves a player standing over it).
type Piece = { part: BasePart, home: CFrame, delay: number, collide: boolean }

local function newPiece(part: BasePart, delay: number): Piece
	local piece = { part = part, home = part.CFrame, delay = delay, collide = part.CanCollide }
	part.CanCollide = false
	return piece
end

-- Puts every piece where it is `t` seconds into its show, `lift(piece)` studs above its spot (0: exactly there).
local function placePieces(pieces: { Piece }, lift: (Piece) -> number)
	local parts, cframes = {}, {}
	for _, piece in pieces do
		if piece.part.Parent ~= nil then
			local up = lift(piece)
			table.insert(parts, piece.part)
			table.insert(cframes, if up == 0 then piece.home else piece.home + Vector3.new(0, up, 0))
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function settle(pieces: { Piece })
	local parts, cframes = {}, {}
	for _, piece in pieces do
		if piece.part:IsDescendantOf(Workspace) then
			piece.part.CanCollide = piece.collide
			table.insert(parts, piece.part)
			table.insert(cframes, piece.home)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function near(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude < UpgradeShow.SHOW_DISTANCE
end

----------------------------------------------------------------------------------------------------------------
-- The pen's show

type PenShow = {
	plot: Instance,
	index: number,
	level: number,
	width: number,
	oldWidth: number,
	started: number,
	folder: Instance?,
	pieces: { Piece },
	known: { [BasePart]: boolean },
	depth: number,
	floor: BasePart?,
	floorHome: CFrame,
	floorSize: Vector3,
	floorAlongX: boolean,
	connection: RBXScriptConnection?,
}

local penShows: { [Instance]: PenShow } = {}

-- How far a part reaches above its middle.
local function halfHeight(part: BasePart): number
	local cframe, size = part.CFrame, part.Size
	return (
		math.abs(cframe.RightVector.Y) * size.X
		+ math.abs(cframe.UpVector.Y) * size.Y
		+ math.abs(cframe.LookVector.Y) * size.Z
	) / 2
end

-- How far above the pen's floor a part reaches.
local function topOf(part: BasePart): number
	return part.CFrame.Position.Y + halfHeight(part) - FLOOR_Y
end

local function addPenPiece(show: PenShow, part: BasePart)
	if show.known[part] then
		return
	end
	show.known[part] = true
	if part.Name ~= "Floor" and topOf(part) < FLAT then
		-- Lying flat on the ground (the grass squares behind the pen, a carpet): it simply stays.
		return
	end
	if part.Name == "Floor" and part.Parent == show.folder then
		-- The sandy floor spreads out instead: along the plot's inward direction from the gate.
		local frame = Plots.frame(show.index)
		local inward = Vector3.new(frame.inX, 0, frame.inZ)
		show.floor = part
		show.floorHome = part.CFrame
		show.floorSize = part.Size
		show.floorAlongX = math.abs(part.CFrame.RightVector:Dot(inward)) > 0.7
		return
	end
	local position = part.CFrame.Position
	local inward, along = Plots.toLocal(show.index, position.X, position.Z)
	table.insert(show.pieces, newPiece(part, UpgradeShow.penDelay(show.width, inward, along)))
end

-- Takes up the pen the plot has now (and its gate posts), and any piece that streams in later.
local function collectPen(show: PenShow)
	if show.connection then
		show.connection:Disconnect()
		show.connection = nil
	end
	local folder = show.plot:FindFirstChild("Pen")
	show.folder = folder
	-- Anything already taken up (the gate posts, an old floor) goes back first, so its spot is read right.
	settle(show.pieces)
	local floor = show.floor
	if floor and floor.Parent then
		floor.Size = show.floorSize
		floor.CFrame = show.floorHome
	end
	table.clear(show.pieces)
	table.clear(show.known)
	show.floor = nil
	local top = 0
	local function take(part: Instance)
		if part:IsA("BasePart") then
			addPenPiece(show, part)
			if part.Name ~= "Floor" then
				top = math.max(top, topOf(part))
			end
		end
	end
	for _, child in show.plot:GetChildren() do
		if child.Name == "GatePost" then
			take(child)
		end
	end
	if folder then
		for _, part in folder:GetDescendants() do
			take(part)
		end
		show.connection = folder.DescendantAdded:Connect(function(part)
			if part:IsA("BasePart") then
				addPenPiece(show, part)
			end
		end)
	end
	show.depth = UpgradeShow.penDepth(top)
end

local function placeFloor(show: PenShow, width: number)
	local floor = show.floor
	if floor == nil or floor.Parent == nil then
		return
	end
	local frame = Plots.frame(show.index)
	local inward = Vector3.new(frame.inX, 0, frame.inZ)
	local size = show.floorSize
	if width >= show.width then
		floor.Size = size
		floor.CFrame = show.floorHome
		return
	end
	-- Shorter, keeping its edge at the gate.
	floor.Size = if show.floorAlongX then Vector3.new(width, size.Y, size.Z) else Vector3.new(size.X, size.Y, width)
	floor.CFrame = show.floorHome + inward * ((width - show.width) / 2)
end

local function finishPenShow(show: PenShow)
	penShows[show.plot] = nil
	if show.connection then
		show.connection:Disconnect()
	end
	settle(show.pieces)
	placeFloor(show, show.width)
end

local function stepPenShow(show: PenShow)
	local t = clock - show.started
	local timing = UpgradeShow.PEN
	if t >= timing.sweep + timing.rise or show.plot.Parent == nil then
		finishPenShow(show)
		return
	end
	-- A pen the server swapped in after the show began (or that streamed in late) is taken up instead.
	if show.plot:FindFirstChild("Pen") ~= show.folder and t < timing.sweep then
		collectPen(show)
	end
	placePieces(show.pieces, function(piece)
		return UpgradeShow.penLift(t, piece.delay, show.depth)
	end)
	placeFloor(show, UpgradeShow.floorWidth(t, show.oldWidth, show.width))
end

-- One of the two sparks that run round the fence from the gate, trailing glitter and dust.
local function spark(show: PenShow, side: number)
	local color = rgb(UpgradeShow.PEN_COLOR)
	local ball = fxPart("Spark", Vector3.one * 1.8, CFrame.new(), WHITE, Enum.PartType.Ball)
	light(ball, color, 5, 20)
	local glitter = Instance.new("ParticleEmitter")
	glitter.Name = "Glitter"
	glitter.Texture = SPARKLES
	glitter.Color = ColorSequence.new(WHITE, color)
	glitter.LightEmission = 1
	glitter.Rate = if lite() then 35 else 90
	glitter.Lifetime = NumberRange.new(0.5, 1)
	glitter.Speed = NumberRange.new(2, 6)
	glitter.SpreadAngle = Vector2.new(180, 180)
	glitter.Acceleration = Vector3.new(0, 4, 0)
	glitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	glitter.Parent = ball
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Texture = SMOKE
	dust.Color = ColorSequence.new(DUST)
	dust.LightEmission = 0.1
	dust.Rate = if lite() then 10 else 28
	dust.Lifetime = NumberRange.new(0.5, 0.9)
	dust.Speed = NumberRange.new(3, 7)
	dust.SpreadAngle = Vector2.new(70, 70)
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
	dust.Transparency = NumberSequence.new(0.35, 1)
	dust.Parent = ball
	local timing = UpgradeShow.PEN
	addEffect(timing.sweep, function(t, _)
		local inward, along = UpgradeShow.sparkAt(show.width, t, side)
		local x, z = Plots.point(show.index, inward, along)
		ball.CFrame = CFrame.new(x, FLOOR_Y + timing.sparkHeight + math.abs(math.sin(t * 9)) * 0.8, z)
	end, function()
		ball.Transparency = 1
		glitter.Enabled = false
		dust.Enabled = false
		addEffect(1, function() end, function()
			ball:Destroy()
		end)
	end)
end

local function startPenShow(plot: Instance)
	local old = penShows[plot]
	if old then
		finishPenShow(old)
	end
	local index = plot:GetAttribute("Index")
	local level = plot:GetAttribute("PenLevel")
	if typeof(index) ~= "number" or typeof(level) ~= "number" then
		return
	end
	if plot:GetAttribute("Owner") == localPlayer.UserId then
		showSplash(UpgradeShow.penLines(level))
	end
	local width = Plots.penWidth(level)
	local function world(inward: number, along: number, height: number): Vector3
		local x, z = Plots.point(index, inward, along)
		return Vector3.new(x, FLOOR_Y + height, z)
	end
	local middle = world(width / 2, 0, 0)
	if not near(middle) then
		return
	end

	local show: PenShow = {
		plot = plot,
		index = index,
		level = level,
		width = width,
		oldWidth = Plots.penWidth(level - 1),
		started = clock,
		folder = nil,
		pieces = {},
		known = {},
		depth = 0,
		floor = nil,
		floorHome = CFrame.identity,
		floorSize = Vector3.one,
		floorAlongX = true,
		connection = nil,
	}
	penShows[plot] = show
	collectPen(show)
	stepPenShow(show)

	local timing = UpgradeShow.PEN
	local gold = rgb(UpgradeShow.PEN_COLOR)
	local half = Plots.DEPTH / 2
	ring(middle + Vector3.new(0, 0.4, 0), gold, 3, width * 0.8, 1, 0.8)
	flash(world(0, 0, 3), gold, 10, 0.5)
	burst(CFrame.new(world(0, 0, 0.5)), {
		texture = SMOKE,
		colors = { DUST },
		count = 30,
		speed = NumberRange.new(6, 14),
		lifetime = NumberRange.new(0.6, 1.1),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) }),
		spread = Vector2.new(80, 80),
		glow = 0.1,
	})
	spark(show, 1)
	spark(show, -1)
	-- The sparks meet at the back with a pop, and confetti comes down over the whole pen.
	later(timing.sweep, function()
		local back = world(width, 0, timing.sparkHeight)
		flash(back, gold, 9, 0.45)
		sparkleBurst(CFrame.new(back), { gold, WHITE }, 60, 24)
		confetti(CFrame.new(world(width / 2, 0, 32)), Vector3.new(width * 0.8, 1, Plots.DEPTH * 0.8), 160)
	end)
	-- Fireworks from round the pen.
	local launches = {
		{ 0, -half },
		{ 0, half },
		{ width, -half },
		{ width, half },
		{ width / 2, -half },
		{ width / 2, half },
	}
	local colors = rainbowColors()
	for order, at in UpgradeShow.fireworkTimes(lite()) do
		local spot = launches[(order - 1) % #launches + 1]
		later(at, function()
			local from = world(spot[1], spot[2], 1)
			local to = world(spot[1] * 0.85 + width * 0.075, spot[2] * 0.8, random:NextNumber(26, 38))
			firework(from, to, colors[random:NextInteger(1, #colors)])
		end)
	end
	later(timing.bannerAt, function()
		banner(world(width / 2, 0, timing.bannerHeight), UpgradeShow.penLines(level), timing.bannerFor)
	end)
end

----------------------------------------------------------------------------------------------------------------
-- The stick's show

type StickShow = {
	stand: Instance,
	level: number,
	started: number,
	ridden: boolean,
	posts: { Piece },
	frame: Instance?,
}

local stickShows: { [Instance]: StickShow } = {}

local function collectPosts(show: StickShow)
	local frame = show.stand:FindFirstChild("Frame")
	show.frame = frame
	-- Anything already taken up goes back first, so its spot is read right.
	settle(show.posts)
	table.clear(show.posts)
	if frame then
		for _, part in frame:GetDescendants() do
			if part:IsA("BasePart") then
				table.insert(show.posts, newPiece(part, 0))
			end
		end
	end
end

local function finishStickShow(show: StickShow)
	stickShows[show.stand] = nil
	settle(show.posts)
end

-- How long the roller and the posts take to come up and stop.
local function stickMotionLength(): number
	local stick = UpgradeShow.STICK
	return math.max(stick.riseAt + stick.rise, stick.spinFor, stick.postsAt + stick.postsRise) + 0.15
end

local function stepStickShow(show: StickShow)
	local t = clock - show.started
	if t >= stickMotionLength() or show.stand.Parent == nil then
		finishStickShow(show)
		return
	end
	if show.stand:FindFirstChild("Frame") ~= show.frame and t < 0.3 then
		collectPosts(show)
	end
	local lift = UpgradeShow.postsLift(t, show.level)
	placePieces(show.posts, function()
		return lift
	end)
end

local function startStickShow(stand: Instance)
	local old = stickShows[stand]
	if old then
		finishStickShow(old)
	end
	local index = stand:GetAttribute("PlotIndex")
	local level = stand:GetAttribute("Level")
	if typeof(index) ~= "number" or typeof(level) ~= "number" then
		return
	end
	local plot = stand.Parent
	if plot and plot:GetAttribute("Owner") == localPlayer.UserId then
		showSplash(UpgradeShow.stickLines(level))
	end
	local at = StickModels.standCFrame(index)
	if not near(at.Position) then
		return
	end
	local rider = stand:GetAttribute("Rider")
	local show: StickShow = {
		stand = stand,
		level = level,
		started = clock,
		ridden = typeof(rider) == "number" and rider ~= 0,
		posts = {},
		frame = nil,
	}
	stickShows[stand] = show
	collectPosts(show)
	stepStickShow(show)

	local timing = UpgradeShow.STICK
	local tier = Sticks.tier(level)
	local color = rgb(tier.color)
	local axle = Sticks.axleHeight(level)
	local pool = at * CFrame.new(0, Sticks.WATER_HEIGHT, 0)
	local poolArea = Vector3.new(tier.reach * 2 + 1, 0.2, math.max(tier.length * 0.8, 4))
	flash((at * CFrame.new(0, axle, 0)).Position, color, tier.reach * 2 + 9, 0.5)
	ring(at.Position + Vector3.new(0, 0.45, 0), color, 3, 18, 0.85, 0.6)
	-- A geyser out of the pool, then droplets raining back.
	burst(pool, {
		texture = SMOKE,
		colors = { WATER, WHITE },
		count = 60,
		speed = NumberRange.new(22, 40),
		lifetime = NumberRange.new(0.7, 1.1),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.8) }),
		spread = Vector2.new(14, 14),
		acceleration = Vector3.new(0, -70, 0),
		glow = 0.3,
		area = poolArea,
	})
	burst(pool, {
		texture = SPARKLES,
		colors = { WATER, color },
		count = 40,
		speed = NumberRange.new(14, 28),
		lifetime = NumberRange.new(0.8, 1.3),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.2) }),
		spread = Vector2.new(35, 35),
		acceleration = Vector3.new(0, -50, 0),
		glow = 0.8,
		area = poolArea,
	})
	later(timing.beamAt, function()
		beam(pool.Position, color, timing.beamHeight, tier.reach * 2 + 3, timing.beamFor)
		burst(pool, {
			texture = SPARKLES,
			colors = { color, WHITE },
			count = if lite() then 25 else 60,
			speed = NumberRange.new(12, 26),
			lifetime = NumberRange.new(1, 1.6),
			size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
			spread = Vector2.new(12, 12),
			drag = 1,
			glow = 1,
			area = poolArea,
		})
	end)
	-- The roller lands on its axle: a burst of sparkles round it, and a splash.
	later(timing.riseAt + timing.rise * 0.55, function()
		sparkleBurst(at * CFrame.new(0, axle, 0), { color, WHITE, rgb(UpgradeShow.PEN_COLOR) }, 70, 18, poolArea)
		ring(pool.Position + Vector3.new(0, 0.2, 0), WHITE, 2, 10, 0.6, 0.35)
		local splashFx = stand:FindFirstChild("SplashFx")
		local drops = splashFx and splashFx:FindFirstChild("Splash")
		if drops and drops:IsA("ParticleEmitter") then
			drops:Emit(if lite() then 15 else 40)
		end
	end)
	later(timing.bannerAt, function()
		local top = axle + Sticks.maxTop(level)
		banner(
			(at * CFrame.new(0, top + timing.bannerHeight, 0)).Position,
			UpgradeShow.stickLines(level),
			timing.bannerFor
		)
	end)
end

----------------------------------------------------------------------------------------------------------------
-- Watching for marks

-- The last mark seen on each plot and stand (false: none yet). A plot or stand not in here has not been seen yet.
local penMarks: { [Instance]: any } = {}
local stickMarks: { [Instance]: any } = {}

local function watch(marks: { [Instance]: any }, instance: Instance, attribute: string, now: number): boolean
	local mark = instance:GetAttribute(attribute)
	local seen = marks[instance]
	marks[instance] = if mark == nil then false else mark
	if seen == nil then
		-- First sight: whatever is there already happened before this device was looking.
		return false
	end
	local value = if mark == nil then false else mark
	return value ~= seen and UpgradeShow.isFresh(mark, now)
end

local function forget(marks: { [Instance]: any })
	for instance in marks do
		if instance.Parent == nil then
			marks[instance] = nil
		end
	end
end

local function render(deltaTime: number)
	clock += deltaTime
	local now = Workspace:GetServerTimeNow()
	local map = Workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if plots then
		for _, plot in plots:GetChildren() do
			if watch(penMarks, plot, "PenUpgradedAt", now) then
				startPenShow(plot)
			end
			local stand = plot:FindFirstChild(STAND_NAME)
			if stand and watch(stickMarks, stand, "UpgradedAt", now) then
				startStickShow(stand)
			end
		end
	end
	for _, show in penShows do
		stepPenShow(show)
	end
	for _, show in stickShows do
		stepStickShow(show)
	end
	stepEffects()
	stepSplash(deltaTime)
	if clock % 5 < deltaTime then
		forget(penMarks)
		forget(stickMarks)
	end
end

-- While a stand's show runs, where its roller is: how far above its axle, and how far it has turned beyond where it
-- would be. Nil when there is no show (TrainingController turns the roller, and asks this each frame).
function UpgradeController.RollerShow(stand: Instance): (number?, number?)
	local show = stickShows[stand]
	if show == nil then
		return nil, nil
	end
	return UpgradeShow.roller(clock - show.started, show.level, show.ridden)
end

function UpgradeController.Init()
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "UpgradeFx"
	fxFolder.Parent = Workspace
end

function UpgradeController.Start()
	buildSplash(localPlayer:WaitForChild("PlayerGui"))
	RunService.RenderStepped:Connect(render)
end

return UpgradeController
