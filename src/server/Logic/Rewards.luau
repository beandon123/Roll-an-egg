--!strict
-- The rules for the three reward systems (Config/Rewards): the daily rewards' 7-day loop, the playtime gifts, the
-- Lucky Wheel, and the personal boosts their prizes give.
--
-- Like the other rules in Logic/, this works on a player's saved data with no players, parts or remotes, so it is
-- covered by tests outside Studio. RewardService runs it against the clock, and pays out what it can't (server luck).
--
-- Saved data (DataService's TEMPLATE):
--     Daily     { claims, lastDay }: daily rewards claimed in all, and the day (Rewards.DAY_LENGTH since 1970) of the
--               last one. The next is day claims % 7 + 1, whatever days were missed.
--     Playtime  { day, played, claimed }: the day the gifts are counting for, seconds played that day before this
--               session, and the gifts claimed (their numbers).
--     Wheel     { freeDay, freeUsed, spins }: the day free spins were last used and how many, and spins held (bought
--               or won).
--     Boosts    { { kind, multiplier, endsAt, left? } }: personal boosts. While the player is away each keeps the
--               seconds it has `left` (endsAt is 0 then), and starts again where it stopped when they come back.
-- And on each egg growing in the pen (Logic/Hatchery's Incubating), `speed`: the Hatch boost running for it
-- (Shared/HatchMath), until it changes or ends, when its extra growth is banked into the egg's `bonus`.
--
-- Times are server times (seconds since 1970), so every timer is a timestamp and survives restarts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HatchMath = require(Shared.HatchMath)
local Rewards = require(Shared.Config.Rewards)
local Weight = require(Shared.Weight)
local Zones = require(Shared.Config.Zones)

local Hatchery = require(script.Parent.Hatchery)
local Revives = require(script.Parent.Revives)

export type Boost = { kind: string, multiplier: number, endsAt: number, left: number? }

-- What paying out a list of prizes did, for RewardService to finish off and tell the player.
export type Payout = {
	dollars: number,
	-- Server luck to start (RewardService hands it to ShopService).
	luck: { { multiplier: number, duration: number } },
	-- Whether a boost started or got longer.
	boosts: boolean,
	revives: number,
	spins: number,
	-- The egg of the wheel's pet, if won (a magma egg if its `variant` is "Molten").
	egg: Hatchery.EggItem?,
}

local RewardRules = {}

----------------------------------------------------------------------------------------------------------------
-- Days

-- The day `now` falls on: whole days since 1 Jan 1970 UTC.
function RewardRules.dayOf(now: number): number
	return math.floor(now / Rewards.DAY_LENGTH)
end

-- When the next day starts (midnight UTC).
function RewardRules.nextDayAt(now: number): number
	return (RewardRules.dayOf(now) + 1) * Rewards.DAY_LENGTH
end

local function daily(data)
	if typeof(data.Daily) ~= "table" then
		data.Daily = { claims = 0, lastDay = -1 }
	end
	data.Daily.claims = math.max(0, math.floor(tonumber(data.Daily.claims) or 0))
	data.Daily.lastDay = tonumber(data.Daily.lastDay) or -1
	return data.Daily
end

----------------------------------------------------------------------------------------------------------------
-- Daily rewards

-- The day of the loop the player's next daily reward is (1 to 7).
function RewardRules.dailyIndex(data): number
	return daily(data).claims % #Rewards.DAILY + 1
end

-- Whether the player can claim a daily reward now: once a day.
function RewardRules.canClaimDaily(data, now: number): boolean
	return daily(data).lastDay < RewardRules.dayOf(now)
end

-- Claims today's daily reward. Returns which day of the loop it was (pay its prizes with RewardRules.pay), or nil and
-- "Claimed" when today's is already taken.
function RewardRules.claimDaily(data, now: number): (number?, string?)
	if not RewardRules.canClaimDaily(data, now) then
		return nil, "Claimed"
	end
	local index = RewardRules.dailyIndex(data)
	local state = daily(data)
	state.claims += 1
	state.lastDay = RewardRules.dayOf(now)
	return index, nil
end

----------------------------------------------------------------------------------------------------------------
-- Playtime gifts

local function playtime(data)
	if typeof(data.Playtime) ~= "table" then
		data.Playtime = { day = -1, played = 0, claimed = {} }
	end
	local state = data.Playtime
	state.day = tonumber(state.day) or -1
	state.played = math.max(0, tonumber(state.played) or 0)
	if typeof(state.claimed) ~= "table" then
		state.claimed = {}
	end
	return state
end

-- A session is starting (the player has joined): the gifts start again on the first session of a new day, and never
-- in the middle of one. Returns the time to count this session's play from.
function RewardRules.startSession(data, now: number): number
	local state = playtime(data)
	local today = RewardRules.dayOf(now)
	if state.day ~= today then
		state.day = today
		state.played = 0
		state.claimed = {}
	end
	return now
end

-- Seconds played towards the gifts: before this session, and in it since `since` (RewardRules.startSession).
function RewardRules.played(data, since: number?, now: number): number
	return playtime(data).played + (if since then math.max(0, now - since) else 0)
end

-- Saves the play since `since` (the player is leaving). Returns the new time to count from, `now`.
function RewardRules.bankPlaytime(data, since: number, now: number): number
	playtime(data).played += math.max(0, now - since)
	return now
end

-- Seconds of play gift `index` needs.
function RewardRules.giftAt(index: number): number
	return index * Rewards.GIFT_EVERY
end

function RewardRules.giftClaimed(data, index: number): boolean
	return table.find(playtime(data).claimed, index) ~= nil
end

-- Each gift's state, in order: "Claimed", "Ready" or "Locked", after `played` seconds of play.
function RewardRules.gifts(data, played: number): { string }
	local list = {}
	for index in Rewards.GIFTS do
		if RewardRules.giftClaimed(data, index) then
			list[index] = "Claimed"
		elseif played >= RewardRules.giftAt(index) then
			list[index] = "Ready"
		else
			list[index] = "Locked"
		end
	end
	return list
end

-- How many gifts are ready to claim.
function RewardRules.giftsReady(data, played: number): number
	local count = 0
	for _, state in RewardRules.gifts(data, played) do
		if state == "Ready" then
			count += 1
		end
	end
	return count
end

-- How many gifts are still locked.
function RewardRules.giftsLocked(data, played: number): number
	local count = 0
	for _, state in RewardRules.gifts(data, played) do
		if state == "Locked" then
			count += 1
		end
	end
	return count
end

-- Claims gift `index`. Returns true, or false and why not: "NoGift", "Claimed" or "Locked".
function RewardRules.claimGift(data, index: number, played: number): (boolean, string?)
	if typeof(index) ~= "number" or Rewards.GIFTS[index] == nil then
		return false, "NoGift"
	end
	local state = RewardRules.gifts(data, played)[index]
	if state ~= "Ready" then
		return false, state
	end
	table.insert(playtime(data).claimed, index)
	return true, nil
end

-- Unlocks gifts at once (bought with Robux): the next locked one ("Next") or every one ("All"), by counting the play
-- they still need as played. Returns how many it unlocked.
function RewardRules.unlockGifts(data, played: number, which: string): number
	local locked = RewardRules.giftsLocked(data, played)
	if locked == 0 then
		return 0
	end
	local count = if which == "All" then locked else 1
	local target = RewardRules.giftAt(#Rewards.GIFTS - locked + count)
	playtime(data).played += math.max(0, target - played)
	return count
end

-- Seconds of play until the next locked gift is ready, or nil when none is locked.
function RewardRules.nextGiftIn(data, played: number): number?
	for index, state in RewardRules.gifts(data, played) do
		if state == "Locked" then
			return RewardRules.giftAt(index) - played
		end
	end
	return nil
end

----------------------------------------------------------------------------------------------------------------
-- The Lucky Wheel

local function wheel(data)
	if typeof(data.Wheel) ~= "table" then
		data.Wheel = { freeDay = -1, freeUsed = 0, spins = 0 }
	end
	local state = data.Wheel
	state.freeDay = tonumber(state.freeDay) or -1
	state.freeUsed = math.max(0, math.floor(tonumber(state.freeUsed) or 0))
	state.spins = math.max(0, math.floor(tonumber(state.spins) or 0))
	return state
end

-- Free spins left today.
function RewardRules.freeSpins(data, now: number): number
	local state = wheel(data)
	if state.freeDay ~= RewardRules.dayOf(now) then
		return Rewards.FREE_SPINS
	end
	return math.max(0, Rewards.FREE_SPINS - state.freeUsed)
end

-- Spins held (bought or won), apart from today's free ones.
function RewardRules.spins(data): number
	return wheel(data).spins
end

function RewardRules.addSpins(data, amount: number)
	local state = wheel(data)
	state.spins += math.max(0, math.floor(amount))
end

-- Spins the wheel, using a free spin first. `random01` picks the slice. Returns the slice it landed on (pay its prize
-- with RewardRules.pay), or nil and "NoSpins".
function RewardRules.spin(data, now: number, random01: number): (number?, string?)
	local state = wheel(data)
	if RewardRules.freeSpins(data, now) > 0 then
		local today = RewardRules.dayOf(now)
		if state.freeDay ~= today then
			state.freeDay = today
			state.freeUsed = 0
		end
		state.freeUsed += 1
	elseif state.spins > 0 then
		state.spins -= 1
	else
		return nil, "NoSpins"
	end
	return Rewards.wheelSlice(random01), nil
end

----------------------------------------------------------------------------------------------------------------
-- Personal boosts

local function boosts(data): { Boost }
	if typeof(data.Boosts) ~= "table" then
		data.Boosts = {}
	end
	return data.Boosts
end

-- Adds `duration` seconds of a boost. One already running at that multiplier gets the time on top.
function RewardRules.addBoost(data, kind: string, multiplier: number, duration: number, now: number)
	RewardRules.pruneBoosts(data, now)
	for _, boost in boosts(data) do
		if boost.kind == kind and boost.multiplier == multiplier and boost.left == nil then
			boost.endsAt += duration
			return
		end
	end
	table.insert(boosts(data), { kind = kind, multiplier = multiplier, endsAt = now + duration })
end

-- The multiplier of a kind of boost in effect now (1 when none is running) and when it ends: the strongest running.
function RewardRules.boost(data, kind: string, now: number): (number, number?)
	local best, endsAt = 1, nil
	for _, boost in boosts(data) do
		if boost.kind == kind and boost.left == nil and boost.endsAt > now and boost.multiplier > best then
			best, endsAt = boost.multiplier, boost.endsAt
		end
	end
	return best, endsAt
end

-- Removes boosts that have run out. Returns whether any did.
function RewardRules.pruneBoosts(data, now: number): boolean
	local list = boosts(data)
	local removed = false
	for index = #list, 1, -1 do
		local boost = list[index]
		if boost.left == nil and boost.endsAt <= now then
			table.remove(list, index)
			removed = true
		end
	end
	return removed
end

-- Stops every boost's clock (the player is leaving): each keeps the time it has left.
function RewardRules.pauseBoosts(data, now: number)
	RewardRules.pruneBoosts(data, now)
	for _, boost in boosts(data) do
		if boost.left == nil then
			boost.left = boost.endsAt - now
			boost.endsAt = 0
		end
	end
end

-- Starts every stopped boost's clock again (the player has come back).
function RewardRules.resumeBoosts(data, now: number)
	for _, boost in boosts(data) do
		if boost.left then
			boost.endsAt = now + math.max(0, boost.left)
			boost.left = nil
		end
	end
	RewardRules.pruneBoosts(data, now)
end

-- The boosts in effect now, one a kind (the strongest), for the player's device: { kind, multiplier, endsAt }.
function RewardRules.activeBoosts(data, now: number): { { kind: string, multiplier: number, endsAt: number } }
	local list = {}
	for _, kind in Rewards.BOOST_KINDS do
		local multiplier, endsAt = RewardRules.boost(data, kind, now)
		if multiplier > 1 and endsAt then
			table.insert(list, { kind = kind, multiplier = multiplier, endsAt = endsAt })
		end
	end
	return list
end

-- Puts the Hatch boost on every egg growing in the pen: an egg whose boost has changed or ended has the extra growth
-- it got banked into its `bonus` first (Shared/HatchMath.speedBonus), so nothing is counted twice or lost. Returns
-- whether any egg changed.
function RewardRules.syncHatch(data, now: number): boolean
	local rate, endsAt = RewardRules.boost(data, "Hatch", now)
	local wanted = rate > 1 and endsAt ~= nil
	local changed = false
	for _, entry in data.Hatching or {} do
		local speed = entry.speed
		if speed and (not wanted or speed.rate ~= rate or speed.to ~= endsAt) then
			entry.bonus = (entry.bonus or 0) + HatchMath.speedBonus(entry, now)
			entry.speed = nil
			speed = nil
			changed = true
		end
		if speed == nil and wanted then
			entry.speed = { rate = rate, from = now, to = endsAt :: number }
			changed = true
		end
	end
	return changed
end

----------------------------------------------------------------------------------------------------------------
-- Paying out

-- Dollars an Income prize of `minutes` pays a player whose pen earns `perSecond` (at least Rewards.MIN_INCOME).
function RewardRules.incomeAmount(perSecond: number, minutes: number): number
	return math.floor(math.max(perSecond, Rewards.MIN_INCOME) * minutes * 60)
end

-- The zone the egg of the wheel's pet counts as, for every player: Rewards.WHEEL_PET.zone (the last zone, so far).
function RewardRules.wheelPetZone(): number
	for id, zone in Zones.List do
		if zone.key == Rewards.WHEEL_PET.zone then
			return id
		end
	end
	return #Zones.List
end

-- Puts an egg of the wheel's pet into the player's eggs, as one claimed at `now`: of the zone it counts as
-- (wheelPetZone), weighing `kg`, and a magma egg, whose pet hatches Molten, if `magma`. Returns it.
function RewardRules.giveWheelEgg(data, kg: number, magma: boolean, now: number, uid: string): Hatchery.EggItem
	local egg: Hatchery.EggItem = {
		uid = uid,
		zone = RewardRules.wheelPetZone(),
		rarity = Rewards.WHEEL_PET.rarity,
		kind = Rewards.WHEEL_PET.egg,
		kg = Weight.clean(kg),
		claimedAt = now,
		variant = if magma then "Molten" else nil,
	}
	data.Eggs = data.Eggs or {}
	table.insert(data.Eggs, egg)
	return egg
end

export type Context = {
	now: number,
	-- Dollars a second the player's pen earns now.
	income: number,
	newUid: () -> string,
	random: () -> number,
	-- Whether Magma Rain is on (Config/Events): the egg of the wheel's pet may come out a magma egg.
	magma: boolean?,
}

-- Pays out `prizes`: dollars, boosts, revives, spins and the egg of the wheel's pet go straight into the player's
-- data; server luck is left to RewardService (in the payout). The egg weighs what a runway egg might, and during
-- Magma Rain it is a magma egg Rewards.WHEEL_PET.magmaChance of the time.
function RewardRules.pay(data, prizes: { Rewards.Prize }, context: Context): Payout
	local payout: Payout = { dollars = 0, luck = {}, boosts = false, revives = 0, spins = 0, egg = nil }
	for _, prize in prizes do
		if prize.kind == "Income" then
			local amount = RewardRules.incomeAmount(context.income, prize.minutes)
			data.Dollars = (data.Dollars or 0) + amount
			payout.dollars += amount
		elseif prize.kind == "Boost" then
			RewardRules.addBoost(data, prize.boost, prize.multiplier, prize.duration, context.now)
			payout.boosts = true
		elseif prize.kind == "Luck" then
			table.insert(payout.luck, { multiplier = prize.multiplier, duration = prize.duration })
		elseif prize.kind == "Revives" then
			Revives.add(data, prize.amount)
			payout.revives += prize.amount
		elseif prize.kind == "Spins" then
			RewardRules.addSpins(data, prize.amount)
			payout.spins += prize.amount
		elseif prize.kind == "Egg" then
			local kg = Weight.rollEgg(context.random())
			local magma = context.magma == true and context.random() < Rewards.WHEEL_PET.magmaChance
			payout.egg = RewardRules.giveWheelEgg(data, kg, magma, context.now, context.newUid())
		end
	end
	return payout
end

----------------------------------------------------------------------------------------------------------------
-- For the player's device

-- Everything the reward panels and the HUD show, as of `now`. `since` is when this session's play started counting.
function RewardRules.state(data, since: number?, now: number)
	local played = RewardRules.played(data, since, now)
	return {
		now = now,
		nextDayAt = RewardRules.nextDayAt(now),
		daily = {
			next = RewardRules.dailyIndex(data),
			ready = RewardRules.canClaimDaily(data, now),
			claims = daily(data).claims,
		},
		playtime = {
			played = played,
			-- Whether play is counting now (it is while the player is in a server).
			counting = since ~= nil,
			claimed = table.clone(playtime(data).claimed),
		},
		wheel = {
			free = RewardRules.freeSpins(data, now),
			spins = RewardRules.spins(data),
		},
		boosts = RewardRules.activeBoosts(data, now),
	}
end

return RewardRules
