-- Hatches an egg where it lies in its pen (decided 6 Dec 2026, replacing the hatch show's cutscene: "the egg shakes,
-- cracks a couple times ... and hatches there in a good animation"), whether it was opened at the egg or from the
-- Growing Eggs panel. When the server marks one of the pens' eggs hatched (PlotService: HatchedAt, with the pet that
-- came out in HatchedPet, "Kind:Variant:Kg", and HatchedRarity), every device near it copies the egg, hides the real
-- one (the server removes it a moment later) and plays, in the pet's rarity colour:
--     three wobbles on its straw bed, each harder than the last, the first two cracking it with a puff of shell chips
--     and light leaking out of the cracks; a swell, then the egg bursts, its blocks flying apart and bouncing away,
--     with a flash, a ring along the ground and sparkles (confetti and a pillar of light from Legendary up); the pet
--     springs out, growing as it spins, and lands where the egg was with its name, rarity and weight over it.
-- Then it joins the pen's other pets from where it landed (PenController holds it back until then), or shrinks away
-- into the player's pets if it is not going in the pen. The owner's "hatched!" message waits for the pet to land
-- (InventoryController asks revealIn). With the Hatch Animation setting off, or the egg far from the camera, the egg
-- just bursts in a puff of shell and sparkles.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local PetAnimations = Load.shared("PetAnimations")
local PetModels = Load.shared("PetModels")
local PetRig = Load.shared("PetRig")
local Rarities = Load.shared("Config", "Rarities")
local Runway = Load.shared("Runway")
local Weight = Load.shared("Weight")

local Panels = require(script.Parent.Parent.Ui.Panels)
local Theme = require(script.Parent.Parent.Ui.Theme)
local UiState = require(script.Parent.Parent.Ui.UiState)
local PenController = require(script.Parent.PenController)

local HatchAnimationController = {}

-- A hatch seen this long after it happened (a player arriving late) is not played.
local LATE = 3
-- Eggs further than this from the camera just burst.
local SHOW_DISTANCE = 260
-- The wobbles: when each starts and how long it lasts (seconds), how far it tips the egg (radians), how high it hops
-- (in egg half-lengths) and how many times it rocks to and fro.
local BEATS = {
	{ at = 0, length = 0.55, swing = math.rad(7), hop = 0, rocks = 2 },
	{ at = 0.85, length = 0.6, swing = math.rad(12), hop = 0.12, rocks = 2.5 },
	{ at = 1.7, length = 0.65, swing = math.rad(18), hop = 0.22, rocks = 3.5 },
}
-- When the cracks appear, then the egg swells, bursts, and the pet lands, shows its name and leaves it.
local CRACK_AT = { 0.55, 1.45 }
local SWELL_AT = 2.35
local BURST_AT = 2.55
local RISE_TIME = 0.7
local LABEL_TIME = 2.4
local LEAVE_TIME = 0.45
local GRAVITY = 70
-- The top of a plot's floor (as PenController).
local FLOOR_Y = Runway.HUB_Y + 0.4
local DARK = Color3.fromRGB(34, 26, 40)
local WHITE = Color3.new(1, 1, 1)
local EDGE = Color3.fromRGB(18, 18, 22)
local DUST = Color3.fromRGB(214, 190, 140)
local CONFETTI = {
	Color3.fromRGB(255, 86, 86),
	Color3.fromRGB(255, 214, 64),
	Color3.fromRGB(96, 226, 110),
	Color3.fromRGB(80, 170, 255),
	Color3.fromRGB(236, 110, 230),
}
-- Legendary and rarer get the confetti and the pillar of light.
local GRAND_FROM = table.find(Rarities.Order, "Legendary") or 5

type Piece = {
	part: BasePart,
	velocity: Vector3,
	spin: Vector3,
	age: number,
	life: number,
	floor: number,
	from: number,
}
type Tween = { age: number, life: number, step: (number) -> (), finish: (() -> ())? }
type Pop = { [string]: any }

local random = Random.new()
local folder: Folder
local pops: { Pop } = {}
local pieces: { Piece } = {}
local tweens: { Tween } = {}
-- Eggs (by uid) watched for their hatching, and those already hatched here.
local hooked: { [string]: boolean } = {}
local started: { [string]: boolean } = {}

local function settingOn(): boolean
	local setting = UiState.settings.HatchAnimation
	return setting == nil or UiState.Fusion.peek(setting) ~= false
end

local function backOut(t: number): number
	local s = 1.9
	t -= 1
	return t * t * ((s + 1) * t + s) + 1
end

local function newPart(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

local function tween(life: number, step: (number) -> (), finish: (() -> ())?)
	table.insert(tweens, { age = 0, life = life, step = step, finish = finish })
	step(0)
end

-- A part thrown into the air: it falls, bounces on the floor, tumbles and fades away.
local function fling(part: BasePart, velocity: Vector3, life: number, floor: number)
	table.insert(pieces, {
		part = part,
		velocity = velocity,
		spin = Vector3.new(random:NextNumber(-9, 9), random:NextNumber(-9, 9), random:NextNumber(-9, 9)),
		age = 0,
		life = life,
		floor = floor,
		from = part.Transparency,
	})
end

-- A burst of particles from a spot, then gone.
local function emit(at: Vector3, count: number, setup: (ParticleEmitter) -> ())
	local holder = newPart(Vector3.one, CFrame.new(at), WHITE)
	holder.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	setup(emitter)
	emitter.Parent = holder
	emitter:Emit(count)
	task.delay(3.5, function()
		holder:Destroy()
	end)
end

local function sparkles(at: Vector3, color: Color3, count: number, speed: number)
	emit(at, count, function(emitter)
		emitter.Color = ColorSequence.new(color:Lerp(WHITE, 0.4), color)
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new(0.9, 0)
		emitter.Speed = NumberRange.new(speed * 0.5, speed)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Drag = 3
	end)
end

-- A ring spreading along the ground and fading.
local function ring(at: Vector3, color: Color3, from: number, to: number, life: number)
	local disc = newPart(Vector3.new(0.25, from, from), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), color)
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	tween(life, function(t)
		local size = from + (to - from) * (1 - (1 - t) ^ 3)
		disc.Size = Vector3.new(0.25, size, size)
		disc.Transparency = 0.25 + 0.75 * t
	end, function()
		disc:Destroy()
	end)
end

-- The quick version: shell bits and sparkles flying out of the egg's bed.
local function puff(egg: Model)
	local bed = egg:FindFirstChild("Bed")
	if bed == nil or not bed:IsA("BasePart") then
		return
	end
	local at = bed.CFrame.Position + Vector3.new(0, 2.5, 0)
	emit(at, 30, function(emitter)
		emitter.Color = ColorSequence.new(Color3.fromRGB(250, 246, 232))
		emitter.Size = NumberSequence.new(0.6, 0.2)
		emitter.Speed = NumberRange.new(12, 22)
		emitter.SpreadAngle = Vector2.new(50, 50)
		emitter.Acceleration = Vector3.new(0, -40, 0)
		emitter.Lifetime = NumberRange.new(0.8, 1.2)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-200, 200)
	end)
	sparkles(at, Color3.fromRGB(255, 236, 140), 40, 14)
end

-- Hides the server's egg on this device (it is removed a moment later).
local function hide(egg: Model)
	for _, thing in egg:GetDescendants() do
		if thing:IsA("BasePart") then
			thing.Transparency = 1
		elseif thing:IsA("ParticleEmitter") or thing:IsA("Light") or thing:IsA("BillboardGui") then
			thing.Enabled = false
		end
	end
end

-- How far the egg's shell is from its middle at a height above its foot (studs): an egg-shaped outline.
local function shellRadius(pop: Pop, height: number): number
	local across = (height - pop.halfLength) / pop.halfLength
	return pop.radius * math.sqrt(math.max(0, 1 - across * across)) + 0.08
end

-- A zigzag crack across the side of the egg facing the camera, glowing as the light inside grows, and a puff of chips.
local function crack(pop: Pop, number: number)
	local around = pop.toward + (if number == 1 then -0.45 else 0.55)
	local height = pop.halfLength * (if number == 1 then 0.9 else 1.25)
	local thick = math.max(0.12, pop.radius * 0.07)
	local points = {}
	for step = 0, 5 do
		local angle = around + (step - 2.5) * 0.3
		local y = height + (if step % 2 == 0 then 0.16 else -0.16) * pop.halfLength
		local reach = shellRadius(pop, y)
		table.insert(points, Vector3.new(math.sin(angle) * reach, y, math.cos(angle) * reach))
	end
	for step = 1, #points - 1 do
		local a, b = points[step], points[step + 1]
		local rest = CFrame.lookAt((a + b) / 2, b)
		local line = newPart(Vector3.new(thick, thick, (b - a).Magnitude + thick), pop.base * rest, DARK)
		line.Name = "Crack"
		line.Material = Enum.Material.Neon
		line.Parent = pop.copy
		pop.rest[line] = rest
		pop.sizes[line] = line.Size
		table.insert(pop.parts, line)
		table.insert(pop.cracks, line)
	end
	local spot = (pop.base * CFrame.new(points[3])).Position
	local outward = (spot - pop.center) * Vector3.new(1, 0, 1)
	outward = if outward.Magnitude > 0.01 then outward.Unit else Vector3.zAxis
	for _ = 1, 4 + number * 2 do
		local size = math.max(0.25, pop.radius * random:NextNumber(0.1, 0.18))
		local chip = newPart(Vector3.one * size, CFrame.new(spot), pop.shell)
		local push = outward * random:NextNumber(6, 12)
			+ Vector3.new(random:NextNumber(-4, 4), 0, random:NextNumber(-4, 4))
		fling(chip, push + Vector3.new(0, random:NextNumber(8, 15), 0), random:NextNumber(0.7, 1), pop.floor)
	end
	sparkles(spot, pop.color, 10 + number * 6, 8)
	ring(pop.base.Position + Vector3.new(0, 0.1, 0), pop.color, pop.radius * 2, pop.radius * 4, 0.4)
end

-- Where the egg's parts go this moment, before it bursts: rocking on its foot, hopping, swelling.
local function pose(pop: Pop, t: number)
	local swing, lift = 0, 0
	for _, beat in BEATS do
		local u = (t - beat.at) / beat.length
		if u >= 0 and u <= 1 then
			swing = beat.swing * math.sin(u * math.pi) * math.sin(u * math.pi * 2 * beat.rocks)
			lift = beat.hop * pop.halfLength * math.sin(u * math.pi)
		end
	end
	local scale = 1
	if t > SWELL_AT then
		local u = math.clamp((t - SWELL_AT) / (BURST_AT - SWELL_AT), 0, 1)
		scale = 1 + 0.16 * u
		swing = math.rad(4) * math.sin(t * 90)
	end
	local frame = pop.base * CFrame.new(0, lift, 0) * CFrame.Angles(swing * 0.35, 0, swing)
	for _, part in pop.parts do
		local rest = pop.rest[part]
		if scale ~= 1 then
			part.Size = pop.sizes[part] * scale
			rest = rest - rest.Position + rest.Position * scale
		end
		part.CFrame = frame * rest
	end
	-- The light inside: nothing until the first crack, brighter after each, blazing before the burst.
	local glow = if t < CRACK_AT[1]
		then 0
		elseif t < CRACK_AT[2] then 0.4
		else 0.65 + 0.35 * math.clamp((t - CRACK_AT[2]) / (BURST_AT - CRACK_AT[2]), 0, 1)
	glow *= 0.88 + 0.12 * math.sin(t * 37)
	for _, line in pop.cracks do
		line.Color = DARK:Lerp(pop.color:Lerp(WHITE, 0.25), glow)
	end
	pop.light.Brightness = 5 * glow
end

-- The pet's name, rarity and weight over it.
local function label(pop: Pop)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HatchLabel"
	billboard.Adornee = pop.petRoot
	billboard.Size = UDim2.fromOffset(320, 96)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, pop.petRoot.Size.Y / 2 + 3, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 220
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = billboard
	local function line(name: string, text: string, color: Color3, top: number, height: number): TextLabel
		local text_ = Instance.new("TextLabel")
		text_.Name = name
		text_.BackgroundTransparency = 1
		text_.Position = UDim2.fromScale(0, top)
		text_.Size = UDim2.fromScale(1, height)
		text_.Font = Theme.FONT
		text_.TextScaled = true
		text_.Text = text
		text_.TextColor3 = color
		local stroke = Instance.new("UIStroke")
		stroke.Color = EDGE
		stroke.Thickness = 2.5
		stroke.Parent = text_
		text_.Parent = billboard
		return text_
	end
	local grand = pop.grand
	local name = line("PetName", Panels.fullPetName(pop.kind, pop.variant), pop.color, 0, 0.56)
	local info = line(
		"Info",
		`{if grand then "★ " else ""}{string.upper(pop.rarity)}{if grand then " ★" else ""}  •  {Weight.format(
			pop.kg
		)}`,
		if grand then pop.color:Lerp(WHITE, 0.3) else WHITE,
		0.58,
		0.38
	)
	billboard.Parent = pop.pet
	pop.label = billboard
	tween(0.35, function(t)
		scale.Scale = backOut(t)
	end)
	local lift = billboard.StudsOffsetWorldSpace
	tween(LABEL_TIME + LEAVE_TIME, function(t)
		local time = t * (LABEL_TIME + LEAVE_TIME)
		local fade = math.clamp((time - LABEL_TIME) / LEAVE_TIME, 0, 1)
		billboard.StudsOffsetWorldSpace = lift + Vector3.new(0, 0.4 * math.sin(time * 3) + fade * 2, 0)
		for _, text in { name, info } do
			text.TextTransparency = fade
			local stroke = text:FindFirstChildOfClass("UIStroke") :: UIStroke
			stroke.Transparency = fade
		end
	end)
end

local function scalePet(pop: Pop, scale: number)
	if pop.canScale then
		local ok = pcall(function()
			local pet = pop.pet :: Model
			pet:ScaleTo(math.max(scale, 0.05))
		end)
		pop.canScale = ok
	end
end

-- Where the pet's root goes as it springs out: up and down in an arc, spinning once, growing.
local function placePet(pop: Pop, u: number)
	local scale = if pop.canScale then 0.25 + 0.75 * backOut(u) else 1
	scalePet(pop, scale)
	local arc = 4 * pop.jump * u * (1 - u)
	local position = Vector3.new(pop.base.X, FLOOR_Y + pop.groundOffset * scale + arc, pop.base.Z)
	local spin = (1 - (1 - u) ^ 2) * math.pi * 2
	pop.petRoot.CFrame = CFrame.lookAt(position, position + pop.facing) * CFrame.Angles(0, spin, 0)
end

-- The egg bursts: its blocks and cracks fly apart, with a flash, a ring and sparkles; the pet springs out.
local function burst(pop: Pop)
	pop.burst = true
	local center = pop.center
	for _, part in pop.parts do
		if part.Transparency < 1 then
			local out = part.CFrame.Position - center
			local flat = out * Vector3.new(1, 0, 1)
			local direction = if flat.Magnitude > 0.05
				then flat.Unit
				else Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)).Unit
			local speed = random:NextNumber(10, 20) * (0.7 + math.min(pop.radius, 4) * 0.15)
			part.Parent = folder
			fling(
				part,
				direction * speed + Vector3.new(0, random:NextNumber(14, 26) + out.Y * 2, 0),
				random:NextNumber(1, 1.5),
				pop.floor
			)
		end
	end
	table.clear(pop.parts)
	local copyRoot = pop.copy:FindFirstChild("Egg")
	if copyRoot then
		copyRoot:Destroy()
	end
	-- The flash: a ball of light swelling and fading.
	local ball =
		newPart(Vector3.one * pop.radius * 2, CFrame.new(center), pop.color:Lerp(WHITE, 0.5), Enum.Material.Neon)
	ball.Shape = Enum.PartType.Ball
	local size = pop.radius * 2
	tween(0.4, function(t)
		ball.Size = Vector3.one * (size + size * 2.2 * (1 - (1 - t) ^ 2))
		ball.Transparency = 0.15 + 0.85 * t
	end, function()
		ball:Destroy()
	end)
	ring(pop.base.Position + Vector3.new(0, 0.15, 0), pop.color, pop.radius * 2, pop.radius * 6 + 14, 0.7)
	sparkles(center, pop.color, 50, 24)
	tween(0.8, function(t)
		pop.light.Brightness = 8 * (1 - t)
		pop.light.Range = pop.lightRange * (1 + t)
	end)
	if pop.grand then
		emit(center, 90, function(emitter)
			local keys = {}
			for step, color in CONFETTI do
				table.insert(keys, ColorSequenceKeypoint.new((step - 1) / (#CONFETTI - 1), color))
			end
			emitter.Color = ColorSequence.new(keys)
			emitter.Size = NumberSequence.new(0.45)
			emitter.Speed = NumberRange.new(20, 34)
			emitter.SpreadAngle = Vector2.new(45, 45)
			emitter.Acceleration = Vector3.new(0, -26, 0)
			emitter.Drag = 1
			emitter.Lifetime = NumberRange.new(2, 3)
			emitter.Rotation = NumberRange.new(0, 360)
			emitter.RotSpeed = NumberRange.new(-300, 300)
		end)
		local pillar = newPart(
			Vector3.new(60, pop.radius * 2, pop.radius * 2),
			CFrame.new(pop.base.Position + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			pop.color,
			Enum.Material.Neon
		)
		pillar.Shape = Enum.PartType.Cylinder
		tween(1.4, function(t)
			local width = pop.radius * 2 * (1 - t * 0.6)
			pillar.Size = Vector3.new(60, width, width)
			pillar.Transparency = 0.35 + 0.65 * t
		end, function()
			pillar:Destroy()
		end)
	end
	-- The pet.
	local pet = PetRig.build(pop.kind, pop.variant, pop.kg)
	local root = pet and pet.PrimaryPart
	if pet == nil or root == nil then
		return
	end
	pop.pet = pet
	pop.petRoot = root
	pop.groundOffset = (pet:GetAttribute("GroundOffset") or root.Size.Y / 2) :: number
	pop.jump = math.max(3, root.Size.Y * 0.7)
	pop.canScale = true
	local design = PetModels.get(pop.kind)
	if design then
		local moves = PetAnimations.movesOf(design.skeleton)
		pet:SetAttribute(
			"Move",
			if table.find(moves, "Idle") then "Idle" else PetAnimations.defaultMove(design.skeleton, design.gait)
		)
	end
	pet:PivotTo(CFrame.new(pop.base.Position + Vector3.new(0, pop.groundOffset, 0)))
	pet.Parent = PenController.folder() or folder
	placePet(pop, 0)
end

local function land(pop: Pop)
	pop.landed = true
	placePet(pop, 1)
	ring(pop.base.Position + Vector3.new(0, 0.12, 0), DUST, 2, math.max(8, pop.petRoot.Size.X * 2.5), 0.45)
	label(pop)
	if pop.mine and pop.toast then
		pop.toast()
		pop.toast = nil
	end
end

-- The end: the nest fades, and the pet joins the pen or shrinks away into the player's pets.
local function finish(pop: Pop)
	pop.done = true
	-- A "hatched!" message still waiting (the pet never landed) shows now.
	if pop.toast then
		pop.toast()
		pop.toast = nil
	end
	for _, part in pop.nest do
		local from = part.Transparency
		tween(LEAVE_TIME, function(t)
			part.Transparency = from + (1 - from) * t
		end)
	end
	task.delay(LEAVE_TIME + 0.05, function()
		pop.copy:Destroy()
	end)
	pop.light.Parent:Destroy()
	if pop.label then
		pop.label:Destroy()
	end
	local pet = pop.pet
	if pop.index and pop.entry and PenController.adopt(pop.index, pop.entry, pet) then
		return
	end
	if pet then
		local at = pop.petRoot.CFrame.Position
		tween(0.35, function(t)
			scalePet(pop, 1 - t)
		end, function()
			pet:Destroy()
		end)
		sparkles(at, pop.color, 24, 10)
	end
end

local function step(pop: Pop, deltaTime: number)
	pop.time += deltaTime
	local t = pop.time
	for number, at in CRACK_AT do
		if t >= at and pop.cracked < number then
			pop.cracked = number
			crack(pop, number)
		end
	end
	if not pop.burst then
		if t < BURST_AT then
			pose(pop, t)
			return
		end
		burst(pop)
	end
	if pop.pet == nil then
		if t >= BURST_AT + RISE_TIME + 0.5 then
			finish(pop)
		end
		return
	end
	if not pop.landed then
		local u = math.clamp((t - BURST_AT) / RISE_TIME, 0, 1)
		if u < 1 then
			placePet(pop, u)
			return
		end
		land(pop)
	end
	if t >= BURST_AT + RISE_TIME + LABEL_TIME + LEAVE_TIME then
		finish(pop)
	end
end

-- One of the pens' eggs has hatched: play it, or just burst it.
local function begin(egg: Model)
	local hatchedAt = egg:GetAttribute("HatchedAt")
	if typeof(hatchedAt) ~= "number" or Workspace:GetServerTimeNow() - hatchedAt > LATE then
		return
	end
	local plot = egg.Parent and egg.Parent.Parent
	local index = plot and plot:GetAttribute("Index")
	local entry = egg:GetAttribute("HatchedPet")
	local bed = egg:FindFirstChild("Bed")
	local shellModel = egg:FindFirstChild("Egg")
	local camera = Workspace.CurrentCamera
	local far = camera == nil
		or bed == nil
		or (camera.CFrame.Position - (bed :: BasePart).CFrame.Position).Magnitude > SHOW_DISTANCE
	if not settingOn() or far or shellModel == nil or not bed:IsA("BasePart") then
		puff(egg)
		return
	end
	local root = (shellModel :: Model).PrimaryPart
	if root == nil then
		puff(egg)
		return
	end
	-- Hold the pet back from the pen until it has sprung out (the plot's pet list may already have it).
	if typeof(index) == "number" and typeof(entry) == "string" then
		PenController.hold(index, entry)
	end
	local copy = egg:Clone()
	copy.Name = "HatchingEgg"
	local board = copy:FindFirstChild("Board")
	if board then
		board:Destroy()
	end
	for _, thing in copy:GetDescendants() do
		if thing:IsA("ProximityPrompt") then
			thing:Destroy()
		end
	end
	copy.Parent = folder
	hide(egg)

	local copyBed = copy:FindFirstChild("Bed") :: BasePart
	local copyEgg = copy:FindFirstChild("Egg") :: Model
	local base = CFrame.new(copyBed.CFrame.Position + Vector3.new(0, copyBed.Size.Y / 2, 0))
	local parts, rest, sizes = {}, {}, {}
	local shell = Color3.fromRGB(250, 246, 232)
	for _, part in copyEgg:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			rest[part] = base:ToObjectSpace(part.CFrame)
			sizes[part] = part.Size
			if part.Name == "Block1" then
				shell = part.Color
			end
		end
	end
	local nest = {}
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(nest, part)
		end
	end
	local halfLength = math.max(root.Size.X, 0.5) / 2
	local radius = math.max(root.Size.Y, root.Size.Z, 0.5) / 2
	local rarity = (egg:GetAttribute("HatchedRarity") or egg:GetAttribute("Rarity") or "Common") :: string
	local kind, variant, kg = nil, "Normal", nil
	if typeof(entry) == "string" then
		local bits = string.split(entry, ":")
		kind = bits[1]
		variant = if bits[2] and bits[2] ~= "" then bits[2] else "Normal"
		kg = tonumber(bits[3])
	end
	local toward = camera.CFrame.Position - base.Position
	local flat = toward * Vector3.new(1, 0, 1)
	local facing = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
	local color = Panels.rarityColor(rarity)
	local center = base.Position + Vector3.new(0, halfLength, 0)
	local holder = newPart(Vector3.one, CFrame.new(center), WHITE)
	holder.Name = "HatchLight"
	holder.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 8 + radius * 3
	light.Brightness = 0
	light.Shadows = false
	light.Parent = holder
	table.insert(pops, {
		egg = egg,
		copy = copy,
		index = if typeof(index) == "number" then index else nil,
		entry = if typeof(entry) == "string" then entry else nil,
		mine = plot ~= nil and plot:GetAttribute("Owner") == Players.LocalPlayer.UserId,
		kind = kind,
		variant = variant,
		kg = kg or Weight.clean(egg:GetAttribute("Kg") or 1000),
		rarity = rarity,
		grand = (table.find(Rarities.Order, rarity) or 1) >= GRAND_FROM,
		color = color,
		shell = shell,
		base = base,
		center = center,
		floor = base.Position.Y,
		facing = facing,
		toward = math.atan2(facing.X, facing.Z),
		halfLength = halfLength,
		radius = radius,
		parts = parts,
		rest = rest,
		sizes = sizes,
		nest = nest,
		cracks = {},
		cracked = 0,
		light = light,
		lightRange = light.Range,
		time = 0,
		burst = false,
		landed = false,
		done = false,
	})
end

-- Starts an egg's hatch once the server has marked it hatched (only once).
local function check(egg: Instance)
	local uid = egg:GetAttribute("Uid")
	if typeof(uid) ~= "string" or started[uid] or typeof(egg:GetAttribute("HatchedAt")) ~= "number" then
		return
	end
	started[uid] = true
	local ok, problem = pcall(begin, egg :: Model)
	if not ok then
		warn("Hatch animation: " .. tostring(problem))
	end
end

local function update(deltaTime: number)
	-- Every pen's eggs: each is also watched for the moment it hatches, so the pet is held back from its pen before
	-- the pens are redrawn this frame (the plots stream in, so new ones are looked for every frame).
	local map = Workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if plots then
		for _, plot in plots:GetChildren() do
			local eggs = plot:FindFirstChild("Eggs")
			for _, egg in if eggs then eggs:GetChildren() else {} do
				local uid = egg:GetAttribute("Uid")
				if typeof(uid) == "string" and not hooked[uid] then
					hooked[uid] = true
					egg:GetAttributeChangedSignal("HatchedAt"):Connect(function()
						check(egg)
					end)
				end
				check(egg)
			end
		end
	end
	for position = #pops, 1, -1 do
		local pop = pops[position]
		local ok, problem = pcall(step, pop, deltaTime)
		if not ok then
			warn("Hatch animation stopped: " .. tostring(problem))
			if not pop.done then
				pcall(finish, pop)
			end
		end
		if pop.done then
			table.remove(pops, position)
		end
	end
	for position = #tweens, 1, -1 do
		local item = tweens[position]
		item.age += deltaTime
		local t = math.min(item.age / item.life, 1)
		local ok = pcall(item.step, t)
		if t >= 1 or not ok then
			table.remove(tweens, position)
			if item.finish then
				pcall(item.finish)
			end
		end
	end
	for position = #pieces, 1, -1 do
		local piece = pieces[position]
		piece.age += deltaTime
		local part = piece.part
		if piece.age >= piece.life or part.Parent == nil then
			part:Destroy()
			table.remove(pieces, position)
		else
			piece.velocity -= Vector3.new(0, GRAVITY * deltaTime, 0)
			local position3 = part.CFrame.Position + piece.velocity * deltaTime
			local low = piece.floor + part.Size.Y / 2
			if position3.Y < low then
				position3 = Vector3.new(position3.X, low, position3.Z)
				piece.velocity =
					Vector3.new(piece.velocity.X * 0.6, math.abs(piece.velocity.Y) * 0.3, piece.velocity.Z * 0.6)
				piece.spin *= 0.5
			end
			local spin = piece.spin * deltaTime
			part.CFrame = CFrame.new(position3) * part.CFrame.Rotation * CFrame.Angles(spin.X, spin.Y, spin.Z)
			local fade = math.clamp((piece.age - (piece.life - 0.35)) / 0.35, 0, 1)
			part.Transparency = piece.from + (1 - piece.from) * fade
		end
	end
end

-- How long until the player's own egg that has just hatched shows its pet (seconds), or 0 if none is hatching: the
-- "hatched!" message waits that long. Given `show`, it is shown then instead.
function HatchAnimationController.revealIn(show: (() -> ())?): number
	for _, pop in pops do
		if pop.mine and not pop.landed and pop.toast == nil and pop.kind ~= nil and pop.time < 1 then
			pop.toast = show
			return BURST_AT + RISE_TIME - pop.time
		end
	end
	return 0
end

function HatchAnimationController.Init()
	folder = Instance.new("Folder")
	folder.Name = "HatchPops"
	folder.Parent = Workspace
end

function HatchAnimationController.Start()
	RunService.RenderStepped:Connect(update)
end

return HatchAnimationController
