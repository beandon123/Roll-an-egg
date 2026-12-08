-- The players' plots at the hub: each player gets one when they join and gives it back when they leave.
--
-- A plot (Workspace.Map.Plots.PlotN, built by Map/PlotModels, laid out by Shared/Plots) is one open pen: its size
-- follows the owner's pen level, eggs they put down grow where they lie (and have an Open prompt for when they are
-- ready), and their pets roam it. Attributes:
--     Plot  Owner (UserId, 0 when free), OwnerName, PenLevel, Pets (the pets roaming the pen, as "Kind:Variant:Kg",
--           comma-separated; the clients draw and walk them, each at its weight's size: PenController), and
--           PenUpgradedAt (the server time the pen last grew while its owner played: every device near it puts on a
--           show, UpgradeController)
--     Egg   Uid, EggKind, EggName, Rarity, Kg, PlacedAt, Bonus, and HatchedAt once it hatches, with HatchedPet
--           ("Kind:Variant:Kg") and HatchedRarity (it is removed a moment later, once clients have copied it to hatch);
--           SpeedRate, SpeedFrom, SpeedTo while its owner's Hatch boost runs
--           (Shared/HatchMath's Speed; nil without one)
-- The green button at the front of each pen buys its owner a bigger pen (InventoryService does the buying). The
-- training stick in front of each pen (Map/TrainingStand) is the owner's to roll on (TrainingService runs it).
--
-- Players appear at their own plot when they respawn, unless something else wants them elsewhere (SpawnElsewhere: the
-- tutorial puts new players on the START ZONE).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local EggModels = require(Shared.EggModels)
local PetWorth = require(Shared.PetWorth)
local Plots = require(Shared.Plots)
local Runway = require(Shared.Runway)
local Weight = require(Shared.Weight)

local DataService = require(script.Parent.DataService)
local Hatchery = require(script.Parent.Parent.Logic.Hatchery)
local PlotModels = require(script.Parent.Parent.Map.PlotModels)
local TrainingStand = require(script.Parent.Parent.Map.TrainingStand)

local PlotService = {}

-- How long a hatched egg stays (bursting open on clients) before it is removed.
local HATCH_LINGER = 1

local plotFolder: Folder
local plotModels: { [number]: Model } = {}
local owners: { [number]: Player } = {}
local plotOf: { [Player]: number } = {}
-- Players whose plot has been put up as they arrived: from then on, a pen that grows is an upgrade.
local settled: { [Player]: boolean } = {}
local upgradeHandler: ((Player) -> ())? = nil
local trainHandler: ((Player, number) -> ())? = nil
local openHandler: ((Player, string) -> ())? = nil

-- The owner's Hatch boost on an egg (a reward; Shared/HatchMath), for every device's countdown over it.
local function setSpeed(model: Instance, entry: Hatchery.Incubating)
	local speed = entry.speed
	model:SetAttribute("SpeedRate", if speed then speed.rate else nil)
	model:SetAttribute("SpeedFrom", if speed then speed.from else nil)
	model:SetAttribute("SpeedTo", if speed then speed.to else nil)
end

-- Puts the plot's eggs in step with the owner's hatching eggs: new ones are built, gone ones removed (unless they
-- have just hatched, and are bursting open).
local function syncEggs(plot: Model, index: number, hatching: { Hatchery.Incubating })
	local folder = plot:FindFirstChild("Eggs") :: Folder
	local wanted = {}
	for _, entry in hatching do
		wanted[entry.uid] = entry
	end
	for _, model in folder:GetChildren() do
		local uid = model:GetAttribute("Uid")
		local entry = wanted[uid]
		if entry then
			model:SetAttribute("Bonus", entry.bonus)
			setSpeed(model, entry)
			wanted[uid] = nil
		elseif model:GetAttribute("HatchedAt") == nil then
			model:Destroy()
		end
	end
	for _, entry in wanted do
		local model = PlotModels.buildEgg(folder, index, entry)
		setSpeed(model, entry)
		local about = EggModels.describe(entry.kind)
		model:SetAttribute("EggName", if about then about.name else "Egg")
		local open = (model :: any).Bed.Open :: ProximityPrompt
		open.ObjectText = if about then about.name else "Egg"
		local uid = entry.uid
		open.Triggered:Connect(function(player: Player)
			-- Only the plot's owner can open its eggs.
			if owners[index] == player and openHandler then
				openHandler(player, uid)
			end
		end)
	end
end

-- Brings a player's plot up to date with their data: pen size, eggs, the pets in the pen, the button's price.
function PlotService.Refresh(player: Player)
	local index = plotOf[player]
	local data = DataService.GetData(player)
	if index == nil or data == nil then
		return
	end
	local plot = plotModels[index]
	local shown = plot:GetAttribute("PenLevel")
	if shown ~= data.PenLevel then
		PlotModels.sizePen(plot, index, data.PenLevel)
		-- A pen that grows while its owner plays (not the one put up as they arrive) puts on a show.
		if settled[player] and typeof(shown) == "number" and data.PenLevel > shown then
			plot:SetAttribute("PenUpgradedAt", Workspace:GetServerTimeNow())
		end
	end
	PlotModels.setButton(plot, data.PenLevel, PetWorth.penUpgradeCost(data.PenLevel))
	syncEggs(plot, index, data.Hatching)
	local pets = {}
	for _, pet in Hatchery.penPets(data) do
		table.insert(pets, `{pet.kind}:{pet.variant}:{Weight.clean(pet.kg)}`)
	end
	plot:SetAttribute("Pets", table.concat(pets, ","))
end

-- Marks an egg as hatched, with the pet that came out of it, so every device near it plays the hatch where it lies
-- (the client's HatchAnimationController, which copies the egg first), and removes it a moment later.
function PlotService.Hatched(player: Player, uid: string, time: number, pet: { [string]: any }?)
	local index = plotOf[player]
	if index == nil then
		return
	end
	local folder = plotModels[index]:FindFirstChild("Eggs")
	local model = folder and folder:FindFirstChild("Egg_" .. uid)
	if model then
		if pet then
			model:SetAttribute("HatchedPet", `{pet.kind}:{pet.variant or "Normal"}:{Weight.clean(pet.kg)}`)
			model:SetAttribute("HatchedRarity", pet.rarity)
		end
		model:SetAttribute("HatchedAt", time)
		task.delay(HATCH_LINGER, function()
			model:Destroy()
		end)
	end
end

-- The plot a player owns (its index), or nil.
function PlotService.GetPlot(player: Player): number?
	return plotOf[player]
end

-- Where a spot on the ground (world x and z) is in the player's own pen, as (inward, along), or nil if it is not in
-- their pen.
function PlotService.SpotAt(player: Player, x: number, z: number): (number?, number?)
	local index = plotOf[player]
	local data = DataService.GetData(player)
	if index == nil or data == nil then
		return nil, nil
	end
	local inward, along = Plots.toLocal(index, x, z)
	if not Plots.inPen(data.PenLevel, inward, along, 0) then
		return nil, nil
	end
	return inward, along
end

-- Who presses the green button is handed to `handler` (InventoryService buys the upgrade).
function PlotService.OnUpgradePressed(handler: (Player) -> ())
	upgradeHandler = handler
end

-- Who uses the "Start rolling" prompt on their own training stick is handed to `handler`, with their plot's index
-- (TrainingService puts them on it).
function PlotService.OnTrainPressed(handler: (Player, number) -> ())
	trainHandler = handler
end

-- Who uses the Open prompt on a ready egg in their own pen is handed to `handler`, with the egg's uid
-- (InventoryService opens it).
function PlotService.OnOpenPressed(handler: (Player, string) -> ())
	openHandler = handler
end

-- A plot's model (Workspace.Map.Plots.PlotN).
function PlotService.GetModel(index: number): Model?
	return plotModels[index]
end

-- The training stick stand on a player's plot, and the plot's index, or nil if they have no plot.
function PlotService.GetStand(player: Player): (Model?, number?)
	local index = plotOf[player]
	local plot = index and plotModels[index]
	local stand = plot and plot:FindFirstChild(TrainingStand.NAME)
	return stand :: Model?, index
end

-- Where a player should appear instead of at their plot, if anywhere (SpawnElsewhere).
local spawnElsewhere: ((Player) -> CFrame?)? = nil

-- Lets something else say where a player appears when they spawn, instead of at their plot: `pick` returns where (and
-- facing which way), or nil for their plot as usual. The tutorial puts new players on the START ZONE with it.
function PlotService.SpawnElsewhere(pick: (Player) -> CFrame?)
	spawnElsewhere = pick
end

local function spawnAtPlot(player: Player, character: Model)
	local index = plotOf[player]
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local elsewhere = if spawnElsewhere then spawnElsewhere(player) else nil
	if elsewhere then
		root.CFrame = elsewhere
		return
	end
	if index == nil then
		return
	end
	local x, z = Plots.spawnPoint(index)
	local position = Vector3.new(x, Runway.HUB_Y + 3, z)
	-- Facing up the plaza, towards the runway.
	root.CFrame = CFrame.lookAt(position, position + Vector3.new(0, 0, 1))
end

local function assign(player: Player)
	if plotOf[player] then
		return
	end
	for index = 1, Plots.COUNT do
		if owners[index] == nil then
			owners[index] = player
			plotOf[player] = index
			local model = plotModels[index]
			local name = if player.DisplayName ~= "" then player.DisplayName else player.Name
			model:SetAttribute("Owner", player.UserId)
			model:SetAttribute("OwnerName", name)
			PlotService.Refresh(player)
			settled[player] = true
			break
		end
	end

	player.CharacterAdded:Connect(function(character)
		-- Once Roblox has finished placing the new character at the spawn.
		task.defer(spawnAtPlot, player, character)
	end)
	-- A character that has only just appeared at the hub's spawn goes to the plot too.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		local spawnPoint = Vector3.new(0, Runway.HUB_Y, -Runway.HUB_LENGTH / 2)
		if (root.Position - spawnPoint).Magnitude < 30 then
			spawnAtPlot(player, character)
		end
	end
end

local function release(player: Player)
	local index = plotOf[player]
	if index == nil then
		return
	end
	plotOf[player] = nil
	settled[player] = nil
	owners[index] = nil
	local model = plotModels[index]
	model:SetAttribute("Owner", 0)
	model:SetAttribute("OwnerName", "")
	model:SetAttribute("Pets", "")
	model:SetAttribute("PenUpgradedAt", nil)
	PlotModels.sizePen(model, index, 1)
	PlotModels.setButton(model, 1, PetWorth.penUpgradeCost(1))
	for _, egg in (model:FindFirstChild("Eggs") :: Folder):GetChildren() do
		egg:Destroy()
	end
	TrainingStand.reset(model:FindFirstChild(TrainingStand.NAME) :: Model, index)
end

function PlotService.Init()
	local map = Workspace:FindFirstChild("Map")
	assert(map, "PlotService needs MapService to have built the map first")
	plotFolder = Instance.new("Folder")
	plotFolder.Name = "Plots"
	plotFolder.Parent = map
	for index = 1, Plots.COUNT do
		local plot = PlotModels.buildPlot(plotFolder, index)
		plotModels[index] = plot
		local prompt = (plot :: any).UpgradeButton.Pad.Upgrade :: ProximityPrompt
		prompt.Triggered:Connect(function(player: Player)
			-- Only the plot's owner can buy its upgrade.
			if owners[index] == player and upgradeHandler then
				upgradeHandler(player)
			end
		end)
		local train = (plot :: any)[TrainingStand.NAME].Seat.Train :: ProximityPrompt
		train.Triggered:Connect(function(player: Player)
			-- Only the plot's owner can roll on its stick.
			if owners[index] == player and trainHandler then
				trainHandler(player, index)
			end
		end)
	end

	DataService.OnLoaded(function(player)
		assign(player)
	end)
	Players.PlayerRemoving:Connect(release)
end

return PlotService
