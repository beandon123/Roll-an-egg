-- What makes each zone of the runway its own, beyond its ground and banks (Map/Scenery), after the owner's
-- references (decided 23 Nov 2026). Everything here is only for looking at: nothing collides, and nothing changes how
-- eggs or riders move (the ground markings are decoration only, decided the same day).
--     Patches     flat patches on the ground: frozen ponds (Snow), grass (Jungle), clover, sand drifts, dirt
--     Cracks      glowing lava cracks branching across the Volcano's ground
--     Vines       thick, leafy vines strung high across the Jungle from bank to bank, with strands hanging off
--     Water       the Ocean is under the sea: a wall of water across each end of it (riders pass straight through),
--                 the surface overhead and water down the sides, with light rippling over the walls and the surface
--                 (the client's WaterController keeps it moving, and shows each device only the side it is looking at),
--                 light rippling across the seabed, bubbles rising, and a string of flags across the way in
--     Footprints  great footprints tramping across the Prehistoric zone's ground (the giant dinosaurs that stood
--                 behind its banks were removed, 24 Nov 2026)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Runway = require(Shared.Runway)
local ZoneMoods = require(Shared.ZoneMoods)

local Along = require(script.Parent.Along)
local Build = require(script.Parent.Build)

local block, wedge = Build.block, Build.wedge
local vary, between = Build.vary, Build.between

type Rgb = Build.Rgb
type Random = Build.Random

local M = Enum.Material

-- One step of a bank: `inner` to `inner + width` studs out from the runway's edge, its top `top` studs above the
-- runway.
export type Tier = { inner: number, width: number, top: number }
-- A stretch of bank with one shape (Map/Scenery): its steps, from the runway out, and whether lava runs along it.
export type Section = { from: number, to: number, tiers: { Tier }, river: boolean }
-- A ledge where a prop can stand: `from` to `to` studs out from the runway's edge, at height `y` (world), at `z`,
-- on step `step` (1 is nearest the runway).
export type Top = { from: number, to: number, y: number, z: number, step: number }

local LOOSE = { collide = false }

local ZoneDressing = {}

-- Makes a part purely for show: nothing bumps into it, rays pass through it, and it casts no shadow.
local function ghost(part: BasePart): BasePart
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- A rope or vine through a list of points, one straight piece between each two.
local function strand(
	folder: Instance,
	points: { Vector3 },
	thickness: number,
	color: Rgb,
	random: Random,
	name: string
)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = (b - a).Magnitude
		local piece = block(
			folder,
			Vector3.new(thickness, thickness, length + thickness * 0.6),
			CFrame.lookAt((a + b) / 2, b),
			vary(random, color, 0.04),
			LOOSE
		)
		piece.Name = name
		ghost(piece)
	end
end

-- The points of a rope hung between `a` and `b`, sagging `sag` studs in the middle, in `count` pieces.
local function sagging(a: Vector3, b: Vector3, sag: number, count: number, lowest: number): { Vector3 }
	local points = {}
	for index = 0, count do
		local t = index / count
		local point = a:Lerp(b, t) - Vector3.new(0, 4 * sag * t * (1 - t), 0)
		table.insert(points, Vector3.new(point.X, math.max(point.Y, lowest), point.Z))
	end
	return points
end

----------------------------------------------------------------------------------------------------------------
-- Patches

-- Flat patches lying on the ground, each a few overlapping pieces, lined up with the runway like its squares.
local function patches(folder: Instance, zoneId: number, spec, random: Random)
	local startZ = Runway.zoneStartZ(zoneId)
	local length = Runway.zoneLength(zoneId)
	local width = Runway.zoneWidth(zoneId)
	local low, high = spec.size[1], spec.size[2]
	for _ = 1, math.round(width * length / spec.per) do
		local z = startZ + 30 + random() * (length - 60)
		local frame = Along.centerFrame(z) * CFrame.new((random() - 0.5) * (width - high - 4), 0, 0)
		for piece = 1, 2 + math.floor(random() * 2.99) do
			local sizeX = math.round(between(random, low, high))
			local sizeZ = math.round(between(random, low, high))
			local offset = if piece == 1
				then Vector3.zero
				else Vector3.new(math.round((random() - 0.5) * high), 0, math.round((random() - 0.5) * high))
			ghost(
				block(
					folder,
					Vector3.new(sizeX, 0.1, sizeZ),
					frame * CFrame.new(offset.X, 0.15 + piece * 0.004, offset.Z),
					vary(random, spec.color, 0.015),
					{
						material = spec.material or M.Plastic,
						studs = spec.studs,
						transparency = spec.transparency,
						reflectance = spec.reflectance,
						collide = false,
					}
				)
			).Name =
				spec.name
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- The Volcano's cracks

local CRACK_CORE = { 255, 184, 48 }
local CRACK_EDGE = { 255, 124, 30 }

-- Glowing cracks branching across the ground, like the owner's Volcano reference: a crooked trunk of glowing strips,
-- narrowing as it goes, with branches splitting off it.
local function lavaCracks(folder: Instance, zoneId: number, random: Random)
	local startZ = Runway.zoneStartZ(zoneId)
	local length = Runway.zoneLength(zoneId)
	local width = Runway.zoneWidth(zoneId)

	local function crack(position: Vector3, angle: number, count: number, thickness: number, depth: number)
		for index = 1, count do
			angle += (random() - 0.5) * 0.9
			local long = between(random, 4, 9)
			local direction = Vector3.new(-math.sin(angle), 0, -math.cos(angle))
			local middle = position + direction * long / 2
			ghost(
				block(
					folder,
					Vector3.new(thickness, 0.12, long + thickness * 0.5),
					CFrame.new(middle) * CFrame.Angles(0, angle, 0),
					if depth == 0 then CRACK_CORE else CRACK_EDGE,
					{ material = M.Neon, collide = false }
				)
			).Name =
				"Crack"
			position += direction * long
			thickness = math.max(0.6, thickness * 0.82)
			if depth < 2 and index < count and random() < 0.4 then
				local turn = (if random() < 0.5 then -1 else 1) * between(random, 0.6, 1.2)
				crack(position, angle + turn, math.max(1, count - index - 1), thickness * 0.8, depth + 1)
			end
		end
	end

	for _ = 1, math.round(width * length / 5000) do
		local z = startZ + 20 + random() * (length - 40)
		local start = Along.centerFrame(z) * CFrame.new((random() - 0.5) * (width - 30), 0.14, 0)
		local angle = random() * math.pi * 2
		local count = 3 + math.floor(random() * 3.99)
		local thickness = between(random, 2.4, 3.6)
		-- Out both ways from where it starts.
		crack(start.Position, angle, count, thickness, 0)
		crack(start.Position, angle + math.pi, math.max(2, count - 1), thickness * 0.9, 0)
	end
end

----------------------------------------------------------------------------------------------------------------
-- The Jungle's vines

local VINE = { 120, 84, 48 }
local VINE_LEAVES = { { 70, 158, 52 }, { 92, 178, 60 }, { 58, 136, 46 } }
-- Never lower than this above the runway: high overhead, like the reference (decided 24 Nov 2026: they hung "far
-- too low" at 24 studs). The strands hanging off them stop well above the riders too.
local VINE_CLEARANCE = 46
local STRAND_CLEARANCE = 34

-- Where a vine can be tied on one side of the runway at `z`: the front edge of the bank's front step, or of the step
-- behind it where the front one is too low; nil over a gap.
local function vineAnchor(zoneId: number, sections: { Section }, side: number, z: number): Vector3?
	for _, section in sections do
		if z >= section.from and z < section.to then
			local tier = section.tiers[1]
			if tier.top < VINE_CLEARANCE + 8 then
				tier = section.tiers[2]
			end
			return (Along.edgeFrame(zoneId, z, side) * CFrame.new(side * (tier.inner + 1.5), tier.top - 4, 0)).Position
		end
	end
	return nil
end

-- A clump of leaves round a point on a vine: a few chunky green blocks.
local function leafClump(folder: Instance, at: Vector3, size: number, random: Random)
	for _ = 1, 2 + math.floor(random() * 1.99) do
		local leaf = size * between(random, 0.7, 1.1)
		ghost(
			block(
				folder,
				Vector3.new(leaf, leaf * 0.75, leaf),
				CFrame.new(
					at + Vector3.new((random() - 0.5) * size, (random() - 0.7) * size * 0.6, (random() - 0.5) * size)
				) * CFrame.Angles(0, random() * 3, (random() - 0.5) * 0.5),
				Build.pick(random, VINE_LEAVES),
				{ material = M.Plastic, studs = true, collide = false }
			)
		).Name =
			"Leaf"
	end
end

-- Thick vines strung high across the runway from bank to bank, like the owner's Jungle reference (rebuilt 24 Nov
-- 2026: thin ones looked like wires): some straight across, some slanting, each sagging gently, thick with leaves,
-- with leafy strands hanging down.
local function vines(folder: Instance, zoneId: number, sections: { [number]: { Section } }, random: Random)
	local startZ = Runway.zoneStartZ(zoneId)
	local endZ = startZ + Runway.zoneLength(zoneId)
	local lowest = Runway.BASE_Y + VINE_CLEARANCE
	local z = startZ + between(random, 60, 100)
	while z < endZ - 60 do
		local a = vineAnchor(zoneId, sections[-1], -1, z + (random() - 0.5) * 60)
		local b = vineAnchor(zoneId, sections[1], 1, z + (random() - 0.5) * 60)
		if a and b and math.min(a.Y, b.Y) > lowest then
			local points = sagging(a, b, between(random, 6, 16), 16, lowest)
			strand(folder, points, between(random, 3.2, 4.2), VINE, random, "Vine")
			-- Leaves all along it.
			for index = 2, #points - 1 do
				if random() < 0.8 then
					leafClump(folder, points[index], between(random, 3.4, 5), random)
				end
			end
			-- Leafy strands hanging down from it.
			for _ = 1, 2 + math.floor(random() * 2.99) do
				local from = points[math.clamp(math.floor(random() * #points) + 1, 3, #points - 2)]
				local drop = math.min(between(random, 6, 16), from.Y - (Runway.BASE_Y + STRAND_CLEARANCE))
				if drop > 3 then
					local tip = from - Vector3.new(0, drop, 0)
					strand(folder, { from, tip }, 1.6, VINE, random, "Strand")
					leafClump(folder, tip, between(random, 2.2, 3.2), random)
				end
			end
		end
		z += between(random, 70, 140)
	end
end

----------------------------------------------------------------------------------------------------------------
-- The Ocean's water

-- Where the water is (its surface, its walls of water at the zone's ends and how far it reaches past the runway's
-- edges) is set in Shared/ZoneMoods, so each device can tell when its camera is under it. Its walls reach this far
-- below the runway, past the floors of the chasms beyond the gaps (Map/Scenery).
local WATER_BOTTOM = -160
local WATER = { 64, 182, 236 }
local WATER_LIGHT = { 176, 234, 255 }
-- The surface overhead and the walls of water are clear water you can see into, like the owner's reference (decided
-- 24 Nov 2026: the walls were nearly solid, and a solid layer of "sunlit" water over the surface made the roof look
-- like a blank tile from outside).
local GLASSY = { material = M.Glass, transparency = 0.35, collide = false }
local WALL_OF_WATER = { material = M.Glass, transparency = 0.38, collide = false }
-- The deep water down the sides, beyond the banks.
local DEEP = { 44, 126, 186 }
-- How big the cells of the net of light on the walls of water and on the surface overhead are, in studs.
local WALL_NET = 26
local SURFACE_NET = 46
local SURFACE_TOP_NET = 70
-- The surface overhead is flat tiles about this long, square to the world so neighbours meet edge to edge (decided
-- 25 Nov 2026: tiles turned to follow the runway's bends overlapped in wedges, which showed from below as strange
-- triangles with the light doubled over itself).
local SURFACE_TILE = 280
local FLAG_COLORS =
	{ { 236, 64, 70 }, { 250, 170, 40 }, { 250, 226, 70 }, { 80, 196, 90 }, { 64, 150, 236 }, { 170, 100, 230 } }

-- A string of triangle flags across the runway at `z`, sagging between the banks.
local function bunting(folder: Instance, zoneId: number, z: number, height: number, random: Random)
	local half = Runway.zoneWidth(zoneId) / 2 + 2
	local frame = Along.centerFrame(z)
	local a = (frame * CFrame.new(-half, height, 0)).Position
	local b = (frame * CFrame.new(half, height, 0)).Position
	local points = sagging(a, b, 4, 16, Runway.BASE_Y + height - 6)
	strand(folder, points, 0.3, { 236, 236, 236 }, random, "Rope")
	local count = math.floor(half * 2 / 4)
	for index = 1, count - 1 do
		local t = index / count
		local point = a:Lerp(b, t) - Vector3.new(0, 4 * 4 * t * (1 - t), 0)
		-- A wedge turned so its triangle faces along the runway, hanging from its top edge.
		ghost(
			wedge(
				folder,
				Vector3.new(0.2, 2.6, 2.2),
				CFrame.new(point - Vector3.new(0, 1.4, 0))
					* CFrame.Angles(math.pi, 0, 0)
					* CFrame.Angles(0, math.pi / 2, 0),
				FLAG_COLORS[index % #FLAG_COLORS + 1],
				LOOSE
			)
		).Name =
			"Flag"
	end
end

-- Bubbles rising from a spot on the seabed.
local function bubbles(folder: Instance, position: Vector3)
	local spot = ghost(
		block(folder, Vector3.one, CFrame.new(position), { 255, 255, 255 }, { transparency = 1, collide = false })
	)
	spot.Name = "Bubbles"
	local particles = Instance.new("ParticleEmitter")
	particles.Name = "Bubbles"
	particles.Texture = "rbxasset://textures/particles/smoke_main.dds"
	particles.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	particles.LightEmission = 0.4
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1.1),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.8, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Lifetime = NumberRange.new(5, 8)
	particles.Rate = 1.5
	particles.Speed = NumberRange.new(6, 10)
	particles.SpreadAngle = Vector2.new(10, 10)
	particles.Acceleration = Vector3.new(0, 1.5, 0)
	particles.EmissionDirection = Enum.NormalId.Top
	particles.Parent = spot
end

-- Light rippling across the seabed, as it does under real water: rings of pale lines, each like the edges of a
-- cell in a net.
local function caustics(folder: Instance, zoneId: number, random: Random)
	local startZ = Runway.zoneStartZ(zoneId)
	local length = Runway.zoneLength(zoneId)
	local width = Runway.zoneWidth(zoneId)
	for _ = 1, math.round(width * length / 1500) do
		local z = startZ + 20 + random() * (length - 40)
		local center = (Along.centerFrame(z) * CFrame.new((random() - 0.5) * (width - 20), 0.16, 0)).Position
		local corners = {}
		local sides = 5 + math.floor(random() * 1.99)
		local radius = between(random, 4, 8)
		for index = 1, sides do
			local angle = (index + (random() - 0.5) * 0.5) / sides * math.pi * 2
			local reach = radius * between(random, 0.75, 1.2)
			table.insert(corners, center + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach))
		end
		for index = 1, sides do
			local a, b = corners[index], corners[index % sides + 1]
			ghost(
				block(
					folder,
					Vector3.new(0.4, 0.06, (b - a).Magnitude + 0.4),
					CFrame.lookAt((a + b) / 2, b),
					WATER_LIGHT,
					{ transparency = 0.2, collide = false }
				)
			).Name =
				"Caustic"
		end
	end
end

-- The water's own texture, like the owner's reference (decided 24 Nov 2026): drawn on a face of a part of it, a net
-- of thin pale lines, like light rippling through water, in cells about `spacing` studs across, over broad faint bands
-- of light, all kept within the face. The client's WaterController drifts the net ("Net") and sways the bands
-- ("Bands") so the water moves. `seen` says whether the face is looked at from inside the water or from outside it:
-- the client shows a face only to a camera on that side of the water, and in front of the face, so nobody sees one net
-- through another (decided 25 Nov 2026: from outside, the surface's net showed through the wall's, "clipping over
-- itself").
local NET_LIGHT = Color3.fromRGB(214, 248, 255)
local PIXELS_PER_STUD = 2
-- How far (pixels) the net reaches past each edge of the face: more than WaterController ever drifts it.
local NET_MARGIN = 24
local function waterPattern(
	part: BasePart,
	face: Enum.NormalId,
	seen: "Inside" | "Outside",
	spacing: number,
	random: Random
)
	local size = part.Size
	local across, up = size.X, size.Y
	if face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
		across, up = size.X, size.Z
	elseif face == Enum.NormalId.Left or face == Enum.NormalId.Right then
		across, up = size.Z, size.Y
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "WaterPattern"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0.25
	gui.MaxDistance = 1000
	gui:SetAttribute("Seen", seen)
	gui.Parent = part
	-- Everything is drawn inside this, which cuts off whatever reaches past the face's edges.
	local clip = Instance.new("Frame")
	clip.Name = "Clip"
	clip.Size = UDim2.fromScale(1, 1)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Parent = gui

	-- Broad faint bands of light, slanting across.
	local bands = Instance.new("Frame")
	bands.Name = "Bands"
	bands.Size = UDim2.fromScale(1, 1)
	bands.BackgroundColor3 = NET_LIGHT
	bands.BorderSizePixel = 0
	bands.Parent = clip
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 14
	local keys = {}
	for index = 0, 12 do
		table.insert(keys, NumberSequenceKeypoint.new(index / 12, if index % 2 == 0 then 1 else 0.85))
	end
	gradient.Transparency = NumberSequence.new(keys)
	gradient.Parent = bands

	-- The net: cells like the ones light makes rippling through water, from a grid of points nudged at random,
	-- joined across each row and, every other point (alternating row by row, like bricks), down to the row below. It
	-- reaches a little past the face all round (further than the client ever drifts it), so no edge shows.
	local step = spacing * PIXELS_PER_STUD
	local net = Instance.new("Frame")
	net.Name = "Net"
	net.BackgroundTransparency = 1
	net.Size = UDim2.new(1, NET_MARGIN * 2, 1, NET_MARGIN * 2)
	net.Position = UDim2.fromOffset(-NET_MARGIN, -NET_MARGIN)
	net.Parent = clip
	local half = step / 2
	local columns = math.ceil((across * PIXELS_PER_STUD + NET_MARGIN * 2) / half)
	local rows = math.ceil((up * PIXELS_PER_STUD + NET_MARGIN * 2) / step)
	local points = {}
	for row = 0, rows do
		points[row] = {}
		for column = 0, columns do
			points[row][column] =
				Vector2.new((column + (random() - 0.5) * 0.7) * half, (row + (random() - 0.5) * 0.6) * step)
		end
	end
	local function line(a: Vector2, b: Vector2)
		local thickness = between(random, 2, 3.2)
		local length = (b - a).Magnitude
		local middle = (a + b) / 2
		local edge = Instance.new("Frame")
		edge.Name = "Line"
		edge.AnchorPoint = Vector2.new(0.5, 0.5)
		edge.Size = UDim2.fromOffset(length + thickness, thickness)
		edge.Position = UDim2.fromOffset(middle.X, middle.Y)
		edge.Rotation = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
		edge.BackgroundColor3 = NET_LIGHT
		edge.BackgroundTransparency = between(random, 0.25, 0.5)
		edge.BorderSizePixel = 0
		edge.Parent = net
	end
	for row = 0, rows do
		for column = 0, columns do
			local point = points[row][column]
			if column < columns then
				line(point, points[row][column + 1])
			end
			if row < rows and (column + row) % 2 == 0 then
				line(point, points[row + 1][column])
			end
		end
	end
end

-- The sea over the Ocean zone, like the owner's reference: a wall of water across the runway at each end, which
-- riders pass straight through (the water is only for show, decided 23 Nov 2026), the surface overhead and water down
-- both sides past the banks, so the whole zone is under the sea.
local function underwater(folder: Instance, zoneId: number, random: Random)
	local startZ, endZ = ZoneMoods.waterSpan()
	local width = Runway.zoneWidth(zoneId)
	local half = width / 2 + ZoneMoods.WATER_REACH
	local top = ZoneMoods.WATER_TOP
	local height = top - WATER_BOTTOM
	local middle = (top + WATER_BOTTOM) / 2
	-- The water itself (its end walls, surface and sides) is always loaded on every device, however far off, so from
	-- inside it there is water in every direction for the fog to turn blue, never a glimpse of the sky.
	local water = Instance.new("Model")
	water.Name = "Water"
	water.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	water.Parent = folder

	-- The walls of water at each end, the light rippling over both their faces (the face looking out of the water is
	-- seen from outside it, the other from inside), a bright line along the surface at the top, and a line of white
	-- foam where the water meets the runway. (The wave crests that lined the top of each wall are gone, decided 25 Nov
	-- 2026: from below they looked like "strange triangle shapes".)
	local middleZ = (startZ + endZ) / 2
	for _, z in { startZ, endZ } do
		local frame = Along.centerFrame(z)
		local wall = ghost(
			block(water, Vector3.new(half * 2, height, 2), frame * CFrame.new(0, middle, 0), WATER, WALL_OF_WATER)
		)
		wall.Name = "WaterWall"
		-- The front face looks along the frame's look vector.
		local frontLooksIn = frame.LookVector.Z * (middleZ - z) > 0
		waterPattern(wall, Enum.NormalId.Front, if frontLooksIn then "Inside" else "Outside", WALL_NET, random)
		waterPattern(wall, Enum.NormalId.Back, if frontLooksIn then "Outside" else "Inside", WALL_NET, random)
		ghost(
			block(
				water,
				Vector3.new(half * 2, 1.4, 2.6),
				frame * CFrame.new(0, top - 0.7, 0),
				WATER_LIGHT,
				{ material = M.Glass, transparency = 0.15, collide = false }
			)
		).Name =
			"WaterLine"
		ghost(
			block(
				folder,
				Vector3.new(Runway.zoneWidth(zoneId) + 6, 0.5, 4),
				frame * CFrame.new(0, 0.25, 0),
				{ 236, 250, 255 },
				{ material = M.Plastic, studs = true, collide = false }
			)
		).Name =
			"Foam"
	end

	-- The surface overhead: clear, with light rippling over it seen from below (inside) and above (outside), in flat
	-- tiles square to the world that meet edge to edge, each reaching across the water wherever the runway bends under
	-- it, so nowhere is the surface two layers thick.
	local tiles = math.ceil((endZ - startZ) / SURFACE_TILE)
	local tileLength = (endZ - startZ) / tiles
	local surfaceY = Runway.BASE_Y + top
	for tile = 0, tiles - 1 do
		local z0 = startZ + tile * tileLength
		local z1 = z0 + tileLength
		local low, high = math.huge, -math.huge
		for step = 0, 32 do
			local z = z0 + (z1 - z0) * step / 32
			low = math.min(low, Runway.worldX(-half, z))
			high = math.max(high, Runway.worldX(half, z))
		end
		local surface = ghost(
			block(
				water,
				Vector3.new(high - low + 2, 1, z1 - z0),
				CFrame.new((low + high) / 2, surfaceY, (z0 + z1) / 2),
				WATER,
				GLASSY
			)
		)
		surface.Name = "WaterSurface"
		waterPattern(surface, Enum.NormalId.Bottom, "Inside", SURFACE_NET, random)
		waterPattern(surface, Enum.NormalId.Top, "Outside", SURFACE_TOP_NET, random)
	end
	-- The deep water down both sides, past the banks: straight pieces from one point on the water's edge to the next,
	-- end to end, so they follow the bends without overlapping.
	for _, piece in Along.pieces({ { startZ, endZ } }, 160) do
		local z, length = piece[1], piece[2]
		for _, side in { -1, 1 } do
			local from = Vector3.new(Runway.worldX(side * half, z - length / 2), Runway.BASE_Y + middle, z - length / 2)
			local to = Vector3.new(Runway.worldX(side * half, z + length / 2), Runway.BASE_Y + middle, z + length / 2)
			ghost(
				block(
					water,
					Vector3.new(2, height, (to - from).Magnitude),
					CFrame.lookAt((from + to) / 2, to),
					DEEP,
					LOOSE
				)
			).Name =
				"WaterSide"
		end
	end
	-- Light glancing off the underside of the surface.
	for _ = 1, math.round(half * 2 * (endZ - startZ) / 2600) do
		local z = startZ + random() * (endZ - startZ)
		ghost(
			block(
				folder,
				Vector3.new(between(random, 6, 26), 0.3, between(random, 1.5, 4)),
				Along.centerFrame(z)
					* CFrame.new((random() - 0.5) * half * 2, top - 0.8, 0)
					* CFrame.Angles(0, random() * math.pi, 0),
				WATER_LIGHT,
				{ transparency = 0.35, collide = false }
			)
		).Name =
			"Glint"
	end

	caustics(folder, zoneId, random)
	-- Bubbles rising along both banks and here and there over the runway.
	for z = startZ + 20, endZ - 20, 40 do
		for _, side in { -1, 1 } do
			local spot = Along.edgeFrame(zoneId, z + (random() - 0.5) * 20, side)
				* CFrame.new(-side * between(random, 2, 12), 0.5, 0)
			bubbles(folder, spot.Position)
		end
		if random() < 0.5 then
			bubbles(folder, (Along.centerFrame(z) * CFrame.new((random() - 0.5) * (width - 20), 0.5, 0)).Position)
		end
	end
	-- A string of flags across the way in, just in front of the water.
	bunting(folder, zoneId, startZ - 3, 18, random)
end

----------------------------------------------------------------------------------------------------------------
-- The Prehistoric zone's footprints

local PRINT = { 90, 124, 52 }

-- Great three-toed footprints tramping across the ground, as if a giant had just walked over the runway.
local function footprints(folder: Instance, zoneId: number, random: Random)
	local startZ = Runway.zoneStartZ(zoneId)
	local length = Runway.zoneLength(zoneId)
	local width = Runway.zoneWidth(zoneId)
	local z = startZ + between(random, 80, 160)
	while z < startZ + length - 60 do
		local lateral = (random() - 0.5) * (width - 80)
		local angle = (if random() < 0.5 then -1 else 1) * between(random, 0.7, 1.4)
			+ (if random() < 0.5 then math.pi else 0)
		local size = between(random, 2.2, 3.2)
		local position = (Along.centerFrame(z) * CFrame.new(lateral, 0.15, 0)).Position
		local direction = Vector3.new(-math.sin(angle), 0, -math.cos(angle))
		local across = Vector3.new(direction.Z, 0, -direction.X)
		for step = 1, 6 + math.floor(random() * 6.99) do
			local spot = position + across * (if step % 2 == 0 then 2.6 else -2.6) * size
			local lateralAt = Runway.lateralOf(spot.X, spot.Z)
			if math.abs(lateralAt) < width / 2 - 6 then
				local frame = CFrame.new(spot) * CFrame.Angles(0, angle, 0)
				ghost(block(folder, Vector3.new(3 * size, 0.1, 3.2 * size), frame, PRINT, LOOSE)).Name = "Footprint"
				for toe = -1, 1 do
					ghost(
						block(
							folder,
							Vector3.new(0.9 * size, 0.1, 3.2 * size),
							frame * CFrame.Angles(0, toe * 0.45, 0) * CFrame.new(0, 0.002, -2.6 * size),
							PRINT,
							LOOSE
						)
					).Name =
						"Footprint"
				end
			end
			position += direction * 9 * size
		end
		z += between(random, 200, 340)
	end
end

----------------------------------------------------------------------------------------------------------------

-- Dresses one zone (its folder from Map/Scenery) as its palette says, into a "Dressing" folder. `sections` are the
-- shapes of its banks on each side (side -1 and 1), where the Jungle's vines are tied.
function ZoneDressing.dress(
	zoneFolder: Instance,
	zoneId: number,
	palette,
	sections: { [number]: { Section } },
	random: Random
)
	local folder = Instance.new("Folder")
	folder.Name = "Dressing"
	for _, spec in palette.patches or {} do
		patches(folder, zoneId, spec, random)
	end
	if palette.lava then
		lavaCracks(folder, zoneId, random)
	end
	if palette.vines and sections[-1] and sections[1] then
		vines(folder, zoneId, sections, random)
	end
	if palette.underwater then
		underwater(folder, zoneId, random)
	end
	if palette.footprints then
		footprints(folder, zoneId, random)
	end
	folder.Parent = zoneFolder
end

return ZoneDressing
