-- The panels the hub stations open: the Trails stall, the Sell stall, and the fuse machine. Built with Fusion. Like the
-- rest of the HUD they only read UiState; their buttons call UiState.actions, which StationController fills in.
-- StationController also opens and closes them (UiState.openPanel is the station's key while its panel is open).
--
-- Each copies one of the owner's references closely: the Trails stall the "Auras" one (22-23 Nov 2026), the Sell stall
-- the "Sell Dinos" one and the fuse machine the "Fuse Machine" one (29 Nov 2026), these two in Ui/StudPanel's frame.

local Load = require(script.Parent.Parent.Load)
local EggSpec = Load.shared("EggSpec")
local PetTraits = Load.shared("Config", "PetTraits")
local PetWorth = Load.shared("PetWorth")
local Rarities = Load.shared("Config", "Rarities")
local Rewards = Load.shared("Config", "Rewards")
local Trails = Load.shared("Config", "Trails")
local Weight = Load.shared("Weight")

local CardBits = require(script.Parent.CardBits)
local KeyedList = require(script.Parent.KeyedList)
local PetPictures = require(script.Parent.PetPictures)
local StudPanel = require(script.Parent.StudPanel)
local Theme = require(script.Parent.Theme)
local TrailCards = require(script.Parent.TrailCards)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local StationPanels = {}

local function isOpen(scope, key: string)
	return scope:Computed(function(use)
		return use(UiState.openPanel) == key
	end)
end

local function close()
	UiState.openPanel:set(nil)
end

local function rarityOrder(rarity: string): number
	local info = Rarities.Info[rarity]
	return if info then info.order else 0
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
--
-- Copies the owner's "Sell Dinos" reference (decided 29 Nov 2026): a lime green title bar with a paw and "Sell Pets";
-- on the left "Sort By:" with a Value and a Rarity button (the one in use green, the other pale grey, each with a blue
-- arrow), a line, a "Select All" button with a round tick box, and a note that pets in the pen cannot be sold; on the
-- right a grid of dark cards, three to a row, one for each pet out of the pen and each egg in the inventory: its name
-- (in its mutation's colour), its rarity, mutation and size in small coloured capitals, its 3D picture, what it earns
-- a second in big green figures, and a dark bar with a bundle of cash and its price. Tapping a card picks it (a green
-- outline and a green tick in its corner). Across the bottom a dark bar: "Total Value:" of the picked cards, and a
-- green "Sell (n)" button.

local SELL_WIDTH = 900
local SELL_HEIGHT = 610
-- The left column's width, the bottom bar's height, and a card's height.
local SELL_SIDE = 210
local SELL_FOOT = 84
local SELL_CARD_HEIGHT = 250
local PICKED_EDGE = Color3.fromRGB(92, 226, 40)
local ARROW_BLUE = Color3.fromRGB(96, 178, 255)

-- Each pet and egg's card data, kept while it is unchanged so its card (and 3D picture) is not built again.
local sellCache: { [string]: any } = {}

-- Everything the player can sell, by uid: their pets out of the pen (not the one they ride), and their eggs (but the
-- Obsidian Drake's, from the Lucky Wheel, which the Sell stall does not buy: Logic/Stalls.eggValue).
local function sellItems(pets: { any }, eggs: { any }, mount: string): { [string]: any }
	local items = {}
	for _, pet in pets do
		if not pet.inPen and pet.uid ~= mount then
			local variant = pet.variant or "Normal"
			local sig = `pet|{pet.kind}|{variant}|{pet.kg}|{pet.rarity}|{pet.zone}`
			local item = sellCache[pet.uid]
			if item == nil or item.sig ~= sig then
				item = {
					uid = pet.uid,
					egg = false,
					kind = pet.kind,
					variant = variant,
					rarity = pet.rarity,
					zone = pet.zone,
					kg = pet.kg,
					size = Weight.sizeOf(Weight.clean(pet.kg)),
					value = PetWorth.sellPrice(pet),
					income = PetWorth.income(pet),
					sig = sig,
				}
			end
			items[pet.uid] = item
		end
	end
	for _, egg in eggs do
		if egg.kind == Rewards.WHEEL_PET.egg then
			continue
		end
		local sig = `egg|{egg.kind}|{egg.kg}|{egg.rarity}|{egg.zone}`
		local item = sellCache[egg.uid]
		if item == nil or item.sig ~= sig then
			item = {
				uid = egg.uid,
				egg = true,
				kind = egg.kind,
				variant = egg.variant,
				rarity = egg.rarity,
				zone = egg.zone,
				kg = egg.kg,
				size = Weight.sizeOf(Weight.clean(egg.kg)),
				value = EggSpec.sellValue(egg.zone, egg.rarity, egg.kg) or 0,
				income = 0,
				sig = sig,
			}
		end
		items[egg.uid] = item
	end
	table.clear(sellCache)
	for uid, item in items do
		sellCache[uid] = item
	end
	return items
end

-- Each card's place in the grid: by value, dearest first, or by rarity, rarest first (then by value). Pets before
-- eggs of the same worth.
local function sellOrder(items: { [string]: any }, mode: string): { [string]: number }
	local list = {}
	for _, item in items do
		table.insert(list, item)
	end
	table.sort(list, function(a, b)
		if mode == "Rarity" then
			local ra, rb = rarityOrder(a.rarity), rarityOrder(b.rarity)
			if ra ~= rb then
				return ra > rb
			end
		end
		if a.value ~= b.value then
			return a.value > b.value
		end
		if a.egg ~= b.egg then
			return not a.egg
		end
		return a.uid < b.uid
	end)
	local order = {}
	for index, item in list do
		order[item.uid] = index
	end
	return order
end

local function sellCard(scope, item, selected, order, toggle)
	local look = StudPanel.Looks.Sell
	local picked = scope:Computed(function(use)
		return use(selected)[item.uid] == true
	end)
	local name = if item.egg then CardBits.eggName(item.kind) else CardBits.petName(item.kind)
	return scope:New("TextButton")({
		Name = (if item.egg then "Egg_" else "Pet_") .. item.uid,
		LayoutOrder = scope:Computed(function(use)
			return use(order)[item.uid] or 0
		end),
		AutoButtonColor = false,
		BackgroundColor3 = look.card,
		Text = "",
		[OnEvent("Activated")] = function()
			toggle(item.uid)
		end,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return if use(picked) then PICKED_EDGE else look.cardEdge
				end),
				Thickness = scope:Computed(function(use)
					return if use(picked) then 4 else 3
				end),
			}),
			TrailCards.grid(scope, Vector2.new(300, SELL_CARD_HEIGHT), 0.8, 0.95, 24),
			CardBits.label(scope, {
				Name = "PetName",
				Position = UDim2.fromOffset(12, 6),
				Size = UDim2.new(1, -24, 0, 28),
				Text = name,
				TextColor3 = CardBits.nameColor(item.variant),
				TextScaled = true,
				MaxTextSize = 24,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 2.5,
			}),
			CardBits.label(scope, {
				Name = "Tags",
				Position = UDim2.fromOffset(14, 34),
				Size = UDim2.new(1, -28, 0, 18),
				Font = Theme.SMALL_FONT,
				Text = CardBits.tags(item.rarity, item.variant, item.size),
				TextScaled = true,
				MaxTextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 1.5,
			}),
			PetPictures.view(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(10, 52),
				Size = UDim2.new(1, -20, 1, -146),
				Kind = item.kind,
				Variant = item.variant,
				Egg = item.egg,
			}),
			CardBits.label(scope, {
				Name = "Income",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -54),
				Size = UDim2.new(1, -16, 0, 36),
				Text = if item.egg then "EGG" else CardBits.perSecond(item.income),
				TextColor3 = if item.egg then Color3.fromRGB(226, 226, 236) else Color3.fromRGB(96, 236, 60),
				TextScaled = true,
				MaxTextSize = 32,
				Stroke = 3,
			}),
			-- The price, on a dark bar with a bundle of cash.
			scope:New("Frame")({
				Name = "Price",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -8),
				Size = UDim2.new(1, -18, 0, 44),
				BackgroundColor3 = Color3.fromRGB(26, 26, 30),
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.border(scope, 2, StudPanel.EDGE),
					Widgets.text(scope, {
						Name = "Cash",
						Position = UDim2.fromOffset(8, 0),
						Size = UDim2.fromOffset(40, 44),
						Text = "💵",
						TextSize = 30,
					}),
					CardBits.label(scope, {
						Name = "Value",
						Position = UDim2.fromOffset(54, 0),
						Size = UDim2.new(1, -60, 1, 0),
						Text = CardBits.money(item.value),
						TextScaled = true,
						MaxTextSize = 30,
						TextXAlignment = Enum.TextXAlignment.Left,
						Stroke = 2.5,
					}),
				},
			}),
			CardBits.tick(scope, { Visible = picked, Position = UDim2.new(1, -8, 0, 8) }),
		},
	})
end

-- A "Sort By" button: green while in use, pale grey otherwise, with a blue arrow pointing down.
local function sortButton(scope, mode: string, top: number, sortMode)
	return StudPanel.button(scope, {
		Name = mode,
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 0, 60),
		Colors = scope:Computed(function(use)
			return if use(sortMode) == mode then StudPanel.GREEN else StudPanel.GREY
		end),
		OnActivated = function()
			sortMode:set(mode)
		end,
		Content = {
			Widgets.text(scope, {
				Name = "Arrow",
				Position = UDim2.fromOffset(16, 0),
				Size = UDim2.new(0, 36, 1, 0),
				Text = "▼",
				TextColor3 = ARROW_BLUE,
				TextSize = 30,
				Stroke = 2.5,
				StrokeColor = StudPanel.EDGE,
			}),
			Widgets.text(scope, {
				Name = "Label",
				Position = UDim2.fromOffset(52, 0),
				Size = UDim2.new(1, -60, 1, 0),
				Font = StudPanel.FONT,
				Text = mode,
				TextSize = 30,
				Stroke = 3,
				StrokeColor = StudPanel.EDGE,
			}),
		},
	})
end

local function sellPanel(scope)
	-- Pets and eggs are sold at the one stall on tabs of their own (decided 2 Dec 2026). Changing tab drops the picks.
	local tab = scope:Value("Pets")
	local allItems = scope:Computed(function(use)
		return sellItems(use(UiState.pets), use(UiState.eggs), use(UiState.mountChoice))
	end)
	local items = scope:Computed(function(use)
		local wantEggs = use(tab) == "Eggs"
		local shown = {}
		for uid, item in use(allItems) do
			if item.egg == wantEggs then
				shown[uid] = item
			end
		end
		return shown
	end)
	local function tabCount(use, eggs: boolean): number
		local n = 0
		for _, item in use(allItems) do
			if item.egg == eggs then
				n += 1
			end
		end
		return n
	end
	local function tabButton(name: string, label: string, left: number, eggs: boolean)
		return StudPanel.button(scope, {
			Name = name,
			Position = UDim2.fromOffset(left, 0),
			Size = UDim2.fromOffset(210, 50),
			Colors = scope:Computed(function(use)
				return if use(tab) == label then StudPanel.GREEN else StudPanel.GREY
			end),
			Text = scope:Computed(function(use)
				return `{label} ({tabCount(use, eggs)})`
			end),
			TextSize = 28,
			Stroke = 3,
			OnActivated = function()
				tab:set(label)
			end,
		})
	end
	local sortMode = scope:Value("Value")
	local order = scope:Computed(function(use)
		return sellOrder(use(items), use(sortMode))
	end)
	local selected = scope:Value({} :: { [string]: boolean })
	-- Cards that have gone (sold, put in the pen) are no longer picked.
	scope:Observer(items):onChange(function()
		local now = Fusion.peek(items)
		local kept = {}
		for uid in Fusion.peek(selected) do
			if now[uid] then
				kept[uid] = true
			end
		end
		selected:set(kept)
	end)
	local function toggle(uid: string)
		local set = table.clone(Fusion.peek(selected))
		set[uid] = if set[uid] then nil else true
		selected:set(set)
	end
	local count = scope:Computed(function(use)
		local n = 0
		for _ in use(selected) do
			n += 1
		end
		return n
	end)
	local total = scope:Computed(function(use)
		local sum = 0
		local all = use(items)
		for uid in use(selected) do
			local item = all[uid]
			if item then
				sum += item.value
			end
		end
		return sum
	end)
	local anything = scope:Computed(function(use)
		return next(use(items)) ~= nil
	end)
	local allPicked = scope:Computed(function(use)
		local picked = use(selected)
		for uid in use(items) do
			if not picked[uid] then
				return false
			end
		end
		return use(anything)
	end)

	local function selectAll()
		if Fusion.peek(allPicked) then
			selected:set({})
			return
		end
		local set = {}
		for uid in Fusion.peek(items) do
			set[uid] = true
		end
		selected:set(set)
	end

	local function sell()
		local pets, eggs = {}, {}
		local all = Fusion.peek(items)
		for uid in Fusion.peek(selected) do
			local item = all[uid]
			if item then
				table.insert(if item.egg then eggs else pets, uid)
			end
		end
		if #pets + #eggs == 0 then
			UiState.showToast("Tap the pets and eggs you want to sell", Color3.fromRGB(255, 200, 90))
			return
		end
		selected:set({})
		UiState.actions.sellItems(pets, eggs)
	end

	return StudPanel.frame(scope, {
		Name = "Sell",
		Title = scope:Computed(function(use)
			return if use(tab) == "Eggs" then "Sell Eggs" else "Sell Pets"
		end),
		Icon = "🐾",
		Look = StudPanel.Looks.Sell,
		Width = SELL_WIDTH,
		Height = SELL_HEIGHT,
		Visible = isOpen(scope, "Sell"),
		OnClose = close,
		Body = {
			-- Left: sorting, Select All, and the note.
			scope:New("Frame")({
				Name = "Side",
				Position = UDim2.fromOffset(14, 12),
				Size = UDim2.new(0, SELL_SIDE, 1, -(SELL_FOOT + 30)),
				BackgroundTransparency = 1,
				[Children] = {
					Widgets.text(scope, {
						Name = "SortBy",
						Size = UDim2.new(1, 0, 0, 40),
						Font = StudPanel.FONT,
						Text = "Sort By:",
						TextSize = 30,
						Stroke = 3,
						StrokeColor = StudPanel.EDGE,
					}),
					sortButton(scope, "Value", 46, sortMode),
					sortButton(scope, "Rarity", 116, sortMode),
					scope:New("Frame")({
						Name = "Line",
						Position = UDim2.fromOffset(10, 192),
						Size = UDim2.new(1, -20, 0, 4),
						BackgroundColor3 = Color3.fromRGB(20, 20, 24),
						BorderSizePixel = 0,
					}),
					StudPanel.button(scope, {
						Name = "SelectAll",
						Position = UDim2.fromOffset(0, 210),
						Size = UDim2.new(1, 0, 0, 62),
						Colors = { Color3.fromRGB(92, 176, 52), Color3.fromRGB(46, 120, 30) },
						OnActivated = selectAll,
						Content = {
							scope:New("Frame")({
								Name = "Box",
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.new(0, 10, 0.5, 0),
								Size = UDim2.fromOffset(42, 42),
								BackgroundColor3 = scope:Computed(function(use)
									return if use(allPicked) then PICKED_EDGE else Color3.fromRGB(22, 22, 26)
								end),
								[Children] = {
									Widgets.round(scope),
									scope:New("UIStroke")({ Color = StudPanel.EDGE, Thickness = 2.5 }),
									Widgets.text(scope, {
										Name = "Mark",
										Visible = allPicked,
										Text = "✔",
										TextSize = 26,
										Stroke = 2,
										StrokeColor = StudPanel.EDGE,
									}),
								},
							}),
							Widgets.text(scope, {
								Name = "Label",
								Position = UDim2.fromOffset(58, 0),
								Size = UDim2.new(1, -62, 1, 0),
								Font = StudPanel.FONT,
								Text = "Select All",
								TextScaled = true,
								MaxTextSize = 28,
								Stroke = 3,
								StrokeColor = StudPanel.EDGE,
							}),
						},
					}),
					Widgets.text(scope, {
						Name = "Note",
						Position = UDim2.fromOffset(4, 290),
						Size = UDim2.new(1, -8, 0, 96),
						Font = Theme.SMALL_FONT,
						Text = "Pets in your pen, and the pet you ride, cannot be sold.",
						TextColor3 = Color3.fromRGB(226, 226, 232),
						TextSize = 19,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						Stroke = 1.5,
						StrokeColor = StudPanel.EDGE,
					}),
				},
			}),

			-- The Pets and Eggs tabs, over the cards.
			scope:New("Frame")({
				Name = "Tabs",
				Position = UDim2.fromOffset(SELL_SIDE + 40, 12),
				Size = UDim2.new(1, -(SELL_SIDE + 60), 0, 50),
				BackgroundTransparency = 1,
				[Children] = {
					tabButton("PetsTab", "Pets", 0, false),
					tabButton("EggsTab", "Eggs", 224, true),
				},
			}),

			-- The cards.
			scope:New("ScrollingFrame")({
				Name = "Scroll",
				Position = UDim2.fromOffset(SELL_SIDE + 26, 64),
				Size = UDim2.new(1, -(SELL_SIDE + 30), 1, -(SELL_FOOT + 76)),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 12,
				ScrollBarImageColor3 = Color3.fromRGB(190, 190, 198),
				ScrollBarImageTransparency = 0,
				[Children] = {
					Widgets.padding(scope, 14, 8, 14),
					scope:New("UIPadding")({ PaddingRight = UDim.new(0, 22), PaddingTop = UDim.new(0, 14) }),
					scope:New("UIGridLayout")({
						CellSize = UDim2.new(1 / 3, -14, 0, SELL_CARD_HEIGHT),
						CellPadding = UDim2.fromOffset(14, 14),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					KeyedList.build(scope, items, function(cardScope, _uid, item)
						return sellCard(cardScope, item, selected, order, toggle)
					end),
				},
			}),
			Widgets.text(scope, {
				Name = "Empty",
				Position = UDim2.fromOffset(SELL_SIDE + 40, 120),
				Size = UDim2.new(1, -(SELL_SIDE + 80), 0, 120),
				Visible = scope:Computed(function(use)
					return not use(anything)
				end),
				Font = StudPanel.FONT,
				Text = scope:Computed(function(use)
					return if use(tab) == "Eggs"
						then "No eggs to sell yet! Eggs you are carrying show up here."
						else "No pets to sell yet! Pets out of your pen show up here."
				end),
				TextSize = 26,
				TextWrapped = true,
				Stroke = 2.5,
				StrokeColor = StudPanel.EDGE,
			}),

			-- The bottom bar: the picked cards' worth, and "Sell (n)".
			scope:New("Frame")({
				Name = "Footer",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 10, 1, -10),
				Size = UDim2.new(1, -20, 0, SELL_FOOT - 4),
				BackgroundColor3 = Color3.fromRGB(26, 26, 30),
				ClipsDescendants = true,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.border(scope, 3, StudPanel.EDGE),
					TrailCards.grid(scope, Vector2.new(SELL_WIDTH, SELL_FOOT), 0.85, 0.96, 24),
					Widgets.text(scope, {
						Name = "TotalLabel",
						Position = UDim2.fromOffset(24, 0),
						Size = UDim2.new(0, 230, 1, 0),
						Font = StudPanel.FONT,
						Text = "Total Value:",
						TextSize = 34,
						TextXAlignment = Enum.TextXAlignment.Left,
						Stroke = 3,
						StrokeColor = StudPanel.EDGE,
					}),
					Widgets.text(scope, {
						Name = "Cash",
						Position = UDim2.fromOffset(250, 0),
						Size = UDim2.new(0, 60, 1, 0),
						Text = "💵",
						TextSize = 46,
					}),
					CardBits.label(scope, {
						Name = "Total",
						Position = UDim2.fromOffset(316, 0),
						Size = UDim2.new(1, -660, 1, 0),
						Text = scope:Computed(function(use)
							return CardBits.money(use(total))
						end),
						TextScaled = true,
						MaxTextSize = 44,
						TextXAlignment = Enum.TextXAlignment.Left,
						Stroke = 3,
					}),
					StudPanel.button(scope, {
						Name = "SellButton",
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(300, 60),
						Text = scope:Computed(function(use)
							return `Sell ({use(count)})`
						end),
						TextSize = 36,
						Stroke = 3,
						OnActivated = sell,
					}),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Fuse machine
--
-- Copies the owner's "Fuse Machine" reference (decided 29 Nov 2026): a magenta title bar; on a slate blue body of
-- raised squares, "Bring 3 same Pets to Fuse" (the 3 in red) over a slanted line with its key words in green; three
-- dark slots in a row, each "Empty" with a green "+" button and the size of the pet put in at its foot; dark pipes
-- from the slots to a box in the middle with a big "?"; and a green button at the bottom counting the pets still
-- needed ("3 Pets Left"), then "Fuse!". The "+" opens a picker of the pets that can go in (out of the pen, not ridden,
-- and the same kind as any already in). Beside the machine, a card shows that three small pets make one big one.
-- The rules are in the server's Logic/Fuse; the odds shown in the box are worked out the same way.

local FUSE_WIDTH = 760
local FUSE_HEIGHT = 630
local SLOT_WIDTH = 196
local SLOT_HEIGHT = 150
local SLOT_TOP = 100
local HUB_TOP = 282
local HUB_WIDTH = 176
local HUB_HEIGHT = 132
local PIPE = 14
local PIPE_COLOR = Color3.fromRGB(28, 28, 40)
local NOTCH_GREEN = Color3.fromRGB(96, 222, 40)
local FUSE_GREEN_HEX = "#8CF03C"
local FUSE_RED_HEX = "#FF4646"
-- The pet the explainer card shows small and big.
local EXAMPLE_PET = "Fox"

-- The pets that can go in the machine now: out of the pen, not ridden, with a runway egg to come back as.
local function fusible(pets: { any }, mount: string): { any }
	local list = {}
	for _, pet in pets do
		if not pet.inPen and pet.uid ~= mount and EggSpec.placeOf(pet.egg or "") ~= nil then
			table.insert(list, pet)
		end
	end
	return list
end

-- The odds the three pets give, as lines for the box: each size it can come out at, and each mutation other than
-- Normal (Logic/Fuse.odds, worked out the same way).
local function oddsText(pets: { any }): string
	local sizes: { [string]: number } = {}
	local variants: { [string]: number } = {}
	local share = 1 / #pets
	for _, pet in pets do
		local size = Weight.sizeOf(Weight.clean(pet.kg))
		local grow = PetTraits.GROW_CHANCE[size] or 0
		local grown = PetTraits.nextSize(size)
		sizes[grown] = (sizes[grown] or 0) + share * grow
		if grow < 1 then
			sizes[size] = (sizes[size] or 0) + share * (1 - grow)
		end
		local variant = pet.variant or "Normal"
		variants[variant] = (variants[variant] or 0) + share
	end
	local lines = {}
	for _, size in PetTraits.Sizes do
		local chance = sizes[size]
		if chance and chance > 0.001 then
			local color = CardBits.hex(CardBits.SIZE_COLORS[size] or Theme.WHITE)
			table.insert(lines, `<font color="{color}">{string.upper(size)}</font> {math.floor(chance * 100 + 0.5)}%`)
		end
	end
	for _, variant in PetTraits.Variants do
		local chance = variants[variant]
		if variant ~= "Normal" and chance then
			local color = CardBits.hex(CardBits.MUTATION_COLORS[variant] or Theme.WHITE)
			table.insert(
				lines,
				`<font color="{color}">{string.upper(variant)}</font> {math.floor(chance * 100 + 0.5)}%`
			)
		end
	end
	return table.concat(lines, "\n")
end

local function pipe(scope, name: string, position: UDim2, size: UDim2)
	return scope:New("Frame")({
		Name = name,
		Position = position,
		Size = size,
		BackgroundColor3 = PIPE_COLOR,
		BorderSizePixel = 0,
		[Children] = { Widgets.border(scope, 2, StudPanel.EDGE) },
	})
end

local function notch(scope, name: string, position: UDim2, size: UDim2)
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = size,
		BackgroundColor3 = NOTCH_GREEN,
		ZIndex = 2,
		[Children] = { Widgets.border(scope, 2, StudPanel.EDGE) },
	})
end

-- One of the three slots: "Empty" with a green "+", or the pet put in (tap it to take it out), its size at the foot.
local function fuseSlot(scope, index: number, xScale: number, slotPet, onAdd, onRemove)
	local look = StudPanel.Looks.Fuse
	local filled = scope:Computed(function(use)
		return use(slotPet) ~= nil
	end)
	local empty = scope:Computed(function(use)
		return use(slotPet) == nil
	end)
	return scope:New("TextButton")({
		Name = "Slot" .. index,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(xScale, 0, 0, SLOT_TOP),
		Size = UDim2.fromOffset(SLOT_WIDTH, SLOT_HEIGHT),
		AutoButtonColor = false,
		BackgroundColor3 = look.card,
		Text = "",
		[OnEvent("Activated")] = function()
			if Fusion.peek(slotPet) then
				onRemove(index)
			end
		end,
		[Children] = {
			Widgets.corner(scope, 4),
			Widgets.border(scope, 3, StudPanel.EDGE),
			TrailCards.grid(scope, Vector2.new(SLOT_WIDTH, SLOT_HEIGHT), 0.8, 0.95, 20),
			CardBits.label(scope, {
				Name = "Label",
				Position = UDim2.fromOffset(6, 4),
				Size = UDim2.new(1, -12, 0, 34),
				Text = scope:Computed(function(use)
					local pet = use(slotPet)
					return if pet then CardBits.petName(pet.kind) else "Empty"
				end),
				TextColor3 = scope:Computed(function(use)
					local pet = use(slotPet)
					return if pet then CardBits.nameColor(pet.variant) else Theme.WHITE
				end),
				TextScaled = true,
				MaxTextSize = 30,
				Stroke = 2.5,
			}),
			StudPanel.button(scope, {
				Name = "Add",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 78),
				Size = UDim2.fromOffset(150, 56),
				Visible = empty,
				Font = StudPanel.FONT,
				Text = "+",
				TextSize = 64,
				Stroke = 3,
				OnActivated = function()
					onAdd(index)
				end,
			}),
			PetPictures.view(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(8, 36),
				Size = UDim2.new(1, -16, 1, -62),
				Visible = filled,
				Kind = scope:Computed(function(use)
					local pet = use(slotPet)
					return if pet then pet.kind else nil
				end),
				Variant = scope:Computed(function(use)
					local pet = use(slotPet)
					return if pet then pet.variant else nil
				end),
			}),
			CardBits.label(scope, {
				Name = "Fits",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.new(1, -12, 0, 24),
				Font = StudPanel.BLACK_FONT,
				Text = scope:Computed(function(use)
					local pet = use(slotPet)
					return if pet then string.upper(Weight.sizeOf(Weight.clean(pet.kg))) else "ANY SIZE"
				end),
				TextColor3 = Color3.fromRGB(236, 236, 244),
				TextSize = 18,
				Stroke = 2,
			}),
			-- The green tab under the slot, where its pipe starts.
			scope:New("Frame")({
				Name = "Tab",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.fromOffset(76, 14),
				BackgroundColor3 = NOTCH_GREEN,
				[Children] = { Widgets.border(scope, 2, StudPanel.EDGE) },
			}),
		},
	})
end

-- The card beside the machine: three small pets make about one big one.
local function fuseExplainer(scope, visible, onOk)
	local look = StudPanel.Looks.Fuse
	local small = {}
	for index, spot in { { 0.14, 0.18 }, { 0.3, 0.42 }, { 0.12, 0.62 } } do
		table.insert(
			small,
			PetPictures.view(scope, {
				Name = "Small" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(spot[1] + 0.06, spot[2]),
				Size = UDim2.fromOffset(62, 62),
				Kind = EXAMPLE_PET,
			})
		)
	end
	return scope:New("Frame")({
		Name = "Explainer",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(-16, 170),
		Size = UDim2.fromOffset(270, 230),
		Visible = visible,
		BackgroundColor3 = look.body,
		[Children] = {
			Widgets.corner(scope, 6),
			Widgets.border(scope, 4, StudPanel.EDGE),
			TrailCards.grid(scope, Vector2.new(270, 230), 0.8, 0.95, 20),
			scope:New("Frame")({
				Name = "Pictures",
				Size = UDim2.new(1, 0, 0, 150),
				BackgroundTransparency = 1,
				[Children] = {
					small,
					Widgets.text(scope, {
						Name = "About",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(50, 50),
						Font = StudPanel.BLACK_FONT,
						Text = "≈",
						TextSize = 48,
						Stroke = 3,
						StrokeColor = StudPanel.EDGE,
					}),
					PetPictures.view(scope, {
						Name = "Big",
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -6, 0.5, 0),
						Size = UDim2.fromOffset(116, 130),
						Kind = EXAMPLE_PET,
						Zoom = 1.15,
					}),
				},
			}),
			StudPanel.button(scope, {
				Name = "Ok",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -14),
				Size = UDim2.fromOffset(170, 56),
				Text = "OK!",
				TextSize = 32,
				Stroke = 3,
				OnActivated = onOk,
			}),
		},
	})
end

-- The picker the "+" opens: a card for each pet that can go in.
local function fusePicker(scope, open, candidates, onPick, onClose)
	local look = StudPanel.Looks.Fuse
	return scope:New("Frame")({
		Name = "Picker",
		Size = UDim2.fromScale(1, 1),
		Visible = open,
		BackgroundColor3 = Color3.fromRGB(24, 24, 36),
		BackgroundTransparency = 0,
		ZIndex = 5,
		[Children] = {
			CardBits.label(scope, {
				Name = "Heading",
				Position = UDim2.fromOffset(20, 10),
				Size = UDim2.new(1, -100, 0, 48),
				Text = "Pick a pet to fuse",
				TextSize = 36,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Stroke = 3,
			}),
			StudPanel.button(scope, {
				Name = "Back",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 10),
				Size = UDim2.fromOffset(50, 50),
				Colors = StudPanel.RED,
				Font = StudPanel.BLACK_FONT,
				Text = "X",
				TextSize = 30,
				ZIndex = 5,
				OnActivated = onClose,
			}),
			scope:New("ScrollingFrame")({
				Name = "Scroll",
				Position = UDim2.fromOffset(10, 66),
				Size = UDim2.new(1, -20, 1, -76),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 10,
				ScrollBarImageColor3 = Color3.fromRGB(190, 190, 210),
				ZIndex = 5,
				[Children] = {
					Widgets.padding(scope, 6, 6, 6),
					scope:New("UIGridLayout")({
						CellSize = UDim2.new(0.25, -10, 0, 186),
						CellPadding = UDim2.fromOffset(10, 10),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					scope:ForValues(candidates, function(_use, cardScope, pet)
						return cardScope:New("TextButton")({
							Name = "Pet_" .. pet.uid,
							LayoutOrder = pet.order,
							AutoButtonColor = false,
							BackgroundColor3 = look.card,
							Text = "",
							ZIndex = 5,
							[OnEvent("Activated")] = function()
								onPick(pet.uid)
							end,
							[Children] = {
								Widgets.corner(cardScope, 6),
								Widgets.border(cardScope, 3, StudPanel.EDGE),
								CardBits.label(cardScope, {
									Name = "PetName",
									Position = UDim2.fromOffset(8, 4),
									Size = UDim2.new(1, -16, 0, 24),
									Text = CardBits.petName(pet.kind),
									TextColor3 = CardBits.nameColor(pet.variant),
									TextScaled = true,
									MaxTextSize = 20,
									ZIndex = 5,
									Stroke = 2,
								}),
								CardBits.label(cardScope, {
									Name = "Tags",
									Position = UDim2.fromOffset(8, 28),
									Size = UDim2.new(1, -16, 0, 16),
									Font = Theme.SMALL_FONT,
									Text = CardBits.tags(pet.rarity, pet.variant, Weight.sizeOf(Weight.clean(pet.kg))),
									TextScaled = true,
									MaxTextSize = 12,
									ZIndex = 5,
									Stroke = 1.5,
								}),
								PetPictures.view(cardScope, {
									Name = "Picture",
									Position = UDim2.fromOffset(6, 46),
									Size = UDim2.new(1, -12, 1, -52),
									ZIndex = 5,
									Kind = pet.kind,
									Variant = pet.variant,
								}),
							},
						})
					end),
				},
			}),
			Widgets.text(scope, {
				Name = "None",
				Position = UDim2.fromOffset(30, 140),
				Size = UDim2.new(1, -60, 0, 120),
				Visible = scope:Computed(function(use)
					return #use(candidates) == 0
				end),
				Font = StudPanel.FONT,
				Text = "No pets to fuse! Take three of the same pet out of your pen first.",
				TextSize = 26,
				TextWrapped = true,
				ZIndex = 5,
				Stroke = 2.5,
				StrokeColor = StudPanel.EDGE,
			}),
		},
	})
end

local function fusePanel(scope)
	-- The uids put in the three slots ("" for empty).
	local chosen = scope:Value({ "", "", "" })
	local pickingFor = scope:Value(0)
	local explained = scope:Value(false)
	-- The egg the last fuse made ({ kind }), shown in the box until a pet goes in again.
	local result = scope:Value(nil :: any)

	local petsByUid = scope:Computed(function(use)
		local map = {}
		for _, pet in use(UiState.pets) do
			map[pet.uid] = pet
		end
		return map
	end)
	-- A pet that has gone (sold, put in the pen) comes out of its slot.
	scope:Observer(petsByUid):onChange(function()
		local map = Fusion.peek(petsByUid)
		local slots = table.clone(Fusion.peek(chosen))
		local changed = false
		for index, uid in slots do
			if uid ~= "" and (map[uid] == nil or map[uid].inPen) then
				slots[index] = ""
				changed = true
			end
		end
		if changed then
			chosen:set(slots)
		end
	end)
	local function slotPet(index: number)
		return scope:Computed(function(use)
			local uid = use(chosen)[index]
			return if uid ~= "" then use(petsByUid)[uid] else nil
		end)
	end
	local inSlots = scope:Computed(function(use)
		local list = {}
		local map = use(petsByUid)
		for _, uid in use(chosen) do
			if uid ~= "" and map[uid] then
				table.insert(list, map[uid])
			end
		end
		return list
	end)
	local left = scope:Computed(function(use)
		return 3 - #use(inSlots)
	end)
	local candidates = scope:Computed(function(use)
		local list = {}
		local already = use(inSlots)
		local taken = {}
		for _, pet in already do
			taken[pet.uid] = true
		end
		local kind = if already[1] then already[1].kind else nil
		for _, pet in fusible(use(UiState.pets), use(UiState.mountChoice)) do
			if not taken[pet.uid] and (kind == nil or pet.kind == kind) then
				table.insert(list, pet)
			end
		end
		table.sort(list, function(a, b)
			if a.kind ~= b.kind then
				return a.kind < b.kind
			end
			return (a.kg or 0) > (b.kg or 0)
		end)
		local cards = {}
		for order, pet in list do
			table.insert(cards, {
				uid = pet.uid,
				kind = pet.kind,
				variant = pet.variant or "Normal",
				rarity = pet.rarity,
				kg = pet.kg,
				order = order,
			})
		end
		return cards
	end)

	local function onAdd(index: number)
		pickingFor:set(index)
	end
	local function onRemove(index: number)
		local slots = table.clone(Fusion.peek(chosen))
		slots[index] = ""
		chosen:set(slots)
	end
	local function onPick(uid: string)
		local slots = table.clone(Fusion.peek(chosen))
		local index = Fusion.peek(pickingFor)
		if index < 1 or slots[index] ~= "" then
			index = table.find(slots, "") or 0
		end
		if index >= 1 then
			slots[index] = uid
			chosen:set(slots)
			result:set(nil)
		end
		pickingFor:set(0)
	end
	local function fuse()
		local uids = {}
		for _, pet in Fusion.peek(inSlots) do
			table.insert(uids, pet.uid)
		end
		if #uids < 3 then
			pickingFor:set(table.find(Fusion.peek(chosen), "") or 1)
			return
		end
		UiState.actions.fusePets(uids, function(egg)
			chosen:set({ "", "", "" })
			result:set(egg)
		end)
	end

	local hubOdds = scope:Computed(function(use)
		local pets = use(inSlots)
		return if #pets == 3 then oddsText(pets) else ""
	end)
	local showResult = scope:Computed(function(use)
		return use(result) ~= nil
	end)

	local panel = StudPanel.frame(scope, {
		Name = "Fuse",
		Title = "Fuse Machine",
		Look = StudPanel.Looks.Fuse,
		Width = FUSE_WIDTH,
		Height = FUSE_HEIGHT,
		Visible = isOpen(scope, "Fuse"),
		OnClose = close,
		Body = {
			CardBits.label(scope, {
				Name = "Heading",
				Position = UDim2.fromOffset(0, 10),
				Size = UDim2.new(1, 0, 0, 46),
				Text = `Bring <font color="{FUSE_RED_HEX}">3</font> same Pets to Fuse`,
				TextSize = 40,
				Stroke = 3.5,
			}),
			CardBits.label(scope, {
				Name = "HowItWorks",
				Position = UDim2.fromOffset(0, 58),
				Size = UDim2.new(1, 0, 0, 30),
				Font = StudPanel.BLACK_FONT,
				Text = `<i><font color="{FUSE_GREEN_HEX}">Fusing</font> gives an egg that hatches `
					.. `<font color="{FUSE_GREEN_HEX}">a size bigger</font>!</i>`,
				TextSize = 24,
				Stroke = 2.5,
			}),

			-- The pipes from the slots to the box, under everything else.
			pipe(
				scope,
				"PipeLeftDown",
				UDim2.new(0.2, -PIPE / 2, 0, SLOT_TOP + SLOT_HEIGHT + 14),
				UDim2.fromOffset(PIPE, HUB_TOP + HUB_HEIGHT / 2 - (SLOT_TOP + SLOT_HEIGHT + 14) + PIPE / 2)
			),
			pipe(
				scope,
				"PipeLeftAcross",
				UDim2.new(0.2, -PIPE / 2, 0, HUB_TOP + HUB_HEIGHT / 2 - PIPE / 2),
				UDim2.new(0.3, PIPE / 2 - HUB_WIDTH / 2, 0, PIPE)
			),
			pipe(
				scope,
				"PipeRightDown",
				UDim2.new(0.8, -PIPE / 2, 0, SLOT_TOP + SLOT_HEIGHT + 14),
				UDim2.fromOffset(PIPE, HUB_TOP + HUB_HEIGHT / 2 - (SLOT_TOP + SLOT_HEIGHT + 14) + PIPE / 2)
			),
			pipe(
				scope,
				"PipeRightAcross",
				UDim2.new(0.5, HUB_WIDTH / 2, 0, HUB_TOP + HUB_HEIGHT / 2 - PIPE / 2),
				UDim2.new(0.3, PIPE / 2 - HUB_WIDTH / 2, 0, PIPE)
			),
			pipe(
				scope,
				"PipeMiddle",
				UDim2.new(0.5, -PIPE / 2, 0, SLOT_TOP + SLOT_HEIGHT + 14),
				UDim2.fromOffset(PIPE, HUB_TOP - (SLOT_TOP + SLOT_HEIGHT + 14))
			),

			fuseSlot(scope, 1, 0.2, slotPet(1), onAdd, onRemove),
			fuseSlot(scope, 2, 0.5, slotPet(2), onAdd, onRemove),
			fuseSlot(scope, 3, 0.8, slotPet(3), onAdd, onRemove),

			-- The box in the middle: a big "?", the odds once three pets are in, or the egg just made.
			scope:New("Frame")({
				Name = "Result",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, HUB_TOP),
				Size = UDim2.fromOffset(HUB_WIDTH, HUB_HEIGHT),
				BackgroundColor3 = StudPanel.Looks.Fuse.card,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.border(scope, 3, StudPanel.EDGE),
					TrailCards.grid(scope, Vector2.new(HUB_WIDTH, HUB_HEIGHT), 0.8, 0.95, 20),
					notch(scope, "NotchTop", UDim2.new(0.5, 0, 0, -2), UDim2.fromOffset(60, 12)),
					notch(scope, "NotchLeft", UDim2.new(0, -2, 0.5, 0), UDim2.fromOffset(12, 60)),
					notch(scope, "NotchRight", UDim2.new(1, 2, 0.5, 0), UDim2.fromOffset(12, 60)),
					Widgets.text(scope, {
						Name = "Mystery",
						Position = scope:Computed(function(use)
							return if use(hubOdds) ~= "" then UDim2.fromOffset(0, 2) else UDim2.fromOffset(0, 0)
						end),
						Size = scope:Computed(function(use)
							return if use(hubOdds) ~= "" then UDim2.new(1, 0, 0, 50) else UDim2.fromScale(1, 1)
						end),
						Visible = scope:Computed(function(use)
							return not use(showResult)
						end),
						Font = StudPanel.BLACK_FONT,
						Text = "?",
						TextColor3 = Color3.fromRGB(214, 214, 224),
						TextSize = scope:Computed(function(use)
							return if use(hubOdds) ~= "" then 46 else 110
						end),
						Stroke = 3,
						StrokeColor = StudPanel.EDGE,
					}),
					CardBits.label(scope, {
						Name = "Odds",
						Position = UDim2.fromOffset(6, 50),
						Size = UDim2.new(1, -12, 1, -56),
						Visible = scope:Computed(function(use)
							return use(hubOdds) ~= "" and not use(showResult)
						end),
						Font = StudPanel.BLACK_FONT,
						Text = hubOdds,
						TextScaled = true,
						MaxTextSize = 18,
						Stroke = 2,
					}),
					PetPictures.view(scope, {
						Name = "Egg",
						Position = UDim2.fromOffset(10, 8),
						Size = UDim2.new(1, -20, 1, -16),
						Visible = showResult,
						Egg = true,
						Kind = scope:Computed(function(use)
							local egg = use(result)
							return if egg then egg.kind else nil
						end),
					}),
				},
			}),

			StudPanel.button(scope, {
				Name = "FuseButton",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -16),
				Size = UDim2.fromOffset(330, 74),
				Text = scope:Computed(function(use)
					local count = use(left)
					if count <= 0 then
						return "Fuse!"
					end
					return if count == 1 then "1 Pet Left" else `{count} Pets Left`
				end),
				TextSize = 40,
				Stroke = 3.5,
				OnActivated = fuse,
			}),

			fusePicker(
				scope,
				scope:Computed(function(use)
					return use(pickingFor) > 0
				end),
				candidates,
				onPick,
				function()
					pickingFor:set(0)
				end
			),
		},
	})

	-- The explainer card stands beside the machine until "OK!" is pressed.
	fuseExplainer(
		scope,
		scope:Computed(function(use)
			return not use(explained)
		end),
		function()
			explained:set(true)
		end
	).Parent =
		panel
	-- A new visit starts with no picker open.
	scope:Observer(UiState.openPanel):onChange(function()
		pickingFor:set(0)
	end)
	return panel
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
