-- Connects the Index (the collection book, Shared/Collection) to players: tells a player's device which pets they have
-- found and which rewards they have claimed, and claims rewards when asked (Logic/Index). Clients only name the reward
-- they want ("pet:Fox", "page:Forest" or "All"); the server decides whether it is ready and what it pays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)

local Index = require(script.Parent.Parent.Logic.Index)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local RunwayService = require(script.Parent.RunwayService)

-- Fewest seconds between two claims from one player, and the longest key accepted.
local REQUEST_COOLDOWN = 0.25
local MAX_KEY_LENGTH = 80

local IndexService = {}

local lastRequestAt: { [Player]: number } = {}

local function onGetIndex(player: Player)
	local data = DataService.GetData(player)
	return if data then Index.state(data) else nil
end

local function onClaimIndex(player: Player, key: unknown)
	if typeof(key) ~= "string" or #key == 0 or #key > MAX_KEY_LENGTH then
		return false, nil, nil
	end
	local time = os.clock()
	if time - (lastRequestAt[player] or -math.huge) < REQUEST_COOLDOWN then
		return false, nil, nil
	end
	lastRequestAt[player] = time
	local data = DataService.GetData(player)
	if data == nil then
		return false, nil, nil
	end
	local paid = Index.claim(data, key)
	if paid.count > 0 then
		InventoryService.RefreshDollars(player)
		RunwayService.RefreshMaxStamina(player)
	end
	return paid.count > 0, paid, Index.state(data)
end

-- Rides with a zone saddle the player owns (or none for ""), which sets their Max Stamina boost. The saddle goes on
-- their pet the next time they call it.
local function onEquipSaddle(player: Player, id: unknown)
	if typeof(id) ~= "string" or #id > MAX_KEY_LENGTH then
		return false, nil
	end
	local time = os.clock()
	if time - (lastRequestAt[player] or -math.huge) < REQUEST_COOLDOWN then
		return false, nil
	end
	lastRequestAt[player] = time
	local data = DataService.GetData(player)
	if data == nil then
		return false, nil
	end
	local ok = Index.equipSaddle(data, id)
	if ok then
		RunwayService.RefreshMaxStamina(player)
	end
	return ok, Index.state(data)
end

function IndexService.Init()
	Net.GetIndex.OnServerInvoke = onGetIndex
	Net.ClaimIndex.OnServerInvoke = onClaimIndex
	Net.EquipSaddle.OnServerInvoke = onEquipSaddle
	Players.PlayerRemoving:Connect(function(player)
		lastRequestAt[player] = nil
	end)
end

return IndexService
