--!strict
-- Where an egg is at a given moment. The server and every client run these same functions against the shared
-- server clock, so eggs never need their positions sent over the network.
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local Tuning = require(script.Parent.Config.Tuning)

local EggMotion = {}

-- An egg that runs into something slows down for a moment (Tuning.HIT_EFFECTS), rolling at Tuning.SLOW_FACTOR of its
-- speed. Its motion stays a function of the clock: `lost` is the seconds of rolling lost to earlier slow-downs, and
-- the one in progress (if any) began at `at` and lasts `duration` seconds.
export type Slow = { lost: number, at: number?, duration: number }

-- Seconds of rolling an egg has lost to slow-downs by `now`.
function EggMotion.lostTime(slow: Slow?, now: number): number
	if slow == nil then
		return 0
	end
	local lost = slow.lost
	if slow.at then
		lost += math.clamp(now - slow.at, 0, slow.duration) * (1 - Tuning.SLOW_FACTOR)
	end
	return lost
end

-- How fast an egg is rolling at `now`, as a share of its usual speed: Tuning.SLOW_FACTOR during a slow-down, else 1.
function EggMotion.speedFactor(slow: Slow?, now: number): number
	if slow and slow.at and now >= slow.at and now < slow.at + slow.duration then
		return Tuning.SLOW_FACTOR
	end
	return 1
end

-- A slow-down of `duration` seconds starting at `now`, on top of any before it.
function EggMotion.addSlow(slow: Slow?, now: number, duration: number): Slow
	return { lost = EggMotion.lostTime(slow, now), at = now, duration = duration }
end

-- How far an egg has rolled in all by `now`, in studs, counting its slow-downs.
function EggMotion.rolledAt(spawnTime: number, rollSpeed: number, now: number, slow: Slow?): number
	return rollSpeed * math.max(0, now - spawnTime - EggMotion.lostTime(slow, now))
end

-- Distance down the runway. `slow` is the egg's slow-downs, if it has had any.
function EggMotion.zAt(spawnTime: number, startZ: number, rollSpeed: number, now: number, slow: Slow?): number
	return startZ + EggMotion.rolledAt(spawnTime, rollSpeed, now, slow)
end

-- A ridden egg goes the way its rider turns it (decided 4 Dec 2026: "players should also be able to steer and rotate
-- eggs, if they so chose to turn around they should", while it always rolls forward). Where it was at `time`: `z` down
-- the runway, `lateral` across it, and which way it faced (`heading`, in radians: 0 straight down the runway, positive
-- towards +lateral, pi back up it towards the hub). From there it rolls on the way it faces, at its own speed (slowed
-- as usual). Its rider's device sends a fresh one ten times a second (Logic/RunwaySim.setDrive), so it only has to be
-- carried on in a straight line in between.
export type Drive = { z: number, lateral: number, heading: number, time: number }

-- Where a ridden egg is at `now`: `z` and `lateral`, carried on from its drive the way it faces for as far as it has
-- rolled since. (Not yet carried back one loop, nor kept on the runway: see Runway.wrapZ and Runway.clampLateral.)
function EggMotion.driveAt(
	drive: Drive,
	spawnTime: number,
	rollSpeed: number,
	now: number,
	slow: Slow?
): (number, number)
	local moved = EggMotion.rolledAt(spawnTime, rollSpeed, now, slow)
		- EggMotion.rolledAt(spawnTime, rollSpeed, drive.time, slow)
	return drive.z + math.cos(drive.heading) * moved, drive.lateral + math.sin(drive.heading) * moved
end

-- An angle in radians, brought into -pi..pi.
function EggMotion.wrapAngle(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- `heading` turned toward `target` (both in radians) the shorter way round, by at most `maxTurn` radians.
function EggMotion.turnToward(heading: number, target: number, maxTurn: number): number
	local difference = EggMotion.wrapAngle(target - heading)
	if math.abs(difference) <= maxTurn then
		return EggMotion.wrapAngle(target)
	end
	return EggMotion.wrapAngle(heading + (if difference > 0 then maxTurn else -maxTurn))
end

-- How far an egg lying on its side (`halfLength` from end to end across the way it rolls, `radius` along it) reaches
-- across the runway and along it, turned to face `heading`. Straight down the runway: halfLength across, radius along.
function EggMotion.footprint(halfLength: number, radius: number, heading: number): (number, number)
	local c, s = math.abs(math.cos(heading)), math.abs(math.sin(heading))
	return c * halfLength + s * radius, s * halfLength + c * radius
end

-- The start of the runway, at the foot of the ramp up to the hub, is as far back as a ridden egg can roll: `radius`
-- studs past it (its back touching it). An egg rolling back into it turns round, as if bounced off it.
function EggMotion.minDriveZ(radius: number): number
	return radius
end

-- A heading that was taking an egg back into the start of the runway, turned to roll away from it (mirrored).
function EggMotion.bounceOffStart(heading: number): number
	if math.cos(heading) >= 0 then
		return heading
	end
	return EggMotion.wrapAngle(math.pi - heading)
end

-- A heading that was taking an egg into the side of the runway on `side` (1: +lateral, -1: -lateral), turned to roll
-- away from it (mirrored).
function EggMotion.bounceOffSide(heading: number, side: number): number
	if math.sin(heading) * side <= 0 then
		return heading
	end
	return EggMotion.wrapAngle(-heading)
end

-- Where an egg that has stopped being ridden rolls on from: the `startZ` that makes its usual roll down the runway
-- (zAt) carry on from `z` at `time`, so it neither jumps nor changes its roll.
function EggMotion.startZFrom(z: number, spawnTime: number, rollSpeed: number, time: number, slow: Slow?): number
	return z - EggMotion.rolledAt(spawnTime, rollSpeed, time, slow)
end

-- Extra height during the one small bounce an egg makes before it cracks (when its rider runs out of stamina).
-- `bounceTime` is when the bounce began, or nil if the egg is not bouncing.
function EggMotion.bounceOffset(bounceTime: number?, now: number, duration: number, height: number): number
	if bounceTime == nil or duration <= 0 then
		return 0
	end
	local u = (now - bounceTime) / duration
	if u <= 0 or u >= 1 then
		return 0
	end
	-- A parabola that peaks at `height` halfway through.
	return height * 4 * u * (1 - u)
end

-- An egg about to disappear flickers first, so players can see it is going (decided 22 Nov 2026): a riderless egg
-- nearing its fade line (where it goes, to come back at the start of its zone or for good), and every riderless egg
-- as the runway closes. For its last Tuning.EGG_FLICKER_TIME seconds it blinks out and back, EGG_FLICKER_START_RATE
-- times a second at first and steadily faster, up to EGG_FLICKER_END_RATE as it goes (and on at that rate if it is
-- still there). Whether it is blinked out `secondsLeft` seconds before it goes.
function EggMotion.flickerOut(secondsLeft: number): boolean
	local window = Tuning.EGG_FLICKER_TIME
	if secondsLeft ~= secondsLeft or secondsLeft >= window or window <= 0 then
		return false
	end
	local startRate, endRate = Tuning.EGG_FLICKER_START_RATE, Tuning.EGG_FLICKER_END_RATE
	-- Blinks so far: the rate rises evenly through the window, then holds.
	local into = window - secondsLeft
	local blinks
	if into <= window then
		blinks = startRate * into + (endRate - startRate) * into * into / (2 * window)
	else
		blinks = (startRate + endRate) * window / 2 + endRate * (into - window)
	end
	-- Shown for the first half of every blink, out for the second.
	return blinks % 1 >= 0.5
end

-- How far (radians) an egg of this radius has turned after rolling `distance` studs.
function EggMotion.rollAngle(distance: number, radius: number): number
	if radius <= 0 then
		return 0
	end
	return distance / radius
end

return EggMotion
