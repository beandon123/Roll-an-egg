-- What the reward panels and tiles show (Ui/RewardPanels): the daily rewards, playtime gifts, Lucky Wheel and personal
-- boosts, as the server last sent them (Logic/Rewards.state), and a clock that ticks once a second.
--
-- Kept in a small Fusion scope of its own, apart from UiState's big one: everything here is read once a second, and
-- Fusion checks both scopes on every read (see Ui/GolemEggCard).

local Load = require(script.Parent.Parent.Load)
local Rewards = Load.shared("Config", "Rewards")

local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local scope = Fusion.scoped(Fusion)

local RewardsState = {
	scope = scope,
	-- The server's state, or nil until it arrives; and the server time it was worked out at (its `now`).
	state = scope:Value(nil :: any),
	-- The server time, in whole seconds, once a second (RewardController).
	clock = scope:Value(0),
	-- The animation clock (os.clock()), moved every frame only while a reward panel or the pop-up is open
	-- (RewardController): the panels' rays, pulses, bobbing and blinking bulbs follow it.
	time = scope:Value(0),
	-- The wheel on screen: the angle it is drawn at (degrees, clockwise; RewardController turns it frame by frame
	-- while it spins; it starts with the first slice, the drake's egg, under the pointer) and whether it is spinning.
	wheelAngle = scope:Value(-180 / #Rewards.WHEEL),
	spinning = scope:Value(false),
	-- A reward just won, shown in a pop-up over everything: { heading, prizes = { Prize } }, or nil.
	won = scope:Value(nil :: any),
	-- What the buttons do; RewardController fills these in.
	actions = {
		claimDaily = function() end,
		claimGift = function(_index: number) end,
		spin = function() end,
		buy = function(_productId: string) end,
	},
}

-- Seconds played towards today's gifts, now.
RewardsState.played = scope:Computed(function(use)
	local state = use(RewardsState.state)
	if state == nil then
		return 0
	end
	local played = state.playtime.played
	if state.playtime.counting then
		played += math.max(0, use(RewardsState.clock) - state.now)
	end
	return played
end)

-- Each gift's state, in order: "Claimed", "Ready" or "Locked" (as Logic/Rewards.gifts).
RewardsState.gifts = scope:Computed(function(use)
	local state = use(RewardsState.state)
	local played = use(RewardsState.played)
	local list = {}
	for index in Rewards.GIFTS do
		if state and table.find(state.playtime.claimed, index) then
			list[index] = "Claimed"
		elseif state and played >= index * Rewards.GIFT_EVERY then
			list[index] = "Ready"
		else
			list[index] = "Locked"
		end
	end
	return list
end)

-- How many gifts are ready to claim, and how many are still locked.
RewardsState.giftsReady = scope:Computed(function(use)
	local count = 0
	for _, state in use(RewardsState.gifts) do
		if state == "Ready" then
			count += 1
		end
	end
	return count
end)
RewardsState.giftsLocked = scope:Computed(function(use)
	local count = 0
	for _, state in use(RewardsState.gifts) do
		if state == "Locked" then
			count += 1
		end
	end
	return count
end)

-- Seconds until the next locked gift is ready, or nil when none is locked.
RewardsState.nextGiftIn = scope:Computed(function(use)
	local played = use(RewardsState.played)
	for index, state in use(RewardsState.gifts) do
		if state == "Locked" then
			return index * Rewards.GIFT_EVERY - played
		end
	end
	return nil
end)

-- Whether today's daily reward is waiting, and the seconds until the next day starts.
RewardsState.dailyReady = scope:Computed(function(use)
	local state = use(RewardsState.state)
	return state ~= nil and state.daily.ready
end)
RewardsState.newDayIn = scope:Computed(function(use)
	local state = use(RewardsState.state)
	if state == nil then
		return 0
	end
	return math.max(0, state.nextDayAt - use(RewardsState.clock))
end)

-- Spins of the wheel the player has now: today's free ones and the ones held.
RewardsState.freeSpins = scope:Computed(function(use)
	local state = use(RewardsState.state)
	return if state then state.wheel.free else 0
end)
RewardsState.spins = scope:Computed(function(use)
	local state = use(RewardsState.state)
	return if state then state.wheel.free + state.wheel.spins else 0
end)

-- The boosts running, each with the seconds it has left: { kind, multiplier, left }.
RewardsState.boosts = scope:Computed(function(use)
	local state = use(RewardsState.state)
	local list = {}
	if state then
		local clock = use(RewardsState.clock)
		for _, boost in state.boosts do
			local left = boost.endsAt - clock
			if left > 0 then
				table.insert(list, { kind = boost.kind, multiplier = boost.multiplier, left = left })
			end
		end
	end
	return list
end)

return RewardsState
