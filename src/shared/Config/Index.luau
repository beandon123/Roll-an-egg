--!strict
-- The Index (the collection book): what its rewards pay (proposed 29 Nov 2026, from the owner's reference "Dino
-- Index", where each creature found pays dollars and a little stamina, and each page completed pays more).
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio. The pages and the sums are worked out in
-- Shared/Collection.

local Index = {}

-- A pet's reward, claimed once it has been found: this many seconds of what a typical Normal one earns in the pen
-- (the reference: a $1/s Dodo pays $100)...
Index.PET_DOLLAR_SECONDS = 100
-- ...and this share of its egg's stamina requirement, added to Max Stamina for good.
Index.PET_STAMINA_SHARE = 0.1

-- A page's reward, claimed once all its pets have been found: this many times all its pets' rewards together.
Index.PAGE_BONUS = 1

-- The mutations a page's pets count towards "MUTATIONS 1/4" (the reference's "VARIANTS 1/24"). The Golem Egg's pets
-- can also hatch Molten (Config/GolemEgg).
Index.MUTATIONS = { "Normal", "Gold", "Diamond", "Rainbow" }
Index.GOLEM_MUTATIONS = { "Normal", "Gold", "Diamond", "Rainbow", "Molten" }

-- What each page's zone card shows behind its name: "Painted", a painted picture of the zone (PAINTINGS), or
-- "Views", a 3D view down a path into it built by the server (Map/IndexScenes). The owner had painted pictures made
-- like their references to compare with the 3D views (30 Nov 2026: "we will see what looks better") and kept the
-- paintings (decided 1 Dec 2026); the 3D views are shelved, and "Views" brings them back.
Index.PICTURES = "Painted"

-- The painted pictures, by Index page id: drawn by tools/index-paintings (saved in paintings/) and uploaded to Roblox
-- 30 Nov 2026. A page with none here shows its 3D view. Repainted 1 Dec 2026 at the owner's request: the Snow (an
-- evening on a frozen lake under the northern lights, with ice spires), the Jungle (a real rainforest, a temple under
-- a waterfall), the Ocean (a shipwreck, a whale, sunken columns, a treasure chest), the Prehistoric zone (long-necked
-- dinosaurs in a swamp under a volcano) and the Giants Egg (a stone giant as big as the mountains, cradling an egg).
Index.PAINTINGS = {
	Forest = "rbxassetid://85794444487081",
	Desert = "rbxassetid://114807950671126",
	Snow = "rbxassetid://86581290376305",
	Jungle = "rbxassetid://110429680701383",
	Ocean = "rbxassetid://111208457407185",
	Volcano = "rbxassetid://106249503420196",
	Prehistoric = "rbxassetid://108823891121205",
	GolemEgg = "rbxassetid://101086564739054",
} :: { [string]: string }

return Index
