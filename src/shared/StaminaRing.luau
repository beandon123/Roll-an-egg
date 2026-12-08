--!strict
-- The green ring that shows a player's stamina beside them while they are out on the runway (decided 4 Dec 2026,
-- from the owner's reference: "add a sort of stamina tracker in the form of this green circle when on the runway").
-- Controllers/StaminaRingController draws it; the sums are here, with no Roblox objects, so the tests can check them.
--
-- The ring fills clockwise from the top, drawn as two halves: each is a whole ring cut down to one side of it, and
-- half hidden by a gradient (solid for its first half, clear for its second) turned to show as much of that side as
-- the player has stamina left.
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local StaminaRing = {}

-- Below this share of their stamina the ring turns from green, through yellow, to red.
StaminaRing.LOW = 0.3

local GREEN = { 84, 222, 128 }
local YELLOW = { 255, 210, 60 }
local RED = { 255, 70, 70 }

-- A share from 0 to 1 (nothing for a number that is not one).
local function share(fraction: number): number
	if fraction ~= fraction then
		return 0
	end
	return math.clamp(fraction, 0, 1)
end

-- How far (degrees, clockwise) to turn the gradients on the ring's right half and its left half to show `fraction`
-- (0 to 1) of the ring. The right half fills first (from the top round to the bottom), then the left.
function StaminaRing.rotations(fraction: number): (number, number)
	local p = share(fraction)
	local right = math.min(p, 0.5) * 360
	local left = math.max(p - 0.5, 0) * 360 + 180
	return right, left
end

local function blend(a: { number }, b: { number }, t: number): (number, number, number)
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

-- The ring's colour with `fraction` of the player's stamina left, as red, green and blue from 0 to 255: bright green,
-- then, below StaminaRing.LOW, through yellow to red as it runs out.
function StaminaRing.color(fraction: number): (number, number, number)
	local p = share(fraction)
	local low = StaminaRing.LOW
	if p >= low then
		return GREEN[1], GREEN[2], GREEN[3]
	elseif p >= low / 2 then
		return blend(YELLOW, GREEN, (p - low / 2) / (low / 2))
	end
	return blend(RED, YELLOW, p / (low / 2))
end

return StaminaRing
