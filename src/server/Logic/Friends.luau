--!strict
-- Friend Boost (decided 2 Dec 2026, from the owner's reference): each of a player's Roblox friends in the same server
-- adds Tuning.FRIEND_BOOST_PER_FRIEND to what their pen earns, counting up to Tuning.FRIEND_BOOST_MAX_FRIENDS friends.
--
-- Like the other rules in Logic/, this works on plain values with no players or remotes, so it is covered by tests
-- outside Studio. FriendService asks Roblox who is friends with whom and keeps a Friends.tracker() up to date.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local Tuning = require(Shared.Config.Tuning)

local Friends = {}

-- What `count` friends in the server add to the pen's earnings, as a fraction (0.3 for +30%).
function Friends.boost(count: number): number
	local counted = math.clamp(math.floor(count), 0, Tuning.FRIEND_BOOST_MAX_FRIENDS)
	return counted * Tuning.FRIEND_BOOST_PER_FRIEND
end

-- The same boost as a whole percentage, as the HUD shows it ("Friend Boost: 30%").
function Friends.percent(count: number): number
	return math.round(Friends.boost(count) * 100)
end

-- What multiplies a player's pen earnings, with `count` friends in the server: 1.3 for +30%.
function Friends.multiplier(count: number): number
	return 1 + Friends.boost(count)
end

export type Tracker = {
	-- Records that two players (by user id) are friends.
	add: (self: Tracker, a: number, b: number) -> (),
	-- Forgets a player who left. Returns the user ids of the friends they had in the server.
	remove: (self: Tracker, userId: number) -> { number },
	-- How many friends the player has in the server.
	count: (self: Tracker, userId: number) -> number,
	-- Whether two players are friends, as far as the tracker knows.
	areFriends: (self: Tracker, a: number, b: number) -> boolean,
	pairs: { [number]: { [number]: true } },
}

local function add(self: Tracker, a: number, b: number)
	if a == b then
		return
	end
	self.pairs[a] = self.pairs[a] or {}
	self.pairs[b] = self.pairs[b] or {}
	self.pairs[a][b] = true
	self.pairs[b][a] = true
end

local function remove(self: Tracker, userId: number): { number }
	local friends = {}
	for other in self.pairs[userId] or {} do
		table.insert(friends, other)
		local theirs = self.pairs[other]
		if theirs then
			theirs[userId] = nil
		end
	end
	self.pairs[userId] = nil
	table.sort(friends)
	return friends
end

local function count(self: Tracker, userId: number): number
	local total = 0
	for _ in self.pairs[userId] or {} do
		total += 1
	end
	return total
end

local function areFriends(self: Tracker, a: number, b: number): boolean
	local mine = self.pairs[a]
	return mine ~= nil and mine[b] == true
end

-- Who is friends with whom among the players in one server.
function Friends.tracker(): Tracker
	return {
		add = add,
		remove = remove,
		count = count,
		areFriends = areFriends,
		pairs = {},
	}
end

return Friends
