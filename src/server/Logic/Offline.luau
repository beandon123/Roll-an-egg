--!strict
-- Offline earnings (decided): coming back to the game, a player gets the dollars their pen would have earned in their
-- first hour away (Tuning.OFFLINE_CAP), and nothing for any time beyond that hour. A "Welcome Back!" popup shows it,
-- with "Claim!" to take it and "Claim x3" (Robux) to take three times as much. Eggs keep growing the whole time
-- anyway (hatching is worked out from timestamps; see Logic/Hatchery).
--
-- Saved data keeps when the player was last in a server (LastSeen, server time, kept up to date while they play) and
-- their latest earnings (Offline: { amount, given, away }): what they earned, how much of it has been paid so far,
-- and how long they were away. Earnings are never lost: whatever is still unpaid when the player leaves, or comes
-- back again, is paid then at x1.
--
-- Like the other rules in Logic/, this works on plain saved-data tables with no players or remotes, so it is covered
-- by tests outside Studio. OfflineService feeds it the clock and the pen's income, and tells the player's device.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local Tuning = require(Shared.Config.Tuning)

export type Record = { amount: number, given: number, away: number }

local Offline = {}

local function record(data): Record
	local current = data.Offline
	if typeof(current) ~= "table" then
		current = { amount = 0, given = 0, away = 0 }
		data.Offline = current
	end
	current.amount = math.max(0, tonumber(current.amount) or 0)
	current.given = math.max(0, tonumber(current.given) or 0)
	current.away = math.max(0, tonumber(current.away) or 0)
	return current
end

-- Seconds since the player was last in a server: 0 for a player never seen before (or a clock that went backwards).
function Offline.awayFor(data, now: number): number
	local lastSeen = tonumber(data.LastSeen) or 0
	if lastSeen <= 0 then
		return 0
	end
	return math.max(0, now - lastSeen)
end

-- The dollars a pen earning `income` a second makes over `away` seconds: only the first OFFLINE_CAP seconds count.
function Offline.earnings(income: number, away: number): number
	if income <= 0 or away <= 0 then
		return 0
	end
	return math.floor(income * math.min(away, Tuning.OFFLINE_CAP))
end

-- Marks the player as still here (kept up to date while they play, and as they leave).
function Offline.seen(data, now: number)
	data.LastSeen = now
end

-- Dollars of the latest earnings not paid yet (at x1).
function Offline.unpaid(data): number
	local current = record(data)
	return math.max(0, current.amount - current.given)
end

-- Pays the player their latest earnings `times` over, less what has been paid already. Returns the dollars added.
function Offline.claim(data, times: number): number
	local current = record(data)
	local add = math.max(0, current.amount * times - current.given)
	current.given += add
	data.Dollars += add
	return add
end

-- Pays whatever is left of the latest earnings at x1 (the player left, or came back again, without claiming). Returns
-- the dollars added.
function Offline.bank(data): number
	return Offline.claim(data, 1)
end

-- The player has just come back, with a pen earning `income` a second: pays anything left from last time, works out
-- what the pen earned while they were away, and marks them as here. Returns the new earnings (0 when there are none:
-- away less than OFFLINE_MIN_AWAY, which is 0 so every login counts, or a pen that earns nothing) and how long they
-- were away.
-- With no new earnings the last record is kept (fully paid), so a "Claim x3" bought just before leaving that only
-- arrives now still has something to triple.
function Offline.welcome(data, income: number, now: number): (number, number)
	Offline.bank(data)
	local away = Offline.awayFor(data, now)
	Offline.seen(data, now)
	if away < Tuning.OFFLINE_MIN_AWAY then
		return 0, away
	end
	local amount = Offline.earnings(income, away)
	if amount <= 0 then
		return 0, away
	end
	data.Offline = { amount = amount, given = 0, away = away }
	return amount, away
end

-- Whether "Claim x3" would add anything: there are earnings, and they have not been tripled yet.
function Offline.canTriple(data): boolean
	local current = record(data)
	return current.amount > 0 and current.given < current.amount * Tuning.OFFLINE_CLAIM_MULTIPLIER
end

-- "Claim x3" was bought: pays the latest earnings OFFLINE_CLAIM_MULTIPLIER times over, less what has been paid
-- already (so claiming at x1 first and then buying it still comes to x3). A second purchase for the same earnings
-- (which the server never offers, but a purchase must always give something) pays the extra again. Returns the
-- dollars added.
function Offline.triple(data): number
	local current = record(data)
	local times = Tuning.OFFLINE_CLAIM_MULTIPLIER
	local add = math.max(0, current.amount * times - current.given)
	if add <= 0 then
		add = current.amount * (times - 1)
	end
	current.given += add
	data.Dollars += add
	return add
end

return Offline
