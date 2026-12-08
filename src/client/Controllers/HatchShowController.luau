-- SHELVED (6 Dec 2026): the owner asked for hatching without any cutscene ("the egg shakes, cracks a couple times
-- ... and hatches there"), so the client no longer starts this (it is left out of init.client.luau) and
-- HatchAnimationController hatches eggs where they lie instead. Kept so it can come back.
--
-- The hatch show (decided 5 Dec 2026: "add an egg hatching animation and make it look excellent"). When one of this
-- player's eggs hatches (the server's PetHatched), the camera cuts to a stage of its own high above the hub, where:
--     1. the egg drops onto a glowing stand with a thud;
--     2. it rocks harder and harder, each knock cracking it a little more, light leaking from the cracks;
--     3. it swells and shudders as light beams burst out of it, then pops: a white flash, a shockwave, the shell's own
--        blocks flying off, sparkles (and confetti for Epic and rarer pets or a mutation);
--     4. the pet springs out at its own size (the camera pulls back as far as it needs), turning gently on the stand in
--        front of a fan of light rays in its rarity's colour (its mutation's for Gold, Diamond, Rainbow or Molten),
--        with "NEW PET!" (or "YOU HATCHED", or "WOW! MYTHIC!" for Legendary and rarer), its name in its mutation's
--        colour, its rarity, mutation and size, its weight and what it earns.
-- A tap moves on (during the egg's knocks, straight to the pop); it moves on by itself after a few seconds. Eggs opened
-- one after another are shown in turn, quicker while more wait, with SKIP ALL. While it plays the HUD and the hotbar
-- are hidden and the player can't walk. A show waits while the player rides, leaps or trains, and is skipped when the
-- Hatch Animation setting is off (Config/Settings). Pets hatching still get their toast as before (InventoryController).
--
-- Everything here is on this device only, built for each show and thrown away after it. The stage stands far from
-- the map so nothing of the world gets in the way: a dark backdrop with a glow and twinkling stars, a stand, the
-- lights, the egg and the pet. If anything goes wrong mid-show, it ends at once and gives the camera and HUD back.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local EggModels = Load.shared("EggModels")
local EggRig = Load.shared("EggRig")
local EggSizes = Load.shared("EggSizes")
local Net = Load.shared("Net")
local NumberFormat = Load.shared("NumberFormat")
local PetAnimations = Load.shared("PetAnimations")
local PetModels = Load.shared("PetModels")
local PetRig = Load.shared("PetRig")
local PetWorth = Load.shared("PetWorth")
local Rarities = Load.shared("Config", "Rarities")
local Runway = Load.shared("Runway")
local Weight = Load.shared("Weight")

local CardBits = require(script.Parent.Parent.Ui.CardBits)
local IndexPanel = require(script.Parent.Parent.Ui.IndexPanel)
local Theme = require(script.Parent.Parent.Ui.Theme)
local UiState = require(script.Parent.Parent.Ui.UiState)

local peek = UiState.Fusion.peek
local localPlayer = Players.LocalPlayer

local HatchShowController = {}

----------------------------------------------------------------------------------------------------------------
-- Numbers

-- Where the stage stands: high above the empty ground behind the hub, where no zone's fog or light reaches.
local STAGE = Vector3.new(0, Runway.HUB_Y + 1600, -2400)
local FIELD_OF_VIEW = 50
-- The camera looks at the stage from in front (pets face -Z), a little to the side and from a little above.
local VIEW = Vector3.new(0.2, 0.24, -1).Unit
-- How much of the screen's height the pet fills, and how far below its middle the camera looks (a share of its
-- height), lifting it above its name.
local PET_FILL = 0.46
local PET_LIFT = 0.3
-- The stand under the egg and pet: how thick, and how high its top is above STAGE.
local STAND_THICKNESS = 1.2
local STAND_TOP = 0.6

-- The egg drops from this high, and the timeline of its knocks: when each knock comes and how hard (0 to 1). Quick
-- shows (while more eggs wait) knock fewer times.
local DROP_HEIGHT = 16
local DROP_TIME = 0.42
local KNOCKS = {
	{ at = 0.8, strength = 0.35 },
	{ at = 1.3, strength = 0.45 },
	{ at = 1.72, strength = 0.6 },
	{ at = 2.05, strength = 0.75 },
	{ at = 2.32, strength = 0.9 },
	{ at = 2.52, strength = 1 },
}
local QUICK_KNOCKS = {
	{ at = 0.6, strength = 0.5 },
	{ at = 0.9, strength = 0.75 },
	{ at = 1.15, strength = 1 },
}
-- After the last knock the egg swells and shudders for CHARGE_TIME, then pops.
local CHARGE_TIME = 0.42
local QUICK_CHARGE_TIME = 0.28
-- How far a knock tips the egg (radians), and how long it rocks.
local KNOCK_TILT = 0.42
local KNOCK_TIME = 0.42
-- How much bigger the egg swells before it pops.
local SWELL = 0.16

-- The pet springs out over POP_TIME; the camera pulls back to it over PULL_TIME.
local POP_TIME = 0.5
local PULL_TIME = 0.75
-- How long the pet is shown before the show moves on by itself (rarer pets a little longer), and before a tap can
-- move it on.
local REVEAL_TIME = 4.6
local RARE_REVEAL_TIME = 6
local QUICK_REVEAL_TIME = 2.6
local TAP_AFTER = 0.7
local FADE_TIME = 0.3

-- The egg's blocks fly this fast (studs a second) and fall this hard, and fade out over the last part of their flight.
local SHARD_SPEED = NumberRange.new(16, 32)
local SHARD_LIFT = NumberRange.new(8, 20)
local SHARD_GRAVITY = Vector3.new(0, -60, 0)
local SHARD_TIME = 1.1
local SHARD_FADE = 0.4

-- The fan of rays behind the pet: how many (more for the rarest), how wide each is (radians) and how fast it turns.
local RAYS = 14
local RARE_RAYS = 20
local RAY_WIDTH = math.rad(5)
local RAY_SPIN = 0.28

-- Rarities from here up are greeted as "WOW! <RARITY>!" and get confetti; mutations always get confetti.
local WOW_RARITY = "Legendary"
local CONFETTI_RARITY = "Epic"
local WOW_ORDER = Rarities.Info[WOW_RARITY].order
local CONFETTI_ORDER = Rarities.Info[CONFETTI_RARITY].order
-- Waiting longer than this (seconds) for the player to be free to watch, a show is dropped.
local WAIT_LIMIT = 90

local MUTATION_RAYS: { [string]: { Color3 } } = {
	Gold = { Color3.fromRGB(255, 214, 70), Color3.fromRGB(255, 160, 40) },
	Diamond = { Color3.fromRGB(150, 236, 255), Color3.fromRGB(220, 250, 255) },
	Molten = { Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 60, 40) },
}
local WHITE = Color3.new(1, 1, 1)
local NIGHT = Color3.fromRGB(10, 8, 24)
local EDGE = Color3.fromRGB(18, 18, 22)
local HEADING = Color3.fromRGB(255, 226, 120)
local SHELL = Color3.fromRGB(250, 244, 226)

-- Sounds that ship with every Roblox client (Config/Sounds explains), and how loud (before the Effects setting).
local SOUND_LAND = "rbxasset://sounds/action_jump_land.mp3"
local SOUND_TICK = "rbxasset://sounds/volume_slider.ogg"
local SOUND_POP = "rbxasset://sounds/impact_explosion_03.mp3"

local SQUARE = "rbxasset://textures/particles/SquareParticle.png"

----------------------------------------------------------------------------------------------------------------
-- Small helpers

local function rarityOrder(rarity: string): number
	local info = Rarities.Info[rarity]
	return if info then info.order else 1
end

local function rarityColor(rarity: string): Color3
	return CardBits.rarityColor(rarity)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function easeOut(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

-- Overshoots a little past 1 and settles back.
local function easeOutBack(t: number): number
	t = math.clamp(t, 0, 1)
	local c = 1.9
	return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2
end

local function newPart(parent: Instance, name: string, size: Vector3, color: Color3, className: string?): BasePart
	local part = Instance.new(className or "Part") :: BasePart
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function newLabel(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Theme.TITLE_FONT
	label.TextColor3 = WHITE
	label.TextScaled = true
	label.RichText = true
	for key, value in props do
		if key ~= "Stroke" then
			(label :: any)[key] = value
		end
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = EDGE
	stroke.Thickness = props.Stroke or 3
	stroke.Parent = label
	label.Parent = parent
	return label
end

local function corner(parent: Instance, radius: UDim)
	local item = Instance.new("UICorner")
	item.CornerRadius = radius
	item.Parent = parent
end

local function effectsVolume(): number
	local setting = UiState.settings.EffectsVolume
	return if setting then peek(setting) else 1
end

local function play(id: string, volume: number, pitch: number?)
	local loudness = volume * effectsVolume()
	if loudness <= 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = loudness
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound:Play()
	task.delay(3, function()
		sound:Destroy()
	end)
end

-- The corners of every visible part of a model: how big it is, as it stands.
local function boundsOf(model: Model): (Vector3, Vector3)
	local low = Vector3.new(math.huge, math.huge, math.huge)
	local high = -low
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for _, sign in { Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1) } do
				for _, flip in { 1, -1 } do
					local point = part.CFrame:PointToWorldSpace(half * sign * flip)
					low = low:Min(point)
					high = high:Max(point)
				end
			end
		end
	end
	if low.X > high.X then
		local position = (model.PrimaryPart :: BasePart).CFrame.Position
		return position - Vector3.one, position + Vector3.one
	end
	return low, high
end

-- How far back the camera stands for something `height` tall and `width` wide (and `depth` deep) to fill `fill` of
-- the screen's height (or of its width, if that is tighter).
local function fitDistance(height: number, width: number, depth: number, fill: number): number
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local aspect = math.max(viewport.X / math.max(viewport.Y, 1), 0.5)
	local tan = math.tan(math.rad(FIELD_OF_VIEW) / 2)
	local byHeight = height / fill / (2 * tan)
	local byWidth = width / (fill * 1.3) / (2 * tan * aspect)
	return math.max(byHeight, byWidth) + depth / 2
end

----------------------------------------------------------------------------------------------------------------
-- The queue

type Show = { [string]: any }

local queue: { any } = {}
local current: Show? = nil
local waitingSince: number? = nil

local function settingOn(): boolean
	local setting = UiState.settings.HatchAnimation
	return setting == nil or peek(setting) ~= false
end

-- Whether the player is free to watch: on their feet (not riding an egg or a pet out on the runway, leaping or rolling
-- on the training stick), with no revive offer waiting.
local function canStart(): boolean
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or Workspace.CurrentCamera == nil then
		return false
	end
	if peek(UiState.riding) or peek(UiState.leaping) or peek(UiState.training) or peek(UiState.reviveOffered) then
		return false
	end
	if peek(UiState.riddenPet) ~= "" and (root :: BasePart).CFrame.Position.Z > 0 then
		return false
	end
	return true
end

----------------------------------------------------------------------------------------------------------------
-- The stage

-- The colours of the rays: the mutation's, or the rarity's with white between for the rarest.
local function rayColors(pet): { Color3 }
	local variant = pet.variant or "Normal"
	if variant == "Rainbow" then
		local colors = {}
		for index = 1, 7 do
			table.insert(colors, Color3.fromHSV((index - 1) / 7, 0.75, 1))
		end
		return colors
	end
	if MUTATION_RAYS[variant] then
		return MUTATION_RAYS[variant]
	end
	local color = rarityColor(pet.rarity)
	if rarityOrder(pet.rarity) >= WOW_ORDER then
		return { color, WHITE }
	end
	return { color }
end

-- A crack across the egg's front: a zig-zag of glowing strips round its middle, in the egg model's own frame (its top
-- towards +X, its front towards +Z: Shared/EggRig). Returns the strips, hidden, in the order they open.
local function buildCracks(show: Show, folder: Instance, size: EggSizes.Size, color: Color3): { BasePart }
	local strips = {}
	local points = {}
	local steps = 9
	for index = 0, steps do
		local angle = lerp(-1.25, 1.25, index / steps)
		local along = (if index % 2 == 0 then 0.16 else -0.08) * size.halfLength + 0.08 * size.halfLength
		local reach = size.radius * math.sqrt(math.max(0.15, 1 - (along / size.halfLength) ^ 2)) * 1.06
		table.insert(points, Vector3.new(along, reach * math.sin(angle), reach * math.cos(angle)))
	end
	-- A branch running up from the middle, for the last knocks.
	local top = { points[6] }
	for index = 1, 3 do
		local along = 0.08 * size.halfLength + index * 0.18 * size.halfLength
		local side = (if index % 2 == 0 then 0.12 else -0.12) * size.radius
		local reach = size.radius * math.sqrt(math.max(0.15, 1 - (along / size.halfLength) ^ 2)) * 1.06
		table.insert(top, Vector3.new(along, side, math.sqrt(math.max(0.01, reach ^ 2 - side ^ 2))))
	end
	local width = math.max(0.12, size.radius * 0.08)
	local function strip(a: Vector3, b: Vector3)
		local length = (b - a).Magnitude
		local part = newPart(folder, "Crack", Vector3.new(width, width * 0.6, length + width), color)
		part.Material = Enum.Material.Neon
		part.Transparency = 1
		local middle = (a + b) / 2
		local outward = Vector3.new(0, middle.Y, middle.Z).Unit
		show.egg.offsets[part] = CFrame.lookAt(middle, b, outward)
		show.egg.sizes[part] = part.Size
		table.insert(show.egg.parts, part)
		table.insert(strips, part)
	end
	-- Open from the middle outwards.
	local order = {}
	local middle = math.floor(#points / 2)
	for offset = 0, #points do
		for _, index in { middle - offset, middle + offset + 1 } do
			if index >= 1 and index < #points and not table.find(order, index) then
				table.insert(order, index)
			end
		end
	end
	for _, index in order do
		strip(points[index], points[index + 1])
	end
	for index = 1, #top - 1 do
		strip(top[index], top[index + 1])
	end
	return strips
end

-- Beams of light bursting out of the egg as it charges: thin glowing spikes from its middle, in the egg's own frame.
local function buildBeams(folder: Instance, color: Color3): { { part: BasePart, direction: Vector3 } }
	local beams = {}
	local random = Random.new(7)
	for _ = 1, 9 do
		-- Mostly out of its front and sides, towards the camera.
		local direction = Vector3.new(random:NextNumber(-0.6, 0.9), random:NextNumber(-1, 1), random:NextNumber(0.2, 1))
		local part = newPart(folder, "Beam", Vector3.new(0.3, 0.3, 0.1), color)
		part.Material = Enum.Material.Neon
		part.Transparency = 1
		table.insert(beams, { part = part, direction = direction.Unit })
	end
	return beams
end

-- The fan of rays: pairs of wedges making a long thin triangle each, from the middle out, in the screen's plane.
local function buildRays(folder: Instance, colors: { Color3 }, count: number): { BasePart }
	local wedges = {}
	for index = 1, count do
		local color = colors[(index - 1) % #colors + 1]
		for _ = 1, 2 do
			local wedge = newPart(folder, "Ray", Vector3.new(0.1, 1, 1), color, "WedgePart")
			wedge.Material = Enum.Material.Neon
			wedge.Transparency = 1
			table.insert(wedges, wedge)
		end
	end
	return wedges
end

-- Places the fan of rays round `center`, turned to `spin`, each `length` long, at `transparency`.
local function placeRays(show: Show, center: Vector3, spin: number, length: number, transparency: number)
	local wedges = show.rays
	local count = #wedges / 2
	local width = length * math.tan(RAY_WIDTH)
	local cframes = {}
	for index = 1, count do
		local angle = spin + (index - 1) / count * math.pi * 2
		local along = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local across = Vector3.new(-math.sin(angle), math.cos(angle), 0)
		for side = 1, 2 do
			local sideways = if side == 1 then across else -across
			local position = center + along * (length / 2) + sideways * (width / 2)
			table.insert(cframes, CFrame.fromMatrix(position, sideways:Cross(along), sideways, along))
		end
	end
	local size = Vector3.new(0.1, width, length)
	if show.raySize ~= size then
		show.raySize = size
		for _, wedge in wedges do
			wedge.Size = size
		end
	end
	if show.rayTransparency ~= transparency then
		show.rayTransparency = transparency
		for _, wedge in wedges do
			wedge.Transparency = transparency
		end
	end
	Workspace:BulkMoveTo(wedges, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

-- The dark backdrop far behind everything: a deep night-blue fading to the rarity's colour in the middle, a soft glow
-- and twinkling stars. A SurfaceGui, so light doesn't change it.
local function buildBackdrop(show: Show, folder: Instance, center: Vector3, width: number, height: number, tint: Color3)
	local part = newPart(folder, "Backdrop", Vector3.new(width, height, 0.2), NIGHT)
	part.CFrame = CFrame.new(center)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sky"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1600, math.floor(1600 * height / width))
	gui.Parent = part
	local sky = Instance.new("Frame")
	sky.Name = "Fill"
	sky.Size = UDim2.fromScale(1, 1)
	sky.BackgroundColor3 = WHITE
	sky.BorderSizePixel = 0
	sky.Parent = gui
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, NIGHT),
		ColorSequenceKeypoint.new(0.5, NIGHT:Lerp(tint, 0.38)),
		ColorSequenceKeypoint.new(1, NIGHT),
	})
	gradient.Parent = sky
	-- A soft round glow in the middle: rings of the rarity's colour, fainter outwards.
	for index = 1, 6 do
		local glow = Instance.new("Frame")
		glow.Name = "Glow" .. index
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		local across = 0.62 - (index - 1) * 0.09
		glow.Size = UDim2.fromScale(across, across * width / height)
		glow.BackgroundColor3 = tint:Lerp(WHITE, (index - 1) * 0.08)
		glow.BackgroundTransparency = 0.93 - index * 0.025
		glow.BorderSizePixel = 0
		corner(glow, UDim.new(0.5, 0))
		glow.Parent = sky
	end
	-- Stars.
	local stars = {}
	local random = Random.new()
	for index = 1, 46 do
		local star = Instance.new("Frame")
		star.Name = "Star" .. index
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(random:NextNumber(0.02, 0.98), random:NextNumber(0.02, 0.98))
		local px = random:NextNumber(4, 11)
		star.Size = UDim2.fromOffset(px, px)
		star.Rotation = 45
		star.BackgroundColor3 = if random:NextNumber() < 0.3 then tint:Lerp(WHITE, 0.5) else WHITE
		star.BorderSizePixel = 0
		star.Parent = sky
		table.insert(
			stars,
			{ frame = star, phase = random:NextNumber(0, math.pi * 2), rate = random:NextNumber(1.5, 4) }
		)
	end
	show.stars = stars
	show.backdrop = part
end

-- A ParticleEmitter for bursts (Emit), on `holder`.
local function emitter(holder: Instance, props: { [string]: any }): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Enabled = false
	particles.LightEmission = 1
	particles.SpreadAngle = Vector2.new(180, 180)
	for key, value in props do
		(particles :: any)[key] = value
	end
	particles.Parent = holder
	return particles
end

local function buildStage(show: Show)
	local pet = show.pet
	local folder = Instance.new("Folder")
	folder.Name = "HatchShow"
	show.folder = folder

	local glowColor = rayColors(pet)[1]
	show.glowColor = glowColor

	-- The egg, standing on the stand. Its parts are moved by hand from where they sit in the egg (`offsets`).
	local eggKind = if typeof(pet.egg) == "string" and EggModels.describe(pet.egg) then pet.egg else nil
	local size = EggSizes.pen(pet.kg, pet.rarity)
	show.eggSize = size
	show.egg = { parts = {}, offsets = {}, sizes = {}, root = nil }
	if eggKind then
		local model = EggRig.build(eggKind, size, if pet.variant == "Molten" then "Molten" else nil)
		local root = model.PrimaryPart :: BasePart
		local base = root.CFrame:Inverse()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				show.egg.offsets[part] = base * part.CFrame
				show.egg.sizes[part] = part.Size
				table.insert(show.egg.parts, part)
				part.CastShadow = false
			end
		end
		model.Parent = folder
		show.egg.model = model
		show.egg.root = root
		-- A light inside it, brightening as it cracks.
		local light = Instance.new("PointLight")
		light.Color = glowColor
		light.Brightness = 0
		light.Range = math.clamp(size.radius * 5, 8, 40)
		light.Shadows = false
		light.Parent = root
		show.eggLight = light
	end
	show.cracks = buildCracks(show, folder, size, glowColor:Lerp(WHITE, 0.35))
	show.beams = buildBeams(folder, glowColor:Lerp(WHITE, 0.5))
	show.eggCenter = STAGE + Vector3.new(0, STAND_TOP + size.halfLength, 0)

	-- The pet, built now (out of sight until the pop) so the pop doesn't stutter.
	local model = PetRig.build(pet.kind, pet.variant, pet.kg)
	if model then
		local root = model.PrimaryPart :: BasePart
		local groundOffset = (model:GetAttribute("GroundOffset") or root.Size.Y / 2) :: number
		show.petGround = groundOffset
		model:PivotTo(CFrame.new(STAGE + Vector3.new(0, STAND_TOP + groundOffset, 0)))
		local low, high = boundsOf(model)
		show.petLow, show.petHigh = low, high
		show.petModel = model
		local design = PetModels.get(pet.kind)
		if design then
			local moves = PetAnimations.movesOf(design.skeleton)
			model:SetAttribute(
				"Move",
				if table.find(moves, "Idle") then "Idle" else PetAnimations.defaultMove(design.skeleton, design.gait)
			)
		end
	else
		show.petLow, show.petHigh = STAGE - Vector3.new(2, 0, 2), STAGE + Vector3.new(2, 4, 2)
	end
	local petSize = show.petHigh - show.petLow
	show.petCenter = (show.petLow + show.petHigh) / 2
	show.petReach = math.max(petSize.X, petSize.Z)
	-- The camera looks a little below the pet's middle, so the pet stands in the top half of the screen, clear of
	-- its name and tags under it.
	show.petFocus = show.petCenter - Vector3.new(0, petSize.Y * PET_LIFT, 0)

	-- Where the camera stands for the egg, and for the pet.
	show.eggDistance = fitDistance(size.halfLength * 2, size.radius * 2, size.radius * 2, 0.4)
	show.petDistance = fitDistance(petSize.Y, math.max(petSize.X, petSize.Z), petSize.Z, PET_FILL)

	-- The stand: a dark round top on a glowing rim, sized for the egg, then the pet.
	local stand = newPart(folder, "Stand", Vector3.new(STAND_THICKNESS, 1, 1), Color3.fromRGB(38, 34, 58))
	stand.Shape = Enum.PartType.Cylinder
	stand.Material = Enum.Material.SmoothPlastic
	local rim = newPart(folder, "Rim", Vector3.new(STAND_THICKNESS * 0.6, 1, 1), glowColor)
	rim.Shape = Enum.PartType.Cylinder
	rim.Material = Enum.Material.Neon
	show.stand, show.rim = stand, rim
	show.standFrom = math.max(size.radius * 3.4, 7)
	show.standTo = math.max(show.standFrom, show.petReach * 1.15 + 2)

	-- The rays, the glow behind the pet, and the backdrop behind them, far enough back for the pet and the camera's
	-- widest view.
	local rayCount = if rarityOrder(pet.rarity) >= WOW_ORDER or (pet.variant and pet.variant ~= "Normal")
		then RARE_RAYS
		else RAYS
	show.rays = buildRays(folder, rayColors(pet), rayCount)
	local behind = math.max(petSize.Z, size.radius * 2) / 2 + 4
	show.rayZ = show.petCenter.Z + behind
	local tan = math.tan(math.rad(FIELD_OF_VIEW) / 2)
	local farthest = math.max(show.eggDistance, show.petDistance) * 1.15
	local backZ = show.rayZ + 8 + petSize.Y * 0.3
	local reach = (farthest + backZ - STAGE.Z) * tan
	show.rayLength = (show.petDistance + behind) * tan * 1.5
	local orb = newPart(folder, "Orb", Vector3.one, glowColor, "Part")
	orb.Shape = Enum.PartType.Ball
	orb.Material = Enum.Material.Neon
	orb.Transparency = 1
	show.orb = orb
	buildBackdrop(
		show,
		folder,
		Vector3.new(STAGE.X, show.petCenter.Y, backZ),
		reach * 2 * 3.4 + 40,
		reach * 2 * 1.5 + 40,
		glowColor
	)

	-- Lights: a key light from the camera's side, a rim light in the glow's colour from behind.
	local key = newPart(folder, "KeyLight", Vector3.one, WHITE)
	key.Transparency = 1
	local keyLight = Instance.new("PointLight")
	keyLight.Brightness = 1.5
	keyLight.Color = Color3.fromRGB(255, 246, 232)
	keyLight.Range = 40
	keyLight.Shadows = false
	keyLight.Parent = key
	show.key, show.keyLight = key, keyLight
	local back = newPart(folder, "RimLight", Vector3.one, WHITE)
	back.Transparency = 1
	back.Position = Vector3.new(STAGE.X, show.petCenter.Y + petSize.Y * 0.3, show.rayZ - 1)
	local rimLight = Instance.new("PointLight")
	rimLight.Brightness = 0
	rimLight.Color = glowColor
	rimLight.Range = math.clamp(show.petReach * 2 + 12, 16, 60)
	rimLight.Shadows = false
	rimLight.Parent = back
	show.rimLight = rimLight

	-- Bursts: sparkles and dust at the egg, confetti for the rarest.
	local holder = newPart(folder, "Bursts", Vector3.one, WHITE)
	holder.Transparency = 1
	holder.Position = show.eggCenter
	show.bursts = holder
	show.sparkles = emitter(holder, {
		Color = ColorSequence.new(glowColor:Lerp(WHITE, 0.3), WHITE),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Speed = NumberRange.new(14, 34),
		Drag = 3,
		Lifetime = NumberRange.new(0.7, 1.4),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-180, 180),
	})
	show.twinkles = emitter(holder, {
		Color = ColorSequence.new(WHITE, glowColor),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 0.7),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Speed = NumberRange.new(2, 6),
		Lifetime = NumberRange.new(1.4, 2.4),
		Rate = 10,
	})
	show.chips = emitter(holder, {
		Texture = SQUARE,
		LightEmission = 0,
		Color = ColorSequence.new(SHELL),
		Size = NumberSequence.new(math.max(0.25, size.radius * 0.1), 0.05),
		Speed = NumberRange.new(6, 13),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = SHARD_GRAVITY * 0.7,
		Lifetime = NumberRange.new(0.5, 0.9),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
		EmissionDirection = Enum.NormalId.Top,
	})
	show.dust = emitter(holder, {
		LightEmission = 0,
		Color = ColorSequence.new(Color3.fromRGB(226, 220, 236)),
		Transparency = NumberSequence.new(0.4, 1),
		Size = NumberSequence.new(1, 2.6),
		Speed = NumberRange.new(5, 9),
		SpreadAngle = Vector2.new(5, 180),
		EmissionDirection = Enum.NormalId.Right,
		Lifetime = NumberRange.new(0.4, 0.7),
		Drag = 4,
	})
	if rarityOrder(pet.rarity) >= CONFETTI_ORDER or (pet.variant and pet.variant ~= "Normal") then
		local colors = {}
		for index, hue in { 0, 0.12, 0.3, 0.55, 0.75, 0.88 } do
			table.insert(colors, ColorSequenceKeypoint.new((index - 1) / 5, Color3.fromHSV(hue, 0.7, 1)))
		end
		show.confetti = emitter(holder, {
			Texture = SQUARE,
			LightEmission = 0.2,
			Color = ColorSequence.new(colors),
			Size = NumberSequence.new(0.45),
			Speed = NumberRange.new(20, 38),
			SpreadAngle = Vector2.new(55, 55),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -26, 0),
			Drag = 1.2,
			Lifetime = NumberRange.new(2, 3),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-400, 400),
		})
	end

	-- The shockwave: a glowing disc facing the camera, and a ring along the stand.
	local wave = newPart(folder, "Shockwave", Vector3.new(0.2, 1, 1), glowColor:Lerp(WHITE, 0.4))
	wave.Shape = Enum.PartType.Cylinder
	wave.Material = Enum.Material.Neon
	wave.Transparency = 1
	local ring = newPart(folder, "GroundRing", Vector3.new(0.2, 1, 1), glowColor)
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Transparency = 1
	show.wave, show.ring = wave, ring

	folder.Parent = Workspace
end

----------------------------------------------------------------------------------------------------------------
-- The words on screen

local function pill(parent: Instance, name: string, text: string, color: Color3, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.Size = UDim2.fromOffset(0, 40)
	frame.BackgroundColor3 = color
	corner(frame, UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = EDGE
	stroke.Thickness = 3
	stroke.Parent = frame
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = frame
	local label = newLabel(frame, {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		TextScaled = false,
		TextSize = 28,
		Font = Theme.FONT,
		Text = text,
		Stroke = 2.5,
	})
	label.Size = UDim2.fromScale(0, 1)
	frame.Parent = parent
	return frame
end

local function buildGui(show: Show)
	local pet = show.pet
	local gui = Instance.new("ScreenGui")
	gui.Name = "HatchShow"
	gui.DisplayOrder = 60
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	show.gui = gui

	-- Tapping anywhere moves on.
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Size = UDim2.fromScale(1, 1)
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.ZIndex = 1
	tap.Parent = gui
	tap.Activated:Connect(function()
		HatchShowController.Next()
	end)

	-- Letterbox bars, sliding in.
	for _, top in { true, false } do
		local bar = Instance.new("Frame")
		bar.Name = if top then "TopBar" else "BottomBar"
		bar.AnchorPoint = Vector2.new(0, if top then 1 else 0)
		bar.Position = UDim2.fromScale(0, if top then 0 else 1)
		bar.Size = UDim2.fromScale(1, 0.1)
		bar.BackgroundColor3 = Color3.fromRGB(6, 4, 16)
		bar.BorderSizePixel = 0
		bar.ZIndex = 2
		bar.Parent = gui
		show[bar.Name] = bar
	end

	-- While the egg cracks: its name, and what it weighs.
	local eggName = if typeof(pet.egg) == "string" then CardBits.eggName(pet.egg) else "Egg"
	local caption = Instance.new("Frame")
	caption.Name = "Caption"
	caption.AnchorPoint = Vector2.new(0.5, 1)
	caption.Position = UDim2.fromScale(0.5, 0.88)
	caption.Size = UDim2.fromOffset(720, 96)
	caption.BackgroundTransparency = 1
	caption.ZIndex = 3
	caption.Parent = gui
	local captionSize = Instance.new("UISizeConstraint")
	captionSize.MaxSize = Vector2.new(720, 96)
	captionSize.Parent = caption
	caption.Size = UDim2.new(0.9, 0, 0, 96)
	newLabel(caption, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 56),
		Text = `Hatching <font color="{CardBits.hex(rarityColor(pet.rarity))}">{eggName}</font>...`,
		ZIndex = 3,
		Stroke = 3.5,
	})
	newLabel(caption, {
		Name = "Weight",
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.new(1, 0, 0, 32),
		Font = Theme.FONT,
		Text = `⚖ {Weight.format(pet.kg)}  •  {string.upper(Weight.sizeOf(Weight.clean(pet.kg)))}`,
		TextColor3 = Color3.fromRGB(226, 226, 240),
		ZIndex = 3,
		Stroke = 2.5,
	})
	show.caption = caption

	-- What hatched.
	local reveal = Instance.new("Frame")
	reveal.Name = "Reveal"
	reveal.AnchorPoint = Vector2.new(0.5, 1)
	reveal.Position = UDim2.fromScale(0.5, 0.9)
	reveal.Size = UDim2.new(0.94, 0, 0, 250)
	reveal.BackgroundTransparency = 1
	reveal.Visible = false
	reveal.ZIndex = 3
	reveal.Parent = gui
	local revealSize = Instance.new("UISizeConstraint")
	revealSize.MaxSize = Vector2.new(900, 250)
	revealSize.Parent = reveal
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = reveal
	show.reveal, show.revealScale = reveal, scale

	local order = rarityOrder(pet.rarity)
	local variant = pet.variant or "Normal"
	local discovered = (peek(IndexPanel.state) or {}).discovered or {}
	local isNew = not discovered[`{pet.kind}/{variant}`]
	local heading = if order >= WOW_ORDER
		then `WOW! {string.upper(pet.rarity)}!`
		elseif isNew then "NEW PET!"
		else "YOU HATCHED"
	newLabel(reveal, {
		Name = "Heading",
		Size = UDim2.new(1, 0, 0, 54),
		Text = heading,
		TextColor3 = if order >= WOW_ORDER then rarityColor(pet.rarity) else HEADING,
		ZIndex = 4,
		Stroke = 4,
	})
	local name = newLabel(reveal, {
		Name = "PetName",
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.new(1, 0, 0, 84),
		Text = CardBits.petName(pet.kind),
		TextColor3 = CardBits.nameColor(variant),
		ZIndex = 4,
		Stroke = 5,
	})
	if variant == "Rainbow" then
		name.TextColor3 = WHITE
		local rainbow = Instance.new("UIGradient")
		local keys = {}
		for index = 0, 6 do
			table.insert(keys, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 0.6, 1)))
		end
		rainbow.Color = ColorSequence.new(keys)
		rainbow.Parent = name
		show.rainbow = rainbow
	end
	local pills = Instance.new("Frame")
	pills.Name = "Tags"
	pills.Position = UDim2.fromOffset(0, 146)
	pills.Size = UDim2.new(1, 0, 0, 44)
	pills.BackgroundTransparency = 1
	pills.ZIndex = 4
	pills.Parent = reveal
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.Padding = UDim.new(0, 12)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = pills
	pill(pills, "Rarity", string.upper(pet.rarity), CardBits.rarityFace(pet.rarity), 1)
	if variant ~= "Normal" then
		pill(pills, "Mutation", string.upper(variant), CardBits.MUTATION_COLORS[variant] or WHITE, 2)
	end
	local sizeName = Weight.sizeOf(Weight.clean(pet.kg))
	pill(pills, "Size", string.upper(sizeName), Color3.fromRGB(58, 58, 70), 3)
	local income = PetWorth.income(pet)
	newLabel(reveal, {
		Name = "Stats",
		Position = UDim2.fromOffset(0, 200),
		Size = UDim2.new(1, 0, 0, 40),
		Font = Theme.FONT,
		Text = `⚖ {Weight.format(pet.kg)}     <font color="#60EC3C">💵 ${NumberFormat.amount(income)}/s</font>`,
		ZIndex = 4,
		Stroke = 3,
	})

	-- "Tap to continue", and how many more wait, with SKIP ALL.
	show.continue = newLabel(gui, {
		Name = "Continue",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromOffset(360, 30),
		Font = Theme.FONT,
		Text = "Tap to continue",
		TextColor3 = Color3.fromRGB(230, 230, 244),
		Visible = false,
		ZIndex = 5,
		Stroke = 2,
	})
	local more = Instance.new("Frame")
	more.Name = "More"
	more.AnchorPoint = Vector2.new(1, 0.5)
	more.Position = UDim2.new(1, -18, 0.05, 0)
	more.Size = UDim2.fromOffset(330, 46)
	more.BackgroundTransparency = 1
	more.ZIndex = 5
	more.Parent = gui
	show.moreText = newLabel(more, {
		Name = "Count",
		Size = UDim2.new(1, -150, 1, 0),
		Font = Theme.FONT,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
		Stroke = 2,
	})
	local skip = Instance.new("TextButton")
	skip.Name = "SkipAll"
	skip.AnchorPoint = Vector2.new(1, 0.5)
	skip.Position = UDim2.fromScale(1, 0.5)
	skip.Size = UDim2.fromOffset(136, 42)
	skip.BackgroundColor3 = Color3.fromRGB(236, 82, 96)
	skip.Text = ""
	skip.ZIndex = 5
	skip.Parent = more
	corner(skip, UDim.new(0, 8))
	local skipEdge = Instance.new("UIStroke")
	skipEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	skipEdge.Color = EDGE
	skipEdge.Thickness = 3
	skipEdge.Parent = skip
	newLabel(skip, {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		Font = Theme.FONT,
		Text = "SKIP ALL",
		ZIndex = 6,
		Stroke = 2,
	})
	skip.Activated:Connect(function()
		HatchShowController.SkipAll()
	end)
	show.more = more

	-- The flash at the pop, over everything.
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = NIGHT
	flash.BackgroundTransparency = 0
	flash.BorderSizePixel = 0
	flash.ZIndex = 10
	flash.Parent = gui
	show.flash = flash

	gui.Parent = localPlayer:FindFirstChildOfClass("PlayerGui")
end

----------------------------------------------------------------------------------------------------------------
-- Taking over the screen, and giving it back

local function takeOver(show: Show)
	local camera = Workspace.CurrentCamera :: Camera
	show.saved = {
		cameraType = camera.CameraType,
		cameraCFrame = camera.CFrame,
		cameraFocus = camera.Focus,
		fieldOfView = camera.FieldOfView,
		guis = {},
	}
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FIELD_OF_VIEW
	-- Every other screen GUI is hidden while the show plays, and only those shown again after.
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, gui in playerGui:GetChildren() do
			if gui:IsA("ScreenGui") and gui ~= show.gui and gui.Enabled then
				gui.Enabled = false
				table.insert(show.saved.guis, gui)
			end
		end
	end
	local ok, shown = pcall(function()
		return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
	end)
	show.saved.backpack = ok and shown
	if show.saved.backpack then
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
	end
	local okControls, controls = pcall(function()
		local playerScripts = localPlayer:FindFirstChild("PlayerScripts")
		local module = playerScripts and playerScripts:FindFirstChild("PlayerModule")
		return if module then (require(module :: any) :: any):GetControls() else nil
	end)
	if okControls and controls and typeof(controls.Disable) == "function" then
		controls:Disable()
		show.saved.controls = controls
	end
	UiState.hatchShowing:set(true)
end

local function giveBack(show: Show)
	local saved = show.saved
	if saved == nil then
		return
	end
	show.saved = nil
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = saved.cameraType
		camera.CFrame = saved.cameraCFrame
		camera.Focus = saved.cameraFocus
		camera.FieldOfView = saved.fieldOfView
	end
	for _, gui in saved.guis do
		if gui.Parent then
			gui.Enabled = true
		end
	end
	if saved.backpack then
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
		end)
	end
	if saved.controls then
		pcall(function()
			saved.controls:Enable()
		end)
	end
end

----------------------------------------------------------------------------------------------------------------
-- The show, frame by frame

-- The knocks for this show, and when it pops.
local function timeline(show: Show)
	local knocks = if show.quick then QUICK_KNOCKS else KNOCKS
	local charge = knocks[#knocks].at + 0.12
	return knocks, charge, charge + (if show.quick then QUICK_CHARGE_TIME else CHARGE_TIME)
end

-- How far the egg is tipped by its knocks at `t`, and how hard it is being knocked (0 to 1).
local function rocking(show: Show, t: number): (number, number)
	local knocks = timeline(show)
	local tilt, shake = 0, 0
	for index, knock in knocks do
		local since = t - knock.at
		if since >= 0 and since < KNOCK_TIME then
			local fade = 1 - since / KNOCK_TIME
			local side = if index % 2 == 0 then 1 else -1
			tilt += side * KNOCK_TILT * knock.strength * math.sin(since * 34) * fade * fade
			shake = math.max(shake, knock.strength * fade)
		end
	end
	return tilt, shake
end

-- Moves the egg's parts: standing at `bottom`, tipped by `tilt` about the view's axis, `scale` times its size, nudged
-- by `jitter`.
local function placeEgg(show: Show, bottom: Vector3, tilt: number, scale: number, jitter: CFrame)
	local egg = show.egg
	local size = show.eggSize
	local frame = CFrame.new(bottom)
		* CFrame.Angles(0, 0, tilt)
		* CFrame.new(0, size.halfLength * scale, 0)
		* jitter
		* CFrame.Angles(0, math.pi, 0)
		* CFrame.Angles(0, 0, math.pi / 2)
	show.eggFrame = frame
	local cframes = table.create(#egg.parts)
	for index, part in egg.parts do
		local offset = egg.offsets[part]
		cframes[index] = frame * CFrame.new(offset.Position * scale) * offset.Rotation
	end
	if show.eggScale ~= scale then
		show.eggScale = scale
		for _, part in egg.parts do
			part.Size = egg.sizes[part] * scale
		end
	end
	Workspace:BulkMoveTo(egg.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

-- The pop: the egg's blocks become flying shards, and the pet appears.
local function pop(show: Show)
	show.popped = true
	local center = show.eggFrame.Position
	local random = Random.new()
	local shards = {}
	for _, part in show.egg.parts do
		if not table.find(show.cracks, part) and part.Transparency < 1 then
			local out = part.CFrame.Position - center
			out = if out.Magnitude > 0.01 then out.Unit else Vector3.new(0, 1, 0)
			-- Thrown out and up, towards the camera more than away from it.
			out = (out + Vector3.new(0, 0.3, -0.35)).Unit
			table.insert(shards, {
				part = part,
				velocity = out * random:NextNumber(SHARD_SPEED.Min, SHARD_SPEED.Max)
					+ Vector3.new(0, random:NextNumber(SHARD_LIFT.Min, SHARD_LIFT.Max), 0),
				spin = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)).Unit
					* random:NextNumber(4, 14),
				cframe = part.CFrame,
				transparency = part.Transparency,
			})
		else
			part.Transparency = 1
		end
	end
	show.shards = shards
	for _, beam in show.beams do
		beam.part.Transparency = 1
	end
	if show.eggLight then
		show.eggLight.Brightness = 0
	end
	show.bursts.Position = center
	show.sparkles:Emit(if show.quick then 40 else 70)
	show.chips:Emit(24)
	if show.confetti then
		show.confetti:Emit(if show.quick then 60 else 120)
	end
	if show.petModel then
		local model = show.petModel :: Model
		model.Parent = show.folder
		show.petScaled = pcall(function()
			model:ScaleTo(0.2)
		end)
	end
	play(SOUND_POP, 0.32, 1.3)
	for index, pitch in { 1.5, 1.68, 2, 2.25, 2.52, 3 } do
		task.delay(0.12 + index * 0.055, function()
			play(SOUND_TICK, 0.35, pitch)
		end)
	end
end

-- Moves the flying shards on, fading them out.
local function stepShards(show: Show, deltaTime: number, since: number)
	local shards = show.shards
	if shards == nil then
		return
	end
	if since > SHARD_TIME then
		for _, shard in shards do
			shard.part.Transparency = 1
		end
		show.shards = nil
		return
	end
	local parts, cframes = {}, {}
	local fade = math.clamp((since - (SHARD_TIME - SHARD_FADE)) / SHARD_FADE, 0, 1)
	for _, shard in shards do
		shard.velocity += SHARD_GRAVITY * deltaTime
		local position = shard.cframe.Position + shard.velocity * deltaTime
		shard.cframe = CFrame.new(position)
			* CFrame.Angles(shard.spin.X * deltaTime, shard.spin.Y * deltaTime, shard.spin.Z * deltaTime)
			* shard.cframe.Rotation
		table.insert(parts, shard.part)
		table.insert(cframes, shard.cframe)
		if fade > 0 then
			shard.part.Transparency = lerp(shard.transparency, 1, fade)
		end
	end
	Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

local function setCamera(show: Show, focus: Vector3, distance: number, wobble: number)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local view = CFrame.Angles(0, wobble, 0):VectorToWorldSpace(VIEW)
	local eye = focus + view * distance
	local shake = CFrame.identity
	if show.shake > 0 then
		local amount = show.shake
		local reduce = UiState.settings.ReduceCameraShake
		if reduce and peek(reduce) then
			amount *= 0.2
		end
		local random = show.random :: Random
		shake = CFrame.new(
			random:NextNumber(-1, 1) * amount,
			random:NextNumber(-1, 1) * amount,
			random:NextNumber(-1, 1) * amount * 0.3
		)
	end
	camera.CFrame = CFrame.lookAt(eye, focus) * shake
	-- Roblox draws the world around the camera's Focus: left at the player, far below, the stage is not drawn at
	-- all (seen in Studio, 5 Dec 2026: the first show after joining was empty sky).
	camera.Focus = CFrame.new(focus)
	-- The key light follows the camera, off to its side and above.
	show.key.Position = focus + view * distance * 0.55 + Vector3.new(distance * 0.2, distance * 0.35, 0)
	show.keyLight.Range = math.clamp(distance * 1.6, 16, 60)
end

local function placeStand(show: Show, across: number)
	local top = STAGE.Y + STAND_TOP
	show.stand.Size = Vector3.new(STAND_THICKNESS, across, across)
	show.stand.CFrame = CFrame.new(STAGE.X, top - STAND_THICKNESS / 2, STAGE.Z) * CFrame.Angles(0, 0, math.pi / 2)
	show.rim.Size = Vector3.new(STAND_THICKNESS * 0.6, across * 1.08, across * 1.08)
	show.rim.CFrame = CFrame.new(STAGE.X, top - STAND_THICKNESS * 0.8, STAGE.Z) * CFrame.Angles(0, 0, math.pi / 2)
end

local function step(show: Show, deltaTime: number)
	show.t += deltaTime
	local t = show.t
	local knocks, chargeAt, popAt = timeline(show)
	local size = show.eggSize
	show.shake = math.max(0, show.shake - deltaTime * 3)

	-- The bars slide in, the flash that hid the cut fades.
	local barIn = easeOut(t / 0.35)
	local closing = show.closingAt
	if closing then
		barIn *= 1 - easeOut((t - closing) / FADE_TIME)
	end
	show.TopBar.Position = UDim2.fromScale(0, lerp(0, 0.1, barIn))
	show.BottomBar.Position = UDim2.fromScale(0, lerp(1, 0.9, barIn))

	local flash = 1
	if t < 0.3 then
		flash = t / 0.3
	end
	if show.popped then
		local since = t - popAt
		local hold = if rarityOrder(show.pet.rarity) >= WOW_ORDER then 0.12 else 0.04
		flash = math.min(flash, if since < hold then 0 else easeOut((since - hold) / 0.6))
	end
	if closing then
		flash = math.min(flash, 1 - math.clamp((t - closing) / FADE_TIME, 0, 1))
	end
	show.flash.BackgroundTransparency = flash
	-- Dark while the show fades in and out; white at the pop, turning to the glow's colour as it fades.
	show.flash.BackgroundColor3 = if not show.popped or closing
		then NIGHT
		elseif t - popAt > 0.1 then show.glowColor:Lerp(WHITE, 0.6)
		else WHITE

	-- Twinkling stars.
	for _, star in show.stars do
		star.frame.BackgroundTransparency = 0.15 + 0.75 * math.sin(t * star.rate + star.phase) ^ 2
	end

	local spin = t * RAY_SPIN
	if not show.popped then
		-- The egg: dropping in, knocked about, cracking, then swelling and shuddering.
		local bottom = Vector3.new(STAGE.X, STAGE.Y + STAND_TOP, STAGE.Z)
		local tilt, shake = rocking(show, t)
		local scale = 1
		local jitter = CFrame.identity
		if t < DROP_TIME then
			local fall = t / DROP_TIME
			bottom += Vector3.new(0, DROP_HEIGHT * (1 - fall * fall), 0)
		elseif t < DROP_TIME + 0.22 then
			bottom += Vector3.new(0, math.sin((t - DROP_TIME) / 0.22 * math.pi) * size.radius * 0.18, 0)
		end
		if not show.landed and t >= DROP_TIME then
			show.landed = true
			show.shake = 0.35
			show.bursts.Position = bottom
			show.dust:Emit(22)
			play(SOUND_LAND, 0.6, 0.85)
		end
		-- Each knock: a crack opens, chips fly, a tick.
		for index, knock in knocks do
			if show.knocked < index and t >= knock.at then
				show.knocked = index
				local open = math.ceil(#show.cracks * index / #knocks)
				for crack = 1, open do
					show.cracks[crack].Transparency = 0
				end
				show.bursts.Position = show.eggCenter
				show.chips:Emit(4 + index * 2)
				show.shake = math.max(show.shake, 0.08 + 0.12 * knock.strength)
				play(SOUND_TICK, 0.55, 0.7 + 0.18 * index)
			end
		end
		local charge = math.clamp((t - chargeAt) / (popAt - chargeAt), 0, 1)
		if t >= chargeAt then
			scale = 1 + SWELL * easeOut(charge)
			local random = show.random :: Random
			local amount = 0.04 + 0.1 * charge
			jitter = CFrame.new(random:NextNumber(-1, 1) * amount * size.radius, 0, 0)
				* CFrame.Angles(0, 0, random:NextNumber(-1, 1) * 0.06 * (0.5 + charge))
			show.shake = math.max(show.shake, 0.05 + 0.12 * charge)
		end
		if #show.egg.parts > 0 then
			placeEgg(show, bottom, tilt, scale, jitter)
		end
		-- Light leaking out, then beams bursting from it as it charges.
		local cracked = show.knocked / #knocks
		if show.eggLight then
			show.eggLight.Brightness = 1.5 * cracked + 6 * charge + 2 * shake
		end
		local frame = show.eggFrame or CFrame.new(show.eggCenter)
		for index, beam in show.beams do
			local grow = math.clamp(charge * 1.6 - (index - 1) * 0.08, 0, 1)
			if grow <= 0 then
				beam.part.Transparency = 1
			else
				local length = size.radius * (1.2 + 3.2 * grow) * scale
				local width = size.radius * 0.12 * (1 - 0.4 * grow)
				local direction = frame:VectorToWorldSpace(beam.direction)
				beam.part.Size = Vector3.new(width, width, length)
				beam.part.CFrame =
					CFrame.lookAt(frame.Position + direction * length / 2, frame.Position + direction * length)
				beam.part.Transparency = 0.15 + 0.4 * (1 - grow)
			end
		end
		-- Faint rays behind the egg once it starts to crack, stronger as it charges.
		local glow = math.clamp(cracked * 0.5 + charge, 0, 1)
		placeRays(
			show,
			Vector3.new(STAGE.X, show.eggCenter.Y, show.rayZ),
			spin,
			size.halfLength * (2.4 + 2 * charge),
			1 - 0.35 * glow
		)
		show.orb.Transparency = 1 - 0.25 * glow
		show.orb.Size = Vector3.one * size.radius * (2.6 + charge)
		show.orb.Position = Vector3.new(STAGE.X, show.eggCenter.Y, show.rayZ - 0.5)
		placeStand(show, show.standFrom)

		-- The camera creeps in with each knock, and closes in as it charges.
		local creep = 1 - 0.1 * cracked - 0.08 * charge
		local camera = Workspace.CurrentCamera
		if camera then
			camera.FieldOfView = FIELD_OF_VIEW - 7 * charge
		end
		setCamera(show, show.eggCenter, show.eggDistance * creep, 0)
		show.caption.Visible = true

		if t >= popAt then
			if camera then
				camera.FieldOfView = FIELD_OF_VIEW
			end
			show.shake = 0.7
			pop(show)
		end
		return
	end

	-- After the pop.
	local since = t - popAt
	stepShards(show, deltaTime, since)
	show.caption.Visible = false

	-- The shockwave and the ring along the stand.
	local wave = easeOut(since / 0.55)
	local waveSize = (show.petReach + 10) * 1.6 * wave + 1
	show.wave.Size = Vector3.new(0.2, waveSize, waveSize)
	show.wave.CFrame = CFrame.new(show.eggCenter) * CFrame.Angles(0, math.pi / 2, 0)
	show.wave.Transparency = if since < 0.6 then lerp(0.25, 1, wave) else 1
	local ringSize = (show.standTo + 8) * 1.5 * easeOut(since / 0.7) + 1
	show.ring.Size = Vector3.new(0.15, ringSize, ringSize)
	show.ring.CFrame = CFrame.new(STAGE.X, STAGE.Y + STAND_TOP + 0.08, STAGE.Z) * CFrame.Angles(0, 0, math.pi / 2)
	show.ring.Transparency = if since < 0.7 then lerp(0.2, 1, easeOut(since / 0.7)) else 1

	-- The pet springs out and turns gently.
	local grow = easeOutBack(since / POP_TIME)
	local model = show.petModel :: Model?
	if model and model.PrimaryPart then
		local scale = math.max(0.2, 0.2 + 0.8 * grow)
		if show.petScaled and show.lastPetScale ~= scale then
			show.lastPetScale = scale
			pcall(function()
				model:ScaleTo(scale)
			end)
		end
		local shown = if show.petScaled then scale else 1
		local hop = math.max(0, math.sin(math.clamp(since / POP_TIME, 0, 1) * math.pi))
			* (show.petHigh.Y - show.petLow.Y)
			* 0.25
		local turn = -0.2 + 0.4 * math.sin(since * 0.8)
		local root = model.PrimaryPart :: BasePart
		root.CFrame = CFrame.new(STAGE.X, STAGE.Y + STAND_TOP + show.petGround * shown + hop, STAGE.Z)
			* CFrame.Angles(0, turn, 0)
	end

	-- The stand grows to the pet; the rays and the glow behind it blaze, then settle.
	local pull = easeOut(since / PULL_TIME)
	placeStand(show, lerp(show.standFrom, show.standTo, pull))
	local blaze = math.clamp(1 - since / 1.2, 0, 1)
	local rayCenter = Vector3.new(STAGE.X, lerp(show.eggCenter.Y, show.petCenter.Y, pull), show.rayZ)
	placeRays(
		show,
		rayCenter,
		spin,
		lerp(show.eggSize.halfLength * 4.4, show.rayLength, pull),
		0.45 + 0.18 * (1 - blaze)
	)
	show.orb.Position = rayCenter - Vector3.new(0, 0, 0.5)
	show.orb.Size = Vector3.one
		* math.max(4, show.petReach * 0.7 + (show.petHigh.Y - show.petLow.Y) * 0.3)
		* (1 + 0.15 * math.sin(t * 2.2))
	-- Soft enough not to wash a pale pet out in front of it.
	show.orb.Transparency = 0.84 - 0.14 * blaze
	show.rimLight.Brightness = 1.5 + 2 * blaze
	if show.rainbow then
		show.rainbow.Offset = Vector2.new((t * 0.4) % 2 - 1, 0)
	end

	-- The camera pulls back to the pet and drifts round it a little.
	local focus = show.eggCenter:Lerp(show.petFocus, pull)
	local distance = lerp(show.eggDistance, show.petDistance, pull)
	setCamera(show, focus, distance, 0.12 * math.sin(since * 0.45))

	-- The words pop in.
	show.reveal.Visible = true
	show.revealScale.Scale = lerp(0.4, 1, easeOutBack((since - 0.15) / 0.45))
	local canTap = since >= TAP_AFTER
	show.continue.Visible = canTap and not closing
	show.continue.TextTransparency = 0.35 + 0.35 * math.sin(t * 4)
	show.more.Visible = #queue > 0 and not closing
	show.moreText.Text = if #queue == 1 then "1 more egg" else `{#queue} more eggs`

	if not closing and since >= show.revealTime then
		HatchShowController.Next()
	end
end

----------------------------------------------------------------------------------------------------------------
-- Running shows

local function finish(show: Show)
	if current == show then
		current = nil
	end
	RunService:UnbindFromRenderStep("HatchShow")
	giveBack(show)
	if show.gui then
		show.gui:Destroy()
	end
	if show.folder then
		show.folder:Destroy()
	end
	if show.petModel and show.petModel.Parent == nil then
		show.petModel:Destroy()
	end
	if #queue == 0 then
		UiState.hatchShowing:set(false)
	end
end

local function start(pet)
	local show: Show = {
		pet = pet,
		t = 0,
		knocked = 0,
		shake = 0,
		popped = false,
		landed = false,
		random = Random.new(),
		quick = #queue > 0,
	}
	local revealTime = if show.quick
		then QUICK_REVEAL_TIME
		elseif rarityOrder(pet.rarity) >= WOW_ORDER then RARE_REVEAL_TIME
		else REVEAL_TIME
	show.revealTime = revealTime
	current = show
	local ok, problem = pcall(function()
		buildStage(show)
		buildGui(show)
		takeOver(show)
		step(show, 0)
	end)
	if not ok then
		warn("HatchShow could not start:", problem)
		finish(show)
		return
	end
	RunService:BindToRenderStep("HatchShow", Enum.RenderPriority.Camera.Value + 2, function(deltaTime)
		if current ~= show then
			return
		end
		local stepped, err = pcall(step, show, math.min(deltaTime, 1 / 20))
		if not stepped then
			warn("HatchShow stopped:", err)
			finish(show)
			return
		end
		local closing = show.closingAt
		if closing and show.t - closing >= FADE_TIME then
			finish(show)
		end
	end)
end

-- Moves the show on: before the pop, straight to the egg's last knock; once the pet is out, to the next egg (or back
-- to the game).
function HatchShowController.Next()
	local show = current
	if show == nil or show.closingAt then
		return
	end
	local _, chargeAt, popAt = timeline(show)
	if not show.popped then
		if show.t < chargeAt - 0.05 then
			-- Every crack opens at once.
			show.t = chargeAt - 0.05
			show.knocked = #timeline(show) - 1
		end
		return
	end
	if show.t - popAt < TAP_AFTER then
		return
	end
	show.closingAt = show.t
end

-- Ends the show now and drops the ones waiting.
function HatchShowController.SkipAll()
	table.clear(queue)
	local show = current
	if show and not show.closingAt then
		show.closingAt = show.t
	end
end

-- Lines up the show for a pet that just hatched (it plays as soon as the player is free).
function HatchShowController.Enqueue(pet: any)
	if typeof(pet) ~= "table" or typeof(pet.kind) ~= "string" or not settingOn() then
		return
	end
	table.insert(queue, {
		uid = pet.uid,
		kind = pet.kind,
		egg = pet.egg,
		zone = pet.zone,
		rarity = if typeof(pet.rarity) == "string" and Rarities.Info[pet.rarity] then pet.rarity else "Common",
		variant = if typeof(pet.variant) == "string" then pet.variant else "Normal",
		kg = Weight.clean(pet.kg),
	})
	UiState.hatchShowing:set(true)
	-- Close the panel the egg was opened from.
	UiState.actions.openPanel("None")
end

-- Whether a show is playing now (for tests).
function HatchShowController.IsPlaying(): boolean
	return current ~= nil
end

local function update()
	if current or #queue == 0 then
		waitingSince = nil
		return
	end
	if not canStart() then
		local now = os.clock()
		waitingSince = waitingSince or now
		if now - (waitingSince :: number) > WAIT_LIMIT then
			table.clear(queue)
			UiState.hatchShowing:set(false)
		end
		return
	end
	waitingSince = nil
	start(table.remove(queue, 1))
end

function HatchShowController.Init()
	Net.PetHatched.OnClientEvent:Connect(HatchShowController.Enqueue)
end

function HatchShowController.Start()
	RunService.RenderStepped:Connect(update)
end

return HatchShowController
