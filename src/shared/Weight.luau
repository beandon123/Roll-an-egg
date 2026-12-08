--!strict
-- Eggs' and pets' weights (Config/Weights): rolling them, naming them, and what they do to an egg's size and stamina
-- and a pet's size, income and riding cost. Worked out the same way on the server (which rolls weights and decides
-- what they cost) and on each player's device (which draws and shows them).
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local Config = require(script.Parent.Config.Weights)
local NumberFormat = require(script.Parent.NumberFormat)

local Weight = {}

Weight.Config = Config

-- A weight that can be trusted: a number from MIN_KG to MAX_KG, in whole kg. Anything else (nothing, nonsense, or
-- not a number) counts as a typical weight.
function Weight.clean(kg: any): number
	if type(kg) ~= "number" or kg ~= kg then
		return Config.TYPICAL_KG
	end
	return math.clamp(math.floor(kg), Config.MIN_KG, Config.MAX_KG)
end

-- A slide's value at a weight: between two of its points, it changes evenly along the scale of powers of ten.
function Weight.slide(points: { Config.Point }, kg: number): number
	local weight = Weight.clean(kg)
	local first, last = points[1], points[#points]
	if weight <= first.kg then
		return first.value
	end
	if weight >= last.kg then
		return last.value
	end
	for index = 2, #points do
		local high = points[index]
		if weight <= high.kg then
			local low = points[index - 1]
			local t = math.log10(weight / low.kg) / math.log10(high.kg / low.kg)
			return low.value + (high.value - low.value) * t
		end
	end
	return last.value
end

-- A weight rolled from a table of pieces (Config/Weights) with a random number in [0, 1): a piece by its chance, then
-- a weight within it, any as likely as any other along the scale.
function Weight.roll(pieces: { Config.Piece }, random01: number): number
	local total = 0
	for _, piece in pieces do
		total += piece.chance
	end
	local roll = if random01 == random01 then math.clamp(random01, 0, 1 - 1e-12) else 0
	local target = roll * total
	local running = 0
	for _, piece in pieces do
		if piece.chance > 0 then
			if target < running + piece.chance then
				local t = (target - running) / piece.chance
				return math.clamp(math.floor(piece.from * (piece.to / piece.from) ^ t), piece.from, piece.to)
			end
			running += piece.chance
		end
	end
	return pieces[#pieces].to
end

-- A runway egg's weight: 100 kg to 49,999,999 kg.
function Weight.rollEgg(random01: number): number
	return Weight.roll(Config.RUNWAY_ROLL, random01)
end

-- A Titanic egg's weight (the Titan Egg event): 50 million kg to 99 million kg.
function Weight.rollTitanic(random01: number): number
	return Weight.roll(Config.TITANIC_ROLL, random01)
end

-- Whether an egg this heavy is a Titan egg (Config/Weights.TITANIC_KG: 50 million kg and up).
function Weight.isTitanic(kg: number?): boolean
	return kg ~= nil and Weight.clean(kg) >= Config.TITANIC_KG
end

-- A runway egg's weight worked out from some text (an egg's or a pet's id), always the same for the same text: for
-- eggs and pets saved before weights.
function Weight.fromSeed(text: string): number
	local hash = 7
	for index = 1, #text do
		hash = (hash * 31 + string.byte(text, index)) % 2147483647
	end
	for _ = 1, 3 do
		hash = (hash * 16807) % 2147483647
	end
	return Weight.rollEgg(hash / 2147483647)
end

-- The chance (0 to 1) that a weight rolled from these pieces is of each size (Config/Weights.SIZES).
function Weight.sizeOdds(pieces: { Config.Piece }): { [string]: number }
	local total = 0
	for _, piece in pieces do
		total += piece.chance
	end
	local odds: { [string]: number } = {}
	for _, piece in pieces do
		local logFrom, logTo = math.log10(piece.from), math.log10(piece.to)
		for index, size in Config.SIZES do
			local nextSize = Config.SIZES[index + 1]
			local low = math.max(logFrom, math.log10(size.from))
			local high = math.min(logTo, if nextSize then math.log10(nextSize.from) else math.huge)
			if high > low then
				odds[size.name] = (odds[size.name] or 0) + piece.chance / total * (high - low) / (logTo - logFrom)
			end
		end
	end
	return odds
end

-- The name of a weight's size: "Tiny" up to "Titanic".
function Weight.sizeOf(kg: number): string
	local weight = Weight.clean(kg)
	local name = Config.SIZES[1].name
	for _, size in Config.SIZES do
		if weight >= size.from then
			name = size.name
		end
	end
	return name
end

-- A weight as the game shows it: "850 kg", "12.4K kg", "2.45M kg".
function Weight.format(kg: number): string
	return NumberFormat.abbreviate(Weight.clean(kg)) .. " kg"
end

-- Whether an egg this heavy tramples obstacles (Config/Weights.TRAMPLE_KG). Pets trample by size instead: the
-- obstacles around their size or smaller (Shared/Obstacles.petTramples; their weight sets how big they are).
function Weight.tramples(kg: number?): boolean
	return kg ~= nil and Weight.clean(kg) >= Config.TRAMPLE_KG
end

-- An egg's rolling radius in studs.
function Weight.eggRadius(kg: number): number
	return Weight.slide(Config.EGG_RADIUS, kg)
end

-- How many times its zone's usual stamina requirement an egg this heavy needs (before it is kept to the zone's
-- range: see EggSpec).
function Weight.staminaFactor(kg: number): number
	return Weight.slide(Config.EGG_STAMINA, kg)
end

-- How many times its zone and rarity's grow time an egg this heavy takes to grow in the pen.
function Weight.hatchFactor(kg: number?): number
	return Weight.slide(Config.HATCH_TIME, kg or Config.TYPICAL_KG)
end

-- How many times its usual income a pet this heavy earns.
function Weight.incomeFactor(kg: number): number
	return Weight.slide(Config.PET_INCOME, kg)
end

-- How many times its usual stamina a second a pet this heavy costs to ride.
function Weight.rideCostFactor(kg: number): number
	return Weight.slide(Config.PET_RIDE_COST, kg)
end

-- How many times bigger than its model is drawn (Shared/PetModels) a pet is drawn at this weight. `build` is the
-- model's bulk as drawn: the cube root of its box's length x width x height, in studs.
function Weight.petScale(build: number, kg: number): number
	if build ~= build or build <= 0 then
		return 1
	end
	local bulk = Weight.slide(Config.PET_BULK, kg) * (build / Config.PET_BUILD_STUDS) ^ Config.PET_OWN_BUILD
	return bulk / build
end

return Weight
