--!strict
-- The look of every egg, by name. Which eggs drop in which zone, and at what rarity, is set in Config/Zones.
-- Each design draws on the voxel egg builder in EggModels:
--     y (layer) 1..16 from the round bottom to the pointed top; x and z -6..5 across the widest layer.
--     The front of the egg faces +z (90 degrees round the egg): faces, chests and claws go there.
--
-- The rarer the egg, the more it shows what will hatch:
--     Common             plain: the zone's colour and one simple mark
--     Uncommon, Rare     a zone pattern with a hint of the pets inside
--     Epic and above     the egg looks like its pet (ears, horns, tusks, fins, markings)
-- Legendary and rarer eggs also glow, and Mythic and rarer give off particles (see EggModels).

type Color = { number }
type Egg = any
type Design = {
	name: string,
	-- Which pet hatches from it.
	hatches: string,
	-- Seeds the random-looking patterns (speckles, fur, moss), so each egg always looks the same.
	seed: number,
	-- "Classic" (default), "Round" or "Pointy": see EggModels.Profiles.
	profile: string?,
	-- Set on eggs taken out of the game for now: the rarity they last dropped as. Shelved eggs are in no zone's
	-- lineup (see Config/Zones), but stay here so they can come back.
	shelved: string?,
	-- Set on eggs that never drop on the runway (the Golem Egg, sold in the shop, and the Obsidian Drake's, won on the
	-- Lucky Wheel): the rarity it is drawn at.
	premium: string?,
	draw: (Egg) -> (),
}

local function rgb(r: number, g: number, b: number): Color
	return { r, g, b }
end

local GolemEgg = require(script.Parent.Parent.Config.GolemEgg)

local NEON = "Neon"
local GLASS = "Glass"

----------------------------------------------------------------------------------------------------------------
-- Drawing helpers

-- Round spots: { layer, angle in degrees, size in voxels }.
local function spots(egg: Egg, color: Color, list: { { number } }, material: string?)
	for _, spot in list do
		egg:spot(spot[1], spot[2], spot[3], color, material)
	end
end

-- A triangle wave from 0 to 1 and back, `teeth` times around the egg.
local function wave(angle: number, teeth: number): number
	local phase = (angle / 360 * teeth) % 1
	return 1 - math.abs(phase * 2 - 1)
end

-- A zigzag line around the egg, starting at layer `base` and reaching `amplitude` layers higher.
local function zigzag(
	egg: Egg,
	base: number,
	amplitude: number,
	teeth: number,
	thickness: number,
	color: Color,
	material: string?
)
	egg:paint(function(cell)
		local low = base + math.round(wave(cell.angle, teeth) * amplitude)
		if cell.y >= low and cell.y < low + thickness then
			return color, material
		end
		return nil
	end)
end

-- Fills everything above (or below) a zigzag edge, for caps and two-tone eggs with jagged edges.
local function zigzagFill(egg: Egg, base: number, amplitude: number, teeth: number, above: boolean, color: Color)
	egg:paint(function(cell)
		local edge = base + math.round(wave(cell.angle, teeth) * amplitude)
		if (above and cell.y >= edge) or (not above and cell.y <= edge) then
			return color
		end
		return nil
	end)
end

-- Up-and-down stripes. `width` is in degrees; `twist` turns them into spirals (degrees per layer).
local function stripes(
	egg: Egg,
	count: number,
	width: number,
	color: Color,
	first: number,
	last: number,
	twist: number?,
	offset: number?,
	material: string?
)
	local period = 360 / count
	egg:paint(function(cell)
		if cell.y < first or cell.y > last then
			return nil
		end
		local angle = (cell.angle + (twist or 0) * cell.y - (offset or 0)) % period
		if angle < width then
			return color, material
		end
		return nil
	end)
end

-- Paints scattered single cells: `chance` of each visible cell between two layers.
local function speckle(egg: Egg, color: Color, chance: number, salt: number, first: number, last: number)
	egg:paint(function(cell)
		if cell.y >= first and cell.y <= last and egg:noise(cell.x, cell.y, cell.z, salt) < chance then
			return color
		end
		return nil
	end)
end

-- Paints patches made of 2x2x2 blocks, for moss, fur and other clumpy textures.
local function blotches(egg: Egg, color: Color, chance: number, salt: number, first: number, last: number)
	egg:paint(function(cell)
		if cell.y < first or cell.y > last then
			return nil
		end
		if egg:noise(cell.x // 2, cell.y // 2, cell.z // 2, salt) < chance then
			return color
		end
		return nil
	end)
end

-- Hanging streaks of colour, like shaggy fur or drips: each starts at a random layer and runs down.
local function streaks(egg: Egg, color: Color, count: number, salt: number, first: number, last: number, length: number)
	local slots = 24
	egg:paint(function(cell)
		if cell.facing ~= "side" then
			return nil
		end
		local slot = math.floor(cell.angle / 360 * slots)
		if egg:noise(slot, 0, 0, salt) > count / slots then
			return nil
		end
		local top = first + math.floor(egg:noise(slot, 1, 0, salt) * (last - first + 1))
		local len = 1 + math.floor(egg:noise(slot, 2, 0, salt) * length)
		if cell.y <= top and cell.y > top - len then
			return color
		end
		return nil
	end)
end

-- A crack: a line across the shell through { layer, angle } points.
local function crack(egg: Egg, points: { { number } }, color: Color, material: string?, width: number?)
	local circumference = 2 * math.pi * 6
	local reach = width or 0.6
	egg:paint(function(cell)
		if cell.facing ~= "side" then
			return nil
		end
		local px, py = cell.angle / 360 * circumference, cell.y - 0.5
		for index = 1, #points - 1 do
			local ay, aa = points[index][1] - 0.5, points[index][2]
			local by, ba = points[index + 1][1] - 0.5, points[index + 1][2]
			local ax, bx = aa / 360 * circumference, ba / 360 * circumference
			-- Try the point and its copies one turn either way, so lines can cross 0 degrees.
			for _, shift in { 0, circumference, -circumference } do
				local qx = px + shift
				local dx, dy = bx - ax, by - ay
				local lengthSq = dx * dx + dy * dy
				local t = if lengthSq > 0 then math.clamp(((qx - ax) * dx + (py - ay) * dy) / lengthSq, 0, 1) else 0
				local cx, cy = ax + dx * t - qx, ay + dy * t - py
				if cx * cx + cy * cy <= reach * reach then
					return color, material
				end
			end
		end
		return nil
	end)
end

-- Sets a list of cells { x, y, z } (decorations built a voxel at a time).
local function cells(egg: Egg, list: { { number } }, color: Color, material: string?, transparency: number?)
	for _, cell in list do
		egg:set(cell[1], cell[2], cell[3], color, material, transparency)
	end
end

-- Sets a list of cells { x, y, z }, plus a mirror copy of each on the other side (across x).
local function pairCells(egg: Egg, list: { { number } }, color: Color, material: string?, transparency: number?)
	for _, cell in list do
		egg:set(cell[1], cell[2], cell[3], color, material, transparency)
		egg:set(-1 - cell[1], cell[2], cell[3], color, material, transparency)
	end
end

-- A shape drawn as rows of text, standing in the x/y plane: one character per voxel, '.' for empty, letters
-- looked up in `key`. The first row is the highest. `left` and `top` place the shape; `depth` is a list of z.
local function sprite(
	egg: Egg,
	rows: { string },
	left: number,
	top: number,
	depth: { number },
	key: { [string]: { any } },
	mirror: boolean?
)
	for rowIndex, row in rows do
		local y = top - rowIndex + 1
		for column = 1, #row do
			local char = string.sub(row, column, column)
			local look = key[char]
			if look then
				local x = left + column - 1
				for _, z in depth do
					egg:set(x, y, z, look[1], look[2], look[3])
					if mirror then
						egg:set(-1 - x, y, z, look[1], look[2], look[3])
					end
				end
			end
		end
	end
end

-- The same as sprite, but standing in the z/y plane (seen from the side).
local function spriteZ(
	egg: Egg,
	rows: { string },
	front: number,
	top: number,
	xs: { number },
	key: { [string]: { any } }
)
	for rowIndex, row in rows do
		local y = top - rowIndex + 1
		for column = 1, #row do
			local look = key[string.sub(row, column, column)]
			if look then
				for _, x in xs do
					egg:set(x, y, front + column - 1, look[1], look[2], look[3])
				end
			end
		end
	end
end

-- The same again, drawn from above (the x/z plane): the first row is the front (largest z).
local function spriteTop(
	egg: Egg,
	rows: { string },
	left: number,
	front: number,
	ys: { number },
	key: { [string]: { any } },
	mirror: boolean?
)
	for rowIndex, row in rows do
		local z = front - rowIndex + 1
		for column = 1, #row do
			local look = key[string.sub(row, column, column)]
			if look then
				local x = left + column - 1
				for _, y in ys do
					egg:set(x, y, z, look[1], look[2], look[3])
					if mirror then
						egg:set(-1 - x, y, z, look[1], look[2], look[3])
					end
				end
			end
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Palettes

local FOREST = {
	leaf = rgb(132, 202, 92),
	leafDark = rgb(84, 150, 62),
	moss = rgb(86, 146, 66),
	mossLight = rgb(140, 196, 96),
	deep = rgb(52, 104, 50),
	bark = rgb(122, 84, 52),
	barkDark = rgb(86, 58, 36),
	acorn = rgb(200, 142, 82),
	acornCap = rgb(112, 74, 44),
	acornCapLight = rgb(146, 100, 60),
	cream = rgb(244, 234, 206),
	red = rgb(214, 54, 50),
	brown = rgb(142, 94, 58),
	tan = rgb(218, 174, 124),
	honey = rgb(255, 188, 48),
	honeyDark = rgb(232, 150, 30),
	antler = rgb(168, 126, 82),
	pink = rgb(255, 150, 196),
	yellow = rgb(255, 220, 80),
	cotton = rgb(248, 242, 228),
	fawn = rgb(204, 166, 124),
	fox = rgb(232, 118, 46),
	sap = rgb(196, 255, 110),
	toad = rgb(118, 144, 66),
	toadDark = rgb(84, 108, 50),
	wart = rgb(182, 166, 94),
	gold = rgb(255, 196, 56),
	goldDark = rgb(222, 148, 30),
	glow = rgb(80, 240, 214),
	ink = rgb(42, 32, 26),
}

local DESERT = {
	sand = rgb(238, 212, 152),
	sandDark = rgb(216, 180, 114),
	clay = rgb(188, 98, 60),
	terracotta = rgb(214, 128, 80),
	peach = rgb(232, 166, 104),
	camel = rgb(212, 162, 102),
	red = rgb(196, 48, 52),
	gold = rgb(255, 196, 56),
	goldDark = rgb(214, 148, 30),
	teal = rgb(56, 180, 176),
	lapis = rgb(40, 86, 196),
	black = rgb(38, 34, 42),
	amber = rgb(176, 98, 44),
	amberDark = rgb(112, 58, 28),
	venom = rgb(150, 255, 90),
	stone = rgb(226, 192, 124),
	stoneDark = rgb(184, 148, 88),
	cream = rgb(246, 230, 198),
	ginger = rgb(228, 160, 94),
	pink = rgb(246, 160, 170),
	scarab = rgb(240, 186, 50),
	bronze = rgb(196, 128, 38),
	bronzeDark = rgb(120, 76, 24),
	seam = rgb(86, 56, 20),
}

local SNOW = {
	snow = rgb(246, 250, 255),
	frost = rgb(204, 228, 250),
	ice = rgb(150, 206, 244),
	iceDeep = rgb(86, 150, 222),
	navy = rgb(40, 62, 116),
	knitCream = rgb(246, 238, 222),
	knitRed = rgb(212, 52, 62),
	knitGreen = rgb(58, 140, 84),
	brown = rgb(126, 84, 52),
	brownDark = rgb(90, 58, 36),
	ivory = rgb(250, 240, 214),
	pale = rgb(238, 234, 226),
	slate = rgb(74, 84, 104),
	crystal = rgb(196, 240, 255),
	glow = rgb(130, 236, 255),
	night = rgb(30, 40, 92),
	nightWing = rgb(52, 66, 132),
	feather = rgb(86, 116, 196),
	auroraGreen = rgb(90, 255, 170),
	auroraTeal = rgb(80, 220, 255),
	auroraViolet = rgb(182, 124, 255),
	chest = rgb(226, 234, 252),
	chestMark = rgb(160, 182, 228),
	wolf = rgb(164, 184, 212),
	wolfDark = rgb(92, 110, 152),
}

local JUNGLE = {
	leaf = rgb(92, 178, 70),
	leafDark = rgb(48, 120, 48),
	vine = rgb(52, 128, 56),
	frog = rgb(40, 116, 232),
	frogDark = rgb(22, 70, 160),
	frogBlack = rgb(22, 22, 30),
	ant = rgb(168, 66, 34),
	antDark = rgb(92, 34, 22),
	antLight = rgb(212, 106, 60),
	centipede = rgb(70, 28, 30),
	centStripe = rgb(196, 54, 36),
	centLeg = rgb(250, 150, 40),
	beetle = rgb(34, 30, 28),
	hercShell = rgb(186, 170, 76),
	horn = rgb(40, 36, 32),
	white = rgb(246, 246, 240),
	anaconda = rgb(104, 118, 54),
	anaSpot = rgb(32, 34, 26),
	anaBelly = rgb(222, 204, 126),
	anaBellyDark = rgb(190, 170, 100),
	anaEye = rgb(250, 200, 50),
	tongue = rgb(214, 40, 56),
	gold = rgb(246, 196, 62),
	jade = rgb(62, 172, 112),
	jadeDark = rgb(32, 112, 76),
	jadeGlow = rgb(100, 255, 170),
	orchid = rgb(246, 180, 214),
	orchidLight = rgb(255, 236, 246),
	orchidDeep = rgb(206, 100, 170),
	orchidGlow = rgb(255, 150, 220),
	mantisGreen = rgb(128, 206, 96),
	mantisEye = rgb(70, 160, 60),
	root = rgb(104, 76, 50),
	rootDark = rgb(72, 52, 36),
	trap = rgb(116, 196, 70),
	trapRed = rgb(222, 52, 70),
	seedGlow = rgb(210, 255, 90),
	jaguar = rgb(30, 28, 40),
	jaguarTop = rgb(62, 58, 84),
	sun = rgb(255, 214, 90),
}

local OCEAN = {
	aqua = rgb(86, 198, 218),
	foam = rgb(226, 250, 246),
	turtle = rgb(98, 168, 84),
	turtleDark = rgb(62, 118, 58),
	shellCream = rgb(232, 218, 156),
	dolphin = rgb(112, 152, 194),
	belly = rgb(232, 242, 250),
	navy = rgb(34, 50, 96),
	spot = rgb(144, 204, 244),
	slate = rgb(122, 142, 172),
	slateDark = rgb(82, 100, 136),
	ivory = rgb(250, 242, 220),
	ivoryDark = rgb(222, 206, 168),
	purple = rgb(104, 42, 134),
	magenta = rgb(202, 72, 164),
	sucker = rgb(255, 186, 224),
	abyss = rgb(18, 42, 58),
	abyssScale = rgb(28, 74, 92),
	biolume = rgb(80, 255, 228),
	finGlass = rgb(90, 220, 210),
	crab = rgb(216, 64, 48),
	crabBelly = rgb(250, 178, 128),
	crabDark = rgb(156, 38, 30),
	crabEye = rgb(32, 26, 30),
	seahorse = rgb(36, 172, 168),
	seahorseDark = rgb(22, 122, 126),
	seahorseBelly = rgb(188, 242, 230),
	shark = rgb(120, 134, 150),
	sharkDark = rgb(84, 96, 112),
	sharkBelly = rgb(240, 244, 248),
	sharkMouth = rgb(90, 30, 40),
}

local VOLCANO = {
	ash = rgb(96, 90, 94),
	ember = rgb(232, 112, 42),
	toad = rgb(210, 86, 42),
	wart = rgb(252, 166, 54),
	toadBelly = rgb(244, 196, 96),
	obsidian = rgb(42, 34, 54),
	shard = rgb(104, 70, 160),
	horn = rgb(156, 146, 146),
	boar = rgb(62, 42, 38),
	snout = rgb(150, 92, 84),
	tusk = rgb(236, 226, 206),
	lava = rgb(255, 112, 24),
	lavaHot = rgb(255, 196, 40),
	charcoal = rgb(50, 44, 50),
	collar = rgb(186, 32, 42),
	silver = rgb(206, 206, 216),
	snake = rgb(74, 150, 72),
	snakeDark = rgb(46, 104, 50),
	lion = rgb(226, 162, 72),
	mane = rgb(184, 92, 38),
	goat = rgb(112, 98, 88),
	dragon = rgb(34, 26, 32),
	dragonScale = rgb(58, 44, 50),
	dragonHorn = rgb(78, 66, 70),
	crimson = rgb(198, 30, 34),
	orange = rgb(255, 142, 32),
	gold = rgb(255, 202, 52),
	eternal = rgb(150, 255, 245),
	tortoise = rgb(84, 66, 58),
	skin = rgb(130, 112, 74),
	cone = rgb(124, 112, 108),
	rock = rgb(74, 64, 62),
	rockLight = rgb(110, 98, 94),
	salamander = rgb(34, 28, 32),
}

local PREHISTORIC = {
	fern = rgb(96, 168, 72),
	raptor = rgb(124, 146, 66),
	raptorDark = rgb(70, 84, 42),
	cream = rgb(232, 218, 166),
	claw = rgb(240, 232, 212),
	amber = rgb(255, 172, 36),
	amberDark = rgb(214, 112, 24),
	black = rgb(30, 28, 30),
	ptero = rgb(204, 150, 104),
	pteroDark = rgb(150, 96, 70),
	pteroCrest = rgb(226, 78, 46),
	beak = rgb(240, 202, 120),
	membrane = rgb(178, 96, 68),
	wingBone = rgb(112, 70, 50),
	trike = rgb(118, 138, 98),
	trikeLight = rgb(166, 178, 124),
	frill = rgb(234, 120, 50),
	frillSpot = rgb(56, 96, 90),
	frillRim = rgb(250, 214, 120),
	horn = rgb(246, 236, 206),
	trikeBeak = rgb(74, 68, 60),
	stego = rgb(102, 128, 86),
	stegoDark = rgb(72, 96, 64),
	stegoBelly = rgb(216, 204, 148),
	plate = rgb(222, 92, 50),
	plateTip = rgb(255, 184, 60),
	brachio = rgb(110, 150, 170),
	brachioSpot = rgb(76, 108, 132),
	brachioBelly = rgb(222, 224, 196),
	rex = rgb(68, 58, 48),
	rexStripe = rgb(154, 38, 30),
	rexBelly = rgb(184, 150, 104),
	tooth = rgb(248, 242, 224),
	mouth = rgb(96, 20, 26),
	mosa = rgb(38, 80, 112),
	mosaDark = rgb(22, 48, 76),
	mosaBelly = rgb(200, 228, 230),
	glow = rgb(90, 240, 255),
	lunar = rgb(34, 38, 86),
	lunarScale = rgb(56, 62, 124),
	lunarWing = rgb(76, 62, 156),
	silver = rgb(214, 222, 240),
	moon = rgb(234, 240, 255),
	moonGlow = rgb(170, 200, 255),
	star = rgb(255, 244, 196),
	eternal = rgb(150, 255, 245),
}

----------------------------------------------------------------------------------------------------------------
-- Designs

local Designs: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- Forest

Designs.Leafy = {
	name = "Leafy Egg",
	hatches = "Squirrel",
	seed = 11,
	draw = function(egg)
		egg:base(FOREST.leaf)
		spots(egg, FOREST.leafDark, { { 4, 30, 3 }, { 8, 150, 3.4 }, { 11, 260, 3 }, { 6, 330, 2.6 } })
	end,
}

Designs.Acorn = {
	name = "Acorn Egg",
	hatches = "Hedgehog",
	seed = 12,
	draw = function(egg)
		egg:base(FOREST.acorn)
		egg:band(11, 16, FOREST.acornCap)
		-- The cap's scaly rim.
		zigzag(egg, 10, 1, 9, 1, FOREST.acornCap)
		zigzag(egg, 13, 1, 9, 1, FOREST.acornCapLight)
		-- Stalk.
		egg:fill(-1, 17, -1, 0, 17, 0, FOREST.barkDark)
		egg:fill(-1, 18, -1, -1, 18, 0, FOREST.barkDark)
	end,
}

-- The Owl's egg, a red toadstool cap spotted with cream. Named the Mushroom Egg since 27 Nov 2026 (it was the
-- Toadstool Egg, too close to the Toadstool King's); its kind stays Toadstool so saves keep it.
Designs.Toadstool = {
	name = "Mushroom Egg",
	hatches = "Owl",
	seed = 13,
	profile = "Round",
	draw = function(egg)
		egg:base(FOREST.cream)
		egg:band(9, 16, FOREST.red)
		egg:band(8, 8, FOREST.tan)
		spots(egg, FOREST.cream, {
			{ 11, 20, 3 },
			{ 13, 140, 2.6 },
			{ 10, 200, 3.2 },
			{ 12, 290, 2.6 },
			{ 15, 80, 2.2 },
			{ 15, 250, 2 },
		})
		-- A little sprout on top.
		egg:fill(0, 17, 0, 0, 18, 0, FOREST.leafDark)
		egg:fill(-2, 19, 0, -1, 19, 0, FOREST.leaf)
		egg:fill(1, 18, 0, 2, 18, 0, FOREST.leaf)
	end,
}

Designs.Bear = {
	name = "Bear Egg",
	hatches = "Bear",
	seed = 14,
	profile = "Round",
	draw = function(egg)
		egg:base(FOREST.brown)
		-- Tummy patch on the front.
		egg:spot(6, 90, 8, FOREST.tan)
		-- Honey dripping over the top.
		egg:band(15, 16, FOREST.honey)
		streaks(egg, FOREST.honey, 11, 7, 14, 14, 3)
		-- Big round ears with light insides.
		sprite(egg, {
			".BB.",
			"BBBB",
			"BBBB",
			".BB.",
		}, -6, 18, { -1, 0 }, { B = { FOREST.brown } }, true)
		sprite(egg, {
			"TT",
			"TT",
		}, -5, 17, { 1 }, { T = { FOREST.tan } }, true)
	end,
}

Designs.MossStag = {
	name = "Moss Stag Egg",
	hatches = "Moss Stag",
	seed = 15,
	draw = function(egg)
		egg:base(FOREST.moss)
		egg:band(1, 3, FOREST.bark)
		zigzag(egg, 4, 1, 7, 1, FOREST.bark)
		blotches(egg, FOREST.mossLight, 0.35, 3, 5, 16)
		blotches(egg, FOREST.deep, 0.18, 9, 4, 14)
		-- Branching antlers.
		local W = { FOREST.antler }
		local M = { FOREST.mossLight }
		local P = { FOREST.pink, NEON }
		local Y = { FOREST.yellow, NEON }
		sprite(egg, {
			"P.....",
			"W..Y..",
			"W..W..",
			".W.W..",
			"..WW.M",
			"...WWW",
			"....W.",
			"....W.",
		}, -6, 24, { -1, 0 }, { W = W, M = M, P = P, Y = Y }, true)
	end,
}

Designs.Cottontail = {
	name = "Cottontail Egg",
	hatches = "Bunny",
	seed = 16,
	draw = function(egg)
		egg:base(FOREST.cotton)
		zigzagFill(egg, 3, 1, 7, false, FOREST.fawn)
	end,
}

Designs.Foxtail = {
	name = "Foxtail Egg",
	hatches = "Fox",
	seed = 17,
	draw = function(egg)
		egg:base(FOREST.fox)
		-- White chest, dark paws.
		zigzagFill(egg, 5, 2, 5, false, FOREST.cotton)
		egg:paint(function(cell)
			if cell.y == 1 then
				return FOREST.barkDark
			end
			return nil
		end)
		-- Little ears with dark tips.
		pairCells(egg, { { -2, 17, 0 } }, FOREST.fox)
		pairCells(egg, { { -2, 18, 0 } }, FOREST.barkDark)
	end,
}

Designs.Treant = {
	name = "Treant Egg",
	hatches = "Treant",
	seed = 18,
	-- Shelved when the Toadstool King took its place and the Treant went to the Golem Egg (decided 27 Nov 2026).
	shelved = "Mythic",
	profile = "Round",
	draw = function(egg)
		egg:base(FOREST.bark)
		-- Bark grooves running up the trunk.
		stripes(egg, 9, 9, FOREST.barkDark, 2, 12)
		-- Glowing knots of sap.
		spots(egg, FOREST.sap, { { 6, 80, 1.6 }, { 9, 200, 1.4 }, { 4, 300, 1.4 } }, NEON)
		-- Roots spreading out at the bottom.
		for _, angle in { 20, 110, 200, 290 } do
			local x, z = egg:outward(2, angle, 0)
			egg:set(x, 2, z, FOREST.barkDark)
			egg:set(x, 3, z, FOREST.bark)
			local fx, fz = egg:outward(1, angle, 1)
			egg:set(fx, 1, fz, FOREST.barkDark)
		end
		-- A leafy crown, with blossoms.
		egg:band(13, 16, FOREST.moss)
		zigzagFill(egg, 11, 1, 6, true, FOREST.moss)
		local crown = { [17] = 4, [18] = 5, [19] = 4, [20] = 2 }
		for y, half in crown do
			for x = -half, half - 1 do
				for z = -half, half - 1 do
					local edgeX = x == -half or x == half - 1
					local edgeZ = z == -half or z == half - 1
					if not (edgeX and edgeZ) then
						local outside = edgeX or edgeZ or y == 20
						local dark = outside and egg:noise(x // 2, y, z // 2, 3) < 0.3
						egg:set(x, y, z, if dark then FOREST.moss else FOREST.leaf)
					end
				end
			end
		end
		cells(egg, { { -5, 18, 1 }, { 4, 18, -2 }, { 1, 19, 3 }, { -3, 19, -4 }, { 0, 20, -2 } }, FOREST.pink)
		egg:light(FOREST.sap, 1.6, 12)
		egg:particles("Sparkles", FOREST.sap, 6)
	end,
}

-- The Toadstool King's egg, a toad's face under a little crown, named the Crowned Toad Egg (decided 27 Nov 2026).
-- Recoloured to match the pet's chunky redraw (decided 2 Dec 2026: "Crowned toad egg should match colors"):
-- olive-brown with a darker brown back and a few dark blotches, hardly any bumps, a cream belly, fierce glowing golden
-- eyes under heavy brows, a gold collar with a glowing jewel, and a small red toadstool on each side, like the pet's
-- on its haunches.
Designs.ToadstoolKing = {
	name = "Crowned Toad Egg",
	hatches = "Toadstool King",
	seed = 19,
	profile = "Round",
	draw = function(egg)
		-- The pet's own colours (PetModels/Forest, ToadstoolKing).
		local SKIN = rgb(116, 112, 60)
		local SKIN_BACK = rgb(86, 78, 42)
		local SKIN_DARK = rgb(70, 62, 34)
		local BLOTCH = rgb(82, 72, 40)
		local BELLY = rgb(228, 208, 152)
		local EYE = rgb(255, 204, 60)
		egg:base(SKIN)
		-- The darker back, away from its face.
		egg:paint(function(cell)
			local a = cell.angle
			if cell.y >= 6 and (a > 165 or a < 15) then
				return SKIN_BACK
			end
			return nil
		end)
		blotches(egg, BLOTCH, 0.14, 5, 2, 15)
		speckle(egg, SKIN_DARK, 0.025, 9, 2, 14)
		egg:spot(5, 90, 8, BELLY)
		egg:paint(function(cell)
			local a = cell.angle
			if cell.y == 10 and a > 52 and a < 128 then
				return FOREST.ink
			elseif cell.y == 11 and ((a > 44 and a <= 52) or (a >= 128 and a < 136)) then
				return FOREST.ink
			elseif cell.y == 7 and a > 50 and a < 130 then
				-- The gold collar across its chest.
				return FOREST.gold
			end
			return nil
		end)
		local jewelX, jewelZ = egg:outward(7, 90, 0)
		egg:set(jewelX, 7, jewelZ, FOREST.glow, NEON)
		for _, angle in { 64, 116 } do
			for layer = 12, 13 do
				local x, z = egg:outward(layer, angle, 0)
				egg:set(x, layer, z, EYE, NEON)
			end
			-- A heavy brow over each eye.
			for _, step in { -8, 0, 8 } do
				local x, z = egg:outward(14, angle + step, 0)
				egg:set(x, 14, z, SKIN_DARK)
			end
		end
		-- A small red toadstool spotted white on each side, like the pet's on its haunches.
		for _, place in { { 7, 200 }, { 7, 340 } } do
			local layer, angle = place[1], place[2]
			local x, z = egg:outward(layer, angle, 0)
			egg:set(x, layer, z, FOREST.cream)
			for out = 0, 1 do
				local cx, cz = egg:outward(layer + 1, angle, out)
				egg:set(cx, layer + 1, cz, if out == 1 and layer % 2 == 1 then FOREST.cream else FOREST.red)
			end
		end
		-- Softly glowing glands behind its eyes.
		spots(egg, FOREST.glow, { { 12, 36, 1.2 }, { 12, 144, 1.2 } }, NEON)
		-- A crown on top: a golden band, its points tipped with glowing jewels, round a glowing toadstool.
		for x = -2, 1 do
			for z = -2, 1 do
				local rim = x == -2 or x == 1 or z == -2 or z == 1
				if rim then
					egg:set(x, 17, z, FOREST.gold)
					if (x + z) % 2 == 0 then
						egg:set(x, 18, z, FOREST.goldDark)
						egg:set(x, 19, z, FOREST.glow, NEON)
					end
				else
					egg:set(x, 17, z, FOREST.cream)
					egg:set(x, 18, z, FOREST.glow, NEON)
				end
			end
		end
		egg:light(FOREST.glow, 1.6, 12)
		egg:particles("Fireflies", FOREST.glow, 6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Desert

Designs.Sandy = {
	name = "Sandy Egg",
	hatches = "Horned Lizard",
	seed = 21,
	draw = function(egg)
		egg:base(DESERT.sand)
		zigzag(egg, 6, 1, 6, 2, DESERT.sandDark)
	end,
}

Designs.Sandstone = {
	name = "Sandstone Egg",
	hatches = "Armadillo",
	seed = 22,
	draw = function(egg)
		egg:base(DESERT.sand)
		egg:band(1, 2, DESERT.clay)
		egg:band(5, 5, DESERT.terracotta)
		egg:band(8, 9, DESERT.peach)
		egg:band(12, 12, DESERT.terracotta)
		egg:band(15, 16, DESERT.clay)
		spots(egg, DESERT.sandDark, { { 3.5, 60, 1.6 }, { 10.5, 200, 1.6 }, { 6.5, 300, 1.4 } })
	end,
}

Designs.Caravan = {
	name = "Caravan Egg",
	hatches = "Camel",
	seed = 23,
	profile = "Round",
	draw = function(egg)
		egg:base(DESERT.camel)
		-- Saddle blanket with a gold zigzag and tassels.
		egg:band(7, 11, DESERT.red)
		egg:band(7, 7, DESERT.teal)
		egg:band(11, 11, DESERT.teal)
		zigzag(egg, 8, 2, 10, 1, DESERT.gold)
		egg:paint(function(cell)
			if cell.y == 6 and cell.facing == "side" and math.floor(cell.angle / 22.5) % 2 == 0 then
				return DESERT.gold
			end
			return nil
		end)
		-- Tuft on top.
		egg:fill(-1, 17, -1, 0, 17, 0, DESERT.amber)
	end,
}

Designs.Scorpion = {
	name = "Scorpion Egg",
	hatches = "Giant Scorpion",
	seed = 24,
	draw = function(egg)
		egg:base(DESERT.amber)
		for _, layer in { 3, 6, 9, 12, 15 } do
			egg:band(layer, layer, DESERT.amberDark)
		end
		-- A segmented tail rising from the back and curling over the top, with a glowing stinger.
		local A = { DESERT.amber }
		local D = { DESERT.amberDark }
		local V = { DESERT.venom, NEON }
		spriteZ(egg, {
			"...DAD..",
			"..A...A.",
			"..D...D.",
			"..A...VV",
			"..D...V.",
			"..A.....",
			"..D.....",
		}, -5, 22, { -1, 0 }, { A = A, D = D, V = V })
		-- Open pincers reaching forward.
		spriteTop(egg, {
			"A.A",
			"AAA",
			".D.",
			".A.",
			".D.",
		}, -6, 9, { 4, 5 }, { A = A, D = D }, true)
	end,
}

Designs.PharaohJackal = {
	name = "Pharaoh Jackal Egg",
	hatches = "Pharaoh Jackal",
	seed = 25,
	draw = function(egg)
		egg:base(DESERT.black)
		-- Striped headdress over the top half.
		stripes(egg, 8, 22.5, DESERT.gold, 9, 16)
		stripes(egg, 8, 22.5, DESERT.lapis, 9, 16, 0, 22.5)
		-- Jewelled collar.
		egg:band(6, 7, DESERT.gold)
		stripes(egg, 12, 10, DESERT.teal, 6, 7)
		-- Tall pointed ears, gold inside.
		local K = { DESERT.black }
		local G = { DESERT.gold }
		sprite(egg, {
			"K..",
			"KK.",
			"KKK",
			"KKK",
			"KKK",
			"KKK",
			".KK",
		}, -5, 22, { -1, 0 }, { K = K }, true)
		sprite(egg, {
			".G.",
			".G.",
			".GG",
			".GG",
		}, -5, 20, { 1 }, { G = G }, true)
	end,
}

Designs.Sphinx = {
	name = "Sphinx Egg",
	hatches = "Sphinx",
	seed = 26,
	draw = function(egg)
		egg:base(DESERT.stone)
		-- Striped headdress, with flaps hanging down either side of the face.
		for layer = 10, 16 do
			egg:band(layer, layer, if layer % 2 == 0 then DESERT.lapis else DESERT.gold)
		end
		egg:paint(function(cell)
			local near = math.min(math.abs(cell.angle - 60), math.abs(cell.angle - 120))
			if cell.facing == "side" and cell.y >= 5 and cell.y <= 9 and near < 14 then
				return if cell.y % 2 == 0 then DESERT.lapis else DESERT.gold
			end
			return nil
		end)
		-- Carved marks on the back.
		spots(egg, DESERT.stoneDark, { { 3, 240, 1.2 }, { 5, 260, 1.2 }, { 4, 300, 1.2 }, { 7, 280, 1.4 } })
		-- Folded stone wings on both sides, pointing back.
		local S = { DESERT.stone }
		local D = { DESERT.stoneDark }
		local wing = {
			"..SSSS",
			".SDDDS",
			"SDDDS.",
			"SDDS..",
			"SDS...",
			"SS....",
		}
		spriteZ(egg, wing, -5, 9, { 6, 7 }, { S = S, D = D })
		spriteZ(egg, wing, -5, 9, { -7, -8 }, { S = S, D = D })
		-- Gold beard under the face.
		egg:fill(-1, 3, 6, 0, 4, 6, DESERT.gold)
		egg:fill(-1, 2, 6, 0, 2, 6, DESERT.lapis)
		-- Crown with a gem.
		egg:fill(-1, 17, -1, 0, 18, 0, DESERT.gold)
		egg:set(0, 19, -1, DESERT.teal, NEON)
		egg:set(-1, 19, -1, DESERT.gold)
	end,
}

Designs.Fennec = {
	name = "Fennec Egg",
	hatches = "Fennec Fox",
	seed = 27,
	draw = function(egg)
		egg:base(DESERT.cream)
		zigzagFill(egg, 10, 2, 6, true, DESERT.ginger)
		-- Big ears painted on its ginger top, cream-rimmed with pink insides (painted, not standing out: since the
		-- Fennec egg became the Desert's Common egg, decided 23 Nov 2026, it is a plain egg like every Common).
		egg:paint(function(cell)
			for _, centre in { 55, 125 } do
				local off = math.abs((cell.angle - centre + 180) % 360 - 180)
				local half = (14.5 - cell.y) * 6
				if cell.y >= 10 and cell.y <= 14 and off < half then
					return if off < half * 0.5 then DESERT.pink else DESERT.cream
				end
			end
			return nil
		end)
	end,
}

Designs.Scarab = {
	name = "Scarab Egg",
	hatches = "Golden Scarab",
	seed = 28,
	draw = function(egg)
		egg:base(DESERT.scarab)
		egg:band(1, 2, DESERT.bronze)
		egg:band(13, 16, DESERT.bronze)
		egg:band(12, 12, DESERT.teal)
		-- The seam between its wing cases, down the back, and a shimmer on the wings.
		egg:paint(function(cell)
			local back = math.abs(cell.angle - 270)
			if cell.facing == "side" and cell.y >= 3 and cell.y <= 11 and back < 10 then
				return DESERT.seam
			end
			return nil
		end)
		spots(egg, DESERT.teal, { { 7, 215, 2 }, { 9, 325, 2 }, { 5, 330, 1.4 }, { 5, 210, 1.4 } })
		-- A curved horn on its head.
		spriteZ(egg, {
			"..H",
			".H.",
			".H.",
			"H..",
		}, 0, 20, { -1, 0 }, { H = { DESERT.bronzeDark } })
		-- Three legs down each side.
		for _, layer in { 4, 6, 8 } do
			pairCells(egg, { { 6, layer, 0 }, { 7, layer - 1, 0 } }, DESERT.bronzeDark)
		end
		egg:light(DESERT.gold, 1.6, 12)
		egg:particles("Sparkles", DESERT.gold, 6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Snow

Designs.Snowball = {
	name = "Snowball Egg",
	hatches = "Snow Hare",
	seed = 31,
	draw = function(egg)
		egg:base(SNOW.snow)
		spots(egg, SNOW.frost, { { 3, 80, 3 }, { 9, 200, 3.4 }, { 12, 20, 2.6 }, { 6, 300, 2.6 } })
	end,
}

Designs.Snowcap = {
	name = "Snowcap Egg",
	hatches = "Arctic Fox",
	seed = 32,
	draw = function(egg)
		egg:base(SNOW.ice)
		egg:band(13, 16, SNOW.snow)
		zigzagFill(egg, 10, 2, 7, true, SNOW.snow)
		spots(egg, SNOW.frost, { { 4, 40, 2 }, { 6, 220, 2 } })
	end,
}

Designs.Knitted = {
	name = "Knitted Egg",
	hatches = "Reindeer",
	seed = 33,
	draw = function(egg)
		egg:base(SNOW.knitCream)
		egg:band(3, 4, SNOW.knitRed)
		egg:band(12, 13, SNOW.knitRed)
		zigzag(egg, 7, 2, 8, 1, SNOW.knitGreen)
		egg:paint(function(cell)
			if (cell.y == 6 or cell.y == 10) and math.floor(cell.angle / 30) % 2 == 0 then
				return SNOW.knitRed
			end
			return nil
		end)
		-- Little antler nubs.
		pairCells(egg, { { -2, 17, 0 }, { -2, 18, 0 }, { -3, 19, 0 }, { -1, 19, 0 } }, SNOW.brown)
	end,
}

Designs.Mammoth = {
	name = "Mammoth Egg",
	hatches = "Woolly Mammoth",
	seed = 34,
	profile = "Round",
	draw = function(egg)
		egg:base(SNOW.brown)
		streaks(egg, SNOW.brownDark, 14, 4, 4, 15, 4)
		-- Snow on its head.
		egg:band(16, 16, SNOW.snow)
		streaks(egg, SNOW.snow, 10, 8, 15, 15, 2)
		-- A trunk down the front, between big curved tusks.
		local B = { SNOW.brown }
		spriteZ(egg, {
			"B..",
			"B..",
			"B..",
			"B..",
			"BB.",
			".BB",
		}, 6, 10, { -1, 0 }, { B = B })
		local tusk =
			{ { -3, 7, 6 }, { -3, 6, 7 }, { -4, 6, 8 }, { -5, 7, 8 }, { -5, 8, 8 }, { -5, 9, 7 }, { -6, 10, 7 } }
		pairCells(egg, tusk, SNOW.ivory)
		pairCells(egg, { { -2, 7, 6 }, { -3, 7, 7 }, { -4, 7, 8 } }, SNOW.ivory)
		egg:light(SNOW.glow, 1.6, 12)
		egg:particles("Snow", SNOW.snow, 8)
	end,
}

Designs.Sabertooth = {
	name = "Sabertooth Egg",
	hatches = "Sabertooth Cat",
	seed = 35,
	draw = function(egg)
		egg:base(SNOW.pale)
		-- Wavy tiger stripes round the sides and back; the face stays clear.
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.y < 3 or cell.y > 14 then
				return nil
			end
			if cell.angle > 55 and cell.angle < 125 then
				return nil
			end
			local wobble = wave(cell.y, 90) * 10
			if (cell.angle + wobble) % 40 < 11 then
				return SNOW.slate
			end
			return nil
		end)
		-- Stripes over the brow.
		egg:paint(function(cell)
			if cell.y >= 13 and cell.y <= 15 and cell.angle > 60 and cell.angle < 120 then
				local column = math.floor(cell.angle / 12)
				if column % 2 == 0 then
					return SNOW.slate
				end
			end
			return nil
		end)
		-- Pointed ears with dark tips.
		sprite(egg, {
			"D..",
			"PP.",
			"PPP",
		}, -4, 18, { -1, 0 }, { P = { SNOW.pale }, D = { SNOW.slate } }, true)
		-- Long sabre fangs on the front.
		local F = { SNOW.ivory }
		spriteZ(egg, {
			"F",
			"F",
			"F",
			"F",
			"F",
		}, 6, 8, { -3, 2 }, { F = F })
		egg:set(-3, 3, 6, SNOW.ivory)
		egg:set(2, 3, 6, SNOW.ivory)
		-- Ice-blue collar.
		egg:band(2, 2, SNOW.ice)
	end,
}

Designs.Yeti = {
	name = "Yeti Egg",
	hatches = "Yeti",
	seed = 36,
	profile = "Round",
	draw = function(egg)
		egg:base(SNOW.snow)
		streaks(egg, SNOW.frost, 16, 5, 5, 16, 4)
		-- A shaggy fringe around the bottom.
		egg:paint(function(cell)
			if cell.y == 4 and cell.facing == "side" and math.floor(cell.angle / 20) % 2 == 0 then
				return SNOW.frost
			end
			return nil
		end)
		-- Blue face patch.
		egg:spot(9, 90, 6.5, SNOW.iceDeep)
		egg:spot(9.5, 90, 3.5, SNOW.ice)
		-- Curling ice horns.
		local I = { SNOW.crystal, GLASS, 0.15 }
		local B = { SNOW.iceDeep }
		sprite(egg, {
			"II...",
			"I....",
			"I..B.",
			".IIB.",
			"...BB",
		}, -7, 19, { -1, 0 }, { I = I, B = B }, true)
	end,
}

Designs.FrostDragon = {
	name = "Frost Dragon Egg",
	hatches = "Frost Dragon",
	seed = 37,
	shelved = "Secret",
	profile = "Pointy",
	draw = function(egg)
		egg:base(SNOW.ice)
		-- Scales: staggered diamonds of a deeper blue.
		egg:paint(function(cell)
			if cell.facing ~= "side" then
				return nil
			end
			local row = cell.y // 2
			local column = math.floor((cell.angle + (row % 2) * 15) / 30)
			if cell.y % 2 == 0 and column % 2 == 0 then
				return SNOW.iceDeep
			end
			return nil
		end)
		egg:band(1, 2, SNOW.navy)
		-- Glowing frost veins.
		crack(egg, { { 2, 40 }, { 6, 70 }, { 9, 50 }, { 13, 80 } }, SNOW.glow, NEON, 0.55)
		crack(egg, { { 3, 220 }, { 7, 250 }, { 11, 230 } }, SNOW.glow, NEON, 0.55)
		-- Ice crystals along its back.
		local C = { SNOW.crystal, GLASS, 0.2 }
		for _, layer in { 4, 7, 10 } do
			local x, z = egg:outward(layer, 270, 0)
			egg:set(x, layer, z, C[1], C[2], C[3])
			egg:set(x, layer + 1, z, C[1], C[2], C[3])
			egg:set(x, layer, z - 1, C[1], C[2], C[3])
		end
		-- Swept-back crystal horns.
		sprite(egg, {
			"C.....",
			"CC....",
			".C....",
			".CC...",
			"..CCC.",
		}, -6, 21, { 0 }, { C = C }, true)
	end,
}

Designs.AuroraOwl = {
	name = "Aurora Owl Egg",
	hatches = "Aurora Owl",
	seed = 38,
	profile = "Round",
	draw = function(egg)
		egg:base(SNOW.night)
		-- Northern lights rippling round it.
		zigzag(egg, 8, 1, 4, 1, SNOW.auroraGreen, NEON)
		zigzag(egg, 10, 1, 4, 1, SNOW.auroraTeal, NEON)
		zigzag(egg, 12, 1, 4, 1, SNOW.auroraViolet, NEON)
		-- Pale feathered chest on the front.
		egg:paint(function(cell)
			if cell.facing == "side" and cell.y >= 2 and cell.y <= 7 and cell.angle > 60 and cell.angle < 120 then
				if cell.y % 3 == 0 and math.floor(cell.angle / 12) % 2 == 0 then
					return SNOW.chestMark
				end
				return SNOW.chest
			end
			return nil
		end)
		-- Feather tufts on top.
		sprite(egg, {
			"A..",
			"NN.",
			".NN",
		}, -4, 19, { -1, 0 }, { N = { SNOW.nightWing }, A = { SNOW.auroraTeal, NEON } }, true)
		-- Wings folded at its sides.
		local wing = {
			"..WWWW",
			".WFFFW",
			"WFFFW.",
			"WFFW..",
			"WFW...",
			"AW....",
			"A.....",
		}
		local key = { W = { SNOW.nightWing }, F = { SNOW.feather }, A = { SNOW.auroraTeal, NEON } }
		spriteZ(egg, wing, -5, 10, { 6 }, key)
		spriteZ(egg, wing, -5, 10, { -7 }, key)
		egg:light(SNOW.auroraTeal, 1.8, 13)
		egg:particles("Sparkles", SNOW.auroraGreen, 6)
	end,
}

Designs.FrostWolf = {
	name = "Frost Wolf Egg",
	hatches = "Frost Wolf",
	seed = 39,
	draw = function(egg)
		egg:base(SNOW.wolf)
		-- Dark saddle down its back, pale chest on the front.
		egg:paint(function(cell)
			if cell.facing == "side" and cell.y >= 4 and cell.y <= 14 and cell.angle > 200 and cell.angle < 340 then
				return SNOW.wolfDark
			end
			return nil
		end)
		egg:spot(6, 90, 7, SNOW.snow)
		-- A mane of ice crystals round its neck.
		for angle = 22.5, 360, 45 do
			local x, z = egg:outward(12, angle, 0)
			egg:set(x, 12, z, SNOW.crystal, GLASS, 0.15)
			egg:set(x, 13, z, SNOW.crystal, GLASS, 0.15)
		end
		-- Tall pointed ears, pale inside.
		sprite(egg, {
			"W..",
			"WW.",
			"WWW",
			"WWW",
			".WW",
		}, -4, 20, { -1, 0 }, { W = { SNOW.wolf } }, true)
		pairCells(egg, { { -3, 17, 1 }, { -3, 18, 1 } }, SNOW.snow)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Jungle

-- A staircase of cells in the z/y plane at the given xs, from (y, z) stepping `dy` up and `dz` forward each step,
-- `count` steps: a horn, a stem or a neck, every cell sharing a face with the last.
local function stair(
	egg: Egg,
	xs: { number },
	y: number,
	z: number,
	dy: number,
	dz: number,
	count: number,
	color: Color,
	material: string?
)
	for _ = 1, count do
		for _, x in xs do
			egg:set(x, y, z, color, material)
		end
		if dy ~= 0 then
			y += dy
			for _, x in xs do
				egg:set(x, y, z, color, material)
			end
		end
		z += dz
	end
	return y, z
end

Designs.DartFrog = {
	name = "Dart Frog Egg",
	hatches = "Poison Dart Frog",
	seed = 61,
	profile = "Round",
	draw = function(egg)
		egg:base(JUNGLE.frog)
		egg:band(1, 1, JUNGLE.frogDark)
		-- Black blotches, as on the frog's back.
		spots(egg, JUNGLE.frogBlack, {
			{ 3, 30, 2 },
			{ 4, 160, 2.2 },
			{ 6, 250, 2.6 },
			{ 8, 340, 2.2 },
			{ 9, 120, 2 },
			{ 11, 210, 2.4 },
			{ 12, 20, 1.8 },
			{ 13, 300, 1.8 },
		})
		-- Bulging eyes peeping over the top at the front.
		for _, angle in { 62, 118 } do
			local x, z = egg:outward(14, angle, 0)
			egg:set(x, 14, z, JUNGLE.frogBlack)
			egg:set(x, 15, z, JUNGLE.frogBlack)
		end
	end,
}

Designs.Leafcutter = {
	name = "Leafcutter Egg",
	hatches = "Giant Leafcutter Ant",
	seed = 63,
	draw = function(egg)
		egg:base(JUNGLE.ant)
		-- Head, thorax and abdomen: dark joins between them, and a gloss down the back.
		egg:band(5, 5, JUNGLE.antDark)
		egg:band(10, 10, JUNGLE.antDark)
		stripes(egg, 1, 14, JUNGLE.antLight, 2, 14, 0, 262)
		-- The leaf it carries, held up over its head.
		local L, V = { JUNGLE.leaf }, { JUNGLE.leafDark }
		sprite(egg, {
			"..LL..",
			".LLLL.",
			"LLVLLL",
			".LVLL.",
			"..V...",
		}, -3, 21, { 0 }, { L = L, V = V })
	end,
}

Designs.Centipede = {
	name = "Centipede Egg",
	hatches = "Giant Centipede",
	seed = 64,
	profile = "Pointy",
	draw = function(egg)
		egg:base(JUNGLE.centipede)
		-- A segment every two layers, ringed in red.
		for layer = 2, 15, 2 do
			egg:band(layer, layer, JUNGLE.centStripe)
		end
		-- Legs: a pair of orange claws out of every segment, alternating forward and back.
		for layer = 3, 13, 2 do
			local swing = if layer % 4 == 1 then 15 else -15
			for _, angle in { 0 + swing, 180 - swing } do
				local x, z = egg:outward(layer, angle, 0)
				egg:set(x, layer, z, JUNGLE.centLeg)
				local fx, fz = egg:outward(layer, angle, 1)
				egg:set(fx, layer, fz, JUNGLE.centLeg)
				egg:set(fx, layer - 1, fz, JUNGLE.centLeg)
			end
		end
		-- Long antennae curling up off the top.
		pairCells(egg, { { -1, 17, 0 }, { -1, 18, 0 }, { -2, 18, 0 }, { -2, 19, 0 }, { -2, 19, 1 } }, JUNGLE.centLeg)
		-- Venom fangs at the front.
		for _, angle in { 78, 102 } do
			local x, z = egg:outward(4, angle, 0)
			egg:set(x, 4, z, JUNGLE.centLeg)
			egg:set(x, 3, z, JUNGLE.centLeg)
		end
	end,
}

Designs.Hercules = {
	name = "Hercules Egg",
	hatches = "Hercules Beetle",
	seed = 65,
	profile = "Round",
	draw = function(egg)
		egg:base(JUNGLE.beetle)
		-- Olive-gold wing cases over the back, split down the middle, freckled dark.
		egg:paint(function(cell)
			if cell.y >= 6 and (cell.angle > 150 or cell.angle < 30) then
				return JUNGLE.hercShell
			end
			return nil
		end)
		speckle(egg, JUNGLE.beetle, 0.12, 7, 7, 15)
		stripes(egg, 1, 8, JUNGLE.beetle, 6, 16, 0, 266)
		-- The great horn sweeping forward and up from the top, glowing at its tip, and a short one under it.
		local y, z = stair(egg, { -1, 0 }, 16, -1, 1, 1, 5, JUNGLE.horn)
		egg:set(-1, y, z, JUNGLE.jadeGlow, NEON)
		egg:set(0, y, z, JUNGLE.jadeGlow, NEON)
		local _, fz = egg:outward(10, 90, 0)
		stair(egg, { -1, 0 }, 10, fz, 1, 1, 2, JUNGLE.horn)
	end,
}

Designs.Anaconda = {
	name = "Anaconda Egg",
	hatches = "Titan Anaconda",
	seed = 67,
	draw = function(egg)
		egg:base(JUNGLE.anaconda)
		-- Big black ovals down its sides, a pale banded belly up the front.
		spots(egg, JUNGLE.anaSpot, {
			{ 3, 10, 2.4 },
			{ 4, 200, 2.8 },
			{ 6, 300, 2.6 },
			{ 8, 20, 2.6 },
			{ 9, 230, 2.4 },
			{ 11, 330, 2.2 },
			{ 12, 170, 2.2 },
			{ 14, 260, 2 },
		})
		egg:paint(function(cell)
			if cell.angle > 65 and cell.angle < 115 and cell.y >= 2 and cell.y <= 13 then
				return if cell.y % 2 == 0 then JUNGLE.anaBelly else JUNGLE.anaBellyDark
			end
			return nil
		end)
		-- A coil round the top, and the head rearing up out of it, tongue out.
		egg:band(15, 16, JUNGLE.anaSpot)
		local y, z = stair(egg, { -1, 0 }, 17, 0, 1, 1, 2, JUNGLE.anaconda)
		egg:fill(-2, y, z, 1, y, z + 1, JUNGLE.anaconda)
		pairCells(egg, { { -2, y + 1, z + 1 } }, JUNGLE.anaEye)
		egg:set(-1, y, z + 2, JUNGLE.tongue)
		egg:set(-1, y, z + 3, JUNGLE.tongue)
	end,
}

Designs.Mantis = {
	name = "Mantis Egg",
	hatches = "Mantis Empress",
	seed = 70,
	draw = function(egg)
		-- Layers of orchid petals, pink and white.
		egg:base(JUNGLE.orchid)
		for layer = 2, 14, 4 do
			zigzag(egg, layer, 2, 6, 1, JUNGLE.orchidLight)
		end
		zigzagFill(egg, 3, 1, 6, false, JUNGLE.orchidDeep)
		-- Folded scythe arms down the front, green with pale spines.
		for _, x in { -3, 2 } do
			local _, z = egg:outward(11, if x < 0 then 112 else 68, 0)
			egg:fill(x, 8, z, x, 11, z, JUNGLE.mantisGreen)
			egg:set(x, 8, z + 1, JUNGLE.mantisGreen)
			egg:set(x, 9, z + 1, JUNGLE.white)
		end
		-- A triangular head with big green eyes and a little crown, on top.
		egg:fill(-2, 17, -1, 1, 17, 0, JUNGLE.mantisGreen)
		pairCells(egg, { { -3, 17, -1 }, { -3, 17, 0 } }, JUNGLE.mantisEye)
		egg:fill(-1, 18, -1, 0, 18, 0, JUNGLE.mantisGreen)
		pairCells(egg, { { -1, 19, -1 } }, JUNGLE.gold)
		pairCells(egg, { { -1, 19, 0 } }, JUNGLE.orchidGlow, NEON)
	end,
}

Designs.VineHydra = {
	name = "Vine Hydra Egg",
	hatches = "Vine Hydra",
	seed = 71,
	profile = "Pointy",
	draw = function(egg)
		egg:base(JUNGLE.root)
		blotches(egg, JUNGLE.rootDark, 0.25, 9, 1, 16)
		-- Thorny vines winding up round it, and glowing seed pods.
		stripes(egg, 3, 16, JUNGLE.vine, 1, 15, 22)
		spots(egg, JUNGLE.seedGlow, { { 4, 60, 1.6 }, { 7, 190, 1.8 }, { 10, 310, 1.6 }, { 12, 100, 1.4 } }, NEON)
		-- Three flytrap heads rising off the top, jaws open on red, edged with white spines.
		for _, head in { { -1, 0 }, { -3, -2 }, { 1, -2 } } do
			local x, z = head[1], head[2]
			egg:fill(x, 17, z, x, 18, z, JUNGLE.vine)
			egg:set(x, 19, z, JUNGLE.trapRed)
			egg:set(x - 1, 19, z, JUNGLE.trap)
			egg:set(x + 1, 19, z, JUNGLE.trap)
			egg:set(x - 1, 20, z, JUNGLE.white)
			egg:set(x + 1, 20, z, JUNGLE.white)
		end
		egg:fill(-3, 17, -2, 1, 17, -2, JUNGLE.vine)
	end,
}

Designs.JadeGuardian = {
	name = "Jade Guardian Egg",
	hatches = "Jade Temple Guardian",
	seed = 72,
	-- Shelved when its pet moved to the Golem Egg (decided 26 Nov 2026).
	shelved = "Eternal",
	profile = "Round",
	draw = function(egg)
		egg:base(JUNGLE.jade)
		blotches(egg, JUNGLE.jadeDark, 0.18, 11, 1, 16)
		-- Carved gold bands, and vines hanging down it.
		egg:band(4, 4, JUNGLE.gold)
		egg:band(14, 14, JUNGLE.gold)
		streaks(egg, JUNGLE.vine, 8, 13, 9, 13, 5)
		-- A carved stone face at the front: glowing eyes, a square mouth.
		for _, angle in { 74, 106 } do
			local x, z = egg:outward(11, angle, 0)
			egg:set(x, 11, z, JUNGLE.jadeGlow, NEON)
		end
		egg:paint(function(cell)
			if cell.angle > 80 and cell.angle < 100 and cell.y >= 7 and cell.y <= 8 then
				return JUNGLE.jadeDark
			end
			return nil
		end)
		-- A stepped temple headdress, gold and jade, with a plume of glowing feathers.
		egg:fill(-3, 17, -3, 2, 17, 2, JUNGLE.gold)
		egg:fill(-2, 18, -2, 1, 18, 1, JUNGLE.jade)
		egg:fill(-1, 19, -1, 0, 19, 0, JUNGLE.gold)
		for _, x in { -2, -1, 0, 1 } do
			egg:set(x, 19, 1, JUNGLE.jadeGlow, NEON)
			egg:set(x, 20, 1, JUNGLE.jadeGlow, NEON)
		end
		egg:set(-1, 21, 1, JUNGLE.gold)
		egg:set(0, 21, 1, JUNGLE.gold)
	end,
}

Designs.EclipseJaguar = {
	name = "Eclipse Jaguar Egg",
	hatches = "Eclipse Jaguar",
	seed = 73,
	profile = "Round",
	draw = function(egg)
		-- A black jaguar's coat with a blue sheen on top, spotted with rosettes glowing gold round jade hearts.
		egg:base(JUNGLE.jaguar)
		egg:band(14, 16, JUNGLE.jaguarTop)
		local rosettes = {
			{ 6, 20, 2 },
			{ 9, 160, 2 },
			{ 7, 215, 2 },
			{ 11, 250, 2 },
			{ 6, 300, 2 },
			{ 10, 340, 2 },
			{ 13, 200, 2 },
			{ 12, 20, 2 },
		}
		spots(egg, JUNGLE.gold, rosettes, NEON)
		local hearts = {}
		for _, r in rosettes do
			table.insert(hearts, { r[1], r[2], 1 })
		end
		spots(egg, JUNGLE.jade, hearts, NEON)
		-- A gold collar hung with jade gems, and gold-and-jade eyes over a gold diadem.
		egg:band(4, 4, JUNGLE.gold)
		for _, angle in { 50, 90, 130 } do
			local x, z = egg:outward(3, angle, 0)
			egg:set(x, 3, z, JUNGLE.jadeGlow, NEON)
		end
		for _, angle in { 70, 110 } do
			local x, z = egg:outward(11, angle, 0)
			egg:set(x, 11, z, JUNGLE.sun, NEON)
		end
		egg:paint(function(cell)
			if cell.y == 13 and cell.angle > 62 and cell.angle < 118 then
				return JUNGLE.gold
			end
			return nil
		end)
		-- Round ears.
		pairCells(egg, { { -2, 17, 0 }, { -3, 17, 0 } }, JUNGLE.jaguar)
		pairCells(egg, { { -2, 18, 0 } }, JUNGLE.gold)
		-- The eclipse rising behind its head: a black sun in a blazing ring of gold, rays bursting from it.
		local G = { JUNGLE.sun, NEON }
		local D = { JUNGLE.jaguar }
		local R = { JUNGLE.gold, NEON }
		sprite(egg, {
			"R..GGGG..R",
			".GGDDDDGG.",
			".GDDDDDDG.",
			"RGDDDDDDGR",
			".GDDDDDDG.",
			".GGDDDDGG.",
			"...GGGG...",
		}, -5, 23, { -1 }, { G = G, D = D, R = R })
		egg:light(JUNGLE.sun, 2.4, 16)
		egg:particles("Sparkles", JUNGLE.sun, 12)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Ocean

Designs.Seafoam = {
	name = "Seafoam Egg",
	hatches = "Hermit Crab",
	seed = 41,
	shelved = "Common",
	draw = function(egg)
		egg:base(OCEAN.aqua)
		zigzagFill(egg, 2, 2, 8, false, OCEAN.foam)
	end,
}

Designs.Turtle = {
	name = "Turtle Egg",
	hatches = "Sea Turtle",
	seed = 42,
	draw = function(egg)
		egg:base(OCEAN.turtle)
		egg:band(1, 2, OCEAN.shellCream)
		-- Shell plates: rings with staggered seams.
		for _, layer in { 3, 7, 11, 15 } do
			egg:band(layer, layer, OCEAN.turtleDark)
		end
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.y < 3 then
				return nil
			end
			local row = (cell.y - 3) // 4
			if (cell.angle + row * 30) % 60 < 9 then
				return OCEAN.turtleDark
			end
			return nil
		end)
	end,
}

Designs.Dolphin = {
	name = "Dolphin Egg",
	hatches = "Dolphin",
	seed = 43,
	draw = function(egg)
		egg:base(OCEAN.dolphin)
		-- Pale belly down the front.
		egg:paint(function(cell)
			if cell.y >= 2 and cell.y <= 11 and cell.angle > 35 and cell.angle < 145 then
				return OCEAN.belly
			end
			return nil
		end)
		-- A wave across the back.
		zigzag(egg, 4, 1, 5, 1, OCEAN.foam)
		-- Dorsal fin on the back.
		spriteZ(egg, {
			"F..",
			"FF.",
			"FFF",
			".FF",
		}, -9, 9, { -1, 0 }, { F = { OCEAN.dolphin } })
	end,
}

Designs.Manta = {
	name = "Manta Egg",
	hatches = "Manta Ray",
	seed = 44,
	draw = function(egg)
		egg:base(OCEAN.navy)
		egg:paint(function(cell)
			if cell.angle > 30 and cell.angle < 150 and cell.y <= 13 then
				return OCEAN.belly
			end
			return nil
		end)
		spots(egg, OCEAN.spot, { { 5, 240, 1.8 }, { 8, 280, 2 }, { 11, 250, 1.8 }, { 7, 320, 1.6 }, { 10, 200, 1.6 } })
		-- Wide wing fins on both sides.
		local N = { OCEAN.navy }
		sprite(egg, {
			"N.",
			"NN",
			"NN",
			"NN",
			".N",
		}, -8, 11, { -1, 0 }, { N = N }, true)
		-- Curled head fins on top.
		pairCells(egg, { { -2, 17, -1 }, { -2, 18, -1 }, { -1, 18, -1 } }, OCEAN.navy)
	end,
}

Designs.Narwhal = {
	name = "Narwhal Egg",
	hatches = "Narwhal",
	seed = 45,
	draw = function(egg)
		egg:base(OCEAN.slate)
		blotches(egg, OCEAN.slateDark, 0.22, 5, 6, 16)
		egg:band(1, 4, OCEAN.belly)
		zigzag(egg, 5, 1, 6, 1, OCEAN.belly)
		-- A long spiral tusk.
		for y = 17, 20 do
			egg:fill(-1, y, -1, 0, y, 0, OCEAN.ivory)
			local turn = (y - 17) % 4
			local spiral = ({ { -1, -1 }, { 0, -1 }, { 0, 0 }, { -1, 0 } })[turn + 1]
			egg:set(spiral[1], y, spiral[2], OCEAN.ivoryDark)
		end
		for y = 21, 24 do
			egg:set(0, y, 0, if y % 2 == 0 then OCEAN.ivory else OCEAN.ivoryDark)
		end
	end,
}

Designs.Kraken = {
	name = "Kraken Egg",
	hatches = "Kraken",
	seed = 46,
	profile = "Round",
	draw = function(egg)
		egg:base(OCEAN.purple)
		-- Tentacles wrapping round in a spiral, with suckers.
		stripes(egg, 3, 36, OCEAN.magenta, 1, 15, 14)
		stripes(egg, 3, 10, OCEAN.sucker, 2, 14, 14, 13)
		-- Four tentacles curling off the top.
		local T = { OCEAN.magenta }
		local P = { OCEAN.sucker }
		local curl = {
			".TT..",
			"T..T.",
			"P..T.",
			"...TT",
		}
		sprite(egg, curl, -5, 20, { 0 }, { T = T, P = P }, true)
		spriteZ(egg, curl, -5, 20, { -1 }, { T = T, P = P })
		spriteZ(egg, {
			"..TT.",
			".T..T",
			".T..P",
			"TT...",
		}, 0, 20, { -1 }, { T = T, P = P })
	end,
}

Designs.Abyss = {
	name = "Abyss Egg",
	hatches = "Leviathan",
	seed = 47,
	profile = "Pointy",
	draw = function(egg)
		egg:base(OCEAN.abyss)
		egg:paint(function(cell)
			if cell.facing == "side" and cell.y % 3 == 0 and math.floor(cell.angle / 30) % 2 == 0 then
				return OCEAN.abyssScale
			end
			return nil
		end)
		-- Glowing lights in rows, like a deep-sea fish.
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.y % 2 ~= 0 or cell.y < 3 or cell.y > 13 then
				return nil
			end
			for _, line in { 0, 120, 240 } do
				local d = math.abs((cell.angle - line + 180) % 360 - 180)
				if d < 8 then
					return OCEAN.biolume, NEON
				end
			end
			return nil
		end)
		-- A see-through fin crest over the top.
		local F = { OCEAN.finGlass, GLASS, 0.3 }
		local R = { OCEAN.biolume, NEON }
		sprite(egg, {
			"....F",
			"...FR",
			"..FFR",
			".FFR.",
			"FFR..",
		}, -4, 21, { 0 }, { F = F, R = R }, true)
		egg:particles("Bubbles", OCEAN.biolume, 6)
		egg:light(OCEAN.biolume, 2, 14)
	end,
}

Designs.GreatShark = {
	name = "Great Shark Egg",
	hatches = "Great Shark",
	seed = 50,
	draw = function(egg)
		egg:base(OCEAN.shark)
		-- A jagged white underside, a grin full of teeth on the front, gill slits, and a tall fin on its back.
		zigzagFill(egg, 5, 2, 7, false, OCEAN.sharkBelly)
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.angle < 55 or cell.angle > 125 then
				return nil
			end
			if cell.y == 6 then
				return OCEAN.sharkMouth
			elseif cell.y == 7 then
				return if math.floor(cell.angle / 8) % 2 == 0 then OCEAN.sharkBelly else OCEAN.sharkMouth
			end
			return nil
		end)
		spots(egg, rgb(20, 22, 28), { { 10, 62, 1.2 }, { 10, 118, 1.2 } })
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.y < 7 or cell.y > 10 then
				return nil
			end
			for _, line in { 25, 35, 145, 155 } do
				if math.abs(cell.angle - line) < 3 then
					return OCEAN.sharkDark
				end
			end
			return nil
		end)
		spriteZ(egg, {
			"F...",
			"FF..",
			"FFF.",
			".FFF",
			"..FF",
		}, -9, 13, { -1, 0 }, { F = { OCEAN.sharkDark } })
		pairCells(egg, { { 6, 6, 0 }, { 6, 5, 1 }, { 7, 5, 1 }, { 7, 4, 2 } }, OCEAN.shark)
	end,
}

Designs.KingCrab = {
	name = "King Crab Egg",
	hatches = "King Crab",
	seed = 48,
	shelved = "Epic",
	profile = "Round",
	draw = function(egg)
		egg:base(OCEAN.crab)
		egg:band(1, 3, OCEAN.crabBelly)
		zigzag(egg, 4, 1, 8, 1, OCEAN.crabBelly)
		-- Knobbly shell.
		spots(egg, OCEAN.crabDark, {
			{ 8, 30, 1.6 },
			{ 11, 150, 1.6 },
			{ 9, 250, 1.8 },
			{ 13, 320, 1.4 },
			{ 12, 60, 1.4 },
			{ 7, 200, 1.6 },
		})
		-- Big claws reaching forward.
		spriteTop(egg, {
			"CC.C",
			"CCCC",
			".CC.",
			"..C.",
			"..C.",
			"..C.",
		}, -6, 10, { 6, 7 }, { C = { OCEAN.crab } }, true)
		-- Eyes on stalks.
		pairCells(egg, { { -2, 17, 0 }, { -2, 18, 0 } }, OCEAN.crab)
		pairCells(egg, { { -2, 19, 0 } }, OCEAN.crabEye)
		-- Legs down the sides.
		for _, layer in { 4, 6, 8 } do
			pairCells(egg, { { 6, layer, -1 }, { 7, layer - 1, -1 } }, OCEAN.crabDark)
		end
	end,
}

Designs.Hippocampus = {
	name = "Hippocampus Egg",
	hatches = "Hippocampus",
	seed = 49,
	profile = "Pointy",
	draw = function(egg)
		egg:base(OCEAN.seahorse)
		-- Ridged rings, like a sea horse.
		for layer = 3, 13, 2 do
			egg:band(layer, layer, OCEAN.seahorseDark)
		end
		-- Pale, ridged belly down the front.
		egg:paint(function(cell)
			local front = cell.angle > 60 and cell.angle < 120
			if cell.facing == "side" and cell.y >= 2 and cell.y <= 10 and front and cell.y % 2 == 0 then
				return OCEAN.seahorseBelly
			end
			return nil
		end)
		-- A long horse-like snout, and a little crown of spikes on its head.
		egg:fill(-1, 12, 4, 0, 13, 4, OCEAN.seahorse)
		egg:fill(-1, 12, 5, 0, 12, 7, OCEAN.seahorse)
		egg:fill(-1, 12, 8, 0, 12, 8, OCEAN.seahorseDark)
		cells(
			egg,
			{ { -1, 17, 0 }, { 0, 17, 0 }, { -1, 18, 0 }, { 0, 18, -1 }, { -2, 16, 0 }, { 1, 16, -1 } },
			OCEAN.biolume
		)
		-- A see-through fin mane down the back of its head, with glowing ribs.
		for y = 9, 17 do
			local back = -math.floor(egg:halfWidth(y)) - 1
			for _, x in { -1, 0 } do
				egg:set(x, y, back, OCEAN.biolume, NEON)
				egg:set(x, y, back - 1, OCEAN.finGlass, GLASS, 0.3)
				if y % 2 == 1 then
					egg:set(x, y, back - 2, OCEAN.finGlass, GLASS, 0.3)
				end
			end
		end
		-- A tail curled up under it.
		spriteZ(egg, {
			".TT.",
			"T..T",
			"T.T.",
			".T..",
		}, -2, 0, { -1, 0 }, { T = { OCEAN.seahorseDark } })
		egg:light(OCEAN.biolume, 1.6, 12)
		egg:particles("Bubbles", OCEAN.foam, 6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Volcano

Designs.Ash = {
	name = "Ash Egg",
	hatches = "Fire Salamander",
	seed = 51,
	shelved = "Common",
	draw = function(egg)
		egg:base(VOLCANO.ash)
		spots(egg, VOLCANO.ember, { { 4, 120, 2 }, { 9, 300, 2.4 }, { 12, 60, 1.8 } })
	end,
}

Designs.MagmaToad = {
	name = "Magma Toad Egg",
	hatches = "Magma Toad",
	seed = 52,
	shelved = "Uncommon",
	profile = "Round",
	draw = function(egg)
		egg:base(VOLCANO.toad)
		egg:band(1, 3, VOLCANO.toadBelly)
		-- Raised warts.
		for index, place in { { 5, 30 }, { 8, 95 }, { 11, 160 }, { 6, 210 }, { 9, 280 }, { 13, 340 }, { 12, 60 } } do
			local x, z = egg:outward(place[1], place[2], 0)
			egg:set(x, place[1], z, VOLCANO.wart)
			if index % 2 == 0 then
				egg:set(x, place[1] + 1, z, VOLCANO.wart)
			end
		end
	end,
}

Designs.Obsidian = {
	name = "Obsidian Egg",
	hatches = "Obsidian Goat",
	seed = 53,
	draw = function(egg)
		egg:base(VOLCANO.obsidian, GLASS)
		spots(egg, VOLCANO.shard, { { 5, 40, 2.6 }, { 10, 160, 3 }, { 7, 260, 2.4 }, { 13, 320, 2 } }, GLASS)
		-- Curled goat horns.
		local H = { VOLCANO.horn }
		sprite(egg, {
			".HH..",
			"H..H.",
			"H....",
			".H...",
		}, -5, 20, { 0 }, { H = H }, true)
		pairCells(egg, { { -2, 17, 0 }, { -3, 17, 0 } }, VOLCANO.horn)
	end,
}

Designs.CinderBoar = {
	name = "Cinder Boar Egg",
	hatches = "Cinder Boar",
	seed = 54,
	-- Shelved with its pet when the Blaze Stallion took its place (decided 26 Nov 2026).
	shelved = "Epic",
	profile = "Round",
	draw = function(egg)
		egg:base(VOLCANO.boar)
		speckle(egg, VOLCANO.ember, 0.05, 3, 2, 12)
		-- A glowing bristle ridge down its back.
		for layer = 5, 16 do
			local x, z = egg:outward(layer, 270, 0)
			egg:set(x, layer, z, if layer % 2 == 0 then VOLCANO.lava else VOLCANO.lavaHot, NEON)
			if layer % 2 == 0 and layer < 15 then
				egg:set(x, layer, z - 1, VOLCANO.lava, NEON)
			end
		end
		-- Snout with nostrils, and tusks curling up beside it.
		egg:fill(-2, 6, 6, 1, 8, 6, VOLCANO.snout)
		egg:set(-1, 7, 7, VOLCANO.boar)
		egg:set(0, 7, 7, VOLCANO.boar)
		egg:fill(-2, 6, 7, -2, 8, 7, VOLCANO.snout)
		egg:fill(1, 6, 7, 1, 8, 7, VOLCANO.snout)
		egg:fill(-1, 6, 7, 0, 6, 7, VOLCANO.snout)
		egg:fill(-1, 8, 7, 0, 8, 7, VOLCANO.snout)
		pairCells(egg, { { -4, 6, 6 }, { -4, 7, 7 }, { -5, 8, 7 }, { -5, 9, 7 } }, VOLCANO.tusk)
	end,
}

Designs.BlazeStallion = {
	name = "Blaze Stallion Egg",
	hatches = "Blaze Stallion",
	seed = 63,
	profile = "Pointy",
	draw = function(egg)
		egg:base(VOLCANO.charcoal)
		speckle(egg, VOLCANO.dragonScale, 0.1, 7, 2, 14)
		-- A white-hot blaze down its face, glowing eyes either side of it, nostrils of fire.
		egg:paint(function(cell)
			if cell.facing == "side" and cell.y >= 5 and cell.y <= 13 and cell.angle > 82 and cell.angle < 98 then
				return VOLCANO.lavaHot, NEON
			end
			return nil
		end)
		for _, angle in { 64, 116 } do
			local x, z = egg:outward(11, angle, 0)
			egg:set(x, 11, z, VOLCANO.orange, NEON)
		end
		for _, angle in { 80, 100 } do
			local x, z = egg:outward(4, angle, 0)
			egg:set(x, 4, z, VOLCANO.lava, NEON)
		end
		-- A mane of fire streaming down its back.
		for y = 6, 16 do
			local back = -math.floor(egg:halfWidth(y)) - 1
			for _, x in { -1, 0 } do
				egg:set(x, y, back, if y % 2 == 0 then VOLCANO.lava else VOLCANO.crimson, NEON)
				if y % 3 ~= 0 then
					egg:set(x, y, back - 1, VOLCANO.orange, NEON)
				end
			end
		end
		-- Pricked ears, and hooves of fire round its foot.
		pairCells(egg, { { -2, 17, 0 }, { -2, 18, 0 } }, VOLCANO.charcoal)
		pairCells(egg, { { -2, 19, 0 } }, VOLCANO.lava, NEON)
		egg:band(1, 1, VOLCANO.lava, NEON)
	end,
}

Designs.Cerberus = {
	name = "Cerberus Egg",
	hatches = "Cerberus",
	seed = 55,
	draw = function(egg)
		egg:base(VOLCANO.charcoal)
		-- Fire markings licking up from the bottom.
		zigzag(egg, 1, 3, 6, 1, VOLCANO.ember, NEON)
		-- Spiked collar.
		egg:band(7, 8, VOLCANO.collar)
		for angle = 0, 315, 45 do
			local x, z = egg:outward(7, angle + 22.5, 0)
			egg:set(x, 7, z, VOLCANO.silver)
			egg:set(x, 8, z, VOLCANO.silver)
		end
		-- Three heads' worth of pointed ears, spaced around the top, glowing inside.
		for _, head in { 90, 210, 330 } do
			for _, side in { -32, 32 } do
				local angle = math.rad(head + side)
				local x = math.floor(math.cos(angle) * 2.6)
				local z = math.floor(math.sin(angle) * 2.6)
				egg:set(x, 16, z, VOLCANO.charcoal)
				egg:set(x, 17, z, VOLCANO.charcoal)
				egg:set(x, 18, z, VOLCANO.charcoal)
				local ox = math.floor(math.cos(angle) * 3.6)
				local oz = math.floor(math.sin(angle) * 3.6)
				egg:set(ox, 16, oz, VOLCANO.ember, NEON)
				egg:set(ox, 17, oz, VOLCANO.charcoal)
			end
		end
		egg:particles("Embers", VOLCANO.ember, 5)
	end,
}

Designs.Chimera = {
	name = "Chimera Egg",
	hatches = "Chimera",
	seed = 56,
	draw = function(egg)
		-- Snake below, lion in the middle, goat on top.
		egg:base(VOLCANO.lion)
		egg:band(1, 5, VOLCANO.snake)
		egg:paint(function(cell)
			if cell.y <= 5 and (cell.y + math.floor(cell.angle / 30)) % 2 == 0 then
				return VOLCANO.snakeDark
			end
			return nil
		end)
		egg:band(13, 16, VOLCANO.goat)
		-- Shaggy lion's mane.
		egg:band(11, 12, VOLCANO.mane)
		egg:paint(function(cell)
			if cell.y == 10 and math.floor(cell.angle / 18) % 2 == 0 then
				return VOLCANO.mane
			end
			return nil
		end)
		-- Goat horns.
		local H = { VOLCANO.horn }
		sprite(egg, {
			"HH...",
			"H.H..",
			"...H.",
			"...HH",
		}, -6, 20, { -1, 0 }, { H = H }, true)
		-- Snake tail curling under.
		local S = { VOLCANO.snake }
		local D = { VOLCANO.snakeDark }
		local L = { VOLCANO.lavaHot, NEON }
		sprite(egg, {
			"..SD.",
			"....S",
			"..L.D",
			"..DSS",
		}, -2, 0, { -1, 0 }, { S = S, D = D, L = L })
	end,
}

Designs.MagmaDragon = {
	name = "Magma Dragon Egg",
	hatches = "Magma Dragon",
	seed = 57,
	shelved = "Secret",
	profile = "Pointy",
	draw = function(egg)
		egg:base(VOLCANO.dragon)
		-- Dark scales.
		egg:paint(function(cell)
			if
				cell.facing == "side"
				and cell.y % 2 == 1
				and math.floor((cell.angle + (cell.y % 4) * 15) / 30) % 2 == 0
			then
				return VOLCANO.dragonScale
			end
			return nil
		end)
		-- Molten bottom.
		egg:band(1, 1, VOLCANO.lava, NEON)
		zigzag(egg, 2, 1, 8, 1, VOLCANO.lava, NEON)
		-- Lava cracks splitting the shell.
		crack(egg, { { 2, 20 }, { 5, 40 }, { 8, 25 }, { 11, 55 }, { 14, 45 } }, VOLCANO.lavaHot, NEON)
		crack(egg, { { 5, 40 }, { 7, 75 } }, VOLCANO.lava, NEON)
		crack(egg, { { 2, 160 }, { 6, 140 }, { 9, 170 }, { 12, 150 } }, VOLCANO.lava, NEON)
		crack(egg, { { 2, 270 }, { 5, 250 }, { 8, 285 }, { 10, 270 } }, VOLCANO.lavaHot, NEON)
		-- Spines down its back, tipped with fire.
		for _, layer in { 4, 6, 8, 10, 12 } do
			local x, z = egg:outward(layer, 270, 0)
			egg:set(x, layer, z, VOLCANO.dragonHorn)
			egg:set(x, layer + 1, z, VOLCANO.lava, NEON)
		end
		-- Big swept-back horns with glowing tips.
		local H = { VOLCANO.dragonHorn }
		local L = { VOLCANO.lava, NEON }
		local Y = { VOLCANO.lavaHot, NEON }
		sprite(egg, {
			"Y.....",
			"L.....",
			"H.....",
			".H....",
			".HH...",
			"..HHH.",
		}, -6, 21, { -1, 0 }, { H = H, L = L, Y = Y }, true)
		egg:light(VOLCANO.lava, 2.5, 16)
		egg:particles("Embers", VOLCANO.lava, 10)
	end,
}

Designs.LavaDragon = {
	name = "Lava Dragon Egg",
	hatches = "Lava Dragon",
	seed = 59,
	draw = function(egg)
		-- A shell of cooled black lava, molten from the bottom up: white-hot at the base, then glowing orange under a
		-- ragged red edge, crusted black above with darker scales, and split all over by glowing cracks.
		egg:base(VOLCANO.charcoal)
		egg:paint(function(cell)
			local edge = 5 + math.round(wave(cell.angle, 7) * 2)
			if cell.y <= 2 then
				return VOLCANO.lavaHot, NEON
			elseif cell.y < edge then
				return VOLCANO.lava, NEON
			elseif cell.y == edge then
				return VOLCANO.crimson
			elseif cell.facing == "side" and (cell.y + math.floor(cell.angle / 20)) % 3 == 0 then
				return VOLCANO.dragonScale
			end
			return nil
		end)
		crack(egg, { { 5, 25 }, { 8, 45 }, { 11, 30 }, { 14, 55 }, { 15, 75 } }, VOLCANO.lava, NEON)
		crack(egg, { { 5, 115 }, { 9, 100 }, { 12, 125 }, { 14, 110 } }, VOLCANO.lavaHot, NEON)
		crack(egg, { { 9, 100 }, { 11, 80 } }, VOLCANO.lava, NEON)
		crack(egg, { { 5, 205 }, { 8, 230 }, { 11, 215 }, { 14, 240 } }, VOLCANO.lava, NEON)
		crack(egg, { { 5, 300 }, { 9, 320 }, { 12, 295 }, { 15, 315 } }, VOLCANO.lavaHot, NEON)
		-- An eternal-blue gleam where the cracks meet at the crown.
		egg:band(16, 16, VOLCANO.eternal, NEON)
		zigzag(egg, 15, 1, 5, 1, VOLCANO.eternal, NEON)
		-- Spines down its back, tipped with fire.
		for _, layer in { 4, 6, 8, 10, 12 } do
			local x, z = egg:outward(layer, 270, 0)
			egg:set(x, layer, z, VOLCANO.dragonHorn)
			egg:set(x, layer + 1, z, VOLCANO.lavaHot, NEON)
		end
		-- Bat wings folded at its sides: dark bones, red membranes veined with lava.
		local B = { VOLCANO.dragonHorn }
		local M = { VOLCANO.crimson }
		local L = { VOLCANO.lava, NEON }
		local wing = {
			"BB......",
			"BMB.....",
			"BMMBB...",
			"BMLMMBB.",
			"BMMLMMMB",
			".BBBBBBB",
		}
		spriteZ(egg, wing, -5, 10, { 6 }, { B = B, M = M, L = L })
		spriteZ(egg, wing, -5, 10, { -7 }, { B = B, M = M, L = L })
		-- Horns curving up and forward, their tips glowing eternal blue.
		local H = { VOLCANO.dragonHorn }
		local E = { VOLCANO.eternal, NEON }
		sprite(egg, {
			".E....",
			"E.....",
			"H.....",
			"H.....",
			".H....",
			"..HH..",
		}, -6, 22, { -1, 0 }, { H = H, E = E }, true)
		egg:light(VOLCANO.lava, 3, 18)
		egg:particles("Embers", VOLCANO.lavaHot, 14)
	end,
}

Designs.VolcanoTortoise = {
	name = "Volcano Tortoise Egg",
	hatches = "Volcano Tortoise",
	seed = 59,
	profile = "Round",
	draw = function(egg)
		egg:base(VOLCANO.tortoise)
		-- Shell plates split by glowing seams.
		for _, layer in { 4, 8 } do
			egg:band(layer, layer, VOLCANO.lava, NEON)
		end
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.y < 4 or cell.y > 11 then
				return nil
			end
			local row = if cell.y < 8 then 0 else 1
			if (cell.angle + row * 30) % 60 < 8 then
				return VOLCANO.lava, NEON
			end
			return nil
		end)
		-- A little volcano on its back, with lava running down.
		egg:band(12, 16, VOLCANO.cone)
		streaks(egg, VOLCANO.lava, 7, 6, 16, 16, 4)
		cells(egg, {
			{ -2, 17, -1 },
			{ -2, 17, 0 },
			{ 1, 17, -1 },
			{ 1, 17, 0 },
			{ -1, 17, -2 },
			{ 0, 17, -2 },
			{ -1, 17, 1 },
			{ 0, 17, 1 },
		}, VOLCANO.cone)
		egg:fill(-1, 17, -1, 0, 17, 0, VOLCANO.lavaHot, NEON)
		-- Stubby legs and a head poking out of the front.
		for _, angle in { 40, 140, 220, 320 } do
			local x, z = egg:outward(3, angle, 0)
			egg:set(x, 3, z, VOLCANO.skin)
			egg:set(x, 2, z, VOLCANO.skin)
		end
		egg:fill(-1, 4, 6, 0, 5, 7, VOLCANO.skin)
		egg:light(VOLCANO.lava, 2, 14)
		egg:particles("Embers", VOLCANO.lava, 6)
	end,
}

Designs.Salamander = {
	name = "Salamander Egg",
	hatches = "Fire Salamander",
	seed = 60,
	draw = function(egg)
		egg:base(VOLCANO.salamander)
		-- Bright yellow and orange blotches all over.
		spots(egg, VOLCANO.gold, {
			{ 3, 30, 2.4 },
			{ 5, 170, 2.6 },
			{ 7, 260, 2.4 },
			{ 9, 20, 2.6 },
			{ 11, 200, 2.4 },
			{ 13, 300, 2 },
			{ 12, 120, 2 },
			{ 4, 300, 2 },
			{ 6.4, 98, 3.4 },
			{ 10, 70, 2.2 },
			{ 9.5, 128, 2.9 },
		})
		spots(egg, VOLCANO.orange, { { 3, 110, 2 }, { 8, 330, 2 }, { 13, 40, 1.6 }, { 7, 150, 1.6 } })
		-- Feathery fire gills fanning out from its head.
		sprite(egg, {
			"G...",
			".G.G",
			"G.G.",
			".GG.",
			"..GG",
		}, -6, 20, { 0 }, { G = { VOLCANO.lava, NEON } }, true)
		-- Little legs.
		for _, layer in { 4, 9 } do
			pairCells(egg, { { 6, layer, 0 }, { 7, layer - 1, 0 } }, VOLCANO.salamander)
		end
		egg:particles("Embers", VOLCANO.orange, 6)
	end,
}

Designs.LavaGolem = {
	name = "Lava Titan Egg",
	hatches = "Lava Titan",
	seed = 61,
	-- Shelved when its pet moved to the Golem Egg (decided 26 Nov 2026).
	shelved = "Mythic",
	profile = "Round",
	draw = function(egg)
		egg:base(VOLCANO.rock)
		blotches(egg, VOLCANO.rockLight, 0.3, 4, 1, 16)
		-- Lava glowing through the cracks between its rocks.
		crack(egg, { { 1, 30 }, { 4, 50 }, { 6, 20 }, { 9, 45 }, { 12, 30 }, { 15, 60 } }, VOLCANO.lava, NEON)
		crack(egg, { { 2, 150 }, { 5, 130 }, { 8, 165 }, { 11, 140 }, { 14, 170 } }, VOLCANO.lavaHot, NEON)
		crack(egg, { { 1, 260 }, { 4, 280 }, { 7, 250 }, { 10, 275 }, { 13, 255 } }, VOLCANO.lava, NEON)
		crack(egg, { { 7, 45 }, { 8, 90 }, { 7, 130 } }, VOLCANO.lavaHot, NEON)
		-- Boulder shoulders, cracked with lava.
		egg:pair(-8, 10, -2, -6, 13, 1, VOLCANO.rock)
		pairCells(egg, { { -8, 11, -1 }, { -8, 12, -1 }, { -8, 12, 0 }, { -7, 13, 0 } }, VOLCANO.lava, NEON)
		-- A molten crown on its head.
		cells(egg, {
			{ -2, 17, -1 },
			{ -2, 17, 0 },
			{ 1, 17, -1 },
			{ 1, 17, 0 },
			{ -1, 17, -2 },
			{ 0, 17, -2 },
			{ -1, 17, 1 },
			{ 0, 17, 1 },
		}, VOLCANO.rockLight)
		egg:fill(-1, 17, -1, 0, 17, 0, VOLCANO.lavaHot, NEON)
		egg:light(VOLCANO.lava, 2, 14)
		egg:particles("Embers", VOLCANO.lava, 8)
	end,
}

Designs.MoltenRhino = {
	name = "Molten Rhino Egg",
	hatches = "Molten Rhino",
	seed = 64,
	profile = "Round",
	draw = function(egg)
		-- Plates of obsidian armour, lava glowing in the seams between them and in cracks, a molten belly.
		egg:base(VOLCANO.charcoal)
		blotches(egg, VOLCANO.obsidian, 0.3, 9, 1, 16)
		for _, layer in { 5, 9, 13 } do
			egg:band(layer, layer, VOLCANO.lava, NEON)
		end
		egg:band(1, 2, VOLCANO.lavaHot, NEON)
		crack(egg, { { 6, 200 }, { 7, 225 }, { 8, 210 } }, VOLCANO.lava, NEON)
		crack(egg, { { 10, 300 }, { 11, 320 }, { 12, 305 } }, VOLCANO.lava, NEON)
		-- Small fierce eyes, and a great horn curving up from its front with a second one above it.
		for _, angle in { 58, 122 } do
			local x, z = egg:outward(10, angle, 0)
			egg:set(x, 10, z, VOLCANO.orange, NEON)
		end
		local H = { VOLCANO.obsidian }
		local T = { VOLCANO.lavaHot, NEON }
		spriteZ(egg, {
			"....T",
			"...HT",
			"..HH.",
			".HH..",
			"HH...",
			"HH...",
		}, 5, 14, { -1, 0 }, { H = H, T = T })
		spriteZ(egg, {
			".T",
			"HH",
			"H.",
		}, 4, 17, { -1, 0 }, { H = H, T = T })
		-- Little ears.
		pairCells(egg, { { -3, 16, -1 }, { -3, 17, -1 } }, VOLCANO.charcoal)
		egg:light(VOLCANO.lava, 2, 14)
		egg:particles("Embers", VOLCANO.lavaHot, 8)
	end,
}

Designs.Raptor = {
	name = "Raptor Egg",
	hatches = "Velociraptor",
	seed = 62,
	profile = "Pointy",
	draw = function(egg)
		egg:base(PREHISTORIC.raptor)
		-- A cream belly, and dark chevrons down its back.
		egg:paint(function(cell)
			if cell.facing ~= "side" then
				return nil
			end
			if cell.angle > 50 and cell.angle < 130 and cell.y <= 9 then
				return PREHISTORIC.cream
			end
			local fromBack = math.abs(cell.angle - 270)
			if fromBack < 80 and (cell.y + math.floor(fromBack / 22)) % 4 == 0 then
				return PREHISTORIC.raptorDark
			end
			return nil
		end)
		-- Narrow amber eyes under a dark brow.
		egg:paint(function(cell)
			local front = math.abs(cell.angle - 90)
			if cell.facing == "side" and front > 22 and front < 46 then
				if cell.y == 12 then
					return PREHISTORIC.amber, NEON
				elseif cell.y == 13 then
					return PREHISTORIC.raptorDark
				end
			end
			return nil
		end)
		-- A crest of quills over the top of its head.
		local Q = { PREHISTORIC.raptorDark }
		local A = { PREHISTORIC.amber }
		spriteZ(egg, {
			"A...",
			"QA..",
			".QQ.",
		}, -3, 19, { -1, 0 }, { Q = Q, A = A })
		for layer = 9, 15 do
			local x, z = egg:outward(layer, 270, 0)
			egg:set(x, layer, z, if layer % 2 == 0 then PREHISTORIC.raptorDark else PREHISTORIC.amberDark)
		end
		-- The sickle claw on each foot.
		pairCells(egg, { { 2, 3, 4 }, { 2, 3, 5 }, { 2, 2, 5 } }, PREHISTORIC.claw)
	end,
}

Designs.Pteranodon = {
	name = "Pteranodon Egg",
	hatches = "Pteranodon",
	seed = 63,
	profile = "Pointy",
	draw = function(egg)
		egg:base(PREHISTORIC.ptero)
		egg:paint(function(cell)
			if cell.facing == "side" and math.abs(cell.angle - 270) < 70 then
				return PREHISTORIC.pteroDark
			end
			return nil
		end)
		-- Its long beak, pointing forward from the top, and the crest sweeping back from its head.
		egg:fill(-1, 15, 2, 0, 15, 7, PREHISTORIC.beak)
		egg:fill(-1, 14, 3, 0, 14, 6, PREHISTORIC.beak)
		local C = { PREHISTORIC.pteroCrest }
		spriteZ(egg, {
			"CC.....",
			".CCC...",
			"...CCC.",
			".....CC",
		}, -7, 20, { -1, 0 }, { C = C })
		pairCells(egg, { { 2, 14, 1 } }, PREHISTORIC.black)
		-- Leathery wings folded at its sides.
		local B = { PREHISTORIC.wingBone }
		local M = { PREHISTORIC.membrane }
		local wing = {
			"BB........",
			"BMBB......",
			"BMMMBB....",
			"BMMMMMBB..",
			"BMMMMMMMB.",
			".BBBBBBBBB",
		}
		spriteZ(egg, wing, -5, 10, { 6 }, { B = B, M = M })
		spriteZ(egg, wing, -5, 10, { -7 }, { B = B, M = M })
	end,
}

Designs.Triceratops = {
	name = "Triceratops Egg",
	hatches = "Triceratops",
	seed = 64,
	profile = "Round",
	draw = function(egg)
		egg:base(PREHISTORIC.trike)
		blotches(egg, PREHISTORIC.trikeLight, 0.18, 7, 1, 9)
		-- A great frill fanning out behind its head, spotted and rimmed.
		local F = { PREHISTORIC.frill }
		local S = { PREHISTORIC.frillSpot }
		local R = { PREHISTORIC.frillRim }
		sprite(egg, {
			"....RRRRRRRR....",
			"..RRFFFFFFFFRR..",
			".RFFSFFFFFFSFFR.",
			"RFFFFFFSSFFFFFFR",
			"RFFSFFFFFFFFSFFR",
			"RFFFFFFFFFFFFFFR",
			".RFFFFFFFFFFFFR.",
			"..RFFFFFFFFFFR..",
			"...RFFFFFFFFR...",
		}, -8, 21, { -3 }, { F = F, S = S, R = R })
		-- A beak, a horn on its nose, and two long horns over its eyes.
		egg:fill(-1, 6, 6, 0, 7, 6, PREHISTORIC.trikeBeak)
		cells(egg, { { -1, 6, 7 }, { 0, 6, 7 } }, PREHISTORIC.trikeBeak)
		cells(
			egg,
			{ { -1, 8, 6 }, { 0, 8, 6 }, { -1, 9, 6 }, { 0, 9, 6 }, { -1, 9, 7 }, { 0, 9, 7 } },
			PREHISTORIC.horn
		)
		pairCells(egg, {
			{ 1, 11, 5 },
			{ 1, 12, 5 },
			{ 1, 12, 6 },
			{ 1, 13, 6 },
			{ 1, 13, 7 },
			{ 1, 14, 7 },
			{ 1, 14, 8 },
		}, PREHISTORIC.horn)
		pairCells(egg, { { 2, 10, 5 } }, PREHISTORIC.black)
		egg:light(PREHISTORIC.frill, 2, 14)
		egg:particles("Leaves", PREHISTORIC.fern, 5)
	end,
}

Designs.Stegosaurus = {
	name = "Stegosaurus Egg",
	hatches = "Stegosaurus",
	seed = 65,
	draw = function(egg)
		egg:base(PREHISTORIC.stego)
		egg:paint(function(cell)
			if cell.facing ~= "side" then
				return nil
			end
			if cell.angle > 45 and cell.angle < 135 and cell.y <= 8 then
				return PREHISTORIC.stegoBelly
			end
			if math.abs(cell.angle - 270) < 70 and cell.y % 3 == 0 then
				return PREHISTORIC.stegoDark
			end
			return nil
		end)
		-- Two staggered rows of plates up its back and over the top, red with glowing tips.
		local plates = {
			{ 3.5, -6.5, 0, -1, 2.2, 0 },
			{ 6.5, -7, 0, -1, 2.8, -1 },
			{ 9.5, -6.5, 0.2, -1, 3, 0 },
			{ 12.5, -5, 0.5, -1, 3, -1 },
			{ 15, -3.5, 0.8, -0.7, 2.8, 0 },
			{ 16.8, -1.5, 1, -0.3, 2.6, -1 },
		}
		for _, plate in plates do
			local by, bz, dy, dz, size, x = plate[1], plate[2], plate[3], plate[4], plate[5], plate[6]
			local length = math.sqrt(dy * dy + dz * dz)
			dy, dz = dy / length, dz / length
			for y = 1, 22 do
				for z = -11, 4 do
					local vy, vz = y - 0.5 - by, z + 0.5 - bz
					local along = vy * dy + vz * dz
					local across = math.abs(vy * dz - vz * dy)
					if along >= -0.5 and along <= size and across <= 1.3 * (1 - along / (size + 0.6)) + 0.35 then
						local tip = along > size - 1
						egg:set(
							x,
							y,
							z,
							if tip then PREHISTORIC.plateTip else PREHISTORIC.plate,
							if tip then NEON else nil
						)
					end
				end
			end
		end
		-- The spiked tail, and a small head at the front.
		pairCells(egg, { { 1, 2, -5 }, { 1, 2, -6 }, { 3, 4, -6 }, { 3, 4, -7 } }, PREHISTORIC.horn)
		egg:fill(-2, 4, 6, 1, 5, 7, PREHISTORIC.stego)
		pairCells(egg, { { 1, 5, 7 } }, PREHISTORIC.black)
		egg:light(PREHISTORIC.plateTip, 2, 14)
		egg:particles("Leaves", PREHISTORIC.fern, 5)
	end,
}

Designs.Brachiosaurus = {
	name = "Brachiosaurus Egg",
	hatches = "Brachiosaurus",
	seed = 66,
	profile = "Round",
	draw = function(egg)
		egg:base(PREHISTORIC.brachio)
		egg:paint(function(cell)
			if cell.facing == "side" and cell.angle > 45 and cell.angle < 135 and cell.y <= 7 then
				return PREHISTORIC.brachioBelly
			end
			return nil
		end)
		blotches(egg, PREHISTORIC.brachioSpot, 0.16, 9, 6, 16)
		-- Its long neck rising from the top, and its small head with a domed crest.
		local N = { PREHISTORIC.brachio }
		local D = { PREHISTORIC.brachioSpot }
		local E = { PREHISTORIC.black }
		local B = { PREHISTORIC.brachioBelly }
		spriteZ(egg, {
			"..DD...",
			".NNNNN.",
			".NNENNN",
			".NBBBB.",
			"NNB....",
			"NB.....",
			"DB.....",
			"NB.....",
			"NN.....",
		}, -1, 25, { -1, 0 }, { N = N, D = D, E = E, B = B })
		-- Four sturdy legs.
		for _, angle in { 40, 140, 220, 320 } do
			local x, z = egg:outward(3, angle, 0)
			egg:set(x, 3, z, PREHISTORIC.brachio)
			egg:set(x, 2, z, PREHISTORIC.brachioBelly)
		end
		egg:light(PREHISTORIC.fern, 2, 16)
		egg:particles("Leaves", PREHISTORIC.fern, 9)
	end,
}

Designs.TRex = {
	name = "T-Rex Egg",
	hatches = "T-Rex",
	seed = 67,
	profile = "Round",
	draw = function(egg)
		egg:base(PREHISTORIC.rex)
		stripes(egg, 14, 9, PREHISTORIC.rexStripe, 3, 15, 4)
		egg:paint(function(cell)
			local front = math.abs(cell.angle - 90)
			if cell.facing == "bottom" or (cell.facing == "side" and front < 50 and cell.y <= 4) then
				return PREHISTORIC.rexBelly
			end
			-- The inside of its open mouth.
			if cell.facing == "side" and front < 40 and cell.y >= 7 and cell.y <= 9 then
				return PREHISTORIC.mouth
			end
			return nil
		end)
		-- Huge jaws: a lower jaw, and a snout jutting out over the mouth, lined with teeth.
		egg:fill(-3, 5, 6, 2, 6, 7, PREHISTORIC.rex)
		egg:fill(-3, 10, 6, 2, 11, 8, PREHISTORIC.rex)
		egg:fill(-2, 12, 6, 1, 12, 6, PREHISTORIC.rex)
		cells(egg, { { -2, 11, 8 }, { 1, 11, 8 } }, PREHISTORIC.black)
		cells(egg, {
			{ -3, 9, 7 },
			{ -1, 9, 8 },
			{ 0, 9, 8 },
			{ 2, 9, 7 },
			{ -2, 7, 7 },
			{ 1, 7, 7 },
			{ -3, 7, 6 },
			{ 2, 7, 6 },
		}, PREHISTORIC.tooth)
		-- Glowing eyes under heavy brows.
		pairCells(egg, { { 3, 12, 3 } }, PREHISTORIC.amber, NEON)
		pairCells(egg, { { 3, 13, 4 }, { 3, 14, 3 } }, PREHISTORIC.rex)
		-- Tiny clawed arms.
		pairCells(egg, { { 3, 4, 5 } }, PREHISTORIC.rex)
		pairCells(egg, { { 3, 3, 5 } }, PREHISTORIC.claw)
		egg:light(PREHISTORIC.amber, 2.5, 16)
		egg:particles("Embers", PREHISTORIC.amber, 10)
	end,
}

Designs.Mosasaurus = {
	name = "Mosasaurus Egg",
	hatches = "Mosasaurus",
	seed = 68,
	profile = "Pointy",
	draw = function(egg)
		egg:base(PREHISTORIC.mosa)
		egg:paint(function(cell)
			local front = math.abs(cell.angle - 90)
			if cell.facing == "side" and front < 50 and cell.y >= 2 and cell.y <= 9 then
				return PREHISTORIC.mosaBelly
			end
			if math.abs(cell.angle - 270) < 60 or cell.facing == "top" then
				return PREHISTORIC.mosaDark
			end
			-- Two rows of glowing spots down each side.
			local side = math.min(math.abs(cell.angle - 0), math.abs(cell.angle - 360), math.abs(cell.angle - 180))
			if cell.facing == "side" and cell.y % 2 == 1 and cell.y >= 3 and cell.y <= 13 then
				if math.abs(side - 22) < 6 or math.abs(side - 42) < 6 then
					return PREHISTORIC.glow, NEON
				end
			end
			return nil
		end)
		-- Long jaws full of teeth.
		egg:fill(-2, 11, 5, 1, 12, 8, PREHISTORIC.mosa)
		cells(egg, { { -1, 11, 9 }, { 0, 11, 9 } }, PREHISTORIC.mosa)
		egg:fill(-2, 8, 5, 1, 8, 8, PREHISTORIC.mosaBelly)
		egg:paint(function(cell)
			if cell.facing == "side" and math.abs(cell.angle - 90) < 35 and cell.y >= 9 and cell.y <= 10 then
				return PREHISTORIC.mouth
			end
			return nil
		end)
		cells(egg, {
			{ -2, 10, 6 },
			{ 1, 10, 6 },
			{ -2, 10, 8 },
			{ 1, 10, 8 },
			{ -2, 9, 7 },
			{ 1, 9, 7 },
			{ -1, 10, 9 },
			{ 0, 10, 9 },
		}, PREHISTORIC.tooth)
		pairCells(egg, { { 2, 13, 2 } }, PREHISTORIC.glow, NEON)
		-- Flippers at its sides, and a crescent tail fluke at the back.
		local F = { PREHISTORIC.mosaDark }
		sprite(egg, { "FF..", ".FFF", "..FF" }, 6, 7, { 1, 2 }, { F = F }, true)
		sprite(egg, { "FF.", ".FF" }, 5, 4, { -2 }, { F = F }, true)
		spriteZ(egg, {
			"TT....",
			".TT...",
			"..TT..",
			"..TTT.",
			".TT...",
			"TT....",
		}, -9, 6, { -1, 0 }, { T = { PREHISTORIC.mosaDark } })
		for layer = 8, 12 do
			local x, z = egg:outward(layer, 270, 0)
			egg:set(x, layer, z, PREHISTORIC.mosaDark)
		end
		egg:band(16, 16, PREHISTORIC.eternal, NEON)
		egg:light(PREHISTORIC.glow, 3, 18)
		egg:particles("Bubbles", PREHISTORIC.glow, 14)
	end,
}

-- The Titan Egg (Config/GolemEgg; the Golem Egg, then the Giants Egg, until 2 Dec 2026), sold in the shop for a
-- limited time, redrawn 29 Nov 2026 (the owner: "make the
-- Golem egg ... 100x better"): a relic of old temple stone, built of staggered carved blocks in three weathered tones
-- with dark mortar between them; a band of amber runes glowing round its middle; a crack of molten gold splitting its
-- right side down to the heart of it; a golem's face on its front (a heavy jutting brow, deep-set eyes of glowing
-- crystal, a carved grille of a mouth); mossy boulders for shoulders, each with a glowing rune; a cap of moss with
-- vines hanging down and little flowers; a crown of glowing crystal shards rising from its top; and rubble round its
-- foot. Drawn at Divine, the Fortress Golem's rarity.
local GOLEM = {
	stone = rgb(128, 126, 120),
	stoneLight = rgb(172, 166, 150),
	stoneDark = rgb(92, 90, 92),
	mortar = rgb(52, 50, 58),
	moss = rgb(84, 150, 58),
	mossLight = rgb(146, 204, 82),
	mossDark = rgb(48, 104, 44),
	rune = rgb(255, 176, 40),
	runeHot = rgb(255, 236, 150),
	crystal = rgb(110, 236, 255),
	crystalDeep = rgb(40, 150, 230),
	flower = rgb(255, 120, 190),
	petal = rgb(255, 244, 200),
}

-- The courses of blocks, bottom to top ({ first layer, last layer, blocks round the egg }).
local GOLEM_COURSES = { { 1, 3, 6 }, { 4, 6, 8 }, { 7, 9, 8 }, { 10, 12, 8 }, { 13, 16, 6 } }

Designs.GolemEgg = {
	name = GolemEgg.NAME,
	hatches = `a {GolemEgg.PET_WORD}`,
	seed = 97,
	premium = "Divine",
	profile = "Round",
	draw = function(egg)
		egg:base(GOLEM.stone)
		-- Carved blocks, staggered course by course, each in one of three tones, with mortar between.
		egg:paint(function(cell)
			for index, course in GOLEM_COURSES do
				if cell.y >= course[1] and cell.y <= course[2] then
					if cell.y == course[1] and index > 1 and cell.facing == "side" then
						return GOLEM.mortar
					end
					local span = 360 / course[3]
					local turned = (cell.angle + (if index % 2 == 0 then span / 2 else 0)) % 360
					if cell.facing == "side" and turned % span < span * 0.16 then
						return GOLEM.mortar
					end
					local tone = egg:noise(math.floor(turned / span), index, 0, 11)
					return if tone < 0.34 then GOLEM.stone elseif tone < 0.67 then GOLEM.stoneLight else GOLEM.stoneDark
				end
			end
			return nil
		end)
		-- The rune band round its middle: a small glowing glyph carved in the face of each block of the third course.
		egg:paint(function(cell)
			if cell.facing ~= "side" or cell.y < 7 or cell.y > 9 then
				return nil
			end
			local span = 360 / 8
			local inBlock = (cell.angle % 360) % span / span
			if cell.angle > 60 and cell.angle < 120 then
				return nil
			end
			if cell.y == 8 and inBlock > 0.3 and inBlock < 0.85 then
				return GOLEM.rune, NEON
			end
			if cell.y == 9 and inBlock > 0.5 and inBlock < 0.65 then
				return GOLEM.runeHot, NEON
			end
			return nil
		end)
		-- A crack of molten gold down its right side, glowing hotter at its heart.
		crack(
			egg,
			{ { 16, 140 }, { 13, 128 }, { 10, 134 }, { 7, 118 }, { 4, 124 }, { 1, 110 } },
			GOLEM.rune,
			NEON,
			0.75
		)
		crack(egg, { { 12, 130 }, { 8, 124 }, { 5, 120 } }, GOLEM.runeHot, NEON, 0.4)
		crack(egg, { { 7, 118 }, { 8, 150 }, { 6, 170 } }, GOLEM.rune, NEON, 0.5)
		-- Hairline runes glowing on its back.
		crack(egg, { { 3, 230 }, { 6, 250 }, { 5, 270 } }, GOLEM.rune, NEON, 0.45)
		crack(egg, { { 11, 290 }, { 13, 310 }, { 12, 330 } }, GOLEM.rune, NEON, 0.45)
		-- The face: a heavy jutting brow, deep-set eyes of glowing crystal, a carved grille of a mouth.
		for angle = 64, 116, 4 do
			local x, z = egg:outward(12, angle, 0)
			egg:set(x, 12, z, GOLEM.stoneDark)
		end
		for angle = 72, 108, 6 do
			local x, z = egg:outward(13, angle, 0)
			egg:set(x, 13, z, GOLEM.stoneDark)
		end
		crack(egg, { { 11, 66 }, { 11, 84 } }, GOLEM.mortar, nil, 0.7)
		crack(egg, { { 11, 96 }, { 11, 114 } }, GOLEM.mortar, nil, 0.7)
		egg:spot(10.6, 75, 1.5, GOLEM.crystal, NEON)
		egg:spot(10.6, 105, 1.5, GOLEM.crystal, NEON)
		crack(egg, { { 6, 80 }, { 6, 100 } }, GOLEM.mortar, nil, 0.75)
		stripes(egg, 36, 4, GOLEM.stoneLight, 6, 6, 0, 2)
		-- Boulder shoulders, mossy on top, each with a glowing rune.
		egg:pair(-9, 8, -2, -6, 11, 2, GOLEM.stoneDark)
		egg:pair(-9, 9, -2, -7, 10, 1, GOLEM.stone)
		egg:pair(-9, 11, -2, -6, 11, 1, GOLEM.moss)
		egg:pair(-8, 12, -1, -7, 12, 0, GOLEM.mossLight)
		pairCells(egg, { { -9, 9, 2 }, { -9, 10, 2 }, { -8, 10, 2 } }, GOLEM.rune, NEON)
		-- A cap of moss with vines hanging down, and little flowers in it.
		egg:band(14, 16, GOLEM.moss)
		blotches(egg, GOLEM.mossDark, 0.35, 21, 14, 16)
		speckle(egg, GOLEM.mossLight, 0.22, 5, 14, 16)
		streaks(egg, GOLEM.moss, 9, 31, 12, 13, 5)
		streaks(egg, GOLEM.mossDark, 5, 37, 11, 13, 4)
		spots(egg, GOLEM.flower, { { 14.5, 30, 1 }, { 15, 200, 1 }, { 14.5, 300, 1 } })
		spots(egg, GOLEM.petal, { { 14.5, 160, 1 }, { 15, 250, 1 } })
		-- A crown of crystal shards rising from its top.
		local C = { GOLEM.crystal, NEON }
		local G = { GOLEM.crystalDeep, GLASS, 0.15 }
		cells(egg, { { -1, 17, 0 }, { 0, 17, -1 }, { -1, 18, 0 }, { -1, 18, -1 } }, C[1], C[2])
		cells(egg, { { 0, 17, 0 }, { -1, 17, -1 }, { 0, 18, -1 } }, G[1], G[2], G[3])
		cells(egg, { { 1, 16, 1 }, { 2, 17, 1 } }, C[1], C[2])
		cells(egg, { { -2, 16, -2 }, { -3, 17, -2 } }, C[1], C[2])
		cells(egg, { { -2, 16, 1 }, { 1, 16, -2 } }, G[1], G[2], G[3])
		-- Rubble round its foot.
		blotches(egg, GOLEM.stoneDark, 0.4, 41, 1, 2)
		egg:light(GOLEM.rune, 3, 16)
		egg:particles("Sparkles", GOLEM.runeHot, 16)
	end,
}

-- The Obsidian Drake's egg (Config/Rewards.WHEEL_PET), won on the Lucky Wheel and hatched in the pen like any other,
-- never dropped on the runway (5 Dec 2026): a shell of black volcanic glass with a violet sheen, broken into facets of
-- lighter glass and dark hollows, split by seams of violet light; narrow violet eyes glaring from its front under a
-- dark brow; a ridge of jagged glass blades down its back, tallest in the middle, glowing at their tips; and a crown
-- of two horns swept back over its top. Drawn at Eternal, the drake's rarity.
local DRAKE = {
	glass = rgb(34, 28, 46),
	facet = rgb(64, 56, 92),
	hollow = rgb(18, 14, 26),
	horn = rgb(24, 20, 32),
	vein = rgb(166, 84, 255),
	veinHot = rgb(226, 184, 255),
}

Designs.ObsidianDrake = {
	name = "Obsidian Drake Egg",
	hatches = "Obsidian Drake",
	seed = 131,
	premium = "Eternal",
	profile = "Pointy",
	draw = function(egg)
		egg:base(DRAKE.glass)
		-- Facets of lighter glass in slanting rows, and dark hollows between them.
		egg:paint(function(cell)
			if cell.facing ~= "side" then
				return nil
			end
			if (cell.y + math.floor(cell.angle / 15)) % 4 == 0 then
				return DRAKE.facet
			elseif egg:noise(math.floor(cell.angle / 30), cell.y // 2, 0, 7) < 0.22 then
				return DRAKE.hollow
			end
			return nil
		end)
		-- Seams of violet light, hotter where they cross.
		crack(egg, { { 2, 20 }, { 5, 40 }, { 8, 25 }, { 11, 50 }, { 14, 35 } }, DRAKE.vein, NEON)
		crack(egg, { { 3, 150 }, { 7, 135 }, { 10, 160 }, { 13, 140 } }, DRAKE.vein, NEON)
		crack(egg, { { 7, 135 }, { 9, 112 } }, DRAKE.veinHot, NEON, 0.45)
		crack(egg, { { 2, 215 }, { 6, 235 }, { 9, 220 } }, DRAKE.vein, NEON)
		crack(egg, { { 4, 320 }, { 8, 300 }, { 12, 325 }, { 14, 310 } }, DRAKE.vein, NEON)
		-- Narrow eyes glaring from its front, under a dark brow.
		egg:paint(function(cell)
			if cell.facing ~= "side" then
				return nil
			end
			local left = cell.angle > 62 and cell.angle < 80
			local right = cell.angle > 100 and cell.angle < 118
			if not (left or right) then
				return nil
			end
			if cell.y == 11 then
				return DRAKE.vein, NEON
			elseif cell.y == 12 then
				return DRAKE.hollow
			end
			return nil
		end)
		-- A ridge of glass blades down its back, each leaning back, tallest in the middle, glowing at its tip.
		for _, blade in { { 3, 1 }, { 5, 2 }, { 7, 3 }, { 9, 3 }, { 11, 2 } } do
			local layer, tall = blade[1], blade[2]
			for out = 0, tall - 1 do
				local x, z = egg:outward(layer, 270, out)
				egg:set(x, layer, z, DRAKE.horn)
				if out < tall - 1 then
					egg:set(x, layer + 1, z, DRAKE.horn)
				end
			end
			local x, z = egg:outward(layer, 270, tall - 1)
			egg:set(x, layer + 1, z, DRAKE.vein, NEON)
		end
		-- Two horns growing from the sides of its crown and swept back, rising a little to their glowing tips.
		local H = { DRAKE.horn }
		local T = { DRAKE.vein, NEON }
		local hornShape = {
			".T.....",
			".HH....",
			"..HH...",
			"...HH..",
			"....HHH",
		}
		spriteZ(egg, hornShape, -6, 17, { 4 }, { H = H, T = T })
		spriteZ(egg, hornShape, -6, 17, { -5 }, { H = H, T = T })
		egg:band(16, 16, DRAKE.veinHot, NEON)
		egg:light(DRAKE.vein, 3, 18)
		egg:particles("Embers", DRAKE.veinHot, 14)
	end,
}

Designs.LunarDragon = {
	name = "Lunar Dragon Egg",
	hatches = "Lunar Dragon",
	seed = 69,
	profile = "Pointy",
	draw = function(egg)
		egg:base(PREHISTORIC.lunar)
		egg:paint(function(cell)
			if cell.facing == "side" and (cell.y + math.floor(cell.angle / 18)) % 3 == 0 then
				return PREHISTORIC.lunarScale
			end
			return nil
		end)
		speckle(egg, PREHISTORIC.star, 0.05, 11, 1, 15)
		-- A glowing crescent moon on its front.
		egg:paint(function(cell)
			if cell.facing ~= "side" or math.abs(cell.angle - 90) > 50 then
				return nil
			end
			local u, v = cell.x + 0.5, cell.y - 7.5
			local inOuter = u * u + v * v <= 3.6 * 3.6
			local du, dv = u - 1.6, v + 0.9
			local inInner = du * du + dv * dv <= 2.9 * 2.9
			if inOuter and not inInner then
				return PREHISTORIC.moon, NEON
			end
			return nil
		end)
		-- Silver horns curving up like crescent moons, tipped with starlight.
		local S = { PREHISTORIC.silver }
		local T = { PREHISTORIC.star, NEON }
		sprite(egg, {
			".T..",
			".SS.",
			"..SS",
			"...S",
			"..SS",
			".SS.",
			"SS..",
		}, 2, 21, { -1, 0 }, { S = S, T = T }, true)
		-- Starry wings folded at its sides.
		local B = { PREHISTORIC.silver }
		local M = { PREHISTORIC.lunarWing }
		local W = { PREHISTORIC.star, NEON }
		local wing = {
			"BB.......",
			"BMB......",
			"BMWBB....",
			"BMMMWBB..",
			"BWMMMMMB.",
			".BBBBBBBB",
		}
		spriteZ(egg, wing, -5, 10, { 6 }, { B = B, M = M, W = W })
		spriteZ(egg, wing, -5, 10, { -7 }, { B = B, M = M, W = W })
		pairCells(egg, { { 2, 12, 2 } }, PREHISTORIC.moonGlow, NEON)
		egg:band(15, 16, PREHISTORIC.moon, NEON)
		egg:light(PREHISTORIC.moonGlow, 3, 18)
		egg:particles("Sparkles", PREHISTORIC.moon, 16)
	end,
}

return Designs
