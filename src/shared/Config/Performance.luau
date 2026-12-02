--!strict
-- How much each device draws, and the Performance Mode setting (decided 30 Nov 2026: the game lagged in the later
-- zones and whenever day turned to night; Performance Mode is on by default on phones and tablets).
-- Pure data and math (no Roblox APIs) so the test runner can load it outside Studio.

local Performance = {}

-- Eggs --------------------------------------------------------------------------------------------------------
-- Each device draws only the eggs its camera could see through the fog: an egg is built (copied from its model)
-- once it comes within EGG_DRAW_MARGIN studs past where the fog ends, and put away again once it is
-- EGG_HIDE_MARGIN past it (further than it came in, so an egg near the line is not built and put away over and over).
-- Distances are measured to the egg's near end, so a giant egg shows as soon as any of it could. Never further than
-- EGG_DRAW_MAX (about how far round itself a device loads the map) nor nearer than EGG_DRAW_MIN. Everywhere else an
-- egg is just numbers: where it is still worked out from the shared clock, so riding, jumping and the server's rules
-- are untouched.
Performance.EGG_DRAW_MARGIN = 40
Performance.EGG_HIDE_MARGIN = 120
Performance.EGG_DRAW_MAX = 1100
Performance.EGG_DRAW_MIN = 200
-- An egg that is not drawn is looked at only every this many frames (eggs take turns, by id), to see whether it has
-- come near enough to draw.
Performance.HIDDEN_CHECK_FRAMES = 8
-- How many egg models (one per kind and size) a device keeps ready to copy. When it needs another, it lets go of the
-- one it used longest ago.
Performance.EGG_TEMPLATE_LIMIT = 80
-- Only eggs this near the camera fade out when they go; further off they are simply gone (at nightfall every egg
-- on the runway goes at once).
Performance.EGG_FADE_DISTANCE = 500

-- Shadows -----------------------------------------------------------------------------------------------------
-- Only map parts big enough for their shadow to be noticed cast one: at least SHADOW_MIN_THICKNESS studs thick every
-- way and SHADOW_MIN_VOLUME cubic studs in all, or with a face of at least SHADOW_MIN_FACE square studs (a roof, a
-- wide slab). Studs, trims, tiles, pebbles, flowers and the like cast none.
Performance.SHADOW_MIN_THICKNESS = 1
Performance.SHADOW_MIN_VOLUME = 64
Performance.SHADOW_MIN_FACE = 144

-- The sun ------------------------------------------------------------------------------------------------------
-- The sun moves on in steps of this many hours of the day (about every 2 seconds) rather than a little every frame:
-- every move of the sun makes each device work out its light and shadows again.
Performance.SUN_STEP = 0.05

-- The Ocean's water ---------------------------------------------------------------------------------------------
-- Its rippling light moves (and its patterns are drawn at all) only for a camera within this many studs of the
-- water, along the runway.
Performance.WATER_RANGE = 700

-- Performance Mode ---------------------------------------------------------------------------------------------
-- What the Performance Mode setting changes on the player's own device: no shadows and no glow (bloom), the fog a
-- little closer in (so fewer eggs and less of the map are drawn), thinner egg clouds seen from less far, eggs that go
-- without fading, and the Ocean's light holding still.
Performance.MODE = {
	fogScale = 0.8,
	dustRate = 0.4,
	dustRange = 0.6,
}

-- A computer that runs this slowly (frames a second, on average over SLOW_WINDOW seconds, twice running) after the
-- first SLOW_GRACE seconds is told once that Performance Mode is in the settings.
Performance.SLOW_FPS = 30
Performance.SLOW_WINDOW = 10
Performance.SLOW_GRACE = 30

-- How far from the camera eggs are drawn, where the fog ends `fogEnd` studs away.
function Performance.eggDrawDistance(fogEnd: number): number
	return math.clamp(fogEnd + Performance.EGG_DRAW_MARGIN, Performance.EGG_DRAW_MIN, Performance.EGG_DRAW_MAX)
end

-- How far an egg already drawn can be before it is put away.
function Performance.eggHideDistance(fogEnd: number): number
	return Performance.eggDrawDistance(fogEnd) + Performance.EGG_HIDE_MARGIN - Performance.EGG_DRAW_MARGIN
end

-- Whether a map part this size (studs) casts a shadow.
function Performance.castsShadow(x: number, y: number, z: number): boolean
	local thinnest = math.min(x, y, z)
	local thickest = math.max(x, y, z)
	-- The face made by its two biggest sides.
	local face = thickest * (x + y + z - thinnest - thickest)
	if face >= Performance.SHADOW_MIN_FACE then
		return true
	end
	return thinnest >= Performance.SHADOW_MIN_THICKNESS and x * y * z >= Performance.SHADOW_MIN_VOLUME
end

return Performance
