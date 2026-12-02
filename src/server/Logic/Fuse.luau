--!strict
-- The rules of the fuse machine: three of the same pet go in, and one egg of that pet comes out, which hatches
-- (usually) a size bigger.
--
--   - Exactly three pets, all of the same species (three Mammoths, never a Mammoth and a Dolphin).
--   - Variants and sizes may be mixed.
--   - Variant: each pet put in passes on its variant with a 1 in 3 chance (one Golden of three -> 33% Golden).
--   - Size: each pet put in has a 1 in 3 chance to set the size. The result then grows one step from that pet's
--     size: always up to Big, then less often (Big -> Huge 90%, Huge -> Giant 80%, Giant -> Colossal 70%,
--     Colossal -> Titanic 60%; see PetTraits.GROW_CHANCE). If it does not grow, it keeps that size.
--     Three Normal -> Big; three Big -> 90% Huge, 10% Big.
--   - The variant and the size are rolled separately.
--
-- The machine works (29 Nov 2026): StationService calls Fuse.apply, which takes the three pets out of a player's data
-- and puts the egg in their inventory, keeping the rolled mutation (Logic/Hatchery hatches an egg with a `variant` in
-- it). A pet's size is its weight's name (Shared/Weight). No Roblox objects, so tests run outside Studio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local EggSpec = require(Shared.EggSpec)
local PetTraits = require(Shared.Config.PetTraits)
local Weight = require(Shared.Weight)
local Weights = require(Shared.Config.Weights)

-- The parts of a saved pet that fusing looks at.
export type Pet = { uid: string, species: string, variant: string, size: string }

-- Why a set of pets cannot be fused.
export type Refusal = "WrongCount" | "SamePetTwice" | "MixedSpecies" | "BadTraits"

local Fuse = {}

Fuse.COUNT = 3

-- Whether these pets can go into the fuse machine together, and if not, why.
function Fuse.check(pets: { Pet }): (boolean, Refusal?)
	if #pets ~= Fuse.COUNT then
		return false, "WrongCount"
	end
	local seen: { [string]: boolean } = {}
	for _, pet in pets do
		if seen[pet.uid] then
			return false, "SamePetTwice"
		end
		seen[pet.uid] = true
		if pet.species ~= pets[1].species then
			return false, "MixedSpecies"
		end
		if not PetTraits.isVariant(pet.variant) or PetTraits.sizeIndex(pet.size) == nil then
			return false, "BadTraits"
		end
	end
	return true, nil
end

-- The chances of each variant and each size coming out, as { [name] = chance from 0 to 1 }. For showing the odds
-- before the player fuses.
function Fuse.odds(pets: { Pet }): ({ [string]: number }, { [string]: number })
	local variants: { [string]: number } = {}
	local sizes: { [string]: number } = {}
	local share = 1 / #pets
	local function add(size: string, chance: number)
		if chance > 0 then
			sizes[size] = (sizes[size] or 0) + chance
		end
	end
	for _, pet in pets do
		variants[pet.variant] = (variants[pet.variant] or 0) + share
		local grow = PetTraits.GROW_CHANCE[pet.size] or 0
		add(PetTraits.nextSize(pet.size), share * grow)
		add(pet.size, share * (1 - grow))
	end
	return variants, sizes
end

-- Rolls what the egg will hatch into. `random` returns a number in [0, 1); it is called three times: to pick the
-- pet that passes on its variant, to pick the pet that sets the size, and to decide whether that size grows.
-- Only call this for pets that pass `check`.
function Fuse.roll(pets: { Pet }, random: () -> number): (string, string)
	local function pick(): Pet
		local index = math.clamp(math.floor(random() * #pets) + 1, 1, #pets)
		return pets[index]
	end
	local variant = pick().variant
	local size = pick().size
	if random() < (PetTraits.GROW_CHANCE[size] or 0) then
		size = PetTraits.nextSize(size)
	end
	return variant, size
end

----------------------------------------------------------------------------------------------------------------
-- The machine

-- Why the machine refused a player's pets, on top of `Refusal`: one is not theirs ("NoPet"), is in the pen ("InPen")
-- or is the pet they ride ("Riding"), or the pet has no egg of its own to come back as ("NoEgg": the Golem Egg's
-- golems).
export type MachineRefusal = Refusal | "NoPet" | "InPen" | "Riding" | "NoEgg"

-- A random weight within a size (Config/Weights.SIZES), spread evenly on a log scale: the weight a pet comes out at
-- when fusing grew it a size (proposed 29 Nov 2026; how a fused pet's weight is worked out was not decided).
function Fuse.weightWithin(size: string, random01: number): number
	for index, entry in Weights.SIZES do
		if entry.name == size then
			local nextSize = Weights.SIZES[index + 1]
			local top = if nextSize then nextSize.from - 1 else Weights.MAX_KG
			local low, high = math.log10(entry.from), math.log10(top)
			local kg = math.floor(10 ^ (low + (high - low) * random01) + 0.5)
			return Weight.clean(math.clamp(kg, entry.from, top))
		end
	end
	return Weights.TYPICAL_KG
end

-- Whether one of a player's pets may go in the machine, and if not, why.
function Fuse.fusible(data, pet): (boolean, MachineRefusal?)
	if pet.inPen then
		return false, "InPen"
	end
	if data.Mount == pet.uid then
		return false, "Riding"
	end
	if EggSpec.placeOf(pet.egg) == nil then
		return false, "NoEgg"
	end
	return true, nil
end

-- Fuses three of the player's pets (by uid) into one egg of their kind, in the inventory. `random` returns a number in
-- [0, 1) (see Fuse.roll; once more for a grown size's weight); `eggUid` is the new egg's id. The egg has the rolled
-- mutation as its `variant`, and weighs what the pet that set its size did, or, if that size grew, a weight within the
-- new size (Fuse.weightWithin). Returns the egg, or nil and why not.
function Fuse.apply(data, uids: { string }, random: () -> number, eggUid: string, now: number): (any?, MachineRefusal?)
	if #uids ~= Fuse.COUNT then
		return nil, "WrongCount"
	end
	local chosen = {}
	for _, uid in uids do
		local found = nil
		for _, pet in data.Pets do
			if pet.uid == uid then
				found = pet
				break
			end
		end
		if found == nil then
			return nil, "NoPet"
		end
		local ok, why = Fuse.fusible(data, found)
		if not ok then
			return nil, why
		end
		table.insert(chosen, found)
	end
	local pets: { Pet } = {}
	for _, pet in chosen do
		table.insert(pets, { uid = pet.uid, species = pet.kind, variant = pet.variant, size = Weight.sizeOf(pet.kg) })
	end
	local ok, refusal = Fuse.check(pets)
	if not ok then
		return nil, refusal
	end

	local variant, size = Fuse.roll(pets, random)
	-- Kept as it was by the heaviest pet of that size put in; otherwise it grew, to a weight within the new size.
	local kg = nil
	for _, pet in chosen do
		if Weight.sizeOf(pet.kg) == size and (kg == nil or pet.kg > kg) then
			kg = pet.kg
		end
	end
	if kg == nil then
		kg = Fuse.weightWithin(size, random())
	end

	local first = chosen[1]
	local zone, rarity = EggSpec.placeOf(first.egg)
	for _, pet in chosen do
		local index = table.find(data.Pets, pet)
		if index then
			table.remove(data.Pets, index)
		end
	end
	local egg = {
		uid = eggUid,
		zone = zone or first.zone,
		rarity = rarity or first.rarity,
		kind = first.egg,
		kg = Weight.clean(kg),
		claimedAt = now,
		variant = variant,
	}
	table.insert(data.Eggs, egg)
	data.Stats = data.Stats or {}
	data.Stats.PetsFused = (data.Stats.PetsFused or 0) + Fuse.COUNT
	return egg, nil
end

return Fuse
