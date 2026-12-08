-- The admin panel's server side: every command the panel can send, each checked here.
--
-- Who is an admin: everyone while testing in Studio; in a live game, the experience's owner and anyone listed in
-- Config/Admins. Admins get the Player attribute IsAdmin, which shows them the panel (Client/Ui/AdminPanel). Every
-- command checks again here, so a client that fakes the panel gets nothing.
--
-- Commands arrive through Net.AdminCommand as (command, args) and answer (ok, message, data?). `args` is a table
-- of plain values; each command checks the ones it reads.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local AdminTools = require(Shared.Config.AdminTools)
local EggModels = require(Shared.EggModels)
local EggSpec = require(Shared.EggSpec)
local GolemEgg = require(Shared.Config.GolemEgg)
local Net = require(Shared.Net)
local PetModels = require(Shared.PetModels)
local PetRig = require(Shared.PetRig)
local NumberFormat = require(Shared.NumberFormat)
local PetTraits = require(Shared.Config.PetTraits)
local Rarities = require(Shared.Config.Rarities)
local Rewards = require(Shared.Config.Rewards)
local Runway = require(Shared.Runway)
local Shop = require(Shared.Config.Shop)
local Sticks = require(Shared.Config.Sticks)
local Weight = require(Shared.Weight)
local Zones = require(Shared.Config.Zones)

local Admins = require(script.Parent.Parent.Config.Admins)
local DataService = require(script.Parent.DataService)
local EventService = require(script.Parent.EventService)
local InventoryService = require(script.Parent.InventoryService)
local OfflineService = require(script.Parent.OfflineService)
local RewardService = require(script.Parent.RewardService)
local RunwayService = require(script.Parent.RunwayService)
local ShopService = require(script.Parent.ShopService)
local ShowroomService = require(script.Parent.ShowroomService)
local TeleportService = require(script.Parent.TeleportService)
local TrainingService = require(script.Parent.TrainingService)
local TutorialService = require(script.Parent.TutorialService)
local WalkSpeedService = require(script.Parent.WalkSpeedService)

-- Most commands one player may send in RATE_WINDOW seconds.
local RATE_LIMIT = 20
local RATE_WINDOW = 1
-- An egg dropped "here" lands this many studs ahead of the player, then rolls on down the runway.
local DROP_AHEAD = 10
-- Seconds between eggs when dropping all of a zone's eggs, so they spread out down the runway.
local EACH_EGG_GAP = 0.8
-- How high a character's HumanoidRootPart is above its feet.
local ROOT_HEIGHT = 3
-- Where "Show this zone's pets" stands them: two rows of four in front of the player, in studs.
local PET_COLUMNS = { -18, -6, 6, 18 }
local PET_ROWS = { 18, 32 }
-- The Golem Egg's golems are far bigger: three rows of four, wide apart.
local GOLEM_COLUMNS = { -54, -18, 18, 54 }
local GOLEM_ROWS = { 30, 62, 94 }

local AdminService = {}

type Args = { [string]: any }

local admins: { [Player]: boolean } = {}
local recentCommands: { [Player]: { number } } = {}
local petFolder: Folder

----------------------------------------------------------------------------------------------------------------
-- Who is an admin

local function checkAdmin(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if table.find(Admins.UserIds, player.UserId) then
		return true
	end
	-- Who owns the experience. Reading these can fail outside a published game, which just means "not the owner".
	local ok, creatorType, creatorId = pcall(function()
		return game.CreatorType, game.CreatorId
	end)
	if not ok then
		return false
	end
	if creatorType == Enum.CreatorType.User then
		return player.UserId == creatorId
	elseif creatorType == Enum.CreatorType.Group then
		local gotRank, rank = pcall(function()
			return player:GetRankInGroup(creatorId)
		end)
		return gotRank and rank >= Admins.GROUP_RANK
	end
	return false
end

-- Whether a player is an admin (once the check made when they joined has finished).
function AdminService.IsAdmin(player: Player): boolean
	return admins[player] == true
end

----------------------------------------------------------------------------------------------------------------
-- Helpers

local function getRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- The way the player faces, level, and the point under their feet.
local function standing(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local level = Vector3.new(look.X, 0, look.Z)
	level = if level.Magnitude > 1e-3 then level.Unit else Vector3.new(0, 0, 1)
	return level, root.Position - Vector3.new(0, ROOT_HEIGHT, 0)
end

local function isString(value: any): boolean
	return typeof(value) == "string" and #value <= 100
end

-- The mutation a pet command asks for: Normal if it names none, or nil if it names one that does not exist.
local function mutationOf(args: { [string]: any }): string?
	local mutation = args.mutation
	if mutation == nil then
		return "Normal"
	end
	if isString(mutation) and table.find(AdminTools.MUTATIONS, mutation) and PetTraits.isVariant(mutation) then
		return mutation
	end
	return nil
end

-- "Rainbow Bear", or just "Bear" for a Normal one.
local function mutated(mutation: string, name: string): string
	return if mutation == "Normal" then name else `{mutation} {name}`
end

-- The weight (kg) an egg or pet command asks for (Shared/Weight), or nil for a rolled one (none, 0, or nonsense).
local function weightOf(args: { [string]: any }): number?
	local kg = args.kg
	if typeof(kg) ~= "number" or kg ~= kg or kg <= 0 then
		return nil
	end
	return Weight.clean(kg)
end

-- " (1M kg)" for a command given a weight, or "" for a rolled one.
local function weightNote(kg: number?): string
	return if kg then ` ({Weight.format(kg)})` else ""
end

local function isWhole(value: any, low: number, high: number): boolean
	return typeof(value) == "number" and value == math.floor(value) and value >= low and value <= high
end

local function eggName(kind: string): string
	local about = EggModels.describe(kind)
	return if about then about.name else kind
end

local function petName(kind: string): string
	local about = PetModels.describe(kind)
	return if about then about.name else kind
end

-- Where a pet hatches from: its zone, rarity and egg, or nil if no egg in any zone hatches it.
local function petPlace(kind: string): (number?, string?, string?)
	for zoneId, zone in Zones.List do
		for _, entry in zone.eggs do
			if entry.pet == kind then
				return zoneId, entry.rarity, entry.egg
			end
		end
	end
	return nil, nil, nil
end

-- Where to drop an egg "here": ahead of the player on the runway, or nil if they are not on it.
local function placementAhead(player: Player): { z: number, lateral: number }?
	local root = getRoot(player)
	if root == nil then
		return nil
	end
	local position = root.Position
	local z = position.Z + DROP_AHEAD
	if Runway.zoneAt(position.Z) == nil or Runway.zoneAt(z) == nil then
		return nil
	end
	return { z = z, lateral = Runway.lateralOf(position.X, z) }
end

-- Drops eggs at the chute or "here". Returns the placement used, and a note to add if "here" was not possible.
local function dropPlacement(player: Player, where: any): ({ z: number, lateral: number }?, string)
	if where ~= "Here" then
		return nil, ""
	end
	local placement = placementAhead(player)
	if placement == nil then
		return nil, " You're not on the runway, so it dropped at its zone's chute."
	end
	return placement, ""
end

----------------------------------------------------------------------------------------------------------------
-- Inventory

-- Each of a player's eggs or pets, counted by kind, in runway order: { kind, name, zone, rarity, count }.
local function summarize(list: { any }, isPet: boolean): { any }
	local byKind = {}
	local order = {}
	for _, item in list do
		local kind = if typeof(item.kind) == "string" then item.kind else nil
		if kind == nil and not isPet then
			-- Eggs claimed before eggs had kinds count as the zone's first egg of their rarity.
			kind = EggSpec.pickEgg(item.zone, item.rarity, 0)
		end
		local key = kind or `{item.zone}:{item.rarity}`
		local entry = byKind[key]
		if entry == nil then
			entry = {
				kind = key,
				name = if kind == nil then `{item.rarity} egg` elseif isPet then petName(kind) else eggName(kind),
				zone = item.zone or 0,
				rarity = item.rarity or "Common",
				count = 0,
			}
			byKind[key] = entry
			table.insert(order, entry)
		end
		entry.count += 1
	end
	table.sort(order, function(a, b)
		if a.zone ~= b.zone then
			return a.zone < b.zone
		end
		local aOrder = Rarities.Info[a.rarity] and Rarities.Info[a.rarity].order or 0
		local bOrder = Rarities.Info[b.rarity] and Rarities.Info[b.rarity].order or 0
		if aOrder ~= bOrder then
			return aOrder < bOrder
		end
		return a.name < b.name
	end)
	return order
end

local function inventoryOf(data): any
	return {
		eggs = summarize(data.Eggs, false),
		pets = summarize(data.Pets, true),
		eggCount = #data.Eggs,
		petCount = #data.Pets,
	}
end

----------------------------------------------------------------------------------------------------------------
-- Pets in the world

local function trimSpawnedPets()
	local pets = {}
	for _, child in petFolder:GetChildren() do
		if child:IsA("Model") then
			table.insert(pets, child)
		end
	end
	for index = 1, #pets - AdminTools.MAX_SPAWNED_PETS do
		pets[index]:Destroy()
	end
end

-- Stands a pet at `spot` (on the ground there), facing `towards`.
local function standPet(pet: Model, spot: Vector3, towards: Vector3)
	local position = spot + Vector3.new(0, pet:GetAttribute("GroundOffset") or 0, 0)
	local target = Vector3.new(towards.X, position.Y, towards.Z)
	if (target - position).Magnitude < 1e-3 then
		target = position + Vector3.new(0, 0, -1)
	end
	-- Pets face their -Z, which is the way CFrame.lookAt points.
	pet:PivotTo(CFrame.lookAt(position, target))
end

----------------------------------------------------------------------------------------------------------------
-- Commands

local commands: { [string]: (Player, Args) -> (boolean, string, any?) } = {}

-- Eggs on the runway

commands.DropEgg = function(player, args)
	local kind = args.egg
	local zoneId = if isString(kind) then EggSpec.placeOf(kind) else nil
	if zoneId == nil then
		return false, "That egg is not in any zone."
	end
	local placement, note = dropPlacement(player, args.where)
	local kg = weightOf(args)
	if not RunwayService.DropEgg(zoneId, nil, kind, placement, kg) then
		return false, `Could not drop a {eggName(kind)}.`
	end
	return true, `Dropped a {eggName(kind)}{weightNote(kg)}.{note}`
end

commands.DropRandomEgg = function(player, args)
	if not isWhole(args.zone, 1, #Zones.List) then
		return false, "Pick a zone."
	end
	local placement, note = dropPlacement(player, args.where)
	RunwayService.DropEgg(args.zone, nil, nil, placement, weightOf(args))
	return true, `Dropped a random {Zones.List[args.zone].name} egg.{note}`
end

commands.DropZoneEggs = function(player, args)
	if not isWhole(args.zone, 1, #Zones.List) then
		return false, "Pick a zone."
	end
	local zone = Zones.List[args.zone]
	local placement, note = dropPlacement(player, args.where)
	local kg = weightOf(args)
	for index, entry in zone.eggs do
		task.delay((index - 1) * EACH_EGG_GAP, function()
			RunwayService.DropEgg(zone.id, nil, entry.egg, placement, kg)
		end)
	end
	return true, `Dropping all {#zone.eggs} {zone.name} eggs.{note}`
end

commands.ClearRunway = function()
	local count = RunwayService.ClearEggs()
	return true, `Cleared {count} egg{if count == 1 then "" else "s"} nobody was riding.`
end

-- Inventory

commands.GiveEgg = function(player, args)
	local kind = args.egg
	local zoneId, rarity = nil, nil
	if isString(kind) then
		zoneId, rarity = EggSpec.placeOf(kind)
	end
	if zoneId == nil or rarity == nil then
		return false, "That egg is not in any zone."
	end
	local count = if isWhole(args.count, 1, AdminTools.MAX_GIVE) then args.count else 1
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	count = math.min(count, AdminTools.MAX_INVENTORY - #data.Eggs)
	if count <= 0 then
		return false, `Your inventory already holds {AdminTools.MAX_INVENTORY} eggs. Clear some first.`
	end
	local kg = weightOf(args)
	for _ = 1, count do
		InventoryService.AddEgg(player, zoneId, rarity, kind, true, kg)
	end
	return true, `Gave you {count} {eggName(kind)}{if count == 1 then "" else "s"}{weightNote(kg)}.`, inventoryOf(data)
end

commands.GivePet = function(player, args)
	local kind = args.pet
	local zoneId, rarity, egg = nil, nil, nil
	if isString(kind) and PetModels.describe(kind) then
		zoneId, rarity, egg = petPlace(kind)
	end
	if zoneId == nil or rarity == nil or egg == nil then
		return false, "That pet does not hatch from any egg."
	end
	local mutation = mutationOf(args)
	if mutation == nil then
		return false, "That is not a mutation."
	end
	local count = if isWhole(args.count, 1, AdminTools.MAX_GIVE) then args.count else 1
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	count = math.min(count, AdminTools.MAX_INVENTORY - #data.Pets)
	if count <= 0 then
		return false, `Your inventory already holds {AdminTools.MAX_INVENTORY} pets. Clear some first.`
	end
	local kg = weightOf(args)
	for _ = 1, count do
		InventoryService.GivePet(player, kind, egg, zoneId, rarity, mutation, kg)
	end
	InventoryService.Changed(player)
	return true,
		`Gave you {count} {mutated(mutation, petName(kind))}{if count == 1 then "" else "s"}{weightNote(kg)}.`,
		inventoryOf(data)
end

-- One of every pet in a zone (zone 0: the Giants Egg's golems), in the mutation and at the weight picked, straight
-- into the inventory, so a whole Index page can be completed and claimed for testing (owner's request, 2 Dec 2026).
commands.GiveZonePets = function(player, args)
	if not isWhole(args.zone, 0, #Zones.List) then
		return false, "Pick a zone."
	end
	local mutation = mutationOf(args)
	if mutation == nil then
		return false, "That is not a mutation."
	end
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	local list = {}
	if args.zone == 0 then
		for _, entry in GolemEgg.pets do
			table.insert(list, { pet = entry.pet, egg = GolemEgg.EGG, zone = GolemEgg.ZONE, rarity = entry.rarity })
		end
	else
		for _, entry in Zones.List[args.zone].eggs do
			table.insert(list, { pet = entry.pet, egg = entry.egg, zone = args.zone, rarity = entry.rarity })
		end
	end
	if #data.Pets + #list > AdminTools.MAX_INVENTORY then
		return false, `That would pass {AdminTools.MAX_INVENTORY} pets. Clear some first.`
	end
	local kg = weightOf(args)
	for _, entry in list do
		InventoryService.GivePet(player, entry.pet, entry.egg, entry.zone, entry.rarity, mutation, kg)
	end
	InventoryService.Changed(player)
	local where = if args.zone == 0 then GolemEgg.NAME else Zones.List[args.zone].name
	return true,
		`Gave you all {#list} {where} pets{if mutation == "Normal" then "" else ` ({mutation})`}{weightNote(kg)}.`,
		inventoryOf(data)
end

commands.ClearInventory = function(player, args)
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	if args.what == "Eggs" then
		table.clear(data.Eggs)
		InventoryService.Changed(player)
		return true, "Cleared your eggs.", inventoryOf(data)
	elseif args.what == "Pets" then
		table.clear(data.Pets)
		InventoryService.Changed(player)
		return true, "Cleared your pets.", inventoryOf(data)
	end
	return false, "Clear eggs or pets?"
end

commands.HatchNow = function(player)
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	if #data.Hatching == 0 then
		return false, "No eggs are hatching in your pen. Put some down first."
	end
	local count = InventoryService.FinishHatching(player)
	return true, `Hatched {count} egg{if count == 1 then "" else "s"}.`, inventoryOf(data)
end

commands.GetInventory = function(player)
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	return true, "", inventoryOf(data)
end

-- Pets in the world

commands.SpawnPet = function(player, args)
	local kind = args.pet
	local root = getRoot(player)
	if root == nil then
		return false, "You need a character to spawn a pet next to."
	end
	local mutation = mutationOf(args)
	if mutation == nil then
		return false, "That is not a mutation."
	end
	local kg = weightOf(args)
	local pet = if isString(kind) and PetModels.describe(kind) then PetRig.build(kind, mutation, kg) else nil
	if pet == nil then
		return false, "That pet has no model."
	end
	local facing, feet = standing(root)
	local size = (pet.PrimaryPart :: BasePart).Size
	local spot = feet + facing * (6 + math.max(size.X, size.Z) / 2)
	standPet(pet, spot, feet)
	pet.Parent = petFolder
	trimSpawnedPets()
	return true, `Spawned a {mutated(mutation, petName(kind))}{weightNote(kg)}.`
end

-- Stands a zone's pets in rows in front of the player, or for zone 0 the Golem Egg's golems and the new looks drawn
-- for pets.
commands.ShowZonePets = function(player, args)
	if not isWhole(args.zone, 0, #Zones.List) then
		return false, "Pick a zone."
	end
	local mutation = mutationOf(args)
	if mutation == nil then
		return false, "That is not a mutation."
	end
	local root = getRoot(player)
	if root == nil then
		return false, "You need a character to stand them in front of."
	end
	local old = petFolder:FindFirstChild("ZonePets")
	if old then
		old:Destroy()
	end
	local group = Instance.new("Folder")
	group.Name = "ZonePets"

	local zone = Zones.List[args.zone]
	local name = if zone then zone.name else GolemEgg.NAME
	local entries: { any } = if zone then zone.eggs else table.clone(GolemEgg.pets)
	if zone == nil then
		-- The new looks drawn for pets stand with the golems, to compare.
		for _, kind in PetModels.alternates() do
			table.insert(entries, { pet = kind })
		end
	end
	local facing, feet = standing(root)
	local right = facing:Cross(Vector3.new(0, 1, 0))
	local slot = 0
	local kg = weightOf(args)
	for _, entry in entries do
		local pet = PetRig.build(entry.pet, mutation, kg)
		if pet then
			slot += 1
			local columns = if zone then PET_COLUMNS else GOLEM_COLUMNS
			local rows = if zone then PET_ROWS else GOLEM_ROWS
			local column = columns[(slot - 1) % #columns + 1]
			local row = rows[(slot - 1) // #columns + 1] or rows[#rows]
			standPet(pet, feet + right * column + facing * row, feet)
			pet.Parent = group
		end
	end
	group.Parent = petFolder
	return true, `Showing the {mutated(mutation, name)} pets. Remove them from the Pets tab.`
end

commands.ClearPets = function()
	local count = 0
	for _, child in petFolder:GetDescendants() do
		if child:IsA("Model") and child.Parent and child:FindFirstChild("Root") then
			count += 1
		end
	end
	petFolder:ClearAllChildren()
	return true, `Removed {count} spawned pet{if count == 1 then "" else "s"}.`
end

-- Moving around

commands.SetFlying = function(player, args)
	local on = args.on == true
	player:SetAttribute(AdminTools.FLYING, on)
	return true, if on then "Flying. Move to fly where the camera looks; Space/E up, Q/Ctrl down." else "Landed."
end

commands.SetFlySpeed = function(player, args)
	if not table.find(AdminTools.FLY_SPEEDS, args.speed) then
		return false, "Pick one of the fly speeds."
	end
	player:SetAttribute(AdminTools.FLY_SPEED, args.speed)
	return true, `Fly speed {args.speed}.`
end

commands.SetWalkSpeed = function(player, args)
	if not table.find(AdminTools.WALK_SPEEDS, args.speed) then
		return false, "Pick one of the walk speeds."
	end
	player:SetAttribute(AdminTools.WALK_SPEED, args.speed)
	-- WalkSpeedService gives it to every character of theirs from now on (Logic/WalkSpeed).
	WalkSpeedService.Apply(player)
	return true, `Walk speed {args.speed}.`
end

commands.Stamina = function(player, args)
	local action = args.action
	if action == "Times5" then
		local max = math.min(AdminTools.MAX_STAMINA, RunwayService.GetMaxStamina(player) * 5)
		RunwayService.SetMaxStamina(player, max)
		return true, `Max Stamina is now {max}.`
	elseif action == "Max" then
		RunwayService.SetMaxStamina(player, AdminTools.MAX_STAMINA)
		RunwayService.RefillStamina(player)
		return true, `Max Stamina is now {AdminTools.MAX_STAMINA}, and full.`
	elseif action == "Refill" then
		RunwayService.RefillStamina(player)
		return true, "Stamina refilled."
	elseif action == "Reset" then
		-- Back to what the player really has: the base, plus anything bought in the shop or trained.
		RunwayService.RefreshMaxStamina(player)
		return true, `Max Stamina is back to {RunwayService.GetMaxStamina(player)}.`
	end
	return false, "Unknown stamina action."
end

-- The tutorial for new players: play it again from the start, whatever the player has, or end it.
commands.Tutorial = function(player, args)
	if args.action == "Restart" then
		if TutorialService.Restart(player) then
			return true, "Tutorial restarted: you're on the START ZONE."
		end
		return false, "Your data has not loaded yet."
	elseif args.action == "Finish" then
		if TutorialService.Finish(player) then
			return true, "Tutorial ended."
		end
		return false, "Your data has not loaded yet."
	end
	return false, "Unknown tutorial action."
end

-- The training stick: a tier up or down, the last tier, or forget the Max Stamina trained on it.
commands.Stick = function(player, args)
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	local level = data.StickLevel or 1
	local action = args.action
	if action == "Up" or action == "Down" or action == "Max" then
		local target = if action == "Up" then level + 1 elseif action == "Down" then level - 1 else Sticks.MAX_LEVEL
		local message = TrainingService.SetLevel(player, math.clamp(target, 1, Sticks.MAX_LEVEL))
		ShopService.RefreshPlayer(player)
		return true, message
	elseif action == "ClearTrained" then
		TrainingService.ClearTrained(player)
		return true, `Trained stamina cleared. Max Stamina is {RunwayService.GetMaxStamina(player)}.`
	end
	return false, "Unknown stick action."
end

commands.Dollars = function(player, args)
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	if args.action == "Add" and table.find(AdminTools.DOLLAR_AMOUNTS, args.amount) then
		InventoryService.AddDollars(player, args.amount, AdminTools.MAX_DOLLARS)
	elseif args.action == "Reset" then
		InventoryService.ResetDollars(player)
	else
		return false, "Unknown dollars action."
	end
	ShopService.RefreshPlayer(player)
	return true, `You have ${NumberFormat.abbreviate(math.floor(data.Dollars))}.`
end

-- As if the player had just come back after an hour away: shows the Welcome Back popup with what their pen earned
-- (nothing is saved in Studio, so a play test never sees it otherwise).
commands.OfflineEarnings = function(player)
	if DataService.GetData(player) == nil then
		return false, "Your data has not loaded yet."
	end
	local earned = OfflineService.PretendAway(player, AdminTools.OFFLINE_AWAY)
	if earned <= 0 then
		return false, "Your pen earns nothing yet: put a pet in it first."
	end
	return true, `Welcome back! Your pets earned ${NumberFormat.abbreviate(earned)}.`
end

-- The reward systems (Config/Rewards): a new day (today's daily reward, free spin and gifts again), play towards the
-- gifts, spins, every personal boost at x2, no boosts, or an egg of the Lucky Wheel's own pet (a magma egg if
-- `magma`).
commands.Rewards = function(player, args)
	if DataService.GetData(player) == nil then
		return false, "Your data has not loaded yet."
	end
	local action = args.action
	if action == "NewDay" then
		RewardService.NewDay(player)
		return true, "A new day: the daily reward, free spin and playtime gifts are back."
	elseif action == "Playtime" then
		RewardService.AddPlaytime(player, AdminTools.REWARD_PLAYTIME)
		return true, `Added {AdminTools.REWARD_PLAYTIME // 60} minutes of play towards the gifts.`
	elseif action == "Spins" then
		RewardService.AddSpins(player, AdminTools.REWARD_SPINS)
		return true, `Added {AdminTools.REWARD_SPINS} wheel spins.`
	elseif action == "Boosts" then
		local prizes = {}
		for _, kind in Rewards.BOOST_KINDS do
			table.insert(
				prizes,
				{ kind = "Boost", boost = kind, multiplier = 2, duration = AdminTools.REWARD_BOOST_SECONDS } :: any
			)
		end
		RewardService.Give(player, prizes)
		return true, `x2 Money, Training and Hatch Speed for {AdminTools.REWARD_BOOST_SECONDS // 60} minutes.`
	elseif action == "ClearBoosts" then
		RewardService.ClearBoosts(player)
		return true, "Boosts ended."
	elseif action == "WheelEgg" then
		local magma = args.magma == true
		RewardService.GiveWheelEgg(player, magma)
		return true, `Gave you a{if magma then "" else "n"} {Rewards.describe({ kind = "Egg", magma = magma }).title}.`
	end
	return false, "Unknown rewards action."
end

commands.Teleport = function(player, args)
	local ok: boolean
	local where: string
	if args.to == "Hub" then
		ok, where = TeleportService.ToHub(player), "the hub"
	elseif args.to == "Cliff" then
		ok, where = TeleportService.ToCliff(player), "the end of the last zone"
	elseif args.to == "Showroom" then
		ShowroomService.Prepare()
		local feet, facing = ShowroomService.GetArrival()
		ok, where = TeleportService.To(player, feet, facing), "the Model Showroom"
		if ok and not ShowroomService.IsReady() then
			where ..= " (models are being built from code; they appear over a few seconds)"
		end
	elseif args.to == "Zone" and isWhole(args.zone, 1, #Zones.List) then
		ok, where = TeleportService.ToZone(player, args.zone), `the {Zones.List[args.zone].name}`
	else
		return false, "Teleport where?"
	end
	if not ok then
		return false, "You need a character to teleport."
	end
	return true, `Teleported to {where}.`
end

commands.TeleportToPlayer = function(player, args)
	local target = if typeof(args.userId) == "number" then Players:GetPlayerByUserId(args.userId) else nil
	if target == nil then
		return false, "That player is not in this server."
	end
	if not TeleportService.ToPlayer(player, target) then
		return false, `Could not reach {target.Name}.`
	end
	return true, `Teleported to {target.Name}.`
end

-- Events and the runway cycle

commands.StartEvent = function(_, args)
	if not isString(args.event) then
		return false, "Start which event?"
	end
	-- A Titan egg can be landed in a chosen zone (any zone if not).
	local zone = if typeof(args.zone) == "number" and args.zone == args.zone then math.floor(args.zone) else nil
	return EventService.StartEvent(args.event, zone)
end

-- Stops one event (`event`: "Titan" or "MagmaRain"), or every event on.
commands.StopEvent = function(_, args)
	return EventService.StopEvent(if isString(args.event) then args.event else nil)
end

commands.StartLuck = function(player, args)
	if not table.find(AdminTools.LUCK_MULTIPLIERS, args.multiplier) then
		return false, "Pick one of the luck boosts."
	end
	ShopService.AddLuck(args.multiplier, Shop.LUCK_DURATION, player)
	return true, `Luck x{args.multiplier} for everyone for {Shop.LUCK_DURATION // 60} minutes.`
end

commands.StopLuck = function()
	if #ShopService.GetLuckBoosts() == 0 then
		return false, "No luck boost is running."
	end
	ShopService.ClearLuck()
	return true, "Ended the luck boosts."
end

commands.CloseRunway = function()
	return EventService.CloseRunwayNow()
end

commands.OpenRunway = function()
	return EventService.OpenRunwayNow()
end

----------------------------------------------------------------------------------------------------------------

local function allowRate(player: Player): boolean
	local clock = os.clock()
	local times = recentCommands[player]
	if times == nil then
		times = {}
		recentCommands[player] = times
	end
	while times[1] and clock - times[1] > RATE_WINDOW do
		table.remove(times, 1)
	end
	if #times >= RATE_LIMIT then
		return false
	end
	table.insert(times, clock)
	return true
end

local function onAdminCommand(player: Player, command: unknown, args: unknown): (boolean, string, any?)
	if not admins[player] then
		return false, "Only admins can do that."
	end
	if typeof(command) ~= "string" or commands[command] == nil then
		return false, "Unknown command."
	end
	if not allowRate(player) then
		return false, "Slow down a little."
	end
	local ok, success, message, data = pcall(commands[command], player, if typeof(args) == "table" then args else {})
	if not ok then
		warn(`[AdminService] {command} failed: {success}`)
		return false, "That command failed. See the server output."
	end
	return success, message, data
end

local function onPlayerAdded(player: Player)
	player:SetAttribute(AdminTools.FLY_SPEED, AdminTools.DEFAULT_FLY_SPEED)
	task.spawn(function()
		local isAdmin = checkAdmin(player)
		if player.Parent ~= Players then
			return
		end
		admins[player] = isAdmin or nil
		player:SetAttribute(AdminTools.IS_ADMIN, isAdmin)
	end)
end

function AdminService.Init()
	petFolder = Instance.new("Folder")
	petFolder.Name = "AdminPets"
	petFolder.Parent = Workspace

	ShowroomService.SetLeaveHandler(function(player)
		TeleportService.ToHub(player)
	end)
	Net.AdminCommand.OnServerInvoke = onAdminCommand

	Players.PlayerRemoving:Connect(function(player)
		admins[player] = nil
		recentCommands[player] = nil
	end)
end

function AdminService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return AdminService
