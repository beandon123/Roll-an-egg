-- Offline earnings (decided; the rules are in Logic/Offline): coming back, a player gets the dollars their pen would
-- have earned in their first hour away, shown in a "Welcome Back!" popup on their device, with "Claim!" (x1) and
-- "Claim x3" (Robux; ShopService sells it and calls Triple when it is bought).
--
-- ShopService calls Welcome once a player's game passes are known, because the x2 Dollars pass doubles what the pen
-- earns, offline too. Until then the time they were last seen is left alone; from then on it is kept up to date
-- while they play, and set one last time as they leave, when anything they did not claim is paid at x1.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local NumberFormat = require(Shared.NumberFormat)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local Offline = require(script.Parent.Parent.Logic.Offline)

-- How often the time each player was last seen is saved, in seconds (so a server that crashes loses little).
local SEEN_EVERY = 10
-- Fewest seconds between two claims from one player.
local REQUEST_COOLDOWN = 0.5

local GOOD = { 120, 230, 120 }

local OfflineService = {}

-- Players whose offline earnings have been worked out this visit.
local welcomed: { [Player]: boolean } = {}
local lastRequestAt: { [Player]: number } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

-- Shows the player their earnings, or closes the popup (nil).
local function show(player: Player, amount: number?, away: number?)
	if amount then
		Net.OfflineEarnings:FireClient(player, { amount = amount, away = away or 0 })
	else
		Net.OfflineEarnings:FireClient(player, nil)
	end
end

-- Works out what the player's pen earned while they were away and shows them the popup if it is anything. Pays
-- anything left from their last visit first. Runs once per visit.
function OfflineService.Welcome(player: Player)
	if welcomed[player] then
		return
	end
	local data = DataService.GetData(player)
	if data == nil then
		return
	end
	welcomed[player] = true
	local leftOver = Offline.unpaid(data)
	local amount, away = Offline.welcome(data, InventoryService.GetAwayIncome(player), now())
	if leftOver > 0 then
		InventoryService.RefreshDollars(player)
	end
	if amount > 0 then
		show(player, amount, away)
	end
end

-- Whether "Claim x3" would add anything for the player now.
function OfflineService.CanTriple(player: Player): boolean
	local data = DataService.GetData(player)
	return data ~= nil and Offline.canTriple(data)
end

-- "Claim x3" was bought: pays the player's offline earnings three times over. Returns the message to show them.
-- Must not yield (ShopService grants purchases with it).
function OfflineService.Triple(player: Player): string
	local data = DataService.GetData(player)
	if data == nil then
		error("data not loaded")
	end
	local added = Offline.triple(data)
	InventoryService.RefreshDollars(player)
	show(player, nil)
	return `+{money(added)}! Offline earnings x3`
end

-- For the admin panel: as if the player had just come back after `seconds` away. Returns what their pen earned.
function OfflineService.PretendAway(player: Player, seconds: number): number
	local data = DataService.GetData(player)
	if data == nil then
		return 0
	end
	Offline.bank(data)
	data.LastSeen = now() - seconds
	welcomed[player] = nil
	OfflineService.Welcome(player)
	return Offline.unpaid(data)
end

-- "Claim!" (or closing the popup): takes the earnings at x1.
local function onClaim(player: Player)
	local clock = os.clock()
	if clock - (lastRequestAt[player] or -math.huge) < REQUEST_COOLDOWN then
		return
	end
	lastRequestAt[player] = clock
	local data = DataService.GetData(player)
	if data == nil then
		return
	end
	local added = Offline.claim(data, 1)
	show(player, nil)
	if added > 0 then
		InventoryService.RefreshDollars(player)
		Net.Notice:FireClient(player, `+{money(added)} from your pets while you were away!`, GOOD)
	end
end

function OfflineService.Init()
	Net.ClaimOffline.OnServerEvent:Connect(onClaim)
	DataService.OnReleasing(function(player)
		local data = DataService.GetData(player)
		if data and welcomed[player] then
			-- Never lost: anything not claimed is paid now.
			Offline.bank(data)
			Offline.seen(data, now())
		end
		welcomed[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequestAt[player] = nil
	end)
end

function OfflineService.Start()
	while true do
		task.wait(SEEN_EVERY)
		local time = now()
		for player in welcomed do
			local data = DataService.GetData(player)
			if data then
				Offline.seen(data, time)
			end
		end
	end
end

return OfflineService
