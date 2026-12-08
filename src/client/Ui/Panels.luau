-- The tabs on the right of the screen, built with Fusion, the panels they open, and the Ride button under them. Each
-- is a square wooden tile with a big cartoon picture on it (Ui/IconButton, Ui/HudIcons):
--     Bag      a backpack: the Inventory, a menu in the middle of the screen with tabs for the eggs not yet put down
--              (also in the Roblox inventory, the hotbar: EggToolController), the pets and the items held
--              (Ui/InventoryPanel; decided 5 Dec 2026)
--     Eggs     an egg in a nest: the eggs growing in the pen, and Open on the ready ones (Ui/GrowingPanel); its badge
--              counts the eggs ready to open
--     Pets     a paw print: every pet: put it in the pen or take it out; tap one to ride it; Equip Best fills the pen with
--              the best ones (Ui/PetsPanel)
--     Ride     a saddle: gets back on the chosen pet
-- Like the rest of the HUD, this only reads UiState; the buttons call UiState.actions.

local Load = require(script.Parent.Parent.Load)
local EggModels = Load.shared("EggModels")
local NumberFormat = Load.shared("NumberFormat")
local PetModels = Load.shared("PetModels")
local Rarities = Load.shared("Config", "Rarities")

local GrowingPanel = require(script.Parent.GrowingPanel)
local HudIcons = require(script.Parent.HudIcons)
local IconButton = require(script.Parent.IconButton)
local InventoryPanel = require(script.Parent.InventoryPanel)
local PetsPanel = require(script.Parent.PetsPanel)
local Theme = require(script.Parent.Theme)
local TutorialUi = require(script.Parent.TutorialUi)
local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local WHITE = Theme.WHITE

local Panels = {}

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

function Panels.rarityColor(rarity: string): Color3
	local info = Rarities.Info[rarity]
	-- Secret's colour is nearly black; lighten it so it reads on a dark panel.
	if rarity == "Secret" then
		return Color3.fromRGB(190, 170, 255)
	end
	return if info then rgb(info.color) else WHITE
end

function Panels.eggName(kind: string): string
	local about = EggModels.describe(kind)
	return if about then about.name else "Egg"
end

function Panels.petName(kind: string): string
	local design = PetModels.get(kind)
	return if design then design.name else kind
end

-- "Gold Bear", or just "Bear" for a Normal one.
function Panels.fullPetName(kind: string, variant: string?): string
	local name = Panels.petName(kind)
	if variant and variant ~= "Normal" then
		return `{variant} {name}`
	end
	return name
end

function Panels.money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

----------------------------------------------------------------------------------------------------------------
-- The tabs

-- A tab down the right edge that opens a panel (or closes it, if it is open): a square wooden tile with a big cartoon
-- picture on it (Ui/IconButton, after the owner's reference of 30 Nov 2026), with a red count on its corner when the
-- count is above 0.
local function tabButton(scope, props)
	return IconButton.tile(scope, {
		Name = props.Name .. "Tab",
		LayoutOrder = props.LayoutOrder,
		Picture = props.Picture,
		Badge = props.Badge,
		Phase = props.LayoutOrder * 1.9 + 0.6,
		Activated = function()
			local current = Fusion.peek(UiState.panel)
			UiState.actions.openPanel(if current == props.Panel then "None" else props.Panel)
		end,
	})
end

-- Everything on the right edge: the tab buttons and the panels they open.
function Panels.build(scope)
	-- Eggs ready to open, for the Eggs tab's badge.
	local readyEggs = scope:Computed(function(use)
		return GrowingPanel.readyCount(use(UiState.hatching), use(UiState.clock))
	end)
	local riding = scope:Computed(function(use)
		return use(UiState.riddenPet) ~= ""
	end)
	return {
		scope:New("Frame")({
			Name = "SideTabs",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(IconButton.TILE, IconButton.TILE * 4 + IconButton.GAP * 3),
			BackgroundTransparency = 1,
			-- Tucked away during the tutorial (Ui/TutorialUi).
			Visible = TutorialUi.hudShown(scope),
			[Children] = {
				TutorialUi.hudPop(scope),
				scope:New("UIListLayout")({
					Padding = UDim.new(0, IconButton.GAP),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				-- The Inventory: eggs not yet put down, pets and items (decided 5 Dec 2026).
				IconButton.tile(scope, {
					Name = "BagTab",
					LayoutOrder = 0,
					Picture = HudIcons.backpack(scope),
					Phase = 0.6,
					Activated = function()
						UiState.togglePanel(InventoryPanel.KEY)
					end,
				}),
				-- The eggs in the pen (decided 29 Nov 2026: one tab for them).
				tabButton(scope, {
					Name = "Eggs",
					Panel = "Growing",
					LayoutOrder = 1,
					Picture = HudIcons.nest(scope),
					Badge = readyEggs,
				}),
				tabButton(scope, {
					Name = "Pets",
					Panel = "Pets",
					LayoutOrder = 2,
					Picture = HudIcons.paw(scope),
					Badge = UiState.newPets,
				}),
				-- Get on the chosen pet (only once one has been chosen). Getting off is done with the jump button
				-- (decided 23 Nov 2026), and while riding this says so. The only tile with its name on it, across its
				-- bottom edge.
				IconButton.tile(scope, {
					Name = "RideTab",
					LayoutOrder = 3,
					Picture = HudIcons.saddle(scope),
					Text = scope:Computed(function(use)
						return if use(riding) then "JUMP TO\nGET OFF" else "RIDE"
					end),
					TextSize = scope:Computed(function(use)
						return if use(riding) then 15 else 26
					end),
					Phase = 6.3,
					Visible = scope:Computed(function(use)
						return use(UiState.mountChoice) ~= ""
					end),
					Activated = function()
						if Fusion.peek(UiState.riddenPet) == "" then
							UiState.actions.ridePet(Fusion.peek(UiState.mountChoice))
						end
					end,
				}),
			},
		}),
		PetsPanel.build(scope),
		GrowingPanel.build(scope),
		InventoryPanel.build(scope),
	}
end

return Panels
