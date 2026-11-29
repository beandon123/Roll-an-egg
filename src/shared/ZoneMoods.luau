--!strict
-- How the light changes in some zones of the runway (decided 23 Nov 2026, from the owner's references). Each device
-- works it out from where its own camera is (the client's DayNightController), and blends it into the day and night:
--     Under the sea   inside the Ocean zone, between its walls of water and below its surface (Map/ZoneDressing
--                     builds them where this says), the fog closes in, bright sea blue, and everything takes on a blue
--                     tint. Passing through a wall of water changes it within a few studs, like ducking under.
--     Snow glare      through the Snow zone the light is turned down a little and cooled, so all that white is not
--                     blinding (decided 24 Nov 2026: it looked "far too bright").
--     Haze            through the Volcano zone a warm, smoky haze hangs in the air.
-- The zones' own moods fade in and out over the first and last stretch of the zone. Everywhere else the light is the
-- plain day and night, with the fog set here (baseFog; MapService sets the hub's on the server): light at the hub so
-- its cliffs stay crisp, closer out on the runway so it fades ahead into a milky haze.
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local Runway = require(script.Parent.Runway)
local Zones = require(script.Parent.Config.Zones)

local ZoneMoods = {}

export type Rgb = { number }
export type Mood = {
	name: string,
	-- The fog's colour by day (darkened a little at night), and where it starts and ends, in studs.
	fog: Rgb,
	fogStart: number,
	fogEnd: number,
	-- A colour everything is tinted with (white is none).
	tint: Rgb,
	-- How much the exposure is turned down (negative) or up.
	exposure: number,
}

-- The fog at the hub: its cliffs crisp and clear (decided 23 Nov 2026: starting at 80 studs, it greyed them out).
ZoneMoods.FOG_START = 260
ZoneMoods.FOG_END = 1500
-- The fog out on the runway, closer in, so what lies ahead fades into a milky haze (decided 26 Nov 2026: the owner
-- found the fog "has either been reduced or isnt active anymore"; the hub's reaches past what a device loads, 1024
-- studs, and is only a third thick 700 studs away, so on the winding runway it hardly showed; distances proposed). A
-- camera going from the hub onto the runway changes from one to the other over RUNWAY_FOG_BLEND studs.
ZoneMoods.RUNWAY_FOG_START = 120
ZoneMoods.RUNWAY_FOG_END = 650
ZoneMoods.RUNWAY_FOG_BLEND = 160

-- The Ocean's water: how high its surface is above the runway (above its towering banks), how far inside the zone's
-- ends its walls of water stand, and how far past the runway's edges it reaches on each side.
ZoneMoods.WATER_TOP = 170
ZoneMoods.WATER_INSET = 8
ZoneMoods.WATER_REACH = 160
-- How many studs it takes to pass through a wall of water (or up through the surface) from one light to the other.
ZoneMoods.WATER_BLEND = 4

ZoneMoods.UNDERWATER = {
	name = "Underwater",
	fog = { 70, 172, 222 },
	fogStart = 30,
	fogEnd = 650,
	tint = { 214, 240, 255 },
	exposure = 0,
} :: Mood

-- The Snow's and the Volcano's fog are at least as close as the rest of the runway's (26 Nov 2026; they were 240-1400
-- and 140-1000, set beside the old, lighter fog).
ZoneMoods.SNOW = {
	name = "Snow",
	fog = { 210, 224, 240 },
	fogStart = 120,
	fogEnd = 650,
	tint = { 234, 240, 255 },
	exposure = -0.45,
} :: Mood

-- Darker and smokier than it was, with the light turned down (decided 24 Nov 2026: the Volcano was "a bit too bright";
-- the haze was a pale peach, 236, 196, 170, with no change to the light).
ZoneMoods.HAZE = {
	name = "Haze",
	fog = { 148, 104, 92 },
	fogStart = 90,
	fogEnd = 560,
	tint = { 255, 226, 210 },
	exposure = -0.5,
} :: Mood

-- How far into (and before the end of) a zone its own mood takes to come in fully.
ZoneMoods.ZONE_BLEND = 160

local function zoneIdOf(key: string): number
	for _, zone in Zones.List do
		if zone.key == key then
			return zone.id
		end
	end
	error(`no zone {key}`)
end
local OCEAN = zoneIdOf("Ocean")

-- The zones with a mood of their own all through them.
local BY_ZONE = {
	{ zone = zoneIdOf("Snow"), mood = ZoneMoods.SNOW },
	{ zone = zoneIdOf("Volcano"), mood = ZoneMoods.HAZE },
}

-- 0 at `edge` and before, 1 once `width` past it, smoothly in between.
local function ramp(distance: number, width: number): number
	local t = math.clamp(distance / width, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Where the fog starts and ends, in studs from a camera `z` down the runway, before any zone's mood: the hub's
-- (FOG_*) behind the start of the runway, the runway's (RUNWAY_FOG_*) once RUNWAY_FOG_BLEND studs down it.
function ZoneMoods.baseFog(z: number): (number, number)
	local weight = ramp(z, ZoneMoods.RUNWAY_FOG_BLEND)
	return ZoneMoods.FOG_START + (ZoneMoods.RUNWAY_FOG_START - ZoneMoods.FOG_START) * weight,
		ZoneMoods.FOG_END + (ZoneMoods.RUNWAY_FOG_END - ZoneMoods.FOG_END) * weight
end

-- Where the Ocean's water is: from `startZ` to `endZ` down the runway (between its walls of water).
function ZoneMoods.waterSpan(): (number, number)
	local startZ = Runway.zoneStartZ(OCEAN)
	return startZ + ZoneMoods.WATER_INSET, startZ + Runway.zoneLength(OCEAN) - ZoneMoods.WATER_INSET
end

-- The mood at a point in the world (a camera's position), and how strongly it applies there, from 0 (not at all:
-- the plain day and night) to 1. Nil and 0 where there is none.
function ZoneMoods.at(x: number, y: number, z: number): (Mood?, number)
	local fromZ, toZ = ZoneMoods.waterSpan()
	if z > fromZ - ZoneMoods.WATER_BLEND and z < toZ + ZoneMoods.WATER_BLEND then
		local blend = ZoneMoods.WATER_BLEND
		local reach = Runway.zoneWidth(OCEAN) / 2 + ZoneMoods.WATER_REACH
		local weight = math.min(
			ramp(z - fromZ + blend / 2, blend),
			ramp(toZ - z + blend / 2, blend),
			ramp(Runway.BASE_Y + ZoneMoods.WATER_TOP - y + blend / 2, blend),
			ramp(reach - math.abs(Runway.lateralOf(x, z)) + blend / 2, blend)
		)
		if weight > 0 then
			return ZoneMoods.UNDERWATER, weight
		end
	end
	for _, entry in BY_ZONE do
		local startZ = Runway.zoneStartZ(entry.zone)
		local endZ = startZ + Runway.zoneLength(entry.zone)
		if z > startZ and z < endZ then
			local weight = math.min(ramp(z - startZ, ZoneMoods.ZONE_BLEND), ramp(endZ - z, ZoneMoods.ZONE_BLEND))
			if weight > 0 then
				return entry.mood, weight
			end
		end
	end
	return nil, 0
end

-- Whether a point (a camera's position) is in the Ocean's water: more than halfway through a wall of water, or down
-- through its surface.
function ZoneMoods.inWater(x: number, y: number, z: number): boolean
	local mood, weight = ZoneMoods.at(x, y, z)
	return mood == ZoneMoods.UNDERWATER and weight >= 0.5
end

return ZoneMoods
