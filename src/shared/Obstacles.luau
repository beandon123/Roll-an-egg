--!strict
-- Where every obstacle on the runway is, and what that means for eggs:
--     * the layout: zone-themed obstacles in rows across the runway (kinds and sizes in Config/Obstacles)
--     * paths: an egg without a rider rolls straight on through them (Config.RIDERLESS_PASS_THROUGH, decided 2 Dec
--       2026); with that off, it steers round them, so it never rolls through one
--     * hits: whether a ridden egg, which goes wherever its rider steers, or a pet carrying its rider, has run into one
--     * timing: when obstacles that go off now and then (geysers, lava vents, flytraps) are in the way
--     * knocks: an obstacle someone ran into shakes, sinks away and is out of everyone's way for a while
--       (Config.KNOCK_*); the server keeps when each was hit, by its `original` (see below)
-- The layout comes from a fixed seed per zone, so the server, every client and the map builder all get the same
-- runway without sending it anywhere. Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local Config = require(script.Parent.Config.Obstacles)
local Runway = require(script.Parent.Runway)

export type Tier = Config.Tier

export type Obstacle = {
	id: number,
	-- The obstacle this one copies in the endless last zone's repeats (its own id if it is not a copy). Knocking one
	-- knocks all of them, so being carried back one loop never brings a knocked obstacle back early.
	original: number,
	kind: string,
	zone: number,
	tier: Tier,
	-- Centre of its footprint.
	x: number,
	z: number,
	-- Half its footprint: across the runway, and along it.
	hx: number,
	hz: number,
	-- For obstacles that go off now and then: the timing, and where in its cycle this one starts.
	timing: Config.Timing?,
	offset: number,
	flat: boolean,
	-- A number from 0 to 1 for the model builder, so each one looks a little different.
	seed: number,
	row: Row,
}

export type Row = {
	-- The front and back of the row's obstacles along the runway.
	zMin: number,
	zMax: number,
	obstacles: { Obstacle },
}

-- One lane change on a path: between z0 and z1 the egg slides from `from` to `to`.
export type Move = { z0: number, z1: number, from: number, to: number }

-- The way an egg without a rider rolls from `fromZ`: it starts at `lane` and makes each move in turn.
-- `halfLength`: the egg's, so the path keeps it off the walls where they bend in (Shared/Runway).
export type Path = { lane: number, fromZ: number, moves: { Move }, halfLength: number? }

export type Activity = "Idle" | "Warning" | "Active"

local Obstacles = {}

Obstacles.Config = Config

-- The shortest stretch of runway, and the stretch per stud moved sideways, over which an egg changes lane.
local MIN_RAMP = 10
local RAMP_PER_STUD = 1.8
-- How far in front of an obstacle an egg must already be on its new lane.
local FRONT_CLEARANCE = 1

-- A small random number generator (Park and Miller's) that gives the same numbers on every machine.
local function newRandom(seed: number): () -> number
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

-- Draws kinds like tiles from a bag: each kind goes in as many times as its weight (rounded), the bag is shuffled,
-- and it is refilled when empty. So every kind of the zone turns up, in about the shares the weights ask for.
local function newBag(weights: { [string]: number }, random: () -> number): () -> string
	-- Sorted names, so the bag does not depend on the order a table happens to be stored in.
	local names = {}
	for name in weights do
		table.insert(names, name)
	end
	table.sort(names)
	local bag: { string } = {}
	return function()
		if #bag == 0 then
			for _, name in names do
				for _ = 1, math.max(1, math.round(weights[name])) do
					table.insert(bag, name)
				end
			end
			for index = #bag, 2, -1 do
				local other = math.floor(random() * index) + 1
				bag[index], bag[other] = bag[other], bag[index]
			end
		end
		return table.remove(bag) :: string
	end
end

-- Each zone's colossal stretches (Config.COLOSSAL_*), as { from z, to z }: one in each part of the zone, from a seed of
-- their own. None in a zone kept small.
local colossal: { [number]: { { number } } } = {}
for zoneId = 1, Runway.ZONE_COUNT do
	local random = newRandom(3571 * zoneId + 2903)
	local first = Runway.zoneStartZ(zoneId) + Config.FIRST_ROW + 60
	local room = Runway.zoneLength(zoneId) - Config.FIRST_ROW - 60 - Config.LAST_ROW - Config.COLOSSAL_LENGTH
	local mix = Config.Zones[zoneId]
	local count = if mix and mix.small then 0 else Config.COLOSSAL_STRETCHES
	local list = {}
	for index = 1, count do
		local from = first + (index - 1 + random() * 0.6) * room / count
		table.insert(list, { from, from + Config.COLOSSAL_LENGTH })
	end
	colossal[zoneId] = list
end

-- Where a zone's big obstacles are colossal, as { from z, to z } (zones past the last are its copies, which share
-- its layout).
function Obstacles.colossalStretches(zoneId: number): { { number } }
	return colossal[math.clamp(zoneId, 1, Runway.ZONE_COUNT)]
end

local function isColossal(zoneId: number, z: number): boolean
	for _, stretch in colossal[zoneId] do
		if z >= stretch[1] and z <= stretch[2] then
			return true
		end
	end
	return false
end

-- The widest gap between a row's obstacles (and the runway's edges, from `low` to `high` across it).
local function widestGap(placed: { { lo: number, hi: number } }, low: number, high: number): number
	local spans = table.clone(placed)
	table.sort(spans, function(a, b)
		return a.lo < b.lo
	end)
	local widest = 0
	local edge = low
	for _, span in spans do
		widest = math.max(widest, span.lo - edge)
		edge = math.max(edge, span.hi)
	end
	return math.max(widest, high - edge)
end

local rows: { Row } = {}
local byId: { Obstacle } = {}

local function layOutZone(zoneId: number)
	local mix = Config.Zones[zoneId]
	if mix == nil then
		return
	end
	local random = newRandom(7919 * zoneId + 104729)
	local nextKind = newBag(mix.weights, random)
	-- The zone's big kinds, which lead every row of its colossal stretches.
	local bigWeights = {}
	local hasBig = false
	for name, weight in mix.weights do
		if Config.Kinds[name].hx >= Config.BIG_HX then
			bigWeights[name] = weight
			hasBig = true
		end
	end
	local nextBig = if hasBig then newBag(bigWeights, random) else nil
	local zoneStart = Runway.zoneStartZ(zoneId)
	local z = zoneStart + Config.FIRST_ROW
	local width = Runway.zoneWidth(zoneId)
	-- Wider zones get more obstacles to a row, so they are no emptier than the first.
	local crowd = width / Runway.START_WIDTH
	-- A zone kept small: nothing wider than its share of the runway, and a wide way past in every row.
	local small = mix.small == true
	local zoneScale = mix.scale or 1
	local widest = if small then width * Config.SMALL_MAX_SHARE / 2 else math.huge
	local minGap = if small then math.max(Config.MIN_GAP, width * Config.SMALL_MIN_OPEN) else Config.MIN_GAP

	while z <= zoneStart + Runway.zoneLength(zoneId) - Config.LAST_ROW do
		-- A colossal row stands further from the rows either side, and reaches further along the runway.
		local colossalRow = nextBig ~= nil and isColossal(zoneId, z)
		if colossalRow then
			z += Config.COLOSSAL_ROOM
		end
		-- The open runway all along the row, between the walls where they bend in (a bare egg's width of nothing,
		-- so the faces of the walls themselves).
		local reach = Config.ROW_JITTER + (if colossalRow then Config.COLOSSAL_ROOM + 12 else 12)
		local low, high = Runway.lateralRangeOver(-1, z - reach, z + reach)
		-- One to three obstacles across the first zone's width, usually two; more where the runway is wider.
		local roll = random()
		local count = math.max(1, math.round((if roll < 0.3 then 1 elseif roll < 0.8 then 2 else 3) * crowd))

		local placed: { { lo: number, hi: number } } = {}
		local row: Row = { zMin = math.huge, zMax = -math.huge, obstacles = {} }
		for index = 1, count do
			local kindName = if colossalRow and index == 1 and nextBig then nextBig() else nextKind()
			local kind = Config.Kinds[kindName]
			local grow = math.min(Config.sizeScale(kind, random(), small) * zoneScale, widest / kind.hx)
			if colossalRow and kind.hx >= Config.BIG_HX then
				-- Colossal: bigger than any of its kind elsewhere, but never taking more than its share of the
				-- runway's width.
				grow = (kind.grow + Config.GROW_BONUS)
					* (Config.COLOSSAL_MIN + (Config.COLOSSAL_MAX - Config.COLOSSAL_MIN) * random())
					* zoneScale
				grow = math.min(grow, (high - low) * Config.COLOSSAL_SHARE / 2 / kind.hx)
			end
			local hx, hz = kind.hx * grow, kind.hz * grow
			-- Try a few spots; give up on this obstacle if none leaves the row passable.
			for _ = 1, 12 do
				local x = low + hx + random() * math.max(0, high - low - 2 * hx)
				local span = { lo = x - hx, hi = x + hx }
				local clash = false
				for _, other in placed do
					-- Keep obstacles in a row apart, or clearly together; never a sliver of a gap.
					if span.lo < other.hi + 6 and span.hi > other.lo - 6 then
						clash = true
						break
					end
				end
				if clash then
					continue
				end
				table.insert(placed, span)
				if widestGap(placed, low, high) < minGap then
					table.remove(placed)
					continue
				end
				local obstacleZ = z + (random() * 2 - 1) * Config.ROW_JITTER
				local obstacle: Obstacle = {
					id = #byId + 1,
					original = #byId + 1,
					kind = kindName,
					zone = zoneId,
					tier = kind.tier,
					x = x,
					z = obstacleZ,
					hx = hx,
					hz = hz,
					timing = kind.timing,
					offset = if kind.timing then random() * kind.timing.period else 0,
					flat = kind.flat,
					seed = random(),
					row = row,
				}
				table.insert(byId, obstacle)
				table.insert(row.obstacles, obstacle)
				row.zMin = math.min(row.zMin, obstacleZ - hz)
				row.zMax = math.max(row.zMax, obstacleZ + hz)
				break
			end
		end
		if #row.obstacles > 0 then
			table.insert(rows, row)
		end
		z += Config.ROW_GAP_MIN + (Config.ROW_GAP_MAX - Config.ROW_GAP_MIN) * random() + (if colossalRow
			then Config.COLOSSAL_ROOM
			else 0)
	end
end

for zoneId = 1, Runway.ZONE_COUNT do
	layOutZone(zoneId)
end

-- The last zone repeats past the end of the runway (see Shared/Runway), obstacles and all: each copy gets the same
-- obstacles, one loop further on, going off in step with the originals, so being carried back one loop is seamless.
do
	local finalRows = {}
	for _, row in rows do
		if row.obstacles[1].zone == Runway.ZONE_COUNT then
			table.insert(finalRows, row)
		end
	end
	for copy = 1, Runway.REPEATS do
		local shift = copy * Runway.LOOP_LENGTH
		for _, row in finalRows do
			local newRow: Row = { zMin = row.zMin + shift, zMax = row.zMax + shift, obstacles = {} }
			for _, original in row.obstacles do
				-- (Its `original` stays the one it copies.)
				local obstacle = table.clone(original)
				obstacle.id = #byId + 1
				obstacle.z += shift
				obstacle.row = newRow
				table.insert(byId, obstacle)
				table.insert(newRow.obstacles, obstacle)
			end
			table.insert(rows, newRow)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Looking obstacles up

-- Every obstacle, in order down the runway (an obstacle's id is its place in this list).
function Obstacles.all(): { Obstacle }
	return byId
end

function Obstacles.get(id: number): Obstacle?
	return byId[id]
end

-- Every obstacle that is `original` or one of its copies, by the original's id.
local families: { [number]: { Obstacle } } = {}
for _, obstacle in byId do
	local family = families[obstacle.original]
	if family == nil then
		family = {}
		families[obstacle.original] = family
	end
	table.insert(family, obstacle)
end

function Obstacles.family(original: number): { Obstacle }
	return families[original] or {}
end

-- The rows that reach into the stretch of runway from zLow to zHigh, in order.
function Obstacles.rowsBetween(zLow: number, zHigh: number): { Row }
	-- The first row whose back is past zLow (rows never overlap, so their backs are in order too).
	local low, high = 1, #rows + 1
	while low < high do
		local middle = (low + high) // 2
		if rows[middle].zMax < zLow then
			low = middle + 1
		else
			high = middle
		end
	end
	local found = {}
	for index = low, #rows do
		local row = rows[index]
		if row.zMin > zHigh then
			break
		end
		table.insert(found, row)
	end
	return found
end

----------------------------------------------------------------------------------------------------------------
-- Timing

-- What an obstacle is doing at a moment. Obstacles that do not go off are always Active (always in the way).
function Obstacles.activity(obstacle: Obstacle, now: number): Activity
	local timing = obstacle.timing
	if timing == nil then
		return "Active"
	end
	local phase = (now + obstacle.offset) % timing.period
	if phase < timing.warn then
		return "Warning"
	elseif phase < timing.warn + timing.active then
		return "Active"
	end
	return "Idle"
end

-- Whether an obstacle is in the way (Active) at any point within `slack` seconds of a moment.
function Obstacles.activeAround(obstacle: Obstacle, now: number, slack: number): boolean
	local timing = obstacle.timing
	if timing == nil then
		return true
	end
	-- The active window starts `warn` seconds into each period; step through the moments that matter.
	local step = math.max(0.05, math.min(timing.active, slack) / 2)
	local t = now - slack
	while t <= now + slack do
		if Obstacles.activity(obstacle, t) == "Active" then
			return true
		end
		t += step
	end
	return false
end

----------------------------------------------------------------------------------------------------------------
-- Knocks

-- When each knocked obstacle was hit (server time), by its original's id. The server's list is the one that counts;
-- every device keeps a copy of it.
export type Knocked = { [number]: number }

-- How a knocked obstacle looks, from the time since it was hit:
--     Shaking   for Config.KNOCK_SHAKE seconds
--     Sinking   then into the ground as it fades away, over Config.KNOCK_SINK
--     Gone      until it starts to come back
--     Rising    back out of the ground over the last Config.KNOCK_RISE seconds before Config.KNOCK_RETURN
-- and how far through that it is (0 to 1). nil: it is back (or was never hit).
export type KnockPhase = "Shaking" | "Sinking" | "Gone" | "Rising"

function Obstacles.knockLook(knockedAt: number?, now: number): (KnockPhase?, number)
	if knockedAt == nil then
		return nil, 0
	end
	local t = math.max(0, now - knockedAt)
	local shake, sink = Config.KNOCK_SHAKE, Config.KNOCK_SINK
	local back, rise = Config.KNOCK_RETURN, Config.KNOCK_RISE
	if t < shake then
		return "Shaking", t / shake
	elseif t < shake + sink then
		return "Sinking", (t - shake) / sink
	elseif t < back - rise then
		return "Gone", (t - shake - sink) / math.max(1e-6, back - rise - shake - sink)
	elseif t < back then
		return "Rising", (t - (back - rise)) / rise
	end
	return nil, 0
end

-- Whether an obstacle is knocked out of the way at `now`: hit, and not back yet.
function Obstacles.isKnocked(obstacle: Obstacle, knocked: Knocked?, now: number): boolean
	local at = knocked and knocked[obstacle.original]
	return at ~= nil and now >= at and now < at + Config.KNOCK_RETURN
end

----------------------------------------------------------------------------------------------------------------
-- Pets

-- How far a pet reaches across the runway (world x) and along it (world z) from its middle, for hits: a body
-- `sizeX` wide and `sizeZ` long (the size of its root part), facing (`lookX`, `lookZ`) across the ground. Turned
-- sideways, its length reaches across the runway.
function Obstacles.petReach(sizeX: number, sizeZ: number, lookX: number, lookZ: number): (number, number)
	local halfWidth = math.max(Config.PET_BODY_MIN, sizeX / 2 * Config.PET_BODY_SHARE)
	local halfLength = math.max(Config.PET_BODY_MIN, sizeZ / 2 * Config.PET_BODY_SHARE)
	local length = math.sqrt(lookX * lookX + lookZ * lookZ)
	if length < 1e-6 then
		return halfWidth, halfLength
	end
	local alongX, alongZ = math.abs(lookX / length), math.abs(lookZ / length)
	return alongX * halfLength + alongZ * halfWidth, alongZ * halfLength + alongX * halfWidth
end

-- How big a pet is, for trampling: the cube root of its box (the size of its root part: width x height x length), in
-- studs, the way Config/Weights sizes pets.
function Obstacles.petBulk(sizeX: number, sizeY: number, sizeZ: number): number
	return (math.max(0, sizeX) * math.max(0, sizeY) * math.max(0, sizeZ)) ^ (1 / 3)
end

-- How big an obstacle is, for trampling: its bulk as built (Config.BULK), in studs.
function Obstacles.bulk(obstacle: Obstacle): number
	local kind = Config.Kinds[obstacle.kind]
	local measured = Config.BULK[obstacle.kind]
	if kind == nil or measured == nil then
		return math.huge
	end
	return measured.bulk * (obstacle.hx / kind.hx) ^ measured.growth
end

-- Whether a pet `petBulk` studs big tramples this obstacle (decided 27 Nov 2026): it is around the pet's size or
-- smaller (up to Config.PET_TRAMPLE_MARGIN times its bulk), and not one no pet can trample (the giant trees).
function Obstacles.petTramples(obstacle: Obstacle, petBulk: number?): boolean
	if petBulk == nil or petBulk ~= petBulk or Config.NEVER_TRAMPLED[obstacle.kind] then
		return false
	end
	return Obstacles.bulk(obstacle) <= petBulk * Config.PET_TRAMPLE_MARGIN
end

----------------------------------------------------------------------------------------------------------------
-- Paths for eggs without a rider

-- The nearest spot to `x` where an egg of this half-length can pass a row without touching any of it.
-- `beside` lists obstacles the egg is already level with: it cannot slide across those to get there.
function Obstacles.clearLane(row: Row, x: number, halfLength: number, beside: { Obstacle }?): number
	-- Within the walls all along the row (they may bend in there).
	local low, high = Runway.lateralRangeOver(halfLength, row.zMin - halfLength, row.zMax + halfLength)
	local margin = halfLength + Config.STEER_MARGIN
	local function blocked(at: number): boolean
		for _, obstacle in row.obstacles do
			if math.abs(at - obstacle.x) < obstacle.hx + margin then
				return true
			end
		end
		if beside then
			-- It cannot slide across an obstacle it is already level with. Sliding away from one is always fine,
			-- even for an egg squeezed in close beside it; sliding toward one is blocked if it would touch it.
			local from, to = math.min(x, at), math.max(x, at)
			for _, obstacle in beside do
				local toward = (at - x) * (obstacle.x - x) > 0
				if
					toward
					and obstacle.x + obstacle.hx + halfLength > from
					and obstacle.x - obstacle.hx - halfLength < to
				then
					return true
				end
			end
		end
		return false
	end

	local start = math.clamp(x, low, high)
	if not blocked(start) then
		return start
	end
	local best, bestDistance = start, math.huge
	for _, obstacle in row.obstacles do
		for _, side in { -1, 1 } do
			local candidate = obstacle.x + side * (obstacle.hx + margin + 0.01)
			if candidate >= low and candidate <= high and not blocked(candidate) then
				local distance = math.abs(candidate - x)
				if distance < bestDistance then
					best, bestDistance = candidate, distance
				end
			end
		end
	end
	return best
end

-- The way an egg without a rider rolls from `fromZ` to `toZ`, starting at `lane`. Eggs nobody is riding roll straight
-- on through obstacles (Config.RIDERLESS_PASS_THROUGH, decided 2 Dec 2026), sliding along the walls only where they
-- bend in. With that off: whenever a row of obstacles is in its way, it slides over to the nearest gap in good time and
-- carries on along its new lane, and an egg heavy enough to trample obstacles (`tramples`, Shared/Weight) rolls straight
-- on through them instead.
function Obstacles.planPath(
	lane: number,
	fromZ: number,
	toZ: number,
	halfLength: number,
	radius: number,
	tramples: boolean?
): Path
	local current = Runway.clampLateral(lane, halfLength, fromZ)
	local path: Path = { lane = current, fromZ = fromZ, moves = {}, halfLength = halfLength }
	if tramples or Config.RIDERLESS_PASS_THROUGH then
		return path
	end
	-- No lane change starts before the egg is clear of the last row it passed.
	local readyFrom = fromZ
	for _, row in Obstacles.rowsBetween(fromZ - radius, toZ + radius) do
		-- Where the egg's front first reaches an obstacle of the row that is still ahead of it. An obstacle the
		-- egg is already level with is one it is rolling past.
		local touchZ = math.huge
		local beside = {}
		for _, obstacle in row.obstacles do
			local front = obstacle.z - obstacle.hz - radius
			if front > fromZ then
				touchZ = math.min(touchZ, front)
			else
				table.insert(beside, obstacle)
			end
		end
		if touchZ < math.huge then
			local target = Obstacles.clearLane(row, current, halfLength, if #beside > 0 then beside else nil)
			if target ~= current then
				-- On the new lane just before the row; an egg that starts right in front of it swerves sharply.
				local z1 = math.max(touchZ - FRONT_CLEARANCE, (fromZ + touchZ) / 2)
				local wanted = math.max(MIN_RAMP, math.abs(target - current) * RAMP_PER_STUD)
				local z0 = math.max(readyFrom, z1 - wanted)
				local low, high = Runway.lateralRange(halfLength, z0)
				if target < low or target > high then
					-- Out to a lane only this zone is wide enough for: wait until the egg is in it.
					z0 = math.max(z0, Runway.zoneStartZ(Runway.zoneAt(z1) or 1))
				end
				z0 = math.max(fromZ, math.min(z0, z1 - math.min(1, (z1 - fromZ) / 2)))
				table.insert(path.moves, { z0 = z0, z1 = z1, from = current, to = target })
				current = target
			end
		end
		readyFrom = math.max(readyFrom, row.zMax + radius + 0.5)
	end
	return path
end

-- Where an egg following a path is, side to side, at a distance down the runway. Where a wall bends in across its
-- lane, it slides along the wall.
function Obstacles.lateralAt(path: Path, z: number): number
	local x = path.lane
	for _, move in path.moves do
		if z >= move.z1 then
			x = move.to
		elseif z > move.z0 then
			local u = (z - move.z0) / (move.z1 - move.z0)
			u = u * u * (3 - 2 * u)
			x = move.from + (move.to - move.from) * u
			break
		else
			break
		end
	end
	local halfLength = path.halfLength
	return if halfLength then Runway.clampLateral(x, halfLength, z) else x
end

----------------------------------------------------------------------------------------------------------------
-- Hits

-- The obstacle a ridden egg at (x, z) is touching right now, if any: `halfLength` is how far it reaches across the
-- runway, `radius` along it (for a pet, Obstacles.petReach). `inset` shrinks that footprint by that many studs on
-- every side: a little, to forgive grazes; more, for the server's own check, which only knows where the egg was a
-- moment ago. Obstacles in `knocked` that are not back yet are out of the way.
function Obstacles.hitAt(
	x: number,
	z: number,
	halfLength: number,
	radius: number,
	now: number,
	inset: number,
	knocked: Knocked?
): Obstacle?
	local reachX = math.max(0.5, halfLength - inset)
	local reachZ = math.max(0.5, radius - inset)
	for _, row in Obstacles.rowsBetween(z - reachZ, z + reachZ) do
		for _, obstacle in row.obstacles do
			if
				math.abs(x - obstacle.x) < obstacle.hx + reachX
				and math.abs(z - obstacle.z) < obstacle.hz + reachZ
				and Obstacles.activity(obstacle, now) == "Active"
				and not Obstacles.isKnocked(obstacle, knocked, now)
			then
				return obstacle
			end
		end
	end
	return nil
end

-- Every obstacle an egg this size at (`x` across the runway, `z` along it) is touching, whether it is going off or
-- not (as hitAt with no inset, but all of them). Eggs nobody rides roll through obstacles, so a player can get onto
-- one halfway through a rock: the obstacles it is touching as the ride begins do not count for that ride, on the
-- server and on the rider's device alike.
function Obstacles.touching(x: number, z: number, halfLength: number, radius: number): { Obstacle }
	local found = {}
	for _, row in Obstacles.rowsBetween(z - radius, z + radius) do
		for _, obstacle in row.obstacles do
			if
				math.abs(x - obstacle.x) < obstacle.hx + halfLength
				and math.abs(z - obstacle.z) < obstacle.hz + radius
			then
				table.insert(found, obstacle)
			end
		end
	end
	return found
end

return Obstacles
