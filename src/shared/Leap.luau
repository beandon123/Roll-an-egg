--!strict
-- How a leap moves across the ground (decided 5 Dec 2026): how fast it carries the player down the runway, and how
-- they steer it. RideController uses it every frame while the local player leaps.
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.
--
-- Speed: "make it so you jump slightly faster than the fastest egg in a zone, if your pet is at least as fast as that
-- egg. If not, then whatever egg your pet is as fast as or faster, your jump would always be slightly faster to catch
-- up". A leap goes Tuning.LEAP_CATCH_UP studs a second faster than the fastest egg of its zone that the player's pet
-- can keep up with (the zone's slowest egg with no pet, or a pet slower than all of them), so it gains on that egg and
-- every slower one. (Until then a leap went at the pet's own speed, up to 298 studs a second: far past every egg.)
--
-- Steering: "make it easier to control". A leap carries the player down the runway like the eggs, following its bends.
-- Steering left or right moves them across it without slowing them down, steering back (toward the hub) slows them
-- so the eggs behind catch up, and letting go carries them straight on (Tuning.LEAP_STRAFE_SPEED, LEAP_BRAKE).

local Config = script.Parent.Config
local EggSpec = require(script.Parent.EggSpec)
local Rarities = require(Config.Rarities)
local Tuning = require(Config.Tuning)

local Leap = {}

local speedsByZone: { [number]: { number } } = {}

-- How fast the eggs that drop in a zone roll (studs a second), slowest first, each speed once. A Titan egg (the
-- Titanic Egg event) is left out: it is not one of the zone's own eggs.
function Leap.eggSpeeds(zoneId: number): { number }
	local cached = speedsByZone[zoneId]
	if cached then
		return cached
	end
	local speeds = {}
	for _, rarity in Rarities.Order do
		local spec = EggSpec.get(zoneId, rarity)
		if spec and not table.find(speeds, spec.rollSpeed) then
			table.insert(speeds, spec.rollSpeed)
		end
	end
	table.sort(speeds)
	speedsByZone[zoneId] = speeds
	return speeds
end

-- The speed of the egg a leap in this zone keeps up with: the fastest of the zone's eggs that a pet running at
-- `petSpeed` is at least as fast as. With no pet, or one slower than every egg there, the zone's slowest egg (a zone
-- with no eggs yet counts as a Common one's).
function Leap.keepUpWith(zoneId: number, petSpeed: number?): number
	local speeds = Leap.eggSpeeds(zoneId)
	local matched = speeds[1] or Rarities.Info.Common.rollSpeed
	if petSpeed then
		for _, speed in speeds do
			if petSpeed >= speed then
				matched = speed
			end
		end
	end
	return matched
end

-- How fast a leap in this zone carries the player down the runway: Tuning.LEAP_CATCH_UP faster than the egg it keeps
-- up with (keepUpWith), and never slower than `carried`, how fast they were already going (off an egg).
function Leap.speed(zoneId: number, petSpeed: number?, carried: number?): number
	return math.max(Leap.keepUpWith(zoneId, petSpeed) + Tuning.LEAP_CATCH_UP, carried or 0)
end

-- The velocity across the ground (x, z) a leap going `speed` heads for, where the runway swings sideways at `slope`
-- (Runway.slope), while the player steers toward (`wantX`, `wantZ`) across the world: a direction, as long as how far
-- they push the stick (up to 1; 0, 0 when they let go).
function Leap.wanted(speed: number, slope: number, wantX: number, wantZ: number): (number, number)
	-- Which way the runway runs here, across the ground, and the way straight across it.
	local length = math.sqrt(1 + slope * slope)
	local alongX, alongZ = slope / length, 1 / length
	local acrossX, acrossZ = alongZ, -alongX
	local push = math.clamp(wantX * alongX + wantZ * alongZ, -1, 1)
	local side = math.clamp(wantX * acrossX + wantZ * acrossZ, -1, 1)
	-- Steering back toward the hub slows them; steering forward is as fast as they go.
	local forward = speed * (1 - Tuning.LEAP_BRAKE * math.max(0, -push))
	local strafe = side * Tuning.LEAP_STRAFE_SPEED
	-- Forward as the eggs roll (`forward` studs of z a second, drifting sideways with the bends), plus across.
	return slope * forward + acrossX * strafe, forward + acrossZ * strafe
end

-- The leap's velocity across the ground `deltaTime` seconds on from (`vx`, `vz`): closer to what the player steers for
-- (wanted), at Tuning.LEAP_STEER_RESPONSE, so it never jerks.
function Leap.steer(
	vx: number,
	vz: number,
	speed: number,
	slope: number,
	wantX: number,
	wantZ: number,
	deltaTime: number
): (number, number)
	local targetX, targetZ = Leap.wanted(speed, slope, wantX, wantZ)
	local blend = 1 - math.exp(-Tuning.LEAP_STEER_RESPONSE * math.max(0, deltaTime))
	return vx + (targetX - vx) * blend, vz + (targetZ - vz) * blend
end

return Leap
