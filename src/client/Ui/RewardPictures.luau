-- Pictures for the reward panels (Ui/RewardPanels), drawn from frames in the glossy cartoon style of the HUD's tab
-- pictures (Ui/HudIcons: thick dark outlines, bright faces fading light to deep, a shine and a sparkle):
--
-- * chest: the Treasure Chest of day 7, a wooden chest with gold bands and a gold lock, a purple gem on its lid and
--   gold coins spilling round it.
-- * present: a playtime gift, a box under a wider lid with a ribbon down its front and a bow of two loops on top, in
--   the colours asked for.
--
-- Each fills its parent (drawn for about 100 x 100 pixels), with every piece placed in fractions of the picture, so it
-- can be drawn at any size. Pieces are stacked in the order given.

local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local RewardPictures = {}

local WHITE = Color3.new(1, 1, 1)
local OUTLINE = Color3.fromRGB(48, 26, 30)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Gold, { light, deep }, for bands, bows and coins.
RewardPictures.GOLD = { rgb(255, 232, 110), rgb(240, 156, 24) }

type Options = {
	color: Color3?,
	gradient: { Color3 }?,
	corner: number?,
	rotation: number?,
	outline: number?,
	transparency: number?,
}

-- A piece centred at (x, y), `w` by `h`, in fractions of the picture.
local function piece(scope, name: string, x: number, y: number, w: number, h: number, options: Options?)
	local o: Options = options or {}
	local children: { any } = { scope:New("UICorner")({ CornerRadius = UDim.new(o.corner or 0.5, 0) }) }
	if o.gradient then
		table.insert(
			children,
			scope:New("UIGradient")({ Color = ColorSequence.new(o.gradient[1], o.gradient[2]), Rotation = 90 })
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

-- A picture filling its parent, made of `pieces` (bottom first, each a ZIndex above the one before).
local function picture(scope, name: string, pieces: { any })
	for index, entry in pieces do
		entry.ZIndex = index
	end
	return scope:New("Frame")({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = pieces,
	})
end

local function gloss(scope, x: number, y: number, w: number, h: number, rotation: number?)
	return piece(scope, "Gloss", x, y, w, h, { color = WHITE, transparency = 0.5, rotation = rotation })
end

-- A four-pointed twinkle: two crossed points round a white middle.
function RewardPictures.sparkle(scope, x: number, y: number, size: number, color: Color3?)
	local tint = color or rgb(255, 244, 150)
	return scope:New("Frame")({
		Name = "Sparkle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(size, size),
		BackgroundTransparency = 1,
		[Children] = {
			piece(scope, "Tall", 0.5, 0.5, 0.26, 1, { color = tint }),
			piece(scope, "Wide", 0.5, 0.5, 1, 0.26, { color = tint }),
			piece(scope, "Middle", 0.5, 0.5, 0.34, 0.34, { color = WHITE }),
		},
	})
end

-- A gold coin with a dark rim and a shine.
local function coin(scope, x: number, y: number, size: number)
	return piece(scope, "Coin", x, y, size, size * 0.86, { gradient = RewardPictures.GOLD, outline = 2.5 })
end

-- Day 7's Treasure Chest.
function RewardPictures.chest(scope)
	local wood = { rgb(190, 116, 56), rgb(122, 64, 28) }
	local lid = { rgb(214, 140, 72), rgb(152, 86, 38) }
	local gold = RewardPictures.GOLD
	return picture(scope, "ChestPicture", {
		-- Coins behind it.
		coin(scope, 0.2, 0.86, 0.2),
		coin(scope, 0.82, 0.84, 0.22),
		piece(scope, "Body", 0.5, 0.66, 0.8, 0.42, { gradient = wood, corner = 0.08, outline = 3 }),
		piece(scope, "Plank", 0.5, 0.7, 0.72, 0.03, { color = rgb(96, 48, 20), transparency = 0.3 }),
		piece(scope, "BandLeft", 0.25, 0.66, 0.1, 0.42, { gradient = gold, corner = 0.1, outline = 2 }),
		piece(scope, "BandRight", 0.75, 0.66, 0.1, 0.42, { gradient = gold, corner = 0.1, outline = 2 }),
		piece(scope, "Lid", 0.5, 0.36, 0.88, 0.3, { gradient = lid, corner = 0.4, outline = 3 }),
		piece(scope, "LidBandLeft", 0.25, 0.36, 0.1, 0.3, { gradient = gold, corner = 0.3, outline = 2 }),
		piece(scope, "LidBandRight", 0.75, 0.36, 0.1, 0.3, { gradient = gold, corner = 0.3, outline = 2 }),
		piece(scope, "Rim", 0.5, 0.48, 0.9, 0.07, { gradient = gold, corner = 0.3, outline = 2 }),
		piece(scope, "Lock", 0.5, 0.56, 0.16, 0.18, { gradient = gold, corner = 0.25, outline = 2.5 }),
		piece(scope, "Keyhole", 0.5, 0.57, 0.04, 0.08, { color = rgb(70, 36, 20), corner = 0.5 }),
		piece(scope, "Gem", 0.5, 0.27, 0.13, 0.13, {
			gradient = { rgb(230, 150, 255), rgb(140, 50, 220) },
			corner = 0.15,
			rotation = 45,
			outline = 2,
		}),
		gloss(scope, 0.3, 0.3, 0.2, 0.06, -8),
		gloss(scope, 0.16, 0.62, 0.04, 0.2, 0),
		coin(scope, 0.36, 0.9, 0.18),
		coin(scope, 0.64, 0.92, 0.16),
		RewardPictures.sparkle(scope, 0.86, 0.22, 0.24),
		RewardPictures.sparkle(scope, 0.12, 0.3, 0.16, WHITE),
	})
end

-- A present: `box` and `ribbon` are { light, deep } colours.
function RewardPictures.present(scope, box: { Color3 }, ribbon: { Color3 })
	local lidColors = { box[1]:Lerp(WHITE, 0.2), box[2]:Lerp(box[1], 0.4) }
	return picture(scope, "PresentPicture", {
		piece(
			scope,
			"LoopLeft",
			0.36,
			0.2,
			0.26,
			0.2,
			{ gradient = ribbon, corner = 0.5, rotation = -24, outline = 2.5 }
		),
		piece(
			scope,
			"LoopRight",
			0.64,
			0.2,
			0.26,
			0.2,
			{ gradient = ribbon, corner = 0.5, rotation = 24, outline = 2.5 }
		),
		piece(scope, "Box", 0.5, 0.66, 0.7, 0.5, { gradient = box, corner = 0.1, outline = 3 }),
		piece(scope, "Lid", 0.5, 0.38, 0.84, 0.18, { gradient = lidColors, corner = 0.2, outline = 3 }),
		piece(scope, "RibbonDown", 0.5, 0.66, 0.16, 0.5, { gradient = ribbon, corner = 0.05, outline = 2 }),
		piece(scope, "RibbonLid", 0.5, 0.38, 0.18, 0.18, { gradient = ribbon, corner = 0.1, outline = 2 }),
		piece(scope, "Knot", 0.5, 0.27, 0.14, 0.12, { gradient = ribbon, corner = 0.5, outline = 2 }),
		gloss(scope, 0.26, 0.64, 0.07, 0.26, 0),
		gloss(scope, 0.3, 0.36, 0.14, 0.05, 0),
	})
end

return RewardPictures
