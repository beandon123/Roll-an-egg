-- Tall pictures of each zone for the Index's zone cards (decided 29 Nov 2026: "in the index UI, remove the egg on the
-- left, and replace it with an image representing that areas look"; recomposed 30 Nov 2026 after the owner's
-- references, painted views looking down a path into each zone). Each is a view from a winding path, standing on it
-- and looking down it into the zone: its ground checkered near the camera, cliffs (or trees, or reef) rising up both
-- sides and out of the top of the card, the zone's own trees, plants and rocks beside the path (Map/Props, the kinds
-- that dress the banks), and far off a landmark under the zone's sky: rolling hills (the Forest), flat-topped mesas
-- under a blazing sun (the Desert), snowy peaks (the Snow), a temple ruin in the mist under shafts of light (the
-- Jungle), a great rock arch with light streaming down through the water (the Ocean), a smoking volcano over a river
-- of lava (the Volcano), pale canyon walls and a distant smoking volcano past bones and ferns (the Prehistoric zone).
-- Everything fades into the sky's colour with distance, like the haze in a painting, so the view has depth even
-- though a picture shows no fog. The Golem Egg's page, which has no zone, gets a golem sanctum (decided 30 Nov 2026:
-- "more fantastical or whatever represents golems"): a flagstone path between rune pillars to a rune-carved dais in a
-- glowing magic circle, where a golem's heart hangs in the air (a great glowing crystal with carved stones circling
-- it) in a radiant gold halo, rock islands floating in a starry twilight sky. The Fortress Golem stood on the dais at
-- first, as a giant statue; the owner had it taken out (30 Nov 2026).
--
-- Shelved 1 Dec 2026: the owner compared these with painted pictures (Config/Index.PAINTINGS, drawn by
-- tools/index-paintings) and kept the paintings. The server builds the scenes only while Config/Index.PICTURES is
-- "Views".
--
-- They are built once when the server starts, into ReplicatedStorage.IndexScenes (one Model per Index page, named by
-- the page's id, Shared/Collection), where the client's Ui/ZonePictures copies them into the cards. Each model says,
-- in attributes, how to show it: the sky behind it (SkyTop, and SkyBottom at the horizon and below), the light
-- (Ambient, LightColor), and the shot (Eye, where the camera stands; Target, what it looks at; FieldOfView, how many
-- degrees it takes in from the top of the card to its reward box). Lights and particles are left out: a picture never
-- shows them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Zones = require(Shared.Config.Zones)

local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)
local Scenery = require(script.Parent.Scenery)

local block, ball = Build.block, Build.ball
local shade, mix, between = Build.shade, Build.mix, Build.between

type Rgb = Build.Rgb
type Random = Build.Random

local M = Enum.Material

local IndexScenes = {}

IndexScenes.FOLDER = "IndexScenes"

-- The shot every zone's picture is taken from: standing on the path a little above it, looking down it and a little
-- up, taking in FIELD_OF_VIEW degrees from the top of the card to its reward box.
local EYE = Vector3.new(0, 5, 0)
local TARGET = Vector3.new(0, 18, 100)
local FIELD_OF_VIEW = 44
-- How far from the camera the haze starts, and where it is thickest (studs).
local HAZE_NEAR = 20
local HAZE_FAR = 300
-- Beyond this, parts lose their studs: so far off they would only be noise.
local SMOOTH_FROM = 70
-- Where the sky's sun or glow hangs, behind everything.
local FAR = 430

local STUDDED = { material = M.Plastic, studs = true, collide = false }
local STUDDED_ALL = { material = M.Plastic, studs = true, studSides = true, collide = false }
local LOOSE = { material = M.Plastic, studs = true, collide = false }
local SMOOTH = { collide = false }
local NEON = { material = M.Neon, collide = false }
-- Lava, deep enough to stay orange when it glows.
local LAVA: Rgb = { 255, 92, 14 }

-- How each picture looks: the sky at the top and at the horizon (and the haze things fade into), the ambient light and
-- the sun's colour, and how thick the haze is at its thickest.
type Look = { top: Rgb, horizon: Rgb, ambient: Rgb, light: Rgb, haze: number }
local LOOKS: { [string]: Look } = {
	Forest = {
		top = { 82, 166, 250 },
		horizon = { 206, 234, 252 },
		ambient = { 156, 160, 170 },
		light = { 255, 250, 236 },
		haze = 0.5,
	},
	Desert = {
		top = { 90, 166, 240 },
		horizon = { 255, 224, 168 },
		ambient = { 176, 160, 144 },
		light = { 255, 244, 220 },
		haze = 0.5,
	},
	Snow = {
		top = { 110, 174, 238 },
		horizon = { 224, 238, 252 },
		ambient = { 170, 180, 196 },
		light = { 240, 246, 255 },
		haze = 0.42,
	},
	Jungle = {
		top = { 96, 184, 196 },
		horizon = { 196, 232, 178 },
		ambient = { 150, 164, 140 },
		light = { 255, 248, 220 },
		haze = 0.55,
	},
	Ocean = {
		top = { 104, 212, 240 },
		horizon = { 30, 112, 162 },
		ambient = { 120, 160, 196 },
		light = { 190, 236, 255 },
		haze = 0.55,
	},
	Volcano = {
		top = { 56, 20, 30 },
		horizon = { 236, 108, 52 },
		ambient = { 156, 112, 104 },
		light = { 255, 190, 150 },
		haze = 0.45,
	},
	Prehistoric = {
		top = { 120, 180, 230 },
		horizon = { 255, 220, 166 },
		ambient = { 166, 160, 140 },
		light = { 255, 240, 214 },
		haze = 0.5,
	},
	GolemEgg = {
		top = { 26, 16, 66 },
		horizon = { 196, 124, 214 },
		ambient = { 150, 140, 186 },
		light = { 255, 238, 214 },
		haze = 0.4,
	},
}

local function color(rgb: Rgb): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function named(part: BasePart, name: string): BasePart
	part.Name = name
	return part
end

-- Where the path runs: winding gently from the camera into the distance.
local function pathX(z: number): number
	return 6 * math.sin((z - 20) / 40)
end

----------------------------------------------------------------------------------------------------------------
-- Pieces every view is made of

-- The ground: rows of the zone's first colour checkered with its second near the camera, then wider bands further
-- off (each fades on its own); and the path (`path` colour, `pathOptions` to make it glow) winding along it.
local function floor(model: Model, first: Rgb, second: Rgb, path: Rgb, pathOptions: Build.PartOptions?)
	for row = 0, 8 do
		local z = row * 10 + 5
		block(model, Vector3.new(120, 2, 10), CFrame.new(0, -1, z), first, STUDDED)
		for column = -4, 4 do
			if (column + row) % 2 == 0 then
				block(model, Vector3.new(10, 0.1, 10), CFrame.new(column * 10, 0.05, z), second, LOOSE)
			end
		end
	end
	local z = 90
	for _, depth in { 30, 40, 60, 80, 130 } do
		block(model, Vector3.new(160 + z * 1.4, 2, depth), CFrame.new(0, -1, z + depth / 2), first, SMOOTH)
		z += depth
	end
	z = 6
	while z < 270 do
		local step = if z < 100 then 6 else 10
		local x0, x1 = pathX(z - step / 2), pathX(z + step / 2)
		block(
			model,
			Vector3.new(7, 0.2, step + 0.6),
			CFrame.new((x0 + x1) / 2, 0.14, z) * CFrame.Angles(0, math.atan2(x1 - x0, step), 0),
			path,
			pathOptions or LOOSE
		)
		z += step
	end
end

export type Walls = {
	colors: { Rgb },
	top: Rgb,
	cap: number,
	-- How tall the cliffs stand, and how far their inner faces are from the path's middle.
	low: number,
	high: number,
	gap: number,
	from: number?,
	to: number?,
	-- Lava pouring down some of their faces.
	lava: boolean?,
}

-- Cliffs both sides of the path, from near the camera into the distance: big studded blocks of the zone's cliff colours
-- under caps of its grass (or snow, sand, rock), some with a smaller step on top.
local function walls(model: Model, spec: Walls, random: Random)
	for _, side in { -1, 1 } do
		local z = (spec.from or 36) + random() * 8
		local index = if side > 0 then 1 else 0
		while z < (spec.to or 240) do
			index += 1
			local depth = between(random, 16, 24)
			local width = between(random, 16, 26)
			-- Lower further off, so the landmark beyond shows over them.
			local height = between(random, spec.low, spec.high) * (1 - (z - (spec.from or 36)) / 500)
			local x = pathX(z) + side * (spec.gap + width / 2 + random() * 5)
			local first = spec.colors[index % #spec.colors + 1]
			local second = spec.colors[(index + 1) % #spec.colors + 1]
			block(model, Vector3.new(width, height, depth), CFrame.new(x, height / 2, z), first, STUDDED_ALL)
			block(
				model,
				Vector3.new(width + 1, spec.cap, depth + 1),
				CFrame.new(x, height + spec.cap / 2 - 0.4, z),
				spec.top,
				STUDDED
			)
			if random() < 0.6 then
				local upper = height * between(random, 0.25, 0.5)
				local narrow = width * 0.6
				local x2 = x + side * width * 0.2
				local bottom = height + spec.cap - 0.4
				block(
					model,
					Vector3.new(narrow, upper, depth * 0.7),
					CFrame.new(x2, bottom + upper / 2, z + depth * 0.1),
					second,
					STUDDED_ALL
				)
				block(
					model,
					Vector3.new(narrow + 1, spec.cap, depth * 0.7 + 1),
					CFrame.new(x2, bottom + upper + spec.cap / 2 - 0.4, z + depth * 0.1),
					spec.top,
					STUDDED
				)
			end
			if spec.lava and random() < 0.45 then
				block(
					model,
					Vector3.new(0.6, height, between(random, 1.6, 3)),
					CFrame.new(x - side * (width / 2 + 0.25), height / 2, z + (random() - 0.5) * depth * 0.5),
					LAVA,
					NEON
				)
			end
			z += depth * 0.85
		end
	end
end

export type Lineup = {
	kinds: { string },
	from: number,
	to: number,
	step: number,
	-- How far from the path's middle each stands, and how big.
	near: number,
	far: number,
	small: number,
	big: number,
}

-- The zone's own props beside the path, both sides, the kinds in turn.
local function lineup(model: Model, spec: Lineup, random: Random)
	local index = 0
	local z = spec.from
	while z < spec.to do
		for _, side in { -1, 1 } do
			index += 1
			local kind = spec.kinds[(index - 1) % #spec.kinds + 1]
			local at = z + (if side > 0 then spec.step / 2 else 0) + (random() - 0.5) * 3
			local x = pathX(at) + side * between(random, spec.near, spec.far)
			local base = CFrame.new(x, 0, at) * CFrame.Angles(0, random() * math.pi * 2, 0)
			Props.build(model, kind, base, between(random, spec.small, spec.big), random)
		end
		z += spec.step
	end
end

-- One prop where it is wanted (the foreground's, near the camera).
local function prop(model: Model, kind: string, x: number, z: number, size: number, random: Random)
	Props.build(model, kind, CFrame.new(x, 0, z) * CFrame.Angles(0, random() * math.pi * 2, 0), size, random)
end

export type Trees = {
	shape: string,
	leaves: Rgb,
	trunk: Rgb,
	-- Snow on the tiers (the Snow's pines).
	cap: Rgb?,
	from: number,
	to: number,
	near: number,
	far: number,
	small: number,
	big: number,
}

-- A tree far off, in a few blocks: "Pine" (a trunk under three shrinking tiers), "Tall" (a long trunk under a wide
-- flat crown, like the jungle's giants and the Prehistoric zone's monkey puzzles), or "Round" (a trunk under a leafy
-- block or two).
local function farTree(model: Model, spec: Trees, at: Vector3, size: number)
	local function piece(size3: Vector3, y: number, rgb: Rgb, dx: number?)
		block(model, size3, CFrame.new(at + Vector3.new(dx or 0, y, 0)), rgb, SMOOTH)
	end
	if spec.shape == "Pine" then
		piece(Vector3.new(size * 0.18, size * 0.5, size * 0.18), size * 0.25, spec.trunk)
		local y = size * 0.35
		for tier = 1, 3 do
			local width = size * (1 - (tier - 1) * 0.3)
			local height = size * 0.42
			piece(Vector3.new(width, height, width), y + height / 2, spec.leaves)
			if spec.cap then
				piece(Vector3.new(width * 0.92, height * 0.22, width * 0.92), y + height + height * 0.08, spec.cap)
			end
			y += height * 0.78
		end
	elseif spec.shape == "Tall" then
		piece(Vector3.new(size * 0.16, size * 1.7, size * 0.16), size * 0.85, spec.trunk)
		piece(Vector3.new(size * 1.3, size * 0.32, size * 1.1), size * 1.75, spec.leaves)
		piece(Vector3.new(size * 0.8, size * 0.3, size * 0.7), size * 2, shade(spec.leaves, 0.08), size * 0.1)
	else
		piece(Vector3.new(size * 0.18, size * 0.7, size * 0.18), size * 0.35, spec.trunk)
		piece(Vector3.new(size * 0.9, size * 0.7, size * 0.9), size * 0.95, spec.leaves)
		piece(Vector3.new(size * 0.6, size * 0.5, size * 0.6), size * 1.35, shade(spec.leaves, 0.08), size * 0.12)
	end
end

-- Far trees lining both sides of the path, to where the haze swallows them.
local function farTrees(model: Model, spec: Trees, random: Random)
	for _, side in { -1, 1 } do
		local z = spec.from + random() * 8
		while z < spec.to do
			local x = pathX(z) + side * between(random, spec.near, spec.far)
			farTree(model, spec, Vector3.new(x, 0, z), between(random, spec.small, spec.big) * (1 + z / 400))
			z += between(random, 9, 16)
		end
	end
end

-- A stepped mountain (or hill): `layers` blocks, each narrower than the one under it, turning to `cap` (snow) from
-- `capFrom` of the way up. Returns each layer's middle, width and height, for what goes on it.
local function mountain(
	model: Model,
	x: number,
	z: number,
	width: number,
	height: number,
	layers: number,
	body: Rgb,
	random: Random,
	cap: Rgb?,
	capFrom: number?,
	still: boolean?
): { { x: number, y: number, width: number, height: number } }
	local each = height / layers
	local offset = 0
	local steps = {}
	for layer = 0, layers - 1 do
		local up = layer / layers
		local across = width * (1 - up * 0.82)
		if not still then
			offset += (random() - 0.5) * across * 0.1
		end
		local snowy = cap ~= nil and up >= (capFrom or 0.6)
		local rgb = if snowy then cap :: Rgb else shade(body, up * 0.12)
		block(
			model,
			Vector3.new(across, each, across * 0.7),
			CFrame.new(x + offset, each * (layer + 0.5), z),
			rgb,
			SMOOTH
		)
		-- Snow running down from the cap, on one side of the layer under it.
		if cap and not snowy and up + 1 / layers >= (capFrom or 0.6) then
			block(
				model,
				Vector3.new(across * 0.5, each * 0.6, across * 0.72),
				CFrame.new(x + offset + across * 0.18, each * (layer + 0.8), z - 0.5),
				cap,
				SMOOTH
			)
		end
		table.insert(steps, { x = x + offset, y = each * (layer + 0.5), width = across, height = each })
	end
	return steps
end

-- A flat-topped mesa: a broad block under a narrower one, banded in two colours.
local function mesa(model: Model, x: number, z: number, width: number, height: number, rgb: Rgb)
	block(model, Vector3.new(width, height * 0.7, width * 0.6), CFrame.new(x, height * 0.35, z), rgb, SMOOTH)
	block(
		model,
		Vector3.new(width * 1.01, height * 0.06, width * 0.61),
		CFrame.new(x, height * 0.45, z),
		shade(rgb, -0.12),
		SMOOTH
	)
	block(
		model,
		Vector3.new(width * 0.82, height * 0.3, width * 0.5),
		CFrame.new(x - width * 0.04, height * 0.85, z),
		shade(rgb, 0.06),
		SMOOTH
	)
end

-- A smoking volcano: a dark stepped cone, its crater glowing, lava running down its front and smoke rising from it.
local function volcano(model: Model, x: number, z: number, width: number, height: number, random: Random)
	local steps = mountain(model, x, z, width, height, 9, { 74, 54, 58 }, random, nil, nil, true)
	local top = steps[#steps]
	block(model, Vector3.new(top.width * 0.8, 1.2, top.width * 0.5), CFrame.new(x, height + 0.3, z), LAVA, NEON)
	for _, start in { -0.22, 0.2 } do
		local sx = top.width * start
		for index = #steps, 2, -1 do
			local step = steps[index]
			sx += (random() - 0.5) * 3
			block(
				model,
				Vector3.new(2.6, step.height + 0.3, 0.6),
				CFrame.new(x + sx, step.y, z - step.width * 0.35 - 0.3),
				LAVA,
				NEON
			)
		end
	end
	local size = top.width * 0.5
	local at = Vector3.new(x, height + size * 0.4, z)
	for puff = 1, 8 do
		named(ball(model, size, at, mix({ 92, 72, 74 }, { 200, 170, 158 }, puff / 8), { collide = false }), "Smoke")
		at += Vector3.new(size * 0.24 + random() * 2, size * 0.5, 0)
		size *= 1.16
	end
end

-- The sun (or a glow) far behind everything: rings of light, brightest in the middle.
local function glow(model: Model, position: Vector3, size: number, rgb: Rgb)
	for ring, transparency in { 0.2, 0.55, 0.74, 0.86 } do
		local across = size * (0.4 + ring * 0.4)
		Build.part(
			model,
			"Sky",
			Vector3.new(0.4, across, across),
			CFrame.new(position + Vector3.new(0, 0, ring * 2)) * CFrame.Angles(0, math.pi / 2, 0),
			rgb,
			{ material = M.Neon, shape = Enum.PartType.Cylinder, transparency = transparency, collide = false }
		)
	end
end

-- A blocky cloud.
local function cloud(model: Model, position: Vector3, size: number, rgb: Rgb)
	named(block(model, Vector3.new(size * 2.2, size * 0.5, size * 0.6), CFrame.new(position), rgb, SMOOTH), "Cloud")
	named(
		block(
			model,
			Vector3.new(size * 1.2, size * 0.55, size * 0.6),
			CFrame.new(position + Vector3.new(-size * 0.3, size * 0.4, 0)),
			rgb,
			SMOOTH
		),
		"Cloud"
	)
	named(
		block(
			model,
			Vector3.new(size * 0.8, size * 0.45, size * 0.6),
			CFrame.new(position + Vector3.new(size * 0.5, size * 0.3, 0)),
			rgb,
			SMOOTH
		),
		"Cloud"
	)
end

-- Shafts of light slanting down from above: { x, z, width, lean (degrees) }.
local function rays(model: Model, rgb: Rgb, list: { { number } }, transparency: number)
	for _, ray in list do
		Build.part(
			model,
			"Ray",
			Vector3.new(ray[3], 240, 0.3),
			CFrame.new(ray[1], 70, ray[2]) * CFrame.Angles(0, 0, math.rad(ray[4])),
			rgb,
			{ material = M.Neon, transparency = transparency, collide = false }
		)
	end
end

-- Vines hanging into the top of the picture near the camera, with leaves on them.
local function vines(model: Model, random: Random)
	for index = 1, 8 do
		local side = if index % 2 == 0 then 1 else -1
		local z = between(random, 16, 44)
		local x = side * between(random, 2, 9)
		local length = between(random, 8, 22)
		local top = EYE.Y + z * 0.7 + 4
		block(model, Vector3.new(0.45, length, 0.45), CFrame.new(x, top - length / 2, z), { 58, 126, 48 }, SMOOTH)
		for leaf = 1, 3 do
			block(
				model,
				Vector3.new(1.8, 0.4, 1.1),
				CFrame.new(x + (random() - 0.5) * 1.2, top - length * leaf / 3.4, z)
					* CFrame.Angles(0, 0, (random() - 0.5) * 1.2),
				{ 82, 172, 60 },
				SMOOTH
			)
		end
	end
end

-- Lights, particles and sounds do nothing in a picture.
local function strip(model: Model)
	for _, item in model:GetDescendants() do
		if
			item:IsA("ParticleEmitter")
			or item:IsA("Light")
			or item:IsA("Fire")
			or item:IsA("Smoke")
			or item:IsA("Sparkles")
			or item:IsA("Sound")
			or item:IsA("Trail")
			or item:IsA("Beam")
		then
			item:Destroy()
		end
	end
end

-- Everything fading into the haze with distance (the sky's glow not at all, clouds and light shafts a little, glowing
-- lava half as much, `hero` not at all), and far things losing their studs.
local function haze(model: Model, rgb: Rgb, strength: number, hero: Instance?)
	local target = color(rgb)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not (hero and part:IsDescendantOf(hero)) then
			local depth = part.CFrame.Position.Z - EYE.Z
			local t = math.clamp((depth - HAZE_NEAR) / (HAZE_FAR - HAZE_NEAR), 0, 1)
			local amount = strength * t
			if part.Name == "Sky" then
				amount = 0
			elseif part.Name == "Cloud" or part.Name == "Ray" then
				amount *= 0.35
			elseif part.Material == M.Neon then
				amount *= 0.5
			end
			part.Color = part.Color:Lerp(target, amount)
			if depth > SMOOTH_FROM then
				part.TopSurface = Enum.SurfaceType.Smooth
				part.FrontSurface = Enum.SurfaceType.Smooth
				part.BackSurface = Enum.SurfaceType.Smooth
				part.LeftSurface = Enum.SurfaceType.Smooth
				part.RightSurface = Enum.SurfaceType.Smooth
				if part.Material == M.Plastic then
					part.Material = M.SmoothPlastic
				end
			end
		end
	end
end

-- Everything in a scene fixed in place and out of the way, faded, and told how to show it.
local function finish(model: Model, id: string, eye: Vector3, target: Vector3, fieldOfView: number, hero: Instance?)
	strip(model)
	local look = LOOKS[id] or LOOKS.Forest
	haze(model, look.horizon, look.haze, hero)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	model:SetAttribute("SkyTop", color(look.top))
	model:SetAttribute("SkyBottom", color(look.horizon))
	model:SetAttribute("Ambient", color(look.ambient))
	model:SetAttribute("LightColor", color(look.light))
	model:SetAttribute("Eye", eye)
	model:SetAttribute("Target", target)
	model:SetAttribute("FieldOfView", fieldOfView)
end

----------------------------------------------------------------------------------------------------------------
-- Each zone's view

type Recipe = (model: Model, palette: Scenery.Palette, random: Random) -> ()

local RECIPES: { [string]: Recipe } = {}

-- Oaks and pines along a grassy path, rolling green hills and a far blue mountain under white clouds.
RECIPES.Forest = function(model, palette, random)
	floor(model, palette.ground[1], palette.ground[2], { 204, 172, 116 })
	glow(model, Vector3.new(34, 74, FAR), 50, { 255, 246, 206 })
	cloud(model, Vector3.new(-54, 100, 380), 16, { 255, 255, 255 })
	cloud(model, Vector3.new(50, 112, 390), 18, { 255, 255, 255 })
	mountain(model, -10, 360, 240, 100, 6, { 112, 150, 140 }, random)
	mountain(model, -62, 250, 150, 34, 4, palette.backdrop, random)
	mountain(model, 70, 240, 140, 30, 4, shade(palette.backdrop, 0.06), random)
	mountain(model, 6, 280, 180, 44, 5, shade(palette.backdrop, -0.04), random)
	farTrees(model, {
		shape = "Round",
		leaves = { 62, 146, 58 },
		trunk = { 112, 80, 56 },
		from = 100,
		to = 220,
		near = 12,
		far = 34,
		small = 7,
		big = 10,
	}, random)
	lineup(model, {
		kinds = { "ForestPine", "ForestPine", "Oak", "ForestPine" },
		from = 64,
		to = 120,
		step = 18,
		near = 16,
		far = 24,
		small = 5.5,
		big = 7.5,
	}, random)
	prop(model, "Flowers", 5.5, 21, 1.8, random)
	prop(model, "Toadstools", -6, 23, 1.8, random)
end

-- A sandstone canyon of cacti opening onto flat-topped mesas under a blazing sun.
RECIPES.Desert = function(model, palette, random)
	floor(model, palette.ground[1], palette.ground[2], { 248, 230, 186 })
	glow(model, Vector3.new(-20, 76, FAR), 80, { 255, 240, 196 })
	mesa(model, -55, 280, 100, 64, palette.backdrop)
	mesa(model, 60, 260, 86, 50, shade(palette.backdrop, 0.05))
	mesa(model, 0, 360, 180, 72, shade(palette.backdrop, -0.04))
	walls(model, {
		colors = palette.cliff,
		top = palette.top,
		cap = 2,
		low = 14,
		high = 26,
		gap = 20,
		from = 60,
		to = 200,
	}, random)
	lineup(model, {
		kinds = { "Cactus", "Palm", "Cactus", "Sandstone" },
		from = 40,
		to = 110,
		step = 18,
		near = 9,
		far = 14,
		small = 3,
		big = 4.5,
	}, random)
	prop(model, "Skull", 5.5, 22, 1.6, random)
end

-- Snowy pines both sides, and great snow-capped peaks.
RECIPES.Snow = function(model, palette, random)
	floor(model, palette.ground[1], palette.ground[2], { 190, 220, 244 })
	glow(model, Vector3.new(30, 80, FAR), 44, { 255, 255, 240 })
	cloud(model, Vector3.new(-60, 108, 390), 16, { 255, 255, 255 })
	local snow: Rgb = { 248, 250, 255 }
	mountain(model, 0, 300, 170, 92, 9, { 112, 146, 196 }, random, snow, 0.62)
	mountain(model, -80, 270, 120, 64, 7, { 124, 156, 204 }, random, snow, 0.62)
	mountain(model, 84, 280, 120, 70, 7, { 118, 150, 200 }, random, snow, 0.62)
	farTrees(model, {
		shape = "Pine",
		leaves = { 52, 108, 88 },
		trunk = { 100, 76, 60 },
		cap = snow,
		from = 70,
		to = 220,
		near = 12,
		far = 30,
		small = 7,
		big = 10,
	}, random)
	lineup(model, {
		kinds = { "Pine", "Pine", "Pine" },
		from = 60,
		to = 110,
		step = 16,
		near = 16,
		far = 24,
		small = 4.5,
		big = 6.5,
	}, random)
end

-- Giant trees hung with vines, shafts of sunlight through the mist, and a temple ruin at the end of the path.
RECIPES.Jungle = function(model, palette, random)
	floor(model, { 88, 168, 58 }, { 78, 154, 52 }, palette.ground[1])
	rays(model, { 255, 250, 206 }, {
		{ -16, 80, 6, -16 },
		{ 8, 110, 9, -16 },
		{ 30, 140, 7, -16 },
		{ -40, 150, 10, -16 },
	}, 0.8)
	mountain(model, -40, 300, 200, 60, 5, palette.backdrop, random)
	mountain(model, 70, 280, 150, 48, 4, shade(palette.backdrop, 0.06), random)
	Props.build(model, "TempleRuin", CFrame.new(pathX(160), 0, 160), 26, random)
	farTrees(model, {
		shape = "Tall",
		leaves = { 50, 132, 56 },
		trunk = { 112, 82, 52 },
		from = 90,
		to = 220,
		near = 12,
		far = 26,
		small = 8,
		big = 12,
	}, random)
	lineup(model, {
		kinds = { "JungleTree", "VoxelTree", "Bamboo" },
		from = 52,
		to = 110,
		step = 20,
		near = 13,
		far = 18,
		small = 5.5,
		big = 7,
	}, random)
	vines(model, random)
	prop(model, "TropicalFlowers", 5.5, 22, 1.8, random)
	prop(model, "Fern", -6.5, 22, 2.4, random)
end

-- Under the sea: reef walls and corals both sides, light streaming down through the water, fish and bubbles, and a
-- great rock arch far off.
RECIPES.Ocean = function(model, palette, random)
	floor(model, palette.ground[1], palette.ground[2], { 222, 216, 182 })
	rays(model, { 214, 246, 255 }, {
		{ -20, 70, 6, -20 },
		{ 4, 100, 10, -20 },
		{ 26, 130, 7, -20 },
		{ -36, 150, 12, -20 },
		{ 50, 170, 9, -20 },
	}, 0.78)
	-- The arch: two great pillars of rock and the span over them.
	local rock = shade(palette.cliff[1], -0.12)
	for _, x in { -30, 30 } do
		block(model, Vector3.new(18, 48, 18), CFrame.new(x, 24, 200), rock, SMOOTH)
		block(model, Vector3.new(14, 10, 14), CFrame.new(x * 0.92, 50, 200), shade(rock, 0.06), SMOOTH)
	end
	block(model, Vector3.new(80, 12, 18), CFrame.new(0, 56, 200), shade(rock, 0.04), SMOOTH)
	mountain(model, 0, 320, 260, 70, 5, palette.backdrop, random)
	walls(model, {
		colors = palette.cliff,
		top = palette.top,
		cap = 2,
		low = 16,
		high = 30,
		gap = 20,
		from = 56,
		to = 190,
	}, random)
	lineup(model, {
		kinds = { "Coral", "Kelp", "ReefRock", "Coral" },
		from = 34,
		to = 100,
		step = 16,
		near = 9,
		far = 14,
		small = 3.2,
		big = 4.5,
	}, random)
	-- Fish, and bubbles rising.
	for _ = 1, 6 do
		local at = Vector3.new(between(random, -14, 14), between(random, 10, 26), between(random, 40, 120))
		local rgb = if random() < 0.5 then { 255, 170, 40 } else { 255, 226, 80 }
		block(model, Vector3.new(2.4, 1.2, 0.6), CFrame.new(at), rgb, SMOOTH)
		block(model, Vector3.new(0.8, 1.4, 0.4), CFrame.new(at + Vector3.new(-1.5, 0, 0)), shade(rgb, -0.15), SMOOTH)
	end
	for _ = 1, 14 do
		local at = Vector3.new(between(random, -8, 8), between(random, 2, 22), between(random, 18, 60))
		named(
			ball(model, between(random, 0.4, 1), at, { 226, 246, 255 }, { collide = false, transparency = 0.35 }),
			"Bubble"
		)
	end
	prop(model, "Coral", 6, 22, 2.2, random)
end

-- A river of lava between dark cliffs pouring with lava, up to a smoking volcano under a burning sky.
RECIPES.Volcano = function(model, palette, random)
	floor(model, palette.ground[1], palette.ground[2], LAVA, NEON)
	glow(model, Vector3.new(0, 80, FAR), 90, { 255, 150, 60 })
	volcano(model, 0, 300, 160, 92, random)
	walls(model, {
		colors = palette.cliff,
		top = palette.top,
		cap = 2,
		low = 16,
		high = 32,
		gap = 20,
		from = 56,
		to = 200,
		lava = true,
	}, random)
	lineup(model, {
		kinds = { "Basalt", "MagmaRock", "ObsidianSpikes", "DeadTree" },
		from = 36,
		to = 100,
		step = 16,
		near = 10,
		far = 15,
		small = 3.5,
		big = 5,
	}, random)
	-- Embers drifting up.
	for _ = 1, 12 do
		block(
			model,
			Vector3.new(0.5, 0.5, 0.5),
			CFrame.new(between(random, -12, 12), between(random, 4, 26), between(random, 24, 80)),
			{ 255, 170, 60 },
			NEON
		)
	end
	prop(model, "MagmaRock", -6, 22, 2, random)
end

-- A canyon of towering warm cliffs under grass, monkey puzzles and ferns, bones by the path, pale cliffs far off and a
-- volcano smoking beyond them.
RECIPES.Prehistoric = function(model, palette, random)
	floor(model, palette.ground[1], palette.ground[2], { 180, 144, 98 })
	glow(model, Vector3.new(10, 80, FAR), 70, { 255, 240, 200 })
	volcano(model, 60, 400, 120, 70, random)
	mesa(model, -60, 330, 140, 80, palette.cliff[1])
	mesa(model, 50, 300, 100, 64, palette.cliff[2])
	walls(model, {
		colors = palette.cliff,
		top = palette.top,
		cap = 3,
		low = 34,
		high = 60,
		gap = 18,
		from = 50,
		to = 200,
	}, random)
	farTrees(model, {
		shape = "Tall",
		leaves = { 70, 140, 58 },
		trunk = { 120, 90, 62 },
		from = 100,
		to = 200,
		near = 8,
		far = 14,
		small = 7,
		big = 10,
	}, random)
	lineup(model, {
		kinds = { "Araucaria", "Palm", "TreeFern", "Cycad" },
		from = 40,
		to = 110,
		step = 18,
		near = 10,
		far = 15,
		small = 4.5,
		big = 6.5,
	}, random)
	prop(model, "DinoSkull", 7, 34, 3, random)
end

-- One zone's view (`id` is its page's id, the zone's key).
function IndexScenes.build(id: string, palette: Scenery.Palette, seed: number): Model
	local model = Instance.new("Model")
	model.Name = id
	local recipe = RECIPES[id] or RECIPES.Forest
	recipe(model, palette, Build.random(seed))
	finish(model, id, EYE, TARGET, FIELD_OF_VIEW)
	return model
end

----------------------------------------------------------------------------------------------------------------
-- The Golem Egg's sanctum

-- Its colours: violet-grey slate, carved stone, moss, glowing runes, radiant gold and rose (deep enough to stay golden
-- when they glow), and amber crystals.
local SLATE: Rgb = { 74, 68, 100 }
local SLATE_SQUARE: Rgb = { 88, 82, 116 }
local CARVED: Rgb = { 132, 124, 156 }
local MOSS: Rgb = { 84, 160, 82 }
local RUNE: Rgb = { 40, 210, 255 }
local GOLD: Rgb = { 255, 186, 52 }
local ROSE: Rgb = { 255, 104, 186 }
local AMBER: Rgb = { 255, 150, 40 }
-- The dais: its middle (z) and how high its top is; and how high over it the golem's heart hangs.
local DAIS_Z = 130
local DAIS_TOP = 4
local HEART_HEIGHT = 26
-- The sanctum's shot: further back and higher than a zone's, to take in the heart and its halo at the end of the path.
local SANCTUM_EYE = Vector3.new(0, 7, 0)
local SANCTUM_TARGET = Vector3.new(0, 24, 100)

-- A gem: a cube stood on its corner.
local function gem(model: Model, position: Vector3, size: number, rgb: Rgb)
	block(
		model,
		Vector3.new(size, size, size),
		CFrame.new(position) * CFrame.Angles(0, math.pi / 4, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4),
		rgb,
		NEON
	)
end

-- Pieces laid round a circle on the ground (`count` of them, each `length` long), like runes carved in a ring.
local function runeRing(model: Model, center: Vector3, radius: number, count: number, length: number)
	for index = 0, count - 1 do
		local angle = index / count * math.pi * 2
		block(
			model,
			Vector3.new(length, 0.16, 0.7),
			CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius),
			RUNE,
			NEON
		)
	end
end

-- A ring standing upright facing the camera (`count` pieces round it).
local function halo(model: Model, center: Vector3, radius: number, count: number, rgb: Rgb, thickness: number)
	local length = 2 * math.pi * radius / count * 1.08
	for index = 0, count - 1 do
		local angle = index / count * math.pi * 2
		block(
			model,
			Vector3.new(length, thickness, 0.6),
			CFrame.new(center) * CFrame.Angles(0, 0, angle) * CFrame.new(0, radius, 0),
			rgb,
			NEON
		)
	end
end

-- A carved pillar with glowing rune bands, crowned with a crystal.
local function pillar(model: Model, x: number, z: number, height: number)
	block(model, Vector3.new(7, 2, 7), CFrame.new(x, 1, z), CARVED, STUDDED_ALL)
	block(model, Vector3.new(5, height, 5), CFrame.new(x, 2 + height / 2, z), shade(CARVED, -0.08), STUDDED_ALL)
	for _, at in { 0.25, 0.5, 0.75 } do
		block(model, Vector3.new(5.5, 0.9, 5.5), CFrame.new(x, 2 + height * at, z), RUNE, NEON)
	end
	block(model, Vector3.new(7, 2, 7), CFrame.new(x, 3 + height, z), CARVED, STUDDED_ALL)
	gem(model, Vector3.new(x, 7.5 + height, z), 3.6, AMBER)
end

-- A rock island floating in the sky: a mossy top over stone narrowing to a point, a crystal growing on it.
local function floatingRock(model: Model, position: Vector3, size: number, crystal: Rgb)
	local layer = size * 0.3
	block(model, Vector3.new(size, layer, size * 0.8), CFrame.new(position), MOSS, STUDDED)
	local width = size * 0.85
	local y = position.Y
	for index = 1, 3 do
		y -= layer
		block(
			model,
			Vector3.new(width, layer, width * 0.8),
			CFrame.new(position.X, y, position.Z),
			shade(CARVED, -0.08 * index),
			STUDDED_ALL
		)
		width *= 0.62
	end
	gem(model, position + Vector3.new(size * 0.18, size * 0.45, 0), size * 0.3, crystal)
end

-- The Golem Egg's page: the golem sanctum (see the top).
function IndexScenes.buildSanctum(seed: number): Model
	local model = Instance.new("Model")
	model.Name = "GolemEgg"
	local random = Build.random(seed)
	-- Slate flagstones, a carved path up to the dais, and moss creeping over them.
	for row = 0, 8 do
		local z = row * 10 + 5
		block(model, Vector3.new(140, 2, 10), CFrame.new(0, -1, z), SLATE, STUDDED)
		for column = -4, 4 do
			if (column + row) % 2 == 0 then
				block(model, Vector3.new(10, 0.1, 10), CFrame.new(column * 10, 0.05, z), SLATE_SQUARE, LOOSE)
			end
		end
	end
	block(model, Vector3.new(400, 2, 300), CFrame.new(0, -1, 240), SLATE, SMOOTH)
	for z = 4, DAIS_Z - 14, 6 do
		block(model, Vector3.new(8, 0.24, 5.4), CFrame.new(0, 0.15, z), CARVED, STUDDED)
	end
	for _, patch in { { -14, 22, 10, 7 }, { 12, 34, 8, 6 }, { -6, 52, 7, 5 }, { 16, 64, 9, 6 } } do
		block(model, Vector3.new(patch[3], 0.14, patch[4]), CFrame.new(patch[1], 0.12, patch[2]), MOSS, LOOSE)
	end

	-- The magic circle round the dais, and the dais in two carved steps edged with glowing runes.
	runeRing(model, Vector3.new(0, 0.1, DAIS_Z), 19, 22, 4.4)
	runeRing(model, Vector3.new(0, 0.1, DAIS_Z), 15.5, 16, 3.6)
	block(model, Vector3.new(30, 2, 24), CFrame.new(0, 1, DAIS_Z), CARVED, STUDDED_ALL)
	block(model, Vector3.new(22, 2, 18), CFrame.new(0, 3, DAIS_Z + 1), shade(CARVED, 0.06), STUDDED_ALL)
	block(model, Vector3.new(30.2, 0.5, 0.5), CFrame.new(0, 1.6, DAIS_Z - 12), RUNE, NEON)
	block(model, Vector3.new(22.2, 0.5, 0.5), CFrame.new(0, 3.6, DAIS_Z - 8), RUNE, NEON)

	-- The golem's heart over the dais: a great glowing crystal in a darker shell, carved stones circling it, and a
	-- radiant halo behind it.
	local heart = Instance.new("Model")
	heart.Name = "Heart"
	heart.Parent = model
	local heartCenter = Vector3.new(0, DAIS_TOP + HEART_HEIGHT, DAIS_Z)
	gem(heart, heartCenter, 8, RUNE)
	gem(heart, heartCenter + Vector3.new(0, 0, 1.5), 11, shade(RUNE, -0.45))
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2 + 0.2
		local size = if index % 2 == 0 then 3.6 else 2.6
		block(
			heart,
			Vector3.new(size, size * 0.8, size),
			CFrame.new(heartCenter)
				* CFrame.Angles(0, 0, angle)
				* CFrame.new(0, 13, 0)
				* CFrame.Angles(angle, index, 0.3 * index),
			shade(CARVED, -0.05 * (index % 3)),
			STUDDED_ALL
		)
	end
	gem(heart, heartCenter - Vector3.new(0, 15, 0), 2.6, RUNE)
	local haloCenter = heartCenter + Vector3.new(0, 1, 14)
	halo(model, haloCenter, 27, 28, GOLD, 1.8)
	halo(model, haloCenter, 22.5, 24, ROSE, 0.9)
	Build.part(
		model,
		"Sky",
		Vector3.new(0.4, 50, 50),
		CFrame.new(haloCenter + Vector3.new(0, 0, 0.6)) * CFrame.Angles(0, math.pi / 2, 0),
		{ 255, 246, 220 },
		{ material = M.Neon, shape = Enum.PartType.Cylinder, transparency = 0.78, collide = false }
	)

	-- Rune pillars lining the path, and mossy rocks and crystals beside it.
	for index, z in { 40, 80 } do
		local height = 34 + index * 4
		pillar(model, -13 - index * 2, z, height)
		pillar(model, 13 + index * 2, z + 4, height)
	end
	Props.build(model, "IceCrystals", CFrame.new(-8, 0, 24) * CFrame.Angles(0, 0.5, 0), 3, random)
	Props.build(model, "PurpleRocks", CFrame.new(8, 0, 26) * CFrame.Angles(0, -0.4, 0), 3, random)
	Props.build(model, "MossyBoulder", CFrame.new(-18, 0, 64), 4, random)
	Props.build(model, "IceCrystals", CFrame.new(-16, 0, DAIS_Z - 4) * CFrame.Angles(0, 1.1, 0), 4.5, random)

	-- Rock islands floating in the sky, mountains far behind, and stars.
	floatingRock(model, Vector3.new(-34, 50, 150), 12, ROSE)
	floatingRock(model, Vector3.new(36, 58, 170), 14, AMBER)
	floatingRock(model, Vector3.new(-8, 80, 240), 10, RUNE)
	mountain(model, -60, 300, 180, 70, 5, { 90, 74, 128 }, random)
	mountain(model, 80, 330, 200, 86, 6, { 84, 70, 122 }, random)
	for _ = 1, 16 do
		local size = 1 + random() * 1.6
		named(
			block(
				model,
				Vector3.new(size, size, size),
				CFrame.new((random() - 0.5) * 300, 60 + random() * 170, 380 + random() * 20),
				{ 255, 250, 236 },
				NEON
			),
			"Sky"
		)
	end
	-- Old carved blocks fallen beside the path.
	block(model, Vector3.new(5, 3, 4), CFrame.new(-9, 1.5, 38) * CFrame.Angles(0, 0.4, 0.1), CARVED, SMOOTH)
	block(model, Vector3.new(3, 2, 3), CFrame.new(9, 1, 44) * CFrame.Angles(0, -0.6, 0), shade(CARVED, -0.1), SMOOTH)

	finish(model, "GolemEgg", SANCTUM_EYE, SANCTUM_TARGET, FIELD_OF_VIEW, heart)
	return model
end

-- Every page's scene, into ReplicatedStorage.IndexScenes (built again from scratch if it is there).
function IndexScenes.buildAll(): Folder
	local old = ReplicatedStorage:FindFirstChild(IndexScenes.FOLDER)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = IndexScenes.FOLDER
	for zoneId, zone in Zones.List do
		local palette = Scenery.PALETTES[zoneId]
		if palette then
			IndexScenes.build(zone.key, palette, 7919 * zoneId).Parent = folder
		end
	end
	IndexScenes.buildSanctum(7919 * 99).Parent = folder
	folder.Parent = ReplicatedStorage
	return folder
end

return IndexScenes
