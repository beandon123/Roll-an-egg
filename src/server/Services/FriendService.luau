-- Friend Boost (decided 2 Dec 2026, from the owner's reference: "Friend Boost: 0%" in the HUD, with a "+" to invite
-- friends). Each of a player's Roblox friends in the same server adds to what their pen earns (Logic/Friends,
-- Tuning.FRIEND_BOOST_*): +10% a friend, up to +50% (proposed).
--
-- As a player joins, the server asks Roblox whether they are friends with each player already here (Player:IsFriendsWith,
-- which waits on Roblox's web servers, so each question runs on its own thread and a failure counts as "not friends").
-- The boost goes to InventoryService, which multiplies the pen's earnings by it, and to the player's "FriendBoost"
-- attribute (a whole percentage), which the HUD shows. Only the server sets it; nothing comes from a client. Both
-- friends get a message when the other joins.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)

local InventoryService = require(script.Parent.InventoryService)
local Friends = require(script.Parent.Parent.Logic.Friends)

local FriendService = {}

-- The Player attribute the HUD reads: the boost as a whole percentage (0, 10 ... 50).
FriendService.ATTRIBUTE = "FriendBoost"

local GOOD = { 120, 230, 120 }

local tracker = Friends.tracker()

-- Brings a player's boost up to date: their attribute and what their pen earns.
local function refresh(player: Player)
	if player.Parent == nil then
		return
	end
	local count = tracker:count(player.UserId)
	player:SetAttribute(FriendService.ATTRIBUTE, Friends.percent(count))
	InventoryService.SetFriendMultiplier(player, Friends.multiplier(count))
end

local function areFriends(player: Player, other: Player): boolean
	local ok, result = pcall(function()
		return player:IsFriendsWith(other.UserId)
	end)
	return ok and result == true
end

local function welcomeFriend(player: Player, friend: Player)
	local percent = Friends.percent(tracker:count(player.UserId))
	Net.Notice:FireClient(player, `Your friend {friend.DisplayName} is here! Friend Boost: {percent}%`, GOOD)
end

local function onPlayerAdded(player: Player)
	refresh(player)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			task.spawn(function()
				if not areFriends(player, other) then
					return
				end
				-- Either may have left while Roblox answered, or the pair been counted already.
				if player.Parent == nil or other.Parent == nil or tracker:areFriends(player.UserId, other.UserId) then
					return
				end
				tracker:add(player.UserId, other.UserId)
				refresh(player)
				refresh(other)
				welcomeFriend(player, other)
				welcomeFriend(other, player)
			end)
		end
	end
end

local function onPlayerRemoving(player: Player)
	for _, userId in tracker:remove(player.UserId) do
		local friend = Players:GetPlayerByUserId(userId)
		if friend then
			refresh(friend)
		end
	end
end

-- How many friends a player has in the server, as far as the server knows (for tests and the admin panel).
function FriendService.FriendCount(player: Player): number
	return tracker:count(player.UserId)
end

function FriendService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

function FriendService.Start()
	-- Players who joined before this service was listening.
	for _, player in Players:GetPlayers() do
		if player:GetAttribute(FriendService.ATTRIBUTE) == nil then
			onPlayerAdded(player)
		end
	end
end

return FriendService
