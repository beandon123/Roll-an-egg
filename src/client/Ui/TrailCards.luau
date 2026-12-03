-- The cards on the Trails stall's panel (Ui/StationPanels): one per trail, in a row that scrolls sideways.
--
-- Drawn after the owner's "Auras" reference (decided 22 Nov 2026, in the game's own art): a flat, bright card in
-- the trail's own colour (not its rarity's) with a grid of little raised squares and a dark outline; the name in
-- white; "Lvl N" and the rarity, the rarity word in its rarity's colour; a cream picture box with a dark edge
-- holding a 3D runner all in the card's colour (gold on the Eternal card), its trail sweeping out behind in the
-- trail's real colours, and a few twinkling sparkles. The runner is drawn like the reference's figures (decided
-- 22 Nov 2026: the plain blocks looked flat and washed out): saturated, every block outlined in dark lines, lit
-- hard so each block has a bright top, a bright chest and deep coloured shadows, wrapped in a glowing aura of its
-- own colour, in a dynamic running pose that fills most of the box with its trail plainly in view beside it.
-- Below: the stamina boost on a dark see-through strip ("x4" in green); and a chunky button with light
-- stripes across its right end: green for Equip or an affordable price, grey until it is affordable, gold once worn.
-- The card being worn also gets a gold outline. The Eternal card is a slowly turning rainbow.
--
-- The sparkles and the Eternal rainbow move with UiState.stationClock, which StationController moves only while the
-- panel is open. Like the rest of the HUD this only reads UiState; its button calls UiState.actions.

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")
local Rarities = Load.shared("Config", "Rarities")

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local TrailCards = {}

local WIDTH = 210
local HEIGHT = 362
TrailCards.WIDTH = WIDTH
TrailCards.HEIGHT = HEIGHT

-- Where things sit on the card (pixels from its top), and the side margin of the picture box, strip and button.
local MARGIN = 12
local NAME_TOP = 7
local LEVEL_TOP = 32
local BOX_TOP = 64
local BOX_SIZE = WIDTH - MARGIN * 2
local BOOST_TOP = BOX_TOP + BOX_SIZE + 8
local BUTTON_HEIGHT = 46
-- The grid of raised squares on the card and in the picture box: one square every GRID pixels, between faint lines
-- LINE pixels thick.
local GRID = 16
local LINE = 2
local BOOST_GREEN = "#62EC2C"

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
-- Outlines round the card, the picture box and the lettering.
local OUTLINE = Color3.fromRGB(28, 22, 30)
local CREAM = Color3.fromRGB(250, 243, 226)

-- The button's colours: { face, darker foot }.
local BUTTON_COLORS = {
	Affordable = { Color3.fromRGB(128, 238, 52), Color3.fromRGB(46, 176, 30) },
	Owned = { Color3.fromRGB(128, 238, 52), Color3.fromRGB(46, 176, 30) },
	TooExpensive = { Color3.fromRGB(178, 178, 188), Color3.fromRGB(112, 112, 124) },
	Equipped = { Color3.fromRGB(255, 214, 60), Color3.fromRGB(236, 146, 20) },
}

-- How fast the sparkles twinkle, and how fast the Eternal rainbow turns (degrees a second).
local TWINKLE_SPEED = 2.4
local RAINBOW_SPEED = 30

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

local function hex(color: Color3): string
	return string.format(
		"#%02X%02X%02X",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5)
	)
end

----------------------------------------------------------------------------------------------------------------
-- Colours

-- Each card's colour: the trail's own, picked bright so every card in the row is different.
local CARD_COLORS: { [string]: Color3 } = {
	Leaf = rgb(76, 194, 64),
	Sunbeam = rgb(255, 198, 36),
	Sandstorm = rgb(222, 160, 84),
	Bubble = rgb(44, 190, 236),
	Molten = rgb(238, 78, 30),
	Frost = rgb(110, 186, 255),
	Crystal = rgb(236, 104, 206),
	Ember = rgb(255, 132, 20),
	Thunder = rgb(64, 110, 255),
	Galaxy = rgb(128, 64, 226),
	Rainbow = rgb(255, 255, 255),
}

-- The rarity word's colour, in the reference's bold shades (its rarity's own colour for any not listed): magenta
-- Epic, orange-gold Legendary, red Mythic, and a pale silver for Secret, whose near-black would vanish in its
-- outline.
local RARITY_TEXT: { [string]: Color3 } = {
	Common = rgb(226, 228, 236),
	Uncommon = rgb(84, 224, 64),
	Rare = rgb(36, 140, 255),
	Epic = rgb(222, 56, 214),
	Legendary = rgb(255, 176, 28),
	Mythic = rgb(238, 42, 34),
	Secret = rgb(214, 214, 236),
}
-- The block letters the reference uses for the level line, the stamina strip and the button, and the lighter bold
-- for the trail's name.
local BLOCK_FONT = Enum.Font.GothamBlack
local NAME_FONT = Enum.Font.GothamBold

-- A bright rainbow, for the Eternal card and its rarity word.
local RAINBOW_COLORS = {
	rgb(255, 72, 110),
	rgb(255, 160, 40),
	rgb(255, 230, 50),
	rgb(64, 218, 110),
	rgb(48, 156, 255),
	rgb(160, 84, 255),
}

local function rainbow(): ColorSequence
	local keypoints = {}
	for index, color in RAINBOW_COLORS do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / #RAINBOW_COLORS, color))
	end
	table.insert(keypoints, ColorSequenceKeypoint.new(1, RAINBOW_COLORS[1]))
	return ColorSequence.new(keypoints)
end

-- The colour `t` of the way (0 to 1) along a trail's colours.
local function sample(colors: { { number } }, t: number): Color3
	local function at(index: number): Color3
		local color = colors[index]
		return rgb(color[1], color[2], color[3])
	end
	if #colors == 1 then
		return at(1)
	end
	local scaled = math.clamp(t, 0, 1) * (#colors - 1)
	local index = math.min(math.floor(scaled), #colors - 2)
	return at(index + 1):Lerp(at(index + 2), scaled - index)
end

-- A colour pushed further from grey, so pale trail colours read as bright.
local function vivid(color: Color3, amount: number?): Color3
	local push = amount or 0.3
	local grey = 0.3 * color.R + 0.59 * color.G + 0.11 * color.B
	local function channel(value: number): number
		return math.clamp(value + (value - grey) * push, 0, 1)
	end
	return Color3.new(channel(color.R), channel(color.G), channel(color.B))
end

local function cardColor(trail): Color3
	return CARD_COLORS[trail.id] or vivid(sample(trail.colors, 0.45), 0.4)
end

-- "Lvl 3 Uncommon", the rarity word in its colour (each letter a colour of the rainbow for Eternal).
local function levelText(trail, level: number): string
	local word = trail.rarity
	if trail.rarity == "Eternal" then
		local letters = {}
		for index = 1, #word do
			local color = RAINBOW_COLORS[(index - 1) % #RAINBOW_COLORS + 1]
			table.insert(letters, `<font color="{hex(color)}">{string.sub(word, index, index)}</font>`)
		end
		return `Lvl {level} {table.concat(letters)}`
	end
	local info = Rarities.Info[trail.rarity]
	local color = RARITY_TEXT[trail.rarity]
		or (if info then rgb(info.color[1], info.color[2], info.color[3]) else WHITE)
	return `Lvl {level} <font color="{hex(color)}">{word}</font>`
end

----------------------------------------------------------------------------------------------------------------
-- Pieces of the card

-- A pattern of little raised squares over a frame `size` pixels big, like the reference's studded cards: thin
-- darker gaps between the squares (`dark`: how see-through they are), each with a faint light edge just after it
-- (`light`), so every square looks lit along its top and left. `step` is how far apart the squares are.
local function grid(scope, size: Vector2, dark: number, light: number, step: number?)
	local spacing = step or GRID
	local lines = {}
	local function line(position: UDim2, lineSize: UDim2, color: Color3, transparency: number)
		table.insert(
			lines,
			scope:New("Frame")({
				Name = "Line",
				Position = position,
				Size = lineSize,
				BackgroundColor3 = color,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
			})
		)
	end
	for x = spacing - LINE, size.X - 4, spacing do
		line(UDim2.fromOffset(x, 0), UDim2.new(0, LINE, 1, 0), BLACK, dark)
		line(UDim2.fromOffset(x + LINE, 0), UDim2.new(0, 1, 1, 0), WHITE, light)
	end
	for y = spacing - LINE, size.Y - 4, spacing do
		line(UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, LINE), BLACK, dark)
		line(UDim2.fromOffset(0, y + LINE), UDim2.new(1, 0, 0, 1), WHITE, light)
	end
	return scope:New("Frame")({
		Name = "Grid",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = lines,
	})
end
TrailCards.grid = grid

-- Where the sparkles sit in the picture box (fractions of it), how big each is, and when in its twinkle it is.
local SPARKLES = {
	{ 0.16, 0.18, 18, 0 },
	{ 0.84, 0.14, 14, 1.7 },
	{ 0.88, 0.62, 20, 3.1 },
	{ 0.12, 0.64, 14, 4.4 },
}

-- A four-pointed sparkle (a thin cross over a small diamond) that grows and shrinks with the clock.
local function sparkle(scope, index: number, spot: { number }, order: number, color: Color3)
	local size = spot[3]
	local function bar(name: string, width: number, height: number, rotation: number)
		return scope:New("Frame")({
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(width, height),
			Rotation = rotation,
			BackgroundColor3 = color,
			[Children] = { Widgets.round(scope) },
		})
	end
	return scope:New("Frame")({
		Name = "Sparkle" .. index,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(spot[1], spot[2]),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					local wave = math.sin(use(UiState.stationClock) * TWINKLE_SPEED + spot[4] + order)
					return 0.45 + 0.55 * math.max(0, wave)
				end),
			}),
			bar("Upright", size * 0.18, size, 0),
			bar("Across", size, size * 0.18, 0),
			bar("Core", size * 0.4, size * 0.4, 45),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The 3D picture: plain parts in a ViewportFrame, built once per card.

local function block(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Parent = parent
	return part
end

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local u = 1 - t
	return p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
end

-- Where the runner stands (its hips) and which way it faces: running to the right and turned well round towards the
-- camera, so its chest and near arm face out of the card. The camera looks along -z from in front.
local RUNNER = CFrame.new(0.45, -0.7, 0) * CFrame.Angles(0, math.rad(-48), 0)
-- Leaning hard into the run.
local LEAN = CFrame.Angles(0, 0, math.rad(-16))
-- How many flat pieces the ribbon is made of (more is smoother).
local SEGMENTS = 30
-- The dark lines drawn along every edge of the runner's blocks (studs thick), like the reference's outlined figures.
local EDGE = 0.08

type Piece = { name: string, size: Vector3, cframe: CFrame }

-- The runner's blocks, mid-stride: torso, head, arms and legs. Limbs swing from the shoulders and hips (degrees;
-- forward is positive) and the arms open out a little from the body (degrees), so the chest stays in view: the near
-- arm swings back while the far one reaches forward, and each leg goes against its arm.
local function runnerPieces(): { Piece }
	local upper = RUNNER * LEAN
	local pieces: { Piece } = {
		{ name = "Torso", size = Vector3.new(1, 2, 2), cframe = upper * CFrame.new(0, 1, 0) },
		{ name = "Head", size = Vector3.new(1.2, 1.2, 1.2), cframe = upper * CFrame.new(0.08, 2.65, 0) },
	}
	for _, limb in
		{
			{ "RightArm", upper * CFrame.new(0, 1.9, 1.5), -42, -10 },
			{ "LeftArm", upper * CFrame.new(0, 1.9, -1.5), 62, 8 },
			{ "RightLeg", RUNNER * CFrame.new(0, 0, 0.5), 42, 0 },
			{ "LeftLeg", RUNNER * CFrame.new(0, 0, -0.5), -48, 0 },
		}
	do
		local pivot = (limb[2] :: CFrame)
			* CFrame.Angles(math.rad(limb[4] :: number), 0, 0)
			* CFrame.Angles(0, 0, math.rad(limb[3] :: number))
		table.insert(pieces, {
			name = limb[1] :: string,
			size = Vector3.new(1, 2, 1),
			cframe = pivot * CFrame.new(0, -0.95, 0),
		})
	end
	return pieces
end

-- The runner all in one colour (the head a touch lighter), every block outlined with dark lines along its edges.
local function runner(color: Color3, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Runner"
	local lines = Instance.new("Model")
	lines.Name = "Outline"
	local dark = color:Lerp(BLACK, 0.82)
	for _, piece in runnerPieces() do
		block(
			piece.name,
			piece.size,
			piece.cframe,
			if piece.name == "Head" then color:Lerp(WHITE, 0.1) else color,
			model
		)
		local half = piece.size / 2
		for _, a in { -1, 1 } do
			for _, b in { -1, 1 } do
				local x, y, z = piece.size.X + EDGE, piece.size.Y + EDGE, piece.size.Z + EDGE
				block(
					"Edge",
					Vector3.new(x, EDGE, EDGE),
					piece.cframe * CFrame.new(0, a * half.Y, b * half.Z),
					dark,
					lines
				)
				block(
					"Edge",
					Vector3.new(EDGE, y, EDGE),
					piece.cframe * CFrame.new(a * half.X, 0, b * half.Z),
					dark,
					lines
				)
				block(
					"Edge",
					Vector3.new(EDGE, EDGE, z),
					piece.cframe * CFrame.new(a * half.X, b * half.Y, 0),
					dark,
					lines
				)
			end
		end
	end
	model.Parent = parent
	lines.Parent = parent
end

-- The aura round the runner, like the reference's flames: a band of flame hugging its whole silhouette (two bigger
-- copies of it just behind: a dark one for the outline, then a bright one), and tongues of flame licking up and out
-- all round it, each outlined in the same dark colour and getting lighter towards its tip.

-- The tongues: { where round the figure (degrees: 0 is right, 90 up), how long, how wide at the root (studs) }.
local FLAMES = {
	{ 236, 1, 1 },
	{ 212, 1.3, 1.15 },
	{ 190, 1.6, 1.25 },
	{ 168, 1.8, 1.35 },
	{ 146, 2, 1.4 },
	{ 124, 2.1, 1.45 },
	{ 102, 2.2, 1.45 },
	{ 80, 2.1, 1.45 },
	{ 58, 2, 1.4 },
	{ 36, 1.8, 1.35 },
	{ 14, 1.6, 1.25 },
	{ -8, 1.3, 1.15 },
	{ -32, 1.1, 1 },
	{ -56, 0.9, 0.9 },
}
local FLAME_SEGMENTS = 9
-- How far behind the runner the tongues burn (behind its trail too), and the half-width and half-height of the
-- ring their roots sit on, just inside the figure's outline.
local FLAME_DEPTH = 2.2
local FLAME_RING = Vector2.new(2.1, 2.5)
-- How much wider the dark outline round each flame is than the flame itself (studs).
local FLAME_EDGE = 0.24

local function aura(fill: Color3, edge: Color3, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Aura"
	-- The middle of the figure, which the band grows out from and the tongues ring.
	local centre = (RUNNER * LEAN * CFrame.new(0, 0.7, 0)).Position

	-- The band: the silhouette grown and pushed back, outline first.
	for _, layer in
		{
			{ grow = 1.12, pad = 0.48, back = 1, color = edge, neon = false },
			{ grow = 1.08, pad = 0.3, back = 0.75, color = fill, neon = true },
		}
	do
		for _, piece in runnerPieces() do
			local position = centre + (piece.cframe.Position - centre) * layer.grow - Vector3.new(0, 0, layer.back)
			local part = block(
				"Band",
				piece.size * layer.grow + Vector3.new(layer.pad, layer.pad, layer.pad),
				CFrame.new(position) * piece.cframe.Rotation,
				layer.color,
				model
			)
			if layer.neon then
				part.Material = Enum.Material.Neon
			end
		end
	end

	-- The tongues: flat curved flames facing the camera, wide at the root and pointed at the tip, each waving the
	-- other way from its neighbour.
	for index, flame in FLAMES do
		local angle = math.rad(flame[1])
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local rise = (out * 0.55 + Vector3.new(0, 0.85, 0)).Unit
		local side = Vector3.new(-rise.Y, rise.X, 0)
		local wave = if index % 2 == 0 then 1 else -1
		local root = centre + Vector3.new(out.X * FLAME_RING.X, out.Y * FLAME_RING.Y, -FLAME_DEPTH)
		local length = flame[2]
		local p0 = root
		local p1 = root + rise * length * 0.35 + side * 0.25 * wave
		local p2 = root + rise * length * 0.7 - side * 0.3 * wave
		local p3 = root + rise * length
		for _, layer in { { pad = FLAME_EDGE, back = 0.05 }, { pad = 0, back = 0 } } do
			for step = 1, FLAME_SEGMENTS do
				local t0, t1 = (step - 1) / FLAME_SEGMENTS, step / FLAME_SEGMENTS
				local a, b = bezier(p0, p1, p2, p3, t0), bezier(p0, p1, p2, p3, t1)
				local along = b - a
				local mid = (t0 + t1) / 2
				local width = flame[3] * (1 - mid) ^ 0.75 + layer.pad
				local part = block(
					"Flame",
					Vector3.new(along.Magnitude + 0.06 + layer.pad * 0.5, width, 0.05),
					CFrame.new((a + b) / 2 - Vector3.new(0, 0, layer.back))
						* CFrame.Angles(0, 0, math.atan2(along.Y, along.X)),
					if layer.pad > 0 then edge else fill:Lerp(WHITE, mid * 0.18),
					model
				)
				if layer.pad == 0 then
					part.Material = Enum.Material.Neon
				end
			end
		end
	end
	model.Parent = parent
end

-- The curve the trail follows: out of the runner's back, streaming up and back, then curling down to the bottom
-- left of the picture, like a ribbon in the wind, staying inside the box so it is always plain to see.
local function trailPath(depth: number): (Vector3, Vector3, Vector3, Vector3)
	local start = (RUNNER * LEAN * CFrame.new(-0.55, 1.3, 0)).Position
	return start + Vector3.new(0, 0, depth),
		start + Vector3.new(-2, 1.2, -0.6 + depth),
		start + Vector3.new(-3.8, 0, -1.2 + depth),
		start + Vector3.new(-3.7, -3, -0.8 + depth)
end

-- A broad glowing ribbon along the trail's curve, made of flat blocks: widening towards the tail, twisting a little
-- as it flows, and fading out at the end. `colorAt(t)` colours it along its length.
local function ribbon(
	name: string,
	trail,
	parent: Instance,
	props: { depth: number, widen: number, fadeFrom: number, colorAt: (number) -> Color3 }
)
	local model = Instance.new("Model")
	model.Name = name
	local p0, p1, p2, p3 = trailPath(props.depth)
	local scale = trail.width / 3
	for index = 1, SEGMENTS do
		local t0, t1 = (index - 1) / SEGMENTS, index / SEGMENTS
		local a, b = bezier(p0, p1, p2, p3, t0), bezier(p0, p1, p2, p3, t1)
		local tangent = (b - a).Unit
		local mid = (t0 + t1) / 2
		-- Across the ribbon, in the picture's plane, then twisted about its length.
		local across = Vector3.new(-tangent.Y, tangent.X, 0).Unit
		local twist = math.rad(38) * math.sin(mid * math.pi * 1.3)
		across = (across * math.cos(twist) + tangent:Cross(across) * math.sin(twist)).Unit
		local width = (0.7 + 1.9 * mid) * scale * props.widen
		local segment = block(
			"Segment" .. index,
			Vector3.new(0.14, width, (b - a).Magnitude + 0.08),
			CFrame.lookAt((a + b) / 2, b, across),
			props.colorAt(mid),
			model
		)
		segment.Material = Enum.Material.Neon
		segment.Transparency = props.fadeFrom + (1 - props.fadeFrom) * 0.45 * mid ^ 2.5
	end
	model.Parent = parent
end

-- Where a trail's particles go along its ribbon: how far along (0 to 1), how far out to one side or the other of
-- its middle (in ribbon widths), and how big each is.
local SPECKS = {
	{ 0.18, 0.9, 1 },
	{ 0.3, -1, 0.8 },
	{ 0.42, 1.2, 1.1 },
	{ 0.5, -0.4, 0.7 },
	{ 0.6, 1, 0.9 },
	{ 0.7, -1.2, 1.1 },
	{ 0.8, 0.5, 0.8 },
	{ 0.9, -0.8, 1 },
	{ 0.36, 0.1, 0.6 },
	{ 0.97, 1.3, 0.7 },
}

-- Particles scattered along the ribbon, in front of it: round bubbles, puffs and glowing embers, or glowing
-- diamonds for sparkles, sparks and stars.
local function specks(trail, parent: Instance)
	local spec = trail.particles
	if spec == nil then
		return
	end
	local p0, p1, p2, p3 = trailPath(0.6)
	local count = math.clamp(math.floor(spec.rate / 4), 3, #SPECKS)
	local round = spec.kind == "Bubble" or spec.kind == "Dust" or spec.kind == "Ember"
	for index = 1, count do
		local spot = SPECKS[index]
		local at = bezier(p0, p1, p2, p3, spot[1])
		local ahead = bezier(p0, p1, p2, p3, math.min(1, spot[1] + 0.02))
		local tangent = (ahead - at).Unit
		local across = Vector3.new(-tangent.Y, tangent.X, 0).Unit
		local width = (0.7 + 1.9 * spot[1]) * trail.width / 3
		local position = at + across * (spot[2] * width * 0.7)
		local size = (if spec.kind == "Bubble" then 0.75 else 0.42) * spot[3] * (spec.size / 0.8 + 0.3)
		local color = spec.colors[(index - 1) % #spec.colors + 1]
		local part = block(
			"Speck" .. index,
			Vector3.new(size, size, size),
			if round then CFrame.new(position) else CFrame.new(position) * CFrame.Angles(0, 0, math.rad(45)),
			vivid(rgb(color[1], color[2], color[3]), 0.25),
			parent
		)
		if round then
			part.Shape = Enum.PartType.Ball
		end
		if spec.kind == "Bubble" then
			part.Transparency = 0.35
		elseif spec.kind ~= "Dust" then
			part.Material = Enum.Material.Neon
		end
	end
end

-- The picture over the cream box: the runner in the card's colour inside its glowing aura, its trail in its real
-- colours (a halo round the fancier ones) and its particles. Close in, so the runner fills most of the box with its
-- trail curling out beside it. Lit with a low ambient and a strong key light from above and in front, so each block
-- has a bright top, a lit side and a deep, still-coloured shadow side rather than one flat colour.
local function picture(scope, trail, figure: Color3)
	local camera = scope:New("Camera")({
		FieldOfView = 40,
		-- Far enough back that the flames round the runner fit in the box too.
		CFrame = CFrame.lookAt(Vector3.new(0.45, 1.05, 11.2), Vector3.new(0.05, 0.5, 0)),
	})
	local viewport = scope:New("ViewportFrame")({
		Name = "Picture",
		Position = UDim2.fromOffset(MARGIN, BOX_TOP),
		Size = UDim2.fromOffset(BOX_SIZE, BOX_SIZE),
		BackgroundTransparency = 1,
		ZIndex = 3,
		CurrentCamera = camera,
		Ambient = rgb(100, 96, 116),
		LightColor = rgb(255, 255, 255),
		-- From above and to the right of the camera, so the chest (the side the runner turns to us) is lit.
		LightDirection = Vector3.new(-0.45, -0.7, -0.55),
		[Children] = { camera },
	})
	-- The aura's flames: the runner's own bright colour, outlined in a deep shade of it.
	aura(figure:Lerp(WHITE, 0.08), figure:Lerp(BLACK, 0.55), viewport)
	if trail.halo then
		local halo = vivid(rgb(trail.halo[1], trail.halo[2], trail.halo[3]), 0.3)
		ribbon("Halo", trail, viewport, {
			depth = -0.4,
			widen = 1.7,
			fadeFrom = 0.6,
			colorAt = function()
				return halo
			end,
		})
	end
	ribbon("Ribbon", trail, viewport, {
		depth = 0,
		widen = 1.3,
		fadeFrom = 0,
		colorAt = function(t)
			return vivid(sample(trail.colors, t), 0.5)
		end,
	})
	specks(trail, viewport)
	runner(figure, viewport)
	return viewport
end

-- The chunky button: a coloured face, lighter at the top, with a dark outline, a darker foot, and three light
-- stripes slanting across its right end.
local function actionButton(scope, state, props: { Text: any, OnActivated: () -> () })
	local squash = scope:Value(1)
	local scale = scope:Spring(squash, 45, 0.55)
	local stripes = {}
	for index, stripe in { { 0.72, 10 }, { 0.82, 5 }, { 0.9, 10 } } do
		table.insert(
			stripes,
			scope:New("Frame")({
				Name = "Stripe" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(stripe[1], 0.5),
				Size = UDim2.new(0, stripe[2], 1.6, 0),
				Rotation = 28,
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.72,
				BorderSizePixel = 0,
			})
		)
	end
	return scope:New("TextButton")({
		Name = "Action",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -MARGIN * 2, 0, BUTTON_HEIGHT),
		ZIndex = 5,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = "",
		[OnEvent("Activated")] = function()
			squash:set(0.9)
			task.delay(0.08, function()
				squash:set(1)
			end)
			props.OnActivated()
		end,
		[Children] = {
			scope:New("UIScale")({ Scale = scale }),
			scope:New("Frame")({
				Name = "Foot",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = scope:Computed(function(use)
					return BUTTON_COLORS[use(state)][2]
				end),
				[Children] = {
					Widgets.corner(scope, 5),
					Widgets.border(scope, 2.5, OUTLINE),
				},
			}),
			scope:New("Frame")({
				Name = "Face",
				Size = UDim2.new(1, 0, 1, -5),
				BackgroundColor3 = scope:Computed(function(use)
					return BUTTON_COLORS[use(state)][1]
				end),
				ClipsDescendants = true,
				[Children] = {
					Widgets.corner(scope, 5),
					scope:New("UIGradient")({
						Color = ColorSequence.new(WHITE, rgb(206, 206, 206)),
						Rotation = 90,
					}),
					stripes,
					Widgets.text(scope, {
						Name = "Label",
						Font = BLOCK_FONT,
						Text = props.Text,
						TextColor3 = WHITE,
						TextSize = 25,
						Stroke = 2.5,
						StrokeColor = OUTLINE,
					}),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The card

-- One trail's card. `order` is its place in the row, cheapest first: its layout order, the level it shows, and when
-- its sparkles twinkle.
function TrailCards.card(scope, trail, order: number)
	local eternal = trail.rarity == "Eternal"
	local color = cardColor(trail)
	-- The runner is the card's colour; on the rainbow Eternal card it is bright gold.
	local figure = if eternal then rgb(255, 208, 50) else vivid(color, 0.25)

	local state = scope:Computed(function(use)
		if use(UiState.trailEquipped) == trail.id then
			return "Equipped"
		elseif use(UiState.trailsOwned)[trail.id] then
			return "Owned"
		elseif use(UiState.dollars) >= trail.price then
			return "Affordable"
		end
		return "TooExpensive"
	end)
	local equipped = scope:Computed(function(use)
		return use(state) == "Equipped"
	end)

	local sparkles = {}
	for index, spot in SPARKLES do
		table.insert(sparkles, sparkle(scope, index, spot, order, if eternal then rgb(255, 190, 60) else color))
	end

	return scope:New("Frame")({
		Name = trail.id,
		LayoutOrder = order,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
		[Children] = {
			-- The card: flat and bright in the trail's colour, a little lighter at the top, with a grid of raised
			-- squares and a dark outline (gold, and thicker, on the trail being worn).
			scope:New("Frame")({
				Name = "Frame",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = color,
				ZIndex = 1,
				ClipsDescendants = true,
				[Children] = {
					Widgets.corner(scope, 3),
					scope:New("UIGradient")({
						Color = if eternal then rainbow() else ColorSequence.new(WHITE, rgb(218, 218, 218)),
						Rotation = if eternal
							then scope:Computed(function(use)
								return (use(UiState.stationClock) * RAINBOW_SPEED) % 360
							end)
							else 90,
					}),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = scope:Computed(function(use)
							return if use(equipped) then Theme.YOLK else OUTLINE
						end),
						Thickness = scope:Computed(function(use)
							return if use(equipped) then 5 else 3
						end),
					}),
					grid(scope, Vector2.new(WIDTH, HEIGHT), 0.9, 0.78),
				},
			}),
			Widgets.text(scope, {
				Name = "TrailName",
				Position = UDim2.fromOffset(MARGIN, NAME_TOP),
				Size = UDim2.new(1, -MARGIN * 2, 0, 26),
				Font = NAME_FONT,
				Text = trail.name,
				TextColor3 = WHITE,
				TextScaled = true,
				MaxTextSize = 19,
				Stroke = 2,
				StrokeColor = OUTLINE,
				ZIndex = 4,
			}),
			scope:New("TextLabel")({
				Name = "Rarity",
				Position = UDim2.fromOffset(MARGIN, LEVEL_TOP),
				Size = UDim2.new(1, -MARGIN * 2, 0, 30),
				BackgroundTransparency = 1,
				Font = BLOCK_FONT,
				RichText = true,
				Text = levelText(trail, order),
				TextColor3 = WHITE,
				TextScaled = true,
				ZIndex = 4,
				[Children] = {
					Widgets.stroke(scope, 2.5, OUTLINE),
					scope:New("UITextSizeConstraint")({ MaxTextSize = 23 }),
				},
			}),
			-- The cream picture box, with its own faint grid, a dark edge and sparkles behind the runner.
			scope:New("Frame")({
				Name = "PictureBox",
				Position = UDim2.fromOffset(MARGIN, BOX_TOP),
				Size = UDim2.fromOffset(BOX_SIZE, BOX_SIZE),
				BackgroundColor3 = CREAM,
				ClipsDescendants = true,
				ZIndex = 2,
				[Children] = {
					Widgets.corner(scope, 4),
					scope:New("UIGradient")({ Color = ColorSequence.new(WHITE, rgb(232, 228, 220)), Rotation = 90 }),
					Widgets.border(scope, 3, OUTLINE),
					grid(scope, Vector2.new(BOX_SIZE, BOX_SIZE), 0.955, 0.5),
					sparkles,
				},
			}),
			picture(scope, trail, figure),
			-- The boost, on a strip in a dark shade of the card's colour: "x4 Stamina".
			scope:New("TextLabel")({
				Name = "Boost",
				Position = UDim2.fromOffset(MARGIN, BOOST_TOP),
				Size = UDim2.new(1, -MARGIN * 2, 0, 40),
				BackgroundColor3 = if eternal then rgb(70, 30, 120) else color:Lerp(BLACK, 0.55),
				BackgroundTransparency = 0.15,
				Font = BLOCK_FONT,
				RichText = true,
				Text = `<font color="{BOOST_GREEN}">x{trail.stamina}</font> Stamina`,
				TextColor3 = WHITE,
				TextScaled = true,
				ZIndex = 4,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.stroke(scope, 2.5, OUTLINE),
					Widgets.padding(scope, 4, 8),
					scope:New("UITextSizeConstraint")({ MaxTextSize = 28 }),
				},
			}),
			actionButton(scope, state, {
				Text = scope:Computed(function(use)
					local current = use(state)
					if current == "Equipped" then
						return "Equipped"
					elseif current == "Owned" then
						return "Equip"
					end
					return money(trail.price)
				end),
				OnActivated = function()
					if Fusion.peek(UiState.trailsOwned)[trail.id] then
						UiState.actions.equipTrail(trail.id)
					else
						UiState.actions.buyTrail(trail.id)
					end
				end,
			}),
		},
	})
end

return TrailCards
