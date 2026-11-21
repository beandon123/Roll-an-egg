-- The panels the hub stations open: the Trails stall, the Sell stall, and the fuse machine. Built with Fusion, in
-- the same style as the shop (Ui/Widgets). Like the rest of the HUD they only read UiState; their buttons call
-- UiState.actions, which StationController fills in. StationController also opens and closes them
-- (UiState.openPanel is the station's key while its panel is open).

local Load = require(script.Parent.Parent.Load)
local EggModels = Load.shared("EggModels")
local Economy = Load.shared("Config", "Economy")
local NumberFormat = Load.shared("NumberFormat")
local Rarities = Load.shared("Config", "Rarities")
local Trails = Load.shared("Config", "Trails")

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local ROW_HEIGHT = 84
local PANEL_SIZE = UDim2.new(0, 600, 0.8, 0)
local PANEL_MAX = Vector2.new(math.huge, 560)

local StationPanels = {}

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

local function isOpen(scope, key: string)
	return scope:Computed(function(use)
		return use(UiState.openPanel) == key
	end)
end

local function close()
	UiState.openPanel:set(nil)
end

-- A card for one row of a list.
local function row(scope, props)
	return scope:New("Frame")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BackgroundColor3 = Theme.WHITE,
		[Children] = {
			Widgets.cardSkin(scope, Theme.CARD_EDGE, Theme.CARD, 18),
			props.Children,
		},
	})
end

-- A line of small print under a list.
local function note(scope, props)
	return Widgets.text(scope, {
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.new(1, 0, 0, props.Height or 40),
		Visible = props.Visible,
		Text = props.Text,
		TextSize = props.TextSize or 18,
		TextColor3 = props.TextColor3,
		TextWrapped = true,
	})
end

----------------------------------------------------------------------------------------------------------------
-- Trails stall
--
-- The shared panel look (a deep indigo body under a glossy white-to-lavender header), with a card for every trail in
-- a row that scrolls sideways, like the owner's reference (decided): a bright card in the colour of the trail's
-- rarity, with a faint pattern of blocks; its name and rarity in chunky white letters; a big 3D picture of a blocky
-- runner in the trail's colours, mid-stride, with the trail sweeping out behind; its stamina boost on a dark strip;
-- and a big button (its price, or Equip once owned).

local CARD_WIDTH = 210
local CARD_HEIGHT = 368
local PICTURE_HEIGHT = 196
local BOOST_GREEN = "#8CFF5A"
local BUTTON_GREY = Color3.fromRGB(150, 150, 166)
local BUTTON_GREY_DEEP = Color3.fromRGB(98, 98, 114)
-- The Eternal rarity's cards are a soft rainbow, top to bottom.
local ETERNAL_CARD = {
	{ 255, 170, 170 },
	{ 255, 214, 150 },
	{ 255, 244, 160 },
	{ 170, 240, 176 },
	{ 160, 206, 255 },
	{ 206, 170, 255 },
}

local function sequence(colors: { { number } }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(rgb(colors[1]))
	end
	local keypoints = {}
	for index, color in colors do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), rgb(color)))
	end
	return ColorSequence.new(keypoints)
end

-- The colour `t` of the way (0 to 1) along a trail's colours.
local function sample(colors: { { number } }, t: number): Color3
	if #colors == 1 then
		return rgb(colors[1])
	end
	local scaled = math.clamp(t, 0, 1) * (#colors - 1)
	local index = math.min(math.floor(scaled), #colors - 2)
	return rgb(colors[index + 1]):Lerp(rgb(colors[index + 2]), scaled - index)
end

-- A card's face: light at the top, its rarity's colour deepening towards the bottom.
local function cardColors(trail): ColorSequence
	if trail.rarity == "Eternal" then
		return sequence(ETERNAL_CARD)
	end
	local rarity = Rarities.Info[trail.rarity]
	local base = rgb(if rarity then rarity.color else { 205, 210, 215 })
	return ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.3), base:Lerp(Color3.new(0, 0, 0), 0.22))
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

-- Where the runner stands (its hips) and which way it faces: running to the right, turned a little towards the
-- camera. The camera looks along -z from in front.
local RUNNER = CFrame.new(0.7, -0.45, 0) * CFrame.Angles(0, math.rad(-28), 0)
-- Leaning into the run.
local LEAN = CFrame.Angles(0, 0, math.rad(-10))
local SEGMENTS = 18

-- The runner, mid-stride: torso, head, arms and legs as blocks, in the trail's colours (its middle colour, the head
-- a little lighter).
local function runner(trail, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Runner"
	local body = sample(trail.colors, 0.45)
	local head = body:Lerp(Color3.new(1, 1, 1), 0.3)
	local upper = RUNNER * LEAN
	block("Torso", Vector3.new(1, 2, 2), upper * CFrame.new(0, 1, 0), body, model)
	block("Head", Vector3.new(1.2, 1.2, 1.2), upper * CFrame.new(0.05, 2.65, 0), head, model)
	-- Limbs swing from the shoulders and hips (degrees; forward is positive): each arm against its leg.
	for _, limb in
		{
			{ "RightArm", upper * CFrame.new(0, 1.9, 1.5), -48 },
			{ "LeftArm", upper * CFrame.new(0, 1.9, -1.5), 52 },
			{ "RightLeg", RUNNER * CFrame.new(0, 0, 0.5), 40 },
			{ "LeftLeg", RUNNER * CFrame.new(0, 0, -0.5), -44 },
		}
	do
		local pivot = limb[2] * CFrame.Angles(0, 0, math.rad(limb[3]))
		block(limb[1], Vector3.new(1, 2, 1), pivot * CFrame.new(0, -0.95, 0), body, model)
	end
	model.Parent = parent
end

-- The curve the trail follows: out of the runner's back, streaming straight back, then sweeping down to the bottom
-- left, like a ribbon in the wind.
local function trailPath(depth: number): (Vector3, Vector3, Vector3, Vector3)
	local start = (RUNNER * LEAN * CFrame.new(-0.55, 1.3, 0)).Position
	return start + Vector3.new(0, 0, depth),
		start + Vector3.new(-2.6, 0.5, -1 + depth),
		Vector3.new(-4.6, -0.6, -1.6 + depth),
		Vector3.new(-6.2, -3.7, -1.2 + depth)
end

-- A broad ribbon along the trail's curve, made of flat blocks: widening towards the tail, twisting a little as it
-- flows, and fading out at the end. `colorAt(t)` colours it along its length.
local function ribbon(
	name: string,
	trail,
	parent: Instance,
	props: { depth: number, widen: number, fadeFrom: number, colorAt: (number) -> Color3, neon: boolean }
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
			Vector3.new(0.14, width, (b - a).Magnitude + 0.12),
			CFrame.lookAt((a + b) / 2, b, across),
			props.colorAt(mid),
			model
		)
		segment.Transparency = props.fadeFrom + (1 - props.fadeFrom) * 0.6 * mid ^ 1.6
		if props.neon then
			segment.Material = Enum.Material.Neon
		end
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
		local part = block(
			"Speck" .. index,
			Vector3.new(size, size, size),
			if round then CFrame.new(position) else CFrame.new(position) * CFrame.Angles(0, 0, math.rad(45)),
			rgb(spec.colors[(index - 1) % #spec.colors + 1]),
			parent
		)
		if round then
			part.Shape = Enum.PartType.Ball
		end
		if spec.kind == "Bubble" then
			part.Transparency = 0.4
		elseif spec.kind ~= "Dust" then
			part.Material = Enum.Material.Neon
		end
	end
end

-- The picture: a ViewportFrame with the runner, its trail (a halo round the fancier ones) and its particles.
local function trailPicture(scope, trail)
	local camera = scope:New("Camera")({
		FieldOfView = 40,
		CFrame = CFrame.lookAt(Vector3.new(-1.1, 0.3, 11.5), Vector3.new(-1.1, 0, 0)),
	})
	local viewport = scope:New("ViewportFrame")({
		Name = "Picture",
		Position = UDim2.fromOffset(0, 58),
		Size = UDim2.fromOffset(CARD_WIDTH, PICTURE_HEIGHT),
		BackgroundTransparency = 1,
		CurrentCamera = camera,
		Ambient = Color3.fromRGB(170, 170, 182),
		LightColor = Color3.fromRGB(255, 252, 244),
		LightDirection = Vector3.new(0.6, -1.2, -1),
		[Children] = { camera },
	})
	local glowing = trail.glow >= 0.5
	if trail.halo then
		local halo = rgb(trail.halo)
		ribbon("Halo", trail, viewport, {
			depth = -0.4,
			widen = 1.7,
			fadeFrom = 0.55,
			colorAt = function()
				return halo
			end,
			neon = true,
		})
	end
	ribbon("Ribbon", trail, viewport, {
		depth = 0,
		widen = 1,
		fadeFrom = 0,
		colorAt = function(t)
			return sample(trail.colors, t)
		end,
		neon = glowing,
	})
	specks(trail, viewport)
	runner(trail, viewport)
	return viewport
end

-- A faint pattern of blocks over a card's face, like studs on a brick.
local function blockPattern(scope)
	local tiles = {}
	local size, gap = 22, 16
	for line = 0, 9 do
		for column = 0, 5 do
			local x = column * (size + gap) + (if line % 2 == 1 then (size + gap) / 2 else 0) - 8
			table.insert(
				tiles,
				scope:New("Frame")({
					Name = "Tile",
					Position = UDim2.fromOffset(x, line * (size + gap) - 6),
					Size = UDim2.fromOffset(size, size),
					BackgroundTransparency = 1,
					[Children] = {
						Widgets.corner(scope, 5),
						scope:New("UIStroke")({
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							Color = Color3.new(1, 1, 1),
							Thickness = 2,
							Transparency = 0.8,
						}),
					},
				})
			)
		end
	end
	return tiles
end

local function trailCard(scope, trail, order: number)
	local state = scope:Computed(function(use)
		if use(UiState.trailEquipped) == trail.id then
			return "Equipped"
		elseif use(UiState.trailsOwned)[trail.id] then
			return "Owned"
		elseif trail.pack then
			-- Only the shop's packs give it.
			return "InPack"
		elseif use(UiState.dollars) >= trail.price then
			return "Affordable"
		end
		return "TooExpensive"
	end)

	return scope:New("Frame")({
		Name = trail.id,
		LayoutOrder = order,
		Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT),
		BackgroundColor3 = Theme.INK,
		[Children] = {
			Widgets.corner(scope, 14),
			-- The coloured face, in the rarity's colour, with a white rim and a faint pattern of blocks.
			scope:New("Frame")({
				Name = "Face",
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.new(1, -6, 1, -6),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ClipsDescendants = true,
				[Children] = {
					Widgets.corner(scope, 11),
					scope:New("UIGradient")({ Color = cardColors(trail), Rotation = 90 }),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = Color3.new(1, 1, 1),
						Thickness = 3,
						Transparency = 0.1,
					}),
					blockPattern(scope),
				},
			}),
			Widgets.text(scope, {
				Name = "TrailName",
				Position = UDim2.fromOffset(10, 8),
				Size = UDim2.new(1, -20, 0, 32),
				Text = trail.name,
				TextColor3 = Theme.WHITE,
				TextScaled = true,
				MaxTextSize = 30,
				Stroke = 3,
			}),
			Widgets.text(scope, {
				Name = "Rarity",
				Position = UDim2.fromOffset(10, 38),
				Size = UDim2.new(1, -20, 0, 20),
				Text = if trail.pack then `{trail.rarity} · Packs only` else trail.rarity,
				TextColor3 = Theme.WHITE,
				TextSize = 19,
				Stroke = 2.5,
			}),
			trailPicture(scope, trail),
			-- The boost, on a dark strip: "x1.5 Stamina".
			scope:New("TextLabel")({
				Name = "Boost",
				Position = UDim2.fromOffset(12, 258),
				Size = UDim2.new(1, -24, 0, 40),
				BackgroundColor3 = Color3.fromRGB(20, 20, 28),
				BackgroundTransparency = 0.5,
				Font = Theme.FONT,
				RichText = true,
				Text = `<font color="{BOOST_GREEN}">x{trail.stamina}</font> Stamina`,
				TextColor3 = Theme.WHITE,
				TextScaled = true,
				[Children] = {
					Widgets.corner(scope, 6),
					Widgets.stroke(scope, 2.5),
					Widgets.padding(scope, 5, 8),
					scope:New("UITextSizeConstraint")({ MaxTextSize = 30 }),
				},
			}),
			Widgets.button(scope, {
				Name = "Action",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -12),
				Size = UDim2.new(1, -24, 0, 54),
				Radius = UDim.new(0, 8),
				Color = scope:Computed(function(use)
					local current = use(state)
					if current == "Equipped" then
						return Theme.YOLK
					elseif current == "TooExpensive" then
						return BUTTON_GREY
					elseif current == "InPack" then
						return Theme.VIOLET
					end
					return Theme.GREEN
				end),
				Deep = scope:Computed(function(use)
					local current = use(state)
					if current == "Equipped" then
						return Theme.YOLK_DEEP
					elseif current == "TooExpensive" then
						return BUTTON_GREY_DEEP
					elseif current == "InPack" then
						return Theme.VIOLET_DEEP
					end
					return Theme.GREEN_DEEP
				end),
				Text = scope:Computed(function(use)
					local current = use(state)
					if current == "Equipped" then
						return "Equipped"
					elseif current == "Owned" then
						return "Equip"
					elseif current == "InPack" then
						return "🎁 In Packs"
					end
					return money(trail.price)
				end),
				TextColor3 = Theme.WHITE,
				TextSize = 30,
				Stroke = 2.5,
				OnActivated = function()
					if Fusion.peek(UiState.trailsOwned)[trail.id] then
						UiState.actions.equipTrail(trail.id)
					elseif trail.pack then
						UiState.openShop("Packs")
					else
						UiState.actions.buyTrail(trail.id)
					end
				end,
			}),
		},
	})
end

local function trailsPanel(scope)
	local open = isOpen(scope, "Trails")
	local scale = scope:Spring(
		scope:Computed(function(use)
			return if use(open) then 1 else 0.8
		end),
		32,
		0.7
	)
	local cards = {}
	-- The stall's nine, then the trails only the shop's packs give.
	for index, trail in Trails.All do
		table.insert(cards, trailCard(scope, trail, index))
	end

	return scope:New("Frame")({
		Name = "Trails",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		-- Tall enough for a whole card above the scroll bar.
		Size = UDim2.new(0.92, 0, 0, 520),
		Visible = open,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 20,
		[Children] = {
			scope:New("UIScale")({ Scale = scale }),
			scope:New("UISizeConstraint")({ MaxSize = Vector2.new(900, 520) }),
			Widgets.panelSkin(scope),

			-- The header: the glossy band with the title, a lightning badge on its corner and a red close button.
			Widgets.titleBand(scope, {
				Text = "TRAILS",
				TextSize = 52,
				Centered = true,
				Extra = {
					Widgets.text(scope, {
						Name = "Badge",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(16, 10),
						Size = UDim2.fromOffset(70, 70),
						Rotation = -12,
						Text = "⚡",
						TextSize = 58,
					}),
					Widgets.closeButton(scope, close),
				},
			}),

			-- The cards, in a row that scrolls sideways.
			scope:New("Frame")({
				Name = "Body",
				Position = UDim2.fromOffset(0, 80),
				Size = UDim2.new(1, 0, 1, -122),
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("ScrollingFrame")({
						Name = "Scroll",
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						AutomaticCanvasSize = Enum.AutomaticSize.X,
						CanvasSize = UDim2.new(),
						ScrollingDirection = Enum.ScrollingDirection.X,
						ScrollBarThickness = 10,
						ScrollBarImageColor3 = Theme.TEXT_SOFT,
						ScrollBarImageTransparency = 0.2,
						VerticalScrollBarInset = Enum.ScrollBarInset.None,
						[Children] = {
							Widgets.padding(scope, 4, 18, 14),
							Widgets.list(scope, {
								FillDirection = Enum.FillDirection.Horizontal,
								Padding = 14,
								VerticalAlignment = Enum.VerticalAlignment.Top,
							}),
							cards,
						},
					}),
				},
			}),

			-- What the player has, and the boost from the trail they wear.
			Widgets.text(scope, {
				Name = "Footer",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -10),
				Size = UDim2.new(1, -40, 0, 28),
				Text = scope:Computed(function(use)
					local equipped = Trails.ById[use(UiState.trailEquipped)]
					local boost = if equipped then equipped.stamina else 1
					return `You have {money(math.floor(use(UiState.dollars)))}.  Trail boost: Max Stamina x{boost}`
				end),
				TextColor3 = Theme.WHITE,
				TextSize = 20,
				Stroke = 2,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Sell stall

-- The player's eggs, counted by kind, in runway order and rarest last: { kind, zone, rarity, count }.
local function eggGroups(eggs: { any }): { any }
	local byKind = {}
	local groups = {}
	for _, egg in eggs do
		local group = byKind[egg.kind]
		if group == nil then
			group = { kind = egg.kind, zone = egg.zone, rarity = egg.rarity, count = 0 }
			byKind[egg.kind] = group
			table.insert(groups, group)
		end
		group.count += 1
	end
	table.sort(groups, function(a, b)
		if a.zone ~= b.zone then
			return a.zone < b.zone
		end
		local orderA = Rarities.Info[a.rarity] and Rarities.Info[a.rarity].order or 0
		local orderB = Rarities.Info[b.rarity] and Rarities.Info[b.rarity].order or 0
		if orderA ~= orderB then
			return orderA < orderB
		end
		return a.kind < b.kind
	end)
	return groups
end

local function eggRow(scope, group, order: number)
	local about = EggModels.describe(group.kind)
	local rarity = Rarities.Info[group.rarity]
	local value = Economy.eggSellValue(group.zone, group.rarity) or 0

	return row(scope, {
		Name = "Egg_" .. group.kind,
		LayoutOrder = order,
		Children = {
			scope:New("Frame")({
				Name = "Swatch",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 18, 0.5, 0),
				Size = UDim2.fromOffset(44, 56),
				BackgroundColor3 = if rarity then rgb(rarity.color) else Theme.WHITE,
				[Children] = {
					scope:New("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
					Widgets.stroke(scope, 3),
				},
			}),
			Widgets.text(scope, {
				Name = "EggName",
				Position = UDim2.fromOffset(78, 12),
				Size = UDim2.new(1, -330, 0, 30),
				Text = if about then about.name else group.kind,
				TextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Widgets.text(scope, {
				Name = "Details",
				Position = UDim2.fromOffset(78, 44),
				Size = UDim2.new(1, -330, 0, 24),
				Font = Theme.SMALL_FONT,
				Text = `{group.rarity}  x{group.count}   {money(value)} each`,
				TextColor3 = if rarity then rgb(rarity.color):Lerp(Theme.WHITE, 0.3) else Theme.TEXT_SOFT,
				TextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Widgets.button(scope, {
				Name = "SellOne",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -140, 0.5, 0),
				Size = UDim2.fromOffset(104, 56),
				Color = Theme.YOLK,
				Deep = Theme.YOLK_DEEP,
				Text = "Sell 1",
				TextSize = 22,
				OnActivated = function()
					UiState.actions.sellEggs(group.kind, 1)
				end,
			}),
			Widgets.button(scope, {
				Name = "SellAll",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -14, 0.5, 0),
				Size = UDim2.fromOffset(116, 56),
				Color = Theme.CORAL,
				Deep = Theme.CORAL_DEEP,
				Text = "Sell all",
				TextColor3 = Theme.WHITE,
				TextSize = 22,
				Stroke = 2,
				OnActivated = function()
					UiState.actions.sellEggs(group.kind, group.count)
				end,
			}),
		},
	})
end

local function sellPanel(scope)
	local groups = scope:Computed(function(use)
		return eggGroups(use(UiState.eggs))
	end)
	return Widgets.panel(scope, {
		Name = "Sell",
		Title = "SELL EGGS",
		Icon = "💵",
		Size = PANEL_SIZE,
		MaxSize = PANEL_MAX,
		Visible = isOpen(scope, "Sell"),
		OnClose = close,
		Body = {
			Widgets.scroller(scope, {
				Children = {
					note(scope, {
						Name = "Empty",
						LayoutOrder = 0,
						Height = 80,
						Text = "No eggs to sell. Claim eggs on the runway, then come back!",
						TextSize = 20,
						Visible = scope:Computed(function(use)
							return #use(groups) == 0
						end),
					}),
					scope:ForPairs(groups, function(_use, rowScope, index, group)
						return index, eggRow(rowScope, group, index)
					end),
					note(scope, {
						Name = "PetsNote",
						LayoutOrder = 100000,
						Text = "Eggs in your inventory sell here. Sell pets from the Pets tab on the right.",
						TextSize = 16,
					}),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Fuse machine

local function fusePanel(scope)
	return Widgets.panel(scope, {
		Name = "Fuse",
		Title = "FUSE MACHINE",
		Icon = "🔮",
		Size = PANEL_SIZE,
		MaxSize = PANEL_MAX,
		Visible = isOpen(scope, "Fuse"),
		OnClose = close,
		Body = {
			Widgets.scroller(scope, {
				Children = {
					note(scope, {
						Name = "HowItWorks",
						LayoutOrder = 1,
						Height = 70,
						Text = "Put in 3 of the same pet and get back an egg of that pet, usually one size bigger.",
						TextSize = 22,
					}),
					note(scope, {
						Name = "Odds",
						LayoutOrder = 2,
						Height = 120,
						Text = "Mix any mutations and sizes. Each pet you put in has a 1 in 3 chance to pass on its "
							.. "mutation, and a 1 in 3 chance to set the size, which then grows one step. Growing past "
							.. "Big gets harder: 90% to Huge, 80% to Giant, 70% to Colossal, 60% to Titanic.",
						TextColor3 = Theme.SKY,
						TextSize = 18,
					}),
					note(scope, {
						Name = "Soon",
						LayoutOrder = 3,
						Height = 60,
						Text = "The fuse machine is warming up: fusing opens soon!",
						TextColor3 = Theme.CORAL,
						TextSize = 20,
					}),
				},
			}),
		},
	})
end

-- The three panels, to go inside the HUD's scaled root frame.
function StationPanels.build(scope)
	return {
		trailsPanel(scope),
		sellPanel(scope),
		fusePanel(scope),
	}
end

return StationPanels
