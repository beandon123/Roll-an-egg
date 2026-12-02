--!strict
-- The rules of the runway: the egg lineup, riding, stamina, claiming, obstacles, cracking, the banks, closures.
--
-- Eggs: at sunrise (the start of each cycle) every zone rolls a lineup of eggs. They appear on the ground at the
-- start of the zone a few seconds apart, roll down the runway, fade out a quarter of the way into the next zone, and
-- appear at the start again, lap after lap, until the runway closes. Now and then a zone also drops an extra,
-- mid-cycle egg, which rolls once.
--
-- Secret and rarer eggs have rolls of their own (Tuning.RARE_EGGS, chances in Shared/EggSpec): at sunrise each zone
-- has a set chance of one in its lineup, and by day, every Tuning.RARE_ROLL_INTERVAL seconds until the closing
-- warning, each zone has a very small chance of dropping one that rolls once. Server luck raises both.
--
-- There is always an egg at the start of every zone to jump on: whenever none has left a zone's start for
-- Tuning.START_EGG_GAP seconds, the zone's lineup egg due next leaves now.
--
-- What can happen to an egg while it rolls:
--   * Its rider runs out of stamina: they lose their balance, and the egg makes one small bounce and cracks open.
--     The same egg comes back at the start of its zone EGG_RESPAWN_DELAY later.
--   * Its rider steers it into a bank: it bounces back off it, which costs the rider stamina and slows the egg for a
--     moment.
--   * Its rider steers it into the edge at a gap in the banks, where nothing stops it (decided 25 Nov 2026: the
--     railings are gone): it goes over the edge with them. The ride ends ("FellOff"; the rider falls to their death
--     on their own device, the client's RideController), and the egg is gone ("Fell"); an unclaimed one comes back at
--     the start of its zone like a cracked egg.
--   * Its rider jumps off, or dies: it rolls on without them, free for anyone.
--   * Its claim meter fills: it goes into the rider's inventory at once. The rider keeps rolling on it for as long
--     as they like; when they get off, it disappears (a lineup egg comes back on its next lap).
-- The runway has no end (Shared/Runway): an egg ridden past the end of the loop is carried back one loop.
--
-- Obstacles (Shared/Obstacles): an egg without a rider steers round them on its own. A ridden egg goes wherever
-- its rider steers, and so does a pet carrying its rider. Running into one, either way, costs the rider stamina and
-- slows them down for a moment (Tuning.HIT_EFFECTS; the egg rolls on through it), and knocks the obstacle: it shakes,
-- sinks away and is out of everyone's way until it comes back (decided 26 Nov 2026; Config/Obstacles KNOCK_*). Each
-- device draws that from when it was hit (an ObstacleKnocked event). Eggs without a rider still steer round where it
-- was, so every device keeps working their paths out the same way.
--
-- Weights (decided 26 Nov 2026; Shared/Weight): every egg is rolled a weight in kg as it drops (a lineup egg keeps its
-- weight lap after lap), which sets its size and its stamina requirement (Shared/EggSpec). An egg heavy enough to
-- trample (Config/Weights.TRAMPLE_KG) rolls straight through obstacles instead of steering round them, knocking every
-- one it rolls into, ridden or not; its rider is neither slowed nor loses stamina. A pet tramples the obstacles around
-- its size or smaller the same way, but not bigger ones (decided 27 Nov 2026; Shared/Obstacles.petTramples).
--
-- Server events (decided 1 Dec 2026; Config/Events):
--   * The Titan Egg: one egg of 50 million kg or more (a Titan egg: Shared/EggSpec) lands at the start of a zone and
--     rolls down it lap after lap, until someone claims it or the runway closes (startTitan). Any Titan egg tramples
--     whoever is in its way: an egg it catches up with is flattened (it cracks; a rider on it is knocked off), and
--     anyone on a pet it rolls into is knocked off their pet.
--   * Magma Rain: meteors fall on the runway now and then (setMagmaRain), each aimed near someone riding or at an egg
--     nobody is riding, with a marker where it will land a few seconds before. Where it lands, it knocks everyone
--     riding an egg or a pet off it, and an egg nobody was riding may turn into a magma egg (the Molten mutation, which
--     its pet hatches with). A lineup egg stays magma lap after lap until the runway closes.
-- Someone knocked off an egg (a "Knocked" or "Trampled" ride end) is thrown off it like a rider out of stamina, but
-- loses no stamina; their device throws them into a leap, so they can still land on another egg.
--
-- This module holds the rules only. It never touches players, parts, or remotes: RunwayService feeds it the
-- clock and player requests, then turns the events it emits into remotes and saved data. Keeping it free of
-- Roblox objects means the whole rulebook is covered by tests that run outside Studio (see tests/).
--
-- Riders are identified by an opaque number (RunwayService uses the player's UserId).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local EggMotion = require(Shared.EggMotion)
local EggSpec = require(Shared.EggSpec)
local Events = require(Shared.Config.Events)
local Obstacles = require(Shared.Obstacles)
local Rarities = require(Shared.Config.Rarities)
local Runway = require(Shared.Runway)
local StaminaMath = require(Shared.StaminaMath)
local Tuning = require(Shared.Config.Tuning)
local Weight = require(Shared.Weight)
local Zones = require(Shared.Config.Zones)

export type Phase = "Open" | "Warning" | "Closed"

export type Egg = {
	id: number,
	zone: number,
	rarity: string,
	-- Which of the zone's eggs it is: a design name such as "MossStag".
	kind: string,
	-- Its size, speed and stamina, from its zone, rarity and weight (spec.kg).
	spec: EggSpec.Spec,
	spawnTime: number,
	startZ: number,
	-- Where it fades out if nobody is riding it: a quarter of the way into the next zone.
	fadeZ: number,
	-- Side to side: where the rider has steered it while it is ridden. Without a rider, the egg follows `path`
	-- round the obstacles, and `lateral` is where that path starts, `pathZ` down the runway.
	lateral: number,
	pathZ: number,
	path: Obstacles.Path,
	-- Dropped mid-cycle (rolls once) rather than rolled for the sunrise lineup.
	wild: boolean,
	-- The lineup slot it was launched from, if any.
	slot: Slot?,
	riderId: number?,
	-- Who claimed it. A claimed egg is already in their inventory: it stays on the runway only while they ride it.
	ownerId: number?,
	-- Set when its rider ran out of stamina: the egg bounces from this moment, cracks at `crackAt`, and nobody can
	-- get on it meanwhile.
	bounceTime: number?,
	crackAt: number?,
	-- Its slow-downs from running into things (Shared/EggMotion), if it has had any.
	slow: EggMotion.Slow?,
	-- Its mutation, which its pet hatches with: "Molten" once a meteor has turned it into a magma egg; nil for none.
	variant: string?,
}

export type Ride = {
	startTime: number,
	startStamina: number,
	drain: number,
	claimAt: number,
	emptyAt: number,
	lateralTime: number,
	-- Obstacles this ride has already hit, by id, so each one counts once (per loop of the endless last zone).
	hits: { [number]: boolean },
	-- Where the egg was last checked, to notice it being carried back one loop.
	lastZ: number,
	-- Riding an egg already claimed: just for show, so no drain, no claim meter, and no being thrown off.
	claimed: boolean,
	-- When the egg last bounced off the side of the runway.
	lastEdgeAt: number,
}

-- One egg of a zone's sunrise lineup: the egg, and when it next leaves the chute.
export type Slot = {
	zone: number,
	rarity: string,
	kind: string,
	-- Its weight in kg, the same every lap.
	kg: number,
	nextLaunch: number,
	-- Seconds from the chute to the fade line.
	lapTime: number,
	-- Whether it has left the start yet today (a Secret or rarer egg is announced on its first lap only).
	launched: boolean?,
	-- Its mutation once a meteor has turned it into a magma egg ("Molten"): it stays one lap after lap.
	variant: string?,
}

-- The Titan Egg event's egg (startTitan): which egg it is, the egg on the runway now (nil between laps), when it may
-- land again (after cracking or going over the edge), who claimed it, and whether the event is over (the runway closed
-- or an admin stopped it), after which it lands no more.
export type Titan = {
	-- Which of the Titan eggs on now it is (several can be: decided 1 Dec 2026, from the admin panel).
	titanId: number,
	zone: number,
	rarity: string,
	kind: string,
	kg: number,
	eggId: number?,
	lastEggId: number?,
	nextLaunch: number?,
	claimedBy: number?,
	over: boolean,
}

-- A meteor of Magma Rain: where it lands (`lateral` across the runway, `z` down it), when, and how far it hits.
export type Meteor = { id: number, lateral: number, z: number, landAt: number, radius: number }

-- Where a player is, for Magma Rain's meteors (setWatchers).
export type Watcher = { id: number, lateral: number, z: number }

export type Rider = {
	id: number,
	maxStamina: number,
	agility: number,
	-- Stamina is stored as a value at a moment plus a rate of change; see StaminaMath.
	staminaValue: number,
	staminaTime: number,
	staminaRate: number,
	eggId: number?,
	ride: Ride?,
	stunnedUntil: number,
	lastMountRequest: number,
	-- For the hop combo: when and how the rider last left an egg.
	lastLeaveTime: number?,
	lastLeaveVoluntary: boolean,
	lastLeftEggId: number?,
	combo: number,
	-- Riding a pet (not an egg): stamina drains at `petDrain` a second (Shared/PetWorth.rideDrain: rarer and bigger
	-- pets cost more), and the pet bucks them off at `petEmptyAt`.
	onPet: boolean,
	petDrain: number,
	petEmptyAt: number,
	-- When their pet last ran into each obstacle, by id, so one hit counts once (the rider's report and the server's
	-- own check may both see it).
	petHits: { [number]: number },
	-- Where the server last saw their pet (checkPet), and when: a Titan egg or a meteor knocks them off it there.
	petSpot: PetSpot?,
	petSpotAt: number,
}

-- Where a pet rider is, as the server sees it, for checking pet hits: across the runway (`lateral`) and down it
-- (`z`), how far the pet reaches each way (Shared/Obstacles.petReach), how fast it can go, and how big it is
-- (`bulk`, Shared/Obstacles.petBulk: it tramples obstacles around its size or smaller).
export type PetSpot = { lateral: number, z: number, reachX: number, reachZ: number, speed: number, bulk: number? }

-- Why a ride ended. (ThrownOff: ran out of stamina. FellOff: steered over the edge at a gap. Knocked: a meteor landed
-- on them. Trampled: a Titan egg rolled over them, flattening their egg.)
export type RideEndReason = "Dismount" | "ThrownOff" | "FellOff" | "Died" | "Left" | "Knocked" | "Trampled"
-- Why an egg left the runway. "Claimed" is a claimed egg disappearing when its owner gets off; "Fell", one that
-- went over the edge with its rider.
export type EggRemoveReason = "Faded" | "Cracked" | "Claimed" | "Closure" | "Fell"

export type SerializedEgg = {
	id: number,
	zone: number,
	rarity: string,
	kind: string,
	-- Its weight in kg (Shared/Weight): each device works its size out from it (Shared/EggSpec).
	kg: number,
	spawnTime: number,
	-- Where it landed, down the runway: its zone's chute, unless an admin dropped it somewhere else.
	startZ: number,
	lateral: number,
	pathZ: number,
	rider: number?,
	owner: number?,
	-- Set while it bounces before cracking.
	bounceTime: number?,
	-- Its slow-downs, if it has had any (Shared/EggMotion).
	slow: EggMotion.Slow?,
	-- Its mutation ("Molten": a magma egg), or nil.
	variant: string?,
}

-- An egg that cracked, waiting to appear at the start of its zone again (mid-cycle eggs;
-- lineup eggs just leave the start again sooner).
type Respawn = { zone: number, rarity: string, kind: string, kg: number, at: number, variant: string? }

export type Event =
	-- `announce`: put the on-screen message for a Secret or rarer egg up (each mid-cycle drop, and a lineup egg's
	-- first lap of the day; not every lap).
	{ type: "EggSpawned", egg: SerializedEgg, wild: boolean, announce: boolean }
	| { type: "LineupRolled", eggs: { { zone: number, rarity: string, kind: string, kg: number } } }
	| { type: "EggRemoved", id: number, reason: EggRemoveReason, by: number? }
	| { type: "EggMounted", id: number, rider: number, time: number }
	| { type: "EggLeft", id: number, time: number, lateral: number, cracking: boolean }
	| {
		type: "RideStarted",
		rider: number,
		id: number,
		startTime: number,
		startStamina: number,
		drain: number,
		claimTime: number,
		combo: number,
	}
	| {
		type: "RideEnded",
		rider: number,
		reason: RideEndReason,
		id: number,
		zone: number,
		rarity: string,
		kind: string,
	}
	| { type: "StaminaChanged", rider: number, value: number, time: number, rate: number, max: number }
	-- The rider's egg (`id`) ran into an obstacle. `trampled`: the egg is heavy enough to trample it, so it cost nothing.
	| {
		type: "ObstacleHit",
		rider: number,
		id: number,
		obstacle: number,
		tier: Obstacles.Tier,
		time: number,
		trampled: boolean,
	}
	-- The rider's pet ran into an obstacle: it cost them `cost` stamina, and they are slowed for `slow` seconds (none of
	-- either when `trampled`: it was around their pet's size or smaller, so the pet trampled it).
	| {
		type: "PetHit",
		rider: number,
		obstacle: number,
		tier: Obstacles.Tier,
		cost: number,
		slow: number,
		time: number,
		trampled: boolean,
	}
	-- Someone ran into an obstacle (`obstacle`: its original's id, for it and its copies): it shakes and goes, from
	-- `time` (Shared/Obstacles.knockLook).
	| { type: "ObstacleKnocked", obstacle: number, time: number }
	-- The rider steered the egg into the side of the runway; it bounced back to `lateral`.
	| { type: "EdgeHit", rider: number, id: number, lateral: number, time: number }
	-- The egg ran into something and slows down for a moment.
	| { type: "EggSlowed", id: number, slow: EggMotion.Slow }
	| {
		type: "Claimed",
		rider: number,
		id: number,
		zone: number,
		rarity: string,
		kind: string,
		kg: number,
		variant: string?,
		titan: boolean,
	}
	-- The rider's pet ran their stamina out and bucked them off.
	| { type: "PetBucked", rider: number }
	-- A Titan egg or a meteor knocked the rider off their pet (`by`: "Titan" or "Meteor").
	| { type: "PetKnocked", rider: number, by: string }
	-- The Titan Egg event's egg landed (`first`: the event's first landing, rather than coming round again).
	| {
		type: "TitanLanded",
		titanId: number,
		id: number,
		zone: number,
		rarity: string,
		kind: string,
		kg: number,
		first: boolean,
	}
	-- Someone claimed the Titan Egg event's egg.
	| { type: "TitanClaimed", titanId: number, rider: number, zone: number, rarity: string, kind: string, kg: number }
	-- A meteor will land at `meteor` (Magma Rain): every device shows its marker and its fall.
	| { type: "MeteorFalling", meteor: Meteor }
	-- An egg nobody was riding turned into a magma egg (`variant`: "Molten").
	| { type: "EggMutated", id: number, variant: string }

local RunwaySim = {}
RunwaySim.__index = RunwaySim

export type RunwaySim = typeof(setmetatable(
	{} :: {
		random: () -> number,
		-- Rolls a new egg's weight in kg.
		weigh: () -> number,
		obstacles: typeof(Obstacles),
		eggs: { [number]: Egg },
		riders: { [number]: Rider },
		nextEggId: number,
		lineup: { Slot }?,
		nextWildAt: { [number]: number },
		-- When the next daytime roll for Secret and rarer eggs is due.
		nextRareRollAt: number?,
		-- When an egg last left each zone's start, and the longest a zone's start may go without one
		-- (Tuning.START_EGG_GAP; tests about laps turn it off with math.huge).
		lastStartLaunch: { [number]: number },
		startEggGap: number,
		respawns: { Respawn },
		phase: Phase,
		-- Server luck (1 = normal): rarer eggs drop more often. See Shared/LuckBoost.
		luck: number,
		-- Obstacles someone ran into that are not back yet: when each was hit, by its original's id.
		knocked: Obstacles.Knocked,
		-- The Titan Egg event's egg, while the event is on.
		-- The Titan Egg event's eggs on now (startTitan), by titanId: several can be on at once.
		titans: { [number]: Titan },
		nextTitanId: number,
		-- Magma Rain: whether it is raining meteors, when the next one is due, and those still falling, by id.
		magma: boolean,
		nextMeteorAt: number?,
		meteors: { [number]: Meteor },
		-- Where every player is (setWatchers): meteors fall near them.
		watchers: { Watcher },
		nextMeteorId: number,
		events: { Event },
	},
	RunwaySim
))

-- `random` returns a number in [0, 1); injected so tests can make drops predictable. `obstacles` is the runway's
-- obstacle layout (Shared/Obstacles unless a test gives its own). `weigh` rolls each new egg's weight in kg
-- (RunwayService uses Shared/Weight.rollEgg); left out, every egg is of a typical weight.
function RunwaySim.new(random: () -> number, obstacles: typeof(Obstacles)?, weigh: (() -> number)?): RunwaySim
	local self = setmetatable({
		random = random,
		weigh = weigh or function()
			return Weight.Config.TYPICAL_KG
		end,
		obstacles = obstacles or Obstacles,
		eggs = {},
		riders = {},
		nextEggId = 0,
		lineup = nil,
		nextWildAt = {},
		nextRareRollAt = nil,
		lastStartLaunch = {},
		startEggGap = Tuning.START_EGG_GAP,
		respawns = {},
		phase = "Open" :: Phase,
		luck = 1,
		knocked = {},
		titans = {},
		nextTitanId = 0,
		magma = false,
		nextMeteorAt = nil,
		meteors = {},
		watchers = {},
		nextMeteorId = 0,
		events = {},
	}, RunwaySim)
	return self
end

function RunwaySim._emit(self: RunwaySim, event: Event)
	table.insert(self.events, event)
end

-- Hands over everything that has happened since the last call.
function RunwaySim.takeEvents(self: RunwaySim): { Event }
	local events = self.events
	self.events = {}
	return events
end

----------------------------------------------------------------------------------------------------------------
-- Eggs

local function serialize(egg: Egg): SerializedEgg
	return {
		id = egg.id,
		zone = egg.zone,
		rarity = egg.rarity,
		kind = egg.kind,
		kg = egg.spec.kg,
		spawnTime = egg.spawnTime,
		startZ = egg.startZ,
		lateral = egg.lateral,
		pathZ = egg.pathZ,
		rider = egg.riderId,
		owner = egg.ownerId,
		bounceTime = egg.bounceTime,
		slow = egg.slow,
		variant = egg.variant,
	}
end

-- Every egg on the runway right now, for a player who has just joined.
function RunwaySim.snapshot(self: RunwaySim): { SerializedEgg }
	local list = {}
	for _, egg in self.eggs do
		table.insert(list, serialize(egg))
	end
	return list
end

function RunwaySim.getEgg(self: RunwaySim, eggId: number): Egg?
	return self.eggs[eggId]
end

-- Where an egg is down the runway. Past the end of the loop it has been carried back (Runway.wrapZ).
function RunwaySim._eggZ(_self: RunwaySim, egg: Egg, now: number): number
	return Runway.wrapZ(EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, now, egg.slow))
end

-- Where an egg is side to side: where its rider has steered it, or along its path round the obstacles.
function RunwaySim.eggLateral(self: RunwaySim, egg: Egg, now: number): number
	if egg.riderId ~= nil then
		return egg.lateral
	end
	return self.obstacles.lateralAt(egg.path, self:_eggZ(egg, now))
end

-- The centre of an egg resting on the runway, in the world: x, y, z (the runway winds; see Shared/Runway).
function RunwaySim.eggCenter(self: RunwaySim, egg: Egg, now: number): (number, number, number)
	local z = self:_eggZ(egg, now)
	return Runway.worldX(self:eggLateral(egg, now), z), Runway.surfaceY(z) + egg.spec.radius, z
end

-- Sends a riderless egg on its way from where it is now (`lateral`, at `z`), steering round the obstacles ahead (or,
-- heavy enough to trample them, straight on through them).
function RunwaySim._setPath(self: RunwaySim, egg: Egg, lateral: number, z: number)
	egg.lateral = Runway.clampLateral(lateral, egg.spec.halfLength, z)
	egg.pathZ = z
	egg.path =
		self.obstacles.planPath(egg.lateral, z, egg.fadeZ, egg.spec.halfLength, egg.spec.radius, egg.spec.tramples)
end

function RunwaySim._removeEgg(self: RunwaySim, egg: Egg, reason: EggRemoveReason, by: number?)
	self.eggs[egg.id] = nil
	for _, titan in self.titans do
		if titan.eggId == egg.id then
			-- Between laps: it lands at the start of its zone again (startTitan), unless the event is over.
			titan.eggId = nil
			titan.lastEggId = egg.id
		end
	end
	self:_emit({ type = "EggRemoved", id = egg.id, reason = reason, by = by })
end

-- Where an egg should land instead of its zone's chute: `z` down the runway and `lateral` across it. Either can be
-- left out. Used by the admin panel to drop an egg in front of a player.
export type Placement = { z: number?, lateral: number? }

-- Puts an egg weighing `kg` on the ground at the start of its zone, leaving at `spawnTime`, or where `placement`
-- says. `slot` is the lineup slot it comes from, if any; `variant` its mutation ("Molten": a magma egg), if any.
function RunwaySim._launch(
	self: RunwaySim,
	zoneId: number,
	rarity: string,
	kind: string,
	kg: number,
	spawnTime: number,
	wild: boolean,
	placement: Placement?,
	slot: Slot?,
	variant: string?
): Egg?
	local spec = EggSpec.get(zoneId, rarity, kg)
	if spec == nil then
		return nil
	end
	self.nextEggId += 1
	local startZ = spec.startZ
	local placedZ = placement and placement.z
	-- On the runway, and far enough before the end of the loop to be worth riding.
	if placedZ and placedZ == placedZ then
		startZ = math.clamp(placedZ, 0, Runway.LOOP_END - spec.radius * 4)
	end
	-- Clear of the banks, so a rider who gets on is not straight against one.
	local low, high = Runway.lateralRange(spec.halfLength, startZ)
	low = math.min(0, low + Tuning.EGG_SPAWN_EDGE_MARGIN)
	high = math.max(0, high - Tuning.EGG_SPAWN_EDGE_MARGIN)
	local lateral = low + self.random() * (high - low)
	local placedX = placement and placement.lateral
	if placedX and placedX == placedX then
		lateral = Runway.clampLateral(placedX, spec.halfLength, startZ)
	end
	local egg: Egg = {
		id = self.nextEggId,
		zone = zoneId,
		rarity = rarity,
		kind = kind,
		spec = spec,
		spawnTime = spawnTime,
		startZ = startZ,
		-- An egg dropped further down than its zone still gets a stretch of runway before it fades (but fades before
		-- the end of the loop).
		fadeZ = EggSpec.fadeZ(zoneId, startZ),
		lateral = 0,
		pathZ = startZ,
		path = nil :: any,
		wild = wild,
		slot = slot,
		riderId = nil,
		ownerId = nil,
		bounceTime = nil,
		crackAt = nil,
		slow = nil,
		variant = variant,
	}
	self:_setPath(egg, lateral, startZ)
	self.eggs[egg.id] = egg
	if placement == nil and not spec.titan then
		self.lastStartLaunch[zoneId] = math.max(self.lastStartLaunch[zoneId] or -math.huge, spawnTime)
	end
	local firstLap = slot == nil or not slot.launched
	if slot then
		slot.launched = true
	end
	self:_emit({
		type = "EggSpawned",
		egg = serialize(egg),
		wild = wild,
		-- (A Titan egg has an announcement of its own.)
		announce = firstLap and Rarities.Info[rarity].announce and not spec.titan,
	})
	return egg
end

-- Drops an extra egg at the start of a zone, now: a random rarity for the zone (rarer ones more often with server
-- luck), then one of the zone's eggs of that rarity. It rolls once, like a mid-cycle drop. `forcedRarity` and
-- `forcedKind` skip the random rolls; a forced egg must belong to the zone. `placement` drops it somewhere else on
-- the runway; it keeps its zone's rarity, size and stamina wherever it lands. `forcedKg` gives it that weight instead
-- of a rolled one.
function RunwaySim.spawnEgg(
	self: RunwaySim,
	zoneId: number,
	now: number,
	forcedRarity: string?,
	forcedKind: string?,
	placement: Placement?,
	forcedKg: number?
): Egg?
	local rarity: string
	local kind: string?
	if forcedKind then
		local place, placeRarity = EggSpec.placeOf(forcedKind)
		if place ~= zoneId or placeRarity == nil then
			return nil
		end
		rarity, kind = placeRarity, forcedKind
	else
		rarity = forcedRarity or EggSpec.rollRarity(zoneId, self.random(), self.luck)
		kind = EggSpec.pickEgg(zoneId, rarity, self.random())
	end
	if kind == nil then
		return nil
	end
	local kg = if forcedKg then Weight.clean(forcedKg) else self.weigh()
	return self:_launch(zoneId, rarity, kind, kg, now, true, placement)
end

-- Seconds a lineup egg of this spec takes from its zone's chute to its fade line.
local function lapTimeOf(zoneId: number, spec: EggSpec.Spec): number
	return (Runway.fadeZ(zoneId) - spec.startZ) / spec.rollSpeed
end

-- Rolls `count` lineup eggs for a zone, leaving the chute EggSpec.lineupGap seconds apart from `firstLaunch`.
function RunwaySim._rollSlots(
	self: RunwaySim,
	zoneId: number,
	count: number,
	firstLaunch: number,
	into: { Slot },
	rolled: { any }
)
	local gap = EggSpec.lineupGap(zoneId)
	for index = 1, count do
		local rarity = EggSpec.rollRarity(zoneId, self.random(), self.luck)
		local kind = EggSpec.pickEgg(zoneId, rarity, self.random())
		local spec = EggSpec.get(zoneId, rarity, self.weigh())
		if kind and spec then
			table.insert(into, {
				zone = zoneId,
				rarity = rarity,
				kind = kind,
				kg = spec.kg,
				nextLaunch = firstLaunch + (index - 1) * gap,
				lapTime = lapTimeOf(zoneId, spec),
			})
			table.insert(rolled, { zone = zoneId, rarity = rarity, kind = kind, kg = spec.kg })
		end
	end
end

-- Sunrise rare eggs for one zone: for each Secret or rarer rarity the zone has, a chance (EggSpec.sunriseRareChance,
-- raised by luck) that one of its lineup eggs is one. Each that comes up takes the place of a random ordinary egg of
-- the zone's lineup, `lineup[first]` onwards (`rolled` lists the same eggs in the same order).
function RunwaySim._rollSunriseRares(self: RunwaySim, zoneId: number, lineup: { Slot }, rolled: { any }, first: number)
	local ordinary = {}
	for index = first, #lineup do
		table.insert(ordinary, index)
	end
	for _, rarity in EggSpec.rareRarities() do
		if #ordinary == 0 then
			return
		end
		if EggSpec.hasRare(zoneId, rarity) and self.random() < EggSpec.sunriseRareChance(rarity, self.luck) then
			local kind = EggSpec.pickEgg(zoneId, rarity, self.random())
			if kind and EggSpec.get(zoneId, rarity) then
				local pick = math.clamp(math.floor(self.random() * #ordinary) + 1, 1, #ordinary)
				local index = table.remove(ordinary, pick) :: number
				local slot = lineup[index]
				-- It keeps the weight the ordinary egg was rolled.
				local spec = EggSpec.get(zoneId, rarity, slot.kg) :: EggSpec.Spec
				slot.rarity = rarity
				slot.kind = kind
				slot.lapTime = lapTimeOf(zoneId, spec)
				rolled[index] = { zone = zoneId, rarity = rarity, kind = kind, kg = slot.kg }
			end
		end
	end
end

-- Rolls every zone's lineup for a new day, with its sunrise rare eggs, and starts the day's rare rolls.
function RunwaySim._rollLineup(self: RunwaySim, now: number)
	local lineup: { Slot } = {}
	local rolled = {}
	for zoneId = 1, #Zones.List do
		local first = #lineup + 1
		self:_rollSlots(zoneId, EggSpec.lineupSize(zoneId), now, lineup, rolled)
		self:_rollSunriseRares(zoneId, lineup, rolled, first)
	end
	self.lineup = lineup
	self.nextRareRollAt = now + Tuning.RARE_ROLL_INTERVAL
	self:_emit({ type = "LineupRolled", eggs = rolled })
end

-- One daytime roll for Secret and rarer eggs: every zone with eggs of a rare rarity has a very small chance
-- (EggSpec.daytimeRareChance, raised by luck) of dropping one at its start now, which rolls once. There is no limit:
-- several zones can drop one on the same roll.
function RunwaySim._rollDaytimeRares(self: RunwaySim, now: number)
	for zoneId = 1, #Zones.List do
		for _, rarity in EggSpec.rareRarities() do
			if EggSpec.hasRare(zoneId, rarity) and self.random() < EggSpec.daytimeRareChance(rarity, self.luck) then
				local kind = EggSpec.pickEgg(zoneId, rarity, self.random())
				if kind then
					self:_launch(zoneId, rarity, kind, self.weigh(), now, true)
				end
			end
		end
	end
end

-- The zone's mid-cycle eggs still on the runway.
function RunwaySim._countWild(self: RunwaySim, zoneId: number): number
	local count = 0
	for _, egg in self.eggs do
		if egg.zone == zoneId and egg.wild and not egg.spec.titan then
			count += 1
		end
	end
	return count
end

-- An egg that cracked comes back at the start of its zone EGG_RESPAWN_DELAY later: a lineup egg by leaving the start
-- again sooner than its next lap, a mid-cycle egg as a new mid-cycle egg.
function RunwaySim._respawnSoon(self: RunwaySim, egg: Egg, now: number)
	if self.phase == "Closed" then
		return
	end
	local at = now + Tuning.EGG_RESPAWN_DELAY
	local slot = egg.slot
	local titan = self:_titanOf(egg.id, true)
	if titan then
		-- The Titan Egg event's egg lands again at the start of its zone.
		titan.nextLaunch = at
	elseif egg.spec.titan then
		-- Any other Titan egg (an admin's) does not come back.
		return
	elseif slot and self.lineup and table.find(self.lineup, slot) then
		slot.nextLaunch = math.min(slot.nextLaunch, at)
	elseif slot == nil then
		table.insert(self.respawns, {
			zone = egg.zone,
			rarity = egg.rarity,
			kind = egg.kind,
			kg = egg.spec.kg,
			at = at,
			variant = egg.variant,
		})
	end
end

-- An egg has just lost its rider, for `reason`.
function RunwaySim._leaveEgg(self: RunwaySim, egg: Egg, now: number, reason: RideEndReason)
	if reason == "FellOff" then
		-- Over the edge with its rider: gone. One nobody had claimed comes back like a cracked egg.
		self:_removeEgg(egg, "Fell", egg.ownerId)
		if egg.ownerId == nil then
			self:_respawnSoon(egg, now)
		end
		return
	end
	if egg.ownerId ~= nil then
		-- Already in the owner's inventory; it was only on the runway for them to ride.
		self:_removeEgg(egg, "Claimed", egg.ownerId)
		return
	end
	if self.phase == "Closed" then
		-- An egg that loses its rider while the runway is closed disappears like the rest.
		self:_removeEgg(egg, "Closure")
		return
	end
	local z = self:_eggZ(egg, now)
	if z >= egg.fadeZ then
		-- Ridden past its fade line: with nobody on it, it fades like any other.
		self:_removeEgg(egg, "Faded")
		return
	end
	self:_setPath(egg, egg.lateral, z)
	-- Running out of stamina cracks an egg (the rider lost their balance, so it bounces and cracks open), and so does a
	-- Titan egg rolling over it. One a meteor knocked its rider off rolls on.
	local cracking = reason == "ThrownOff" or reason == "Trampled"
	if cracking then
		egg.bounceTime = now
		egg.crackAt = now + Tuning.CRACK_BOUNCE_TIME
	end
	self:_emit({ type = "EggLeft", id = egg.id, time = now, lateral = egg.lateral, cracking = cracking })
end

----------------------------------------------------------------------------------------------------------------
-- Stamina

function RunwaySim._regenRate(_self: RunwaySim, rider: Rider): number
	return rider.maxStamina * Tuning.STAMINA_REGEN_FRACTION
end

function RunwaySim._setStamina(self: RunwaySim, rider: Rider, value: number, now: number, rate: number)
	rider.staminaValue = math.clamp(value, 0, rider.maxStamina)
	rider.staminaTime = now
	rider.staminaRate = rate
	self:_emit({
		type = "StaminaChanged",
		rider = rider.id,
		value = rider.staminaValue,
		time = now,
		rate = rate,
		max = rider.maxStamina,
	})
end

function RunwaySim.getStamina(self: RunwaySim, riderId: number, now: number): number
	local rider = self.riders[riderId]
	if rider == nil then
		return 0
	end
	return StaminaMath.current(rider.staminaValue, rider.staminaTime, rider.staminaRate, rider.maxStamina, now)
end

----------------------------------------------------------------------------------------------------------------
-- Riders

-- Registers a player. They start with full stamina.
function RunwaySim.addRider(self: RunwaySim, riderId: number, maxStamina: number, agility: number, now: number)
	local rider: Rider = {
		id = riderId,
		maxStamina = maxStamina,
		agility = agility,
		staminaValue = maxStamina,
		staminaTime = now,
		staminaRate = 0,
		eggId = nil,
		ride = nil,
		stunnedUntil = 0,
		lastMountRequest = -math.huge,
		lastLeaveTime = nil,
		lastLeaveVoluntary = false,
		lastLeftEggId = nil,
		combo = 0,
		onPet = false,
		petDrain = Tuning.PET_RIDE_DRAIN,
		petEmptyAt = math.huge,
		petHits = {},
		petSpot = nil,
		petSpotAt = -math.huge,
	}
	self.riders[riderId] = rider
	self:_setStamina(rider, maxStamina, now, self:_regenRate(rider))
end

function RunwaySim.getRider(self: RunwaySim, riderId: number): Rider?
	return self.riders[riderId]
end

-- Changes a player's Max Stamina (an upgrade, for example) without touching their current stamina.
function RunwaySim.setMaxStamina(self: RunwaySim, riderId: number, maxStamina: number, now: number)
	local rider = self.riders[riderId]
	if rider == nil then
		return
	end
	local current = self:getStamina(riderId, now)
	rider.maxStamina = maxStamina
	self:_restartStamina(rider, current, now)
end

-- Sets a rider's stamina, draining it while they ride an unclaimed egg or a pet, and refilling it otherwise.
function RunwaySim._restartStamina(self: RunwaySim, rider: Rider, value: number, now: number)
	local ride = rider.ride
	local onEgg = ride ~= nil and not ride.claimed
	local onPet = rider.onPet and rider.eggId == nil
	local rate = if ride and onEgg then -ride.drain elseif onPet then -rider.petDrain else self:_regenRate(rider)
	self:_setStamina(rider, value, now, rate)
	if ride and onEgg then
		ride.emptyAt = now + StaminaMath.timeUntilEmpty(rider.staminaValue, ride.drain)
	end
	rider.petEmptyAt = if onPet then now + StaminaMath.timeUntilEmpty(rider.staminaValue, rider.petDrain) else math.huge
end

-- The player gets on their pet (`onPet`), or off it. Riding the pet costs `drain` stamina a second (Shared/PetWorth
-- .rideDrain; Tuning.PET_RIDE_DRAIN if not given); when it runs out the pet bucks them off (a PetBucked event).
-- Returns false, changing nothing, if they are too tired to get on (less than Tuning.PET_RIDE_MIN_SECONDS of riding
-- left) or are riding an egg.
function RunwaySim.setOnPet(self: RunwaySim, riderId: number, onPet: boolean, now: number, drain: number?): boolean
	local rider = self.riders[riderId]
	if rider == nil then
		return false
	end
	if onPet == rider.onPet then
		return true
	end
	local stamina = self:getStamina(riderId, now)
	local cost = if drain and drain == drain and drain > 0 then drain else Tuning.PET_RIDE_DRAIN
	if onPet and (rider.eggId ~= nil or stamina < cost * Tuning.PET_RIDE_MIN_SECONDS) then
		return false
	end
	rider.onPet = onPet
	if onPet then
		rider.petDrain = cost
		rider.petHits = {}
	end
	self:_restartStamina(rider, stamina, now)
	return true
end

-- Fills a player's stamina to their Max Stamina. A ride in progress keeps draining from the new value.
function RunwaySim.refillStamina(self: RunwaySim, riderId: number, now: number)
	local rider = self.riders[riderId]
	if rider == nil then
		return
	end
	self:_restartStamina(rider, rider.maxStamina, now)
end

function RunwaySim._endRide(self: RunwaySim, rider: Rider, now: number, reason: RideEndReason)
	local eggId = rider.eggId
	if eggId == nil then
		return
	end
	local egg = self.eggs[eggId]

	local stamina = self:getStamina(rider.id, now)
	rider.eggId = nil
	rider.ride = nil
	self:_setStamina(rider, stamina, now, self:_regenRate(rider))

	if reason == "ThrownOff" or reason == "Knocked" or reason == "Trampled" then
		rider.stunnedUntil = now + Tuning.STUN_TIME
	end
	rider.lastLeaveTime = now
	rider.lastLeaveVoluntary = reason == "Dismount"
	rider.lastLeftEggId = eggId

	self:_emit({
		type = "RideEnded",
		rider = rider.id,
		reason = reason,
		id = eggId,
		zone = if egg then egg.zone else 0,
		rarity = if egg then egg.rarity else "",
		kind = if egg then egg.kind else "",
	})

	if egg then
		egg.riderId = nil
		self:_leaveEgg(egg, now, reason)
	end
end

-- The claim meter is full: the egg goes into the rider's inventory now. The rider stays on and keeps rolling until
-- they get off; from here on the ride is only for show, so it costs no stamina and cannot throw them off.
function RunwaySim._claim(self: RunwaySim, rider: Rider, ride: Ride, now: number)
	local egg = self.eggs[rider.eggId :: number]
	if egg == nil then
		return
	end
	egg.ownerId = rider.id
	ride.claimed = true
	ride.drain = 0
	ride.claimAt = math.huge
	ride.emptyAt = math.huge
	self:_setStamina(rider, self:getStamina(rider.id, now), now, self:_regenRate(rider))
	self:_emit({
		type = "Claimed",
		rider = rider.id,
		id = egg.id,
		zone = egg.zone,
		rarity = egg.rarity,
		kind = egg.kind,
		kg = egg.spec.kg,
		variant = egg.variant,
		titan = egg.spec.titan,
	})
	local titan = self:_titanOf(egg.id)
	if titan and titan.claimedBy == nil then
		-- This Titan egg is won: it lands no more.
		titan.claimedBy = rider.id
		self:_emit({
			type = "TitanClaimed",
			titanId = titan.titanId,
			rider = rider.id,
			zone = egg.zone,
			rarity = egg.rarity,
			kind = egg.kind,
			kg = egg.spec.kg,
		})
	end
end

-- The egg slows down for `duration` seconds (Shared/EggMotion), on top of any slow-down it is already in.
function RunwaySim._slowEgg(self: RunwaySim, egg: Egg, now: number, duration: number)
	if duration <= 0 then
		return
	end
	local slow = EggMotion.addSlow(egg.slow, now, duration)
	egg.slow = slow
	self:_emit({ type = "EggSlowed", id = egg.id, slow = slow })
end

-- What running into something costs a rider (Tuning.HIT_EFFECTS): stamina, unless the egg is already claimed, and a
-- slow-down.
function RunwaySim._payForHit(self: RunwaySim, rider: Rider, egg: Egg, effectName: string, now: number)
	local ride = rider.ride
	local effect = Tuning.HIT_EFFECTS[effectName]
	if ride == nil or effect == nil then
		return
	end
	if not ride.claimed and effect.stamina > 0 then
		-- Out of stamina now means thrown off on the next step, as usual. (A claimed egg's ride costs nothing.)
		local stamina = math.max(0, self:getStamina(rider.id, now) - egg.spec.requirement * effect.stamina)
		self:_restartStamina(rider, stamina, now)
	end
	self:_slowEgg(egg, now, effect.slow)
end

-- The egg is pressed against a bank: it bounces back toward the middle, which costs its rider.
function RunwaySim._bounceOffEdge(self: RunwaySim, rider: Rider, egg: Egg, now: number)
	local ride = rider.ride
	if ride == nil or now - ride.lastEdgeAt < Tuning.WALL_BOUNCE_COOLDOWN then
		return
	end
	ride.lastEdgeAt = now
	local side = if egg.lateral >= 0 then 1 else -1
	local limit = Runway.maxLateral(egg.spec.halfLength, self:_eggZ(egg, now), side)
	egg.lateral = side * math.max(0, limit - Tuning.WALL_KNOCKBACK)
	ride.lateralTime = now
	self:_emit({ type = "EdgeHit", rider = rider.id, id = egg.id, lateral = egg.lateral, time = now })
	self:_payForHit(rider, egg, "Wall", now)
end

-- The egg is pressed against the edge where a gap in the banks is: nothing stops it, so it goes over with its rider
-- (decided 25 Nov 2026). The ride ends; the egg is gone (see _leaveEgg).
function RunwaySim._fallOffEdge(self: RunwaySim, rider: Rider, _egg: Egg, now: number)
	self:_endRide(rider, now, "FellOff")
end

-- The egg is pressed against the side of the runway: over the edge at a gap, `slack` studs either way; otherwise it
-- bounces off the bank.
function RunwaySim._reachEdge(self: RunwaySim, rider: Rider, egg: Egg, now: number, slack: number)
	local side = if egg.lateral >= 0 then 1 else -1
	if Runway.overGap(side, self:_eggZ(egg, now), slack) then
		self:_fallOffEdge(rider, egg, now)
	else
		self:_bounceOffEdge(rider, egg, now)
	end
end

-- The rider's device says their egg hit the side of the runway. It is believed if the egg was near the side about
-- then (the report has crossed the network): it goes over the edge if there was a gap there about then, and bounces
-- off the bank otherwise. Returns whether it counted.
function RunwaySim.reportEdge(self: RunwaySim, riderId: number, now: number): boolean
	local rider = self.riders[riderId]
	local ride = rider and rider.ride
	local egg = if rider and rider.eggId then self.eggs[rider.eggId] else nil
	if rider == nil or ride == nil or egg == nil or now - ride.lastEdgeAt < Tuning.WALL_BOUNCE_COOLDOWN then
		return false
	end
	local reach = rider.agility * Tuning.HIT_REPORT_SLACK + 3
	local side = if egg.lateral >= 0 then 1 else -1
	if math.abs(egg.lateral) < Runway.maxLateral(egg.spec.halfLength, self:_eggZ(egg, now), side) - reach then
		return false
	end
	self:_reachEdge(rider, egg, now, egg.spec.rollSpeed * Tuning.HIT_REPORT_SLACK)
	return true
end

-- A player asks to jump onto an egg. `inReach` is RunwayService's verdict on whether the player's character is
-- close enough to the egg. Returns whether the ride started and, if not, why.
function RunwaySim.requestMount(
	self: RunwaySim,
	riderId: number,
	eggId: number,
	now: number,
	inReach: boolean
): (boolean, string?)
	local rider = self.riders[riderId]
	if rider == nil then
		return false, "NoRider"
	end
	if now - rider.lastMountRequest < Tuning.MOUNT_REQUEST_COOLDOWN then
		return false, "TooSoon"
	end
	rider.lastMountRequest = now

	if rider.eggId ~= nil then
		return false, "AlreadyRiding"
	end
	if now < rider.stunnedUntil then
		return false, "Stunned"
	end
	local egg = self.eggs[eggId]
	if egg == nil then
		return false, "NoEgg"
	end
	if egg.crackAt ~= nil then
		return false, "Cracking"
	end
	if egg.riderId ~= nil then
		-- Duels will start here once they are built.
		return false, "Occupied"
	end
	if egg.ownerId ~= nil then
		return false, "Claimed"
	end
	if not inReach then
		return false, "TooFar"
	end

	local stamina = self:getStamina(riderId, now)

	-- Hop combo: landing on a different egg soon after jumping off one refunds some stamina.
	local hopped = rider.lastLeaveVoluntary
		and rider.lastLeaveTime ~= nil
		and now - rider.lastLeaveTime <= Tuning.HOP_COMBO_WINDOW
		and rider.lastLeftEggId ~= eggId
	if hopped then
		stamina = math.min(rider.maxStamina, stamina + rider.maxStamina * Tuning.HOP_COMBO_REFUND)
		rider.combo += 1
	else
		rider.combo = 0
	end
	rider.lastLeaveTime = nil

	local spec = egg.spec
	local ride: Ride = {
		startTime = now,
		startStamina = stamina,
		drain = spec.drain,
		claimAt = now + spec.claimTime,
		emptyAt = now + StaminaMath.timeUntilEmpty(stamina, spec.drain),
		lateralTime = now,
		hits = {},
		lastZ = self:_eggZ(egg, now),
		claimed = false,
		lastEdgeAt = -math.huge,
	}
	-- From here the rider steers, starting from wherever the egg's path had taken it (a little way in from a bank).
	egg.lateral = Runway.mountLateral(self:eggLateral(egg, now), egg.spec.halfLength, self:_eggZ(egg, now))
	rider.ride = ride
	rider.eggId = eggId
	egg.riderId = riderId
	-- Off their pet, if they were on one (RunwayService sends it away).
	rider.onPet = false
	rider.petEmptyAt = math.huge

	self:_setStamina(rider, stamina, now, -spec.drain)
	self:_emit({ type = "EggMounted", id = eggId, rider = riderId, time = now })
	self:_emit({
		type = "RideStarted",
		rider = riderId,
		id = eggId,
		startTime = now,
		startStamina = stamina,
		drain = spec.drain,
		claimTime = spec.claimTime,
		combo = rider.combo,
	})
	return true, nil
end

-- The rider jumps off on purpose.
function RunwaySim.requestDismount(self: RunwaySim, riderId: number, now: number)
	local rider = self.riders[riderId]
	if rider and rider.eggId ~= nil then
		self:_endRide(rider, now, "Dismount")
	end
end

-- The rider's character died.
function RunwaySim.killRider(self: RunwaySim, riderId: number, now: number)
	local rider = self.riders[riderId]
	if rider and rider.eggId ~= nil then
		self:_endRide(rider, now, "Died")
	end
end

-- The player left the game.
function RunwaySim.removeRider(self: RunwaySim, riderId: number, now: number)
	local rider = self.riders[riderId]
	if rider == nil then
		return
	end
	if rider.eggId ~= nil then
		self:_endRide(rider, now, "Left")
	end
	self.riders[riderId] = nil
end

-- The rider's client reports where it has steered the egg. The move is capped at the rider's Agility, so a
-- cheating client cannot teleport the egg sideways. Returns the egg if the report was used. Reaching the side of the
-- runway is dealt with on the next step.
function RunwaySim.setLateral(self: RunwaySim, riderId: number, x: number, now: number): Egg?
	local rider = self.riders[riderId]
	if rider == nil or rider.ride == nil or rider.eggId == nil then
		return nil
	end
	local egg = self.eggs[rider.eggId]
	if egg == nil then
		return nil
	end
	-- Reject NaN and infinity.
	if x ~= x or math.abs(x) == math.huge then
		return nil
	end

	local ride = rider.ride
	local elapsed = math.max(0, now - ride.lateralTime)
	local maxMove = rider.agility * elapsed * 1.5 + 2
	local target = Runway.clampLateral(x, egg.spec.halfLength, self:_eggZ(egg, now))
	egg.lateral += math.clamp(target - egg.lateral, -maxMove, maxMove)
	ride.lateralTime = now
	return egg
end

----------------------------------------------------------------------------------------------------------------
-- Obstacles

-- Someone ran into an obstacle: it (and its copies) shakes and goes, and is out of everyone's way until it comes back.
-- Hit again before then (two riders at about the same moment), it goes from the first hit.
function RunwaySim._knock(self: RunwaySim, obstacle: Obstacles.Obstacle, now: number)
	if Obstacles.isKnocked(obstacle, self.knocked, now) then
		return
	end
	self.knocked[obstacle.original] = now
	self:_emit({ type = "ObstacleKnocked", obstacle = obstacle.original, time = now })
end

-- Whether an obstacle was out of the way `slack` seconds ago: a rider's device that saw them hit it may not have
-- heard yet that someone else knocked it a moment before.
function RunwaySim._goneBefore(self: RunwaySim, obstacle: Obstacles.Obstacle, now: number, slack: number): boolean
	return Obstacles.isKnocked(obstacle, self.knocked, now - slack)
end

-- A ridden egg ran into an obstacle: the rider pays for it (stamina, and a slow-down; never their life), and the
-- obstacle is knocked. The egg rolls on through it, slowed, where its rider steered it. An egg heavy enough to trample
-- it knocks it flat and rolls on as before, which costs its rider nothing.
function RunwaySim._hitObstacle(self: RunwaySim, rider: Rider, egg: Egg, obstacle: Obstacles.Obstacle, now: number)
	local ride = rider.ride
	if ride == nil then
		return
	end
	ride.hits[obstacle.id] = true
	self:_knock(obstacle, now)
	local trampled = egg.spec.tramples
	self:_emit({
		type = "ObstacleHit",
		rider = rider.id,
		id = egg.id,
		obstacle = obstacle.id,
		tier = obstacle.tier,
		time = now,
		trampled = trampled,
	})

	if not trampled then
		self:_payForHit(rider, egg, obstacle.tier, now)
	end
end

-- Eggs heavy enough to trample obstacles, with nobody on them, roll straight through every obstacle in their way,
-- knocking it flat. (A ridden one is checked like any ridden egg: _checkObstacles.)
function RunwaySim._trampleObstacles(self: RunwaySim, now: number)
	for _, egg in self.eggs do
		if egg.spec.tramples and egg.riderId == nil and egg.crackAt == nil then
			local z = self:_eggZ(egg, now)
			local lateral = self:eggLateral(egg, now)
			-- One at a time: a knocked obstacle is no longer found, so the next one in the way is.
			for _ = 1, 8 do
				local obstacle =
					self.obstacles.hitAt(lateral, z, egg.spec.halfLength, egg.spec.radius, now, 0, self.knocked)
				if obstacle == nil then
					break
				end
				self:_knock(obstacle, now)
			end
		end
	end
end

-- The rider's device says their egg hit an obstacle. It is believed if the egg was near the obstacle about then
-- (the report has crossed the network) and the obstacle was in the way. Returns whether the hit counted.
function RunwaySim.reportHit(self: RunwaySim, riderId: number, obstacleId: number, now: number): boolean
	local rider = self.riders[riderId]
	local ride = rider and rider.ride
	local egg = if rider and rider.eggId then self.eggs[rider.eggId] else nil
	local obstacle = self.obstacles.get(obstacleId)
	if rider == nil or ride == nil or egg == nil or obstacle == nil or ride.hits[obstacleId] then
		return false
	end
	local slack = Tuning.HIT_REPORT_SLACK
	local z = self:_eggZ(egg, now)
	local reachZ = egg.spec.radius + egg.spec.rollSpeed * slack
	local reachX = egg.spec.halfLength + rider.agility * slack + 3
	if math.abs(z - obstacle.z) > obstacle.hz + reachZ or math.abs(egg.lateral - obstacle.x) > obstacle.hx + reachX then
		return false
	end
	if not self.obstacles.activeAround(obstacle, now, slack) or self:_goneBefore(obstacle, now, slack) then
		return false
	end
	self:_hitObstacle(rider, egg, obstacle, now)
	return true
end

-- The server's own check: an egg well inside an obstacle has hit it, whatever its rider's device says.
function RunwaySim._checkObstacles(self: RunwaySim, now: number)
	for _, rider in self.riders do
		local ride = rider.ride
		local egg = if rider.eggId then self.eggs[rider.eggId] else nil
		if ride and egg then
			local z = self:_eggZ(egg, now)
			if z < ride.lastZ - Runway.LOOP_LENGTH / 2 then
				-- Carried back one loop: the obstacles ahead can be hit again.
				ride.hits = {}
			end
			ride.lastZ = z
			local obstacle = self.obstacles.hitAt(
				egg.lateral,
				z,
				egg.spec.halfLength,
				egg.spec.radius,
				now,
				Tuning.HIT_BACKUP_INSET,
				self.knocked
			)
			if obstacle and not ride.hits[obstacle.id] then
				self:_hitObstacle(rider, egg, obstacle, now)
			end
		end
	end
end

-- Obstacles back where they were: forgotten.
function RunwaySim._returnKnocked(self: RunwaySim, now: number)
	for original, at in self.knocked do
		if now >= at + Obstacles.Config.KNOCK_RETURN then
			self.knocked[original] = nil
		end
	end
end

-- Every obstacle knocked and not back yet, for a player who has just joined: { obstacle = original id, time }.
function RunwaySim.knockedObstacles(self: RunwaySim, now: number): { { obstacle: number, time: number } }
	local list = {}
	for original, at in self.knocked do
		if now < at + Obstacles.Config.KNOCK_RETURN then
			table.insert(list, { obstacle = original, time = at })
		end
	end
	return list
end

----------------------------------------------------------------------------------------------------------------
-- Pets running into obstacles (decided 26 Nov 2026)

-- Whether a rider is on their pet (and not on an egg), where it can run into things.
local function onPetNow(rider: Rider?): boolean
	return rider ~= nil and rider.onPet and rider.eggId == nil
end

-- Whether the rider's pet ran into this obstacle a moment ago, so this is the same hit.
local function petHitRecently(rider: Rider, obstacle: Obstacles.Obstacle, now: number): boolean
	local at = rider.petHits[obstacle.id]
	return at ~= nil and now - at < Obstacles.Config.KNOCK_RETURN
end

-- A rider's pet ran into an obstacle: it costs them its share of PET_HIT_BASIS seconds of their pet's riding
-- (Tuning.HIT_EFFECTS; out of stamina, the pet bucks them off on the next step), their device slows the pet for the
-- tier's time, and the obstacle is knocked. A pet `petBulk` studs big tramples an obstacle around its size or smaller
-- (Shared/Obstacles.petTramples, decided 27 Nov 2026): it knocks it flat, which costs nothing.
function RunwaySim._petHit(self: RunwaySim, rider: Rider, obstacle: Obstacles.Obstacle, now: number, petBulk: number?)
	local effect = Tuning.HIT_EFFECTS[obstacle.tier]
	if effect == nil then
		return
	end
	rider.petHits[obstacle.id] = now
	self:_knock(obstacle, now)
	local trampled = Obstacles.petTramples(obstacle, petBulk)
	local cost = if trampled then 0 else rider.petDrain * effect.stamina * Tuning.PET_HIT_BASIS
	if cost > 0 then
		self:_restartStamina(rider, math.max(0, self:getStamina(rider.id, now) - cost), now)
	end
	self:_emit({
		type = "PetHit",
		rider = rider.id,
		obstacle = obstacle.id,
		tier = obstacle.tier,
		cost = cost,
		slow = if trampled then 0 else effect.slow,
		time = now,
		trampled = trampled,
	})
end

-- The rider's device says their pet ran into an obstacle, and the server sees their pet at `spot`. It is believed if
-- the pet was near the obstacle about then (the report has crossed the network, and the server's view of the pet
-- lags a little) and the obstacle was in the way. Returns whether the hit counted.
function RunwaySim.reportPetHit(
	self: RunwaySim,
	riderId: number,
	obstacleId: number,
	spot: PetSpot,
	now: number
): boolean
	local rider = self.riders[riderId]
	local obstacle = self.obstacles.get(obstacleId)
	if rider == nil or not onPetNow(rider) or obstacle == nil or petHitRecently(rider, obstacle, now) then
		return false
	end
	local slack = Tuning.HIT_REPORT_SLACK
	local reach = spot.speed * slack + 3
	if
		math.abs(spot.z - obstacle.z) > obstacle.hz + spot.reachZ + reach
		or math.abs(spot.lateral - obstacle.x) > obstacle.hx + spot.reachX + reach
	then
		return false
	end
	if not self.obstacles.activeAround(obstacle, now, slack) or self:_goneBefore(obstacle, now, slack) then
		return false
	end
	self:_petHit(rider, obstacle, now, spot.bulk)
	return true
end

-- The server's own check of a pet rider at `spot`: a pet well inside an obstacle has hit it, whatever its rider's
-- device says.
function RunwaySim.checkPet(self: RunwaySim, riderId: number, spot: PetSpot, now: number)
	local rider = self.riders[riderId]
	if rider == nil or not onPetNow(rider) then
		return
	end
	-- Remembered for the Titan eggs and meteors (the next step).
	rider.petSpot = spot
	rider.petSpotAt = now
	local obstacle =
		self.obstacles.hitAt(spot.lateral, spot.z, spot.reachX, spot.reachZ, now, Tuning.HIT_BACKUP_INSET, self.knocked)
	if obstacle and not petHitRecently(rider, obstacle, now) then
		self:_petHit(rider, obstacle, now, spot.bulk)
	end
end

----------------------------------------------------------------------------------------------------------------
-- Server events: the Titan Egg and Magma Rain (decided 1 Dec 2026; Config/Events)

-- How long the server's view of a pet rider is good for (checkPet refreshes it every step).
local PET_SPOT_FRESH = 0.5

-- Where a rider's pet is, if they are on it and the server saw it a moment ago.
local function petSpotNow(rider: Rider, now: number): PetSpot?
	local spot = rider.petSpot
	if spot == nil or not onPetNow(rider) or now - rider.petSpotAt > PET_SPOT_FRESH then
		return nil
	end
	return spot
end

-- How far a point `dx` across and `dz` along the runway from the middle of a box `halfX` by `halfZ` is outside it (0
-- inside it).
local function gapOutside(dx: number, dz: number, halfX: number, halfZ: number): number
	local outX = math.max(0, math.abs(dx) - halfX)
	local outZ = math.max(0, math.abs(dz) - halfZ)
	return math.sqrt(outX * outX + outZ * outZ)
end

-- How fast an egg is rolling now, in studs a second (slower for a moment after running into something).
function RunwaySim._speedNow(_self: RunwaySim, egg: Egg, now: number): number
	return egg.spec.rollSpeed * EggMotion.speedFactor(egg.slow, now)
end

-- A Titan egg or a meteor (`by`) knocks a rider off their pet. They are off it at once; RunwayService sends it away
-- and their device throws them into a leap.
function RunwaySim._knockOffPet(self: RunwaySim, rider: Rider, now: number, by: string)
	rider.onPet = false
	rider.petSpot = nil
	self:_restartStamina(rider, self:getStamina(rider.id, now), now)
	self:_emit({ type = "PetKnocked", rider = rider.id, by = by })
end

-- A Titan egg rolls over an egg: it is flattened, bouncing once and cracking like an egg whose rider ran out of
-- stamina (and coming back the same way). Its rider, if any, is knocked off.
function RunwaySim._flatten(self: RunwaySim, egg: Egg, now: number)
	local rider = if egg.riderId then self.riders[egg.riderId] else nil
	if rider then
		self:_endRide(rider, now, "Trampled")
		return
	end
	if egg.ownerId ~= nil then
		self:_removeEgg(egg, "Claimed", egg.ownerId)
		return
	end
	self:_setPath(egg, self:eggLateral(egg, now), self:_eggZ(egg, now))
	egg.bounceTime = now
	egg.crackAt = now + Tuning.CRACK_BOUNCE_TIME
	self:_emit({ type = "EggLeft", id = egg.id, time = now, lateral = egg.lateral, cracking = true })
end

-- Titan eggs trample whoever is in their way (decided 1 Dec 2026: "it would trample over anyone infront of them,
-- knocking them off their eggs or pets"). An egg a Titan catches up with (ahead of the Titan's middle, touching it, and
-- rolling slower than it) is flattened, as is everything under a Titan as it lands; anyone on a pet it touches is
-- knocked off. (An egg overtaking a Titan from behind passes through it.)
function RunwaySim._checkTitans(self: RunwaySim, now: number)
	for _, titan in self.eggs do
		if not titan.spec.titan or titan.crackAt ~= nil or self.eggs[titan.id] ~= titan then
			continue
		end
		local titanZ = self:_eggZ(titan, now)
		local titanX = self:eggLateral(titan, now)
		local speed = self:_speedNow(titan, now)
		local landing = now - titan.spawnTime < Events.TITAN.landTime
		for _, egg in self.eggs do
			if egg == titan or egg.spec.titan or egg.crackAt ~= nil then
				continue
			end
			local dz = Runway.nearestImage(self:_eggZ(egg, now), titanZ) - titanZ
			local touching = math.abs(dz) < titan.spec.radius + egg.spec.radius
				and math.abs(self:eggLateral(egg, now) - titanX) < titan.spec.halfLength + egg.spec.halfLength
			if touching and (landing or (dz >= 0 and self:_speedNow(egg, now) < speed)) then
				self:_flatten(egg, now)
			end
		end
		for _, rider in self.riders do
			local spot = petSpotNow(rider, now)
			if spot then
				local dz = Runway.nearestImage(spot.z, titanZ) - titanZ
				if
					math.abs(dz) < titan.spec.radius + spot.reachZ
					and math.abs(spot.lateral - titanX) < titan.spec.halfLength + spot.reachX
				then
					self:_knockOffPet(rider, now, "Titan")
				end
			end
		end
	end
end

-- The Titan egg (of the Titan Egg event) whose egg on the runway this is, or with `last`, whose egg it was last.
function RunwaySim._titanOf(self: RunwaySim, eggId: number, last: boolean?): Titan?
	for _, titan in self.titans do
		if (if last then titan.lastEggId else titan.eggId) == eggId then
			return titan
		end
	end
	return nil
end

-- Lands a Titan egg at the start of its zone now (`first`: its first landing).
function RunwaySim._landTitan(self: RunwaySim, titan: Titan, now: number, first: boolean): Egg?
	local egg = self:_launch(titan.zone, titan.rarity, titan.kind, titan.kg, now, false)
	if egg == nil then
		return nil
	end
	titan.eggId = egg.id
	titan.nextLaunch = nil
	self:_emit({
		type = "TitanLanded",
		titanId = titan.titanId,
		id = egg.id,
		zone = titan.zone,
		rarity = titan.rarity,
		kind = titan.kind,
		kg = titan.kg,
		first = first,
	})
	return egg
end

-- Lands a Titan egg of the Titan Egg event: one of a zone's eggs (`kind`, of `rarity`), weighing `kg` (kept to a
-- Titanic weight: 50 million kg or more), lands at the start of the zone now. It rolls down it lap after lap, and lands
-- again a few seconds after cracking or going over the edge, until someone claims it or the event ends. Several can be
-- on at once (each call adds one). Returns the egg, or nil if that egg cannot drop in that zone.
function RunwaySim.startTitan(
	self: RunwaySim,
	zoneId: number,
	rarity: string,
	kind: string,
	kg: number,
	now: number
): Egg?
	local weight = math.max(Weight.clean(kg), Weight.Config.TITANIC_KG)
	if EggSpec.get(zoneId, rarity, weight) == nil or not table.find(EggSpec.eggsOf(zoneId, rarity), kind) then
		return nil
	end
	self.nextTitanId += 1
	local titan: Titan = {
		titanId = self.nextTitanId,
		zone = zoneId,
		rarity = rarity,
		kind = kind,
		kg = weight,
		eggId = nil,
		lastEggId = nil,
		nextLaunch = nil,
		claimedBy = nil,
		over = false,
	}
	self.titans[titan.titanId] = titan
	return self:_landTitan(titan, now, true)
end

-- Ends the Titan Egg event: its eggs land no more, and go now unless someone is riding one (they can still claim it).
function RunwaySim.stopTitan(self: RunwaySim)
	for _, titan in self.titans do
		titan.over = true
		local egg = if titan.eggId then self.eggs[titan.eggId] else nil
		if egg and egg.riderId == nil then
			self:_removeEgg(egg, "Closure")
		end
	end
end

-- The Titan Egg event's eggs still to be won (not claimed, and the event not over for them), oldest first.
function RunwaySim.getTitans(self: RunwaySim): { Titan }
	local list = {}
	for _, titan in self.titans do
		if not titan.over and titan.claimedBy == nil then
			table.insert(list, titan)
		end
	end
	table.sort(list, function(a, b)
		return a.titanId < b.titanId
	end)
	return list
end

-- Starts or stops Magma Rain. Meteors already falling still land.
function RunwaySim.setMagmaRain(self: RunwaySim, on: boolean, now: number)
	if on == self.magma then
		return
	end
	self.magma = on
	self.nextMeteorAt = if on then now + Events.MAGMA.meteorEvery * 0.5 * self.random() else nil
end

-- Whether it is raining meteors.
function RunwaySim.isMagmaRain(self: RunwaySim): boolean
	return self.magma
end

-- Tells the rules where every player is (RunwayService, every step), so Magma Rain's meteors fall where they can see
-- them: `id` (as for riders), and where they are across (`lateral`) and down (`z`) the runway, at their egg while they
-- ride one. A player at the hub has a `z` below 0.
function RunwaySim.setWatchers(self: RunwaySim, watchers: { Watcher })
	self.watchers = watchers
end

-- Where a new meteor will land at `landAt` (Events.MAGMA): near a player picked at random (setWatchers), on the runway
-- in front of them (from the start of the runway, for a player at the hub): at the egg or pet they ride (`atRiders` of
-- the time, when they ride one), at an egg nobody is riding in front of them (`atEggs`, when there is one), or anywhere
-- in front of them. With nobody in the game, at an egg nobody is riding. Nil if there is nothing to aim at.
function RunwaySim._meteorTarget(self: RunwaySim, now: number, landAt: number): (number?, number?)
	local magma = Events.MAGMA
	local function pick<T>(list: { T }): T
		return list[math.clamp(math.floor(self.random() * #list) + 1, 1, #list)]
	end
	local function scattered(lateral: number, z: number, scatter: number): (number, number)
		return lateral + (self.random() * 2 - 1) * scatter, z + (self.random() * 2 - 1) * scatter
	end
	-- Where an egg will be when the meteor lands: across and down the runway.
	local function eggAt(egg: Egg): (number, number)
		local z = Runway.wrapZ(EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, landAt, egg.slow))
		return if egg.riderId then egg.lateral else self.obstacles.lateralAt(egg.path, z), z
	end
	-- An egg nobody is riding that will still be on the runway when the meteor lands.
	local function free(egg: Egg): boolean
		return egg.riderId == nil
			and egg.ownerId == nil
			and egg.crackAt == nil
			and not egg.spec.titan
			and EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, landAt, egg.slow) < egg.fadeZ
	end

	local watchers = self.watchers
	if #watchers == 0 then
		local eggs = {}
		for _, egg in self.eggs do
			if free(egg) then
				table.insert(eggs, egg)
			end
		end
		if #eggs == 0 then
			return nil, nil
		end
		local lateral, z = eggAt(pick(eggs))
		return scattered(lateral, z, magma.eggScatter)
	end

	local watcher = pick(watchers)
	local rider = self.riders[watcher.id]
	local roll = self.random()
	if rider and roll < magma.atRiders then
		-- At the egg or the pet they ride.
		local egg = if rider.eggId then self.eggs[rider.eggId] else nil
		if egg then
			local lateral, z = eggAt(egg)
			return scattered(lateral, z, magma.riderScatter)
		end
		local spot = petSpotNow(rider, now)
		if spot then
			return scattered(spot.lateral, spot.z + spot.speed * (landAt - now) * magma.petLead, magma.riderScatter)
		end
	end
	local from = math.max(watcher.z, 0)
	if roll < magma.atRiders + magma.atEggs then
		-- At an egg nobody is riding in front of them.
		local eggs = {}
		for _, egg in self.eggs do
			if free(egg) then
				local lateral, z = eggAt(egg)
				local ahead = Runway.nearestImage(z, from) - from
				if ahead >= magma.nearest and ahead <= magma.farthest then
					table.insert(eggs, { lateral = lateral, z = z })
				end
			end
		end
		if #eggs > 0 then
			local target = pick(eggs)
			return scattered(target.lateral, target.z, magma.eggScatter)
		end
	end
	-- Anywhere on the runway in front of them.
	local z = Runway.wrapZ(from + magma.nearest + self.random() * (magma.farthest - magma.nearest))
	return (self.random() * 2 - 1) * Runway.halfWidthAt(z) * 0.85, z
end

-- Sends a meteor down: every device shows a marker where it will land, Events.MAGMA.warning seconds from now.
function RunwaySim._dropMeteor(self: RunwaySim, now: number)
	local landAt = now + Events.MAGMA.warning
	local lateral, z = self:_meteorTarget(now, landAt)
	if lateral == nil or z == nil then
		return
	end
	local where = Runway.wrapZ(math.clamp(z, 0, Runway.LOOP_END + Runway.LOOP_LENGTH))
	self.nextMeteorId += 1
	local meteor: Meteor = {
		id = self.nextMeteorId,
		lateral = Runway.clampLateral(lateral, 2, where),
		z = where,
		landAt = landAt,
		radius = Events.MAGMA.radius,
	}
	self.meteors[meteor.id] = meteor
	self:_emit({ type = "MeteorFalling", meteor = meteor })
end

-- An egg nobody was riding turns into a magma egg: its pet will hatch Molten. A lineup egg stays one lap after lap.
function RunwaySim._mutate(self: RunwaySim, egg: Egg, variant: string)
	egg.variant = variant
	if egg.slot then
		egg.slot.variant = variant
	end
	self:_emit({ type = "EggMutated", id = egg.id, variant = variant })
end

-- A meteor lands: everyone riding an egg or a pet where it lands is knocked off (the egg rolls on), and each egg there
-- that nobody was riding may turn into a magma egg (decided: "the only way for an egg to turn magma is one that is not
-- being ridden in that moment").
function RunwaySim._meteorLands(self: RunwaySim, meteor: Meteor, now: number)
	for _, egg in self.eggs do
		if egg.crackAt ~= nil or egg.spec.titan then
			continue
		end
		local dz = Runway.nearestImage(self:_eggZ(egg, now), meteor.z) - meteor.z
		local dx = self:eggLateral(egg, now) - meteor.lateral
		if gapOutside(dx, dz, egg.spec.halfLength, egg.spec.radius) <= meteor.radius then
			local rider = if egg.riderId then self.riders[egg.riderId] else nil
			if rider then
				self:_endRide(rider, now, "Knocked")
			elseif egg.ownerId == nil and egg.variant == nil and self.random() < Events.MAGMA.moltenChance then
				self:_mutate(egg, "Molten")
			end
		end
	end
	for _, rider in self.riders do
		local spot = petSpotNow(rider, now)
		if spot then
			local dz = Runway.nearestImage(spot.z, meteor.z) - meteor.z
			if gapOutside(spot.lateral - meteor.lateral, dz, spot.reachX, spot.reachZ) <= meteor.radius then
				self:_knockOffPet(rider, now, "Meteor")
			end
		end
	end
end

-- Magma Rain: a meteor now and then (while the runway is open), and those whose time has come land.
function RunwaySim._rainMeteors(self: RunwaySim, now: number)
	if self.magma and self.phase ~= "Closed" then
		local at = self.nextMeteorAt or now
		if now >= at then
			self:_dropMeteor(now)
			-- Each player has one near them every `meteorEvery` seconds or so: the more players, the shorter the gaps.
			local gap = Events.MAGMA.meteorEvery / math.max(1, #self.watchers)
			self.nextMeteorAt = now + math.max(Events.MAGMA.shortestGap, gap * (0.5 + self.random()))
		end
	end
	for id, meteor in self.meteors do
		if now >= meteor.landAt then
			self.meteors[id] = nil
			self:_meteorLands(meteor, now)
		end
	end
end

-- The meteors still falling, for a player who has just joined.
function RunwaySim.meteorsFalling(self: RunwaySim): { Meteor }
	local list = {}
	for _, meteor in self.meteors do
		table.insert(list, meteor)
	end
	return list
end

----------------------------------------------------------------------------------------------------------------
-- The clock

-- Sets the server luck used for every egg dropped from now on (1 = normal).
function RunwaySim.setLuck(self: RunwaySim, luck: number)
	self.luck = if luck == luck then math.max(1, luck) else 1
end

-- Tells the rules which part of the runway cycle it is.
function RunwaySim.setPhase(self: RunwaySim, phase: Phase)
	if phase == self.phase then
		return
	end
	local wasClosed = self.phase == "Closed"
	self.phase = phase

	if phase == "Closed" then
		-- The runway closes: every egg without a rider disappears. Riders keep going. The Titan Egg event is over: its
		-- egg lands no more (someone riding it can still claim it).
		for _, titan in self.titans do
			titan.over = true
		end
		for _, egg in self.eggs do
			if egg.riderId == nil then
				self:_removeEgg(egg, "Closure")
			end
		end
		self.respawns = {}
	elseif wasClosed then
		-- Sunrise: a new cycle, so every zone rolls a fresh lineup on the next step (and the day's rare rolls start
		-- from then).
		self.lineup = nil
		self.nextWildAt = {}
		self.nextRareRollAt = nil
		self.lastStartLaunch = {}
	end
end

-- Removes every egg without a rider, as a closure does, and returns how many went. Ridden eggs are left alone.
function RunwaySim.clearUnridden(self: RunwaySim): number
	local count = 0
	for _, egg in self.eggs do
		if egg.riderId == nil then
			self:_removeEgg(egg, "Closure")
			count += 1
		end
	end
	return count
end

-- Sends out lineup eggs whose turn has come, eggs coming back after cracking, and now and then a mid-cycle egg; and
-- makes sure no zone's start goes long without an egg.
function RunwaySim._launchEggs(self: RunwaySim, now: number)
	if self.lineup == nil then
		self:_rollLineup(now)
	end
	local lineup = self.lineup :: { Slot }
	for _, slot in lineup do
		if now >= slot.nextLaunch then
			-- If the server stalled for longer than a lap, skip the laps it missed.
			while now >= slot.nextLaunch + slot.lapTime do
				slot.nextLaunch += slot.lapTime
			end
			self:_launch(slot.zone, slot.rarity, slot.kind, slot.kg, slot.nextLaunch, false, nil, slot, slot.variant)
			slot.nextLaunch += slot.lapTime
		end
	end

	-- Always an egg at the start of every zone: if none has left a zone's start for a while, the zone's lineup egg
	-- due next leaves now instead (and comes round again a lap from now).
	local startGap = self.startEggGap
	for zoneId = 1, #Zones.List do
		local last = self.lastStartLaunch[zoneId]
		if last == nil or now - last >= startGap then
			local soonest: Slot? = nil
			for _, slot in lineup do
				if slot.zone == zoneId and (soonest == nil or slot.nextLaunch < soonest.nextLaunch) then
					soonest = slot
				end
			end
			if soonest then
				self:_launch(
					zoneId,
					soonest.rarity,
					soonest.kind,
					soonest.kg,
					now,
					false,
					nil,
					soonest,
					soonest.variant
				)
				soonest.nextLaunch = now + soonest.lapTime
			end
		end
	end

	local waiting = {}
	for _, respawn in self.respawns do
		if now >= respawn.at then
			self:_launch(respawn.zone, respawn.rarity, respawn.kind, respawn.kg, now, true, nil, nil, respawn.variant)
		else
			table.insert(waiting, respawn)
		end
	end
	self.respawns = waiting

	-- Each Titan egg lands again at the start of its zone once it has gone (faded at the end of its lap, or a few seconds
	-- after cracking or going over the edge), until someone claims it or the event is over. One that is won or over and
	-- off the runway is forgotten.
	for titanId, titan in self.titans do
		if titan.eggId == nil and (titan.over or titan.claimedBy ~= nil) then
			self.titans[titanId] = nil
		elseif titan.eggId == nil and now >= (titan.nextLaunch or now) then
			self:_landTitan(titan, now, false)
		end
	end

	local interval = Tuning.WILD_DROP_INTERVAL
	for zoneId = 1, #Zones.List do
		local at = self.nextWildAt[zoneId]
		if at == nil then
			at = now + interval * (0.5 + self.random())
			self.nextWildAt[zoneId] = at
		end
		if now >= at then
			if self:_countWild(zoneId) < Tuning.WILD_DROP_MAX then
				local rarity = EggSpec.rollRarity(zoneId, self.random(), self.luck)
				local kind = EggSpec.pickEgg(zoneId, rarity, self.random())
				if kind then
					self:_launch(zoneId, rarity, kind, self.weigh(), now, true)
				end
			end
			self.nextWildAt[zoneId] = now + interval * (0.7 + 0.6 * self.random())
		end
	end

	-- Secret and rarer eggs by day: a roll every RARE_ROLL_INTERVAL seconds while the runway is open (none once the
	-- closing warning starts). If the server stalled, the rolls it missed are skipped, like a lineup egg's laps.
	local rareInterval = Tuning.RARE_ROLL_INTERVAL
	local rareAt = self.nextRareRollAt or now + rareInterval
	if self.phase == "Open" and now >= rareAt then
		self:_rollDaytimeRares(now)
		rareAt += (math.floor((now - rareAt) / rareInterval) + 1) * rareInterval
	end
	self.nextRareRollAt = rareAt
end

-- Advances the rules to `now`: sends out eggs, checks obstacles, finishes claims, throws off exhausted riders,
-- bounces eggs steered into a bank (or sends them over the edge at a gap), and cracks and fades eggs.
function RunwaySim.step(self: RunwaySim, now: number)
	if self.phase ~= "Closed" then
		self:_launchEggs(now)
	end

	self:_returnKnocked(now)
	self:_checkObstacles(now)
	self:_trampleObstacles(now)
	self:_checkTitans(now)
	self:_rainMeteors(now)

	-- Pets that have run their riders' stamina out buck them off.
	for _, rider in self.riders do
		if rider.onPet and rider.eggId == nil and now >= rider.petEmptyAt then
			rider.onPet = false
			self:_restartStamina(rider, 0, now)
			self:_emit({ type = "PetBucked", rider = rider.id })
		end
	end

	for _, rider in self.riders do
		local ride = rider.ride
		local egg = if rider.eggId then self.eggs[rider.eggId] else nil
		if ride == nil or egg == nil then
			continue
		end
		-- A claim that completes before the stamina runs out wins.
		if not ride.claimed then
			if now >= ride.claimAt and ride.claimAt <= ride.emptyAt then
				self:_claim(rider, ride, now)
			elseif now >= ride.emptyAt then
				self:_endRide(rider, now, "ThrownOff")
				continue
			end
		end
		if Runway.isAtEdge(egg.lateral, egg.spec.halfLength, self:_eggZ(egg, now)) then
			self:_reachEdge(rider, egg, now, 0)
		end
	end

	-- Eggs that finish their bounce crack open; riderless eggs fade at the end of their lap.
	for _, egg in self.eggs do
		if egg.crackAt ~= nil then
			if now >= egg.crackAt then
				self:_removeEgg(egg, "Cracked")
				self:_respawnSoon(egg, now)
			end
		elseif egg.riderId == nil and self:_eggZ(egg, now) >= egg.fadeZ then
			self:_removeEgg(egg, "Faded")
		end
	end
end

return RunwaySim
