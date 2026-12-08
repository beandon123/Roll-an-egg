-- The pictures on the HUD's tab buttons (Ui/IconButton), drawn from frames in a glossy cartoon style after the
-- owner's references (30 Nov 2026: big illustrated icons with thick dark outlines), in the game's own art: a shopping
-- bag with an egg on it (Shop), an open book with an egg and a paw on its pages (Index), a gear (Settings), a cracked
-- spotted egg in a straw nest (Eggs), a coral paw print (Pets), a saddle (Ride) and a little red-roofed house with an
-- egg by its door (the Plot button); and for the reward tiles at the top right (Ui/RewardPanels), a calendar page
-- with a gold star (Daily), a pink present with a gold bow (Gifts) and a prize wheel with its pointer (Spin). Each
-- fills its parent (drawn for
-- about 100 x 100 pixels) and is named for what it shows ("BagPicture").
--
-- Every piece is placed in fractions of the picture, so a picture can be drawn at any size. Pieces are stacked in
-- the order given (each a ZIndex above the one before).

local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local HudIcons = {}

local WHITE = Color3.new(1, 1, 1)
-- The dark brown outline round every piece.
local OUTLINE = Color3.fromRGB(48, 26, 30)
local OUTLINE_WIDTH = 3

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Options for a piece: `color`, or `gradient` ({ light, deep, rotation }: 90 runs top to bottom, 0 left to right),
-- `corner` (how round, 0.5 for a pill or a round), `rotation` (degrees), `outline` (its thickness, none if left out),
-- `transparency`, and `children`.
type Options = {
	color: Color3?,
	gradient: { any }?,
	corner: number?,
	rotation: number?,
	outline: number?,
	transparency: number?,
	children: { any }?,
}

-- A piece centred at (x, y), `w` by `h`, all in fractions of the picture (or of the piece it sits in).
local function blob(scope, name: string, x: number, y: number, w: number, h: number, options: Options?)
	local o: Options = options or {}
	local children: { any } = { scope:New("UICorner")({ CornerRadius = UDim.new(o.corner or 0.5, 0) }) }
	if o.gradient then
		table.insert(
			children,
			scope:New("UIGradient")({
				Color = ColorSequence.new(o.gradient[1], o.gradient[2]),
				Rotation = o.gradient[3] or 90,
			})
		)
	end
	if o.outline then
		table.insert(
			children,
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = OUTLINE,
				Thickness = o.outline,
			})
		)
	end
	for _, child in o.children or {} do
		table.insert(children, child)
	end
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		Rotation = o.rotation or 0,
		BackgroundColor3 = if o.gradient then WHITE else (o.color or WHITE),
		BackgroundTransparency = o.transparency or 0,
		BorderSizePixel = 0,
		[Children] = children,
	})
end

-- Stacks pieces in the order given, each above the one before.
local function stack(pieces: { any })
	for index, piece in pieces do
		piece.ZIndex = index
	end
	return pieces
end

-- A picture filling its parent, made of `pieces` (bottom first).
local function picture(scope, name: string, pieces: { any })
	return scope:New("Frame")({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = stack(pieces),
	})
end

-- A shine: a soft white oval.
local function gloss(scope, x: number, y: number, w: number, h: number, rotation: number?)
	return blob(scope, "Gloss", x, y, w, h, { color = WHITE, transparency = 0.5, rotation = rotation })
end

-- A twinkle: a four-pointed sparkle, two crossed points round a bright middle.
local function sparkle(scope, x: number, y: number, size: number, color: Color3?)
	local tint = color or rgb(255, 244, 150)
	return scope:New("Frame")({
		Name = "Sparkle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(size, size),
		BackgroundTransparency = 1,
		[Children] = stack({
			blob(scope, "Tall", 0.5, 0.5, 0.26, 1, { color = tint }),
			blob(scope, "Wide", 0.5, 0.5, 1, 0.26, { color = tint }),
			blob(scope, "Middle", 0.5, 0.5, 0.34, 0.34, { color = WHITE }),
		}),
	})
end

-- An egg's shape, smooth and crisp: as if a string were pulled tight round four circles, from a small one at the top
-- to the widest at the bottom, which follows a real egg's curve closely (frames have no curves of their own but
-- circles). Each circle is { radius in widths, where its middle sits between the top circle's and the bottom one's }.
local EGG_CIRCLES = { { 0.3, 0 }, { 0.42, 0.4 }, { 0.49, 0.85 }, { 0.5, 1 } }

-- The egg's shape in `color`, filling a frame `aspect` (its width over its height) wide, `grow` pixels bigger all
-- round (for its outline, drawn behind). It is made of the circles, a bar down the middle of each pair, and a strip
-- along each side whose outer edge runs from one circle to the next.
local function eggShape(scope, name: string, color: Color3, aspect: number, grow: number)
	-- Measured in the egg's widths, downwards from its top.
	local height = 1 / aspect
	local topY = EGG_CIRCLES[1][1]
	local bottomY = height - EGG_CIRCLES[#EGG_CIRCLES][1]
	local circles = {}
	for _, circle in EGG_CIRCLES do
		table.insert(circles, { radius = circle[1], y = topY + (bottomY - topY) * circle[2] })
	end
	local function part(partName: string, x: number, y: number, w: number, h: number, rotation: number, round: boolean)
		return scope:New("Frame")({
			Name = partName,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + x, y / height),
			Size = UDim2.new(w, grow * 2, h / height, grow * 2),
			Rotation = rotation,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			[Children] = if round then { scope:New("UICorner")({ CornerRadius = UDim.new(0.5, 0) }) } else nil,
		})
	end
	local parts = {}
	for index, circle in circles do
		table.insert(parts, part("Circle" .. index, 0, circle.y, circle.radius * 2, circle.radius * 2, 0, true))
	end
	for index = 1, #circles - 1 do
		local upper, lower = circles[index], circles[index + 1]
		local between = lower.y - upper.y
		local lean = math.asin((lower.radius - upper.radius) / between)
		local narrower = math.min(upper.radius, lower.radius)
		local thickness = narrower * 0.6
		table.insert(parts, part("Bar" .. index, 0, (upper.y + lower.y) / 2, narrower * 2, between, 0, false))
		for _, side in { 1, -1 } do
			-- The side's outward direction (out, and a little up), and the middle of its edge between the circles.
			local outX, outY = side * math.cos(lean), -math.sin(lean)
			local edgeX = (upper.radius + lower.radius) / 2 * outX
			local edgeY = (upper.y + lower.y) / 2 + (upper.radius + lower.radius) / 2 * outY
			table.insert(
				parts,
				part(
					(if side == 1 then "Right" else "Left") .. index,
					edgeX - outX * thickness / 2,
					edgeY - outY * thickness / 2,
					thickness,
					between * math.cos(lean),
					-side * math.deg(lean),
					false
				)
			)
		end
	end
	return scope:New("Frame")({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = parts,
	})
end

-- A spotted egg centred at (x, y), `w` by `h` (best about 0.78 as wide as tall), with a smooth dark outline, a
-- shadow down its lower right, spots and a shine. With `cracked`, a zigzag crack across its top.
local function egg(scope, name: string, x: number, y: number, w: number, h: number, cracked: boolean?)
	-- The pictures are square, so the egg's shape keeps the proportions it is given here.
	local aspect = w / h
	local pieces = {
		eggShape(scope, "Outline", OUTLINE, aspect, 2.5),
		eggShape(scope, "Shadow", rgb(230, 200, 156), aspect, 0),
		-- The lit part: the same shape a little smaller, up and to the left, leaving a shadow along the lower right.
		scope:New("Frame")({
			Name = "Lit",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.46, 0.465),
			Size = UDim2.fromScale(0.86, 0.86),
			BackgroundTransparency = 1,
			[Children] = { eggShape(scope, "Shell", rgb(255, 251, 236), aspect, 0) },
		}),
		blob(scope, "SpotGreen", 0.62, 0.62, 0.22, 0.17, { color = rgb(120, 210, 90), rotation = 20 }),
		blob(scope, "SpotOrange", 0.36, 0.76, 0.18, 0.13, { color = rgb(255, 150, 60), rotation = -15 }),
		blob(scope, "SpotGreenSmall", 0.32, 0.47, 0.12, 0.09, { color = rgb(120, 210, 90) }),
		blob(scope, "SpotOrangeSmall", 0.68, 0.36, 0.11, 0.08, { color = rgb(255, 150, 60) }),
		gloss(scope, 0.31, 0.3, 0.14, 0.22, 18),
	}
	if cracked then
		-- One jagged crack across the top, its strokes joined end to end (strokes with gaps between them read as a
		-- pair of closed eyes). Points are in fractions of the egg; lengths and angles are worked out in its widths,
		-- as the egg is taller than it is wide.
		local points = { { 0.2, 0.36 }, { 0.32, 0.29 }, { 0.42, 0.37 }, { 0.53, 0.3 }, { 0.62, 0.38 }, { 0.74, 0.31 } }
		for index = 1, #points - 1 do
			local from, to = points[index], points[index + 1]
			local across, down = to[1] - from[1], (to[2] - from[2]) / aspect
			table.insert(
				pieces,
				blob(
					scope,
					"Crack" .. index,
					(from[1] + to[1]) / 2,
					(from[2] + to[2]) / 2,
					math.sqrt(across * across + down * down) + 0.03,
					0.035,
					{
						color = OUTLINE,
						rotation = math.deg(math.atan2(down, across)),
					}
				)
			)
		end
	end
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundTransparency = 1,
		[Children] = stack(pieces),
	})
end

-- A paw print centred at (x, y), `size` across: a big pad and four toes.
local function paw(scope, x: number, y: number, size: number, color: Color3)
	return scope:New("Frame")({
		Name = "Paw",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(size, size),
		BackgroundTransparency = 1,
		[Children] = stack({
			blob(scope, "Pad", 0.5, 0.68, 0.56, 0.44, { color = color }),
			blob(scope, "ToeOuterLeft", 0.13, 0.4, 0.2, 0.26, { color = color, rotation = -25 }),
			blob(scope, "ToeLeft", 0.36, 0.17, 0.2, 0.28, { color = color, rotation = -8 }),
			blob(scope, "ToeRight", 0.64, 0.17, 0.2, 0.28, { color = color, rotation = 8 }),
			blob(scope, "ToeOuterRight", 0.87, 0.4, 0.2, 0.26, { color = color, rotation = 25 }),
		}),
	})
end

-- A ring (a round with only its edge drawn) centred at (x, y): an outline round a coloured band.
local function ring(scope, name: string, x: number, y: number, w: number, h: number, color: Color3, width: number)
	local function band(bandName: string, tint: Color3, thickness: number)
		return scope:New("Frame")({
			Name = bandName,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			[Children] = {
				scope:New("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
				scope:New("UIStroke")({ Color = tint, Thickness = thickness }),
			},
		})
	end
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundTransparency = 1,
		[Children] = stack({
			band("Edge", OUTLINE, width + OUTLINE_WIDTH * 2),
			band("Band", color, width),
		}),
	})
end

----------------------------------------------------------------------------------------------------------------
-- The pictures

-- Shop: an orange shopping bag with a red band round its top, a gold handle, a spotted egg on its front, a shine and
-- a sparkle.
function HudIcons.bag(scope)
	return picture(scope, "BagPicture", {
		ring(scope, "Handle", 0.5, 0.3, 0.42, 0.42, rgb(255, 214, 90), 4),
		blob(scope, "Body", 0.5, 0.63, 0.8, 0.6, {
			gradient = { rgb(255, 206, 70), rgb(246, 124, 26) },
			corner = 0.16,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Band", 0.5, 0.39, 0.8, 0.13, {
			gradient = { rgb(255, 96, 104), rgb(210, 40, 74) },
			corner = 0.3,
			outline = OUTLINE_WIDTH,
		}),
		gloss(scope, 0.24, 0.6, 0.1, 0.28, 8),
		egg(scope, "Egg", 0.55, 0.67, 0.27, 0.35),
		sparkle(scope, 0.86, 0.24, 0.2),
	})
end

-- Inventory: a chunky green backpack with a loop on top, a spotted egg peeking out of its open top, a big front
-- pocket under a darker flap with a gold buckle, two straps down its front, a shine and a sparkle.
function HudIcons.backpack(scope)
	local green = { rgb(120, 222, 84), rgb(42, 150, 54) }
	local deep = { rgb(70, 170, 64), rgb(28, 112, 46) }
	return picture(scope, "BackpackPicture", {
		ring(scope, "Loop", 0.5, 0.16, 0.3, 0.24, rgb(46, 128, 50), 4),
		egg(scope, "Egg", 0.6, 0.27, 0.3, 0.36),
		blob(scope, "Body", 0.5, 0.6, 0.78, 0.7, { gradient = green, corner = 0.28, outline = OUTLINE_WIDTH }),
		blob(scope, "StrapLeft", 0.3, 0.6, 0.09, 0.62, { color = rgb(36, 110, 44), corner = 0.3 }),
		blob(scope, "StrapRight", 0.7, 0.6, 0.09, 0.62, { color = rgb(36, 110, 44), corner = 0.3 }),
		blob(scope, "Pocket", 0.5, 0.73, 0.56, 0.34, { gradient = deep, corner = 0.24, outline = OUTLINE_WIDTH }),
		blob(scope, "Flap", 0.5, 0.6, 0.6, 0.16, {
			gradient = { rgb(62, 150, 58), rgb(30, 104, 42) },
			corner = 0.4,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Buckle", 0.5, 0.67, 0.16, 0.12, {
			gradient = { rgb(255, 236, 120), rgb(240, 168, 40) },
			corner = 0.25,
			outline = 2,
		}),
		gloss(scope, 0.22, 0.48, 0.09, 0.24, 8),
		sparkle(scope, 0.86, 0.2, 0.2),
	})
end

-- Index: an open book, a blue cover behind two cream pages, a spotted egg drawn on the left page and a paw on the
-- right, a red ribbon hanging below, and a sparkle.
function HudIcons.book(scope)
	local function page(name: string, left: boolean)
		return blob(scope, name, if left then 0.29 else 0.71, 0.5, 0.42, 0.58, {
			gradient = if left
				then { rgb(255, 252, 240), rgb(226, 212, 184), 0 }
				else { rgb(226, 212, 184), rgb(255, 252, 240), 0 },
			corner = 0.12,
			outline = 2.5,
		})
	end
	return picture(scope, "BookPicture", {
		blob(scope, "Ribbon", 0.64, 0.83, 0.09, 0.24, { color = rgb(235, 60, 70), corner = 0.2, outline = 2.5 }),
		blob(scope, "Cover", 0.5, 0.55, 0.96, 0.62, {
			gradient = { rgb(96, 190, 255), rgb(46, 104, 226) },
			corner = 0.14,
			outline = OUTLINE_WIDTH,
		}),
		page("LeftPage", true),
		page("RightPage", false),
		egg(scope, "Egg", 0.29, 0.45, 0.18, 0.24),
		blob(scope, "LeftLine1", 0.29, 0.64, 0.24, 0.03, { color = rgb(196, 180, 150) }),
		blob(scope, "LeftLine2", 0.29, 0.7, 0.18, 0.03, { color = rgb(196, 180, 150) }),
		paw(scope, 0.71, 0.45, 0.2, rgb(255, 140, 50)),
		blob(scope, "RightLine1", 0.71, 0.64, 0.24, 0.03, { color = rgb(196, 180, 150) }),
		blob(scope, "RightLine2", 0.71, 0.7, 0.18, 0.03, { color = rgb(196, 180, 150) }),
		gloss(scope, 0.17, 0.35, 0.06, 0.16, 0),
		sparkle(scope, 0.88, 0.2, 0.2),
	})
end

-- Settings: a steel-blue gear with eight teeth round a gold hub, and a shine.
function HudIcons.gear(scope)
	local steel = rgb(160, 176, 206)
	local pieces = {}
	-- The teeth and the wheel twice: first a little bigger in the outline's colour, then in steel on top, so the
	-- outline runs round the whole gear and not between its parts.
	for _, layer in { { "Edge", OUTLINE, 6 }, { "", steel, 0 } } do
		local tint, grow = layer[2] :: Color3, layer[3] :: number
		for index = 0, 7 do
			local angle = math.rad(index * 45)
			local tooth = blob(
				scope,
				layer[1] .. "Tooth" .. index,
				0.5 + math.sin(angle) * 0.36,
				0.5 - math.cos(angle) * 0.36,
				0.2,
				0.22,
				{
					color = tint,
					corner = 0.2,
					rotation = index * 45,
				}
			)
			tooth.Size = UDim2.new(0.2, grow, 0.22, grow)
			table.insert(pieces, tooth)
		end
		local wheel = blob(scope, layer[1] .. "Wheel", 0.5, 0.5, 0.72, 0.72, {
			color = tint,
			gradient = if grow == 0 then { rgb(206, 218, 240), rgb(118, 134, 170) } else nil,
		})
		wheel.Size = UDim2.new(0.72, grow, 0.72, grow)
		table.insert(pieces, wheel)
	end
	table.insert(
		pieces,
		blob(scope, "Hub", 0.5, 0.5, 0.36, 0.36, {
			gradient = { rgb(255, 222, 100), rgb(232, 150, 30) },
			outline = OUTLINE_WIDTH,
		})
	)
	table.insert(pieces, blob(scope, "Hole", 0.5, 0.5, 0.14, 0.14, { color = OUTLINE }))
	table.insert(pieces, gloss(scope, 0.33, 0.27, 0.22, 0.1, -35))
	return picture(scope, "GearPicture", pieces)
end

-- Plot: a little cream house with a red roof and a chimney, a round window, a brown door, and a spotted egg by the
-- door.
function HudIcons.house(scope)
	local roof = { rgb(255, 104, 88), rgb(206, 40, 52) }
	local wall = { rgb(255, 246, 222), rgb(236, 206, 156) }
	return picture(scope, "HousePicture", {
		blob(scope, "Chimney", 0.71, 0.26, 0.12, 0.22, { color = rgb(190, 90, 60), corner = 0.15, outline = 2.5 }),
		-- The wall under the roof's peak: a square turned on its corner, its bottom half hidden by the wall below.
		blob(scope, "Gable", 0.5, 0.47, 0.44, 0.44, { gradient = wall, corner = 0.08, rotation = 45, outline = 2.5 }),
		blob(scope, "Wall", 0.5, 0.7, 0.66, 0.44, { gradient = wall, corner = 0.12, outline = OUTLINE_WIDTH }),
		blob(scope, "RoofLeft", 0.33, 0.39, 0.56, 0.15, {
			gradient = roof,
			corner = 0.4,
			rotation = -38,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "RoofRight", 0.67, 0.39, 0.56, 0.15, {
			gradient = roof,
			corner = 0.4,
			rotation = 38,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Peak", 0.5, 0.22, 0.15, 0.15, { gradient = roof, outline = OUTLINE_WIDTH }),
		blob(scope, "Window", 0.5, 0.45, 0.15, 0.15, {
			gradient = { rgb(150, 230, 255), rgb(60, 160, 236) },
			outline = 2.5,
		}),
		blob(scope, "Door", 0.42, 0.78, 0.18, 0.28, {
			gradient = { rgb(196, 120, 70), rgb(140, 76, 40) },
			corner = 0.3,
			outline = 2.5,
		}),
		blob(scope, "Knob", 0.47, 0.8, 0.04, 0.04, { color = rgb(255, 214, 90) }),
		egg(scope, "Egg", 0.7, 0.8, 0.2, 0.25),
		gloss(scope, 0.27, 0.62, 0.06, 0.16, 0),
	})
end

-- Eggs: a cracked, spotted egg sitting in a straw nest, with sparkles round it.
function HudIcons.nest(scope)
	local straw = rgb(250, 218, 136)
	local strawDark = rgb(150, 92, 40)
	-- A thin stalk of straw: `x`, `y`, `length` and `rotation`, pale or dark.
	local function stalk(name: string, x: number, y: number, length: number, rotation: number, dark: boolean?)
		return blob(scope, name, x, y, length, 0.055, {
			color = if dark then strawDark else straw,
			rotation = rotation,
		})
	end
	-- Loose straws poking out of the nest's sides, behind it.
	local loose = {}
	for index, spec in { { 0.06, 0.7, -28 }, { 0.1, 0.63, -52 }, { 0.94, 0.7, 28 }, { 0.9, 0.63, 52 } } do
		table.insert(
			loose,
			blob(scope, "Loose" .. index, spec[1], spec[2], 0.2, 0.05, {
				color = straw,
				rotation = spec[3],
				outline = 1.5,
			})
		)
	end
	-- The nest's front lip: its lower half again, in front of the egg's bottom, woven from pale and dark straws.
	local woven = {}
	for index, spec in
		{
			{ 0.14, 0.3, 18, false },
			{ 0.32, 0.5, -14, true },
			{ 0.3, 0.22, -10, false },
			{ 0.5, 0.42, 12, false },
			{ 0.52, 0.72, -8, true },
			{ 0.68, 0.26, 16, false },
			{ 0.7, 0.58, -18, false },
			{ 0.86, 0.36, -22, true },
		}
	do
		table.insert(woven, stalk("Straw" .. index, spec[1], spec[2], 0.3, spec[3], spec[4]))
	end
	local lip = scope:New("Frame")({
		Name = "Lip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.76),
		Size = UDim2.fromScale(1, 0.22),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		[Children] = stack({
			blob(scope, "Front", 0.5, 0, 0.96, 1.6, {
				gradient = { rgb(222, 158, 74), rgb(150, 92, 40) },
				outline = OUTLINE_WIDTH,
			}),
			scope:New("Frame")({
				Name = "Straws",
				Size = UDim2.fromScale(1, 0.75),
				BackgroundTransparency = 1,
				[Children] = stack(woven),
			}),
		}),
	})
	local pieces = {}
	for _, piece in loose do
		table.insert(pieces, piece)
	end
	for _, piece in
		{
			blob(scope, "Nest", 0.5, 0.76, 0.96, 0.35, {
				gradient = { rgb(196, 128, 56), rgb(120, 70, 30) },
				outline = OUTLINE_WIDTH,
			}),
			egg(scope, "Egg", 0.5, 0.42, 0.62, 0.78, true),
			lip,
			sparkle(scope, 0.12, 0.2, 0.2),
			sparkle(scope, 0.88, 0.32, 0.15, WHITE),
		}
	do
		table.insert(pieces, piece)
	end
	return picture(scope, "NestPicture", pieces)
end

-- Pets: a big glossy coral paw print, and a sparkle (after the owner's reference of 30 Nov 2026).
function HudIcons.paw(scope)
	local coral = rgb(250, 100, 76)
	local light = rgb(255, 164, 136)
	-- { name, x, y, w, h, rotation }: the pad (three rounds and a pill overlapping) and the four toes.
	local shapes = {
		{ "PadTop", 0.5, 0.6, 0.38, 0.34, 0 },
		{ "PadLeft", 0.35, 0.74, 0.3, 0.28, 0 },
		{ "PadRight", 0.65, 0.74, 0.3, 0.28, 0 },
		{ "PadBottom", 0.5, 0.8, 0.46, 0.2, 0 },
		{ "ToeOuterLeft", 0.15, 0.43, 0.2, 0.26, -28 },
		{ "ToeLeft", 0.36, 0.21, 0.21, 0.28, -10 },
		{ "ToeRight", 0.64, 0.21, 0.21, 0.28, 10 },
		{ "ToeOuterRight", 0.85, 0.43, 0.2, 0.26, 28 },
	}
	local pieces = {}
	-- Every shape twice: first a little bigger in the outline's colour, then in coral on top, so the outline runs
	-- round the pad and not between its parts. The toes are lighter at the top.
	for _, layer in { { "Edge", OUTLINE, OUTLINE_WIDTH * 2 }, { "", coral, 0 } } do
		local prefix, tint, grow = layer[1] :: string, layer[2] :: Color3, layer[3] :: number
		for _, shape in shapes do
			local name = shape[1] :: string
			local w, h = shape[4] :: number, shape[5] :: number
			local piece = blob(scope, prefix .. name, shape[2], shape[3], w, h, {
				color = tint,
				gradient = if grow == 0 and string.find(name, "Toe") then { light, coral } else nil,
				rotation = shape[6],
			})
			piece.Size = UDim2.new(w, grow, h, grow)
			table.insert(pieces, piece)
		end
	end
	for _, piece in
		{
			blob(scope, "PadLight", 0.46, 0.63, 0.3, 0.18, { color = light }),
			gloss(scope, 0.4, 0.6, 0.14, 0.07, -15),
			gloss(scope, 0.12, 0.37, 0.05, 0.08, -28),
			gloss(scope, 0.33, 0.15, 0.06, 0.09, -10),
			gloss(scope, 0.61, 0.15, 0.06, 0.09, 10),
			gloss(scope, 0.82, 0.37, 0.05, 0.08, 28),
			sparkle(scope, 0.9, 0.12, 0.18, WHITE),
		}
	do
		table.insert(pieces, piece)
	end
	return picture(scope, "PawPicture", pieces)
end

-- A round-faced orange fox cub with big shiny eyes, sitting on a patch of grass, and a sparkle: the Pets tab's
-- picture until the paw replaced it (30 Nov 2026), kept in case it comes back.
function HudIcons.pet(scope)
	local fur = { rgb(255, 176, 72), rgb(236, 106, 30) }
	return picture(scope, "PetPicture", {
		blob(scope, "GrassSide", 0.5, 0.88, 0.94, 0.22, { color = rgb(56, 128, 44), outline = OUTLINE_WIDTH }),
		blob(scope, "Grass", 0.5, 0.83, 0.94, 0.22, {
			gradient = { rgb(140, 230, 90), rgb(76, 176, 56) },
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Tail", 0.8, 0.66, 0.24, 0.16, { gradient = fur, rotation = -40, outline = OUTLINE_WIDTH }),
		blob(scope, "TailTip", 0.88, 0.58, 0.1, 0.1, { color = rgb(255, 248, 236) }),
		blob(scope, "Body", 0.5, 0.72, 0.46, 0.26, { gradient = fur, corner = 0.45, outline = OUTLINE_WIDTH }),
		blob(scope, "PawLeft", 0.4, 0.82, 0.13, 0.09, { color = rgb(255, 248, 236), outline = 2.5 }),
		blob(scope, "PawRight", 0.6, 0.82, 0.13, 0.09, { color = rgb(255, 248, 236), outline = 2.5 }),
		blob(
			scope,
			"EarLeft",
			0.27,
			0.2,
			0.22,
			0.22,
			{ gradient = fur, corner = 0.18, rotation = 22, outline = OUTLINE_WIDTH }
		),
		blob(
			scope,
			"EarRight",
			0.73,
			0.2,
			0.22,
			0.22,
			{ gradient = fur, corner = 0.18, rotation = -22, outline = OUTLINE_WIDTH }
		),
		blob(scope, "InnerEarLeft", 0.29, 0.23, 0.1, 0.1, { color = rgb(255, 160, 170), corner = 0.2, rotation = 22 }),
		blob(
			scope,
			"InnerEarRight",
			0.71,
			0.23,
			0.1,
			0.1,
			{ color = rgb(255, 160, 170), corner = 0.2, rotation = -22 }
		),
		blob(scope, "Head", 0.5, 0.42, 0.66, 0.54, { gradient = fur, outline = OUTLINE_WIDTH }),
		blob(scope, "Muzzle", 0.5, 0.55, 0.36, 0.2, { color = rgb(255, 248, 236) }),
		blob(scope, "CheekLeft", 0.26, 0.52, 0.1, 0.06, { color = rgb(255, 120, 140), transparency = 0.35 }),
		blob(scope, "CheekRight", 0.74, 0.52, 0.1, 0.06, { color = rgb(255, 120, 140), transparency = 0.35 }),
		blob(scope, "EyeLeft", 0.37, 0.41, 0.11, 0.14, { color = OUTLINE }),
		blob(scope, "EyeRight", 0.63, 0.41, 0.11, 0.14, { color = OUTLINE }),
		blob(scope, "ShineLeft", 0.35, 0.38, 0.045, 0.05, { color = WHITE }),
		blob(scope, "ShineRight", 0.61, 0.38, 0.045, 0.05, { color = WHITE }),
		blob(scope, "Nose", 0.5, 0.52, 0.09, 0.06, { color = OUTLINE }),
		gloss(scope, 0.33, 0.26, 0.16, 0.08, -20),
		sparkle(scope, 0.9, 0.22, 0.18),
	})
end

-- Ride: a brown leather saddle seen from the side: a tall back, a horn with a round knob, a red cushion on the seat,
-- and a stitched flap with a gold stirrup hanging below.
function HudIcons.saddle(scope)
	local leather = { rgb(214, 136, 70), rgb(134, 72, 32) }
	local deep = { rgb(170, 98, 46), rgb(100, 52, 22) }
	return picture(scope, "SaddlePicture", {
		-- The flap hanging down its side, with the stirrup on its strap below.
		blob(scope, "Strap", 0.5, 0.74, 0.08, 0.26, { color = rgb(110, 58, 24), corner = 0.2, outline = 2.5 }),
		ring(scope, "Stirrup", 0.5, 0.88, 0.26, 0.15, rgb(255, 210, 80), 4),
		blob(scope, "Flap", 0.5, 0.62, 0.4, 0.3, { gradient = deep, corner = 0.3, outline = OUTLINE_WIDTH }),
		blob(scope, "StitchLeft", 0.36, 0.64, 0.035, 0.035, { color = rgb(255, 214, 140) }),
		blob(scope, "StitchMiddle", 0.5, 0.7, 0.035, 0.035, { color = rgb(255, 214, 140) }),
		blob(scope, "StitchRight", 0.64, 0.64, 0.035, 0.035, { color = rgb(255, 214, 140) }),
		-- The tall back on the right, and the horn with its round knob on the left.
		blob(
			scope,
			"Back",
			0.8,
			0.34,
			0.2,
			0.4,
			{ gradient = leather, corner = 0.5, rotation = 22, outline = OUTLINE_WIDTH }
		),
		blob(
			scope,
			"Horn",
			0.22,
			0.34,
			0.11,
			0.24,
			{ gradient = leather, corner = 0.5, rotation = -16, outline = OUTLINE_WIDTH }
		),
		blob(scope, "Knob", 0.19, 0.22, 0.15, 0.11, { gradient = leather, outline = OUTLINE_WIDTH }),
		-- The seat between them, dipping in the middle, with its red cushion.
		blob(scope, "Seat", 0.5, 0.46, 0.84, 0.22, { gradient = leather, corner = 0.5, outline = OUTLINE_WIDTH }),
		blob(scope, "Cushion", 0.52, 0.42, 0.5, 0.12, {
			gradient = { rgb(255, 100, 100), rgb(196, 40, 56) },
			outline = 2.5,
		}),
		blob(scope, "StudLeft", 0.2, 0.47, 0.07, 0.07, { color = rgb(255, 214, 90), outline = 1.5 }),
		blob(scope, "StudRight", 0.8, 0.47, 0.07, 0.07, { color = rgb(255, 214, 90), outline = 1.5 }),
		gloss(scope, 0.42, 0.4, 0.16, 0.045, -4),
		gloss(scope, 0.76, 0.24, 0.05, 0.14, 22),
		sparkle(scope, 0.9, 0.12, 0.18),
	})
end

-- Daily rewards: a cream calendar page under a red top with two gold rings, rows of little day squares (the last
-- one gold), and a big gold star over its corner.
function HudIcons.calendar(scope)
	local pieces = {
		blob(scope, "Page", 0.5, 0.56, 0.8, 0.72, {
			gradient = { rgb(255, 252, 240), rgb(232, 220, 196) },
			corner = 0.14,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Top", 0.5, 0.3, 0.8, 0.2, {
			gradient = { rgb(255, 104, 110), rgb(214, 40, 70) },
			corner = 0.3,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "RingLeft", 0.32, 0.2, 0.09, 0.2, { color = rgb(255, 214, 90), corner = 0.5, outline = 2.5 }),
		blob(scope, "RingRight", 0.68, 0.2, 0.09, 0.2, { color = rgb(255, 214, 90), corner = 0.5, outline = 2.5 }),
	}
	for row = 0, 1 do
		for column = 0, 2 do
			local last = row == 1 and column == 2
			table.insert(
				pieces,
				blob(scope, `Day{row * 3 + column + 1}`, 0.28 + column * 0.2, 0.52 + row * 0.2, 0.14, 0.13, {
					color = if last then rgb(255, 196, 40) else rgb(196, 182, 156),
					corner = 0.25,
					outline = if last then 2 else nil,
				})
			)
		end
	end
	table.insert(pieces, gloss(scope, 0.2, 0.58, 0.06, 0.24, 0))
	table.insert(pieces, sparkle(scope, 0.82, 0.76, 0.34, rgb(255, 210, 60)))
	return picture(scope, "CalendarPicture", pieces)
end

-- Playtime gifts: a pink present, its lid a little wider, a gold ribbon down its front and over the lid, a gold bow
-- of two loops on top, a shine and a sparkle.
function HudIcons.gift(scope)
	local gold = { rgb(255, 230, 100), rgb(244, 160, 30) }
	return picture(scope, "GiftPicture", {
		blob(scope, "LoopLeft", 0.36, 0.2, 0.26, 0.2, { gradient = gold, corner = 0.5, rotation = -24, outline = 2.5 }),
		blob(scope, "LoopRight", 0.64, 0.2, 0.26, 0.2, { gradient = gold, corner = 0.5, rotation = 24, outline = 2.5 }),
		blob(scope, "Box", 0.5, 0.66, 0.7, 0.5, {
			gradient = { rgb(255, 130, 190), rgb(220, 50, 130) },
			corner = 0.1,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Lid", 0.5, 0.38, 0.84, 0.18, {
			gradient = { rgb(255, 160, 206), rgb(236, 80, 150) },
			corner = 0.2,
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "RibbonDown", 0.5, 0.66, 0.16, 0.5, { gradient = gold, corner = 0.05, outline = 2 }),
		blob(scope, "RibbonLid", 0.5, 0.38, 0.18, 0.18, { gradient = gold, corner = 0.1, outline = 2 }),
		blob(scope, "Knot", 0.5, 0.27, 0.14, 0.12, { gradient = gold, corner = 0.5, outline = 2 }),
		gloss(scope, 0.26, 0.64, 0.07, 0.26, 0),
		sparkle(scope, 0.88, 0.5, 0.22),
	})
end

-- The Lucky Wheel: a round wheel in red with white spokes inside a gold rim, a gold hub, and a red pointer over its
-- top.
function HudIcons.wheel(scope)
	local pieces = {
		blob(scope, "Rim", 0.5, 0.55, 0.86, 0.86, {
			gradient = { rgb(255, 228, 100), rgb(240, 150, 20) },
			outline = OUTLINE_WIDTH,
		}),
		blob(scope, "Face", 0.5, 0.55, 0.7, 0.7, { gradient = { rgb(255, 96, 110), rgb(206, 30, 64) } }),
	}
	for k = 0, 3 do
		table.insert(
			pieces,
			blob(scope, `Spoke{k + 1}`, 0.5, 0.55, 0.1, 0.66, {
				color = if k % 2 == 0 then rgb(255, 250, 240) else rgb(120, 200, 255),
				corner = 0.5,
				rotation = k * 45,
			})
		)
	end
	table.insert(
		pieces,
		blob(scope, "Hub", 0.5, 0.55, 0.2, 0.2, { gradient = { rgb(255, 236, 130), rgb(230, 150, 20) }, outline = 2.5 })
	)
	table.insert(pieces, gloss(scope, 0.3, 0.38, 0.12, 0.2, -30))
	table.insert(
		pieces,
		blob(scope, "Pointer", 0.5, 0.12, 0.18, 0.18, {
			gradient = { rgb(255, 250, 240), rgb(220, 220, 230) },
			corner = 0.12,
			rotation = 45,
			outline = 2.5,
		})
	)
	table.insert(pieces, sparkle(scope, 0.88, 0.2, 0.2))
	return picture(scope, "WheelPicture", pieces)
end

return HudIcons
