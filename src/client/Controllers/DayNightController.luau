-- Runs the day and night: each runway cycle is one day (Shared/CycleClock). It is broad daylight the moment each zone
-- sends out its fresh lineup of eggs, and the sun crosses from morning to afternoon while the runway is open. As the
-- runway closes, night falls in a second and a wall rises out of the ground across the mouth of the runway, showing
-- a moon and the seconds until day (decided, from the owner's reference). Ten seconds later the wall is gone and it
-- is day again at once.
-- Worked out from the shared clock on this device, so everyone sees the same sky and the same wall without the
-- server sending anything.
-- Nights are moonlit, not dark (decided: the owner found them too dark), so the hub and runway stay easy to see.
-- The fog in the distance (MapService sets how far off it starts and ends) is a bright, milky white-blue by day, so
-- the runway ahead fades into pale light, and a soft blue by night.
--
-- The wall is solid, so nobody sets off down the runway while it is closed. It is this device's own part: it only
-- ever blocks this player's character, which this device moves, and nothing the server decides depends on it.
--
-- Some zones have a light of their own (Shared/ZoneMoods), from where this device's camera is: under the Ocean's
-- water the fog closes in, deep blue, and everything is tinted blue; through the Volcano a warm haze hangs in the air.
--
-- During Magma Rain (Config/Events) the light turns warm and smoky everywhere, the hub too, blended in over a few seconds
-- (see MAGMA below; MagmaRainController shows the volcanic sky, the meteors and the falling ash and embers). It stays day.
--
-- The sun moves on in small steps every couple of seconds, and goes straight to night as the runway closes
-- (CycleClock.sunTime), since every move of it makes the device work out its light and shadows again. In
-- Performance Mode the fog comes a little closer in (Config/Performance.MODE), so less is drawn.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local CycleClock = Load.shared("CycleClock")
local HubLayout = Load.shared("HubLayout")
local Performance = Load.shared("Config", "Performance")
local Runway = Load.shared("Runway")
local ZoneMoods = Load.shared("ZoneMoods")

local MagmaRainController = require(script.Parent.MagmaRainController)
local PerformanceController = require(script.Parent.PerformanceController)

-- The time of day last given to Lighting, so it is only set when the sun moves.
local shownSun: number? = nil

-- Magma Rain (decided 1 Dec 2026: "turn the skies into a dark volcanic atmosphere"), blended in over a few seconds as it
-- begins and ends (MagmaRainController.Weight): the light dims a little and turns warm, an ember-orange haze hangs in
-- the distance, and everything is tinted a touch ember red. It stays day (decided 1 Dec 2026, after the first play
-- test: "magma rain makes the sky turn to night, it shouldnt, it also makes the map just a bit too dark"; it had sunk the
-- sun to dusk, 18.35, with a much darker light). Roblox's sky itself can only change colour with the time of day (dusk
-- is night at once), so MagmaRainController hangs a sky of parts round the camera, which the fog colours: the haze's
-- ember orange towards the horizon, deep crimson overhead (decided 2 Dec 2026: the owner asked for a cooler sky colour;
-- the haze was a dusty red-brown, 196, 132, 108, under Roblox's blue sky).
local MAGMA = {
	brightness = 2.35,
	ambient = Color3.fromRGB(136, 104, 98),
	outdoor = Color3.fromRGB(170, 124, 110),
	fog = Color3.fromRGB(204, 80, 46),
	fogStart = 100,
	fogEnd = 600,
	tint = Color3.fromRGB(255, 228, 212),
	exposure = 0,
}

-- How much darker a zone's own fog is at night than by day.
local MOOD_NIGHT_DIM = 0.35
-- This device's tint for the zones' moods (white when there is none).
local tint: ColorCorrectionEffect? = nil

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local DayNightController = {}

local DAY = {
	brightness = 2.6,
	ambient = Color3.fromRGB(112, 112, 120),
	outdoor = Color3.fromRGB(146, 146, 154),
	fog = Color3.fromRGB(220, 233, 245),
	exposure = 0,
}
local NIGHT = {
	brightness = 1.8,
	ambient = Color3.fromRGB(104, 110, 150),
	outdoor = Color3.fromRGB(140, 150, 200),
	fog = Color3.fromRGB(92, 108, 160),
	exposure = 0.35,
}

-- The wall's look: a bright white face (lit like a sign, so it stays white at night) with a soft lavender-grey rim,
-- and the moon, clouds and countdown in dark slate, as on the owner's reference.
local WALL_FACE = Color3.fromRGB(240, 241, 248)
local WALL_RIM = Color3.fromRGB(196, 200, 222)
local INK = Color3.fromRGB(56, 60, 78)
local CLOUD = Color3.fromRGB(70, 74, 92)
-- How many pixels each stud of the wall's face gets.
local PIXELS_PER_STUD = 8
local RIM = 1.2

local wall: Model? = nil
local countdowns: { TextLabel } = {}
local shownSeconds = -1
local shownRise = -1

local function rgbFrame(name: string, props: { [string]: any }, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	for key, value in props do
		(frame :: any)[key] = value
	end
	frame.Parent = parent
	return frame
end

local function circle(name: string, center: UDim2, diameter: number, color: Color3, parent: Instance): Frame
	local frame = rgbFrame(name, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(diameter, diameter),
		BackgroundColor3 = color,
	}, parent)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	return frame
end

-- A cloud: a flat-bottomed pill with three puffs on top. `gap` grows every piece, for the outline in the wall's
-- colour that sets it apart from the moon behind it. `scale` sizes it; `at` is the middle of its base, in pixels.
local function cloud(name: string, at: Vector2, scale: number, gap: number, color: Color3, parent: Instance)
	local group = rgbFrame(name, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, parent)
	local function piece(x: number, y: number, d: number)
		circle("Puff", UDim2.fromOffset(at.X + x * scale, at.Y + y * scale), d * scale + gap * 2, color, group)
	end
	local base = rgbFrame("Base", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(at.X, at.Y + gap),
		Size = UDim2.fromOffset(150 * scale + gap * 2, 52 * scale + gap * 2),
		BackgroundColor3 = color,
	}, group)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = base
	piece(-42, -40, 64)
	piece(4, -56, 90)
	piece(48, -34, 56)
	return group
end

-- The moon and its clouds, drawn from round frames: a crescent (a circle with a circle of the wall's colour over its
-- upper right), a big cloud across its foot and a small one to its left.
local function moonIcon(parent: Instance): Frame
	local icon = rgbFrame("Moon", {
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(250, 220),
	}, parent)
	circle("Disc", UDim2.fromOffset(112, 96), 168, INK, icon)
	circle("Bite", UDim2.fromOffset(162, 56), 144, WALL_FACE, icon)
	-- Each cloud twice: once a little bigger in the wall's colour, for its outline, then itself.
	cloud("BigCloudGap", Vector2.new(160, 206), 1.05, 9, WALL_FACE, icon)
	cloud("BigCloud", Vector2.new(160, 206), 1.05, 0, CLOUD, icon)
	cloud("SmallCloudGap", Vector2.new(48, 150), 0.6, 8, WALL_FACE, icon)
	cloud("SmallCloud", Vector2.new(48, 150), 0.6, 0, CLOUD, icon)
	return icon
end

-- One face of the wall: the moon and the countdown side by side, in the middle.
local function face(part: BasePart, normal: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Name = normal.Name .. "Face"
	gui.Face = normal
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	-- Barely touched by the light, so the wall stays bright white by night.
	gui.LightInfluence = 0.15
	gui.Parent = part

	local back = rgbFrame("Back", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WALL_FACE }, gui)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 36)
	layout.Parent = back

	moonIcon(back)
	local label = Instance.new("TextLabel")
	label.Name = "Countdown"
	label.LayoutOrder = 2
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromOffset(300, 220)
	label.Font = Enum.Font.FredokaOne
	label.Text = ""
	label.TextColor3 = INK
	label.TextSize = 200
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = back
	table.insert(countdowns, label)
end

local function buildWall(): Model
	local spec = HubLayout.NIGHT_WALL
	local model = Instance.new("Model")
	model.Name = "NightWall"

	local function block(name: string, size: Vector3, offset: Vector3, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = size
		part.Color = color
		part.CFrame = CFrame.new(offset)
		part.Parent = model
		return part
	end

	-- Built round its middle at the origin; DayNightController moves it into place.
	local panel = block("Panel", Vector3.new(spec.width, spec.height, spec.thickness), Vector3.zero, WALL_FACE)
	model.PrimaryPart = panel
	-- The rim: a frame round the face, standing a little proud of it on both sides.
	local rimDepth = spec.thickness + 0.8
	local halfW, halfH = spec.width / 2, spec.height / 2
	block("RimTop", Vector3.new(spec.width, RIM, rimDepth), Vector3.new(0, halfH - RIM / 2, 0), WALL_RIM)
	block("RimLeft", Vector3.new(RIM, spec.height, rimDepth), Vector3.new(-halfW + RIM / 2, 0, 0), WALL_RIM)
	block("RimRight", Vector3.new(RIM, spec.height, rimDepth), Vector3.new(halfW - RIM / 2, 0, 0), WALL_RIM)

	-- Front faces -z, into the hub; Back faces down the runway, for anyone out there looking back.
	face(panel, Enum.NormalId.Front)
	face(panel, Enum.NormalId.Back)
	return model
end

-- How high the wall's middle stands when it has risen `rise` of the way: it springs up out of the ground with a
-- little overshoot, and stands sunk a stud into it, so there is never a gap underneath.
local function wallCFrame(rise: number): CFrame
	local spec = HubLayout.NIGHT_WALL
	local eased = 1
	if rise < 1 then
		-- An ease-out with a small overshoot ("back"), so it pops up and settles.
		local t = rise - 1
		local s = 1.4
		eased = 1 + (s + 1) * t * t * t + s * t * t
	end
	local top = Runway.BASE_Y + spec.height - 1
	local y = top - spec.height / 2 - spec.height * (1 - eased)
	return CFrame.new(0, y, spec.z)
end

local function updateWall(now: number)
	local rise, secondsLeft = CycleClock.nightWall(now)
	local shown = rise > 0 and secondsLeft > 0
	if not shown then
		if wall then
			wall.Parent = nil
		end
		shownRise = -1
		return
	end
	if wall == nil then
		wall = buildWall()
	end
	local model = wall :: Model
	if rise ~= shownRise then
		shownRise = rise
		model:PivotTo(wallCFrame(rise))
	end
	if model.Parent ~= Workspace then
		model.Parent = Workspace
	end
	local seconds = math.ceil(secondsLeft)
	if seconds ~= shownSeconds then
		shownSeconds = seconds
		for _, label in countdowns do
			label.Text = `{seconds}s`
		end
	end
end

local function update()
	local now = Workspace:GetServerTimeNow()
	local daylight = CycleClock.daylight(now)
	local magma = MagmaRainController.Weight()
	local sun = CycleClock.sunTime(now, Performance.SUN_STEP)
	if sun ~= shownSun then
		shownSun = sun
		Lighting.ClockTime = sun
	end
	local brightness = NIGHT.brightness + (DAY.brightness - NIGHT.brightness) * daylight
	Lighting.Brightness = brightness + (MAGMA.brightness - brightness) * magma
	Lighting.Ambient = NIGHT.ambient:Lerp(DAY.ambient, daylight):Lerp(MAGMA.ambient, magma)
	Lighting.OutdoorAmbient = NIGHT.outdoor:Lerp(DAY.outdoor, daylight):Lerp(MAGMA.outdoor, magma)
	local exposure = NIGHT.exposure + (DAY.exposure - NIGHT.exposure) * daylight

	-- The fog, and a zone's own light where the camera is.
	local fog = NIGHT.fog:Lerp(DAY.fog, daylight)
	local fogStart, fogEnd = ZoneMoods.FOG_START, ZoneMoods.FOG_END
	local tintColor = Color3.new(1, 1, 1)
	local camera = Workspace.CurrentCamera
	if camera then
		local position = camera.CFrame.Position
		-- Light at the hub, closer out on the runway.
		fogStart, fogEnd = ZoneMoods.baseFog(position.Z)
		local mood, weight = ZoneMoods.at(position.X, position.Y, position.Z)
		if mood and weight > 0 then
			local moodFog = rgb(mood.fog):Lerp(Color3.new(0, 0, 0), (1 - daylight) * MOOD_NIGHT_DIM)
			fog = fog:Lerp(moodFog, weight)
			fogStart += (mood.fogStart - fogStart) * weight
			fogEnd += (mood.fogEnd - fogEnd) * weight
			tintColor = tintColor:Lerp(rgb(mood.tint), weight)
			exposure += mood.exposure * weight
		end
	end
	if magma > 0 then
		fog = fog:Lerp(MAGMA.fog, magma)
		fogStart += (math.min(fogStart, MAGMA.fogStart) - fogStart) * magma
		fogEnd += (math.min(fogEnd, MAGMA.fogEnd) - fogEnd) * magma
		tintColor = tintColor:Lerp(MAGMA.tint, magma)
		exposure += MAGMA.exposure * magma
	end
	if PerformanceController.IsOn() then
		fogStart *= Performance.MODE.fogScale
		fogEnd *= Performance.MODE.fogScale
	end
	Lighting.ExposureCompensation = exposure
	Lighting.FogColor = fog
	Lighting.FogStart = fogStart
	Lighting.FogEnd = fogEnd
	if tint == nil or tint.Parent ~= Lighting then
		local effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "ZoneTint"
		effect.Parent = Lighting
		tint = effect
	end
	if tint then
		tint.TintColor = tintColor
	end
	updateWall(now)
end

function DayNightController.Start()
	update()
	RunService.RenderStepped:Connect(update)
end

return DayNightController
