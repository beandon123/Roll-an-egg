--!strict
-- The runway cycle, derived from the shared server clock so the server, every client, and anyone who joins late
-- all agree on it without sending any messages.
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.
--
-- Each cycle is CYCLE_LENGTH seconds (5 minutes): the runway is open for 4 minutes 50 seconds, showing a warning for
-- the last WARNING_LENGTH seconds before it closes, then is closed for the final CLOSED_LENGTH seconds.
--
-- Each cycle is also one day and one night (decided). It is broad daylight the moment a cycle begins, which is when
-- every zone rolls out its fresh lineup of eggs, and the sun crosses from morning to afternoon while the runway is
-- open (4 minutes 50 seconds). Night falls in a second as it closes, a moonlit night rather than a dark one, while a
-- wall rises across the mouth of the runway showing the seconds left (the client's DayNightController). Ten seconds
-- later the next cycle begins, and it is day again at once.

export type Phase = "Open" | "Warning" | "Closed"

export type State = {
	-- Cycle number since the clock's epoch.
	index: number,
	phase: Phase,
	-- Seconds since this cycle began.
	elapsed: number,
	-- Seconds until the runway closes (0 while closed).
	untilClose: number,
	-- Seconds until the next cycle begins.
	untilNextCycle: number,
}

local CycleClock = {}

CycleClock.CYCLE_LENGTH = 300
CycleClock.CLOSED_LENGTH = 10
CycleClock.WARNING_LENGTH = 10
-- Seconds into a cycle when the runway closes.
CycleClock.CLOSE_AT = CycleClock.CYCLE_LENGTH - CycleClock.CLOSED_LENGTH

-- The time of day (Lighting.ClockTime, in hours) as a cycle begins, as the runway closes, and through the night.
-- Both ends of the day are broad daylight, so the day starts and ends bright, with no dawn or sunset.
CycleClock.MORNING = 9
CycleClock.AFTERNOON = 16
CycleClock.MIDNIGHT = 0
-- How many seconds dusk takes once the runway closes; the rest of the closure is night. Dawn takes none: the next
-- cycle begins in daylight.
CycleClock.NIGHTFALL = 1
-- How many seconds the wall across the mouth of the runway takes to rise out of the ground as night falls. It is
-- gone the moment the next cycle begins.
CycleClock.WALL_RISE = 0.6
-- How much of each cycle is daytime: all the time the runway is open. The night is the closure.
CycleClock.DAY_FRACTION = CycleClock.CLOSE_AT / CycleClock.CYCLE_LENGTH

-- Events repeat every EVENT_PERIOD cycles (12 x 5 min = once an hour each, 30 min apart).
CycleClock.EVENT_PERIOD = 12
CycleClock.TITAN_CYCLE = 0
CycleClock.AVALANCHE_CYCLE = 6
-- The event running now ("Avalanche"), or nil: the server's EventService keeps it in this Workspace attribute.
CycleClock.EVENT_ATTRIBUTE = "ServerEvent"
-- What each event is called on screen.
CycleClock.EVENT_NAMES = { Titan = "Titan Egg", Avalanche = "Egg Avalanche" }

-- Seconds the cycle has been moved forward on top of the server clock: the admin panel's "Close the runway now"
-- and "Open the runway now" jump ahead to the next closure or cycle. The server shares it with every device in the
-- Workspace attribute OFFSET_ATTRIBUTE; each device passes it to setOffset, and getState adds it.
CycleClock.OFFSET_ATTRIBUTE = "CycleOffset"
local offset = 0

function CycleClock.setOffset(seconds: number)
	offset = seconds
end

function CycleClock.getOffset(): number
	return offset
end

function CycleClock.getState(serverTime: number): State
	local cycleTime = serverTime + offset
	local index = math.floor(cycleTime / CycleClock.CYCLE_LENGTH)
	local elapsed = cycleTime - index * CycleClock.CYCLE_LENGTH
	local phase: Phase
	if elapsed >= CycleClock.CLOSE_AT then
		phase = "Closed"
	elseif elapsed >= CycleClock.CLOSE_AT - CycleClock.WARNING_LENGTH then
		phase = "Warning"
	else
		phase = "Open"
	end
	return {
		index = index,
		phase = phase,
		elapsed = elapsed,
		untilClose = math.max(0, CycleClock.CLOSE_AT - elapsed),
		untilNextCycle = CycleClock.CYCLE_LENGTH - elapsed,
	}
end

-- How far night has fallen: 0 while the runway is open, rising to 1 over the first NIGHTFALL seconds of the
-- closure, and 1 for the rest of it.
local function nightness(state: State): number
	if state.phase ~= "Closed" then
		return 0
	end
	return math.clamp((state.elapsed - CycleClock.CLOSE_AT) / CycleClock.NIGHTFALL, 0, 1)
end

-- The time of day at a moment, in hours from 0 to 24, for Lighting.ClockTime: MORNING as each cycle begins, on to
-- AFTERNOON as the runway closes, then through dusk to MIDNIGHT in NIGHTFALL seconds, and midnight until the next
-- cycle begins at MORNING again.
function CycleClock.clockTime(serverTime: number): number
	local state = CycleClock.getState(serverTime)
	if state.phase ~= "Closed" then
		local u = state.elapsed / CycleClock.CLOSE_AT
		return CycleClock.MORNING + (CycleClock.AFTERNOON - CycleClock.MORNING) * u
	end
	local toMidnight = (CycleClock.MIDNIGHT - CycleClock.AFTERNOON) % 24
	return (CycleClock.AFTERNOON + toMidnight * nightness(state)) % 24
end

-- Whether it is daytime at a moment, and the seconds until that changes: until sunset during the day, until the
-- next sunrise (the next cycle) at night. The HUD shows this as a moon or a sun and "in 3m 20s".
function CycleClock.dayNight(serverTime: number): (boolean, number)
	local state = CycleClock.getState(serverTime)
	local sunset = CycleClock.CYCLE_LENGTH * CycleClock.DAY_FRACTION
	if state.elapsed < sunset then
		return true, sunset - state.elapsed
	end
	return false, state.untilNextCycle
end

-- How bright it is, from 0 (night) to 1 (day), for lighting that follows the sun: 1 all the time the runway is
-- open, fading to 0 as night falls, and 1 again the moment the next cycle begins.
function CycleClock.daylight(serverTime: number): number
	return 1 - nightness(CycleClock.getState(serverTime))
end

-- The wall across the mouth of the runway at night: how far it has risen (0 = out of sight in the ground, 1 = all
-- the way up), and the seconds left until it goes and the next cycle begins, which it shows. (0, 0) by day.
function CycleClock.nightWall(serverTime: number): (number, number)
	local state = CycleClock.getState(serverTime)
	if state.phase ~= "Closed" then
		return 0, 0
	end
	local rise = math.clamp((state.elapsed - CycleClock.CLOSE_AT) / CycleClock.WALL_RISE, 0, 1)
	return rise, state.untilNextCycle
end

-- Which server event, if any, belongs to a cycle.
function CycleClock.eventForCycle(index: number): "Titan" | "Avalanche" | nil
	local slot = index % CycleClock.EVENT_PERIOD
	if slot == CycleClock.TITAN_CYCLE then
		return "Titan"
	elseif slot == CycleClock.AVALANCHE_CYCLE then
		return "Avalanche"
	end
	return nil
end

return CycleClock
