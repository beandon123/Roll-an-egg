-- Draws every egg on the runway and keeps riders standing on them (RiderAnimationController makes them run).
--
-- Eggs are not sent from the server as parts. The server only says "an egg appeared / was mounted / was left /
-- is gone", and each device works out where every egg is from the shared clock (Shared/EggMotion). That keeps
-- eggs perfectly smooth and costs almost no network traffic.
--
-- Riders are pinned to this device's copy of the egg, so nobody appears to slide off because of lag. An egg without
-- a rider follows its path round the obstacles (Shared/Obstacles), worked out here exactly as on the server.
--
-- Rolling eggs kick up a thick cloud behind them, themed for the zone they are rolling through and as big as the egg
-- (Shared/EggDust): earth and leaves in the Forest, white powder and snow in the Snow, silt and bubbles in the Ocean,
-- ash and embers in the Volcano, and so on.
--
-- An egg appears on the ground at the start of its zone (fading in with a puff of dust) and rolls down the runway,
-- following its bends (Shared/Runway: eggs are worked out in runway space and drawn in the world, turned to face
-- along the runway). The only time it leaves the ground is the one small bounce it makes before cracking, when its
-- rider runs out of stamina. An egg that runs into something slows down for a moment (Shared/EggMotion).
--
-- The last zone never ends (see Shared/Runway). Every egg in it is drawn at its copy nearest the local player, so
-- when the local player is carried back one loop, everything around them is carried back with them and nothing
-- seems to move. Dust is the one thing that cannot be moved once made, so near the end of a loop each egg also lays
-- its trail one loop back ("echo" dust), ready for when the player arrives there.
--
-- Server events (decided 1 Dec 2026; Config/Events): a Titan egg (50 million kg or more: Shared/EggSpec) is drawn huge,
-- labelled TITANIC, and comes down out of the sky where it lands, with a thud of dust and a ring across the ground; a
-- magma egg (one a meteor turned, Molten) is drawn black with glowing cracks (Shared/EggModels), and is rebuilt that
-- way the moment the server says a meteor turned it, with a burst of embers.
--
-- Also shows the shiny line across the top of the screen when a Secret or rarer egg spawns ("Secret spawned
-- in Volcano!"), with a sparkle sound so the whole server notices, and the red circle round the egg a jumping local
-- player is heading for (RideController decides which, with Shared/JumpAim).
--
-- Each egg's look comes from Shared/EggModels (a blocky model, different for every zone and rarity), built into parts
-- by Shared/EggRig. Every part is anchored, and this controller writes where every one of them goes, each at its own
-- place on the egg (see setPose). Nothing is welded: an egg is never moved by moving one part and trusting the rest to
-- follow, because parts moved before a weld takes hold are left behind and then swing round the egg as it rolls.
--
-- This device draws only the eggs its camera could see through the fog (decided 30 Nov 2026: with all 250-odd eggs
-- on the runway drawn on every device, the later zones lagged). An egg further off has no model here, only its
-- numbers: where it is is still worked out from the shared clock (for riding, jumping and riders held on it), and it
-- is built from its model once it comes within the fog, and put away again once it is well past it
-- (Config/Performance). Eggs drawn far from the camera are redrawn less often (see redrawInterval), since nobody can
-- see the difference.
--
-- Performance Mode (Client/PerformanceController) thins the eggs' clouds and lets eggs go without fading.
--
-- An egg about to disappear flickers for its last few seconds first (Shared/EggMotion.flickerOut): a riderless egg
-- nearing its fade line, and every riderless egg as the runway closes. Each device works out when from the shared
-- clock (where the egg is, and Shared/CycleClock), so nothing is sent.
--
-- A tutorial starter egg (Config/Tutorial) rolls slower (Shared/EggSpec.forStarter) and only its player can land on
-- it; everyone else passes through it. While it waits for its player to leap, it rocks gently from side to side, and
-- it sets off (or goes back to wait) when the server says so (Net.EggRestarted).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local CycleClock = Load.shared("CycleClock")
local EggDust = Load.shared("EggDust")
local Events = Load.shared("Config", "Events")
local EggRig = Load.shared("EggRig")
local Sounds = Load.shared("Config", "Sounds")
local EggMotion = Load.shared("EggMotion")
local EggSpec = Load.shared("EggSpec")
local JumpAim = Load.shared("JumpAim")
local Net = Load.shared("Net")
local NumberFormat = Load.shared("NumberFormat")
local Obstacles = Load.shared("Obstacles")
local Performance = Load.shared("Config", "Performance")
local Rarities = Load.shared("Config", "Rarities")
local Runway = Load.shared("Runway")
local Tuning = Load.shared("Config", "Tuning")
local Weight = Load.shared("Weight")
local Zones = Load.shared("Config", "Zones")

local UiState = require(script.Parent.Parent.Ui.UiState)
local PerformanceController = require(script.Parent.PerformanceController)

local localPlayer = Players.LocalPlayer

-- Riders face down the runway (+Z).
local FACE_FORWARD = CFrame.Angles(0, math.pi, 0)
-- How quickly another rider's egg catches up with their reported steering.
local LATERAL_SMOOTHING = 12

local CAN_AFFORD_COLOR = Color3.fromRGB(120, 255, 130)
local CANNOT_AFFORD_COLOR = Color3.fromRGB(255, 95, 95)
local TAKEN_COLOR = Color3.fromRGB(230, 230, 230)
local YOURS_COLOR = Color3.fromRGB(255, 225, 90)
-- An egg's weight on its label, and the weight of one heavy enough to trample obstacles.
local WEIGHT_COLOR = Color3.fromRGB(235, 235, 235)
local TRAMPLE_COLOR = Color3.fromRGB(255, 160, 60)
-- A Titan egg's and a magma egg's names on their labels.
local TITAN_COLOR = Color3.fromRGB(255, 214, 70)
local MAGMA_COLOR = Color3.fromRGB(255, 120, 40)
-- A Titan egg falls out of the sky from this high above where it lands (studs), and its label reads from this far.
local TITAN_DROP_HEIGHT = 220
local TITAN_LABEL_DISTANCE = 900
-- The ring a landing Titan egg sends across the ground: how far it spreads (times the egg's length) and for how long.
local TITAN_RING_REACH = 3
local TITAN_RING_TIME = 0.9
local TITAN_RING_COLOR = Color3.fromRGB(255, 226, 150)
-- The burst of embers as a meteor turns an egg to magma.
local MAGMA_BURST_COLOR = Color3.fromRGB(255, 110, 30)
-- A player leaping at a big egg can get on it from this far up its side (studs from the bottom), not only from level
-- with its middle.
local MOUNT_SIDE_HEIGHT = 3

-- Seconds a new egg takes to fade in where it appears (with a puff of its cloud: Shared/EggDust `puff`).
local APPEAR_TIME = 0.25
-- An egg that goes over the edge falls for this many seconds before it is gone, out from the edge at this speed and
-- pulled down this hard (studs a second, and a second squared).
local FALL_TIME = 1.6
local FALL_OUT_SPEED = 18
local FALL_GRAVITY = 140
-- An egg drawn this many studs from where it was drawn last frame has jumped to another copy of itself (it just
-- rolled into the endless last zone). Unless the local player jumped too, it fades in as if new.
local POP_DISTANCE = 50
-- Likewise an egg that comes into sight nearer than this share of the way to the edge of what is drawn: it did not
-- roll in out of the fog, so it jumped there.
local POP_IN_FRACTION = 0.75
-- Within this many studs of the end of a loop, eggs also lay their dust one loop back (see the header): about as far
-- as the fastest egg rolls while its dust lasts.
local ECHO_RANGE = 130
-- How long each line of the rare-egg alert stays up, in seconds.
local ANNOUNCE_TIME = 5
-- Rare eggs that spawn within this many seconds of the last sparkle share it, rather than piling sparkles on top of
-- one another (several can appear at once at sunrise); each still gets its own line.
local ALERT_GAP = 0.8
-- An egg's drawn position eases onto a new slow-down the server sends, rather than jumping (see SlowDown), at this
-- rate, and never by more than NUDGE_LIMIT studs.
local NUDGE_SETTLE = 6
local NUDGE_LIMIT = 8

-- Eggs drawn far from the camera are redrawn every few frames instead of every frame: within NEAR_DISTANCE studs
-- every frame, out to FAR_DISTANCE every MID_REDRAW_FRAMES frames, beyond that every FAR_REDRAW_FRAMES. An egg
-- someone is riding is always redrawn, because its rider is held on it. (No egg is drawn further off than
-- Config/Performance.EGG_DRAW_MAX.)
local NEAR_DISTANCE = 500
local FAR_DISTANCE = 850
local MID_REDRAW_FRAMES = 2
local FAR_REDRAW_FRAMES = 4
-- Only eggs this near the camera flicker before they disappear (each blink rewrites every block of the egg, and at
-- closure every riderless egg is going at once); further off they just fade.
local FLICKER_DISTANCE = NEAR_DISTANCE

-- Eggs with an even id lie the other way round (pointed end to the left), so the runway looks less uniform.
local FLIPPED = CFrame.Angles(0, math.pi, 0)
-- How quickly a riderless egg settles onto its path after its rider leaves (it starts from where it was drawn).
local OFFSET_SETTLE = 6

-- How long a bumped egg wobbles.
local WOBBLE_TIME = 0.6
-- A starter egg waiting for its player rocks from side to side this far (radians), this many times a second.
local WAIT_ROCK = 0.14
local WAIT_ROCK_RATE = 0.7

-- The red circle round the egg a jumping local player is heading for: how far it runs outside the egg's ends, and
-- how much closer it draws in once the magnet has hold of them. Until then it gently swells and shrinks, by
-- TARGET_PULSE of its size, TARGET_PULSE_RATE times a second.
local TARGET_COLOR = Color3.fromRGB(255, 40, 40)
local TARGET_OUTLINE_COLOR = Color3.fromRGB(70, 0, 0)
local TARGET_PAD = 2
local TARGET_LOCKED_PAD = 0.6
local TARGET_PULSE = 0.08
local TARGET_PULSE_RATE = 1.5
-- Pixels: the ring's thickness, thicker once the magnet has hold, and the dark edge round it that keeps it readable
-- on any ground.
local TARGET_THICKNESS = 4
local TARGET_LOCKED_THICKNESS = 6
local TARGET_OUTLINE = 3

export type ClientEgg = {
	id: number,
	zone: number,
	rarity: string,
	-- Which egg it is: a design name in Shared/EggModels, such as "MossStag".
	kind: string,
	spec: any,
	spawnTime: number,
	startZ: number,
	-- Where it fades out if nobody is riding it.
	fadeZ: number,
	-- Side to side: for a ridden egg, where it is drawn and where it is heading (another rider's egg eases toward
	-- the last position the server reported). Without a rider, the egg follows `path`, drawn `offset` studs off
	-- it while it settles after its rider leaves.
	lateral: number,
	targetLateral: number,
	path: any,
	offset: number,
	-- While it is ridden: where its rider last had it and which way it faced (Shared/EggMotion.driveAt; decided 4 Dec
	-- 2026, ridden eggs are turned by their riders). The local rider's device moves it every frame (RideController);
	-- another rider's egg is carried on from the last report, drawn `driveOffsetX` and `driveOffsetZ` studs off it
	-- while it eases onto each new one. `drawHeading` is the way it is drawn facing.
	drive: Drive?,
	driveOffsetX: number,
	driveOffsetZ: number,
	drawHeading: number,
	riderUserId: number?,
	-- Who claimed it, once someone has. Nobody else can get on it, and it disappears when they get off.
	ownerUserId: number?,
	-- Its mutation: "Molten" for a magma egg, else nil.
	variant: string?,
	-- A tutorial starter egg: the UserId of the only player who can get on it.
	starterFor: number?,
	-- Set while it bounces before cracking (its rider ran out of stamina).
	bounceTime: number?,
	cracking: boolean,
	-- Its slow-downs from running into things (Shared/EggMotion), and how far (studs) its drawn position is still
	-- easing onto the latest one.
	slow: any?,
	zNudge: number,
	-- Its model, while this device draws it (see showEgg). Everything from here to `dustZone` is nil while it is not.
	model: Model?,
	-- The invisible part at the middle of the egg, which its label and effects sit on.
	root: Part?,
	-- Every part of the egg (the root first, then its blocks), where each one sits measured from the root, and how
	-- see-through its design makes it. `cframes` is a scratch list, reused every frame, of where each part goes.
	parts: { BasePart }?,
	offsets: { CFrame }?,
	shown: { number }?,
	cframes: { CFrame }?,
	-- Whether the model is in the Workspace yet.
	placed: boolean,
	-- Whether it is blinked out right now, flickering before it disappears.
	flickerOut: boolean,
	-- How high its middle rides above the ground (EggRig.rollHeight).
	rollHeight: number,
	-- Which way round the egg lies.
	facing: CFrame,
	needLabel: TextLabel?,
	-- The cloud behind it: an invisible part that follows the egg along the ground (it does not roll), with an
	-- emitter for each layer of the zone's cloud (Shared/EggDust: the cloud, then its bits), how many of each burst
	-- out when it appears, and how far from the camera it still shows.
	dust: BasePart?,
	dustEmitters: { ParticleEmitter }?,
	dustOn: boolean,
	puffs: { number }?,
	dustRange: number,
	-- The same, one loop back (see the header).
	echo: BasePart?,
	echoEmitters: { ParticleEmitter }?,
	echoOn: boolean,
	-- The zone whose look the cloud has.
	dustZone: number?,
	wobbleAt: number?,
	-- Where it was last drawn, and on which frame.
	drawnX: number?,
	drawnZ: number?,
	drawnFrame: number,
}

-- A player in the air, as Shared/JumpAim describes one: where they are, how fast they are going, and how hard
-- gravity pulls them down.
export type Jumper = { x: number, y: number, z: number, vx: number, vy: number, vz: number, gravity: number }

-- Where a ridden egg was and which way it faced (as Shared/EggMotion's Drive).
export type Drive = { z: number, lateral: number, heading: number, time: number }

local EggController = {}

local eggs: { [number]: ClientEgg } = {}
-- One finished model per kind and size of egg, copied for every egg of that kind and size, and when each was last
-- used (see getTemplate).
local templates: { [string]: { model: Model, used: number } } = {}
local templateUses = 0
local eggFolder: Folder
local localMaxStamina = Tuning.BASE_MAX_STAMINA
-- The local player's position along the runway last frame (see getReferenceZ).
local lastReferenceZ: number? = nil
-- Frames drawn so far, for redrawing far-off eggs every few frames, and the frame on which the local player was last
-- carried back one loop (or respawned).
local frame = 0
local lastJumpFrame = 0
-- The red circle (built the first time it is needed), and its ring and dark edge.
local targetRing: BillboardGui? = nil
local targetStroke: UIStroke? = nil
local targetOutline: UIStroke? = nil
-- The tutorial hides every egg but a new player's own starter egg until they have caught it (HideOthers, from
-- TutorialController): whether it does now, and the egg still shown.
local othersHidden = false
local keptEggId: number? = nil

-- Whether an egg is hidden on this device by the tutorial: not drawn, not announced and not to land on. The egg the
-- local player is riding always shows.
local function hiddenHere(egg: ClientEgg): boolean
	return othersHidden and egg.id ~= keptEggId and egg.riderUserId ~= localPlayer.UserId
end

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function refreshLabel(egg: ClientEgg)
	local label = egg.needLabel
	if label == nil then
		-- Not drawn here: showEgg fills it in once it is.
		return
	end
	if egg.ownerUserId ~= nil then
		local mine = egg.ownerUserId == localPlayer.UserId
		label.Text = if mine then "Yours!" else "Claimed"
		label.TextColor3 = if mine then YOURS_COLOR else TAKEN_COLOR
	elseif egg.riderUserId ~= nil then
		label.Text = "Taken"
		label.TextColor3 = TAKEN_COLOR
	else
		label.Text = "Needs " .. NumberFormat.abbreviate(egg.spec.requirement)
		label.TextColor3 = if localMaxStamina >= egg.spec.requirement then CAN_AFFORD_COLOR else CANNOT_AFFORD_COLOR
	end
end

local function newEggPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function newLabel(parent: Instance, text: string, color: Color3, position: UDim2, size: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.Parent = parent
	return label
end

-- An egg's size comes from its weight and rarity (Shared/EggSpec), so a model is built for each kind and size and
-- copied for every egg of that kind and size (a lineup egg keeps its weight lap after lap, so its model is reused).
-- Kept to Config/Performance.EGG_TEMPLATE_LIMIT of them: when another is needed, the one used longest ago goes.
local templateCount = 0
local function getTemplate(spec, kind: string, variant: string?): Model
	local key = `{kind}:{spec.radius}:{variant or ""}`
	local entry = templates[key]
	if entry == nil then
		if templateCount >= Performance.EGG_TEMPLATE_LIMIT then
			local oldestKey, oldestUse = nil, math.huge
			for otherKey, other in templates do
				if other.used < oldestUse then
					oldestKey, oldestUse = otherKey, other.used
				end
			end
			if oldestKey then
				templates[oldestKey].model:Destroy()
				templates[oldestKey] = nil
				templateCount -= 1
			end
		end
		entry = { model = EggRig.build(kind, spec, variant), used = 0 }
		templates[key] = entry
		templateCount += 1
	end
	templateUses += 1
	entry.used = templateUses
	return entry.model
end

-- A copy of the egg's model, with the label that shows its rarity, weight and stamina requirement. A Titan egg's label
-- is much bigger, reads from much further off and says TITANIC; a magma egg's says MAGMA.
local function buildModel(spec, kind: string, rarity: string, id: number, variant: string?): (Model, Part, TextLabel)
	local rarityColor = rgb(Rarities.Info[rarity].color)

	local model = getTemplate(spec, kind, variant):Clone()
	model.Name = "Egg" .. id
	local root = model:FindFirstChild("Root") :: Part
	model.PrimaryPart = root

	local scale = if spec.titan then math.max(1, spec.radius / 6) else 1
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Label"
	billboard.Adornee = root
	billboard.Size = UDim2.fromScale(11 * scale, 4.8 * scale)
	billboard.StudsOffset = Vector3.new(0, spec.radius + 3.8 * scale, 0)
	billboard.MaxDistance = if spec.titan then TITAN_LABEL_DISTANCE else 260
	billboard.LightInfluence = 0
	billboard.Parent = root

	local name = rarity
	if variant == "Molten" then
		name = "Magma " .. name
		rarityColor = MAGMA_COLOR
	end
	if spec.titan then
		name = "TITANIC " .. name
		rarityColor = TITAN_COLOR
	end
	newLabel(billboard, name, rarityColor, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.4))
	local needLabel = newLabel(billboard, "", CAN_AFFORD_COLOR, UDim2.fromScale(0, 0.68), UDim2.fromScale(1, 0.32))
	-- Its weight; orange for an egg heavy enough to trample the obstacles.
	local weight = newLabel(
		billboard,
		Weight.format(spec.kg),
		if spec.tramples then TRAMPLE_COLOR else WEIGHT_COLOR,
		UDim2.fromScale(0.1, 0.42),
		UDim2.fromScale(0.8, 0.26)
	)
	weight.Name = "Weight"

	return model, root, needLabel
end

-- Every part of a freshly copied egg model (the root first, then its blocks), where each one sits measured from the
-- root, and how see-through its design makes it. Read before anything moves or fades the egg.
local function layoutOf(model: Model, root: Part): ({ BasePart }, { CFrame }, { number })
	local parts: { BasePart } = { root }
	local offsets = { CFrame.identity }
	local shown = { root.Transparency }
	local rootCFrame = root.CFrame
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= root then
			table.insert(parts, child)
			table.insert(offsets, rootCFrame:ToObjectSpace(child.CFrame))
			table.insert(shown, child.Transparency)
		end
	end
	return parts, offsets, shown
end

-- Puts the whole egg at `pose` (where its root goes): every part is written, each at its own place on the egg. Once
-- the egg is in the Workspace all its parts move in one call.
local function setPose(egg: ClientEgg, pose: CFrame)
	local parts, offsets, cframes = egg.parts, egg.offsets, egg.cframes
	if parts == nil or offsets == nil or cframes == nil then
		return
	end
	for index = 1, #parts do
		cframes[index] = pose * offsets[index]
	end
	if egg.placed then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for index, part in parts do
			part.CFrame = cframes[index]
		end
	end
end

local function numberSequence(points: { { number } }): NumberSequence
	local keypoints = {}
	for _, point in points do
		table.insert(keypoints, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keypoints)
end

local function colorSequence(colors: { { number } }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(rgb(colors[1]))
	end
	local keypoints = {}
	for index, color in colors do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), rgb(color)))
	end
	return ColorSequence.new(keypoints)
end

-- How much of an egg's cloud there is, and how far from the camera it shows: thinner and nearer in Performance Mode.
local function dustRate(): number
	return if PerformanceController.IsOn() then Performance.MODE.dustRate else 1
end
local function dustReach(): number
	return if PerformanceController.IsOn() then Performance.MODE.dustRange else 1
end

-- Gives each emitter its layer's look (Shared/EggDust.layers: the cloud, then its bits).
local function applyDustLook(emitters: { ParticleEmitter }, layers)
	local rate = dustRate()
	for index, emitter in emitters do
		local layer = layers[index]
		emitter.Texture = layer.texture
		emitter.Color = colorSequence(layer.colors)
		emitter.LightEmission = layer.glow
		emitter.LightInfluence = layer.lightInfluence
		emitter.Rate = layer.rate * rate
		emitter.Lifetime = NumberRange.new(layer.life[1], layer.life[2])
		emitter.Speed = NumberRange.new(layer.speed[1], layer.speed[2])
		emitter.SpreadAngle = Vector2.new(layer.spread, layer.spread)
		-- Across, up, and along the runway (eggs roll towards +Z, so negative is back the way they came).
		emitter.Acceleration = Vector3.new(layer.acceleration[1], layer.acceleration[2], layer.acceleration[3])
		emitter.Drag = layer.drag
		emitter.Size = numberSequence(layer.size)
		emitter.Transparency = numberSequence(layer.transparency)
		emitter.RotSpeed = NumberRange.new(-layer.spin, layer.spin)
		emitter.ZOffset = layer.zOffset
	end
end

-- The cloud an egg kicks up as it rolls, from a strip across its width on the ground behind it: soft puffs billowing
-- up and hanging behind it for a moment, so a rolling egg is easy to spot from far off, and bits flung out of them.
-- Given the look of the egg's own zone; updateDust changes it as the egg rolls into the next.
local function addDust(name: string, model: Model, spec): (BasePart, { ParticleEmitter })
	local dust = newEggPart(name, model)
	dust.Transparency = 1
	dust.Size = Vector3.new(spec.halfLength * 1.9, 0.2, math.max(1.2, spec.radius * 0.4))
	local emitters = {}
	for _, layerName in { "Dust", "Bits" } do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = layerName
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.Enabled = false
		emitter.Parent = dust
		table.insert(emitters, emitter)
	end
	applyDustLook(emitters, EggDust.layers(spec.zone, spec.radius))
	return dust, emitters
end

-- Where a ridden egg is, as on the server (Logic/RunwaySim): carried on from its drive the way it faces, no further
-- back than the start of the runway, on the runway, and carried back in the endless last zone.
local function drivePosition(egg: ClientEgg, drive: Drive, now: number): (number, number)
	local z, lateral = EggMotion.driveAt(drive, egg.spawnTime, egg.spec.rollSpeed, now, egg.slow)
	z = Runway.wrapZ(math.max(z, EggMotion.minDriveZ(egg.spec.radius)))
	return z, Runway.clampLateral(lateral, egg.spec.halfLength, z)
end

-- Where an egg is down the runway (carried back in the endless last zone: Runway.wrapZ), as on the server.
local function eggZ(egg: ClientEgg, now: number): number
	local drive = egg.drive
	if drive then
		local z = drivePosition(egg, drive, now)
		return z
	end
	return Runway.wrapZ(EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, now, egg.slow))
end

-- How far an egg has rolled in all, for how far round it has turned.
local function rolled(egg: ClientEgg, now: number): number
	return EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, now, egg.slow) - egg.startZ
end

-- Where an egg is drawn side to side: where its rider has it, or along its path round the obstacles.
local function currentLateral(egg: ClientEgg, now: number): number
	local drive = egg.drive
	if drive then
		local _, lateral = drivePosition(egg, drive, now)
		return lateral + egg.driveOffsetX
	end
	if egg.riderUserId ~= nil then
		return egg.lateral
	end
	return Obstacles.lateralAt(egg.path, eggZ(egg, now)) + egg.offset
end

-- Sends a riderless egg along a fresh path from `lateral` at `z`. It is drawn `drawn` studs across right now, and
-- settles onto the path from there, so it does not jump.
local function setPath(egg: ClientEgg, lateral: number, z: number, now: number, drawn: number)
	egg.lateral = lateral
	egg.path = Obstacles.planPath(lateral, z, egg.fadeZ, egg.spec.halfLength, egg.spec.radius, egg.spec.tramples)
	egg.offset = drawn - Obstacles.lateralAt(egg.path, eggZ(egg, now))
end

-- Where the local player is along the runway: on their egg while riding, else their character. Eggs in the endless
-- last zone are drawn at their copy nearest this.
local function getReferenceZ(now: number): number
	local ride = UiState.ride
	local mine = if ride then eggs[ride.eggId] else nil
	if mine then
		return eggZ(mine, now)
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position.Z
	end
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position.Z else 0
end

-- How far above the ground a Titan egg still is as it comes down out of the sky where it lands, over its first
-- Events.TITAN.landTime seconds, falling faster and faster (0 once it is down, and for every other egg).
local function landingLift(egg: ClientEgg, now: number): number
	if not egg.spec.titan or egg.riderUserId ~= nil then
		return 0
	end
	local t = (now - egg.spawnTime) / Events.TITAN.landTime
	if t >= 1 then
		return 0
	end
	return TITAN_DROP_HEIGHT * (1 - math.max(0, t) ^ 2)
end

-- Where to draw an egg in the world: x, the height of its centre, z, and how high it is off the ground (during its
-- bounce before cracking, and a Titan egg coming down where it lands). The egg the local player rides is drawn where
-- it really is, so it carries them back one loop when it gets there; every other egg is drawn at its copy nearest
-- them.
local function eggPosition(egg: ClientEgg, now: number, referenceZ: number): (number, number, number, number)
	local z = eggZ(egg, now) + egg.zNudge + egg.driveOffsetZ
	if egg.riderUserId ~= localPlayer.UserId then
		z = Runway.nearestImage(z, referenceZ)
	end
	local x = Runway.worldX(currentLateral(egg, now), z)
	local bounce = EggMotion.bounceOffset(egg.bounceTime, now, Tuning.CRACK_BOUNCE_TIME, Tuning.CRACK_BOUNCE_HEIGHT)
		+ landingLift(egg, now)
	return x, Runway.surfaceY(z) + egg.rollHeight + bounce, z, bounce
end

-- Shakes this device's camera for a moment: `strength` studs at first, dying away over `duration` seconds.
local shakeUntil, shakeStrength, shakeLength = 0, 0, 1
local function shakeCamera(strength: number, duration: number)
	local clock = os.clock()
	if clock + duration > shakeUntil or strength > shakeStrength then
		shakeUntil, shakeStrength, shakeLength = clock + duration, strength, duration
	end
end
EggController.ShakeCamera = shakeCamera

local function applyShake()
	local left = shakeUntil - os.clock()
	local camera = Workspace.CurrentCamera
	if left <= 0 or camera == nil then
		return
	end
	local amount = shakeStrength * left / shakeLength
	camera.CFrame *= CFrame.new(
		(math.random() * 2 - 1) * amount,
		(math.random() * 2 - 1) * amount,
		(math.random() * 2 - 1) * amount * 0.5
	)
end

-- A Titan egg hits the ground where it lands: a thud of dust, a ring across the ground, and the camera shakes for
-- anyone near.
local function titanImpact(egg: ClientEgg)
	local x, z = egg.drawnX, egg.drawnZ
	if eggs[egg.id] ~= egg or x == nil or z == nil or hiddenHere(egg) then
		return
	end
	if egg.dustEmitters and egg.puffs then
		local rate = dustRate()
		for index, emitter in egg.dustEmitters do
			emitter:Emit(math.ceil(egg.puffs[index] * rate * 4))
		end
	end
	local ring = newEggPart("TitanRing", eggFolder)
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = TITAN_RING_COLOR
	ring.Transparency = 0.2
	local start = egg.spec.halfLength * 2
	ring.Size = Vector3.new(0.4, start, start)
	ring.CFrame = CFrame.new(x, Runway.surfaceY(z) + 0.3, z) * CFrame.Angles(0, 0, math.pi / 2)
	local reach = start * TITAN_RING_REACH
	TweenService:Create(
		ring,
		TweenInfo.new(TITAN_RING_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.4, reach, reach), Transparency = 1 }
	):Play()
	task.delay(TITAN_RING_TIME + 0.1, function()
		ring:Destroy()
	end)
	local camera = if Workspace.CurrentCamera then Workspace.CurrentCamera.CFrame.Position else nil
	if camera then
		local distance = (camera - Vector3.new(x, camera.Y, z)).Magnitude
		local near = math.clamp(1 - distance / (reach * 2.5), 0, 1)
		if near > 0 then
			shakeCamera(2.5 * near, 0.7)
		end
	end
end

local function getCameraPosition(): Vector3?
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else nil
end

local function setEmitting(emitters: { ParticleEmitter }, on: boolean, current: boolean): boolean
	if on ~= current then
		for _, emitter in emitters do
			emitter.Enabled = on
		end
	end
	return on
end

-- Moves the dust strip to the ground just behind the egg, gives it the look of the zone underfoot, and turns it on
-- while the egg rolls along the ground near the camera. `echoing`: the local player is about to be carried back one
-- loop.
local function updateDust(egg: ClientEgg, x: number, z: number, cameraPosition: Vector3?, echoing: boolean)
	local dust, dustEmitters, echo, echoEmitters, puffs =
		egg.dust, egg.dustEmitters, egg.echo, egg.echoEmitters, egg.puffs
	if dust == nil or dustEmitters == nil or echo == nil or echoEmitters == nil or puffs == nil then
		return
	end
	local dustZ = z - egg.spec.radius * 0.6
	local dustX = x + Runway.centerX(dustZ) - Runway.centerX(z)
	local position = Vector3.new(dustX, Runway.surfaceY(dustZ) + 0.2, dustZ)
	dust.CFrame = CFrame.new(position) * CFrame.Angles(0, Runway.heading(dustZ), 0)

	local zone = Runway.zoneAt(z)
	if zone and zone ~= egg.dustZone then
		egg.dustZone = zone
		local layers = EggDust.layers(zone, egg.spec.radius)
		applyDustLook(dustEmitters, layers)
		applyDustLook(echoEmitters, layers)
		for index, layer in layers do
			puffs[index] = layer.puff
		end
	end

	local near = cameraPosition == nil or (cameraPosition - position).Magnitude <= egg.dustRange * dustReach()
	local on = near and not egg.cracking
	egg.dustOn = setEmitting(dustEmitters, on, egg.dustOn)

	local echoOn = on and echoing
	if echoOn then
		-- The last zone's bends repeat with it, so one loop back is the same x.
		local echoZ = dustZ - Runway.LOOP_LENGTH
		echo.CFrame = CFrame.new(dustX, Runway.surfaceY(echoZ) + 0.2, echoZ)
			* CFrame.Angles(0, Runway.heading(echoZ), 0)
	end
	egg.echoOn = setEmitting(echoEmitters, echoOn, egg.echoOn)
end

-- Fades an egg in with a puff of its cloud, as when it first appears. Each part fades to how see-through its design makes
-- it (not to whatever it is right now, which is partly faded if the egg was already fading in).
local function appear(egg: ClientEgg)
	local parts, shownOf = egg.parts, egg.shown
	if parts == nil or shownOf == nil then
		return
	end
	egg.flickerOut = false
	for index, part in parts do
		local shown = shownOf[index]
		if shown < 1 then
			part.Transparency = 1
			TweenService:Create(part, TweenInfo.new(APPEAR_TIME), { Transparency = shown }):Play()
		end
	end
	if egg.dustOn and egg.dustEmitters and egg.puffs then
		-- Only when the dust is on, which means near enough the camera to be seen.
		local rate = dustRate()
		for index, emitter in egg.dustEmitters do
			emitter:Emit(math.ceil(egg.puffs[index] * rate))
		end
	end
end

-- Seconds until an egg disappears if nobody gets on it: when it reaches its fade line, or when the runway closes if
-- that is sooner. Nil if it is not going: someone is riding it, it is claimed (it goes when its owner gets off), or it
-- is cracking (it splats instead).
local function secondsUntilGone(egg: ClientEgg, now: number): number?
	if egg.riderUserId ~= nil or egg.ownerUserId ~= nil or egg.cracking then
		return nil
	end
	-- Measured along the runway before the endless last zone carries it back (an egg fades before that).
	local left = (egg.fadeZ - (egg.startZ + rolled(egg, now))) / egg.spec.rollSpeed
	local cycle = CycleClock.getState(now)
	if cycle.phase ~= "Closed" then
		left = math.min(left, cycle.untilClose)
	end
	return left
end

-- Blinks an egg out or back as it flickers before disappearing (`near`: close enough to the camera to bother).
-- Blinking back in puts every block back to how see-through its design makes it.
local function updateFlicker(egg: ClientEgg, now: number, near: boolean)
	local parts, shownOf = egg.parts, egg.shown
	if parts == nil or shownOf == nil then
		return
	end
	local left = if near then secondsUntilGone(egg, now) else nil
	local out = left ~= nil and EggMotion.flickerOut(left)
	if out == egg.flickerOut then
		return
	end
	egg.flickerOut = out
	for index, part in parts do
		local shown = shownOf[index]
		if shown < 1 then
			part.Transparency = if out then 1 else shown
		end
	end
end

-- When the last sparkle started (os.clock()).
local lastAlertAt = -math.huge

-- A sparkle everyone in the server hears when a Secret or rarer egg spawns: a quick glittering run up, then a few
-- twinkles that fade away (Config/Sounds), as loud as the player's Effects volume allows.
local function playAlert()
	local clock = os.clock()
	if clock - lastAlertAt < ALERT_GAP then
		return
	end
	local alert = Sounds.SECRET_ALERT
	local volume = UiState.Fusion.peek(UiState.settings.EffectsVolume)
	if typeof(volume) ~= "number" or volume <= 0 then
		return
	end
	lastAlertAt = clock
	for _, note in alert.notes do
		task.delay(note.at, function()
			local sound = Instance.new("Sound")
			sound.Name = "SecretAlert"
			sound.SoundId = alert.id
			sound.Volume = alert.volume * (note.volume or 1) * volume
			sound.PlaybackSpeed = note.pitch
			sound.Parent = SoundService
			sound:Play()
			task.delay(alert.length, function()
				sound:Destroy()
			end)
		end)
	end
end

-- The rare-egg alert for a Secret or rarer egg: a shiny line across the top of the screen saying what spawned and
-- where ("Secret spawned in Volcano!"), beneath any others still up, for ANNOUNCE_TIME seconds, with the
-- sparkle.
local function announce(egg: ClientEgg)
	local info = Rarities.Info[egg.rarity]
	if not info.announce then
		return
	end
	UiState.showAnnouncement(`{egg.rarity} spawned in {Zones.List[egg.zone].name}!`, ANNOUNCE_TIME)
	playAlert()
end

-- How high a character's root part is above its feet when it stands: R15 characters say so (HipHeight is up to
-- the bottom of the root part); R6 characters stand on legs 2 studs long.
local function standHeight(character: Model, root: BasePart): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
		return humanoid.HipHeight + root.Size.Y / 2
	end
	local leg = character:FindFirstChild("Left Leg")
	return (if leg and leg:IsA("BasePart") then leg.Size.Y else 2) + root.Size.Y / 2
end

-- Holds a rider's character on top of an egg, standing on it, facing the way it rolls (`heading`: turned from
-- straight down the runway, which winds).
local function pinRider(userId: number, x: number, y: number, z: number, radius: number, heading: number)
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		root.CFrame = CFrame.new(x, y + radius + standHeight(character, root), z)
			* CFrame.Angles(0, Runway.heading(z) + heading, 0)
			* FACE_FORWARD
	end
end

-- Puts an egg at (x, y, z), where eggPosition says it belongs this frame, turned as far as it has rolled, with its
-- dust and rider.
local function draw(
	egg: ClientEgg,
	now: number,
	x: number,
	y: number,
	z: number,
	cameraPosition: Vector3?,
	echoing: boolean
)
	local wobble = CFrame.identity
	if egg.wobbleAt then
		local t = now - egg.wobbleAt
		if t < WOBBLE_TIME then
			wobble = CFrame.Angles(0, 0, math.sin(t * 32) * 0.22 * (1 - t / WOBBLE_TIME))
		else
			egg.wobbleAt = nil
		end
	elseif egg.starterFor ~= nil and now < egg.spawnTime then
		-- A starter egg waiting for its player to leap rocks gently.
		wobble = CFrame.Angles(0, 0, math.sin(now * WAIT_ROCK_RATE * 2 * math.pi) * WAIT_ROCK)
	end
	local angle = EggMotion.rollAngle(rolled(egg, now), egg.spec.radius)
	-- Turned to face along the runway (it winds) and the way its rider has turned it, then rolled about its own axis
	-- across that.
	local heading = CFrame.Angles(0, Runway.heading(z) + egg.drawHeading, 0)
	setPose(egg, CFrame.new(x, y, z) * heading * wobble * CFrame.Angles(angle, 0, 0) * egg.facing)
	egg.drawnX, egg.drawnZ = x, z
	updateDust(egg, x, z, cameraPosition, echoing)
	if egg.riderUserId ~= nil then
		pinRider(egg.riderUserId, x, y, z, egg.spec.radius, egg.drawHeading)
	end
end

-- How far from the camera eggs are drawn on this device, and how far a drawn one can get before it is put away:
-- just past where the fog hides everything (DayNightController sets the fog here, from where the camera is).
local function drawRanges(): (number, number)
	local fogEnd = Lighting.FogEnd
	return Performance.eggDrawDistance(fogEnd), Performance.eggHideDistance(fogEnd)
end

-- How far the camera is from the nearer end of an egg whose middle is at (x, y, z).
local function reachOf(egg: ClientEgg, cameraPosition: Vector3?, x: number, y: number, z: number): number
	if cameraPosition == nil then
		return 0
	end
	return (cameraPosition - Vector3.new(x, y, z)).Magnitude - egg.spec.halfLength
end

-- Builds an egg's model and puts it in its place, as it comes within sight. A brand-new egg fades in with a puff
-- of dust where it appears; one that was already rolling (it has just come out of the fog, or was rolling when this
-- player joined) just shows up.
local function showEgg(egg: ClientEgg, now: number, referenceZ: number, cameraPosition: Vector3?)
	local spec = egg.spec
	local model, root, needLabel = buildModel(spec, egg.kind, egg.rarity, egg.id, egg.variant)
	-- Before the dust strips join the model: they are placed on their own, not as parts of the egg.
	local parts, offsets, shown = layoutOf(model, root)
	local dust, dustEmitters = addDust("Dust", model, spec)
	local echo, echoEmitters = addDust("Echo", model, spec)
	local puffs = {}
	for index, layer in EggDust.layers(spec.zone, spec.radius) do
		puffs[index] = layer.puff
	end
	egg.model, egg.root, egg.needLabel = model, root, needLabel
	egg.parts, egg.offsets, egg.shown, egg.cframes = parts, offsets, shown, table.create(#parts)
	egg.dust, egg.dustEmitters, egg.dustOn, egg.puffs = dust, dustEmitters, false, puffs
	egg.echo, egg.echoEmitters, egg.echoOn = echo, echoEmitters, false
	-- addDust gave it the look of its own zone.
	egg.dustZone = spec.zone
	egg.placed, egg.flickerOut = false, false
	refreshLabel(egg)

	-- Every part is put in its place before the egg is shown, so it never appears anywhere but where it belongs.
	local x, y, z = eggPosition(egg, now, referenceZ)
	draw(egg, now, x, y, z, cameraPosition, false)
	model.Parent = eggFolder
	egg.placed = true
	egg.drawnFrame = frame
	if now - egg.spawnTime < 1 then
		appear(egg)
	end
end

-- Takes an egg's model away, as it goes out of sight far past the fog. Its numbers stay, so it can be drawn again.
local function hideEgg(egg: ClientEgg)
	if egg.model then
		egg.model:Destroy()
	end
	egg.model, egg.root, egg.needLabel = nil, nil, nil
	egg.parts, egg.offsets, egg.shown, egg.cframes = nil, nil, nil, nil
	egg.dust, egg.dustEmitters, egg.puffs, egg.echo, egg.echoEmitters = nil, nil, nil, nil, nil
	egg.dustOn, egg.echoOn, egg.placed, egg.flickerOut = false, false, false, false
	egg.dustZone = nil
end

local function addEgg(data): ClientEgg?
	if typeof(data) ~= "table" or eggs[data.id] ~= nil then
		return nil
	end
	-- Its weight sets its size and stamina (Shared/Weight).
	local spec = EggSpec.get(data.zone, data.rarity, data.kg)
	if spec == nil then
		return nil
	end
	-- A tutorial starter egg rolls slower.
	local starterFor = if typeof(data.starter) == "number" then data.starter else nil
	if starterFor then
		spec = EggSpec.forStarter(spec)
	end
	-- The egg must be one of that zone's eggs of that rarity; fall back to the first one if not.
	local kind = data.kind
	if typeof(kind) ~= "string" or not table.find(EggSpec.eggsOf(data.zone, data.rarity), kind) then
		kind = EggSpec.pickEgg(data.zone, data.rarity, 0)
	end
	if kind == nil then
		return nil
	end

	-- Eggs appear at the start of their zone unless an admin dropped one somewhere else (the server worked out its
	-- fade line the same way: Logic/RunwaySim).
	local startZ = if typeof(data.startZ) == "number" then data.startZ else spec.startZ
	local fadeZ = EggSpec.fadeZ(data.zone, startZ)
	local pathZ = if typeof(data.pathZ) == "number" then data.pathZ else startZ
	-- Someone riding it, when this player joined: where they had it and which way it faced.
	local drive = data.drive
	if
		typeof(drive) ~= "table"
		or typeof(drive.z) ~= "number"
		or typeof(drive.lateral) ~= "number"
		or typeof(drive.heading) ~= "number"
		or typeof(drive.time) ~= "number"
	then
		drive = nil
	end
	local egg: ClientEgg = {
		id = data.id,
		zone = data.zone,
		rarity = data.rarity,
		kind = kind,
		spec = spec,
		spawnTime = data.spawnTime,
		startZ = startZ,
		fadeZ = fadeZ,
		lateral = data.lateral,
		targetLateral = data.lateral,
		path = Obstacles.planPath(data.lateral, pathZ, fadeZ, spec.halfLength, spec.radius, spec.tramples),
		offset = 0,
		drive = if data.rider ~= nil then drive else nil,
		driveOffsetX = 0,
		driveOffsetZ = 0,
		drawHeading = if data.rider ~= nil and drive then drive.heading else 0,
		riderUserId = data.rider,
		ownerUserId = data.owner,
		variant = if typeof(data.variant) == "string" then data.variant else nil,
		starterFor = starterFor,
		bounceTime = data.bounceTime,
		cracking = data.bounceTime ~= nil,
		slow = if typeof(data.slow) == "table" then data.slow else nil,
		zNudge = 0,
		-- Its model and everything that goes with it come once it is drawn (showEgg).
		placed = false,
		flickerOut = false,
		rollHeight = EggRig.rollHeight(spec.radius),
		facing = if data.id % 2 == 0 then FLIPPED else CFrame.identity,
		dustOn = false,
		dustRange = EggDust.maxDistance(spec.radius),
		echoOn = false,
		wobbleAt = nil,
		drawnX = nil,
		drawnZ = nil,
		drawnFrame = frame,
	}
	eggs[egg.id] = egg

	-- Drawn at once if the camera could see it (or the local player is riding it); otherwise once it comes near (and not
	-- while the tutorial hides it).
	local now = Workspace:GetServerTimeNow()
	local referenceZ = getReferenceZ(now)
	local cameraPosition = getCameraPosition()
	local x, y, z = eggPosition(egg, now, referenceZ)
	local inSight = egg.riderUserId == localPlayer.UserId or reachOf(egg, cameraPosition, x, y, z) <= drawRanges()
	if inSight and not hiddenHere(egg) then
		showEgg(egg, now, referenceZ, cameraPosition)
	end
	-- A Titan egg coming down hits the ground with a thud.
	local untilDown = egg.spawnTime + Events.TITAN.landTime - now
	if spec.titan and untilDown > 0 then
		task.delay(untilDown, titanImpact, egg)
	end
	return egg
end

-- A meteor turned an egg nobody was riding into a magma egg: it is rebuilt black with glowing cracks, in a burst of
-- embers.
local function mutateEgg(eggId: number, variant: string)
	local egg = eggs[eggId]
	if egg == nil or typeof(variant) ~= "string" or egg.variant == variant then
		return
	end
	egg.variant = variant
	if egg.model == nil then
		-- Not drawn here: it is built the new way once it is.
		return
	end
	local now = Workspace:GetServerTimeNow()
	hideEgg(egg)
	showEgg(egg, now, getReferenceZ(now), getCameraPosition())
	local root = egg.root
	if root then
		local burst = Instance.new("ParticleEmitter")
		burst.Color = ColorSequence.new(MAGMA_BURST_COLOR, Color3.fromRGB(255, 200, 80))
		burst.LightEmission = 1
		burst.Size = NumberSequence.new(egg.spec.radius * 0.35, 0)
		burst.Lifetime = NumberRange.new(0.5, 1)
		burst.Speed = NumberRange.new(egg.spec.radius * 3, egg.spec.radius * 6)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Rate = 0
		burst.Parent = root
		burst:Emit(40)
		task.delay(1.2, function()
			burst:Destroy()
		end)
	end
end

-- A cartoon splat left on the runway where an egg cracked.
local function showSplat(egg: ClientEgg, x: number, z: number)
	local ground = Runway.surfaceY(z)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	local pieces = {
		{ diameter = egg.spec.radius * 3.4, color = Color3.fromRGB(250, 250, 245), height = 0.12 },
		{ diameter = egg.spec.radius * 1.5, color = Color3.fromRGB(255, 200, 40), height = 0.3 },
	}
	for _, piece in pieces do
		local part = newEggPart("Splat", eggFolder)
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(piece.height, piece.diameter, piece.diameter)
		part.Color = piece.color
		part.CFrame = CFrame.new(x, ground + piece.height / 2, z) * flat
		local tween = TweenService:Create(part, TweenInfo.new(0.6, Enum.EasingStyle.Linear), { Transparency = 1 })
		task.delay(2.2, function()
			tween:Play()
		end)
		task.delay(3, function()
			part:Destroy()
		end)
	end
end

local function removeEgg(eggId: number, reason: string?)
	local egg = eggs[eggId]
	if egg == nil then
		return
	end
	eggs[eggId] = nil
	local model, root = egg.model, egg.root
	if model == nil or root == nil then
		-- Never drawn here (it was out of sight): there is nothing to take away.
		return
	end
	local billboard = if egg.needLabel then egg.needLabel.Parent else nil
	if billboard and billboard:IsA("BillboardGui") then
		billboard.Enabled = false
	end

	if reason == "Cracked" then
		local z = egg.drawnZ or eggZ(egg, Workspace:GetServerTimeNow())
		local x = egg.drawnX or Runway.worldX(egg.lateral, z)
		showSplat(egg, x, z)
		model:Destroy()
		return
	end

	if reason == "Fell" then
		-- Over the edge at a gap in the banks with its rider (decided 25 Nov 2026): it tips out over the drop,
		-- tumbling, and falls away into the chasm.
		local side = if egg.lateral >= 0 then 1 else -1
		local start = model:GetPivot()
		local speed = egg.spec.rollSpeed
		local began = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.Heartbeat:Connect(function()
			local t = os.clock() - began
			if t >= FALL_TIME or model.Parent == nil then
				connection:Disconnect()
				model:Destroy()
				return
			end
			local offset = Vector3.new(side * FALL_OUT_SPEED * t, 10 * t - 0.5 * FALL_GRAVITY * t * t, speed * 0.5 * t)
			model:PivotTo(CFrame.new(start.Position + offset) * start.Rotation * CFrame.Angles(0, 0, -side * 4 * t))
		end)
		return
	end

	-- Everything else fades out quickly, if it is near enough the camera to be seen and Performance Mode is off.
	-- Otherwise it is simply gone: at nightfall every egg on the runway goes at once, and fading them all would start
	-- thousands of fades in the same moment.
	local cameraPosition = getCameraPosition()
	local near = cameraPosition == nil
		or (cameraPosition - root.CFrame.Position).Magnitude <= Performance.EGG_FADE_DISTANCE
	if not near or PerformanceController.IsOn() then
		model:Destroy()
		return
	end
	local tweenInfo = TweenInfo.new(0.25)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= root then
			TweenService:Create(descendant, tweenInfo, { Transparency = 1 }):Play()
		elseif descendant:IsA("ParticleEmitter") or descendant:IsA("Light") then
			descendant.Enabled = false
		end
	end
	task.delay(0.3, function()
		model:Destroy()
	end)
end

-- How many frames go by between redraws of an egg this many studs from the camera.
local function redrawInterval(distance: number): number
	if distance <= NEAR_DISTANCE then
		return 1
	elseif distance <= FAR_DISTANCE then
		return MID_REDRAW_FRAMES
	end
	return FAR_REDRAW_FRAMES
end

local function render(deltaTime: number)
	frame += 1
	local now = Workspace:GetServerTimeNow()
	local smoothing = math.min(1, deltaTime * LATERAL_SMOOTHING)
	local localUserId = localPlayer.UserId
	local settle = math.exp(-deltaTime * OFFSET_SETTLE)
	local nudgeSettle = math.exp(-deltaTime * NUDGE_SETTLE)
	local cameraPosition = getCameraPosition()

	local referenceZ = getReferenceZ(now)
	-- The local player was just carried back one loop (or respawned): everything moved with them. The camera only
	-- catches up once the eggs are drawn this frame, so until then what is in sight is measured from where it is
	-- about to be (otherwise every egg round the player would be put away and built again).
	if lastReferenceZ ~= nil and math.abs(referenceZ - lastReferenceZ) > POP_DISTANCE then
		lastJumpFrame = frame
		if cameraPosition then
			cameraPosition += Vector3.new(0, 0, referenceZ - lastReferenceZ)
		end
	end
	lastReferenceZ = referenceZ
	local echoing = referenceZ >= Runway.LOOP_END - ECHO_RANGE and referenceZ < Runway.LOOP_END
	local drawRange, hideRange = drawRanges()

	for eggId, egg in eggs do
		if egg.zNudge ~= 0 then
			egg.zNudge = if math.abs(egg.zNudge) < 0.01 then 0 else egg.zNudge * nudgeSettle
		end
		-- The local rider steers their own egg directly (see RideController); everyone else's eases toward
		-- the last position the server reported, and turns to face the way it does. A riderless egg settles onto its
		-- path.
		local riderId = egg.riderUserId
		local drive = egg.drive
		if riderId == nil then
			egg.offset *= settle
		elseif drive then
			if riderId == localUserId then
				egg.drawHeading = drive.heading
			else
				egg.driveOffsetX = if math.abs(egg.driveOffsetX) < 0.01 then 0 else egg.driveOffsetX * settle
				egg.driveOffsetZ = if math.abs(egg.driveOffsetZ) < 0.01 then 0 else egg.driveOffsetZ * settle
				egg.drawHeading += EggMotion.wrapAngle(drive.heading - egg.drawHeading) * smoothing
			end
			egg.lateral = currentLateral(egg, now)
		elseif riderId ~= localUserId then
			egg.lateral += (egg.targetLateral - egg.lateral) * smoothing
		end
		-- An egg not drawn here is looked at only every few frames (eggs take turns, by id), to see whether it has
		-- come within sight, unless someone is riding it (they are held on it).
		if egg.model == nil and riderId == nil and (frame + eggId) % Performance.HIDDEN_CHECK_FRAMES ~= 0 then
			continue
		end
		if riderId == nil and eggZ(egg, now) > egg.fadeZ + 30 then
			-- Safety net: the server removes eggs at the end of their lap, but never draw one far past it.
			removeEgg(eggId, nil)
			continue
		end

		local x, y, z = eggPosition(egg, now, referenceZ)
		local mine = riderId == localUserId
		if hiddenHere(egg) then
			-- Hidden by the tutorial: put away if it was drawn (its rider, also hidden, is still held on it).
			if egg.model then
				hideEgg(egg)
			end
			if riderId ~= nil then
				pinRider(riderId, x, y, z, egg.spec.radius, egg.drawHeading)
			end
			continue
		end
		if egg.model == nil then
			local reach = reachOf(egg, cameraPosition, x, y, z)
			if mine or reach <= drawRange then
				-- It has come within sight: drawn from now on, starting this frame.
				showEgg(egg, now, referenceZ, cameraPosition)
				-- One that turns up well inside the fog (it jumped to another copy of itself, nearer the camera) fades
				-- in there, unless it only came into view because the local player was just carried along too.
				local fresh = now - egg.spawnTime < 1
				if
					not fresh
					and reach < drawRange * POP_IN_FRACTION
					and frame - lastJumpFrame > Performance.HIDDEN_CHECK_FRAMES
				then
					appear(egg)
				end
				updateFlicker(egg, now, reach <= FLICKER_DISTANCE)
			elseif riderId ~= nil then
				-- Out of sight, but its rider is still held on it.
				pinRider(riderId, x, y, z, egg.spec.radius, egg.drawHeading)
			end
			continue
		elseif not mine and reachOf(egg, cameraPosition, x, y, z) > hideRange then
			-- Gone far out of sight: put away until it comes near again.
			hideEgg(egg)
			if riderId ~= nil then
				pinRider(riderId, x, y, z, egg.spec.radius, egg.drawHeading)
			end
			continue
		end

		local near = true
		if egg.riderUserId == nil and cameraPosition ~= nil then
			-- Far from the camera: redrawn only every few frames (eggs take turns, by id).
			local distance = (cameraPosition - Vector3.new(x, y, z)).Magnitude
			local interval = redrawInterval(distance)
			if interval > 1 and (frame + eggId) % interval ~= 0 then
				continue
			end
			near = distance <= FLICKER_DISTANCE
		end

		local drawnBefore, drawnFrame = egg.drawnZ, egg.drawnFrame
		draw(egg, now, x, y, z, cameraPosition, echoing)
		egg.drawnFrame = frame
		-- An egg that jumped to another copy of itself fades in there, unless it only moved because the local player
		-- did (since it was last drawn).
		if drawnBefore ~= nil and drawnFrame >= lastJumpFrame and math.abs(z - drawnBefore) > POP_DISTANCE then
			appear(egg)
		end
		updateFlicker(egg, now, near)
	end
end

----------------------------------------------------------------------------------------------------------------
-- For other controllers

function EggController.GetEgg(eggId: number): ClientEgg?
	return eggs[eggId]
end

-- Hands an egg to a rider: from now on it is drawn where they steer it, starting from wherever it is.
function EggController.SetRider(eggId: number, userId: number)
	local egg = eggs[eggId]
	if egg == nil then
		return
	end
	-- A little way in from a bank, as on the server (Runway.mountLateral), facing down the runway.
	local now = Workspace:GetServerTimeNow()
	local z = eggZ(egg, now)
	local lateral = Runway.mountLateral(currentLateral(egg, now), egg.spec.halfLength, z)
	egg.riderUserId = userId
	egg.lateral = lateral
	egg.targetLateral = lateral
	egg.offset = 0
	egg.drive = { z = z, lateral = lateral, heading = 0, time = now }
	egg.driveOffsetX, egg.driveOffsetZ, egg.drawHeading = 0, 0, 0
	refreshLabel(egg)
end

-- Where a ridden egg is now and which way it faces, from the server (Net.EggLateral): `lateral` across the runway, `z`
-- down it, and `heading`, at `time`. Someone else's egg eases onto it from where it is drawn; the local player's own
-- egg is moved on their device (RideController) and only takes `lateral` from a bounce off a bank (onEdge there).
function EggController.SetDrive(eggId: number, lateral: number, z: number?, heading: number?, time: number?)
	local egg = eggs[eggId]
	if egg == nil or egg.riderUserId == localPlayer.UserId or typeof(lateral) ~= "number" then
		return
	end
	egg.targetLateral = lateral
	if typeof(z) ~= "number" or typeof(heading) ~= "number" or typeof(time) ~= "number" then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local hadDrive = egg.drive ~= nil
	local beforeZ = eggZ(egg, now) + egg.driveOffsetZ
	local beforeX = currentLateral(egg, now)
	egg.drive = { z = z, lateral = lateral, heading = heading, time = time }
	if hadDrive then
		local afterZ, afterX = drivePosition(egg, egg.drive :: Drive, now)
		egg.driveOffsetZ = math.clamp(Runway.nearestImage(beforeZ, afterZ) - afterZ, -NUDGE_LIMIT, NUDGE_LIMIT)
		egg.driveOffsetX = math.clamp(beforeX - afterX, -NUDGE_LIMIT, NUDGE_LIMIT)
	else
		egg.drawHeading = heading
	end
end

-- Calls `visit(userId, egg)` for every egg someone is riding.
function EggController.VisitRiders(visit: (number, ClientEgg) -> ())
	for _, egg in eggs do
		if egg.riderUserId ~= nil then
			visit(egg.riderUserId, egg)
		end
	end
end

-- Gives an egg a quick wobble, as when it bumps into something.
function EggController.Wobble(eggId: number)
	local egg = eggs[eggId]
	if egg then
		egg.wobbleAt = Workspace:GetServerTimeNow()
	end
end

-- The egg's slow-downs are now `slow` (from the server; Shared/EggMotion). Its drawn position eases onto the new
-- numbers instead of jumping.
function EggController.SetSlow(eggId: number, slow: any)
	local egg = eggs[eggId]
	if egg == nil or typeof(slow) ~= "table" or typeof(slow.lost) ~= "number" then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local before = eggZ(egg, now)
	egg.slow = slow
	egg.zNudge = math.clamp(egg.zNudge + before - eggZ(egg, now), -NUDGE_LIMIT, NUDGE_LIMIT)
end

-- Slows an egg down here at once, for `duration` seconds from `now` (the rider's own device does this the moment
-- their egg hits something; the server's numbers follow, through SetSlow).
function EggController.SlowDown(eggId: number, now: number, duration: number)
	local egg = eggs[eggId]
	if egg and duration > 0 then
		egg.slow = EggMotion.addSlow(egg.slow, now, duration)
	end
end

-- Whether the local player could land on this egg: nobody is riding it, nobody has claimed it, it is not cracking,
-- it is not `ignoreEggId` (the one they just jumped off), and it is not a Titan egg still coming down.
local function landable(egg: ClientEgg, ignoreEggId: number?): boolean
	return egg.riderUserId == nil
		and egg.ownerUserId == nil
		and not egg.cracking
		and egg.id ~= ignoreEggId
		-- (Someone else's tutorial starter egg is only to look at, and one the tutorial hides is not there at all.)
		and (egg.starterFor == nil or egg.starterFor == localPlayer.UserId)
		and not hiddenHere(egg)
		and landingLift(egg, Workspace:GetServerTimeNow()) == 0
end

-- Whether a player at `position` is close enough to an egg to ask to get on it. Returns how far they are from its
-- middle across the ground (squared), or nil if out of reach.
local function mountDistance(egg: ClientEgg, position: Vector3, now: number): number?
	local x, y, z = eggPosition(egg, now, position.Z)
	local dx, dz = position.X - x, position.Z - z
	-- The egg's footprint is an oval: long side to side, short front to back.
	local nx = dx / (egg.spec.halfLength + Tuning.MOUNT_REACH)
	local nz = dz / (egg.spec.radius + Tuning.MOUNT_REACH)
	if nx * nx + nz * nz > 1 then
		return nil
	end
	-- The player must be at least level with the middle of the egg (with a big egg, at least MOUNT_SIDE_HEIGHT up its
	-- side, so they can reach it from a leap).
	local lowest = y - 1 - math.max(0, egg.spec.radius - MOUNT_SIDE_HEIGHT)
	if position.Y < lowest or position.Y > y + egg.spec.radius + 9 then
		return nil
	end
	return dx * dx + dz * dz
end

-- How high above an egg the local player's root part will be held once they ride it (see pinRider).
local function localStandHeight(): number
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		return standHeight(character, root)
	end
	return 3
end

-- An egg as Shared/JumpAim sees it: where it is drawn now (its copy nearest `referenceZ`), the height a rider stands
-- at on top of it, and (the runway winds) how it drifts sideways as it rolls on.
local function aimTarget(egg: ClientEgg, now: number, referenceZ: number)
	local x, y, z = eggPosition(egg, now, referenceZ)
	local lateral = Runway.lateralOf(x, z)
	local speed = egg.spec.rollSpeed
	return {
		id = egg.id,
		x = x,
		z = z,
		seatY = y + egg.spec.radius + localStandHeight(),
		speed = speed,
		halfLength = egg.spec.halfLength,
		radius = egg.spec.radius,
		vx = Runway.slope(z) * speed,
		xAt = function(t: number): number
			return Runway.worldX(lateral, z + speed * t)
		end,
		-- A Titan egg: the magnet takes hold from any height beside it (Shared/JumpAim).
		tall = egg.spec.titan,
	}
end

-- The egg nearest `position` across the ground (within `range` studs) that a player could land on, and where it is
-- as Shared/JumpAim sees it (its middle, the height a rider stands at on it, its speed), or nil. For a revive: the
-- player is put back in the air just above it.
function EggController.NearestLandable(position: Vector3, now: number, range: number): (number?, any)
	local bestId, bestTarget, bestDistance = nil, nil, range * range
	for _, egg in eggs do
		if landable(egg, nil) then
			local target = aimTarget(egg, now, position.Z)
			local dx, dz = target.x - position.X, target.z - position.Z
			local distance = dx * dx + dz * dz
			if distance < bestDistance then
				bestId, bestTarget, bestDistance = egg.id, target, distance
			end
		end
	end
	return bestId, bestTarget
end

-- The closest egg a leaping player at `position` could land on, if any. `ignoreEggId` skips one egg (the one the
-- player just jumped off). Eggs that are taken, claimed, or cracking are skipped.
function EggController.FindMountable(position: Vector3, now: number, ignoreEggId: number?): number?
	local bestId: number? = nil
	local bestDistance = math.huge
	for eggId, egg in eggs do
		if not landable(egg, ignoreEggId) then
			continue
		end
		local distance = mountDistance(egg, position, now)
		if distance and distance < bestDistance then
			bestId, bestDistance = eggId, distance
		end
	end
	return bestId
end

-- Whether a player at `position` is close enough to this particular egg to ask to get on it (as FindMountable).
function EggController.CanMountFrom(eggId: number, position: Vector3, now: number): boolean
	local egg = eggs[eggId]
	return egg ~= nil and mountDistance(egg, position, now) ~= nil
end

-- Whether the local player could still land on this egg (see FindMountable).
function EggController.IsLandable(eggId: number, ignoreEggId: number?): boolean
	local egg = eggs[eggId]
	return egg ~= nil and landable(egg, ignoreEggId)
end

-- The egg a player in the air is heading for, if any (Shared/JumpAim.pick): one they are already within the magnet's
-- reach of, or else the one they will come down on. `currentId` is the one picked last frame.
function EggController.FindTarget(jumper: Jumper, now: number, ignoreEggId: number?, currentId: number?): number?
	local targets = {}
	for _, egg in eggs do
		if landable(egg, ignoreEggId) then
			table.insert(targets, aimTarget(egg, now, jumper.z))
		end
	end
	return JumpAim.pick(
		jumper,
		targets,
		currentId,
		Tuning.JUMP_AIM_RANGE,
		Tuning.JUMP_AIM_SWITCH,
		Tuning.JUMP_AIM_LOOKAHEAD,
		{ range = Tuning.JUMP_MAGNET_RANGE, height = Tuning.JUMP_MAGNET_HEIGHT }
	)
end

-- Whether the jumper is close enough to the egg for the magnet to take hold (Shared/JumpAim.inMagnetRange).
function EggController.InMagnetRange(eggId: number, jumper: Jumper, now: number): boolean
	local egg = eggs[eggId]
	if egg == nil then
		return false
	end
	return JumpAim.inMagnetRange(
		jumper,
		aimTarget(egg, now, jumper.z),
		Tuning.JUMP_MAGNET_RANGE,
		Tuning.JUMP_MAGNET_HEIGHT
	)
end

-- The velocity that draws the jumper onto the egg's top (Shared/JumpAim.pull), or nil if the egg is gone.
function EggController.MagnetVelocity(eggId: number, jumper: Jumper, now: number): Vector3?
	local egg = eggs[eggId]
	if egg == nil then
		return nil
	end
	-- Up the side of a Titan egg faster: it is far taller than any other.
	local speed = if egg.spec.titan then Tuning.JUMP_MAGNET_TALL_SPEED else Tuning.JUMP_MAGNET_SPEED
	local x, y, z = JumpAim.pull(jumper, aimTarget(egg, now, jumper.z), Tuning.JUMP_MAGNET_PULL, speed)
	return Vector3.new(x, y, z)
end

-- The red circle: a ring with a dark edge, facing the camera and drawn over everything, so it shows from any angle.
local function buildTargetRing(): BillboardGui?
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "JumpTarget"
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	billboard.Enabled = false

	local function ring(name: string, color: Color3, thickness: number, zIndex: number): UIStroke
		local circle = Instance.new("Frame")
		circle.Name = name
		circle.BackgroundTransparency = 1
		circle.Size = UDim2.fromScale(1, 1)
		circle.ZIndex = zIndex
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = circle
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = color
		stroke.Thickness = thickness
		stroke.Parent = circle
		circle.Parent = billboard
		return stroke
	end
	targetOutline = ring("Outline", TARGET_OUTLINE_COLOR, TARGET_THICKNESS + TARGET_OUTLINE, 1)
	targetStroke = ring("Ring", TARGET_COLOR, TARGET_THICKNESS, 2)
	billboard.Parent = playerGui
	return billboard
end

-- Puts the red circle round the egg the local player is heading for, or hides it (`eggId` nil). `locked`: the magnet
-- has hold of them, so the circle draws in tight and stops pulsing.
function EggController.ShowTarget(eggId: number?, locked: boolean)
	local egg = if eggId then eggs[eggId] else nil
	if egg == nil or egg.root == nil then
		if targetRing then
			targetRing.Enabled = false
		end
		return
	end
	if targetRing == nil or targetRing.Parent == nil then
		targetRing = buildTargetRing()
	end
	local ring = targetRing
	if ring == nil then
		return
	end
	local pulse = if locked then 1 else 1 + TARGET_PULSE * math.sin(os.clock() * TARGET_PULSE_RATE * 2 * math.pi)
	local diameter = 2 * (egg.spec.halfLength + (if locked then TARGET_LOCKED_PAD else TARGET_PAD)) * pulse
	ring.Size = UDim2.fromScale(diameter, diameter)
	ring.Adornee = egg.root
	ring.Enabled = true
	local thickness = if locked then TARGET_LOCKED_THICKNESS else TARGET_THICKNESS
	if targetStroke then
		targetStroke.Thickness = thickness
	end
	if targetOutline then
		targetOutline.Thickness = thickness + TARGET_OUTLINE
	end
end

-- Tells the egg labels how much stamina the local player has, for the green/red "Needs" text.
function EggController.SetLocalMaxStamina(maxStamina: number)
	if maxStamina == localMaxStamina then
		return
	end
	localMaxStamina = maxStamina
	for _, egg in eggs do
		refreshLabel(egg)
	end
end

-- A tutorial starter egg sets off from where it waits (`spawnTime`: now), or goes back there to wait (`spawnTime` far
-- ahead), from `lateral` across the runway. Going back, it fades in there as if new.
local function restartEgg(eggId: number, spawnTime: number, lateral: number)
	local egg = eggs[eggId]
	if egg == nil or typeof(spawnTime) ~= "number" or typeof(lateral) ~= "number" then
		return
	end
	local now = Workspace:GetServerTimeNow()
	egg.spawnTime = spawnTime
	egg.slow = nil
	egg.zNudge = 0
	egg.bounceTime = nil
	egg.cracking = false
	if egg.riderUserId == nil then
		setPath(egg, lateral, egg.startZ, now, lateral)
		egg.targetLateral = lateral
	end
	if spawnTime > now then
		appear(egg)
	end
end

-- Whether this egg is a tutorial starter egg still waiting for its player to leap.
function EggController.IsWaiting(eggId: number): boolean
	local egg = eggs[eggId]
	return egg ~= nil and egg.starterFor ~= nil and Workspace:GetServerTimeNow() < egg.spawnTime
end

-- Where an egg is drawn this frame, in the world (x, the height of its middle, z), and its radius; nil if this device
-- does not know it.
function EggController.Where(eggId: number): (Vector3?, number?)
	local egg = eggs[eggId]
	if egg == nil then
		return nil, nil
	end
	local now = Workspace:GetServerTimeNow()
	local x, y, z = eggPosition(egg, now, getReferenceZ(now))
	return Vector3.new(x, y, z), egg.spec.radius
end

-- For the tutorial (decided 4 Dec 2026): until a new player has caught their starter egg, every other egg is hidden on
-- their device, so they see only `keepEggId` (their own; nil while they have none). `hide` false shows them all
-- again, as they come within sight.
function EggController.HideOthers(hide: boolean, keepEggId: number?)
	othersHidden = hide
	keptEggId = if hide then keepEggId else nil
end

-- The egg list sent by the server when this client asked for its snapshot.
function EggController.LoadSnapshot(list)
	if typeof(list) ~= "table" then
		return
	end
	for _, data in list do
		addEgg(data)
	end
end

function EggController.Init()
	eggFolder = Instance.new("Folder")
	eggFolder.Name = "Eggs"
	eggFolder.Parent = Workspace

	Net.EggSpawned.OnClientEvent:Connect(function(data, shouldAnnounce: boolean?)
		local egg = addEgg(data)
		if egg and shouldAnnounce and not hiddenHere(egg) then
			announce(egg)
		end
	end)
	Net.EggRemoved.OnClientEvent:Connect(removeEgg)

	Net.EggMounted.OnClientEvent:Connect(function(eggId: number, userId: number)
		local egg = eggs[eggId]
		if egg and egg.riderUserId ~= userId then
			EggController.SetRider(eggId, userId)
		end
	end)

	Net.EggLeft.OnClientEvent:Connect(
		function(eggId: number, time: number, lateral: number, cracking: boolean?, leftZ: number?)
			local egg = eggs[eggId]
			if egg == nil then
				return
			end
			local now = Workspace:GetServerTimeNow()
			-- Drawn from where it is now, settling onto the path the server set it on from where it was left.
			local drawn = currentLateral(egg, now)
			local drawnZ = eggZ(egg, now) + egg.driveOffsetZ
			if egg.drive and typeof(leftZ) == "number" then
				-- Wherever its rider had turned it, it rolls on down the runway from where it was left (as on the server).
				egg.startZ = EggMotion.startZFrom(leftZ, egg.spawnTime, egg.spec.rollSpeed, time, egg.slow)
			end
			egg.drive = nil
			egg.driveOffsetX, egg.driveOffsetZ, egg.drawHeading = 0, 0, 0
			egg.zNudge = math.clamp(egg.zNudge + drawnZ - eggZ(egg, now), -NUDGE_LIMIT, NUDGE_LIMIT)
			egg.riderUserId = nil
			setPath(egg, lateral, eggZ(egg, time), now, drawn)
			if cracking then
				egg.bounceTime = time
				egg.cracking = true
			end
			egg.targetLateral = lateral
			refreshLabel(egg)
		end
	)

	Net.EggClaimed.OnClientEvent:Connect(function(eggId: number, userId: number)
		local egg = eggs[eggId]
		if egg then
			egg.ownerUserId = userId
			refreshLabel(egg)
		end
	end)

	Net.EggSlowed.OnClientEvent:Connect(EggController.SetSlow)
	Net.EggMutated.OnClientEvent:Connect(mutateEgg)
	Net.EggRestarted.OnClientEvent:Connect(restartEgg)

	-- Performance Mode thins the clouds of the eggs already drawn too.
	PerformanceController.OnChanged(function()
		for _, egg in eggs do
			if egg.dustEmitters and egg.echoEmitters then
				local layers = EggDust.layers(egg.dustZone or egg.spec.zone, egg.spec.radius)
				applyDustLook(egg.dustEmitters, layers)
				applyDustLook(egg.echoEmitters, layers)
			end
		end
	end)

	Net.EggLateral.OnClientEvent:Connect(EggController.SetDrive)

	-- Just before the camera updates, so the camera follows a rider smoothly.
	RunService:BindToRenderStep("RollAnEgg_Eggs", Enum.RenderPriority.Camera.Value - 10, render)
	-- Just after it, the shake of a Titan egg landing or a meteor hitting nearby.
	RunService:BindToRenderStep("RollAnEgg_Shake", Enum.RenderPriority.Camera.Value + 1, applyShake)
end

return EggController
