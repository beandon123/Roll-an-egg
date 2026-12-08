--!strict
-- How big an egg is drawn away from the runway, from its weight (Shared/Weight) and rarity: standing in a pen
-- (Map/PlotModels, and the see-through egg that shows where a held egg would go down: EggToolController) and held in
-- a player's hand (the server's EggToolService). A heavier or rarer egg is bigger, in step with how it rolls on the
-- runway (Shared/EggSpec).
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local Rarities = require(script.Parent.Config.Rarities)
local Weight = require(script.Parent.Weight)

local EggSizes = {}

-- An egg's radius and half its length, in studs (what Shared/EggRig builds it at).
export type Size = { radius: number, halfLength: number }

-- A typical Common egg in the pen. A lighter or heavier one (or a rarer one) is smaller or bigger in step with how
-- it rolls on the runway, never bigger than Config/Weights.PEN_EGG_MAX_RADIUS, so it fits on its bed.
EggSizes.PEN_EGG = { radius = 2.2, halfLength = 2.9 } :: Size

-- An egg in the hand is half its size in the pen (a typical one as big as every held egg was before 5 Dec 2026), from
-- HELD_MIN_RADIUS for the lightest up to HELD_MAX_RADIUS for the heaviest (decided 5 Dec 2026: held eggs are sized by
-- their weight). Held eggs keep growing past the pen's limit, so a giant egg is a handful.
EggSizes.HELD_SCALE = 0.5
EggSizes.HELD_MIN_RADIUS = 0.45
EggSizes.HELD_MAX_RADIUS = 2.4

local function shaped(radius: number): Size
	return { radius = radius, halfLength = radius * EggSizes.PEN_EGG.halfLength / EggSizes.PEN_EGG.radius }
end

-- An egg's radius in the pen before the pen's limit: the typical pen egg's, times how much bigger than a typical egg
-- it rolls on the runway.
local function natural(kg: number?, rarity: string?): number
	local typical = Weight.eggRadius(Weight.Config.TYPICAL_KG)
	local info = if rarity then Rarities.Info[rarity] else nil
	return EggSizes.PEN_EGG.radius * Weight.eggRadius(Weight.clean(kg)) * (if info then info.size else 1) / typical
end

-- The size an egg of this weight (and rarity) is drawn in the pen.
function EggSizes.pen(kg: number?, rarity: string?): Size
	return shaped(math.min(natural(kg, rarity), Weight.Config.PEN_EGG_MAX_RADIUS))
end

-- The size an egg of this weight (and rarity) is drawn in a player's hand.
function EggSizes.held(kg: number?, rarity: string?): Size
	return shaped(
		math.clamp(natural(kg, rarity) * EggSizes.HELD_SCALE, EggSizes.HELD_MIN_RADIUS, EggSizes.HELD_MAX_RADIUS)
	)
end

return EggSizes
