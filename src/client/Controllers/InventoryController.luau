-- The local player's eggs, pen, pets and dollars: keeps UiState up to date with what the server sends, does what
-- the Growing Eggs and Pets panels' buttons ask (Ui/GrowingPanel, Ui/PetsPanel), shows the server's messages and
-- announces hatches. (Eggs not yet put down are only in the Roblox inventory, and are put down from there: see
-- EggToolController.)
--
-- The server decides everything (see InventoryService and MountService): this only asks, and shows.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local Shop = Load.shared("Config", "Shop")
local Weight = Load.shared("Weight")

local Panels = require(script.Parent.Parent.Ui.Panels)
local UiState = require(script.Parent.Parent.Ui.UiState)
local HatchAnimationController = require(script.Parent.HatchAnimationController)

local peek = UiState.Fusion.peek

local InventoryController = {}

-- How often countdowns refresh, per second.
local CLOCK_RATE = 4

local lastClockAt = -math.huge

local function rgb(color: { number }?): Color3?
	return if color then Color3.fromRGB(color[1], color[2], color[3]) else nil
end

local function openPanel(panel: string)
	UiState.panel:set(panel)
	if panel ~= "None" then
		-- One panel at a time: close the Shop or Settings.
		UiState.openPanel:set(nil)
	end
	if panel == "Pets" then
		UiState.newPets:set(0)
	end
end

-- Takes in the inventory the server sent.
function InventoryController.Apply(state)
	if typeof(state) ~= "table" then
		return
	end
	UiState.eggs:set(state.eggs or {})
	UiState.hatching:set(state.hatching or {})
	UiState.pets:set(state.pets or {})
	UiState.penLevel:set(state.penLevel or 1)
	UiState.eggCapacity:set(state.eggCapacity or 2)
	UiState.petCapacity:set(state.petCapacity or 10)
	UiState.mountChoice:set(state.mount or "")
	UiState.eggCount:set(#(state.eggs or {}))
	if state.dollars then
		UiState.dollars:set(state.dollars)
		UiState.income:set(state.income or 0)
	end
end

local function onHatched(pet)
	if typeof(pet) ~= "table" then
		return
	end
	local variant = if pet.variant and pet.variant ~= "Normal" then `{pet.variant} ` else ""
	local weight = if typeof(pet.kg) == "number" then `, {Weight.format(pet.kg)}` else ""
	local function toast()
		UiState.showToast(
			`Your {Panels.fullPetName(pet.kind, pet.variant)} hatched! ({variant}{pet.rarity}{weight})`,
			Panels.rarityColor(pet.rarity),
			4
		)
	end
	-- While the egg hatches in the pen, the message waits for the pet to spring out (HatchAnimationController).
	if HatchAnimationController.revealIn(toast) <= 0 then
		toast()
	end
	if peek(UiState.panel) ~= "Pets" then
		UiState.newPets:set(peek(UiState.newPets) + 1)
	end
end

-- Keeps the shared clock for countdowns a few times a second.
local function update()
	if os.clock() - lastClockAt >= 1 / CLOCK_RATE then
		lastClockAt = os.clock()
		UiState.clock:set(Workspace:GetServerTimeNow())
	end
end

function InventoryController.Init()
	UiState.actions.openPanel = openPanel
	UiState.actions.setInPen = function(uid: string, inPen: boolean)
		Net.SetInPen:FireServer(uid, inPen)
	end
	UiState.actions.equipBest = function()
		Net.EquipBest:FireServer()
	end
	UiState.actions.sellPet = function(uid: string)
		Net.SellPet:FireServer(uid)
	end
	UiState.actions.ridePet = function(uid: string)
		Net.RidePet:FireServer(uid)
	end
	UiState.actions.openEgg = function(uid: string)
		Net.OpenEgg:FireServer(uid)
	end
	-- Skip Growth: the server works out the price and shows Roblox's purchase prompt (ShopService).
	UiState.actions.growAll = function()
		Net.RequestPurchase:FireServer(Shop.GROW_ALL_ID)
	end
	UiState.actions.skipEgg = function(uid: string)
		Net.RequestPurchase:FireServer(Shop.SKIP_PREFIX .. uid)
	end
	Net.InventoryChanged.OnClientEvent:Connect(InventoryController.Apply)
	Net.PetHatched.OnClientEvent:Connect(onHatched)
	Net.DollarsChanged.OnClientEvent:Connect(function(dollars: number, income: number)
		UiState.dollars:set(dollars)
		UiState.income:set(income)
	end)
	Net.Notice.OnClientEvent:Connect(function(text: string, color: { number }?)
		UiState.showToast(text, rgb(color), 3)
	end)
	Net.MountChanged.OnClientEvent:Connect(function(uid: string)
		UiState.riddenPet:set(uid or "")
	end)
	RunService.RenderStepped:Connect(update)
end

return InventoryController
