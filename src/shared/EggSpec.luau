--!strict
-- Everything about an egg of a zone and rarity, and of a weight, worked out from the config tables: its size, speed,
-- claim time and stamina. The zone and rarity set its speed and claim time; its weight (Shared/Weight, rolled when it
-- drops) sets its size (rarer eggs a bit bigger on top: Config/Rarities `size`) and scales its stamina requirement,
-- within the zone's range.
--
-- An egg of 50 million kg or more is a Titan egg (decided 1 Dec 2026; Config/Events.TITAN): only the Titan Egg event
-- (and the admin panel) makes one. It is drawn twice as big as its weight would make a runway egg (never wider than
-- most of its zone), rolls a little faster, takes twice as long to claim, and needs more stamina than any other egg
-- of its zone (but not much more).

local Config = script.Parent.Config
local CycleClock = require(script.Parent.CycleClock)
local Economy = require(Config.Economy)
local Events = require(Config.Events)
local Rarities = require(Config.Rarities)
local Runway = require(script.Parent.Runway)
local StaminaMath = require(script.Parent.StaminaMath)
local Tuning = require(Config.Tuning)
local Tutorial = require(Config.Tutorial)
local Weight = require(script.Parent.Weight)
local Zones = require(Config.Zones)

export type Spec = {
	zone: number,
	rarity: string,
	-- Its weight in kg, and whether it is heavy enough to trample obstacles (Shared/Weight).
	kg: number,
	tramples: boolean,
	-- A Titan egg (50 million kg or more): it tramples anyone in its way too (Logic/RunwaySim).
	titan: boolean,
	-- Rolling radius in studs.
	radius: number,
	-- Half the egg's side-to-side length in studs.
	halfLength: number,
	-- Distance down the runway where the egg's centre starts: resting on the ground, just past its zone's start line.
	startZ: number,
	rollSpeed: number,
	claimTime: number,
	-- Stamina requirement shown on the egg.
	requirement: number,
	-- Stamina lost per second while riding it.
	drain: number,
}

local EggSpec = {}

local cache: { [string]: Spec } = {}

local function lowestOf(stamina: { [string]: number }): number?
	local lowest = nil
	for _, requirement in stamina do
		lowest = if lowest then math.min(lowest, requirement) else requirement
	end
	return lowest
end

-- The least and most stamina any egg of a zone can need, whatever it weighs: from what the zone's easiest egg needs
-- to what the next zone's easiest egg needs (the last zone: Weights.LAST_ZONE_CEILING times its hardest egg's need).
-- Nil for a zone that does not exist.
function EggSpec.staminaRange(zoneId: number): (number?, number?)
	local zone = Zones.List[zoneId]
	if zone == nil then
		return nil, nil
	end
	local lowest = lowestOf(zone.stamina)
	if lowest == nil then
		return nil, nil
	end
	local highest = 0
	for _, requirement in zone.stamina do
		highest = math.max(highest, requirement)
	end
	local ceiling = highest * Weight.Config.LAST_ZONE_CEILING
	for nextId = zoneId + 1, #Zones.List do
		local nextLowest = lowestOf(Zones.List[nextId].stamina)
		if nextLowest then
			ceiling = math.max(highest, nextLowest)
			break
		end
	end
	return lowest, ceiling
end

-- Where a rarity stands among the rarities a zone has (0 for its commonest, 1 for its rarest), or nil if the zone has
-- no eggs of that rarity.
local function rarityStanding(zoneId: number, rarity: string): number?
	local zone = Zones.List[zoneId]
	local info = Rarities.Info[rarity]
	if zone == nil or info == nil or zone.stamina[rarity] == nil then
		return nil
	end
	local lowest, highest = math.huge, -math.huge
	for other in zone.stamina do
		local order = Rarities.Info[other] and Rarities.Info[other].order
		if order then
			lowest, highest = math.min(lowest, order), math.max(highest, order)
		end
	end
	if highest <= lowest then
		return 0
	end
	return (info.order - lowest) / (highest - lowest)
end

-- The stamina a Titan egg of a zone and rarity needs at a weight (Config/Events.TITAN.stamina): more than the hardest
-- egg the zone drops can need, from `least` times as much for the zone's commonest, lightest Titan to `most` times for
-- its rarest, heaviest. Nil if that rarity cannot drop in that zone.
function EggSpec.titanRequirement(zoneId: number, rarity: string, kg: number): number?
	local standing = rarityStanding(zoneId, rarity)
	local _, hardest = EggSpec.staminaRange(zoneId)
	if standing == nil or hardest == nil then
		return nil
	end
	local weight = Weight.clean(kg)
	local heaviness = math.clamp(
		math.log10(weight / Weight.Config.TITANIC_KG) / math.log10(Weight.Config.MAX_KG / Weight.Config.TITANIC_KG),
		0,
		1
	)
	local range = Events.TITAN.stamina
	local factor = range.least + (range.most - range.least) * (standing + heaviness) / 2
	return math.round(hardest * factor)
end

-- The stamina an egg of a zone and rarity needs at a weight: its rarity's requirement in the zone (Config/Zones), times
-- what its weight adds or takes off (Weight.staminaFactor), kept within the zone's range (staminaRange). A Titan egg
-- needs more (titanRequirement). Nil if that rarity cannot drop in that zone.
function EggSpec.requirement(zoneId: number, rarity: string, kg: number): number?
	local zone = Zones.List[zoneId]
	local base = zone and zone.stamina[rarity]
	if base == nil then
		return nil
	end
	if Weight.isTitanic(kg) then
		return EggSpec.titanRequirement(zoneId, rarity, kg)
	end
	local lowest, highest = EggSpec.staminaRange(zoneId)
	local requirement = math.round(base * Weight.staminaFactor(kg))
	return math.clamp(requirement, lowest or base, math.max(highest or base, base))
end

-- Dollars an egg of a zone, rarity and weight sells for: Economy.EGG_SELL_FRACTION of its stamina requirement, so
-- heavier eggs fetch more. Nil if that rarity cannot drop in that zone.
function EggSpec.sellValue(zoneId: number, rarity: string, kg: number?): number?
	local requirement = EggSpec.requirement(zoneId, rarity, Weight.clean(kg))
	return if requirement then math.floor(requirement * Economy.EGG_SELL_FRACTION) else nil
end

-- The spec for an egg of a zone, a rarity and a weight in kg (a typical weight if left out: Weights.TYPICAL_KG), or nil
-- if that rarity cannot drop in that zone.
function EggSpec.get(zoneId: number, rarity: string, kg: number?): Spec?
	local weight = Weight.clean(kg)
	local typical = weight == Weight.Config.TYPICAL_KG
	local key = zoneId .. ":" .. rarity
	if typical then
		local cached = cache[key]
		if cached then
			return cached
		end
	end

	local info = Rarities.Info[rarity]
	local requirement = EggSpec.requirement(zoneId, rarity, weight)
	if info == nil or requirement == nil then
		return nil
	end

	local titan = Weight.isTitanic(weight)
	local radius = Weight.eggRadius(weight) * info.size
	local rollSpeed, claimTime = info.rollSpeed, info.claimTime
	if titan then
		-- Much bigger than any other egg, but never wider than most of its zone.
		local widest = Runway.zoneWidth(zoneId) * Events.TITAN.maxWidthShare / 2 / Tuning.EGG_LENGTH_RATIO
		radius = math.min(radius * Events.TITAN.size, widest)
		rollSpeed = math.round(rollSpeed * Events.TITAN.speed)
		claimTime *= Events.TITAN.claimTime
	end
	local spec: Spec = {
		zone = zoneId,
		rarity = rarity,
		kg = weight,
		tramples = Weight.tramples(weight),
		titan = titan,
		radius = radius,
		halfLength = radius * Tuning.EGG_LENGTH_RATIO,
		startZ = Runway.zoneStartZ(zoneId) + Tuning.EGG_SPAWN_GAP + radius,
		rollSpeed = rollSpeed,
		claimTime = claimTime,
		requirement = requirement,
		drain = StaminaMath.drainRate(requirement, claimTime, Tuning.DRAIN_FRACTION),
	}
	if typical then
		cache[key] = spec
	end
	return spec
end

-- The tutorial's starter egg (Config/Tutorial) of `spec`: the same egg, rolling at Tutorial.STARTER_SPEED. The server
-- and every client draw it from this, so they agree where it is.
function EggSpec.forStarter(spec: Spec): Spec
	local starter = table.clone(spec)
	starter.rollSpeed = Tutorial.STARTER_SPEED
	return starter
end

-- Where an egg of this zone that started at `startZ` fades out if nobody is riding it: a quarter of the way into the
-- next zone. One dropped further down than its own zone still gets a zone's length of runway first (but fades before
-- the end of the loop). The server and every client work it out from here, so they always agree.
function EggSpec.fadeZ(zoneId: number, startZ: number): number
	return math.min(math.max(Runway.fadeZ(zoneId), startZ + Runway.zoneLength(zoneId)), Runway.LOOP_END - 1)
end

-- How many eggs a zone rolls for its lineup at sunrise: one for every LINEUP_EGG_SPACING studs it is long, so the
-- long zones are as full of eggs as the short ones.
function EggSpec.lineupSize(zoneId: number): number
	local zone = Zones.List[math.clamp(zoneId, 1, #Zones.List)]
	if zone and #zone.eggs == 0 then
		-- A zone waiting for its creatures has no eggs to send out.
		return 0
	end
	return math.max(1, math.round(Runway.zoneLength(zoneId) / Tuning.LINEUP_EGG_SPACING))
end

-- Seconds between a zone's lineup eggs leaving its start at sunrise: LINEUP_LAUNCH_GAP, or less if the last egg would
-- otherwise still be waiting when the first came round again (then they leave evenly over one lap of the zone's
-- slowest egg).
function EggSpec.lineupGap(zoneId: number): number
	local slowest = math.huge
	for _, rarity in Rarities.Order do
		local spec = EggSpec.get(zoneId, rarity)
		if spec then
			slowest = math.min(slowest, spec.rollSpeed)
		end
	end
	local size = EggSpec.lineupSize(zoneId)
	if size == 0 then
		return Tuning.LINEUP_LAUNCH_GAP
	end
	local lap = (Runway.fadeZ(zoneId) - Runway.zoneStartZ(zoneId)) / slowest
	return math.min(Tuning.LINEUP_LAUNCH_GAP, lap / size)
end

-- Picks an ordinary rarity for a zone from a random number in [0, 1), using the zone's drop weights (never a Secret
-- or rarer one: see the rare eggs below).
-- `luck` (default 1) comes from server luck boosts (see Shared/LuckBoost): every rarity above Common is `luck` times
-- as likely (compared with Common) as normal.
function EggSpec.rollRarity(zoneId: number, random01: number, luck: number?): string
	local zone = Zones.List[zoneId]
	local multiplier = math.max(1, luck or 1)
	local function weightOf(rarity: string): number
		local weight = zone.weights[rarity] or 0
		if rarity ~= "Common" then
			weight *= multiplier
		end
		return weight
	end

	local total = 0
	for _, rarity in Rarities.Order do
		total += weightOf(rarity)
	end

	local target = random01 * total
	local running = 0
	local last = ""
	for _, rarity in Rarities.Order do
		local weight = weightOf(rarity)
		if weight > 0 then
			running += weight
			last = rarity
			if target < running then
				return rarity
			end
		end
	end
	return last
end

-- The zone's eggs of one rarity (design names such as "MossStag"), in the order the zone lists them.
function EggSpec.eggsOf(zoneId: number, rarity: string): { string }
	local zone = Zones.List[zoneId]
	local list = {}
	if zone then
		for _, entry in zone.eggs do
			if entry.rarity == rarity then
				table.insert(list, entry.egg)
			end
		end
	end
	return list
end

-- Picks one of the zone's eggs of a rarity from a random number in [0, 1), each equally likely.
function EggSpec.pickEgg(zoneId: number, rarity: string, random01: number): string?
	local list = EggSpec.eggsOf(zoneId, rarity)
	if #list == 0 then
		return nil
	end
	return list[math.clamp(math.floor(random01 * #list) + 1, 1, #list)]
end

-- Rare eggs: Secret and rarer (Tuning.RARE_EGGS). They have rolls of their own, at sunrise and every
-- RARE_ROLL_INTERVAL seconds by day, in every zone that has an egg of that rarity.

-- The rare rarities the runway drops, from the most common (Secret) to the rarest: those in RARE_EGGS that some zone
-- has an egg of. (Divine is a rarity since 29 Nov 2026, the Golem Egg's Fortress Golem, but no zone has a Divine egg
-- yet, so it is left out until one does.)
function EggSpec.rareRarities(): { string }
	local list = {}
	for _, rarity in Rarities.Order do
		if Tuning.RARE_EGGS[rarity] and EggSpec.rareZoneCount(rarity) > 0 then
			table.insert(list, rarity)
		end
	end
	return list
end

-- Whether a zone can have a rare egg of this rarity: it has one among its eggs, and a stamina requirement for it.
function EggSpec.hasRare(zoneId: number, rarity: string): boolean
	return Tuning.RARE_EGGS[rarity] ~= nil
		and #EggSpec.eggsOf(zoneId, rarity) > 0
		and EggSpec.get(zoneId, rarity) ~= nil
end

-- How many zones can have a rare egg of this rarity.
function EggSpec.rareZoneCount(rarity: string): number
	local count = 0
	for zoneId in Zones.List do
		if EggSpec.hasRare(zoneId, rarity) then
			count += 1
		end
	end
	return count
end

-- How much server luck counts for with this rare rarity: the rarity's luckShare of the boost's extra, so with a share
-- of 0.5 (Divines) x2 luck counts as x1.5 and x4 as x2.5. Luck below 1 (or not a number) counts as none.
function EggSpec.rareLuck(rarity: string, luck: number?): number
	local info = Tuning.RARE_EGGS[rarity]
	local value = if luck and luck == luck then math.max(1, luck) else 1
	return 1 + (value - 1) * (if info then info.luckShare else 0)
end

-- The chance, as a cycle begins, that a zone with eggs of this rarity gets one in its lineup.
function EggSpec.sunriseRareChance(rarity: string, luck: number?): number
	local info = Tuning.RARE_EGGS[rarity]
	if info == nil then
		return 0
	end
	return math.min(1, info.sunrise * EggSpec.rareLuck(rarity, luck))
end

-- How many daytime rare rolls a cycle has: one every RARE_ROLL_INTERVAL seconds after sunrise, while the runway is
-- open and before the closing warning (27 in a 5-minute cycle).
function EggSpec.daytimeRareRolls(): number
	local open = CycleClock.CLOSE_AT - CycleClock.WARNING_LENGTH
	return math.max(1, math.ceil(open / Tuning.RARE_ROLL_INTERVAL) - 1)
end

-- The chance, on each daytime rare roll, that a zone with eggs of this rarity drops one: shared out between those
-- zones so that, at normal luck, one drops somewhere on the runway once every `dayEvery` cycles on average.
function EggSpec.daytimeRareChance(rarity: string, luck: number?): number
	local info = Tuning.RARE_EGGS[rarity]
	local zones = EggSpec.rareZoneCount(rarity)
	if info == nil or zones == 0 then
		return 0
	end
	local chance = 1 / (info.dayEvery * EggSpec.daytimeRareRolls() * zones)
	return math.min(1, chance * EggSpec.rareLuck(rarity, luck))
end

-- The chance of each rarity a zone's Titan egg can be (Config/Events.TITAN), commonest first, adding up to 1: the
-- zone's usual odds, every rarity above its commonest `tilt` times as likely, and each Secret or rarer rarity `rareStep`
-- times as likely as the one before it. Empty for a zone with no eggs.
function EggSpec.titanOdds(zoneId: number): { { rarity: string, chance: number } }
	local zone = Zones.List[zoneId]
	local odds = {}
	if zone == nil or #zone.eggs == 0 then
		return odds
	end
	local total = 0
	local previous: number? = nil
	for _, rarity in Rarities.Order do
		if #EggSpec.eggsOf(zoneId, rarity) == 0 or zone.stamina[rarity] == nil then
			continue
		end
		local weight = zone.weights[rarity]
		if weight and weight > 0 then
			if previous ~= nil then
				weight *= Events.TITAN.tilt
			end
		elseif previous ~= nil and Tuning.RARE_EGGS[rarity] then
			weight = previous * Events.TITAN.rareStep
		else
			weight = nil
		end
		if weight then
			table.insert(odds, { rarity = rarity, chance = weight })
			total += weight
			previous = weight
		end
	end
	for _, entry in odds do
		entry.chance /= total
	end
	return odds
end

-- A zone's Titan egg: its rarity and which of the zone's eggs of that rarity, from two random numbers in [0, 1). Nil
-- for a zone with no eggs.
function EggSpec.rollTitan(zoneId: number, rarity01: number, kind01: number): (string?, string?)
	local odds = EggSpec.titanOdds(zoneId)
	if #odds == 0 then
		return nil, nil
	end
	local running = 0
	local rarity = odds[#odds].rarity
	for _, entry in odds do
		running += entry.chance
		if rarity01 < running then
			rarity = entry.rarity
			break
		end
	end
	return rarity, EggSpec.pickEgg(zoneId, rarity, kind01)
end

-- The zone and rarity an egg drops at, or nil if it is in no zone's lineup.
function EggSpec.placeOf(kind: string): (number?, string?)
	for zoneId, zone in Zones.List do
		for _, entry in zone.eggs do
			if entry.egg == kind then
				return zoneId, entry.rarity
			end
		end
	end
	return nil, nil
end

return EggSpec
