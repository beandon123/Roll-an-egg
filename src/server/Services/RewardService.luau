-- The reward systems (Config/Rewards): daily rewards, playtime gifts and the Lucky Wheel, and the personal boosts
-- their prizes give. The rules are in Logic/Rewards; this service runs them against the clock and pays out.
--
-- Clients only ask: claim today's reward, claim gift n, spin. The server decides whether they may, picks the wheel's
-- slice, and pays. Boosts reach the game through the services that use them: a Money boost multiplies income
-- (InventoryService), a Training boost each roll on the stick (TrainingService), a Hatch boost how fast eggs grow
-- (Logic/Rewards.syncHatch, run here), and luck prizes start server luck (ShopService). Boosts stop while the player
-- is away and carry on when they come back.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Rewards = require(Shared.Config.Rewards)
local Weight = require(Shared.Weight)

local RewardRules = require(script.Parent.Parent.Logic.Rewards)

local DataService = require(script.Parent.DataService)
local EventService = require(script.Parent.EventService)
local InventoryService = require(script.Parent.InventoryService)
local ShopService = require(script.Parent.ShopService)

-- Fewest seconds between two requests from one player.
local REQUEST_COOLDOWN = 0.3
-- The message to the whole server when someone wins the egg of the wheel's pet: gold, or fiery for a magma egg.
local EGG_COLOR = { 255, 220, 90 }
local MAGMA_COLOR = { 255, 120, 40 }

local RewardService = {}

-- When each player's play started counting towards the gifts this session (Logic/Rewards.startSession).
local sessions: { [Player]: number } = {}
-- The day each player's device last heard about, to tell it when a new one starts (a new daily reward, a free spin).
local lastDays: { [Player]: number } = {}
local lastRequestAt: { [Player]: number } = {}
local rng = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function throttled(player: Player): boolean
	local time = os.clock()
	if time - (lastRequestAt[player] or -math.huge) < REQUEST_COOLDOWN then
		return true
	end
	lastRequestAt[player] = time
	return false
end

local function stateOf(player: Player)
	local data = DataService.GetData(player)
	if data == nil then
		return nil
	end
	return RewardRules.state(data, sessions[player], now())
end

local function push(player: Player)
	local state = stateOf(player)
	if state then
		lastDays[player] = RewardRules.dayOf(now())
		Net.RewardsChanged:FireClient(player, state)
	end
end

local function played(player: Player, data): number
	return RewardRules.played(data, sessions[player], now())
end

-- Whether Magma Rain is on (EventService): the egg of the wheel's pet may come out a magma egg.
local function magmaRain(): boolean
	return table.find(EventService.GetActive(), "MagmaRain") ~= nil
end

-- The message to everyone when `player` wins `egg`, an egg of the wheel's pet.
local function announceEgg(player: Player, egg)
	local magma = egg.variant == "Molten"
	local name = `{if magma then "a Magma" else "an"} {Rewards.WHEEL_PET.name} Egg`
	Net.Announce:FireAllClients(
		`{player.DisplayName} won {name} from the Lucky Wheel!`,
		if magma then MAGMA_COLOR else EGG_COLOR
	)
end

-- Pays out a reward's prizes, then brings everything they touched up to date. `source` names it in the server luck
-- message ("daily reward"). Messages to everyone (luck, the drake's egg) wait `delay` seconds, so a wheel can finish
-- spinning first.
local function payOut(player: Player, data, prizes: { Rewards.Prize }, source: string, delay: number?)
	local time = now()
	local payout = RewardRules.pay(data, prizes, {
		now = time,
		income = InventoryService.GetIncome(player),
		newUid = function()
			return HttpService:GenerateGUID(false)
		end,
		random = function()
			return rng:NextNumber()
		end,
		magma = magmaRain(),
	})
	if payout.boosts then
		-- A Hatch boost goes onto the eggs growing in the pen at once.
		RewardRules.syncHatch(data, time)
	end
	if payout.boosts or payout.egg or payout.dollars > 0 then
		-- Income (a Money boost), eggs' growth, a new egg, dollars.
		InventoryService.Changed(player)
	end
	if payout.revives > 0 then
		ShopService.RefreshPlayer(player)
	end
	local function announce()
		for _, luck in payout.luck do
			ShopService.AddLuck(luck.multiplier, luck.duration, player, source)
		end
		if payout.egg then
			announceEgg(player, payout.egg)
		end
	end
	if delay and delay > 0 then
		task.delay(delay, function()
			if player.Parent == Players then
				announce()
			end
		end)
	else
		announce()
	end
	return payout
end

----------------------------------------------------------------------------------------------------------------
-- Requests

local function onGetRewards(player: Player)
	return stateOf(player)
end

local function onClaimDaily(player: Player)
	if throttled(player) then
		return false, "Busy", stateOf(player)
	end
	local data = DataService.GetData(player)
	if data == nil then
		return false, "NoData", nil
	end
	local index, reason = RewardRules.claimDaily(data, now())
	if index == nil then
		return false, reason, stateOf(player)
	end
	payOut(player, data, Rewards.DAILY[index].prizes, "daily reward")
	push(player)
	return true, index, stateOf(player)
end

local function onClaimGift(player: Player, index: unknown)
	if typeof(index) ~= "number" or index ~= math.floor(index) or throttled(player) then
		return false, "NoGift", stateOf(player)
	end
	local data = DataService.GetData(player)
	if data == nil then
		return false, "NoData", nil
	end
	local ok, reason = RewardRules.claimGift(data, index :: number, played(player, data))
	if not ok then
		return false, reason, stateOf(player)
	end
	payOut(player, data, Rewards.GIFTS[index :: number].prizes, "playtime gift")
	push(player)
	return true, index, stateOf(player)
end

local function onSpinWheel(player: Player)
	if throttled(player) then
		return false, "Busy", stateOf(player)
	end
	local data = DataService.GetData(player)
	if data == nil then
		return false, "NoData", nil
	end
	local slice, reason = RewardRules.spin(data, now(), rng:NextNumber())
	if slice == nil then
		return false, reason, stateOf(player)
	end
	local payout = payOut(player, data, { Rewards.WHEEL[slice].prize }, "Lucky Wheel spin", Rewards.SPIN_SECONDS)
	data.Stats = data.Stats or {}
	data.Stats.WheelSpins = (data.Stats.WheelSpins or 0) + 1
	push(player)
	-- Whether the drake's egg it gave is a magma egg, for the pop-up once the wheel stops.
	return true, slice, stateOf(player), payout.egg ~= nil and payout.egg.variant == "Molten"
end

----------------------------------------------------------------------------------------------------------------
-- Robux (ShopService shows the prompt and calls these)

local function canBuy(player: Player, product: Rewards.Product): (boolean, string?)
	local data = DataService.GetData(player)
	if data == nil then
		return false, nil
	end
	if product.gifts and RewardRules.giftsLocked(data, played(player, data)) == 0 then
		return false, "Every gift is unlocked already!"
	end
	return true, nil
end

local function grantProduct(player: Player, product: Rewards.Product): string
	local data = DataService.GetData(player)
	if data == nil then
		error("data not loaded")
	end
	local message
	if product.spins then
		RewardRules.addSpins(data, product.spins)
		message = if product.spins == 1 then "+1 Lucky Wheel spin!" else `+{product.spins} Lucky Wheel spins!`
	elseif product.gifts then
		local count = RewardRules.unlockGifts(data, played(player, data), product.gifts)
		if count == 0 then
			-- Every gift unlocked by itself while the prompt was up: a spin instead, so nothing paid for is lost.
			RewardRules.addSpins(data, 1)
			message = "Every gift was unlocked already, so here's a free spin instead!"
		elseif count == 1 then
			message = "A gift is ready to open!"
		else
			message = `{count} gifts are ready to open!`
		end
	else
		error(`unknown reward product {product.id}`)
	end
	push(player)
	return message
end

----------------------------------------------------------------------------------------------------------------
-- Players

local function onLoaded(player: Player, data)
	local time = now()
	RewardRules.resumeBoosts(data, time)
	sessions[player] = RewardRules.startSession(data, time)
	RewardRules.syncHatch(data, time)
	InventoryService.Changed(player)
	push(player)
end

-- The player is leaving: their play so far is saved, their boosts stop where they are, and any Hatch boost's growth
-- is banked on their eggs.
local function onReleasing(player: Player)
	local data = DataService.GetData(player)
	local since = sessions[player]
	if data == nil then
		return
	end
	local time = now()
	if since then
		RewardRules.bankPlaytime(data, since, time)
		sessions[player] = nil
	end
	RewardRules.pauseBoosts(data, time)
	RewardRules.syncHatch(data, time)
end

-- Every second: boosts that ran out end (and the next strongest takes over), the Hatch boost follows, and a device is
-- told when a new day starts.
local function tick()
	local time = now()
	local today = RewardRules.dayOf(time)
	for _, player in Players:GetPlayers() do
		local data = DataService.GetData(player)
		if data and sessions[player] then
			local ended = RewardRules.pruneBoosts(data, time)
			local hatch = RewardRules.syncHatch(data, time)
			if ended or hatch then
				InventoryService.Changed(player)
			end
			if ended or lastDays[player] ~= today then
				push(player)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- For other services (the admin panel)

-- The player's reward state, sent to their device again after something changed it.
function RewardService.Refresh(player: Player)
	push(player)
end

-- Makes it a new day for the player's rewards: today's daily reward and free spin can be had again, and the playtime
-- gifts start over.
function RewardService.NewDay(player: Player): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	data.Daily.lastDay = -1
	data.Wheel.freeDay = -1
	data.Playtime.day = -1
	sessions[player] = RewardRules.startSession(data, now())
	push(player)
	return true
end

-- Adds `seconds` of play towards the gifts.
function RewardService.AddPlaytime(player: Player, seconds: number): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	data.Playtime.played += math.max(0, seconds)
	push(player)
	return true
end

function RewardService.AddSpins(player: Player, amount: number): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	RewardRules.addSpins(data, amount)
	push(player)
	return true
end

-- Pays out prizes as if they had been won (the admin panel's boost buttons).
function RewardService.Give(player: Player, prizes: { Rewards.Prize }): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	payOut(player, data, prizes, "admin gift")
	push(player)
	return true
end

-- Gives the player an egg of the wheel's pet, a magma egg if `magma` (the admin panel), and tells everyone.
function RewardService.GiveWheelEgg(player: Player, magma: boolean): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	local egg =
		RewardRules.giveWheelEgg(data, Weight.rollEgg(rng:NextNumber()), magma, now(), HttpService:GenerateGUID(false))
	InventoryService.Changed(player)
	announceEgg(player, egg)
	return true
end

-- Ends every personal boost the player has.
function RewardService.ClearBoosts(player: Player): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	table.clear(data.Boosts)
	RewardRules.syncHatch(data, now())
	InventoryService.Changed(player)
	push(player)
	return true
end

function RewardService.Init()
	Net.GetRewards.OnServerInvoke = onGetRewards
	Net.ClaimDaily.OnServerInvoke = onClaimDaily
	Net.ClaimGift.OnServerInvoke = onClaimGift
	Net.SpinWheel.OnServerInvoke = onSpinWheel
	ShopService.RegisterRewards({ canBuy = canBuy, grant = grantProduct })
	DataService.OnLoaded(onLoaded)
	DataService.OnReleasing(onReleasing)
	Players.PlayerRemoving:Connect(function(player)
		-- A little later, so DataService's last save (onReleasing) still finds when their play started.
		task.delay(5, function()
			sessions[player] = nil
			lastDays[player] = nil
			lastRequestAt[player] = nil
		end)
	end)
end

function RewardService.Start()
	while true do
		task.wait(1)
		tick()
	end
end

return RewardService
