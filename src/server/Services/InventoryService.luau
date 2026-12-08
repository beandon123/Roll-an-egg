-- Each player's eggs, pen, pets and dollars. Claimed eggs arrive in the inventory, as tools in the player's Roblox
-- inventory (EggToolService); the player holds one and clicks a spot in their pen to put it down there, where it
-- grows on a timer and then waits, ready, until they open it (the Growing Eggs panel's Open button, or the Open
-- prompt at the egg) and it hatches into a pet (Gold, Diamond or Rainbow if lucky). Pets in the pen earn dollars
-- every second; pets can be sold; dollars buy a bigger pen. The rules are in Logic/Hatchery, Shared/HatchMath and
-- Shared/PetWorth; this service runs them against the clock, saves the results, and keeps the player's device
-- and plot up to date.
--
-- Hatching is worked out from timestamps, so eggs keep hatching while their owner is offline and are ready when
-- they come back. While the runway is closed every egg in the server hatches 30x as fast; when the next cycle
-- starts, the extra time is banked on each egg of every player in the server.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CycleClock = require(Shared.CycleClock)
local EggModels = require(Shared.EggModels)
local Net = require(Shared.Net)
local NumberFormat = require(Shared.NumberFormat)
local PetModels = require(Shared.PetModels)
local Tuning = require(Shared.Config.Tuning)
local Weight = require(Shared.Weight)

local DataService = require(script.Parent.DataService)
local EggToolService = require(script.Parent.EggToolService)
local MountService = require(script.Parent.MountService)
local PlotService = require(script.Parent.PlotService)
local Hatchery = require(script.Parent.Parent.Logic.Hatchery)
local RewardRules = require(script.Parent.Parent.Logic.Rewards)

-- How often hatching and income are worked out, in seconds.
local TICK = 0.5
-- The fewest seconds between requests the server accepts from one player.
local REQUEST_COOLDOWN = 0.15
local MAX_UID_LENGTH = 64

local GOOD = { 120, 230, 120 }
local WARN = { 255, 190, 90 }

local InventoryService = {}

local lastRequestAt: { [Player]: number } = {}
-- Income boosts, per player: the x2 Dollars pass, and the Friend Boost (what multiplies it: 1.3 for +30%).
local incomeMultipliers: { [Player]: number } = {}
local friendMultipliers: { [Player]: number } = {}
local lastCycle: number? = nil
local rng = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notice(player: Player, text: string, color: { number }?)
	Net.Notice:FireClient(player, text, color)
end

local function money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

local function petName(kind: string): string
	local design = PetModels.get(kind)
	return if design then design.name else kind
end

-- Everything that multiplies what the player's pen earns while they play: the x2 Dollars pass, the Friend Boost and a
-- Money boost won as a reward (Config/Rewards; they multiply together: the pass and a x2 Money boost make x4).
local function multiplierOf(player: Player): number
	local data = DataService.GetData(player)
	local boosted = if data then RewardRules.boost(data, "Money", now()) else 1
	return (incomeMultipliers[player] or 1) * (friendMultipliers[player] or 1) * boosted
end

local function incomeOf(player: Player, data): number
	return Hatchery.income(data, multiplierOf(player))
end

local function sendDollars(player: Player, data)
	Net.DollarsChanged:FireClient(player, data.Dollars, incomeOf(player, data))
end

-- Sends the player everything in their inventory, pen and pets, and brings the egg tools in their Backpack up to
-- date.
function InventoryService.Push(player: Player)
	local data = DataService.GetData(player)
	if data then
		Net.InventoryChanged:FireClient(player, Hatchery.state(data, multiplierOf(player)))
		EggToolService.Sync(player)
	end
end

-- What the player's device is told about their inventory when it starts.
function InventoryService.GetState(player: Player)
	local data = DataService.GetData(player)
	return if data then Hatchery.state(data, multiplierOf(player)) else nil
end

-- Multiplies what a player's pen earns (the x2 Dollars pass).
function InventoryService.SetIncomeMultiplier(player: Player, multiplier: number)
	incomeMultipliers[player] = multiplier
	local data = DataService.GetData(player)
	if data then
		sendDollars(player, data)
		InventoryService.Push(player)
	end
end

-- The Friend Boost's share of what a player's pen earns (FriendService; 1.3 for +30%, 1 for none).
function InventoryService.SetFriendMultiplier(player: Player, multiplier: number)
	if friendMultipliers[player] == multiplier or (multiplier == 1 and friendMultipliers[player] == nil) then
		return
	end
	friendMultipliers[player] = if multiplier == 1 then nil else multiplier
	local data = DataService.GetData(player)
	if data then
		sendDollars(player, data)
		InventoryService.Push(player)
	end
end

-- Adds a claimed egg to a player's inventory, weighing `kg` (Shared/Weight; one is rolled like a runway egg's if
-- not given). `given` is for eggs from the admin panel, which do not count as claimed. `starter`: the tutorial's
-- starter egg (Config/Tutorial), which grows fast and hatches Normal (Logic/Hatchery).
function InventoryService.AddEgg(
	player: Player,
	zone: number,
	rarity: string,
	kind: string,
	given: boolean?,
	kg: number?,
	variant: string?,
	starter: boolean?
)
	local data = DataService.GetData(player)
	if data == nil then
		return
	end
	table.insert(data.Eggs, {
		uid = HttpService:GenerateGUID(false),
		zone = zone,
		rarity = rarity,
		kind = kind,
		kg = if kg then Weight.clean(kg) else Weight.rollEgg(rng:NextNumber()),
		claimedAt = now(),
		-- A magma egg (Magma Rain) hatches Molten.
		variant = variant,
		starter = if starter then true else nil,
	})
	if not given then
		data.Stats.EggsClaimed += 1
	end
	InventoryService.Push(player)
end

-- Gives a player dollars (shop purchases and the admin panel). `cap` limits the total.
function InventoryService.AddDollars(player: Player, amount: number, cap: number?)
	local data = DataService.GetData(player)
	if data then
		data.Dollars = math.min(data.Dollars + amount, cap or math.huge)
		sendDollars(player, data)
	end
end

-- Tells the player's device their dollars again, after something outside this service changed them.
function InventoryService.RefreshDollars(player: Player)
	local data = DataService.GetData(player)
	if data then
		sendDollars(player, data)
	end
end

-- Takes all of a player's dollars away (the admin panel).
function InventoryService.ResetDollars(player: Player)
	local data = DataService.GetData(player)
	if data then
		data.Dollars = 0
		sendDollars(player, data)
	end
end

-- The player changed something about their pen or pets: update the plot and their device.
local function changed(player: Player)
	PlotService.Refresh(player)
	InventoryService.Push(player)
end

-- Something outside this service changed the player's eggs, pets or pen (the admin panel): update everything.
function InventoryService.Changed(player: Player)
	MountService.Refresh(player)
	changed(player)
	local data = DataService.GetData(player)
	if data then
		sendDollars(player, data)
	end
end

-- Gives a player a pet as if it had just hatched (the admin panel), Normal or in the mutation (variant) given, and
-- weighing `kg` (rolled like a runway egg's if not given): into the pen if there is room.
function InventoryService.GivePet(
	player: Player,
	kind: string,
	egg: string,
	zone: number,
	rarity: string,
	variant: string?,
	kg: number?
): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	local pet = {
		uid = HttpService:GenerateGUID(false),
		kind = kind,
		egg = egg,
		zone = zone,
		rarity = rarity,
		variant = variant or "Normal",
		kg = if kg then Weight.clean(kg) else Weight.rollEgg(rng:NextNumber()),
		inPen = false,
		hatchedAt = now(),
	}
	table.insert(data.Pets, pet)
	Hatchery.discover(data, pet)
	Hatchery.setInPen(data, pet.uid, true)
	return true
end

-- Dollars a second the player's pen earns, boosts and all (what the wallet shows under their dollars).
function InventoryService.GetIncome(player: Player): number
	local data = DataService.GetData(player)
	return if data then incomeOf(player, data) else 0
end

-- What the player's pen earns a second while they are away (offline earnings): the x2 Dollars pass counts, the
-- Friend Boost does not, since it is only for playing together.
function InventoryService.GetAwayIncome(player: Player): number
	local data = DataService.GetData(player)
	return if data then Hatchery.income(data, incomeMultipliers[player]) else 0
end

-- Opens one of the player's ready eggs (decided: hatching is manual; the Open button in the Growing Eggs panel, or
-- the Open prompt at the egg in their pen) and hatches it. Returns the pet, or nil and why not (Hatchery.open).
local function openEgg(player: Player, uid: string, quiet: boolean?)
	local data = DataService.GetData(player)
	if data == nil then
		return nil, "NoEgg"
	end
	local time = now()
	local pet, reason = Hatchery.open(data, uid, time, HttpService:GenerateGUID(false), rng:NextNumber())
	if pet then
		PlotService.Hatched(player, uid, time, pet)
		Net.PetHatched:FireClient(player, pet)
		changed(player)
		sendDollars(player, data)
	elseif not quiet and reason == "TooManyPets" then
		notice(player, `You have too many pets ({Tuning.MAX_PETS}): sell one to open this egg`, WARN)
	elseif not quiet and reason == "NotReady" then
		notice(player, "This egg is still growing", WARN)
	end
	return pet, reason
end

-- When a new cycle has started, bank the closure that just ended for everyone in the server.
local function bankClosure(time: number)
	local cycle = CycleClock.getState(time).index
	if lastCycle ~= nil and cycle > lastCycle then
		local cycleStart = cycle * CycleClock.CYCLE_LENGTH
		for _, player in Players:GetPlayers() do
			local data = DataService.GetData(player)
			if data and #data.Hatching > 0 then
				Hatchery.commitClosure(data, cycleStart)
				changed(player)
			end
		end
	end
	lastCycle = cycle
end

-- Pays every player what their pen earned over `seconds`.
local function payIncome(seconds: number)
	for _, player in Players:GetPlayers() do
		local data = DataService.GetData(player)
		if data then
			local income = incomeOf(player, data)
			data.Dollars += income * seconds
			Net.DollarsChanged:FireClient(player, data.Dollars, income)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Requests. Nothing a client sends is trusted: types are checked here, and the rules decide.

-- The player's data, if they may make a request now (it has loaded, and they are not sending too fast).
local function forRequest(player: Player)
	local time = now()
	if time - (lastRequestAt[player] or -math.huge) < REQUEST_COOLDOWN then
		return nil
	end
	lastRequestAt[player] = time
	return DataService.GetData(player)
end

local function isUid(value: unknown): boolean
	return typeof(value) == "string" and #value > 0 and #value <= MAX_UID_LENGTH
end

local function isCoordinate(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) < 1e6
end

-- The player clicked (or tapped) a spot while holding an egg: put it down there, if the spot is in their own pen.
local function onPlaceEgg(player: Player, eggUid: unknown, x: unknown, z: unknown)
	if not isUid(eggUid) or not isCoordinate(x) or not isCoordinate(z) then
		return
	end
	local data = forRequest(player)
	if data == nil then
		return
	end
	local inward, along = PlotService.SpotAt(player, x :: number, z :: number)
	if inward == nil or along == nil then
		notice(player, "Click a spot inside your pen to put the egg down", WARN)
		return
	end
	local entry, reason = Hatchery.place(data, eggUid :: string, inward, along, now())
	if entry then
		local about = EggModels.describe(entry.kind)
		notice(player, `{if about then about.name else "Egg"} is growing!`, GOOD)
		changed(player)
	elseif reason == "Full" then
		notice(
			player,
			`Your pen can only hatch {Hatchery.eggCapacity(data)} eggs at once: wait, or buy a bigger pen`,
			WARN
		)
	elseif reason == "NoRoom" then
		notice(player, "No room for an egg here: try another spot", WARN)
	end
	InventoryService.Push(player)
end

-- The player pressed Open on a ready egg in the Growing Eggs panel.
local function onOpenEgg(player: Player, eggUid: unknown)
	if not isUid(eggUid) or forRequest(player) == nil then
		return
	end
	openEgg(player, eggUid :: string)
end

local function onSetInPen(player: Player, petUid: unknown, inPen: unknown)
	if not isUid(petUid) or typeof(inPen) ~= "boolean" then
		return
	end
	local data = forRequest(player)
	if data == nil then
		return
	end
	local ok, reason = Hatchery.setInPen(data, petUid :: string, inPen :: boolean)
	if not ok and reason == "Full" then
		notice(player, `Your pen holds {Hatchery.petCapacity(data)} pets: take one out, or buy a bigger pen`, WARN)
	end
	changed(player)
end

local function onEquipBest(player: Player)
	local data = forRequest(player)
	if data == nil then
		return
	end
	Hatchery.equipBest(data)
	notice(player, "Your best pets are in your pen", GOOD)
	changed(player)
end

local function onSellPet(player: Player, petUid: unknown)
	if not isUid(petUid) then
		return
	end
	local data = forRequest(player)
	if data == nil then
		return
	end
	local kind
	for _, pet in data.Pets do
		if pet.uid == petUid then
			kind = pet.kind
		end
	end
	local price = Hatchery.sell(data, petUid :: string)
	if price then
		notice(player, `Sold {petName(kind)} for {money(price)}`, GOOD)
		MountService.Refresh(player)
		changed(player)
		sendDollars(player, data)
	end
end

local function onRidePet(player: Player, petUid: unknown)
	if typeof(petUid) ~= "string" or #petUid > MAX_UID_LENGTH then
		return
	end
	local data = forRequest(player)
	if data == nil then
		return
	end
	MountService.Ride(player, petUid)
	InventoryService.Push(player)
end

local function biggerPenMessage(data): string
	return `Bigger pen! Room for {Hatchery.eggCapacity(data)} eggs and {Hatchery.petCapacity(data)} pets`
end

-- Buys the next pen level with dollars (the green button, or the shop). Returns whether it worked and what to
-- tell the player.
function InventoryService.UpgradePen(player: Player): (boolean, string)
	local data = DataService.GetData(player)
	if data == nil then
		return false, "Your data has not loaded yet."
	end
	local ok, reason, cost = Hatchery.upgradePen(data)
	if ok then
		changed(player)
		sendDollars(player, data)
		return true, biggerPenMessage(data)
	elseif reason == "Money" and cost then
		return false, `A bigger pen costs {money(cost)}: you have {money(data.Dollars)}`
	end
	return false, "Your pen is as big as it gets!"
end

-- Raises the pen a level without paying dollars (bought with Robux). Returns what to tell the player, or nil if
-- the pen is already as big as it gets.
function InventoryService.RaisePen(player: Player): string?
	local data = DataService.GetData(player)
	if data == nil then
		error("data not loaded")
	end
	if not Hatchery.raisePen(data) then
		return nil
	end
	changed(player)
	return biggerPenMessage(data)
end

local function onUpgrade(player: Player)
	local ok, message = InventoryService.UpgradePen(player)
	notice(player, message, if ok then GOOD else WARN)
end

function InventoryService.Init()
	Net.PlaceEgg.OnServerEvent:Connect(onPlaceEgg)
	Net.SetInPen.OnServerEvent:Connect(onSetInPen)
	Net.EquipBest.OnServerEvent:Connect(onEquipBest)
	Net.SellPet.OnServerEvent:Connect(onSellPet)
	Net.RidePet.OnServerEvent:Connect(onRidePet)
	PlotService.OnUpgradePressed(onUpgrade)
	Net.OpenEgg.OnServerEvent:Connect(onOpenEgg)
	PlotService.OnOpenPressed(function(player: Player, uid: string)
		openEgg(player, uid)
	end)
	DataService.OnLoaded(function(player, data)
		-- Eggs that finished while the player was away wait, ready to open.
		changed(player)
		sendDollars(player, data)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequestAt[player] = nil
		incomeMultipliers[player] = nil
		friendMultipliers[player] = nil
	end)
end

function InventoryService.Start()
	local last = now()
	while true do
		local time = now()
		bankClosure(time)
		payIncome(math.clamp(time - last, 0, 5))
		last = time
		task.wait(TICK)
	end
end

-- Finishes growing the player's growing eggs, or the one with `uid` (Skip Growth, and the admin panel), so they are
-- ready to open. Returns how many it finished.
function InventoryService.FinishGrowing(player: Player, uid: string?): number
	local data = DataService.GetData(player)
	if data == nil then
		return 0
	end
	local count = Hatchery.finishGrowing(data, now(), uid)
	if count > 0 then
		changed(player)
	end
	return count
end

-- Seconds of growth left on the player's growing eggs added up, or on the one with `uid`: what Skip Growth costs is
-- worked out from it (Config/Shop).
function InventoryService.GrowthLeft(player: Player, uid: string?): number
	local data = DataService.GetData(player)
	return if data then Hatchery.growthLeft(data, now(), uid) else 0
end

-- For the admin panel: finishes every egg growing in the player's pen and opens every ready one. Returns how many
-- hatched.
function InventoryService.FinishHatching(player: Player): number
	local data = DataService.GetData(player)
	if data == nil then
		return 0
	end
	Hatchery.finishGrowing(data, now())
	local count = 0
	for _, entry in table.clone(data.Hatching) do
		if openEgg(player, entry.uid, true) then
			count += 1
		end
	end
	changed(player)
	return count
end

return InventoryService
