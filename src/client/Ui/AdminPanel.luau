-- The admin panel, built with Fusion: an ADMIN button at the top right (for admins only), under the reward tiles in
-- the corner, that opens a window with five tabs.
--     Eggs      drop any egg on the runway, in front of you or at its zone's chute, or put it in your inventory
--     Pets      spawn any pet next to you, stand a whole zone's pets in front of you, or put a pet in your inventory,
--               in the mutation picked (Normal, Gold, Diamond, Rainbow, or the packs' Molten); the Golem
--               Egg's golems can be spawned and stood in a row too (not given: their egg is not built yet), with the new
--               looks drawn for pets beside them to compare
--     Me        flight, walk speed, stamina, and what is in your inventory
--     Events    start the Titanic Egg or Magma Rain, or stop the one on; close or open the runway now
--     Teleport  the hub, the Model Showroom, the end cliff, any zone, any other player
-- It only reads AdminState (and UiState for the runway cycle). Its buttons call the `run` function it is given,
-- which sends the command to the server and puts the answer in the status line (see AdminController).

local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local AdminTools = Load.shared("Config", "AdminTools")
local CycleClock = Load.shared("CycleClock")
local EggModels = Load.shared("EggModels")
local GolemEgg = Load.shared("Config", "GolemEgg")
local NumberFormat = Load.shared("NumberFormat")
local PetModels = Load.shared("PetModels")
local Rarities = Load.shared("Config", "Rarities")
local Weight = Load.shared("Weight")
local Zones = Load.shared("Config", "Zones")

local AdminState = require(script.Parent.AdminState)
local RewardPanels = require(script.Parent.RewardPanels)
local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromRGB(170, 176, 196)
local PANEL = Color3.fromRGB(26, 28, 36)
local CARD = Color3.fromRGB(40, 43, 56)
local BUTTON = Color3.fromRGB(64, 68, 90)
local SELECTED = Color3.fromRGB(255, 200, 80)
local GOOD = Color3.fromRGB(130, 230, 140)
local BAD = Color3.fromRGB(255, 125, 125)
local ADMIN_RED = Color3.fromRGB(214, 64, 76)
local FLYING_GREEN = Color3.fromRGB(46, 150, 90)

-- Laid out for a 720-pixel-tall screen and scaled to fit others, like the HUD.
local REFERENCE_HEIGHT = 720
local WINDOW_WIDTH = 384
local WINDOW_HEIGHT = 476
-- The ADMIN button sits just under the reward tiles in the top right corner (moved there on 5 Dec 2026, when the tiles
-- went up into the corner), and its window opens under it.
local TOGGLE_TOP = RewardPanels.TILES_BOTTOM + 6
local TOGGLE_HEIGHT = 36
local TABS = { "Eggs", "Pets", "Me", "Events", "Teleport" }
-- Inventory lines listed at most (the rest are summed up in one line).
local MAX_INVENTORY_LINES = 24

type Run = (command: string, args: { [string]: any }?) -> ()

local AdminPanel = {}

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function corner(scope, radius: number)
	return scope:New("UICorner")({ CornerRadius = UDim.new(0, radius) })
end

local function padding(scope, pixels: number)
	return scope:New("UIPadding")({
		PaddingTop = UDim.new(0, pixels),
		PaddingBottom = UDim.new(0, pixels),
		PaddingLeft = UDim.new(0, pixels),
		PaddingRight = UDim.new(0, pixels),
	})
end

local function column(scope, gap: number)
	return scope:New("UIListLayout")({
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

-- A button. `Selected` (true, or a state) outlines it in gold; `Text` and `Color` may be states too.
local function button(scope, props)
	return scope:New("TextButton")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = props.Color or BUTTON,
		AutoButtonColor = true,
		Font = Enum.Font.GothamBold,
		Text = props.Text,
		TextColor3 = WHITE,
		TextSize = props.TextSize or 13,
		TextWrapped = true,
		TextStrokeTransparency = if props.Stroke then 0.5 else 1,
		[OnEvent("Activated")] = props.OnClick,
		[Children] = {
			corner(scope, 8),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = SELECTED,
				Thickness = 2,
				Enabled = props.Selected or false,
			}),
		},
	})
end

local function label(scope, props)
	return scope:New("TextLabel")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Position = props.Position,
		Size = props.Size or UDim2.fromScale(1, 0),
		AutomaticSize = if props.Size then nil else Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = props.Font or Enum.Font.GothamBold,
		Text = props.Text,
		TextColor3 = props.Color or WHITE,
		TextSize = props.TextSize or 13,
		TextWrapped = true,
		TextXAlignment = props.XAlignment or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
end

-- A titled card in the panel, as tall as what is in it.
local function section(scope, name: string, title: string, order: number, contents: { any })
	return scope:New("Frame")({
		Name = name,
		LayoutOrder = order,
		BackgroundColor3 = CARD,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		[Children] = {
			corner(scope, 10),
			padding(scope, 8),
			column(scope, 6),
			label(scope, { Name = "Title", Text = title, LayoutOrder = 0, Color = MUTED, TextSize = 12 }),
			contents,
		},
	})
end

-- Buttons in equal cells, `columns` to a line, wrapping onto as many lines as they need.
local function grid(scope, name: string, order: number, columns: number, contents: { any })
	return scope:New("Frame")({
		Name = name,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		[Children] = {
			scope:New("UIGridLayout")({
				CellPadding = UDim2.fromOffset(6, 6),
				CellSize = UDim2.new(1 / columns, -6 * (columns - 1) / columns, 0, 30),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			contents,
		},
	})
end

-- One button per option; the one matching `current` is outlined.
local function choices(scope, name: string, order: number, options: { { text: string, value: any } }, current, pick)
	local buttons = {}
	for index, option in options do
		table.insert(
			buttons,
			button(scope, {
				Name = tostring(option.value),
				LayoutOrder = index,
				Text = option.text,
				Selected = scope:Computed(function(use)
					return use(current) == option.value
				end),
				OnClick = function()
					pick(option.value)
				end,
			})
		)
	end
	return grid(scope, name, order, math.min(#options, 4), buttons)
end

-- The six zones as buttons in their colours; clicking one picks it.
-- The zone buttons, and with `golems` a button for the Golem Egg (selected as zone 0).
local function zonePicker(scope, order: number, selected, golems: boolean?)
	local buttons = {}
	for _, zone in Zones.List do
		table.insert(
			buttons,
			button(scope, {
				Name = zone.key,
				LayoutOrder = zone.id,
				Text = zone.name,
				Color = rgb(zone.accent),
				Stroke = true,
				Selected = scope:Computed(function(use)
					return use(selected) == zone.id
				end),
				OnClick = function()
					selected:set(zone.id)
				end,
			})
		)
	end
	if golems then
		table.insert(
			buttons,
			button(scope, {
				Name = "GolemEgg",
				LayoutOrder = #Zones.List + 1,
				Text = GolemEgg.NAME,
				Color = Color3.fromRGB(150, 110, 220),
				Stroke = true,
				Selected = scope:Computed(function(use)
					return use(selected) == 0
				end),
				OnClick = function()
					selected:set(0)
				end,
			})
		)
	end
	return grid(scope, "Zones", order, 3, buttons)
end

-- One egg or pet: a dot in its rarity's colour, its name and rarity, and small buttons on the right.
local function itemRow(scope, props)
	local info = Rarities.Info[props.rarity]
	local color = if info then rgb(info.color) else WHITE
	local buttonWidth = 54
	local buttonsWidth = #props.buttons * (buttonWidth + 6)
	local contents = {
		scope:New("Frame")({
			Name = "Dot",
			Position = UDim2.new(0, 0, 0.5, -5),
			Size = UDim2.fromOffset(10, 10),
			BackgroundColor3 = color,
			[Children] = { corner(scope, 5) },
		}),
		label(scope, {
			Name = "Title",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -16 - buttonsWidth, 0, 17),
			Text = props.title,
		}),
		label(scope, {
			Name = "Rarity",
			Position = UDim2.fromOffset(16, 16),
			Size = UDim2.new(1, -16 - buttonsWidth, 0, 14),
			Text = props.rarity,
			Color = color,
			TextSize = 11,
			Font = Enum.Font.Gotham,
		}),
	}
	for index, spec in props.buttons do
		table.insert(
			contents,
			button(scope, {
				Name = spec.text,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -(#props.buttons - index) * (buttonWidth + 6), 0.5, 0),
				Size = UDim2.fromOffset(buttonWidth, 26),
				Text = spec.text,
				TextSize = 12,
				OnClick = spec.onClick,
			})
		)
	end
	return scope:New("Frame")({
		Name = props.name,
		LayoutOrder = props.order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 32),
		[Children] = contents,
	})
end

-- The weight picker shared by the Eggs and Pets tabs (Config/AdminTools.WEIGHTS): what eggs and pets are dropped,
-- given and spawned at, or a rolled weight.
local function weightPicker(scope, order: number)
	local options = {}
	for _, kg in AdminTools.WEIGHTS do
		local text = if kg == 0 then "Random" else Weight.format(kg)
		if kg >= Weight.Config.TRAMPLE_KG then
			-- An egg this heavy tramples every obstacle (a pet tramples those around its size: Shared/Obstacles).
			text ..= " (egg tramples)"
		end
		table.insert(options, { text = text, value = kg })
	end
	return choices(scope, "Weights", order, options, AdminState.weight, function(value)
		AdminState.weight:set(value)
	end)
end

-- The weight slider (decided 1 Dec 2026: "give me a slider for choosing what kg i want to spawn an egg or pet in"): from
-- 100 kg at its left end to 99 million kg at its right, along the scale of powers of ten as weights go (Shared/Weight),
-- to three figures. The weight `fraction` of the way along it (0 to 1).
function AdminPanel.weightAt(fraction: number): number
	local low, high = math.log10(Weight.Config.MIN_KG), math.log10(Weight.Config.MAX_KG)
	local kg = 10 ^ (low + (high - low) * math.clamp(fraction, 0, 1))
	local step = 10 ^ math.max(0, math.floor(math.log10(kg)) - 2)
	return Weight.clean(math.round(kg / step) * step)
end

-- How far along the weight slider a weight is, from 0 (100 kg) to 1 (99 million kg).
function AdminPanel.fractionOf(kg: number): number
	local low, high = math.log10(Weight.Config.MIN_KG), math.log10(Weight.Config.MAX_KG)
	return math.clamp((math.log10(Weight.clean(kg)) - low) / (high - low), 0, 1)
end

-- The slider under the weight buttons: clicking or dragging along it sets the weight eggs and pets are dropped, given
-- and spawned at (AdminState.weight), to any weight; the buttons above it still pick a rolled weight or a round one.
local function weightSlider(scope, order: number)
	local track: GuiObject? = nil
	local dragging = false
	local function setFrom(x: number)
		local bar = track
		if bar == nil or bar.AbsoluteSize.X <= 0 then
			return
		end
		AdminState.weight:set(AdminPanel.weightAt((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X))
	end
	local function pointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	table.insert(
		scope,
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if
				dragging
				and (
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				)
			then
				setFrom(input.Position.X)
			end
		end)
	)
	table.insert(
		scope,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if pointer(input) then
				dragging = false
			end
		end)
	)
	local at = scope:Computed(function(use)
		local kg = use(AdminState.weight)
		return if kg > 0 then AdminPanel.fractionOf(kg) else 0
	end)
	track = scope:New("Frame")({
		Name = "Track",
		Position = UDim2.fromOffset(9, 28),
		Size = UDim2.new(1, -18, 0, 10),
		BackgroundColor3 = BUTTON,
		Active = true,
		[OnEvent("InputBegan")] = function(input: InputObject)
			if pointer(input) then
				dragging = true
				setFrom(input.Position.X)
			end
		end,
		[Children] = {
			corner(scope, 5),
			scope:New("Frame")({
				Name = "Fill",
				BackgroundColor3 = SELECTED,
				Size = scope:Computed(function(use)
					return UDim2.fromScale(use(at), 1)
				end),
				[Children] = { corner(scope, 5) },
			}),
			scope:New("Frame")({
				Name = "Knob",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = scope:Computed(function(use)
					return UDim2.fromScale(use(at), 0.5)
				end),
				Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = WHITE,
				Visible = scope:Computed(function(use)
					return use(AdminState.weight) > 0
				end),
				[Children] = { corner(scope, 9) },
			}),
		},
	})
	return scope:New("Frame")({
		Name = "WeightSlider",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundTransparency = 1,
		[Children] = {
			label(scope, {
				Name = "Value",
				Size = UDim2.new(1, 0, 0, 20),
				Text = scope:Computed(function(use)
					local kg = use(AdminState.weight)
					return if kg > 0 then `Any weight: {Weight.format(kg)}` else "Any weight: slide along (now Random)"
				end),
				Color = MUTED,
				TextSize = 12,
			}),
			track,
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Tabs

local function eggsTab(scope, run: Run)
	return {
		section(scope, "Zone", "Zone", 1, { zonePicker(scope, 1, AdminState.eggZone) }),
		section(scope, "Where", "Drop eggs", 2, {
			choices(
				scope,
				"DropWhere",
				1,
				{
					{ text = "In front of me", value = "Here" },
					{ text = "At the zone's chute", value = "Chute" },
				},
				AdminState.dropWhere,
				function(value)
					AdminState.dropWhere:set(value)
				end
			),
		}),
		section(scope, "Weight", "Weight: eggs below are dropped and given at it", 3, {
			weightPicker(scope, 1),
			weightSlider(scope, 2),
		}),
		section(scope, "EggList", "Eggs: drop on the runway, or give to your inventory", 4, {
			scope:Computed(function(use, inner)
				local zone = Zones.List[use(AdminState.eggZone)]
				local rows = {}
				for index, entry in zone.eggs do
					local about = EggModels.describe(entry.egg)
					table.insert(
						rows,
						itemRow(inner, {
							name = entry.egg,
							order = index,
							title = if about then about.name else entry.egg,
							rarity = entry.rarity,
							buttons = {
								{
									text = "Drop",
									onClick = function()
										run("DropEgg", {
											egg = entry.egg,
											where = peek(AdminState.dropWhere),
											kg = peek(AdminState.weight),
										})
									end,
								},
								{
									text = "Give",
									onClick = function()
										run("GiveEgg", { egg = entry.egg, kg = peek(AdminState.weight) })
									end,
								},
							},
						})
					)
				end
				return rows
			end),
		}),
		section(scope, "WholeZone", "Whole zone", 5, {
			grid(scope, "Buttons", 1, 3, {
				button(scope, {
					Name = "DropRandom",
					LayoutOrder = 1,
					Text = "Drop a random egg",
					OnClick = function()
						run("DropRandomEgg", {
							zone = peek(AdminState.eggZone),
							where = peek(AdminState.dropWhere),
							kg = peek(AdminState.weight),
						})
					end,
				}),
				button(scope, {
					Name = "DropAll",
					LayoutOrder = 2,
					Text = "Drop every egg",
					OnClick = function()
						run("DropZoneEggs", {
							zone = peek(AdminState.eggZone),
							where = peek(AdminState.dropWhere),
							kg = peek(AdminState.weight),
						})
					end,
				}),
				button(scope, {
					Name = "ClearRunway",
					LayoutOrder = 3,
					Text = "Clear the runway",
					OnClick = function()
						run("ClearRunway")
					end,
				}),
			}),
		}),
	}
end

local function petsTab(scope, run: Run)
	local mutations = {}
	for _, mutation in AdminTools.MUTATIONS do
		table.insert(mutations, { text = mutation, value = mutation })
	end
	return {
		section(scope, "Zone", "Zone", 1, { zonePicker(scope, 1, AdminState.petZone, true) }),
		section(scope, "Mutation", "Mutation: the pets below are given and spawned in it", 2, {
			choices(scope, "Mutations", 1, mutations, AdminState.petMutation, function(value)
				AdminState.petMutation:set(value)
			end),
		}),
		section(scope, "Weight", "Weight: the pets below are given and spawned at it", 3, {
			weightPicker(scope, 1),
			weightSlider(scope, 2),
		}),
		section(scope, "PetList", "Pets: spawn next to you, or give to your inventory", 4, {
			scope:Computed(function(use, inner)
				local zoneId = use(AdminState.petZone)
				local golems = zoneId == 0
				local entries: { any } = if golems then table.clone(GolemEgg.pets) else Zones.List[zoneId].eggs
				if golems then
					-- The new looks drawn for pets, beside them to compare.
					for _, kind in PetModels.alternates() do
						local model = PetModels.get(kind)
						table.insert(entries, { pet = kind, rarity = if model then model.rarity else "Common" })
					end
				end
				local rows = {}
				for index, entry in entries do
					local about = PetModels.describe(entry.pet)
					local buttons = {}
					if not golems then
						table.insert(buttons, {
							text = "Give",
							onClick = function()
								run("GivePet", {
									pet = entry.pet,
									mutation = peek(AdminState.petMutation),
									kg = peek(AdminState.weight),
								})
							end,
						})
					end
					if about then
						table.insert(buttons, 1, {
							text = "Spawn",
							onClick = function()
								run("SpawnPet", {
									pet = entry.pet,
									mutation = peek(AdminState.petMutation),
									kg = peek(AdminState.weight),
								})
							end,
						})
					end
					table.insert(
						rows,
						itemRow(inner, {
							name = entry.pet,
							order = index,
							title = if about then about.name else `{entry.pet} (no model yet)`,
							rarity = entry.rarity,
							buttons = buttons,
						})
					)
				end
				return rows
			end),
		}),
		section(scope, "PetActions", "Pets in the world", 5, {
			grid(scope, "Buttons", 1, 2, {
				-- One of every pet in the zone picked, into the inventory (to fill an Index page; 2 Dec 2026).
				button(scope, {
					Name = "GiveZone",
					LayoutOrder = 0,
					Text = "Give all this zone's pets",
					OnClick = function()
						run("GiveZonePets", {
							zone = peek(AdminState.petZone),
							mutation = peek(AdminState.petMutation),
							kg = peek(AdminState.weight),
						})
					end,
				}),
				button(scope, {
					Name = "ShowZone",
					LayoutOrder = 1,
					Text = "Show this zone's pets",
					OnClick = function()
						run("ShowZonePets", {
							zone = peek(AdminState.petZone),
							mutation = peek(AdminState.petMutation),
							kg = peek(AdminState.weight),
						})
					end,
				}),
				button(scope, {
					Name = "ClearPets",
					LayoutOrder = 2,
					Text = "Remove spawned pets",
					OnClick = function()
						run("ClearPets")
					end,
				}),
			}),
		}),
	}
end

local function speedOptions(speeds: { number }): { { text: string, value: number } }
	local options = {}
	for _, speed in speeds do
		table.insert(options, { text = tostring(speed), value = speed })
	end
	return options
end

local function dollarButtons(scope, run: Run)
	local buttons = {}
	for index, amount in AdminTools.DOLLAR_AMOUNTS do
		table.insert(
			buttons,
			button(scope, {
				Name = "Add" .. tostring(amount),
				LayoutOrder = index,
				Text = `+${NumberFormat.abbreviate(amount)}`,
				OnClick = function()
					run("Dollars", { action = "Add", amount = amount })
				end,
			})
		)
	end
	table.insert(
		buttons,
		button(scope, {
			Name = "Reset",
			LayoutOrder = #buttons + 1,
			Text = "Reset to 0",
			OnClick = function()
				run("Dollars", { action = "Reset" })
			end,
		})
	)
	return buttons
end

local function meTab(scope, run: Run)
	local inventoryLines = scope:Computed(function(use, inner)
		local inventory = use(AdminState.inventory)
		if inventory == nil then
			return { label(inner, { Name = "Loading", LayoutOrder = 1, Text = "Loading...", Color = MUTED }) }
		end
		local lines = {
			label(inner, {
				Name = "Summary",
				LayoutOrder = 1,
				Text = `{inventory.eggCount} egg{if inventory.eggCount == 1 then "" else "s"}, {inventory.petCount} pet{if inventory.petCount
						== 1
					then ""
					else "s"}`,
			}),
		}
		local all = {}
		for _, line in inventory.eggs do
			table.insert(all, line)
		end
		for _, line in inventory.pets do
			table.insert(all, line)
		end
		for index, line in all do
			if index > MAX_INVENTORY_LINES then
				table.insert(
					lines,
					label(inner, {
						Name = "More",
						LayoutOrder = index + 1,
						Text = `... and {#all - MAX_INVENTORY_LINES} more kinds`,
						Color = MUTED,
					})
				)
				break
			end
			local info = Rarities.Info[line.rarity]
			table.insert(
				lines,
				label(inner, {
					Name = "Line" .. index,
					LayoutOrder = index + 1,
					Text = `{line.name}  x{line.count}`,
					Color = if info then rgb(info.color) else WHITE,
					Font = Enum.Font.Gotham,
				})
			)
		end
		return lines
	end)

	return {
		section(scope, "Flight", "Flight", 1, {
			button(scope, {
				Name = "FlyToggle",
				LayoutOrder = 1,
				Text = scope:Computed(function(use)
					return if use(AdminState.flying) then "Flying: tap to land" else "Fly"
				end),
				Color = scope:Computed(function(use)
					return if use(AdminState.flying) then FLYING_GREEN else BUTTON
				end),
				OnClick = function()
					run("SetFlying", { on = not peek(AdminState.flying) })
				end,
			}),
			label(scope, {
				Name = "Help",
				LayoutOrder = 2,
				Text = "Move to fly where the camera looks. Space or E to rise, Q or Ctrl to sink.",
				Color = MUTED,
				TextSize = 12,
				Font = Enum.Font.Gotham,
			}),
			choices(scope, "FlySpeed", 3, speedOptions(AdminTools.FLY_SPEEDS), AdminState.flySpeed, function(speed)
				run("SetFlySpeed", { speed = speed })
			end),
		}),
		section(scope, "Walking", "Walk speed", 2, {
			choices(scope, "WalkSpeed", 1, speedOptions(AdminTools.WALK_SPEEDS), AdminState.walkSpeed, function(speed)
				run("SetWalkSpeed", { speed = speed })
			end),
		}),
		section(scope, "Stamina", "Stamina", 3, {
			grid(scope, "Buttons", 1, 4, {
				button(scope, {
					Name = "Times5",
					LayoutOrder = 1,
					Text = "Max x5",
					OnClick = function()
						run("Stamina", { action = "Times5" })
					end,
				}),
				button(scope, {
					Name = "Max",
					LayoutOrder = 2,
					Text = `{NumberFormat.abbreviate(AdminTools.MAX_STAMINA)}`,
					OnClick = function()
						run("Stamina", { action = "Max" })
					end,
				}),
				button(scope, {
					Name = "Refill",
					LayoutOrder = 3,
					Text = "Refill",
					OnClick = function()
						run("Stamina", { action = "Refill" })
					end,
				}),
				button(scope, {
					Name = "Reset",
					LayoutOrder = 4,
					Text = "Reset",
					OnClick = function()
						run("Stamina", { action = "Reset" })
					end,
				}),
			}),
		}),
		section(scope, "Dollars", "Dollars", 4, {
			grid(scope, "Buttons", 1, 4, dollarButtons(scope, run)),
			grid(scope, "Offline", 2, 1, {
				button(scope, {
					Name = "WelcomeBack",
					LayoutOrder = 1,
					Text = "Welcome back: show an hour of offline earnings",
					OnClick = function()
						run("OfflineEarnings")
					end,
				}),
			}),
		}),
		section(scope, "Stick", "Training stick", 5, {
			grid(scope, "Buttons", 1, 4, {
				button(scope, {
					Name = "Down",
					LayoutOrder = 1,
					Text = "Level -",
					OnClick = function()
						run("Stick", { action = "Down" })
					end,
				}),
				button(scope, {
					Name = "Up",
					LayoutOrder = 2,
					Text = "Level +",
					OnClick = function()
						run("Stick", { action = "Up" })
					end,
				}),
				button(scope, {
					Name = "Max",
					LayoutOrder = 3,
					Text = "Max level",
					OnClick = function()
						run("Stick", { action = "Max" })
					end,
				}),
				button(scope, {
					Name = "ClearTrained",
					LayoutOrder = 4,
					Text = "Clear trained",
					OnClick = function()
						run("Stick", { action = "ClearTrained" })
					end,
				}),
			}),
		}),
		section(scope, "Inventory", "Your inventory", 6, {
			scope:New("Frame")({
				Name = "Lines",
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				[Children] = { column(scope, 2), inventoryLines },
			}),
			grid(scope, "Buttons", 2, 3, {
				button(scope, {
					Name = "Refresh",
					LayoutOrder = 1,
					Text = "Refresh",
					OnClick = function()
						run("GetInventory")
					end,
				}),
				button(scope, {
					Name = "ClearEggs",
					LayoutOrder = 2,
					Text = "Clear eggs",
					OnClick = function()
						run("ClearInventory", { what = "Eggs" })
					end,
				}),
				button(scope, {
					Name = "ClearPets",
					LayoutOrder = 3,
					Text = "Clear pets",
					OnClick = function()
						run("ClearInventory", { what = "Pets" })
					end,
				}),
				button(scope, {
					Name = "HatchNow",
					LayoutOrder = 4,
					Text = "Hatch eggs now",
					OnClick = function()
						run("HatchNow")
					end,
				}),
			}),
		}),
		-- The tutorial for new players (Config/Tutorial): play it again from the start, whatever you have, or end it.
		section(scope, "Tutorial", "Tutorial", 7, {
			grid(scope, "Buttons", 1, 2, {
				button(scope, {
					Name = "RestartTutorial",
					LayoutOrder = 1,
					Text = "Restart tutorial",
					OnClick = function()
						run("Tutorial", { action = "Restart" })
					end,
				}),
				button(scope, {
					Name = "FinishTutorial",
					LayoutOrder = 2,
					Text = "End tutorial",
					OnClick = function()
						run("Tutorial", { action = "Finish" })
					end,
				}),
			}),
		}),
		-- The daily rewards, playtime gifts and Lucky Wheel (Config/Rewards).
		section(scope, "Rewards", "Rewards", 8, {
			grid(scope, "Buttons", 2, 3, {
				button(scope, {
					Name = "NewDay",
					LayoutOrder = 1,
					Text = "New day",
					OnClick = function()
						run("Rewards", { action = "NewDay" })
					end,
				}),
				button(scope, {
					Name = "Playtime",
					LayoutOrder = 2,
					Text = `+{AdminTools.REWARD_PLAYTIME // 60} min play`,
					OnClick = function()
						run("Rewards", { action = "Playtime" })
					end,
				}),
				button(scope, {
					Name = "Spins",
					LayoutOrder = 3,
					Text = `+{AdminTools.REWARD_SPINS} spins`,
					OnClick = function()
						run("Rewards", { action = "Spins" })
					end,
				}),
				button(scope, {
					Name = "Boosts",
					LayoutOrder = 4,
					Text = "All boosts x2",
					OnClick = function()
						run("Rewards", { action = "Boosts" })
					end,
				}),
				button(scope, {
					Name = "ClearBoosts",
					LayoutOrder = 5,
					Text = "End boosts",
					OnClick = function()
						run("Rewards", { action = "ClearBoosts" })
					end,
				}),
				button(scope, {
					Name = "WheelEgg",
					LayoutOrder = 6,
					Text = "Drake egg",
					OnClick = function()
						run("Rewards", { action = "WheelEgg" })
					end,
				}),
				button(scope, {
					Name = "MagmaWheelEgg",
					LayoutOrder = 7,
					Text = "Magma drake egg",
					OnClick = function()
						run("Rewards", { action = "WheelEgg", magma = true })
					end,
				}),
			}),
		}),
	}
end

local function luckButtons(scope, run: Run)
	local buttons = {}
	for index, multiplier in AdminTools.LUCK_MULTIPLIERS do
		table.insert(
			buttons,
			button(scope, {
				Name = "Luck" .. multiplier,
				LayoutOrder = index,
				Text = `Luck x{multiplier}`,
				OnClick = function()
					run("StartLuck", { multiplier = multiplier })
				end,
			})
		)
	end
	table.insert(
		buttons,
		button(scope, {
			Name = "StopLuck",
			LayoutOrder = #buttons + 1,
			Text = "End luck",
			OnClick = function()
				run("StopLuck")
			end,
		})
	)
	return buttons
end

local function eventsTab(scope, run: Run)
	return {
		section(scope, "Runway", "Runway cycle", 1, {
			label(scope, {
				Name = "Status",
				LayoutOrder = 1,
				Text = scope:Computed(function(use)
					local clock = NumberFormat.clock(use(UiState.cycleSeconds))
					local phase = use(UiState.cyclePhase)
					if phase == "Closed" then
						return `Closed: opens again in {clock}`
					end
					return `Open: closes in {clock}`
				end),
			}),
			grid(scope, "Buttons", 2, 2, {
				button(scope, {
					Name = "CloseRunway",
					LayoutOrder = 1,
					Text = "Close the runway now",
					OnClick = function()
						run("CloseRunway")
					end,
				}),
				button(scope, {
					Name = "OpenRunway",
					LayoutOrder = 2,
					Text = "Open the runway now",
					OnClick = function()
						run("OpenRunway")
					end,
				}),
			}),
		}),
		section(scope, "Events", "Server events", 2, {
			label(scope, {
				Name = "Status",
				LayoutOrder = 1,
				Text = scope:Computed(function(use)
					local running = CycleClock.eventsOn(use(AdminState.event))
					local names = {}
					for _, event in CycleClock.EVENT_ORDER do
						if running[event] then
							table.insert(names, CycleClock.EVENT_NAMES[event])
						end
					end
					if #names == 0 then
						return "No event running."
					end
					return `Running: {table.concat(names, " and ")}, until the runway closes`
				end),
			}),
			-- Both events can be on at once, and each Start a Titanic Egg lands one more Titanic egg (decided 1 Dec 2026).
			grid(scope, "Buttons", 2, 2, {
				button(scope, {
					Name = "StartTitan",
					LayoutOrder = 1,
					Text = "Start a Titanic Egg",
					OnClick = function()
						run("StartEvent", { event = "Titan" })
					end,
				}),
				button(scope, {
					Name = "StartMagmaRain",
					LayoutOrder = 2,
					Text = "Start Magma Rain",
					OnClick = function()
						run("StartEvent", { event = "MagmaRain" })
					end,
				}),
				button(scope, {
					Name = "StopTitan",
					LayoutOrder = 3,
					Text = "Stop the Titanic Eggs",
					OnClick = function()
						run("StopEvent", { event = "Titan" })
					end,
				}),
				button(scope, {
					Name = "StopMagmaRain",
					LayoutOrder = 4,
					Text = "Stop Magma Rain",
					OnClick = function()
						run("StopEvent", { event = "MagmaRain" })
					end,
				}),
			}),
			label(scope, {
				Name = "Note",
				LayoutOrder = 3,
				Text = "Both can run at once; each Start a Titanic Egg lands another. On their own they take turns "
					.. "every 30 minutes.",
				Color = MUTED,
				TextSize = 12,
				Font = Enum.Font.Gotham,
			}),
		}),
		section(scope, "Luck", "Server luck (rarer eggs for everyone)", 3, {
			grid(scope, "Buttons", 1, 3, luckButtons(scope, run)),
		}),
	}
end

local function teleportTab(scope, run: Run)
	local places = {
		{ name = "Hub", text = "Hub" },
		{ name = "Showroom", text = "Model Showroom" },
		{ name = "Cliff", text = "Last zone's end" },
	}
	local placeButtons = {}
	for index, place in places do
		table.insert(
			placeButtons,
			button(scope, {
				Name = place.name,
				LayoutOrder = index,
				Text = place.text,
				OnClick = function()
					run("Teleport", { to = place.name })
				end,
			})
		)
	end
	local zoneButtons = {}
	for _, zone in Zones.List do
		table.insert(
			zoneButtons,
			button(scope, {
				Name = zone.key,
				LayoutOrder = zone.id,
				Text = zone.name,
				Color = rgb(zone.accent),
				Stroke = true,
				OnClick = function()
					run("Teleport", { to = "Zone", zone = zone.id })
				end,
			})
		)
	end

	return {
		section(scope, "Places", "Places", 1, { grid(scope, "Buttons", 1, 3, placeButtons) }),
		section(scope, "Zones", "Zones (the start of each)", 2, { grid(scope, "Buttons", 1, 3, zoneButtons) }),
		section(scope, "Players", "Players", 3, {
			scope:Computed(function(use, inner)
				local players = use(AdminState.players)
				if #players == 0 then
					return {
						label(
							inner,
							{ Name = "Nobody", LayoutOrder = 1, Text = "No one else is here.", Color = MUTED }
						),
					}
				end
				local rows = {}
				for index, other in players do
					table.insert(
						rows,
						inner:New("Frame")({
							Name = other.name,
							LayoutOrder = index,
							BackgroundTransparency = 1,
							Size = UDim2.new(1, 0, 0, 30),
							[Children] = {
								label(inner, {
									Name = "Name",
									Size = UDim2.new(1, -90, 1, 0),
									Text = other.name,
								}),
								button(inner, {
									Name = "GoTo",
									AnchorPoint = Vector2.new(1, 0),
									Position = UDim2.fromScale(1, 0),
									Size = UDim2.new(0, 84, 1, 0),
									Text = "Go to",
									OnClick = function()
										run("TeleportToPlayer", { userId = other.userId })
									end,
								}),
							},
						})
					)
				end
				return rows
			end),
		}),
	}
end

local TAB_BUILDERS = {
	Eggs = eggsTab,
	Pets = petsTab,
	Me = meTab,
	Events = eventsTab,
	Teleport = teleportTab,
}

----------------------------------------------------------------------------------------------------------------

function AdminPanel.mount(playerGui: Instance, run: Run)
	local scope = UiState.scope

	local uiScale = scope:Value(1)
	local function updateScale()
		local camera = Workspace.CurrentCamera
		if camera then
			uiScale:set(math.clamp(camera.ViewportSize.Y / REFERENCE_HEIGHT, 0.6, 1.4))
		end
	end
	updateScale()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	local function openTab(name: string)
		AdminState.tab:set(name)
		if name == "Me" then
			run("GetInventory")
		end
	end

	local tabButtons = {}
	for index, name in TABS do
		table.insert(
			tabButtons,
			button(scope, {
				Name = name,
				LayoutOrder = index,
				Size = UDim2.new(1 / #TABS, -5, 1, 0),
				Text = name,
				Color = scope:Computed(function(use)
					return if use(AdminState.tab) == name then ADMIN_RED else BUTTON
				end),
				OnClick = function()
					openTab(name)
				end,
			})
		)
	end

	return scope:New("ScreenGui")({
		Name = "AdminPanel",
		ResetOnSpawn = false,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = AdminState.isAdmin,
		Parent = playerGui,
		[Children] = {
			scope:New("Frame")({
				Name = "Root",
				BackgroundTransparency = 1,
				Size = scope:Computed(function(use)
					return UDim2.fromScale(1 / use(uiScale), 1 / use(uiScale))
				end),
				[Children] = {
					scope:New("UIScale")({ Scale = uiScale }),

					button(scope, {
						Name = "Toggle",
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -10, 0, TOGGLE_TOP),
						Size = UDim2.fromOffset(92, TOGGLE_HEIGHT),
						Color = ADMIN_RED,
						Text = "ADMIN",
						TextSize = 16,
						OnClick = function()
							local open = not peek(AdminState.open)
							AdminState.open:set(open)
							if open and peek(AdminState.tab) == "Me" then
								run("GetInventory")
							end
						end,
					}),

					scope:New("Frame")({
						Name = "Window",
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -10, 0, TOGGLE_TOP + TOGGLE_HEIGHT + 8),
						Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT),
						BackgroundColor3 = PANEL,
						BackgroundTransparency = 0.04,
						Visible = AdminState.open,
						[Children] = {
							corner(scope, 12),
							scope:New("UIStroke")({ Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.5 }),
							label(scope, {
								Name = "Heading",
								Position = UDim2.fromOffset(12, 8),
								Size = UDim2.new(1, -60, 0, 26),
								Text = "Admin panel",
								TextSize = 18,
								Font = Enum.Font.FredokaOne,
							}),
							button(scope, {
								Name = "Close",
								AnchorPoint = Vector2.new(1, 0),
								Position = UDim2.new(1, -8, 0, 8),
								Size = UDim2.fromOffset(28, 26),
								Text = "X",
								OnClick = function()
									AdminState.open:set(false)
								end,
							}),
							scope:New("Frame")({
								Name = "Tabs",
								Position = UDim2.fromOffset(10, 40),
								Size = UDim2.new(1, -20, 0, 30),
								BackgroundTransparency = 1,
								[Children] = {
									scope:New("UIListLayout")({
										FillDirection = Enum.FillDirection.Horizontal,
										Padding = UDim.new(0, 5),
										SortOrder = Enum.SortOrder.LayoutOrder,
									}),
									tabButtons,
								},
							}),
							scope:New("ScrollingFrame")({
								Name = "Body",
								Position = UDim2.fromOffset(10, 78),
								Size = UDim2.new(1, -20, 1, -78 - 44),
								BackgroundTransparency = 1,
								BorderSizePixel = 0,
								CanvasSize = UDim2.new(),
								AutomaticCanvasSize = Enum.AutomaticSize.Y,
								ScrollBarThickness = 6,
								ScrollingDirection = Enum.ScrollingDirection.Y,
								[Children] = {
									column(scope, 8),
									scope:New("UIPadding")({ PaddingRight = UDim.new(0, 10) }),
									scope:Computed(function(use, inner)
										return TAB_BUILDERS[use(AdminState.tab)](inner, run)
									end),
								},
							}),
							label(scope, {
								Name = "StatusLine",
								Position = UDim2.new(0, 12, 1, -40),
								Size = UDim2.new(1, -24, 0, 34),
								Text = AdminState.status,
								Color = scope:Computed(function(use)
									return if use(AdminState.statusGood) then GOOD else BAD
								end),
								TextSize = 12,
							}),
						},
					}),
				},
			}),
		},
	})
end

return AdminPanel
