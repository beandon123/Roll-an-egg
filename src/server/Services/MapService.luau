-- Builds the map: the hub (PlotService adds the players' plots) with the painted START ZONE where the runway begins,
-- its stations (the Trails and Sell stalls and the fuse machine, Map/Stations) and the terraced cliffs round it
-- (Map/Cliffs), then each zone's stretch of runway with its banks, backdrop and gate (Map/Scenery), copies of the
-- last zone past the end (the runway never ends; see Shared/Runway), and the
-- obstacles on the runway (laid out by Shared/Obstacles, built by Map/ObstacleModels). Gameplay does not depend on any of these parts
-- (it reads positions from Shared/Runway and Shared/Obstacles), so changing how the map looks never breaks the rules.
--
-- Also catches a character that has fallen well below the runway (off the edge into the chasm at a gap in the banks,
-- which has no railing: decided 25 Nov 2026, or out of the world) and sends it back to the hub, in case the player's
-- own device has not already (the client's RideController). Lava and tar only slow players down. An admin who is
-- flying (the admin panel) is never caught.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local AdminTools = require(Shared.Config.AdminTools)
local Index = require(Shared.Config.Index)
local Obstacles = require(Shared.Obstacles)
local Performance = require(Shared.Config.Performance)
local Plots = require(Shared.Plots)
local Runway = require(Shared.Runway)
local Tuning = require(Shared.Config.Tuning)
local ZoneMoods = require(Shared.ZoneMoods)
local Zones = require(Shared.Config.Zones)

local Build = require(script.Parent.Parent.Map.Build)
local Cliffs = require(script.Parent.Parent.Map.Cliffs)
local IndexScenes = require(script.Parent.Parent.Map.IndexScenes)
local Scenery = require(script.Parent.Parent.Map.Scenery)
local Stations = require(script.Parent.Parent.Map.Stations)

local SLAB_THICKNESS = 4
-- The hub's front, under the grass: stone, down to below the runway.
local HUB_STONE = { 184, 186, 180 } :: Build.Rgb
-- The pale stone kerb along the hub's front edge, between the START ZONE and the ramp.
local KERB_STONE = { 206, 202, 194 } :: Build.Rgb
local KERB_DEPTH = 2
-- The runway's ground tiles (Map/Scenery), which the ramp's checks line up with.
local RUNWAY_TILE = 20
-- The painted strip along the front of the hub where players line up.
local START_ZONE_DEPTH = 26
-- The invisible walls round the hub.
local WALL_HEIGHT = 80

local MapService = {}

local function newPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- One block of the raised hub, from `x0` to `x1` and `z0` to `z1`: studded grass on top at the hub's height, on stone
-- that goes down below the runway, so its front stands as a low cliff over the start of the runway.
local function hubBlock(map: Instance, name: string, x0: number, x1: number, z0: number, z1: number): Part
	local center = Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local grass = newPart(name, map)
	grass.Size = Vector3.new(x1 - x0, SLAB_THICKNESS, z1 - z0)
	grass.CFrame = CFrame.new(center.X, Runway.HUB_Y - SLAB_THICKNESS / 2, center.Z)
	grass.Color = Build.color(Build.GRASS)
	grass.Material = Enum.Material.Plastic
	grass.TopSurface = Enum.SurfaceType.Studs
	local bottom = Runway.BASE_Y - SLAB_THICKNESS
	local stoneHeight = Runway.HUB_Y - SLAB_THICKNESS - bottom
	Build.part(
		map,
		name .. "Stone",
		Vector3.new(x1 - x0, stoneHeight, z1 - z0),
		CFrame.new(center.X, bottom + stoneHeight / 2, center.Z),
		HUB_STONE,
		{ material = Enum.Material.SmoothPlastic }
	)
	return grass
end

-- The ramp at the very start of the runway (decided 4 Dec 2026, from the owner's references; Shared/Runway.RAMP_LENGTH):
-- from the hub's front edge, past the START ZONE, a short slope down to the runway, as wide as it, where the first
-- zone's eggs appear and roll down. Nobody walks on it: as anywhere on the runway, stepping onto it on foot launches a
-- leap (Controllers/RideController). It is the first zone's studded ground, checkered the same way, tilted; the
-- runway's own ground carries on beneath it, out of sight.
local function buildRamp(map: Instance)
	local length, rise = Runway.RAMP_LENGTH, Runway.HUB_RISE
	local halfWidth = Runway.START_WIDTH / 2
	local slope = math.atan2(rise, length)
	local along = math.sqrt(length * length + rise * rise)
	-- Its surface, from the hub's edge (z = 0, at the hub's height) down to the runway (z = RAMP_LENGTH).
	local up = Vector3.new(0, math.cos(slope), math.sin(slope))
	local middle = Vector3.new(0, (Runway.HUB_Y + Runway.BASE_Y) / 2, length / 2)
	local colors = Scenery.PALETTES[1].ground
	local thickness = 2
	local ramp = Build.part(
		map,
		"Ramp",
		Vector3.new(Runway.START_WIDTH, thickness, along + 0.4),
		CFrame.fromMatrix(middle - up * thickness / 2, Vector3.xAxis, up),
		colors[1],
		{ material = Enum.Material.Plastic, studs = true }
	)
	ramp.CastShadow = false
	-- Filled in underneath with the hub's stone, so no gap shows under it from the side: a wedge, tall at the hub's
	-- edge and thinning to nothing at the foot of the ramp (a WedgePart slopes down toward its front), just below the
	-- ramp's surface so the two never flicker.
	local fillCenter = Vector3.new(0, Runway.BASE_Y + rise / 2 - 0.5, length / 2)
	Build.part(
		map,
		"RampFill",
		Vector3.new(Runway.START_WIDTH - 0.2, rise, length),
		CFrame.lookAt(fillCenter, fillCenter + Vector3.zAxis),
		HUB_STONE,
		{ material = Enum.Material.SmoothPlastic, collide = false, class = "Wedge" }
	)
	-- The checks: the runway's first row of them, laid on the slope.
	local squares = Instance.new("Folder")
	squares.Name = "RampSquares"
	squares.Parent = map
	local columns = Runway.START_WIDTH // RUNWAY_TILE + 1
	for column = 0, columns - 1 do
		if column % 2 == 1 then
			local x = RUNWAY_TILE * (column - (columns - 1) / 2)
			local x0, x1 = math.max(x - RUNWAY_TILE / 2, -halfWidth), math.min(x + RUNWAY_TILE / 2, halfWidth)
			Build.part(
				squares,
				"Square",
				Vector3.new(x1 - x0, 0.1, along),
				CFrame.fromMatrix(middle + Vector3.new((x0 + x1) / 2, 0, 0) + up * 0.05, Vector3.xAxis, up),
				colors[2],
				{ material = Enum.Material.Plastic, studs = true, collide = false }
			)
		end
	end
	-- A pale stone kerb along the hub's edge at the top of it, as in the owner's reference.
	Build.part(
		map,
		"StartKerb",
		Vector3.new(Runway.START_WIDTH, 0.4, KERB_DEPTH),
		CFrame.new(0, Runway.HUB_Y + 0.2, -KERB_DEPTH / 2),
		KERB_STONE,
		{ material = Enum.Material.Slate, collide = false }
	)
end

-- The hub: a field of bright, studded grass checkered in two greens behind the start of the runway, like the owner's
-- references (decided 23 Nov 2026; it was a cobbled plaza with a brick path up the middle), with the spawn in the
-- middle. PlotService adds the players' plots across its back and down its sides; each plot's own grass carries on
-- the same checkerboard, so the squares under a plot are left out here. It stands Runway.HUB_RISE studs above the
-- runway, flat right to its front edge, where a short ramp leads down onto the runway (decided 4 Dec 2026).
local function buildHub(map: Instance)
	local halfWidth = Runway.HUB_WIDTH / 2
	hubBlock(map, "Hub", -halfWidth, halfWidth, -Runway.HUB_LENGTH, 0)
	buildRamp(map)

	local squares = Instance.new("Folder")
	squares.Name = "HubSquares"
	squares.Parent = map
	local lands = {}
	for index = 1, Plots.COUNT do
		local x, z, sizeX, sizeZ = Plots.rect(index)
		table.insert(lands, { x - sizeX / 2, x + sizeX / 2, z - sizeZ / 2, z + sizeZ / 2 })
	end
	Build.checker(squares, -halfWidth, halfWidth, -Runway.HUB_LENGTH, 0, Runway.HUB_Y, function(x0, x1, z0, z1)
		for _, land in lands do
			if x0 >= land[1] and x1 <= land[2] and z0 >= land[3] and z1 <= land[4] then
				return true
			end
		end
		return false
	end)

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "Spawn"
	spawnPad.Anchored = true
	spawnPad.Neutral = true
	spawnPad.Duration = 0
	spawnPad.Size = Vector3.new(14, 1, 14)
	spawnPad.CFrame = CFrame.new(0, Runway.HUB_Y + 0.5, -Runway.HUB_LENGTH / 2)
	spawnPad.TopSurface = Enum.SurfaceType.Smooth
	spawnPad.Material = Enum.Material.Slate
	spawnPad.Color = Color3.fromRGB(236, 222, 186)
	spawnPad.Parent = map
	-- A gold rim round it.
	local rim = newPart("SpawnRim", map)
	rim.Size = Vector3.new(15.6, 0.9, 15.6)
	rim.CFrame = CFrame.new(0, Runway.HUB_Y + 0.45, -Runway.HUB_LENGTH / 2)
	rim.Color = Color3.fromRGB(246, 196, 60)
	rim.CanCollide = false
	rim.CanQuery = false

	-- Invisible walls round the edge, open only where the runway leaves.
	local walls = Instance.new("Folder")
	walls.Name = "HubWalls"
	walls.Parent = map
	local half, length = Runway.HUB_WIDTH / 2, Runway.HUB_LENGTH
	local gap = Runway.START_WIDTH / 2
	local wallY = Runway.HUB_Y + WALL_HEIGHT / 2
	local pieces = {
		Left = { Vector3.new(2, WALL_HEIGHT, length), Vector3.new(-half - 1, wallY, -length / 2) },
		Right = { Vector3.new(2, WALL_HEIGHT, length), Vector3.new(half + 1, wallY, -length / 2) },
		Back = { Vector3.new(half * 2 + 4, WALL_HEIGHT, 2), Vector3.new(0, wallY, -length - 1) },
		FrontLeft = { Vector3.new(half - gap, WALL_HEIGHT, 2), Vector3.new(-(half + gap) / 2, wallY, 1) },
		FrontRight = { Vector3.new(half - gap, WALL_HEIGHT, 2), Vector3.new((half + gap) / 2, wallY, 1) },
	}
	for name, piece in pieces do
		local wall = newPart(name, walls)
		wall.Size = piece[1]
		wall.CFrame = CFrame.new(piece[2])
		wall.Transparency = 1
		wall.CastShadow = false
	end
end

-- Text painted flat on top of a part, readable by someone standing at the hub looking down the runway.
local function addFloorText(part: Part, text: string)
	local gui = Instance.new("SurfaceGui")
	-- The part is laid with its Front face pointing up and its top edge pointing down the runway; see buildStartZone.
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 12
	gui.LightInfluence = 0.3
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.62, 0.62)
	label.Font = Enum.Font.LuckiestGuy
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(40, 28, 20)
	stroke.Thickness = 6
	stroke.Parent = label
end

-- A painted strip along the front of the hub where the runway begins, like a race's starting line: past it, the ramp
-- down onto the runway (decided 4 Dec 2026, from the owner's reference).
local function buildStartZone(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "StartZone"
	folder.Parent = map

	-- Just behind the kerb along the hub's edge.
	local centerZ = -KERB_DEPTH - 2 - START_ZONE_DEPTH / 2
	-- Front face up, top edge pointing down the runway (+z): text on the Front face then reads the right way
	-- round for players walking from the hub to the runway.
	local function flat(name: string, size: Vector2, lift: number, color: Color3, x: number?): Part
		local part = newPart(name, folder)
		part.Size = Vector3.new(size.X, size.Y, 0.2)
		local center = Vector3.new(x or 0, Runway.HUB_Y + 0.2 + lift, centerZ)
		part.CFrame = CFrame.lookAt(center, center + Vector3.yAxis, Vector3.zAxis)
		part.Color = color
		part.CanCollide = false
		part.CanQuery = false
		return part
	end

	flat("Border", Vector2.new(Runway.START_WIDTH + 4, START_ZONE_DEPTH + 4), 0.05, Color3.fromRGB(255, 255, 255))
	local strip = flat("Strip", Vector2.new(Runway.START_WIDTH, START_ZONE_DEPTH), 0.12, Color3.fromRGB(238, 214, 160))
	addFloorText(strip, "START ZONE")

	-- Two yolk-yellow lane marks either side of the words.
	for _, side in { -1, 1 } do
		flat(
			if side < 0 then "MarkRight" else "MarkLeft",
			Vector2.new(14, 5),
			0.2,
			Color3.fromRGB(255, 196, 40),
			side * Runway.START_WIDTH * 0.4
		)
	end
end

-- The obstacles are solid to nobody (decided 26 Nov 2026): the rules spot who runs into one (Shared/Obstacles), and it
-- shakes and sinks away. Solid, a pet would climb onto it (its rider sits high, so it steps up onto most of them) or be
-- thrown into the air off it, and a leap could land on top of one.
local function buildObstacles(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Obstacles"
	folder.Parent = map
	for _, obstacle in Obstacles.all() do
		local model = Scenery.buildObstacle(folder, obstacle)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			end
		end
	end
end

-- A bright, milky fog: the hub and its cliffs crisp and clear, like the owner's newer references (decided 23 Nov
-- 2026; it started at 80 studs and was gone by 900, which greyed out the cliffs), and the runway far ahead still
-- fading into pale white-blue, from FOG_START studs away and lost in it by FOG_END. It is Lighting's own fog, which
-- is set in studs (an Atmosphere's strength can only be judged by eye, and hides this fog, so there is none). The
-- time of day, and the fog's colour with it, are set by each client from the cycle (see the client's
-- DayNightController).
local FOG_START = ZoneMoods.FOG_START
local FOG_END = ZoneMoods.FOG_END

-- Bloom, so Neon glows the way it does round the showpiece pets of other games: their eyes, runes, cracks and auras
-- throw a soft halo of light. Only light brighter than the threshold blooms, which Neon is and sunlit ground is not.
-- To try the game without it, delete Lighting.Bloom in Studio (or remove it here).
local BLOOM = { intensity = 1, size = 28, threshold = 1.4 }

-- The bright, saturated look of the owner's references (decided 23 Nov 2026): some light from the sky fills in the
-- shade, and colours are a little richer and crisper than Roblox's own.
local SKY_FILL = 0.6
local COLOR_GRADE = { saturation = 0.12, contrast = 0.05, brightness = 0.02 }

local function setUpSky()
	Lighting.ClockTime = 14
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect") then
			child:Destroy()
		end
	end
	Lighting.FogStart = FOG_START
	Lighting.FogEnd = FOG_END
	Lighting.FogColor = Color3.fromRGB(220, 233, 245)
	Lighting.EnvironmentDiffuseScale = SKY_FILL

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Bloom"
	bloom.Intensity = BLOOM.intensity
	bloom.Size = BLOOM.size
	bloom.Threshold = BLOOM.threshold
	bloom.Parent = Lighting

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ColorGrade"
	grade.Saturation = COLOR_GRADE.saturation
	grade.Contrast = COLOR_GRADE.contrast
	grade.Brightness = COLOR_GRADE.brightness
	grade.Parent = Lighting
end

-- Only parts big enough for their shadow to be noticed cast one (Config/Performance.castsShadow; decided 30 Nov
-- 2026: nine parts in ten cast a shadow, studs and floor tiles included, and every device drew them all whenever the
-- sun moved).
local function trimShadows(map: Instance)
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and part.CastShadow then
			local size = part.Size
			if not Performance.castsShadow(size.X, size.Y, size.Z) then
				part.CastShadow = false
			end
		end
	end
end

-- Sends characters that have fallen out of the world back to the hub.
local function watchForFalls()
	while true do
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local flying = player:GetAttribute(AdminTools.FLYING) == true
			if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 and not flying then
				local position = root.Position
				if position.Y < Runway.surfaceY(position.Z) - Tuning.FALL_KILL_DEPTH then
					humanoid.Health = 0
				end
			end
		end
		task.wait(0.25)
	end
end

function MapService.Init()
	local map = Instance.new("Folder")
	map.Name = "Map"

	buildHub(map)
	buildStartZone(map)
	Stations.build(map)
	Cliffs.build(map)
	local lastZone
	for zoneId = 1, #Zones.List do
		lastZone = Scenery.buildZone(map, zoneId)
	end
	-- No end cliff: the runway never ends, so the last zone goes on past it (see Shared/Runway).
	Scenery.buildRepeats(map, lastZone)
	buildObstacles(map)
	trimShadows(map)

	map.Parent = Workspace
	-- Little scenes of each zone for the Index's cards (Map/IndexScenes), only while they show 3D views: they show
	-- painted pictures (decided 1 Dec 2026), and the views are shelved.
	if Index.PICTURES == "Views" then
		IndexScenes.buildAll()
	end

	Players.RespawnTime = Tuning.RESPAWN_TIME
	setUpSky()
end

function MapService.Start()
	-- Once every service has built its part of the map (the plots, the leaderboards), only the big parts of those
	-- cast shadows too, and so do the parts added later (a pen rebuilt for its next level), once they are finished.
	local map = Workspace:FindFirstChild("Map")
	if map then
		trimShadows(map)
		map.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("BasePart") then
				task.defer(function()
					local size = descendant.Size
					if descendant.CastShadow and not Performance.castsShadow(size.X, size.Y, size.Z) then
						descendant.CastShadow = false
					end
				end)
			end
		end)
	end
	watchForFalls()
end

return MapService
