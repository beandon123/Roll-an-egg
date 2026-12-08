-- The server events on this device's screen (decided 1 Dec 2026; Config/Events): keeps the HUD's event timer up to date
-- (the next event and the time until it, or the one on and the time it has left), and turns the server's notices
-- (Net.EventNotice) into messages:
--     a minute before one begins   a line in the shiny announcements: "MAGMA RAIN begins in 60s!"
--     Magma Rain begins            the big splash: MAGMA RAIN! (meteors are falling ...)
--     the Titanic egg lands        the big splash: TITANIC EGG! (which egg, how heavy, which zone)
--     someone claims it            the big splash: TITANIC EGG WON! (who, and which egg)
--     one ends                     a line: "Magma Rain is over." / "The Titanic Egg got away!"
-- Ui/EventBanner draws them.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local CycleClock = Load.shared("CycleClock")
local EggModels = Load.shared("EggModels")
local Net = Load.shared("Net")
local Weight = Load.shared("Weight")
local Zones = Load.shared("Config", "Zones")

local EventBanner = require(script.Parent.Parent.Ui.EventBanner)
local UiState = require(script.Parent.Parent.Ui.UiState)

local EventController = {}

-- The Workspace attribute with the zones of the Titanic eggs still to be won ("4" or "2,4"), while the Titanic Egg
-- event is on (the server's EventService).
local TITAN_ZONES_ATTRIBUTE = "TitanZones"
-- How long the announcement lines stay up, in seconds.
local LINE_TIME = 6

local function zoneName(zone: any): string
	local info = if typeof(zone) == "number" then Zones.List[zone] else nil
	return if info then info.name else "a zone"
end

-- Where the Titanic eggs still to be won are, for the timer: "Snow", "Snow, Jungle", or "3 eggs" for more.
local function titanPlaces(value: any): string
	local names = {}
	if typeof(value) == "string" then
		for id in string.gmatch(value, "%d+") do
			table.insert(names, zoneName(tonumber(id)))
		end
	end
	if #names > 2 then
		return `{#names} eggs`
	end
	return table.concat(names, ", ")
end

-- "Titanic Legendary Triceratops Egg (62.4M kg)".
local function eggTitle(info: { [string]: any }): string
	local about = if typeof(info.kind) == "string" then EggModels.describe(info.kind) else nil
	local name = if about then about.name else "Egg"
	local rarity = if typeof(info.rarity) == "string" then info.rarity .. " " else ""
	local weight = if typeof(info.kg) == "number" then ` ({Weight.format(info.kg)})` else ""
	return `Titanic {rarity}{name}{weight}`
end

-- What the server says about an event: it is coming ("Soon"), has begun ("Started"), its Titanic egg has landed
-- ("Landed") or been won ("Claimed"), or it is over ("Ended").
function EventController.OnNotice(event: any, stage: any, info: any)
	if typeof(event) ~= "string" or typeof(stage) ~= "string" then
		return
	end
	local details: { [string]: any } = if typeof(info) == "table" then info else {}
	if stage == "Soon" then
		local seconds = if typeof(details.seconds) == "number" then math.ceil(details.seconds) else 60
		local text = if event == "Titan"
			then `A TITANIC EGG lands in {seconds}s!`
			else `MAGMA RAIN begins in {seconds}s!`
		UiState.showAnnouncement(text, LINE_TIME)
	elseif stage == "Started" and event == "MagmaRain" then
		EventBanner.showSplash("MagmaRain", "MAGMA RAIN!", "Meteors are falling! Eggs they hit may turn to Magma!")
	elseif stage == "Landed" and event == "Titan" then
		EventBanner.showSplash("Titan", "TITANIC EGG!", `A {eggTitle(details)} landed in the {zoneName(details.zone)}!`)
	elseif stage == "Claimed" and event == "Titan" then
		local winner = if typeof(details.winner) == "string" then details.winner else "Someone"
		EventBanner.showSplash("Titan", "TITANIC EGG WON!", `{winner} claimed the {eggTitle(details)}!`)
	elseif stage == "Ended" then
		UiState.showAnnouncement(
			if event == "Titan" then "The Titanic Egg got away!" else "Magma Rain is over.",
			LINE_TIME
		)
	end
end

local shownEvent, shownRunning, shownZone, shownSeconds = nil, nil, nil, nil

local function update()
	local now = Workspace:GetServerTimeNow()
	local offset = Workspace:GetAttribute(CycleClock.OFFSET_ATTRIBUTE)
	CycleClock.setOffset(if typeof(offset) == "number" then offset else 0)
	-- The events on now: one, or both at once ("Both", from the admin panel).
	local on = CycleClock.eventsOn(Workspace:GetAttribute(CycleClock.EVENT_ATTRIBUTE))
	local event, seconds, zone
	local isRunning = on.Titan == true or on.MagmaRain == true
	if isRunning then
		event = if on.Titan and on.MagmaRain then "Both" elseif on.Titan then "Titan" else "MagmaRain"
		seconds = math.ceil(CycleClock.getState(now).untilClose)
		zone = if on.Titan then titanPlaces(Workspace:GetAttribute(TITAN_ZONES_ATTRIBUTE)) else ""
	else
		local nextEvent, untilNext = CycleClock.nextEvent(now)
		event, seconds, zone = nextEvent, math.ceil(untilNext), ""
	end
	if event ~= shownEvent then
		shownEvent = event
		EventBanner.event:set(event)
	end
	if isRunning ~= shownRunning then
		shownRunning = isRunning
		EventBanner.running:set(isRunning)
	end
	if zone ~= shownZone then
		shownZone = zone
		EventBanner.zone:set(zone)
	end
	if seconds ~= shownSeconds then
		shownSeconds = seconds
		EventBanner.seconds:set(seconds)
	end

	-- The splash pops in and fades out by this clock, and goes once its time is up.
	local splash = UiState.Fusion.peek(EventBanner.splash)
	if splash then
		local clock = os.clock()
		EventBanner.clock:set(clock)
		if clock >= splash.endsAt then
			EventBanner.splash:set(nil)
		end
	end
end

function EventController.Init()
	Net.EventNotice.OnClientEvent:Connect(EventController.OnNotice)
end

function EventController.Start()
	RunService.RenderStepped:Connect(update)
end

return EventController
