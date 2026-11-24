--!strict
-- A pet its rider has left (Services/MountService) does one of two things (decided 23 Nov 2026):
--   * Left on the runway (they leapt off it, it bucked them off, or they got on an egg): it keeps running the way it
--     was going for Tuning.PET_LEFT_RUN seconds, then slows evenly to a stop and fades away over PET_LEFT_FADE
--     seconds. Going down the runway, it runs on down the runway, following its bends (its distance across the
--     runway stays the same); otherwise it runs on in a straight line.
--   * Left at the hub (they jumped off it, it bucked them off, or they got on their training stick): it walks back
--     to its owner's pen at PET_HOME_SPEED, to just outside the gate and in through it, and fades away there over
--     PET_LEFT_FADE seconds.
--
-- Every device works out where it is from when and where it was left (the client's MountController draws it), so
-- nothing is sent while it goes.
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local Plots = require(script.Parent.Plots)
local Runway = require(script.Parent.Runway)
local Tuning = require(script.Parent.Config.Tuning)

-- Where a pet walking home goes on its owner's plot, as studs in from the gate: just outside it in the plaza, then
-- in through it.
local OUTSIDE_GATE = -8
local INSIDE_GATE = 12

-- Where and how a pet was left: its root part's position, the way it was going across the ground (a unit vector, or
-- zero if it was standing still), and its speed in studs per second.
export type Start = { x: number, y: number, z: number, dirX: number, dirZ: number, speed: number }

local LeftPet = {}

-- Seconds from being left until it has faded away (the server removes it then).
function LeftPet.lifetime(): number
	return Tuning.PET_LEFT_RUN + Tuning.PET_LEFT_FADE
end

-- Studs it has run `t` seconds after being left at `speed`: full speed for PET_LEFT_RUN seconds, then slowing evenly
-- to a stop over PET_LEFT_FADE seconds.
function LeftPet.distance(speed: number, t: number): number
	if t <= 0 or speed <= 0 then
		return 0
	end
	local run, fade = Tuning.PET_LEFT_RUN, Tuning.PET_LEFT_FADE
	if t <= run then
		return speed * t
	end
	local slowing = math.min(t - run, fade)
	return speed * run + speed * (slowing - slowing * slowing / (2 * math.max(fade, 1e-3)))
end

-- How far it has faded away `t` seconds after being left: 0 while it runs, up to 1 (gone) as it stops.
function LeftPet.fade(t: number): number
	return math.clamp((t - Tuning.PET_LEFT_RUN) / math.max(Tuning.PET_LEFT_FADE, 1e-3), 0, 1)
end

-- Whether it is still running (rather than slowing to a stop) `t` seconds after being left at `speed`.
function LeftPet.running(speed: number, t: number): boolean
	return speed > 0 and t < Tuning.PET_LEFT_RUN
end

-- Whether a pet left like this runs on down the runway (following its bends) rather than in a straight line: it was
-- over the runway, heading mostly down it.
function LeftPet.followsRunway(start: Start): boolean
	return start.z >= 0
		and math.abs(Runway.lateralOf(start.x, start.z)) <= Runway.halfWidthAt(start.z)
		and start.dirZ > 0.5
end

-- Where its root part is `t` seconds after being left (x, y, z), and how far it has turned about the vertical since
-- (radians, as Runway.heading turns: it turns with the runway's bends).
function LeftPet.position(start: Start, t: number): (number, number, number, number)
	local distance = LeftPet.distance(start.speed, t)
	if LeftPet.followsRunway(start) then
		local lateral = Runway.lateralOf(start.x, start.z)
		local z = start.z + distance
		local y = start.y + Runway.surfaceY(z) - Runway.surfaceY(start.z)
		return Runway.worldX(lateral, z), y, z, Runway.heading(z) - Runway.heading(start.z)
	end
	return start.x + start.dirX * distance, start.y, start.z + start.dirZ * distance, 0
end

----------------------------------------------------------------------------------------------------------------
-- Walking home

-- The way home to plot `plot` from (x, z): the points it walks to in turn, as { x, z }. From the plaza (or anywhere
-- outside its own pen), to just outside the gate and then in through it; from inside its own pen, straight to the
-- spot inside the gate.
function LeftPet.wayHome(plot: number, x: number, z: number): { { number } }
	local inward, along = Plots.toLocal(plot, x, z)
	local insideX, insideZ = Plots.point(plot, INSIDE_GATE, 0)
	if inward >= 0 and math.abs(along) <= Plots.DEPTH / 2 then
		return { { insideX, insideZ } }
	end
	local outsideX, outsideZ = Plots.point(plot, OUTSIDE_GATE, 0)
	return { { outsideX, outsideZ }, { insideX, insideZ } }
end

-- Seconds a pet left at (x, z) takes to walk home to plot `plot`, not counting its fade there.
function LeftPet.homeTime(plot: number, x: number, z: number): number
	local length, fromX, fromZ = 0, x, z
	for _, point in LeftPet.wayHome(plot, x, z) do
		length += math.sqrt((point[1] - fromX) ^ 2 + (point[2] - fromZ) ^ 2)
		fromX, fromZ = point[1], point[2]
	end
	return length / Tuning.PET_HOME_SPEED
end

-- Seconds from being left at (x, z) until a pet walking home to plot `plot` has faded away (the server removes it then).
function LeftPet.homeLifetime(plot: number, x: number, z: number): number
	return LeftPet.homeTime(plot, x, z) + Tuning.PET_LEFT_FADE
end

-- Where a pet walking home to plot `plot` from (x, z) is `t` seconds after being left: its x and z, the way it faces
-- across the ground (dirX, dirZ: along the stretch it is walking or last walked; nil if it had nowhere to go), whether
-- it is still walking, and how far it has faded away (0 until it is home, then up to 1).
function LeftPet.walkHome(
	plot: number,
	x: number,
	z: number,
	t: number
): (number, number, number?, number?, boolean, number)
	local remaining = math.max(t, 0) * Tuning.PET_HOME_SPEED
	local fromX, fromZ = x, z
	local dirX: number?, dirZ: number? = nil, nil
	for _, point in LeftPet.wayHome(plot, x, z) do
		local dx, dz = point[1] - fromX, point[2] - fromZ
		local length = math.sqrt(dx * dx + dz * dz)
		if length > 1e-6 then
			local ux, uz = dx / length, dz / length
			dirX, dirZ = ux, uz
			if remaining < length then
				return fromX + ux * remaining, fromZ + uz * remaining, ux, uz, true, 0
			end
			remaining -= length
		end
		fromX, fromZ = point[1], point[2]
	end
	local fade = math.clamp((t - LeftPet.homeTime(plot, x, z)) / math.max(Tuning.PET_LEFT_FADE, 1e-3), 0, 1)
	return fromX, fromZ, dirX, dirZ, false, fade
end

return LeftPet
