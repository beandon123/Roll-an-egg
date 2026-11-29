--!strict
-- The Golem Egg: the premium egg, bought only with Robux, holding the golems (decided 26 Nov 2026). It never rolls on
-- the runway. Its six pets and their rarities (decided 27 Nov 2026): two Mythic, two Secret, one Eternal and one Divine
-- (no Legendary any more; it was to be one Legendary and one Mythic). Buying and hatching it, and its odds, are not
-- built yet; for now these are its golems, which the admin panel can spawn.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- pets: the six, each at its rarity. `meant` is the rarity the owner chose where the game has no such rarity yet: the
--       Fortress Golem is the Divine one, drawn and counted as Eternal (the highest there is) until Divine is built.
--       The Treant was the Forest's Mythic too until the Toadstool King took its place there (decided 27 Nov 2026):
--       now only this egg hatches it.
--       Taken out (decided 27 Nov 2026), shelved in PetModels/Golems: the Sand, Rune, Moon, Storm and Glacier Golems;
--       earlier (26 Nov 2026) the Celestial Golem and the Jade Temple Guardian.

export type GolemEggPet = { pet: string, rarity: string, meant: string? }

local GolemEgg = {}

GolemEgg.NAME = "Golem Egg"

GolemEgg.pets = {
	{ pet = "CoralGolem", rarity = "Mythic" },
	{ pet = "Treant", rarity = "Mythic" },
	{ pet = "MossyRuinsGolem", rarity = "Secret" },
	{ pet = "LavaGolem", rarity = "Secret" },
	{ pet = "ClockworkGolem", rarity = "Eternal" },
	{ pet = "FortressGolem", rarity = "Eternal", meant = "Divine" },
} :: { GolemEggPet }

return GolemEgg
