-- The panels the hub stations open: the Trails stall, the Sell stall, and the fuse machine. Built with Fusion, in
-- the same style as the shop (Ui/Widgets). Like the rest of the HUD they only read UiState; their buttons call
-- UiState.actions, which StationController fills in. StationController also opens and closes them
-- (UiState.openPanel is the station's key while its panel is open).

local Load = require(script.Parent.Parent.Load)
local EggModels = Load.shared("EggModels")
local EggSpec = Load.shared("EggSpec")
local NumberFormat = Load.shared("NumberFormat")
local Rarities = Load.shared("Config", "Rarities")
local Trails = Load.shared("Config", "Trails")

local Theme = require(script.Parent.Theme)
local TrailCards = require(script.Parent.TrailCards)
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
-- A card for every trail in a row that scrolls sideways (the cards themselves are drawn in Ui/TrailCards). Unlike the
-- other panels, this one copies the owner's "Auras" reference as closely as it can (decided 22-23 Nov 2026): a pale
-- lavender title bar outlined in navy, a little wider than the body and sitting over its top edge, with the title in
-- big white block letters, a lightning bolt on its left and a square red "X" in a lavender frame on its right; under
-- it a dark slate body covered in little raised squares, outlined in near-black; and a lavender scroll bar. No line of
-- small print under the cards.

local TRAILS_HEIGHT = 470
local TRAILS_BAR_HEIGHT = 62
-- How far the title bar sticks out past each side of the body, and how far it overlaps the body's top.
local TRAILS_BAR_OVERHANG = 14
local TRAILS_BAR_OVERLAP = 8
local TRAILS_BODY = Color3.fromRGB(68, 66, 80)
local TRAILS_BODY_EDGE = Color3.fromRGB(28, 26, 36)
local TRAILS_BAR_TOP = Color3.fromRGB(216, 214, 246)
local TRAILS_BAR_BOTTOM = Color3.fromRGB(170, 166, 226)
local TRAILS_BAR_EDGE = Color3.fromRGB(42, 40, 80)
local TRAILS_TITLE_EDGE = Color3.fromRGB(26, 24, 48)
local TRAILS_SCROLL = Color3.fromRGB(150, 146, 204)
local CLOSE_FRAME = Color3.fromRGB(226, 224, 246)
local CLOSE_RED = Color3.fromRGB(238, 60, 70)
local CLOSE_RED_DEEP = Color3.fromRGB(196, 30, 46)
local CLOSE_RED_EDGE = Color3.fromRGB(120, 14, 30)

-- The close button at the title bar's right end: a square red tile with a white "X", in a pale lavender frame.
local function trailsClose(scope)
	return scope:New("TextButton")({
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(50, 50),
		AutoButtonColor = false,
		BackgroundColor3 = CLOSE_FRAME,
		Text = "",
		[Fusion.OnEvent("Activated")] = close,
		[Children] = {
			Widgets.corner(scope, 4),
			Widgets.border(scope, 2.5, TRAILS_BAR_EDGE),
			scope:New("Frame")({
				Name = "Red",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -9, 1, -9),
				BackgroundColor3 = Theme.WHITE,
				[Children] = {
					Widgets.corner(scope, 3),
					Widgets.gradient(scope, CLOSE_RED, CLOSE_RED_DEEP),
					Widgets.border(scope, 1.5, CLOSE_RED_EDGE),
					Widgets.text(scope, {
						Name = "X",
						Font = Enum.Font.GothamBlack,
						Text = "X",
						TextColor3 = Theme.WHITE,
						TextSize = 30,
						Stroke = 2.5,
						StrokeColor = TRAILS_TITLE_EDGE,
					}),
				},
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
	-- Every trail, cheapest first.
	for index, trail in Trails.All do
		table.insert(cards, TrailCards.card(scope, trail, index))
	end

	return scope:New("Frame")({
		Name = "Trails",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		-- Tall enough for a whole card above the scroll bar.
		Size = UDim2.new(0.92, 0, 0, TRAILS_HEIGHT),
		Visible = open,
		BackgroundTransparency = 1,
		ZIndex = 20,
		[Children] = {
			scope:New("UIScale")({ Scale = scale }),
			scope:New("UISizeConstraint")({ MaxSize = Vector2.new(920, TRAILS_HEIGHT) }),

			-- The body: dark slate covered in little raised squares, outlined in near-black, with the cards in a row
			-- that scrolls sideways.
			scope:New("Frame")({
				Name = "Body",
				Position = UDim2.fromOffset(TRAILS_BAR_OVERHANG, TRAILS_BAR_HEIGHT - TRAILS_BAR_OVERLAP),
				Size = UDim2.new(1, -TRAILS_BAR_OVERHANG * 2, 1, -(TRAILS_BAR_HEIGHT - TRAILS_BAR_OVERLAP)),
				BackgroundColor3 = TRAILS_BODY,
				ClipsDescendants = true,
				ZIndex = 1,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.border(scope, 4, TRAILS_BODY_EDGE),
					TrailCards.grid(scope, Vector2.new(920, TRAILS_HEIGHT), 0.72, 0.93, 20),
					scope:New("ScrollingFrame")({
						Name = "Scroll",
						Position = UDim2.fromOffset(0, TRAILS_BAR_OVERLAP + 8),
						Size = UDim2.new(1, 0, 1, -(TRAILS_BAR_OVERLAP + 8)),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						AutomaticCanvasSize = Enum.AutomaticSize.X,
						CanvasSize = UDim2.new(),
						ScrollingDirection = Enum.ScrollingDirection.X,
						ScrollBarThickness = 12,
						ScrollBarImageColor3 = TRAILS_SCROLL,
						ScrollBarImageTransparency = 0,
						VerticalScrollBarInset = Enum.ScrollBarInset.None,
						[Children] = {
							Widgets.padding(scope, 4, 18, 20),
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

			-- The title bar: pale lavender with faint squares, outlined in navy, over the body's top edge.
			scope:New("Frame")({
				Name = "TitleBar",
				Size = UDim2.new(1, 0, 0, TRAILS_BAR_HEIGHT),
				BackgroundColor3 = Theme.WHITE,
				ClipsDescendants = true,
				ZIndex = 2,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.gradient(scope, TRAILS_BAR_TOP, TRAILS_BAR_BOTTOM),
					Widgets.border(scope, 3, TRAILS_BAR_EDGE),
					TrailCards.grid(scope, Vector2.new(920, TRAILS_BAR_HEIGHT), 0.95, 0.55, 20),
					Widgets.text(scope, {
						Name = "Title",
						Size = UDim2.new(1, 0, 1, -2),
						Font = Enum.Font.GothamBlack,
						Text = "TRAILS",
						TextColor3 = Theme.WHITE,
						TextSize = 44,
						Stroke = 4,
						StrokeColor = TRAILS_TITLE_EDGE,
					}),
					Widgets.text(scope, {
						Name = "Badge",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(36, TRAILS_BAR_HEIGHT / 2),
						Size = UDim2.fromOffset(52, 52),
						Rotation = -6,
						Text = "⚡",
						TextSize = 42,
					}),
					trailsClose(scope),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Sell stall

-- The player's eggs, counted by kind, in runway order and rarest last: { kind, zone, rarity, count, low, high } (`low`
-- and `high`: the least and most one of them sells for; heavier eggs fetch more).
local function eggGroups(eggs: { any }): { any }
	local byKind = {}
	local groups = {}
	for _, egg in eggs do
		local group = byKind[egg.kind]
		if group == nil then
			group = { kind = egg.kind, zone = egg.zone, rarity = egg.rarity, count = 0, low = math.huge, high = 0 }
			byKind[egg.kind] = group
			table.insert(groups, group)
		end
		group.count += 1
		local value = EggSpec.sellValue(egg.zone, egg.rarity, egg.kg) or 0
		group.low = math.min(group.low, value)
		group.high = math.max(group.high, value)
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
	-- "Sell 1" sells the lightest (cheapest) first.
	local worth = if group.high > group.low
		then `{money(group.low)} to {money(group.high)} each`
		else `{money(group.low)} each`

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
				Text = `{group.rarity}  x{group.count}   {worth}`,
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
