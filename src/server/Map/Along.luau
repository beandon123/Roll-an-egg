-- Helpers for building things that follow the winding runway (Shared/Runway): frames on its centre line or its
-- edges, turned to run along it, and stretches of it cut into short segments. The runway winds, so anything long
-- beside it (banks, kerbs, water) is built in short segments, each turned to run along the runway where it is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Runway = require(ReplicatedStorage.Shared.Runway)

local Along = {}

-- How long each segment of something close beside the runway is. Things further from it, or low and plain, use
-- segments twice as long: nobody can tell the difference.
Along.SEGMENT = 16
Along.LONG_SEGMENT = 32
-- How much longer than it needs to be each segment is, so neighbouring segments always meet.
Along.SEGMENT_OVERLAP = 1

-- A frame on the runway's centre line at `z`, at the height of the runway, turned to run along it: its x axis points
-- straight across the runway (towards +x), its z axis along it.
function Along.centerFrame(z: number): CFrame
	return CFrame.new(Runway.centerX(z), Runway.BASE_Y, z) * CFrame.Angles(0, Runway.heading(z), 0)
end

-- A frame on the edge of a zone's runway on one side (side = -1 or 1) at `z`, turned to run along the runway like
-- centerFrame. `side * d` along its x axis is `d` studs out from the edge, away from the runway. (The zone's own
-- width, even at its very end, where the next, wider zone begins.)
function Along.edgeFrame(zoneId: number, z: number, side: number): CFrame
	local x = Runway.worldX(side * Runway.zoneWidth(zoneId) / 2, z)
	return CFrame.new(x, Runway.BASE_Y, z) * CFrame.Angles(0, Runway.heading(z), 0)
end

-- How long a segment covering `length` studs of runway at `z` must be, `reach` studs out from the edge: longer
-- where the runway is turning, so the outside of a bend has no notches.
function Along.segmentLength(z: number, length: number, reach: number): number
	local turn = math.abs(Runway.heading(z + length / 2) - Runway.heading(z - length / 2))
	return length / math.cos(Runway.heading(z)) + Along.SEGMENT_OVERLAP + reach * turn
end

-- Splits each stretch ({ from z, to z }) into pieces no longer than `size`: { centre z, length }.
function Along.pieces(stretches: { { number } }, size: number): { { number } }
	local pieces = {}
	for _, stretch in stretches do
		local z = stretch[1]
		while z < stretch[2] - 0.01 do
			local length = math.min(size, stretch[2] - z)
			table.insert(pieces, { z + length / 2, length })
			z += length
		end
	end
	return pieces
end

-- The stretches of one side of a zone (side = -1 or 1) with no gap in its bank, as { from z, to z }. Gaps
-- (Shared/Runway.wallGaps) look out over the valley below; a low railing across each one keeps everyone on the
-- runway, and an egg steered into it bounces off, as off a bank.
function Along.stretches(zoneId: number, side: number): { { number } }
	local startZ = Runway.zoneStartZ(zoneId)
	local list = {}
	local from = startZ
	for _, gap in Runway.wallGaps(zoneId) do
		if gap.side == side then
			table.insert(list, { from, gap.startZ })
			from = gap.endZ
		end
	end
	table.insert(list, { from, startZ + Runway.zoneLength(zoneId) })
	return list
end

-- The gaps on one side of a zone, as { from z, to z }.
function Along.gaps(zoneId: number, side: number): { { number } }
	local list = {}
	for _, gap in Runway.wallGaps(zoneId) do
		if gap.side == side then
			table.insert(list, { gap.startZ, gap.endZ })
		end
	end
	return list
end

return Along
