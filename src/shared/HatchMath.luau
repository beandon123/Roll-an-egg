--!strict
-- How far along an egg in a nest is. Hatching is worked out from timestamps, never a running timer, so it carries
-- on while the player is offline and every device shows the same countdown.
--
-- How long an egg takes to grow goes by its rarity, its zone and its weight (decided 4 Dec 2026): each rarity has a
-- range (Config/Rarities.hatchTime) running from the first zone with an egg of that rarity to the last, and a lighter
-- or heavier egg than typical takes less or more of it (Config/Weights.HATCH_TIME).
--
-- While the runway is closed (the last seconds of each cycle) every nest in the server hatches HATCH_BOOST times as
-- fast. During the closure that extra time is counted live from the clock; when the next cycle starts, the server
-- adds it to the nest's saved `bonus` for good (see InventoryService). A player's Hatch boost (a reward, Config/Rewards)
-- works the same way: while it runs, the nest's `speed` says how fast and until when, and the extra time is banked into
-- `bonus` when the boost changes or ends (Logic/Rewards.syncHatch).
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local CycleClock = require(script.Parent.CycleClock)
local Rarities = require(script.Parent.Config.Rarities)
local Tuning = require(script.Parent.Config.Tuning)
local Weight = require(script.Parent.Weight)
local Zones = require(script.Parent.Config.Zones)

-- A Hatch boost running for an egg (Config/Rewards, Logic/Rewards): it grows `rate` times as fast from `from` to `to`
-- (server times). When the boost changes or ends, the extra growth is banked into the egg's `bonus` and this goes.
export type Speed = { rate: number, from: number, to: number }

-- An egg growing in a pen, as far as its timer goes (Logic/Hatchery's Incubating has all of this and more).
export type Nest = {
	placedAt: number,
	bonus: number?,
	zone: number?,
	rarity: string,
	kg: number?,
	speed: Speed?,
}

local HatchMath = {}

-- The first and last zone with an egg of each rarity.
local spans: { [string]: { first: number, last: number } } = {}
for _, zone in Zones.List do
	for _, egg in zone.eggs do
		local span = spans[egg.rarity]
		if span == nil then
			spans[egg.rarity] = { first = zone.id, last = zone.id }
		else
			span.first = math.min(span.first, zone.id)
			span.last = math.max(span.last, zone.id)
		end
	end
end

-- Seconds an egg of typical weight from this zone, of this rarity, takes to grow at normal speed: its rarity's
-- shortest time in the first zone with an egg of that rarity, its longest in the last, and in the zones between, longer
-- by the same share each zone along. (A rarity in one zone only, or no zone, takes its shortest time.)
function HatchMath.baseTime(zone: number?, rarity: string): number
	local info = Rarities.Info[rarity]
	if info == nil then
		return 60
	end
	local range = info.hatchTime
	local span = spans[rarity]
	local along = 0
	if span and zone and span.last > span.first then
		along = math.clamp((zone - span.first) / (span.last - span.first), 0, 1)
	end
	return range.from * (range.to / range.from) ^ along
end

-- Seconds an egg takes to grow at normal speed: its zone and rarity's time (baseTime), times its weight's share
-- (Shared/Weight.hatchFactor), to the nearest second.
function HatchMath.hatchTime(zone: number?, rarity: string, kg: number?): number
	return math.max(1, math.round(HatchMath.baseTime(zone, rarity) * Weight.hatchFactor(kg)))
end

-- The extra seconds of hatching a nest gets from the closure going on at `now` (0 when the runway is open).
-- Only the part of the closure after the egg was placed counts.
function HatchMath.closureBoost(placedAt: number, now: number): number
	local state = CycleClock.getState(now)
	if state.phase ~= "Closed" then
		return 0
	end
	local closedAt = now - (state.elapsed - CycleClock.CLOSE_AT)
	return (Tuning.HATCH_BOOST - 1) * math.max(0, now - math.max(closedAt, placedAt))
end

-- The extra seconds a whole closure gives an egg placed at `placedAt`, for the closure that ended at `cycleStart`.
function HatchMath.closureBonus(placedAt: number, cycleStart: number): number
	local closedAt = cycleStart - CycleClock.CLOSED_LENGTH
	return (Tuning.HATCH_BOOST - 1) * math.max(0, cycleStart - math.max(closedAt, placedAt))
end

-- Seconds of hatching an egg has had: time in the nest, plus closure bonuses saved and going on now.
function HatchMath.elapsed(placedAt: number, bonus: number, now: number): number
	return math.max(0, now - placedAt) + bonus + HatchMath.closureBoost(placedAt, now)
end

-- The extra seconds of growth the Hatch boost running for an egg (its `speed`) has given it so far: (rate - 1) times
-- the time the boost has run since the egg was put down. 0 with none.
function HatchMath.speedBonus(nest: Nest, now: number): number
	local speed = nest.speed
	if typeof(speed) ~= "table" then
		return 0
	end
	local from = math.max(speed.from, nest.placedAt)
	local to = math.min(speed.to, now)
	return math.max(0, to - from) * math.max(0, speed.rate - 1)
end

-- Seconds of growth an egg has had: elapsed, plus its Hatch boost's live share.
local function grown(nest: Nest, now: number): number
	return HatchMath.elapsed(nest.placedAt, nest.bonus or 0, now) + HatchMath.speedBonus(nest, now)
end

-- How far along an egg is, from 0 to 1.
function HatchMath.progress(nest: Nest, now: number): number
	local total = HatchMath.hatchTime(nest.zone, nest.rarity, nest.kg)
	return math.clamp(grown(nest, now) / total, 0, 1)
end

-- Seconds of normal time until an egg hatches (0 when it is ready).
function HatchMath.timeLeft(nest: Nest, now: number): number
	local total = HatchMath.hatchTime(nest.zone, nest.rarity, nest.kg)
	return math.max(0, total - grown(nest, now))
end

return HatchMath
