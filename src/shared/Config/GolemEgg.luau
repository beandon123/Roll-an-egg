--!strict
-- The Titan Egg (the Golem Egg until 1 Dec 2026, then the Giants Egg until 2 Dec 2026, when the owner renamed it and
-- its golems: "rename the golems to titans, and the egg to the titan egg"; the code still calls it GolemEgg and its
-- pets golems, so saved data, purchases and developer products are unchanged): the premium egg, bought only with
-- Robux, holding the titans (decided 26 Nov 2026). Players see the pets' names from their designs (PetModels/Golems:
-- the Coral Titan, the Fortress Titan...). Not to be mixed up with the Titanic Egg server event (Config/Events.TITAN),
-- a runway egg of 50 million kg or more. It never rolls on the runway. Its pets and their rarities (decided 27 Nov
-- 2026): two Mythic, two Secret, one Eternal and one Divine (no Legendary any more; it was to be one Legendary and one
-- Mythic). Two more Eternal titans, the Clock Tower and the Orrery, were in it for a day (3 Dec 2026), then taken out
-- again at the owner's request ("remove the 2 new added titans and keep clockwork one") and deleted ("Delete them").
--
-- A limited-time egg in the shop's Featured section (decided 29 Nov 2026, from the owner's reference): bought 1, 3, 10
-- or 50 at a time for 90, 225, 720 and 3,150 Robux (the 50 shown as down from 4,950), with the chance of each golem on
-- its card, the rarest at 1%, and beside it a tile for the Molten mutation, 1% (decided 3 Dec 2026: the Divine titan
-- had been shown Molten; the owner: "it shouldnt be like that. The molten mutation should have its own square next to
-- the fortress golem, showing all the titans 1 by 1 with the molten mutation. And it should still remain a 1%
-- chance"). Bought eggs open straight away (Logic/GolemEggs): each
-- golem is rolled from `pets`, then a mutation from `MUTATIONS` (the rarest can come out Molten, or any other).
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- pets: the six, each at its rarity, with its chance (they add up to 1). The Fortress Golem, the rarest at 1%, is
--       Divine, a rarity made for it (decided 29 Nov 2026: "rarest golem should be 1%, make a new divine tier for it").
--       The Treant was the Forest's Mythic too until the Toadstool King took its place there (decided 27 Nov 2026):
--       now only this egg hatches it.
--       Taken out (decided 27 Nov 2026), shelved in PetModels/Golems: the Sand, Rune, Moon, Storm and Glacier Golems;
--       earlier (26 Nov 2026) the Celestial Golem and the Jade Temple Guardian.

export type GolemEggPet = { pet: string, rarity: string, chance: number }

-- One way to buy it: `count` eggs for `robux`, a developer product each. `was` is the price struck through above the
-- button (what that many single eggs would cost). `order` is its place in the row of buttons, left to right.
export type Bundle = { id: string, count: number, robux: number, was: number?, productId: number, order: number }

export type Mutation = { name: string, chance: number }

local GolemEgg = {}

-- Its name everywhere players see it (decided 2 Dec 2026: "rename ... the egg to the titan egg"; it was the Giants
-- Egg from 1 Dec 2026).
GolemEgg.NAME = "Titan Egg"
-- What players call its pets, one and many (decided 2 Dec 2026: "rename the golems to titans").
GolemEgg.PET_WORD = "titan"
GolemEgg.PETS_WORD = "titans"
-- Its design in Shared/EggModels (the picture on its shop card).
GolemEgg.EGG = "GolemEgg"

-- Golems earn, sell and ride like the deepest zone's pets of their rarity (proposed: the premium egg's pets are among
-- the best in the game).
GolemEgg.ZONE = 7

-- When it leaves the shop, in seconds since 1 Jan 1970 (UTC). Proposed: 20 Dec 2026, 00:00 UTC. After that the buttons
-- stop selling it; a purchase already paid for is still given.
GolemEgg.ENDS_AT = 1_797_724_800

-- Chances (decided 2 Dec 2026: "1% for divine, 5% for eternal, then fill out the rest properly, treant should be
-- rarer than coral, lava should be rarer than ruins"; the four filled in are proposed, each Mythic and Secret pair
-- keeping about the same step as before). Were 38, 24, 18, 11, 8 and 1% (29 Nov 2026).
GolemEgg.pets = {
	{ pet = "CoralGolem", rarity = "Mythic", chance = 0.45 },
	{ pet = "Treant", rarity = "Mythic", chance = 0.27 },
	{ pet = "MossyRuinsGolem", rarity = "Secret", chance = 0.14 },
	{ pet = "LavaGolem", rarity = "Secret", chance = 0.08 },
	{ pet = "ClockworkGolem", rarity = "Eternal", chance = 0.05 },
	{ pet = "FortressGolem", rarity = "Divine", chance = 0.01 },
} :: { GolemEggPet }

-- The mutations a golem can hatch in, rarest first (proposed): the runway eggs' own odds (Config/Economy), plus Molten,
-- which otherwise only the shop's packs give (decided 29 Nov 2026: the rarest golem can come out "in magma mutation or
-- any other mutation"). The rest of the time it is Normal.
GolemEgg.MUTATIONS = {
	{ name = "Molten", chance = 0.01 },
	{ name = "Rainbow", chance = 0.01 },
	{ name = "Diamond", chance = 0.04 },
	{ name = "Gold", chance = 0.08 },
} :: { Mutation }

-- The mutation with a tile of its own on the shop card, beside the Divine titan's: every titan in turn, in it, each for
-- SHOWN_EVERY seconds (decided 3 Dec 2026). The Divine titan's own tile shows it as it is.
GolemEgg.SHOWN_MUTATION = "Molten"
GolemEgg.SHOWN_EVERY = 2.5

-- Decided 29 Nov 2026 (the owner: "the design and prices should be the same" as the reference).
GolemEgg.bundles = {
	{ id = "GolemEgg50", count = 50, robux = 3150, was = 4950, productId = 0, order = 1 },
	{ id = "GolemEgg10", count = 10, robux = 720, productId = 0, order = 2 },
	{ id = "GolemEgg3", count = 3, robux = 225, productId = 0, order = 3 },
	{ id = "GolemEgg1", count = 1, robux = 90, productId = 0, order = 4 },
} :: { Bundle }

local bundlesById: { [string]: Bundle } = {}
for _, bundle in GolemEgg.bundles do
	bundlesById[bundle.id] = bundle
end
GolemEgg.BundlesById = bundlesById

-- Whether it can still be bought at `now` (seconds since 1970, UTC).
function GolemEgg.onSale(now: number): boolean
	return now < GolemEgg.ENDS_AT
end

-- Whole seconds left on sale at `now` (0 once it has ended).
function GolemEgg.secondsLeft(now: number): number
	return math.max(0, math.floor(GolemEgg.ENDS_AT - now))
end

-- The golem an egg hatches, from a random number in [0, 1): the commonest is checked first.
function GolemEgg.rollPet(random01: number): GolemEggPet
	local running = 0
	for _, entry in GolemEgg.pets do
		running += entry.chance
		if random01 < running then
			return entry
		end
	end
	return GolemEgg.pets[#GolemEgg.pets]
end

-- The mutation a golem hatches in, from a random number in [0, 1): "Normal" unless one of MUTATIONS comes up (the
-- rarest is checked first).
function GolemEgg.rollMutation(random01: number): string
	local running = 0
	for _, mutation in GolemEgg.MUTATIONS do
		running += mutation.chance
		if random01 < running then
			return mutation.name
		end
	end
	return "Normal"
end

-- The chance of hatching in a mutation (0 for one the egg never gives).
function GolemEgg.mutationChance(name: string): number
	for _, mutation in GolemEgg.MUTATIONS do
		if mutation.name == name then
			return mutation.chance
		end
	end
	return 0
end

-- The titan the mutation's tile shows `seconds` into the card's clock: each of `pets` in turn, commonest first, for
-- SHOWN_EVERY seconds, then round again.
function GolemEgg.shownAt(seconds: number): GolemEggPet
	local turn = math.floor(math.max(0, seconds) / GolemEgg.SHOWN_EVERY)
	return GolemEgg.pets[turn % #GolemEgg.pets + 1]
end

-- A golem's entry, or nil if the egg does not hatch it.
function GolemEgg.entryOf(kind: string): GolemEggPet?
	for _, entry in GolemEgg.pets do
		if entry.pet == kind then
			return entry
		end
	end
	return nil
end

-- "38%", "1%", "0.5%": a chance as the card shows it.
function GolemEgg.percent(chance: number): string
	local value = math.floor(chance * 1000 + 0.5) / 10
	if value == math.floor(value) then
		return `{math.floor(value)}%`
	end
	return `{value}%`
end

return GolemEgg
