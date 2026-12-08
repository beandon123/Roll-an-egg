-- Server events, and the admin panel's controls over the runway cycle.
--
-- The Titan Egg and Magma Rain take turns, one every 30 minutes (decided 1 Dec 2026; Shared/CycleClock: the Titan Egg on
-- cycle 0 of every 12, Magma Rain on cycle 6), each lasting its one cycle, from sunrise until the runway closes.
-- Everyone is told a minute before one begins (Config/Events.WARN_AHEAD), as it begins, and as it ends, with a big
-- message on screen (the client's EventController); the HUD always counts down to the next one.
--     Titan Egg   one Titan egg (50 million kg or more) lands at the start of a zone picked at random, each zone as
--                 likely; it is one of that zone's eggs, rarer ones less likely (Shared/EggSpec.rollTitan). It rolls
--                 down its zone lap after lap until someone claims it or the runway closes. The rules are in
--                 Logic/RunwaySim.
--     Magma Rain  a warm, smoky light on every device, and meteors fall on the runway near the players
--                 (Logic/RunwaySim): they knock riders off eggs and pets, and may turn eggs nobody is riding into
--                 magma eggs (the Molten mutation).
-- From the admin panel both can be on at once, and several Titan eggs (decided 1 Dec 2026: "Make it so in the admin
-- panel i can activate both events at once ... Make it so i can create multiple titanic egg events at the same time"):
-- each Start the Titan Egg lands one more. The Titan Egg event is over once every Titan egg on is claimed, or the
-- runway closes.
-- Magma Rain took the Egg Avalanche's place in the schedule; the Avalanche was taken out of the game (decided 1 Dec
-- 2026).
--
-- Close / Open the runway now jump the shared cycle clock ahead to the next closure or the next cycle
-- (CycleClock.setOffset), so everything that follows the cycle (the egg rules, every player's HUD) moves on
-- together. What every device needs is kept in Workspace attributes:
--     ServerEvent    the events running now, "Titan", "MagmaRain" or "Titan,MagmaRain" (CycleClock.EVENT_ATTRIBUTE,
--                    read with CycleClock.eventsOn), or nil
--     TitanZones     the zones the Titan eggs still to be won roll in ("4" or "2,4"), or nil (TITAN_ZONES_ATTRIBUTE)
--     CycleOffset    seconds the cycle clock has been moved ahead   (CycleClock.OFFSET_ATTRIBUTE)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CycleClock = require(Shared.CycleClock)
local EggSpec = require(Shared.EggSpec)
local Events = require(Shared.Config.Events)
local Net = require(Shared.Net)
local Weight = require(Shared.Weight)
local Zones = require(Shared.Config.Zones)

local RunwayService = require(script.Parent.RunwayService)

-- A jump lands this far past the moment it aims for, so rounding cannot leave the clock a hair short of it.
local JUMP_SLACK = 1e-3

local EventService = {}

-- The zones the Titan eggs still to be won roll in, while the Titan Egg event is on.
EventService.TITAN_ZONES_ATTRIBUTE = "TitanZones"

local rng = Random.new()
-- The events on now, by name.
local on: { [string]: boolean } = {}
local lastCycle: number? = nil
-- The moment (server time, rounded) of the next event's start that everyone has been told is coming.
local warnedFor: number? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Puts a stage of an event on every player's screen (Net.EventNotice).
local function notice(event: string, stage: string, info: { [string]: any }?)
	Net.EventNotice:FireAllClients(event, stage, info or {})
end

-- Tells every device which zones the Titan eggs still to be won are in.
local function shareTitanZones()
	local zones = {}
	for _, titan in RunwayService.GetTitans() do
		table.insert(zones, tostring(titan.zone))
	end
	Workspace:SetAttribute(EventService.TITAN_ZONES_ATTRIBUTE, if #zones > 0 then table.concat(zones, ",") else nil)
end

-- Turns an event on or off, here, in the runway rules, and on every device.
local function setOn(event: string, value: boolean)
	on[event] = if value then true else nil
	if event == "Titan" and not value then
		RunwayService.StopTitan()
	elseif event == "MagmaRain" then
		RunwayService.SetMagmaRain(value)
	end
	Workspace:SetAttribute(CycleClock.EVENT_ATTRIBUTE, CycleClock.eventsValue(on))
	shareTitanZones()
end

local function setOffset(seconds: number)
	CycleClock.setOffset(seconds)
	Workspace:SetAttribute(CycleClock.OFFSET_ATTRIBUTE, seconds)
end

-- The zones a Titan egg can land in: every zone with eggs.
local function titanZones(): { number }
	local list = {}
	for zoneId in Zones.List do
		if #EggSpec.titanOdds(zoneId) > 0 then
			table.insert(list, zoneId)
		end
	end
	return list
end

-- Lands a Titan egg: in `zoneId`, or a zone picked at random (each as likely), one of its eggs picked by
-- EggSpec.rollTitan, weighing 50 to 99 million kg (Shared/Weight.rollTitanic). Returns the zone, or nil.
local function landTitan(zoneId: number?): number?
	local zones = titanZones()
	if #zones == 0 then
		return nil
	end
	local zone = if zoneId and table.find(zones, zoneId) then zoneId else zones[rng:NextInteger(1, #zones)]
	local rarity, kind = EggSpec.rollTitan(zone, rng:NextNumber(), rng:NextNumber())
	if rarity == nil or kind == nil then
		return nil
	end
	if not RunwayService.StartTitan(zone, rarity, kind, Weight.rollTitanic(rng:NextNumber())) then
		return nil
	end
	shareTitanZones()
	return zone
end

-- The events on now ("Titan", "MagmaRain"), in CycleClock.EVENT_ORDER.
function EventService.GetActive(): { string }
	local list = {}
	for _, event in CycleClock.EVENT_ORDER do
		if on[event] then
			table.insert(list, event)
		end
	end
	return list
end

-- Starts an event now: "Titan" or "MagmaRain", alongside the other if it is on. Starting the Titan Egg while it is on
-- lands one more Titan egg. `zoneId` picks the Titan egg's zone (the admin panel); otherwise it is picked at random.
-- Returns whether it started, and a message saying what happened.
function EventService.StartEvent(event: string, zoneId: number?): (boolean, string)
	local name = CycleClock.EVENT_NAMES[event]
	if name == nil then
		return false, `There is no {event} event.`
	end
	local state = CycleClock.getState(now())
	if state.phase == "Closed" then
		return false, `The runway is closed. Start the {name} once it opens again.`
	end
	if event == "Titan" then
		local already = on.Titan == true
		setOn("Titan", true)
		local zone = landTitan(zoneId)
		if zone == nil then
			if not already then
				setOn("Titan", false)
			end
			return false, "No zone has eggs for a Titanic egg."
		end
		local count = #RunwayService.GetTitans()
		local more = if count > 1 then ` ({count} Titanic eggs on now)` else ""
		return true,
			`A Titanic egg landed in the {Zones.List[zone].name}{more}. Each is on until claimed or the runway closes.`
	end
	if on.MagmaRain then
		return false, "Magma Rain is already on."
	end
	setOn("MagmaRain", true)
	notice("MagmaRain", "Started", { seconds = math.ceil(state.untilClose) })
	return true, "Magma Rain started. It ends when the runway closes."
end

-- Ends an event: `event` ("Titan" or "MagmaRain"), or every event on if not given.
function EventService.StopEvent(event: string?): (boolean, string)
	local stopped = {}
	for _, name in CycleClock.EVENT_ORDER do
		if on[name] and (event == nil or event == name) then
			setOn(name, false)
			notice(name, "Ended")
			table.insert(stopped, CycleClock.EVENT_NAMES[name])
		end
	end
	if #stopped == 0 then
		local which = if event then CycleClock.EVENT_NAMES[event] or event else nil
		return false, if which then `The {which} is not on.` else "No event is running."
	end
	return true, `Stopped the {table.concat(stopped, " and the ")}.`
end

-- Jumps the cycle ahead to its closure: every egg without a rider disappears, as at any closure.
function EventService.CloseRunwayNow(): (boolean, string)
	local state = CycleClock.getState(now())
	if state.phase == "Closed" then
		return false, "The runway is already closed."
	end
	setOffset(CycleClock.getOffset() + state.untilClose + JUMP_SLACK)
	return true, `Runway closed. It opens again in {CycleClock.CLOSED_LENGTH} seconds.`
end

-- Jumps a closed runway ahead to the start of the next cycle.
function EventService.OpenRunwayNow(): (boolean, string)
	local state = CycleClock.getState(now())
	if state.phase ~= "Closed" then
		return false, "The runway is already open."
	end
	setOffset(CycleClock.getOffset() + state.untilNextCycle + JUMP_SLACK)
	return true, "Runway open. A new cycle has started."
end

-- A Titan egg landed or was won (RunwayService.OnTitan).
local function onTitan(stage: string, info: { [string]: any })
	if not on.Titan then
		return
	end
	if stage == "Landed" then
		-- Its first landing is the big moment; coming round again is not news.
		if info.first then
			notice("Titan", "Landed", {
				zone = info.zone,
				rarity = info.rarity,
				kind = info.kind,
				kg = info.kg,
				seconds = math.ceil(CycleClock.getState(now()).untilClose),
			})
		end
	elseif stage == "Claimed" then
		notice("Titan", "Claimed", info)
		shareTitanZones()
		-- Every Titan egg won: the event is over (the winners ride on).
		if #RunwayService.GetTitans() == 0 then
			setOn("Titan", false)
		end
	end
end

local function update()
	local time = now()
	local state = CycleClock.getState(time)
	-- An event lasts until the runway closes.
	if state.phase == "Closed" and next(on) ~= nil then
		EventService.StopEvent()
	end
	if state.index ~= lastCycle then
		lastCycle = state.index
		local event = CycleClock.eventForCycle(state.index)
		if state.phase ~= "Closed" and event and not on[event] then
			EventService.StartEvent(event)
		end
	end
	-- A minute's warning before the next one begins.
	local nextEvent, seconds = CycleClock.nextEvent(time)
	local startsAt = math.round(time + seconds)
	if seconds <= Events.WARN_AHEAD and warnedFor ~= startsAt then
		warnedFor = startsAt
		notice(nextEvent, "Soon", { seconds = math.ceil(seconds) })
	end
end

function EventService.Init()
	setOffset(0)
	setOn("Titan", false)
	setOn("MagmaRain", false)
	RunwayService.OnTitan(onTitan)
end

function EventService.Start()
	RunService.Heartbeat:Connect(update)
end

return EventService
