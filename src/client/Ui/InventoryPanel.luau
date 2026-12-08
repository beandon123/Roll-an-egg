-- The Inventory (decided 5 Dec 2026: "add an egg/pet/items inventories"): a menu in the middle of the screen, opened by
-- the Bag tile at the top of the right edge (Ui/Panels), in the frame of the reference-style menus (Ui/StudPanel) with
-- a golden title bar. Three tabs over a grid of dark cards, three to a row:
--     Eggs   every stack of eggs not yet put down (Shared/EggStacks: eggs exactly the same share one), each with its 3D
--            picture, its rarity, mutation and size, its weight and how many there are
--     Pets   every pet, in the pen first, with what it earns, and IN PEN and RIDE marks
--     Items  the zone saddles won in the Index, the trails bought, revives, and Lucky Wheel spins
-- Tapping a card picks it (a green outline), and the column on the left shows it big, with what it is and what can be
-- done with it: HOLD an egg stack (it goes in the player's hand, ready to put down in the pen: EggToolController), put a
-- pet in the pen or take it out, or RIDE it, EQUIP a saddle or trail.
--
-- Like the rest of the HUD this only reads UiState (and the Index's state); the buttons call UiState.actions.

local Load = require(script.Parent.Parent.Load)
local EggStacks = Load.shared("EggStacks")
local HatchMath = Load.shared("HatchMath")
local NumberFormat = Load.shared("NumberFormat")
local PetWorth = Load.shared("PetWorth")
local Rarities = Load.shared("Config", "Rarities")
local Saddles = Load.shared("Config", "Saddles")
local Trails = Load.shared("Config", "Trails")
local Tuning = Load.shared("Config", "Tuning")
local Weight = Load.shared("Weight")

local CardBits = require(script.Parent.CardBits)
local IndexPanel = require(script.Parent.IndexPanel)
local KeyedList = require(script.Parent.KeyedList)
local PetPictures = require(script.Parent.PetPictures)
local RewardsState = require(script.Parent.RewardsState)
local StudPanel = require(script.Parent.StudPanel)
local Theme = require(script.Parent.Theme)
local TrailCards = require(script.Parent.TrailCards)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local InventoryPanel = {}

-- The key UiState.openPanel holds while it is open.
InventoryPanel.KEY = "Inventory"

local WIDTH = 920
local HEIGHT = 620
-- The column on the left, the tabs' height, and a card's height.
local SIDE = 250
local TABS = 54
local CARD_HEIGHT = 214
local PICKED_EDGE = Color3.fromRGB(92, 226, 40)
local GREEN_TEXT = Color3.fromRGB(96, 236, 60)
local SOFT_TEXT = Color3.fromRGB(226, 226, 236)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- A golden title bar over a warm dark body, like a leather bag.
local LOOK = {
	bar = StudPanel.GOLD,
	frame = rgb(52, 44, 40),
	body = rgb(44, 38, 36),
	card = rgb(64, 56, 52),
	cardEdge = rgb(214, 198, 176),
}

local TAB_NAMES = { "Eggs", "Pets", "Items" }

local function rarityOrder(rarity: string?): number
	local info = if rarity then Rarities.Info[rarity] else nil
	return if info then info.order else 0
end

----------------------------------------------------------------------------------------------------------------
-- What each tab lists. Each card's data is kept while it is unchanged, so its card (and 3D picture) is kept too.

local cache: { [string]: any } = {}

-- Reuses the card data kept for `key` if its signature is the same.
local function keep(fresh: { [string]: any }, key: string, sig: string, make: () -> any): any
	local item = cache[key]
	if item == nil or item.sig ~= sig then
		item = make()
		item.sig = sig
	end
	fresh[key] = item
	return item
end

local function replaceCache(prefix: string, fresh: { [string]: any })
	for key in cache do
		if string.sub(key, 1, #prefix) == prefix and fresh[key] == nil then
			cache[key] = nil
		end
	end
	for key, item in fresh do
		cache[key] = item
	end
end

-- Every stack of eggs held: { key, kind, variant, rarity, zone, kg, count, size, grow }.
function InventoryPanel.eggItems(eggs: { any }): { [string]: any }
	local items = {}
	for _, stack in EggStacks.group(eggs) do
		local key = "egg:" .. stack.key
		keep(items, key, `{stack.key}#{stack.count}`, function()
			return {
				key = key,
				stack = stack.key,
				tab = "Eggs",
				kind = stack.kind,
				variant = stack.variant,
				rarity = stack.rarity,
				zone = stack.zone,
				kg = stack.kg,
				count = stack.count,
				size = Weight.sizeOf(stack.kg),
				grow = HatchMath.hatchTime(stack.zone, stack.rarity, stack.kg),
				starter = stack.starter,
			}
		end)
	end
	replaceCache("egg:", items)
	return items
end

-- Every pet: { uid, kind, variant, rarity, kg, inPen, riding, income, size }.
function InventoryPanel.petItems(pets: { any }, mount: string): { [string]: any }
	local items = {}
	for _, pet in pets do
		local variant = pet.variant or "Normal"
		local key = "pet:" .. pet.uid
		local riding = pet.uid == mount
		keep(items, key, `{pet.kind}|{variant}|{pet.kg}|{pet.zone}|{pet.rarity}|{pet.inPen}|{riding}`, function()
			return {
				key = key,
				uid = pet.uid,
				tab = "Pets",
				kind = pet.kind,
				variant = variant,
				rarity = pet.rarity,
				kg = pet.kg,
				inPen = pet.inPen == true,
				riding = riding,
				income = PetWorth.income(pet),
				size = Weight.sizeOf(Weight.clean(pet.kg)),
			}
		end)
	end
	replaceCache("pet:", items)
	return items
end

-- Everything else held: zone saddles, trails, revives and Lucky Wheel spins.
function InventoryPanel.otherItems(
	saddles: { [string]: boolean },
	saddle: string,
	trails: { [string]: boolean },
	trail: string,
	revives: number,
	spins: number
): { [string]: any }
	local items = {}
	for id in saddles do
		local info = Saddles.ById[id]
		if info then
			local key = "saddle:" .. id
			keep(items, key, `{saddle == id}`, function()
				return {
					key = key,
					tab = "Items",
					group = "Saddle",
					id = id,
					name = info.name,
					rarity = info.rarity,
					equipped = saddle == id,
					line = `{Saddles.percent(info)} Max Stamina ⚡`,
					about = "Rides with every pet you call, boosting your Max Stamina.",
					order = 100 + rarityOrder(info.rarity),
				}
			end)
		end
	end
	for id in trails do
		local info = Trails.ById[id]
		if info then
			local key = "trail:" .. id
			keep(items, key, `{trail == id}`, function()
				return {
					key = key,
					tab = "Items",
					group = "Trail",
					id = id,
					name = info.name,
					rarity = info.rarity,
					colors = info.colors,
					equipped = trail == id,
					line = `Stamina x{info.stamina} ⚡`,
					about = "Streams behind you as you run, multiplying your Max Stamina while it is on.",
					order = 200 + info.level,
				}
			end)
		end
	end
	if revives > 0 then
		keep(items, "revive", tostring(revives), function()
			return {
				key = "revive",
				tab = "Items",
				group = "Revive",
				name = "Revive",
				count = revives,
				emoji = "💖",
				line = `x{revives}`,
				about = "Missed your leap? A revive puts you back in the air over the nearest egg. You're asked before one is used.",
				order = 300,
			}
		end)
	end
	if spins > 0 then
		keep(items, "spin", tostring(spins), function()
			return {
				key = "spin",
				tab = "Items",
				group = "Spin",
				name = "Wheel Spin",
				count = spins,
				emoji = "🎡",
				line = `x{spins}`,
				about = "Spins of the Lucky Wheel, today's free ones included.",
				order = 310,
			}
		end)
	end
	replaceCache("saddle:", items)
	replaceCache("trail:", items)
	replaceCache("revive", items)
	replaceCache("spin", items)
	return items
end

-- Each card's place in its grid: eggs rarest and heaviest first; pets in the pen first, then by what they earn;
-- saddles, then trails, then the rest.
function InventoryPanel.order(items: { [string]: any }): { [string]: number }
	local list = {}
	for _, item in items do
		table.insert(list, item)
	end
	table.sort(list, function(a, b)
		if a.tab == "Eggs" then
			local ra, rb = rarityOrder(a.rarity), rarityOrder(b.rarity)
			if ra ~= rb then
				return ra > rb
			end
			if a.kg ~= b.kg then
				return a.kg > b.kg
			end
		elseif a.tab == "Pets" then
			if a.inPen ~= b.inPen then
				return a.inPen
			end
			if a.income ~= b.income then
				return a.income > b.income
			end
		elseif a.order ~= b.order then
			return a.order < b.order
		end
		return a.key < b.key
	end)
	local order = {}
	for index, item in list do
		order[item.key] = index
	end
	return order
end

----------------------------------------------------------------------------------------------------------------
-- Cards

local function itemName(item): string
	if item.tab == "Eggs" then
		local mutation = if item.variant then `{item.variant} ` else ""
		return mutation .. CardBits.eggName(item.kind)
	elseif item.tab == "Pets" then
		return CardBits.petName(item.kind)
	end
	return item.name
end

local function itemTags(item): string
	if item.tab == "Items" then
		return if item.rarity then CardBits.tags(item.rarity) else string.upper(item.group)
	end
	-- A Normal size goes untold, as on the Pets panel.
	return CardBits.tags(item.rarity, item.variant, if item.size ~= "Normal" then item.size else nil)
end

-- The bottom line of a card: how many eggs and their weight, what a pet earns, or what an item does.
local function itemLine(item): string
	if item.tab == "Eggs" then
		return `x{item.count}  <font size="18" color="#E2E2EC">{Weight.format(item.kg)}</font>`
	elseif item.tab == "Pets" then
		return CardBits.perSecond(item.income)
	end
	return item.line
end

-- The picture on a card or in the column: a 3D egg, pet or saddle, a trail's colours, or a big emoji.
local function picture(scope, item, props)
	if item.tab == "Items" and item.group ~= "Saddle" then
		if item.group == "Trail" then
			local keys = {}
			for index, color in item.colors do
				table.insert(
					keys,
					ColorSequenceKeypoint.new(
						(index - 1) / math.max(#item.colors - 1, 1),
						rgb(color[1], color[2], color[3])
					)
				)
			end
			if #keys == 1 then
				table.insert(keys, ColorSequenceKeypoint.new(1, keys[1].Value))
			end
			return scope:New("Frame")({
				Name = props.Name,
				AnchorPoint = props.AnchorPoint,
				Position = props.Position,
				Size = props.Size,
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("Frame")({
						Name = "Ribbon",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(0.9, 0.34),
						Rotation = -14,
						BackgroundColor3 = Theme.WHITE,
						[Children] = {
							Widgets.corner(scope, UDim.new(0.5, 0)),
							scope:New("UIGradient")({ Color = ColorSequence.new(keys) }),
							scope:New("UIStroke")({ Color = CardBits.EDGE, Thickness = 3 }),
						},
					}),
				},
			})
		end
		return Widgets.text(scope, {
			Name = props.Name,
			AnchorPoint = props.AnchorPoint,
			Position = props.Position,
			Size = props.Size,
			Text = item.emoji or "❔",
			TextScaled = true,
		})
	end
	return PetPictures.view(scope, {
		Name = props.Name,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		Kind = if item.group == "Saddle" then item.id else item.kind,
		Variant = item.variant,
		Egg = item.tab == "Eggs",
		Saddle = item.group == "Saddle",
		Spin = props.Spin,
	})
end

-- A small coloured mark on a card's top corner ("IN PEN", "RIDE", "EQUIPPED").
local function mark(scope, name: string, text: string, color: Color3, top: number)
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, top),
		Size = UDim2.fromOffset(96, 24),
		BackgroundColor3 = color,
		ZIndex = 3,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = CardBits.EDGE,
				Thickness = 2,
			}),
			CardBits.label(scope, {
				Name = "Label",
				Size = UDim2.fromScale(1, 1),
				Font = Theme.SMALL_FONT,
				Text = text,
				TextSize = 13,
				ZIndex = 3,
				Stroke = 1.5,
			}),
		},
	})
end

local function card(scope, item, chosen, order, pick)
	local picked = scope:Computed(function(use)
		local now = use(chosen)
		return now ~= nil and now.key == item.key
	end)
	local marks = {}
	if item.tab == "Pets" then
		if item.inPen then
			table.insert(marks, mark(scope, "InPen", "IN PEN", rgb(64, 186, 40), 54))
		end
		if item.riding then
			table.insert(marks, mark(scope, "Riding", "RIDE 🐎", rgb(236, 142, 40), if item.inPen then 82 else 54))
		end
	elseif item.tab == "Items" and item.equipped then
		table.insert(marks, mark(scope, "Equipped", "EQUIPPED", rgb(64, 186, 40), 54))
	elseif item.tab == "Eggs" and item.starter then
		table.insert(marks, mark(scope, "Starter", "STARTER", rgb(236, 142, 40), 54))
	end
	return scope:New("TextButton")({
		Name = item.key,
		LayoutOrder = scope:Computed(function(use)
			return use(order)[item.key] or 0
		end),
		AutoButtonColor = false,
		BackgroundColor3 = LOOK.card,
		Text = "",
		[OnEvent("Activated")] = function()
			pick(item)
		end,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return if use(picked) then PICKED_EDGE else LOOK.cardEdge
				end),
				Thickness = scope:Computed(function(use)
					return if use(picked) then 4 else 3
				end),
			}),
			TrailCards.grid(scope, Vector2.new(300, CARD_HEIGHT), 0.8, 0.95, 24),
			CardBits.label(scope, {
				Name = "ItemName",
				Position = UDim2.fromOffset(10, 6),
				Size = UDim2.new(1, -20, 0, 26),
				Text = itemName(item),
				TextColor3 = if item.tab == "Items" and item.rarity
					then CardBits.rarityColor(item.rarity)
					else CardBits.nameColor(item.variant),
				TextScaled = true,
				MaxTextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 2.5,
			}),
			CardBits.label(scope, {
				Name = "Tags",
				Position = UDim2.fromOffset(12, 32),
				Size = UDim2.new(1, -24, 0, 16),
				Font = Theme.SMALL_FONT,
				Text = itemTags(item),
				TextScaled = true,
				MaxTextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 1.5,
			}),
			picture(scope, item, {
				Name = "Picture",
				Position = UDim2.fromOffset(10, 50),
				Size = UDim2.new(1, -20, 1, -96),
			}),
			CardBits.label(scope, {
				Name = "Line",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -8),
				Size = UDim2.new(1, -16, 0, 34),
				Text = itemLine(item),
				TextColor3 = if item.tab == "Pets" then GREEN_TEXT else Theme.WHITE,
				TextScaled = true,
				MaxTextSize = 28,
				Stroke = 2.5,
			}),
			marks,
			CardBits.tick(scope, { Visible = picked, Position = UDim2.new(1, -10, 0, 10), Size = 30 }),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The column on the left: the picked card, big, and what can be done with it

-- The lines under its name.
local function about(item): string
	if item.tab == "Eggs" then
		local lines = {
			`Weight: <font color="#FFFFFF">{Weight.format(item.kg)}</font>`,
			`Grows in: <font color="#FFFFFF">{NumberFormat.duration(item.grow)}</font>`,
			`You have: <font color="#FFFFFF">{item.count}</font>`,
		}
		if item.variant then
			table.insert(
				lines,
				`Hatches <font color="{CardBits.hex(CardBits.nameColor(item.variant))}">{item.variant}</font>!`
			)
		end
		return table.concat(lines, "\n")
	elseif item.tab == "Pets" then
		local lines = {
			`Earns: <font color="#60EC3C">{CardBits.perSecond(item.income)}</font>`,
			`Weight: <font color="#FFFFFF">{Weight.format(item.kg)}</font>`,
			if item.inPen then "In your pen, earning." else "Resting: put it in your pen to earn.",
		}
		if item.riding then
			table.insert(lines, "Your ride.")
		end
		return table.concat(lines, "\n")
	end
	return `<font color="#FFFFFF">{item.line}</font>\n{item.about}`
end

local function sideColumn(scope, chosen)
	local has = scope:Computed(function(use)
		return use(chosen) ~= nil
	end)
	local function field(get: (any) -> any, default: any)
		return scope:Computed(function(use)
			local item = use(chosen)
			return if item then get(item) else default
		end)
	end
	local isPicture3d = field(function(item)
		return item.tab ~= "Items"
	end, false)
	local isSaddle = field(function(item)
		return item.group == "Saddle"
	end, false)
	local action = field(function(item)
		if item.tab == "Eggs" then
			return "HOLD"
		elseif item.tab == "Pets" then
			return if item.inPen then "TAKE OUT" else "PUT IN PEN"
		elseif item.group == "Saddle" then
			return if item.equipped then "TAKE OFF" else "EQUIP"
		elseif item.group == "Trail" then
			return if item.equipped then "EQUIPPED" else "EQUIP"
		end
		return ""
	end, "")
	local function act()
		local item = peek(chosen)
		if item == nil then
			return
		end
		if item.tab == "Eggs" then
			if not UiState.actions.holdStack(item.stack) then
				UiState.showToast(
					"That egg isn't in your backpack yet: try again in a moment",
					Color3.fromRGB(255, 190, 90)
				)
			end
		elseif item.tab == "Pets" then
			UiState.actions.setInPen(item.uid, not item.inPen)
		elseif item.group == "Saddle" then
			UiState.actions.equipSaddle(if item.equipped then "" else item.id)
		elseif item.group == "Trail" and not item.equipped then
			UiState.actions.equipTrail(item.id)
		end
	end
	return scope:New("Frame")({
		Name = "Side",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(0, SIDE, 1, -24),
		BackgroundColor3 = LOOK.card,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = CardBits.EDGE,
				Thickness = 3,
			}),
			TrailCards.grid(scope, Vector2.new(SIDE, HEIGHT), 0.8, 0.95, 24),
			CardBits.label(scope, {
				Name = "Hint",
				Position = UDim2.fromOffset(12, 0),
				Size = UDim2.new(1, -24, 1, 0),
				Visible = scope:Computed(function(use)
					return not use(has)
				end),
				Text = "Tap a card to see it here",
				TextColor3 = SOFT_TEXT,
				TextSize = 22,
				TextWrapped = true,
				Stroke = 2,
			}),
			-- One 3D picture for eggs and pets, one for saddles (they are drawn differently), one for the rest.
			PetPictures.view(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.new(1, -20, 0, 190),
				Visible = isPicture3d,
				Kind = field(function(item)
					return if item.tab ~= "Items" then item.kind else nil
				end, nil),
				Variant = field(function(item)
					return item.variant
				end, nil),
				Egg = field(function(item)
					return item.tab == "Eggs"
				end, false),
				Spin = 0.6,
			}),
			PetPictures.view(scope, {
				Name = "SaddlePicture",
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.new(1, -20, 0, 190),
				Visible = isSaddle,
				Kind = field(function(item)
					return if item.group == "Saddle" then item.id else nil
				end, nil),
				Saddle = true,
				Spin = 0.6,
			}),
			CardBits.label(scope, {
				Name = "Emoji",
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.new(1, -20, 0, 190),
				Visible = field(function(item)
					return item.tab == "Items" and item.group ~= "Saddle"
				end, false),
				Text = field(function(item)
					return if item.group == "Trail" then "✨" else item.emoji or ""
				end, ""),
				TextSize = 120,
				Stroke = 0,
			}),
			CardBits.label(scope, {
				Name = "ItemName",
				Position = UDim2.fromOffset(10, 206),
				Size = UDim2.new(1, -20, 0, 32),
				Visible = has,
				Text = field(itemName, ""),
				TextColor3 = field(function(item)
					return if item.tab == "Items" and item.rarity
						then CardBits.rarityColor(item.rarity)
						else CardBits.nameColor(item.variant)
				end, Theme.WHITE),
				TextScaled = true,
				MaxTextSize = 28,
				Stroke = 3,
			}),
			CardBits.label(scope, {
				Name = "Tags",
				Position = UDim2.fromOffset(10, 240),
				Size = UDim2.new(1, -20, 0, 18),
				Visible = has,
				Font = Theme.SMALL_FONT,
				Text = field(itemTags, ""),
				TextScaled = true,
				MaxTextSize = 14,
				Stroke = 1.5,
			}),
			CardBits.label(scope, {
				Name = "About",
				Position = UDim2.fromOffset(14, 266),
				Size = UDim2.new(1, -28, 1, -350),
				Visible = has,
				Font = Theme.SMALL_FONT,
				Text = field(about, ""),
				TextColor3 = SOFT_TEXT,
				TextSize = 17,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Stroke = 1.5,
			}),
			StudPanel.button(scope, {
				Name = "Action",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -12),
				Size = UDim2.new(1, -24, 0, 56),
				Visible = scope:Computed(function(use)
					return use(action) ~= ""
				end),
				Colors = scope:Computed(function(use)
					local now = use(action)
					return if now == "EQUIPPED"
						then StudPanel.GREY
						elseif now == "TAKE OUT" or now == "TAKE OFF" then StudPanel.RED
						else StudPanel.GREEN
				end),
				Text = action,
				TextSize = 28,
				Stroke = 3,
				OnActivated = act,
			}),
			-- A pet can be ridden from here too.
			StudPanel.button(scope, {
				Name = "Ride",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -76),
				Size = UDim2.new(1, -24, 0, 46),
				Visible = field(function(item)
					return item.tab == "Pets"
				end, false),
				Colors = StudPanel.SKY,
				Text = "RIDE 🐎",
				TextSize = 24,
				Stroke = 3,
				OnActivated = function()
					local item = peek(chosen)
					if item and item.tab == "Pets" then
						UiState.openPanel:set(nil)
						UiState.actions.ridePet(item.uid)
					end
				end,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The menu

function InventoryPanel.build(scope)
	local tab = scope:Value("Eggs")
	-- The card picked on each tab (its key), if any.
	local picks = scope:Value({} :: { [string]: string })

	local eggs = scope:Computed(function(use)
		return InventoryPanel.eggItems(use(UiState.eggs))
	end)
	local pets = scope:Computed(function(use)
		return InventoryPanel.petItems(use(UiState.pets), use(UiState.mountChoice))
	end)
	local others = scope:Computed(function(use)
		local index = use(IndexPanel.state)
		return InventoryPanel.otherItems(
			index.saddles or {},
			index.saddle or "",
			use(UiState.trailsOwned),
			use(UiState.trailEquipped),
			use(UiState.revives),
			if RewardsState.spins then use(RewardsState.spins) else 0
		)
	end)
	local function itemsOf(use, name: string)
		return use(if name == "Eggs" then eggs elseif name == "Pets" then pets else others)
	end
	local items = scope:Computed(function(use)
		return itemsOf(use, use(tab))
	end)
	local order = scope:Computed(function(use)
		return InventoryPanel.order(use(items))
	end)
	-- The picked card, or the first one if none (or the picked one has gone).
	local chosen = scope:Computed(function(use)
		local all = use(items)
		local key = use(picks)[use(tab)]
		if key and all[key] then
			return all[key]
		end
		local first, firstOrder = nil, math.huge
		for itemKey, place in use(order) do
			if place < firstOrder then
				first, firstOrder = all[itemKey], place
			end
		end
		return first
	end)
	local function pick(item)
		local now = table.clone(peek(picks))
		now[item.tab] = item.key
		picks:set(now)
	end
	local anything = scope:Computed(function(use)
		return next(use(items)) ~= nil
	end)

	local function tabButton(name: string, index: number)
		return StudPanel.button(scope, {
			Name = name .. "Tab",
			Position = UDim2.new((index - 1) / 3, if index == 1 then 0 else 6, 0, 0),
			Size = UDim2.new(1 / 3, -8, 0, TABS - 6),
			Colors = scope:Computed(function(use)
				return if use(tab) == name then StudPanel.GREEN else StudPanel.GREY
			end),
			Text = scope:Computed(function(use)
				local count = 0
				for _, item in itemsOf(use, name) do
					count += if item.tab == "Eggs" then item.count else 1
				end
				if name == "Pets" then
					return `Pets ({count}/{Tuning.MAX_PETS})`
				end
				return `{name} ({count})`
			end),
			TextSize = 26,
			Stroke = 3,
			OnActivated = function()
				tab:set(name)
			end,
		})
	end

	local tabs = {}
	for index, name in TAB_NAMES do
		table.insert(tabs, tabButton(name, index))
	end

	return StudPanel.frame(scope, {
		Name = "Inventory",
		Title = "Inventory",
		Icon = "🎒",
		Look = LOOK,
		Width = WIDTH,
		Height = HEIGHT,
		Visible = scope:Computed(function(use)
			return use(UiState.openPanel) == InventoryPanel.KEY
		end),
		OnClose = function()
			UiState.openPanel:set(nil)
		end,
		Body = {
			sideColumn(scope, chosen),
			scope:New("Frame")({
				Name = "Tabs",
				Position = UDim2.fromOffset(SIDE + 26, 12),
				Size = UDim2.new(1, -(SIDE + 40), 0, TABS),
				BackgroundTransparency = 1,
				[Children] = tabs,
			}),
			scope:New("ScrollingFrame")({
				Name = "Scroll",
				Position = UDim2.fromOffset(SIDE + 20, 12 + TABS),
				Size = UDim2.new(1, -(SIDE + 24), 1, -(TABS + 20)),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 12,
				ScrollBarImageColor3 = Color3.fromRGB(214, 198, 176),
				ScrollBarImageTransparency = 0,
				[Children] = {
					scope:New("UIPadding")({
						PaddingTop = UDim.new(0, 10),
						PaddingLeft = UDim.new(0, 8),
						PaddingRight = UDim.new(0, 22),
						PaddingBottom = UDim.new(0, 12),
					}),
					scope:New("UIGridLayout")({
						CellSize = UDim2.new(1 / 3, -12, 0, CARD_HEIGHT),
						CellPadding = UDim2.fromOffset(12, 12),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					KeyedList.build(scope, items, function(cardScope, _key, item)
						return card(cardScope, item, chosen, order, pick)
					end),
				},
			}),
			CardBits.label(scope, {
				Name = "Empty",
				Position = UDim2.fromOffset(SIDE + 40, 120),
				Size = UDim2.new(1, -(SIDE + 80), 0, 140),
				Visible = scope:Computed(function(use)
					return not use(anything)
				end),
				Font = StudPanel.FONT,
				Text = scope:Computed(function(use)
					local now = use(tab)
					return if now == "Eggs"
						then "No eggs yet! Catch eggs on the runway and they show up here."
						elseif now == "Pets" then "No pets yet! Put an egg down in your pen and hatch it."
						else "No items yet! Saddles from the Index, trails, revives and spins show up here."
				end),
				TextSize = 26,
				TextWrapped = true,
				Stroke = 2.5,
			}),
		},
	})
end

return InventoryPanel
