--!strict
-- Traits every pet has on top of its species: a variant and a size.
-- Pure data and math (no Roblox APIs) so the test runner can load it outside Studio.
--
-- Variants are rolled when a pet hatches (Config/Economy.VARIANTS has their odds and what they are worth).
-- Sizes are a ladder: the names of weights (Config/Weights.SIZES; decided 26 Nov 2026, every egg and pet has a
-- weight in kg). A pet's size is its weight's name, from Tiny (100 kg) to Titanic (50 million kg and up, only from the
-- Titanic egg event). The fuse machine turns three of the same pet into one that is usually a size bigger (see
-- Logic/Fuse; not switched on yet).

local Economy = require(script.Parent.Economy)

local PetTraits = {}

-- Rarest last. A pet's variant is rolled when it hatches.
PetTraits.Variants = {}
for _, variant in Economy.VARIANTS do
	table.insert(PetTraits.Variants, variant.name)
end

-- Smallest first.
PetTraits.Sizes = { "Tiny", "Small", "Normal", "Big", "Huge", "Giant", "Colossal", "Titanic" }

-- The chance that the fuse machine grows a pet of this size one step (decided: certain up to Big, then 10% less
-- for each step after it). Titanic is the biggest and cannot grow.
PetTraits.GROW_CHANCE = {
	Tiny = 1,
	Small = 1,
	Normal = 1,
	Big = 0.9,
	Huge = 0.8,
	Giant = 0.7,
	Colossal = 0.6,
	Titanic = 0,
} :: { [string]: number }

local sizeIndex: { [string]: number } = {}
for index, size in PetTraits.Sizes do
	sizeIndex[size] = index
end

local isVariant: { [string]: boolean } = {}
for _, variant in PetTraits.Variants do
	isVariant[variant] = true
end

function PetTraits.isVariant(variant: string): boolean
	return isVariant[variant] == true
end

-- A size's place on the ladder (1 = Tiny), or nil if it is not a size.
function PetTraits.sizeIndex(size: string): number?
	return sizeIndex[size]
end

-- The next size up; the biggest size stays where it is.
function PetTraits.nextSize(size: string): string
	local index = sizeIndex[size]
	if index == nil then
		return size
	end
	return PetTraits.Sizes[math.min(index + 1, #PetTraits.Sizes)]
end

return PetTraits
