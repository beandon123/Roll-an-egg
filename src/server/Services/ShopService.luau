-- The shop: Robux purchases (developer products and game passes), dollar purchases, and server luck boosts.
--
-- Robux purchases follow Roblox's rules for granting exactly once: ProcessReceipt records each purchase ID in the
-- player's saved data and only reports the purchase as granted once that record has been saved. If anything
-- fails, Roblox calls ProcessReceipt again later, and the recorded ID stops it being granted twice.
--
-- Clients only say which item they want (an id from Config/Shop). The server looks up the price, checks it, and
-- shows Roblox's purchase prompt itself. Clients never send prices, amounts, or product IDs.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local LuckBoost = require(Shared.LuckBoost)
local Net = require(Shared.Net)
local NumberFormat = require(Shared.NumberFormat)
local PetModels = require(Shared.PetModels)
local GolemEgg = require(Shared.Config.GolemEgg)
local Rewards = require(Shared.Config.Rewards)
local Shop = require(Shared.Config.Shop)
local Trails = require(Shared.Config.Trails)

local GolemEggs = require(script.Parent.Parent.Logic.GolemEggs)
local Packs = require(script.Parent.Parent.Logic.Packs)
local Revives = require(script.Parent.Parent.Logic.Revives)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local OfflineService = require(script.Parent.OfflineService)
local RunwayService = require(script.Parent.RunwayService)
local StationService = require(script.Parent.StationService)
local TrainingService = require(script.Parent.TrainingService)
local WalkSpeedService = require(script.Parent.WalkSpeedService)

-- How many granted purchase IDs each player's data remembers.
local PURCHASE_ID_MEMORY = 100
-- Fewest seconds between two shop requests from one player.
local REQUEST_COOLDOWN = 0.5

local LUCK_COLOR = { 90, 230, 120 }
-- The message to the whole server when someone hatches an Eternal golem or a Molten one from the Golem Egg.
local GOLEM_COLOR = { 255, 150, 60 }
-- Rolls the Golem Eggs' golems.
local rng = Random.new()
-- The game pass that doubles what a player's pen earns, and by how much.
local DOUBLE_DOLLARS = "DoubleDollars"
local DOUBLE_DOLLARS_MULTIPLIER = 2
-- The game pass that makes a player walk twice as fast (WalkSpeedService, Logic/WalkSpeed).
local DOUBLE_SPEED = "DoubleSpeed"

local ShopService = {}

-- passId -> true, for each player. Game passes belong to the Roblox account, so this is looked up on join,
-- never saved.
local ownedPasses: { [Player]: { [string]: boolean } } = {}
local lastRequestAt: { [Player]: number } = {}
-- Server luck boosts (Shared/LuckBoost) and the luck last applied.
local luckBoosts: { LuckBoost.Boost } = {}
local appliedLuck = 1
-- Skip Growth: the egg each player last asked to skip (its uid), or false for Grow All, until the purchase arrives.
local skipTargets: { [Player]: string | false } = {}
-- The reward systems' Robux products (Config/Rewards: wheel spins, playtime gifts sooner), handled by RewardService,
-- which registers itself here (it needs this service for server luck, so this one can't need it back).
export type RewardHandlers = {
	-- Whether the player may buy this product now, and if not, what to tell them.
	canBuy: (Player, Rewards.Product) -> (boolean, string?),
	-- Gives it. Returns the message to show them. Must not yield.
	grant: (Player, Rewards.Product) -> string,
}
local rewardHandlers: RewardHandlers? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function sendResult(player: Player, itemId: string, ok: boolean, message: string)
	Net.PurchaseResult:FireClient(player, itemId, ok, message)
end

local function passList(player: Player): { string }
	local list = {}
	for passId, owned in ownedPasses[player] or {} do
		if owned then
			table.insert(list, passId)
		end
	end
	table.sort(list)
	return list
end

-- The packs a player has bought, in shop order.
local function packList(data): { string }
	local list = {}
	for _, pack in Shop.Packs do
		if Packs.owns(data, pack.id) then
			table.insert(list, pack.id)
		end
	end
	return list
end

-- Everything the shop shows for a player.
local function stateOf(player: Player)
	local data = DataService.GetData(player)
	return {
		dollars = if data then data.Dollars else 0,
		penLevel = if data then data.PenLevel else 1,
		stickLevel = if data then data.StickLevel else 1,
		staminaMultiplier = if data then data.StaminaMultiplier else 1,
		passes = passList(player),
		packs = if data then packList(data) else {},
		revives = if data then Revives.count(data) else 0,
	}
end

local function pushState(player: Player)
	Net.PlayerStateUpdated:FireClient(player, stateOf(player))
end

local function throttled(player: Player): boolean
	local time = os.clock()
	local last = lastRequestAt[player]
	if last and time - last < REQUEST_COOLDOWN then
		return true
	end
	lastRequestAt[player] = time
	return false
end

----------------------------------------------------------------------------------------------------------------
-- Luck

local function applyLuck()
	local luck = LuckBoost.current(luckBoosts, now())
	if luck ~= appliedLuck then
		appliedLuck = luck
		RunwayService.SetLuck(luck)
	end
end

-- `source` names where it came from, for the message ("daily reward": "Sam's daily reward boosted everyone's luck").
local function addLuck(multiplier: number, duration: number, buyer: Player?, source: string?)
	LuckBoost.add(luckBoosts, multiplier, duration, now())
	applyLuck()
	Net.LuckChanged:FireAllClients(luckBoosts)
	local minutes = math.floor(duration / 60 + 0.5)
	local who = if buyer then buyer.DisplayName else "Someone"
	if source then
		who = `{who}'s {source}`
	end
	Net.Announce:FireAllClients(`{who} boosted everyone's luck x{multiplier} for {minutes} minutes!`, LUCK_COLOR)
end

----------------------------------------------------------------------------------------------------------------
-- Granting

-- Gives a player what they paid for. Returns the message to show them. Must not yield.
local function grant(player: Player, reward: Shop.Grant): string
	local data = DataService.GetData(player)
	if data == nil then
		error("data not loaded")
	end

	if reward.kind == "Dollars" then
		InventoryService.AddDollars(player, reward.amount)
		pushState(player)
		return `+${NumberFormat.abbreviate(reward.amount)}!`
	elseif reward.kind == "MaxStamina" then
		data.MaxStaminaBonus += reward.amount
		RunwayService.RefreshMaxStamina(player)
		return `+{NumberFormat.abbreviate(reward.amount)} Max Stamina!`
	elseif reward.kind == "Luck" then
		addLuck(reward.multiplier, reward.duration, player)
		return `x{reward.multiplier} luck for the whole server!`
	elseif reward.kind == "PenLevel" then
		local message = InventoryService.RaisePen(player)
		pushState(player)
		return message or "Your pen is already the biggest it can be!"
	elseif reward.kind == "StickLevel" then
		local message = TrainingService.RaiseStick(player)
		pushState(player)
		return message or "Your stick is as good as it gets!"
	elseif reward.kind == "StaminaDoubling" then
		data.StaminaMultiplier = math.min(Shop.MAX_STAMINA_MULTIPLIER, data.StaminaMultiplier * 2)
		RunwayService.RefreshMaxStamina(player)
		pushState(player)
		return `Max Stamina doubled! Now x{data.StaminaMultiplier}.`
	elseif reward.kind == "Revives" then
		Revives.add(data, reward.amount)
		pushState(player)
		return if reward.amount == 1 then "+1 Revive!" else `+{reward.amount} Revives!`
	elseif reward.kind == "Pack" then
		local pack = Shop.PacksById[reward.packId]
		if pack == nil then
			error(`unknown pack {reward.packId}`)
		end
		local pet = Packs.grant(data, pack, HttpService:GenerateGUID(false), now())
		if pack.luck then
			addLuck(pack.luck.multiplier, pack.luck.duration, player)
		end
		InventoryService.Changed(player)
		StationService.RefreshTrails(player)
		pushState(player)
		local about = PetModels.describe(pack.pet.kind)
		local trail = Trails.ById[pack.trail]
		local parts = {
			`{pack.pet.variant} {if about then about.name else pack.pet.kind}`,
			`+${NumberFormat.abbreviate(pack.dollars)}`,
			`x{pack.stamina} Max Stamina`,
			if trail then trail.name else pack.trail,
			`+{pack.revives} Revives`,
		}
		if pet == nil then
			table.remove(parts, 1)
		end
		return `{pack.name} unlocked! {table.concat(parts, ", ")}`
	elseif reward.kind == "GolemEggs" then
		local golems = GolemEggs.open(data, reward.count, function()
			return rng:NextNumber()
		end, function()
			return HttpService:GenerateGUID(false)
		end, now())
		InventoryService.Changed(player)
		Net.GolemEggsOpened:FireClient(player, golems)
		for _, golem in golems do
			if golem.rarity == "Eternal" or golem.rarity == "Divine" or golem.variant == "Molten" then
				local about = PetModels.describe(golem.kind)
				local name = if about then about.name else golem.kind
				local what = if golem.variant == "Normal" then name else `{golem.variant} {name}`
				Net.Announce:FireAllClients(
					`{player.DisplayName} hatched a {what} from the {GolemEgg.NAME}!`,
					GOLEM_COLOR
				)
			end
		end
		return if #golems == 1 then `You opened a {GolemEgg.NAME}!` else `You opened {#golems} {GolemEgg.NAME}s!`
	elseif reward.kind == "OfflineTriple" then
		local message = OfflineService.Triple(player)
		pushState(player)
		return message
	elseif reward.kind == "SkipGrowth" then
		-- The egg the player asked to skip, or all of them (Grow All). If that egg is no longer growing (or the
		-- purchase arrives after a rejoin, with nothing remembered), every growing egg is finished instead.
		local target = skipTargets[player]
		skipTargets[player] = nil
		local count = if typeof(target) == "string" then InventoryService.FinishGrowing(player, target) else 0
		if count == 0 then
			count = InventoryService.FinishGrowing(player)
		end
		if count == 1 then
			return "Your egg is ready to open!"
		end
		return if count > 1 then `{count} eggs are ready to open!` else "Your eggs are ready to open!"
	elseif reward.kind == "Rewards" then
		local product = Rewards.ProductsById[reward.product]
		if product == nil or rewardHandlers == nil then
			error(`unknown reward product {reward.product}`)
		end
		return rewardHandlers.grant(player, product)
	end
	error(`unknown grant {reward.kind}`)
end

local function grantPass(player: Player, passId: string)
	local owned = ownedPasses[player]
	if owned == nil then
		return
	end
	owned[passId] = true
	if passId == DOUBLE_DOLLARS then
		InventoryService.SetIncomeMultiplier(player, DOUBLE_DOLLARS_MULTIPLIER)
	elseif passId == DOUBLE_SPEED then
		WalkSpeedService.SetSpeedPass(player, true)
	end
	pushState(player)
end

-- Roblox calls this for every developer product purchase, possibly more than once, possibly after the player
-- has left and rejoined another server.
local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local reward, itemId = Shop.rewardForProductId(receipt.ProductId)
	if reward == nil or itemId == nil then
		warn(`[ShopService] no shop item for developer product {receipt.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if DataService.WaitForData(player) == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Fetched again after the wait: never keep a data table across a yield.
	local data = DataService.GetData(player)
	if data == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = receipt.PurchaseId
	if table.find(data.PurchaseIds, purchaseId) == nil then
		local ok, result = pcall(grant, player, reward)
		if not ok then
			warn(`[ShopService] could not grant {itemId}: {result}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		while #data.PurchaseIds >= PURCHASE_ID_MEMORY do
			table.remove(data.PurchaseIds, 1)
		end
		table.insert(data.PurchaseIds, purchaseId)
		sendResult(player, itemId, true, result)
	end

	local saved = DataService.SaveAndWait(player, function(lastSaved)
		return lastSaved ~= nil
			and lastSaved.PurchaseIds ~= nil
			and table.find(lastSaved.PurchaseIds, purchaseId) ~= nil
	end)
	return if saved then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

----------------------------------------------------------------------------------------------------------------
-- Requests from players

-- Whether Roblox's rules forbid this player buying items with random contents (the Golem Egg), where they live. Asked
-- once a player; if Roblox cannot be asked (Studio, tests), they are not.
local randomItemsRestricted: { [Player]: boolean } = {}
local function paidRandomItemsRestricted(player: Player): boolean
	local known = randomItemsRestricted[player]
	if known ~= nil then
		return known
	end
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local restricted = ok and typeof(info) == "table" and info.ArePaidRandomItemsRestricted == true
	if ok then
		randomItemsRestricted[player] = restricted
	end
	return restricted
end

-- "Buy this with Robux": shows Roblox's prompt. Items without an ID yet are granted straight away in Studio
-- (so the shop can be tested) and refused in a live game.
local function onRequestPurchase(player: Player, itemId: unknown)
	if typeof(itemId) ~= "string" or throttled(player) then
		return
	end
	local data = DataService.GetData(player)
	if data == nil then
		return
	end

	local pass = Shop.PassesById[itemId]
	if pass then
		if (ownedPasses[player] or {})[pass.id] then
			sendResult(player, pass.id, false, "You already own this!")
		elseif pass.gamePassId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, pass.gamePassId)
		elseif RunService:IsStudio() then
			grantPass(player, pass.id)
			sendResult(player, pass.id, true, `{pass.title} unlocked! (Studio test purchase)`)
		else
			sendResult(player, pass.id, false, "This isn't for sale yet.")
		end
		return
	end

	local productId, reward
	if itemId == Shop.PEN_UPGRADE_ID then
		local next = Shop.PenLevels[data.PenLevel + 1]
		if next == nil then
			sendResult(player, itemId, false, "Your pen is already the biggest it can be!")
			return
		end
		productId, reward = next.productId, { kind = "PenLevel" }
	elseif itemId == Shop.STICK_UPGRADE_ID then
		local next = Shop.StickLevels[(data.StickLevel or 1) + 1]
		if next == nil then
			sendResult(player, itemId, false, "Your stick is as good as it gets!")
			return
		end
		productId, reward = next.productId, { kind = "StickLevel" }
	elseif itemId == Shop.STAMINA_DOUBLING_ID then
		local next = Shop.StaminaDoublings[data.StaminaMultiplier * 2]
		if next == nil then
			sendResult(player, itemId, false, "Your Max Stamina is already doubled all the way!")
			return
		end
		productId, reward = next.productId, { kind = "StaminaDoubling" }
	elseif Shop.PacksById[itemId] then
		local pack = Shop.PacksById[itemId]
		if Packs.owns(data, pack.id) then
			sendResult(player, itemId, false, `You already have the {pack.name}!`)
			return
		end
		productId, reward = pack.productId, { kind = "Pack", packId = pack.id }
	elseif GolemEgg.BundlesById[itemId] then
		local bundle = GolemEgg.BundlesById[itemId]
		local room = GolemEggs.room(data)
		if not GolemEgg.onSale(now()) then
			sendResult(player, itemId, false, `The {GolemEgg.NAME} has left the shop!`)
			return
		elseif paidRandomItemsRestricted(player) then
			sendResult(player, itemId, false, "Eggs with random pets can't be bought where you live.")
			return
		elseif room < bundle.count then
			local what = if bundle.count == 1 then `a {GolemEgg.PET_WORD}` else `{bundle.count} {GolemEgg.PETS_WORD}`
			sendResult(player, itemId, false, `You have too many pets! Sell some to make room for {what}.`)
			return
		end
		productId, reward = bundle.productId, { kind = "GolemEggs", count = bundle.count }
	elseif Rewards.ProductsById[itemId] then
		-- Lucky Wheel spins (random prizes, so refused where Roblox forbids buying random items) or playtime gifts.
		local product = Rewards.ProductsById[itemId]
		if product.spins and paidRandomItemsRestricted(player) then
			sendResult(player, itemId, false, "Wheel spins can't be bought where you live.")
			return
		end
		if rewardHandlers == nil then
			return
		end
		local ok, message = rewardHandlers.canBuy(player, product)
		if not ok then
			sendResult(player, itemId, false, message or "You can't buy this now.")
			return
		end
		productId, reward = product.productId, { kind = "Rewards", product = product.id }
	elseif itemId == Shop.OfflineTriple.id then
		if not OfflineService.CanTriple(player) then
			sendResult(player, itemId, false, "There's nothing to claim.")
			return
		end
		productId, reward = Shop.OfflineTriple.productId, { kind = "OfflineTriple" }
	elseif itemId == Shop.GROW_ALL_ID or string.sub(itemId, 1, #Shop.SKIP_PREFIX) == Shop.SKIP_PREFIX then
		-- Grow All, or Skip on one egg ("Skip:" and its uid): the price follows the time left, worked out here.
		local uid = if itemId == Shop.GROW_ALL_ID then nil else string.sub(itemId, #Shop.SKIP_PREFIX + 1)
		if uid and (#uid == 0 or #uid > 64) then
			return
		end
		local step = Shop.skipGrowthStep(InventoryService.GrowthLeft(player, uid))
		if step == nil then
			sendResult(player, itemId, false, if uid then "This egg is ready to open!" else "No eggs are growing.")
			return
		end
		skipTargets[player] = uid or false
		productId, reward = step.productId, { kind = "SkipGrowth" }
	else
		local product = Shop.ProductsById[itemId]
		if product == nil then
			return
		end
		productId, reward = product.productId, product.grant
	end

	if productId ~= 0 then
		MarketplaceService:PromptProductPurchase(player, productId)
	elseif RunService:IsStudio() then
		sendResult(player, itemId, true, grant(player, reward) .. " (Studio test purchase)")
	else
		sendResult(player, itemId, false, "This isn't for sale yet.")
	end
end

-- "Buy this with dollars": the next pen level (the same purchase as the green button at the front of the pen) or the
-- next tier of the training stick (the same as its sign's panel).
local function onBuyWithDollars(player: Player, itemId: unknown)
	if (itemId ~= Shop.PEN_UPGRADE_ID and itemId ~= Shop.STICK_UPGRADE_ID) or throttled(player) then
		return
	end
	if DataService.GetData(player) == nil then
		return
	end
	local ok, message
	if itemId == Shop.STICK_UPGRADE_ID then
		ok, message = TrainingService.UpgradeWithDollars(player)
	else
		ok, message = InventoryService.UpgradePen(player)
	end
	pushState(player)
	sendResult(player, itemId :: string, ok, message)
end

local function onGetShopState(player: Player)
	local state = stateOf(player)
	state.luck = luckBoosts
	return state
end

----------------------------------------------------------------------------------------------------------------
-- Players

local function checkPasses(player: Player)
	for _, pass in Shop.Passes do
		if pass.gamePassId ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.gamePassId)
			end)
			if ok and owns and ownedPasses[player] then
				grantPass(player, pass.id)
			end
		end
	end
end

local function onDataLoaded(player: Player, _data)
	ownedPasses[player] = {}
	pushState(player)
	checkPasses(player)
	-- Only now: the x2 Dollars pass doubles offline earnings too.
	OfflineService.Welcome(player)
end

local function onPassPurchaseFinished(player: Player, gamePassId: number, purchased: boolean)
	if not purchased then
		return
	end
	for _, pass in Shop.Passes do
		if pass.gamePassId ~= 0 and pass.gamePassId == gamePassId then
			grantPass(player, pass.id)
			sendResult(player, pass.id, true, `{pass.title} unlocked!`)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- For other services

function ShopService.OwnsPass(player: Player, passId: string): boolean
	local owned = ownedPasses[player]
	return owned ~= nil and owned[passId] == true
end

-- The luck boosts running in this server (Shared/LuckBoost).
function ShopService.GetLuckBoosts(): { LuckBoost.Boost }
	return luckBoosts
end

-- Sends a player their dollars, pen level and passes again, after something outside the shop changed them (the
-- admin panel).
function ShopService.RefreshPlayer(player: Player)
	pushState(player)
end

-- Starts a luck boost without a purchase (the admin panel, a reward), announced as coming from `by` (and its
-- `source`, such as "daily reward").
function ShopService.AddLuck(multiplier: number, duration: number, by: Player?, source: string?)
	addLuck(multiplier, duration, by, source)
end

-- RewardService's handlers for its Robux products (see RewardHandlers).
function ShopService.RegisterRewards(handlers: RewardHandlers)
	rewardHandlers = handlers
end

-- Whether Roblox's rules forbid this player buying random items where they live (the wheel's spins).
function ShopService.RandomItemsRestricted(player: Player): boolean
	return paidRandomItemsRestricted(player)
end

-- Ends every luck boost running now (the admin panel).
function ShopService.ClearLuck()
	table.clear(luckBoosts)
	applyLuck()
	Net.LuckChanged:FireAllClients(luckBoosts)
end

function ShopService.Init()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassPurchaseFinished)

	Net.RequestPurchase.OnServerEvent:Connect(onRequestPurchase)
	Net.BuyWithDollars.OnServerEvent:Connect(onBuyWithDollars)
	Net.GetShopState.OnServerInvoke = onGetShopState

	DataService.OnLoaded(onDataLoaded)
	Players.PlayerRemoving:Connect(function(player)
		ownedPasses[player] = nil
		lastRequestAt[player] = nil
		skipTargets[player] = nil
		randomItemsRestricted[player] = nil
	end)
end

function ShopService.Start()
	-- Ends boosts on time; the next strongest boost (if any) takes over.
	while true do
		task.wait(1)
		local before = #luckBoosts
		LuckBoost.prune(luckBoosts, now())
		applyLuck()
		if #luckBoosts ~= before then
			Net.LuckChanged:FireAllClients(luckBoosts)
		end
	end
end

return ShopService
