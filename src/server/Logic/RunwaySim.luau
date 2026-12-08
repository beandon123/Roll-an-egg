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
-- Tuning.START_EGG_GAP seconds, the zone's lineup egg due next leaves now. The first zone's start, at the foot of the
-- ramp down from the hub, always has one or two (decided 4 Dec 2026; Tuning.START_POOL).
--
-- Riding (decided 4 Dec 2026): a ridden egg always rolls forward, the way it faces, and its rider turns it, even right
-- round and back up the runway (Shared/EggMotion.driveAt). Their device sends where it has the egg and which way it
-- faces ten times a second (setDrive); the egg cannot roll back past the start of the runway (it turns round there).
-- Let go of, it rolls on down the runway from where it is.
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
-- Obstacles (Shared/Obstacles): an egg without a rider rolls straight on through them, as if they were not there
-- (decided 2 Dec 2026; Config/Obstacles.RIDERLESS_PASS_THROUGH: before, it steered round them). A ridden egg goes
-- wherever its rider steers, and so does a pet carrying its rider. Running into one, either way, costs the rider stamina
-- and slows them down for a moment (Tuning.HIT_EFFECTS; the egg rolls on through it), and knocks the obstacle: it
-- shakes, sinks away and is out of everyone's way until it comes back (decided 26 Nov 2026; Config/Obstacles KNOCK_*).
-- Each device draws that from when it was hit (an ObstacleKnocked event).
--
-- Weights (decided 26 Nov 2026; Shared/Weight): every egg is rolled a weight in kg as it drops (a lineup egg keeps its
-- weight lap after lap), which sets its size and its stamina requirement (Shared/EggSpec). A ridden egg heavy enough to
-- trample (Config/Weights.TRAMPLE_KG) knocks every obstacle it rolls into flat, and its rider is neither slowed nor
-- loses stamina. (With RIDERLESS_PASS_THROUGH off, one nobody rides knocks them flat too.) A pet tramples the obstacles
-- around its size or smaller the same way, but not bigger ones (decided 27 Nov 2026; Shared/Obstacles.petTramples).
--
-- Server events (decided 1 Dec 2026; Config/Events):
--   * The Titan Egg: one egg of 50 million kg or more (a Titan egg: Shared/EggSpec) lands at the start of a zone and
--     rolls down it lap after lap, until someone claims it or the runway closes (startTitan). Any Titan egg tramples
--     whoever is in its way: an egg it catches up with is flattened (it cracks; a rider on it is knocked off), and
--     anyone on a pet it rolls into is knocked off their pet.
--   * Magma Rain: meteors fall on the runway now and then (setMagmaRain), each landing at random on the path of an egg
--     (mostly one rolling in front of a player), with a marker where it will land a few seconds before. Where it lands, it knocks
--     everyone riding an egg or a pet off it, and an egg nobody was riding may turn into a magma egg (the Molten
--     mutation, which its pet hatches with). A lineup egg stays magma lap after lap until the runway closes.
-- Someone knocked off an egg (a "Knocked" or "Trampled" ride end) is thrown off it like a rider out of stamina, but
-- loses no stamina; their device throws them into a leap, so they can still land on another egg.
--
-- The tutorial's starter eggs (decided 3 Dec 2026; Config/Tutorial): a new player's own Forest Common egg
-- (addStarterEgg), which only they can get on. It waits in the middle of the runway just past the start until they
-- leap (startStarterEgg), then rolls at half a Common egg's speed (EggSpec.forStarter). A ride on it can't fail: it
-- never takes their stamina below Tutorial.STAMINA_FLOOR of their Max Stamina, so they are never thrown off, and the
-- gaps in the banks act like banks. Titan eggs and meteors leave it alone, it never comes back after it goes, and its
-- pet always hatches Normal (Logic/Hatchery).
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
local Tutorial = require(Shared.Config.Tutorial)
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
	-- While it is ridden: where it was and which way it faced when its rider's device last said (Shared/EggMotion
	-- .driveAt). Ridden eggs roll the way their rider turns them (decided 4 Dec 2026), back up the runway too.
	drive: EggMotion.Drive?,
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
	-- A tutorial starter egg: the rider it is for (only they can get on it). See addStarterEgg.
	starterFor: number?,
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
	-- On a tutorial starter egg: it can't fail (see addStarterEgg).
	starter: boolean,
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
	-- A tutorial starter egg: the UserId of the player it is for. It rolls at Tutorial.STARTER_SPEED
	-- (EggSpec.forStarter), and only they can get on it.
	starter: number?,
	-- While it is ridden: where its rider last had it and which way it faced (Shared/EggMotion.driveAt).
	drive: EggMotion.Drive?,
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
	-- `z`: where it was down the runway when it was left; it rolls on down the runway from there.
	| { type: "EggLeft", id: number, time: number, lateral: number, cracking: boolean, z: number }
	-- The rules turned a ridden egg (it rolled back into the start of the runway and bounced off it): its new drive.
	| { type: "EggDriven", id: number, z: number, lateral: number, heading: number, time: number }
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
	-- The rider steered the egg into the side of the runway; it bounced back to `lateral` (at `z`), turned to face
	-- `heading`, away from it.
	| { type: "EdgeHit", rider: number, id: number, lateral: number, z: number, heading: number, time: number }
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
		-- A tutorial starter egg: its pet hatches Normal.
		starter: boolean,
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
	-- A tutorial starter egg starts rolling (`spawnTime`: now), or goes back to wait where it started (`spawnTime`: far
	-- ahead), from `lateral` across the runway.
	| { type: "EggRestarted", id: number, spawnTime: number, lateral: number }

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
		starter = egg.starterFor,
		drive = egg.drive,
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

-- Where a ridden egg is: carried on from where its rider last had it, the way it faced (Shared/EggMotion.driveAt), no
-- further back than the start of the runway, on the runway, and past the end of the loop carried back.
local function drivePosition(egg: Egg, drive: EggMotion.Drive, now: number): (number, number)
	local z, lateral = EggMotion.driveAt(drive, egg.spawnTime, egg.spec.rollSpeed, now, egg.slow)
	z = Runway.wrapZ(math.max(z, EggMotion.minDriveZ(egg.spec.radius)))
	return z, Runway.clampLateral(lateral, egg.spec.halfLength, z)
end

-- Where an egg is down the runway. Past the end of the loop it has been carried back (Runway.wrapZ).
function RunwaySim._eggZ(_self: RunwaySim, egg: Egg, now: number): number
	local drive = egg.drive
	if drive then
		local z = drivePosition(egg, drive, now)
		return z
	end
	return Runway.wrapZ(EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, now, egg.slow))
end

-- Where an egg is side to side: where its rider has steered it, or along its path round the obstacles.
function RunwaySim.eggLateral(self: RunwaySim, egg: Egg, now: number): number
	local drive = egg.drive
	if drive then
		local _, lateral = drivePosition(egg, drive, now)
		return lateral
	end
	if egg.riderId ~= nil then
		return egg.lateral
	end
	return self.obstacles.lateralAt(egg.path, self:_eggZ(egg, now))
end

-- Which way a ridden egg faces (radians: 0 straight down the runway, positive towards +lateral). Riderless eggs
-- always roll straight down it.
function RunwaySim.eggHeading(_self: RunwaySim, egg: Egg): number
	local drive = egg.drive
	return if drive then drive.heading else 0
end

-- A ridden egg is at `z` and `lateral` at `time`, facing `heading`: it rolls on from there.
function RunwaySim._setDrive(_self: RunwaySim, egg: Egg, z: number, lateral: number, heading: number, time: number)
	egg.drive = { z = z, lateral = lateral, heading = EggMotion.wrapAngle(heading), time = time }
	egg.lateral = lateral
end

-- The centre of an egg resting on the runway, in the world: x, y, z (the runway winds; see Shared/Runway).
function RunwaySim.eggCenter(self: RunwaySim, egg: Egg, now: number): (number, number, number)
	local z = self:_eggZ(egg, now)
	return Runway.worldX(self:eggLateral(egg, now), z), Runway.surfaceY(z) + egg.spec.radius, z
end

-- Sends a riderless egg on its way from where it is now (`lateral`, at `z`), straight on through the obstacles ahead
-- (Shared/Obstacles.planPath).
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
-- says. `slot` is the lineup slot it comes from, if any; `variant` its mutation ("Molten": a magma egg), if any;
-- `starterFor` the rider it is a tutorial starter egg for, if it is one (addStarterEgg).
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
	variant: string?,
	starterFor: number?
): Egg?
	local spec = EggSpec.get(zoneId, rarity, kg)
	if spec == nil then
		return nil
	end
	if starterFor then
		spec = EggSpec.forStarter(spec)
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
		starterFor = starterFor,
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

----------------------------------------------------------------------------------------------------------------
-- The tutorial's starter eggs (Config/Tutorial)

-- Puts a starter egg down for rider `riderId`: a Forest Common egg (Tutorial.STARTER_*) that only they can get on,
-- waiting in the middle of the runway Tutorial.STARTER_AHEAD studs past where the zone's eggs land, until
-- startStarterEgg. Any other starter egg of theirs that nobody is riding goes. Returns it.
function RunwaySim.addStarterEgg(self: RunwaySim, riderId: number, now: number): Egg?
	for _, egg in self.eggs do
		if egg.starterFor == riderId and egg.riderId == nil then
			self:_removeEgg(egg, "Faded")
		end
	end
	local zoneId, rarity = Tutorial.STARTER_ZONE, Tutorial.STARTER_RARITY
	local kind = EggSpec.pickEgg(zoneId, rarity, 0)
	local spec = EggSpec.get(zoneId, rarity, Tutorial.STARTER_KG)
	if kind == nil or spec == nil then
		return nil
	end
	local placement = { z = spec.startZ + Tutorial.STARTER_AHEAD, lateral = 0 }
	return self:_launch(zoneId, rarity, kind, spec.kg, now + Tutorial.STARTER_WAIT, false, placement, nil, nil, riderId)
end

-- Whether `egg` is a starter egg still waiting for its rider to leap (Shared/EggMotion holds it where it started
-- until its start time).
function RunwaySim.isWaiting(_self: RunwaySim, egg: Egg, now: number): boolean
	return egg.starterFor ~= nil and egg.spawnTime > now
end

-- A starter egg sets off from where it started at `spawnTime` (now, or Tutorial.STARTER_WAIT ahead to wait again),
-- with nothing slowing it.
function RunwaySim._restartStarter(self: RunwaySim, egg: Egg, spawnTime: number, lateral: number)
	egg.spawnTime = spawnTime
	egg.slow = nil
	egg.bounceTime = nil
	egg.crackAt = nil
	self:_setPath(egg, lateral, egg.startZ)
	self:_emit({ type = "EggRestarted", id = egg.id, spawnTime = spawnTime, lateral = egg.lateral })
end

-- Its rider has leapt: the starter egg `eggId` sets off now from where it waits. Returns whether it did.
function RunwaySim.startStarterEgg(self: RunwaySim, eggId: number, now: number): boolean
	local egg = self.eggs[eggId]
	if egg == nil or not self:isWaiting(egg, now) then
		return false
	end
	self:_restartStarter(egg, now, egg.lateral)
	return true
end

-- The starter egg `eggId` is rolling with nobody on it (its rider missed it, or got off before catching it): it goes
-- back to wait in the middle of the runway where it started. Returns whether it did.
function RunwaySim.resetStarterEgg(self: RunwaySim, eggId: number, now: number): boolean
	local egg = self.eggs[eggId]
	if egg == nil or egg.starterFor == nil or egg.riderId ~= nil or egg.ownerId ~= nil or self:isWaiting(egg, now) then
		return false
	end
	self:_restartStarter(egg, now + Tutorial.STARTER_WAIT, 0)
	return true
end

-- Takes the starter egg `eggId` off the runway, unless someone is riding it (the tutorial is over or skipped, or its
-- rider left). Returns whether it went.
function RunwaySim.removeStarterEgg(self: RunwaySim, eggId: number): boolean
	local egg = self.eggs[eggId]
	if egg == nil or egg.starterFor == nil or egg.riderId ~= nil then
		return false
	end
	self:_removeEgg(egg, "Faded")
	return true
end

-- How much stamina a second a ride on a starter egg drains: the egg's usual `drain`, but never so much that the
-- rider's `stamina` would fall below Tutorial.STAMINA_FLOOR of their Max Stamina in the `timeLeft` seconds before the
-- claim.
local function starterDrain(rider: Rider, drain: number, stamina: number, timeLeft: number): number
	if timeLeft <= 0 then
		return 0
	end
	local floor = rider.maxStamina * Tutorial.STAMINA_FLOOR
	return math.min(drain, math.max(0, stamina - floor) / timeLeft)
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
	if self.phase == "Closed" or egg.starterFor ~= nil then
		-- (A starter egg is put down again by the tutorial, if it is still needed.)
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

-- An egg has just lost its rider, for `reason`. Wherever its rider had turned it, it rolls on down the runway from where
-- it is now.
function RunwaySim._leaveEgg(self: RunwaySim, egg: Egg, now: number, reason: RideEndReason)
	local z = self:_eggZ(egg, now)
	local lateral = self:eggLateral(egg, now)
	if egg.drive then
		egg.drive = nil
		egg.startZ = EggMotion.startZFrom(z, egg.spawnTime, egg.spec.rollSpeed, now, egg.slow)
		egg.lateral = lateral
	end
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
	if z >= egg.fadeZ then
		-- Ridden past its fade line: with nobody on it, it fades like any other.
		self:_removeEgg(egg, "Faded")
		return
	end
	self:_setPath(egg, lateral, z)
	-- Running out of stamina cracks an egg (the rider lost their balance, so it bounces and cracks open), and so does a
	-- Titan egg rolling over it. One a meteor knocked its rider off rolls on.
	local cracking = reason == "ThrownOff" or reason == "Trampled"
	if cracking then
		egg.bounceTime = now
		egg.crackAt = now + Tuning.CRACK_BOUNCE_TIME
	end
	self:_emit({ type = "EggLeft", id = egg.id, time = now, lateral = egg.lateral, cracking = cracking, z = z })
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
		-- A ride on a starter egg never runs out (its drain stops short of Tutorial.STAMINA_FLOOR).
		ride.emptyAt = if ride.starter
			then math.huge
			else now + StaminaMath.timeUntilEmpty(rider.staminaValue, ride.drain)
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
		starter = egg.starterFor ~= nil,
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
		local before = self:getStamina(rider.id, now)
		local stamina = math.max(0, before - egg.spec.requirement * effect.stamina)
		if ride.starter then
			-- On a starter egg, never below Tutorial.STAMINA_FLOOR of their Max Stamina (nor any lower than it was), and
			-- the rest of the ride drains no further than that.
			stamina = math.max(stamina, math.min(before, rider.maxStamina * Tutorial.STAMINA_FLOOR))
			ride.drain = starterDrain(rider, ride.drain, stamina, ride.claimAt - now)
		end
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
	local z = self:_eggZ(egg, now)
	local side = if self:eggLateral(egg, now) >= 0 then 1 else -1
	local limit = Runway.maxLateral(egg.spec.halfLength, z, side)
	-- Back in from the bank, and turned to roll away from it if it was heading into it.
	local heading = EggMotion.bounceOffSide(self:eggHeading(egg), side)
	self:_setDrive(egg, z, side * math.max(0, limit - Tuning.WALL_KNOCKBACK), heading, now)
	ride.lateralTime = now
	self:_emit({
		type = "EdgeHit",
		rider = rider.id,
		id = egg.id,
		lateral = egg.lateral,
		z = z,
		heading = heading,
		time = now,
	})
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
	local side = if self:eggLateral(egg, now) >= 0 then 1 else -1
	-- (A starter egg bounces off the edge at a gap as if there were a bank there.)
	if egg.starterFor == nil and Runway.overGap(side, self:_eggZ(egg, now), slack) then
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
	-- (Turned, an egg can cross the runway as fast as it rolls.)
	local reach = math.max(rider.agility, egg.spec.rollSpeed) * Tuning.HIT_REPORT_SLACK + 3
	local lateral = self:eggLateral(egg, now)
	local side = if lateral >= 0 then 1 else -1
	if math.abs(lateral) < Runway.maxLateral(egg.spec.halfLength, self:_eggZ(egg, now), side) - reach then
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
	if egg.starterFor ~= nil and egg.starterFor ~= riderId then
		-- Someone else's tutorial starter egg.
		return false, "NotYours"
	end
	if not inReach then
		return false, "TooFar"
	end
	if self:isWaiting(egg, now) then
		-- Landed on their starter egg before the server saw them leap: it sets off now.
		self:_restartStarter(egg, now, egg.lateral)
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
	-- A ride on a starter egg can't fail: it drains no further than Tutorial.STAMINA_FLOOR, so it never runs out.
	local starter = egg.starterFor ~= nil
	local drain = if starter then starterDrain(rider, spec.drain, stamina, spec.claimTime) else spec.drain
	local ride: Ride = {
		startTime = now,
		startStamina = stamina,
		drain = drain,
		claimAt = now + spec.claimTime,
		emptyAt = if starter then math.huge else now + StaminaMath.timeUntilEmpty(stamina, drain),
		lateralTime = now,
		hits = {},
		lastZ = self:_eggZ(egg, now),
		claimed = false,
		lastEdgeAt = -math.huge,
		starter = starter,
	}
	-- From here the rider steers, starting from wherever the egg's path had taken it (a little way in from a bank),
	-- facing down the runway.
	local mountLateral = Runway.mountLateral(self:eggLateral(egg, now), egg.spec.halfLength, ride.lastZ)
	self:_setDrive(egg, ride.lastZ, mountLateral, 0, now)
	-- Eggs nobody rides roll through obstacles: the ones this egg is in when the rider gets on do not count (the
	-- rider's device lets them off too).
	for _, obstacle in self.obstacles.touching(egg.lateral, ride.lastZ, spec.halfLength, spec.radius) do
		ride.hits[obstacle.id] = true
	end
	rider.ride = ride
	rider.eggId = eggId
	egg.riderId = riderId
	-- Off their pet, if they were on one (RunwayService sends it away).
	rider.onPet = false
	rider.petEmptyAt = math.huge

	self:_setStamina(rider, stamina, now, -drain)
	self:_emit({ type = "EggMounted", id = eggId, rider = riderId, time = now })
	self:_emit({
		type = "RideStarted",
		rider = riderId,
		id = eggId,
		startTime = now,
		startStamina = stamina,
		drain = drain,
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
	local z = self:_eggZ(egg, now)
	local current = self:eggLateral(egg, now)
	local target = Runway.clampLateral(x, egg.spec.halfLength, z)
	self:_setDrive(egg, z, current + math.clamp(target - current, -maxMove, maxMove), self:eggHeading(egg), now)
	ride.lateralTime = now
	return egg
end

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- The rider's device reports where it has the egg (`z` down the runway, `lateral` across it) and which way it faces
-- (`heading`), at `at` on the server's clock (when the device sent it). The egg rolls on from there. A report can only
-- move the egg as far as it could have rolled since the last one, whichever way it was turned, so a cheating device
-- cannot teleport it; it is kept on the runway and no further back than its start. Returns the egg if the report was
-- used. Reaching the side or the start of the runway is dealt with on the next step.
function RunwaySim.setDrive(
	self: RunwaySim,
	riderId: number,
	z: number,
	lateral: number,
	heading: number,
	at: number?,
	now: number
): Egg?
	local rider = self.riders[riderId]
	local ride = rider and rider.ride
	local egg = if rider and rider.eggId then self.eggs[rider.eggId] else nil
	local drive = egg and egg.drive
	if rider == nil or ride == nil or egg == nil or drive == nil then
		return nil
	end
	if not (finite(z) and finite(lateral) and finite(heading)) then
		return nil
	end
	-- When it was sent: not before the last report, nor in the future, nor longer ago than a slow network explains.
	local time = if finite(at) then at :: number else now
	time = math.clamp(time, math.max(drive.time, now - Tuning.DRIVE_REPORT_SLACK), math.max(drive.time, now))

	local spec = egg.spec
	local rolled = EggMotion.rolledAt(egg.spawnTime, spec.rollSpeed, time, egg.slow)
		- EggMotion.rolledAt(egg.spawnTime, spec.rollSpeed, drive.time, egg.slow)
	local maxMove = rolled * 1.25 + 3
	-- (Measured from the copy of the last spot nearest the report, in case it has been carried back one loop since.)
	local fromZ = Runway.nearestImage(drive.z, z)
	local dz, dx = z - fromZ, lateral - drive.lateral
	local distance = math.sqrt(dz * dz + dx * dx)
	if distance > maxMove then
		local scale = maxMove / distance
		dz, dx = dz * scale, dx * scale
	end
	local newZ = Runway.wrapZ(math.max(fromZ + dz, EggMotion.minDriveZ(spec.radius)))
	local newLateral = Runway.clampLateral(drive.lateral + dx, spec.halfLength, newZ)
	self:_setDrive(egg, newZ, newLateral, heading, time)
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

-- With Config/Obstacles.RIDERLESS_PASS_THROUGH off: eggs heavy enough to trample obstacles, with nobody on them, roll
-- straight through every obstacle in their way, knocking it flat. (A ridden one is checked like any ridden egg:
-- _checkObstacles.) With it on (decided 2 Dec 2026), eggs nobody rides pass through obstacles and knock nothing.
function RunwaySim._trampleObstacles(self: RunwaySim, now: number)
	if Obstacles.Config.RIDERLESS_PASS_THROUGH then
		return
	end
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
	-- (Turned, an egg reaches further along the runway and can cross it as fast as it rolls.)
	local reachZ = egg.spec.halfLength + egg.spec.rollSpeed * slack
	local reachX = egg.spec.halfLength + math.max(rider.agility, egg.spec.rollSpeed) * slack + 3
	local lateral = self:eggLateral(egg, now)
	if math.abs(z - obstacle.z) > obstacle.hz + reachZ or math.abs(lateral - obstacle.x) > obstacle.hx + reachX then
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
			local reachX, reachZ = EggMotion.footprint(egg.spec.halfLength, egg.spec.radius, self:eggHeading(egg))
			local obstacle = self.obstacles.hitAt(
				self:eggLateral(egg, now),
				z,
				reachX,
				reachZ,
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
	local z = self:_eggZ(egg, now)
	self:_setPath(egg, self:eggLateral(egg, now), z)
	egg.bounceTime = now
	egg.crackAt = now + Tuning.CRACK_BOUNCE_TIME
	self:_emit({ type = "EggLeft", id = egg.id, time = now, lateral = egg.lateral, cracking = true, z = z })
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
			-- (Titan eggs leave tutorial starter eggs alone.)
			if egg == titan or egg.spec.titan or egg.crackAt ~= nil or egg.starterFor ~= nil then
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

-- Where a new meteor will land at `landAt` (Events.MAGMA, decided 2 Dec 2026): on the path of an egg picked at random,
-- about where it will have got to by then (give or take `pathScatter` studs along its path, and `laneScatter` across
-- it). Mostly the egg is one rolling `nearest` to `farthest` studs in front of a player picked at random (setWatchers;
-- from the start of the runway, for a player at the hub), so they see it land; `anywhere` of the time, or with nobody
-- in the game, or no egg in front of them, any egg on the runway. Nil if there is no egg on the runway.
function RunwaySim._meteorTarget(self: RunwaySim, _now: number, landAt: number): (number?, number?)
	local magma = Events.MAGMA
	local function pick<T>(list: { T }): T
		return list[math.clamp(math.floor(self.random() * #list) + 1, 1, #list)]
	end
	-- How far down the runway an egg will be when the meteor lands, before wrapping round the endless last zone (a
	-- ridden egg: the way its rider has it facing).
	local function eggZ(egg: Egg): number
		local drive = egg.drive
		if drive then
			local z = EggMotion.driveAt(drive, egg.spawnTime, egg.spec.rollSpeed, landAt, egg.slow)
			return math.max(z, EggMotion.minDriveZ(egg.spec.radius))
		end
		return EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, landAt, egg.slow)
	end
	-- An egg rolling down the runway that will still be on it when the meteor lands (not a Titan egg, which no meteor
	-- harms, nor one cracking open).
	local eggs: { Egg } = {}
	for _, egg in self.eggs do
		if egg.crackAt == nil and not egg.spec.titan and eggZ(egg) < egg.fadeZ then
			table.insert(eggs, egg)
		end
	end
	if #eggs == 0 then
		return nil, nil
	end

	-- Mostly an egg in front of a player, so they see it land; now and then (Events.MAGMA.anywhere) any egg at all.
	local target: Egg? = nil
	if #self.watchers > 0 and self.random() >= magma.anywhere then
		local watcher = pick(self.watchers)
		local from = math.max(watcher.z, 0)
		local ahead: { Egg } = {}
		for _, egg in eggs do
			local distance = Runway.nearestImage(Runway.wrapZ(eggZ(egg)), from) - from
			if distance >= magma.nearest and distance <= magma.farthest then
				table.insert(ahead, egg)
			end
		end
		if #ahead > 0 then
			target = pick(ahead)
		end
	end
	local egg = target or pick(eggs)
	-- On its path, about where it will be.
	local z = eggZ(egg) + (self.random() * 2 - 1) * magma.pathScatter
	local lateral = if egg.riderId then self:eggLateral(egg, landAt) else self.obstacles.lateralAt(egg.path, z)
	return lateral + (self.random() * 2 - 1) * magma.laneScatter, Runway.wrapZ(z)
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
		-- (Meteors leave tutorial starter eggs, and whoever rides one, alone.)
		if egg.crackAt ~= nil or egg.spec.titan or egg.starterFor ~= nil then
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

-- How many eggs are on the start of a zone now, to jump on (Tuning.START_POOL): rolling with nobody on them, less
-- than the pool's `reach` past the zone's start. (Not a Titan egg, nor someone's tutorial starter egg.)
function RunwaySim.eggsAtStart(self: RunwaySim, zoneId: number, now: number): number
	local from = Runway.zoneStartZ(zoneId)
	local to = from + Tuning.START_POOL.reach
	local count = 0
	for _, egg in self.eggs do
		if egg.riderId == nil and egg.crackAt == nil and not egg.spec.titan and egg.starterFor == nil then
			local z = self:_eggZ(egg, now)
			if z >= from and z < to then
				count += 1
			end
		end
	end
	return count
end

-- The zone's lineup egg due next leaves its start now (and comes round again a lap from now). Returns whether one did.
function RunwaySim._launchSoonest(self: RunwaySim, zoneId: number, now: number): boolean
	local soonest: Slot? = nil
	for _, slot in self.lineup :: { Slot } do
		if slot.zone == zoneId and (soonest == nil or slot.nextLaunch < soonest.nextLaunch) then
			soonest = slot
		end
	end
	if soonest == nil then
		return false
	end
	self:_launch(zoneId, soonest.rarity, soonest.kind, soonest.kg, now, false, nil, soonest, soonest.variant)
	soonest.nextLaunch = now + soonest.lapTime
	return true
end

-- Sends out lineup eggs whose turn has come, eggs coming back after cracking, and now and then a mid-cycle egg; and
-- makes sure no zone's start goes long without an egg, and the first zone's start always has one or two.
function RunwaySim._launchEggs(self: RunwaySim, now: number)
	if self.lineup == nil then
		self:_rollLineup(now)
	end
	local lineup = self.lineup :: { Slot }
	-- The first zone's start keeps one or two eggs on it (Tuning.START_POOL; off, with the start gap, in tests about
	-- laps).
	local pool = if self.startEggGap ~= math.huge then Tuning.START_POOL else nil
	local atStart = if pool then self:eggsAtStart(pool.zone, now) else 0
	for _, slot in lineup do
		if now >= slot.nextLaunch then
			if pool and slot.zone == pool.zone then
				-- Its start already has its eggs: this one waits its turn, and leaves as soon as there is room.
				if atStart < pool.max then
					self:_launch(slot.zone, slot.rarity, slot.kind, slot.kg, now, false, nil, slot, slot.variant)
					slot.nextLaunch = now + slot.lapTime
					atStart += 1
				end
				continue
			end
			-- If the server stalled for longer than a lap, skip the laps it missed.
			while now >= slot.nextLaunch + slot.lapTime do
				slot.nextLaunch += slot.lapTime
			end
			self:_launch(slot.zone, slot.rarity, slot.kind, slot.kg, slot.nextLaunch, false, nil, slot, slot.variant)
			slot.nextLaunch += slot.lapTime
		end
	end

	-- Always an egg at the start of every zone: if none has left a zone's start for a while, the zone's lineup egg
	-- due next leaves now instead (and comes round again a lap from now). The first zone's start never has fewer than
	-- one: with room for another, and a moment since the last left, the next leaves now.
	local startGap = self.startEggGap
	for zoneId = 1, #Zones.List do
		local last = self.lastStartLaunch[zoneId]
		local since = if last then now - last else math.huge
		if pool and zoneId == pool.zone then
			if atStart < pool.max and since >= pool.gap then
				self:_launchSoonest(zoneId, now)
			end
		elseif since >= startGap then
			self:_launchSoonest(zoneId, now)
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
		local z = self:_eggZ(egg, now)
		local drive = egg.drive
		if drive and math.cos(drive.heading) < 0 and z <= EggMotion.minDriveZ(egg.spec.radius) then
			-- Rolled back into the start of the runway, at the foot of the ramp: it turns round and rolls away from it.
			local lateral = self:eggLateral(egg, now)
			local heading = EggMotion.bounceOffStart(drive.heading)
			self:_setDrive(egg, z, lateral, heading, now)
			self:_emit({ type = "EggDriven", id = egg.id, z = z, lateral = lateral, heading = heading, time = now })
		end
		if Runway.isAtEdge(self:eggLateral(egg, now), egg.spec.halfLength, z) then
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
