--!nocheck
-- Checks the 29 Nov 2026 work on saved-data tables and config: the limited-time Golem Egg (Config/GolemEgg, its prices,
-- chances and mutations, and Logic/GolemEggs opening it), the Index (Shared/Collection's pages and rewards,
-- Logic/Index claiming them), the Sell stall's "Sell (n)" (Logic/Stalls.sellItems) and the working fuse machine
-- (Logic/Fuse.apply).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local Collection = harness.load("src/shared/Collection")
	local CycleClock = harness.load("src/shared/CycleClock")
	local EggModels = harness.load("src/shared/EggModels")
	local GolemEgg = harness.load("src/shared/Config/GolemEgg")
	local IndexConfig = harness.load("src/shared/Config/Index")
	local PetModels = harness.load("src/shared/PetModels")
	local PetWorth = harness.load("src/shared/PetWorth")
	local Shop = harness.load("src/shared/Config/Shop")
	local Tuning = harness.load("src/shared/Config/Tuning")
	local Weight = harness.load("src/shared/Weight")
	local Weights = harness.load("src/shared/Config/Weights")
	local Zones = harness.load("src/shared/Config/Zones")

	local Fuse = harness.load("src/server/Logic/Fuse")
	local GolemEggs = harness.load("src/server/Logic/GolemEggs")
	local Index = harness.load("src/server/Logic/Index")
	local Stalls = harness.load("src/server/Logic/Stalls")

	local function newData()
		return {
			Dollars = 0,
			MaxStaminaBonus = 0,
			Eggs = {},
			Hatching = {},
			Pets = {},
			PenLevel = 1,
			Mount = "",
			Discovered = {},
			IndexClaimed = {},
			Stats = { EggsClaimed = 0, EggsSold = 0 },
		}
	end

	-- Hands out the given numbers in turn, then repeats the last.
	local function sequence(...)
		local values = { ... }
		local index = 0
		return function()
			index = math.min(index + 1, #values)
			return values[index]
		end
	end

	local function seeded(seed)
		local state = seed
		return function()
			state = (state * 16807) % 2147483647
			return (state - 1) / 2147483646
		end
	end

	local uidCount = 0
	local function newUid()
		uidCount += 1
		return "uid" .. uidCount
	end

	local function pet(uid, kind, fields)
		local entry = Collection.EntriesByKind[kind]
		local made = {
			uid = uid,
			kind = kind,
			egg = entry.egg,
			zone = entry.zone,
			rarity = entry.rarity,
			variant = "Normal",
			kg = Weights.TYPICAL_KG,
			inPen = false,
			hatchedAt = 0,
		}
		for key, value in fields or {} do
			made[key] = value
		end
		return made
	end

	describe("Golem Egg: the shop's limited-time egg", function()
		it("holds the six titans, commonest first, the rarest at 1%, their chances adding up to 1", function()
			-- The Clock Tower and Orrery Titans were in it on 3 Dec 2026, taken out again the same day and deleted.
			expect.equal(#GolemEgg.pets, 6)
			expect.equal(GolemEgg.entryOf("ClockTowerTitan"), nil)
			expect.equal(GolemEgg.entryOf("OrreryTitan"), nil)
			local total = 0
			for index, entry in GolemEgg.pets do
				total += entry.chance
				if index > 1 then
					expect.truthy(entry.chance <= GolemEgg.pets[index - 1].chance, entry.pet .. " rarer")
				end
			end
			expect.near(total, 1, 1e-9)
			local rarest = GolemEgg.pets[#GolemEgg.pets]
			expect.equal(rarest.pet, "FortressGolem")
			-- Decided 29 Nov 2026: "rarest golem should be 1%, make a new divine tier for it".
			expect.equal(rarest.rarity, "Divine")
			expect.equal(rarest.chance, 0.01)
			expect.truthy(rarest.chance == 0.01 or rarest.chance == 0.005, "the owner: 1% or .5%")
			-- Decided 2 Dec 2026: Eternal 5%, the Treant rarer than the Coral Golem, the Lava rarer than the Mossy Ruins.
			local chance = {}
			for _, entry in GolemEgg.pets do
				chance[entry.pet] = entry.chance
			end
			expect.equal(chance.ClockworkGolem, 0.05)
			expect.equal(GolemEgg.percent(0.015), "1.5%")
			expect.truthy(chance.Treant < chance.CoralGolem and chance.LavaGolem < chance.MossyRuinsGolem)
			expect.equal(GolemEgg.percent(0.45), "45%")
			expect.equal(GolemEgg.percent(0.01), "1%")
			expect.equal(GolemEgg.percent(0.005), "0.5%")
		end)

		it("shows players the Titan Egg and its titans, apart from the Titanic Egg event", function()
			-- Decided 2 Dec 2026: "rename the golems to titans, and the egg to the titan egg, and change the name of the
			-- titan egg event into titanic egg event". Only the names players see changed: the code's ids (GolemEgg,
			-- CoralGolem, the event's "Titan") and so saved data and developer products stay as they were.
			expect.equal(GolemEgg.NAME, "Titan Egg")
			expect.equal(EggModels.describe(GolemEgg.EGG).name, "Titan Egg")
			expect.equal(EggModels.describe(GolemEgg.EGG).hatches, "a titan")
			local names = {}
			for _, entry in GolemEgg.pets do
				table.insert(names, PetModels.describe(entry.pet).name)
			end
			expect.equal(
				table.concat(names, ","),
				"Coral Titan,Treant,Mossy Ruins Titan,Lava Titan,Clockwork Titan,Fortress Titan"
			)
			for _, kind in PetModels.shelved() do
				local name = PetModels.describe(kind).name
				expect.falsy(string.find(name, "Golem", 1, true), name .. " is a titan now")
			end
			expect.equal(PetModels.describe("SandGolem").name, "Sand Titan")
			expect.equal(EggModels.describe("LavaGolem").name, "Lava Titan Egg")
			expect.equal(CycleClock.EVENT_NAMES.Titan, "Titanic Egg")
		end)

		it("shows the Molten mutation on a tile of its own, every titan in turn, at its 1%", function()
			-- Decided 3 Dec 2026: the Divine titan is no longer shown Molten; "the molten mutation should have its own
			-- square next to the fortress golem, showing all the titans 1 by 1 with the molten mutation. And it should
			-- still remain a 1% chance".
			expect.equal(GolemEgg.SHOWN_MUTATION, "Molten")
			expect.equal(GolemEgg.mutationChance("Molten"), 0.01)
			expect.equal(GolemEgg.percent(GolemEgg.mutationChance(GolemEgg.SHOWN_MUTATION)), "1%")
			expect.equal(GolemEgg.mutationChance("Normal"), 0)
			local every = GolemEgg.SHOWN_EVERY
			expect.truthy(every >= 1.5 and every <= 4, "long enough to see each one")
			-- Each titan in turn, commonest first, then round again.
			local order = {}
			for turn = 0, #GolemEgg.pets - 1 do
				table.insert(order, GolemEgg.shownAt(turn * every + every / 2).pet)
			end
			expect.equal(
				table.concat(order, ","),
				"CoralGolem,Treant,MossyRuinsGolem,LavaGolem,ClockworkGolem,FortressGolem"
			)
			expect.equal(GolemEgg.shownAt(0).pet, "CoralGolem")
			expect.equal(GolemEgg.shownAt(every - 0.01).pet, "CoralGolem")
			expect.equal(GolemEgg.shownAt(every).pet, "Treant")
			expect.equal(GolemEgg.shownAt(#GolemEgg.pets * every + 0.1).pet, "CoralGolem")
		end)

		it("is sold 1, 3, 10 or 50 at a time at the reference's prices", function()
			local prices = {}
			for _, bundle in GolemEgg.bundles do
				prices[bundle.count] = bundle.robux
			end
			expect.equal(prices[1], 90)
			expect.equal(prices[3], 225)
			expect.equal(prices[10], 720)
			expect.equal(prices[50], 3150)
			expect.equal(GolemEgg.BundlesById.GolemEgg50.was, 4950)
			-- Left to right: 50, 10, 3, 1.
			expect.equal(GolemEgg.bundles[1].count, 50)
			expect.equal(GolemEgg.bundles[4].count, 1)
		end)

		it("rolls golems and mutations by their chances, Molten among the mutations", function()
			expect.equal(GolemEgg.rollPet(0).pet, "CoralGolem")
			expect.equal(GolemEgg.rollPet(0.449).pet, "CoralGolem")
			expect.equal(GolemEgg.rollPet(0.45).pet, "Treant")
			expect.equal(GolemEgg.rollPet(0.945).pet, "ClockworkGolem")
			expect.equal(GolemEgg.rollPet(0.989).pet, "ClockworkGolem")
			expect.equal(GolemEgg.rollPet(0.995).pet, "FortressGolem")
			expect.equal(GolemEgg.rollPet(0.99999).pet, "FortressGolem")
			expect.equal(GolemEgg.rollMutation(0), "Molten")
			expect.equal(GolemEgg.rollMutation(0.015), "Rainbow")
			expect.equal(GolemEgg.rollMutation(0.5), "Normal")
			local seen = {}
			for _, mutation in GolemEgg.MUTATIONS do
				seen[mutation.name] = true
			end
			expect.truthy(seen.Molten and seen.Gold and seen.Diamond and seen.Rainbow, "every mutation can come up")

			local random = seeded(7)
			local fortress, molten = 0, 0
			local rolls = 20000
			for _ = 1, rolls do
				if GolemEgg.rollPet(random()).pet == "FortressGolem" then
					fortress += 1
				end
				if GolemEgg.rollMutation(random()) == "Molten" then
					molten += 1
				end
			end
			expect.near(fortress / rolls, 0.01, 0.003)
			expect.near(molten / rolls, 0.01, 0.003)
		end)

		it("counts as the deepest zone, and leaves the shop on its end date", function()
			expect.equal(GolemEgg.ZONE, #Zones.List)
			expect.truthy(GolemEgg.onSale(GolemEgg.ENDS_AT - 1))
			expect.falsy(GolemEgg.onSale(GolemEgg.ENDS_AT))
			expect.equal(GolemEgg.secondsLeft(GolemEgg.ENDS_AT - 90061), 90061)
			expect.equal(GolemEgg.secondsLeft(GolemEgg.ENDS_AT + 5), 0)
		end)

		it("gives its eggs when Roblox reports a purchase of one of its products", function()
			local bundle = GolemEgg.BundlesById.GolemEgg10
			bundle.productId = 123456
			local reward, itemId = Shop.rewardForProductId(123456)
			bundle.productId = 0
			expect.equal(itemId, "GolemEgg10")
			expect.equal(reward.kind, "GolemEggs")
			expect.equal(reward.count, 10)
		end)

		it("opens eggs at once into golems, which join the pen while it has room and the collection", function()
			local data = newData()
			-- Golem, mutation, weight for each egg.
			local golems = GolemEggs.open(data, 2, sequence(0.995, 0, 0.5, 0.1, 0.5, 0.5), newUid, 100)
			expect.equal(#golems, 2)
			expect.equal(#data.Pets, 2)
			local first, second = data.Pets[1], data.Pets[2]
			expect.equal(first.kind, "FortressGolem")
			expect.equal(first.variant, "Molten")
			expect.equal(first.egg, GolemEgg.EGG)
			expect.equal(first.zone, GolemEgg.ZONE)
			expect.equal(first.rarity, "Divine")
			expect.equal(first.hatchedAt, 100)
			expect.truthy(first.inPen, "into the pen")
			expect.equal(second.kind, "CoralGolem")
			expect.equal(second.variant, "Normal")
			expect.truthy(data.Discovered["FortressGolem/Molten"], "in the collection")
			expect.equal(data.Stats.GolemEggsOpened, 2)
			-- Worth what the deepest zone's pets of their rarity are.
			expect.equal(
				PetWorth.income(first),
				PetWorth.income({ zone = #Zones.List, rarity = "Divine", variant = "Molten", kg = first.kg })
			)
		end)

		it("opens at most 50 at once, and says how much room is left under the pet limit", function()
			local data = newData()
			local golems = GolemEggs.open(data, 80, seeded(3), newUid, 0)
			expect.equal(#golems, GolemEggs.MAX_COUNT)
			expect.equal(GolemEggs.room(data), Tuning.MAX_PETS - 50)
			GolemEggs.open(data, 50, seeded(4), newUid, 0)
			expect.equal(GolemEggs.room(data), 0)
		end)
	end)

	describe("Index: the collection book", function()
		it("has a page for each zone with eggs, in runway order, and one for the Titan Egg", function()
			local last = Collection.Pages[#Collection.Pages]
			expect.equal(last.id, "GolemEgg")
			-- Renamed the Giants Egg (decided 1 Dec 2026), then the Titan Egg (decided 2 Dec 2026); its id stays GolemEgg
			-- so saved data is unchanged.
			expect.equal(GolemEgg.NAME, "Titan Egg")
			expect.equal(last.name, "Titan Egg")
			expect.equal(#last.entries, #GolemEgg.pets)
			expect.equal(Collection.Pages[1].id, "Forest")
			expect.equal(Collection.Pages[1].entries[1].kind, "Squirrel")
			local _, total = Collection.counts({})
			local expected = #GolemEgg.pets
			for _, zone in Zones.List do
				expected += #zone.eggs
			end
			expect.equal(total, expected)
		end)

		it("counts a pet found in any mutation, and its mutations found", function()
			local discovered = { ["Fox/Gold"] = true, ["Fox/Normal"] = true, ["FortressGolem/Molten"] = true }
			expect.truthy(Collection.isFound(discovered, "Fox"))
			expect.falsy(Collection.isFound(discovered, "Bunny"))
			expect.falsy(Collection.isFound({ ["Foxy/Gold"] = true }, "Fox"), "a different pet")
			local found, total = Collection.mutationsFound(discovered, Collection.EntriesByKind.Fox)
			expect.equal(found, 2)
			expect.equal(total, 4)
			found, total = Collection.mutationsFound(discovered, Collection.EntriesByKind.FortressGolem)
			expect.equal(found, 1)
			expect.equal(total, 5)
			expect.equal(Collection.counts(discovered), 2)
		end)

		it("pays for a pet its typical earnings over 100 seconds and a tenth of its egg's stamina", function()
			local squirrel = Collection.petReward(Collection.EntriesByKind.Squirrel)
			expect.equal(squirrel.dollars, 100)
			expect.equal(squirrel.stamina, 5)
			expect.equal(IndexConfig.PET_DOLLAR_SECONDS, 100)
			local forest = Collection.pageReward(Collection.PagesById.Forest)
			local dollars, stamina = 0, 0
			for _, entry in Collection.PagesById.Forest.entries do
				dollars += Collection.petReward(entry).dollars
				stamina += Collection.petReward(entry).stamina
			end
			expect.equal(forest.dollars, dollars * IndexConfig.PAGE_BONUS)
			expect.equal(forest.stamina, stamina * IndexConfig.PAGE_BONUS)
		end)

		it("claims a found pet's reward once, a page's once it is complete, and everything ready at once", function()
			local data = newData()
			expect.equal(Index.claim(data, "pet:Fox").count, 0, "not found yet")
			data.Discovered["Fox/Normal"] = true
			local paid = Index.claim(data, "pet:Fox")
			local fox = Collection.petReward(Collection.EntriesByKind.Fox)
			expect.equal(paid.count, 1)
			expect.equal(paid.dollars, fox.dollars)
			expect.equal(data.Dollars, fox.dollars)
			expect.equal(data.MaxStaminaBonus, fox.stamina)
			expect.equal(Index.claim(data, "pet:Fox").count, 0, "once only")
			expect.equal(Index.claim(data, "page:Forest").count, 0, "the page is not complete")
			expect.equal(Index.claim(data, "pet:Nothing").count, 0)
			expect.equal(Index.claim(data, "nonsense").count, 0)

			for _, entry in Collection.PagesById.Forest.entries do
				data.Discovered[entry.kind .. "/Normal"] = true
			end
			local ready = Collection.claimable(data.Discovered, data.IndexClaimed)
			expect.equal(#ready, #Collection.PagesById.Forest.entries - 1 + 1, "seven pets and the page")
			local all = Index.claim(data, Index.ALL)
			expect.equal(all.count, #ready)
			expect.truthy(data.IndexClaimed["page:Forest"], "the page")
			expect.equal(#Collection.claimable(data.Discovered, data.IndexClaimed), 0)
			local state = Index.state(data)
			expect.truthy(table.find(state.claimed, "pet:Squirrel"))
			expect.truthy(table.find(state.discovered, "Fox/Normal"))
			-- Decided 2 Dec 2026: a zone page also gives that zone's saddle.
			expect.truthy(data.Saddles and data.Saddles.Forest, "the Forest Saddle")
			expect.equal(all.saddles[1], "Forest")
			expect.equal(data.SaddleEquipped, "Forest", "put on, with none on before")
			expect.equal(Index.state(data).saddle, "Forest")
			expect.equal(Index.state(data).saddles[1], "Forest")
		end)

		it("gives each zone page a saddle whose rarity sets its boost, and rides with the one picked", function()
			local Saddles = harness.load("src/shared/Config/Saddles")
			local Stats = harness.load("src/server/Logic/Stats")
			local Rarities = harness.load("src/shared/Config/Rarities")
			expect.equal(#Saddles.List, 7)
			for index, saddle in Saddles.List do
				expect.equal(saddle.zone, index)
				expect.equal(Collection.pageReward(Collection.PagesById[saddle.id]).saddle, saddle.id)
				-- Decided 2 Dec 2026: the boost depends on the saddle's rarity (rising zone by zone).
				expect.truthy(Rarities.Info[saddle.rarity], saddle.id .. " has a rarity")
				expect.equal(Saddles.boost(saddle), Saddles.BOOST[saddle.rarity])
				if index > 1 then
					expect.truthy(
						Saddles.boost(saddle) > Saddles.boost(Saddles.List[index - 1]),
						saddle.id .. " gives more"
					)
				end
			end
			expect.equal(Saddles.ById.Forest.rarity, "Common")
			expect.equal(Saddles.ById.Prehistoric.rarity, "Secret")
			expect.equal(
				Collection.pageReward(Collection.PagesById.GolemEgg).saddle,
				nil,
				"no saddle for the Giants Egg"
			)
			expect.equal(Saddles.percent(Saddles.ById.Forest), "+5%")

			-- Only the saddle picked counts, and only one that is owned.
			local data = newData()
			local plain = Stats.maxStamina(data)
			data.Saddles = { Forest = true, Volcano = true }
			expect.near(Stats.maxStamina(data), plain, 1e-6, "none picked")
			expect.equal(Index.equipSaddle(data, "Forest"), true)
			expect.near(Stats.maxStamina(data), plain * 1.05, 1e-6)
			expect.equal(Index.equipSaddle(data, "Volcano"), true)
			expect.near(Stats.maxStamina(data), plain * Saddles.BOOST.Mythic, 1e-6)
			expect.equal(Index.equipSaddle(data, "Snow"), false, "not owned")
			expect.equal(Index.equipSaddle(data, "Nonsense"), false)
			expect.equal(data.SaddleEquipped, "Volcano")
			expect.equal(Index.equipSaddle(data, ""), true, "taken off")
			expect.near(Stats.maxStamina(data), plain, 1e-6)
			expect.equal(Saddles.multiplierOf({}), 1)

			-- A newly won saddle goes on only if it beats the one on.
			data.SaddleEquipped = "Volcano"
			data.IndexClaimed = {}
			data.Discovered = {}
			for _, entry in Collection.PagesById.Desert.entries do
				data.Discovered[entry.kind .. "/Normal"] = true
			end
			Index.claim(data, "page:Desert")
			expect.truthy(data.Saddles.Desert, "won")
			expect.equal(data.SaddleEquipped, "Volcano", "kept the better one on")
		end)
	end)

	describe("Sell stall: Sell (n)", function()
		it("sells the picked pets out of the pen and eggs, but never pen pets or the ridden one", function()
			local data = newData()
			data.Pets = {
				pet("a", "Fox"),
				pet("b", "Bear", { inPen = true }),
				pet("c", "Owl"),
				pet("d", "Bunny"),
			}
			data.Mount = "c"
			data.Eggs = {
				{ uid = "e1", zone = 1, rarity = "Common", kind = "Leafy", kg = Weights.TYPICAL_KG, claimedAt = 0 },
				{ uid = "e2", zone = 1, rarity = "Common", kind = "Leafy", kg = Weights.TYPICAL_KG, claimedAt = 0 },
			}
			local expected = PetWorth.sellPrice(data.Pets[1]) + PetWorth.sellPrice(data.Pets[4])
			expected += Stalls.eggValue(data.Eggs[1])
			local sold, dollars = Stalls.sellItems(data, { "a", "b", "c", "d", "missing" }, { "e1", "nope" })
			expect.equal(sold, 3)
			expect.equal(dollars, expected)
			expect.equal(data.Dollars, expected)
			expect.equal(#data.Pets, 2, "the pen pet and the ridden one stay")
			expect.equal(#data.Eggs, 1)
			expect.equal(data.Eggs[1].uid, "e2")
			expect.equal(data.Stats.PetsSold, 2)
			expect.equal(data.Stats.EggsSold, 1)
		end)
	end)

	describe("Fuse machine: Fuse!", function()
		it("turns three of the same pet into an egg of their kind, keeping a mutation and growing a size", function()
			local data = newData()
			data.Pets = {
				pet("f1", "Fox", { variant = "Gold", kg = 20_000 }),
				pet("f2", "Fox", { kg = 30_000 }),
				pet("f3", "Fox", { kg = 40_000 }),
			}
			-- Variant from the first pet (Gold), size from the third (Normal), and it grows: Big, at a weight within it.
			local egg, why = Fuse.apply(data, { "f1", "f2", "f3" }, sequence(0, 0.9, 0, 0.5), "egg1", 50)
			expect.equal(why, nil)
			expect.equal(#data.Pets, 0)
			expect.equal(#data.Eggs, 1)
			expect.equal(egg.uid, "egg1")
			expect.equal(egg.kind, "Foxtail")
			expect.equal(egg.zone, 1)
			expect.equal(egg.rarity, "Uncommon")
			expect.equal(egg.variant, "Gold")
			expect.equal(egg.claimedAt, 50)
			expect.equal(Weight.sizeOf(egg.kg), "Big")
			expect.equal(data.Stats.PetsFused, 3)
		end)

		it("keeps the size, and the heaviest such pet's weight, when it does not grow", function()
			local data = newData()
			data.Pets = {
				pet("b1", "Bear", { kg = 200_000 }),
				pet("b2", "Bear", { kg = 300_000 }),
				pet("b3", "Bear", { kg = 400_000 }),
			}
			-- Big grows 90% of the time: a roll of 0.95 keeps it Big.
			local egg = Fuse.apply(data, { "b1", "b2", "b3" }, sequence(0, 0, 0.95), "egg2", 0)
			expect.equal(Weight.sizeOf(egg.kg), "Big")
			expect.equal(egg.kg, 400_000)
		end)

		it("refuses mixed kinds, pets in the pen, the ridden pet, golems and pets the player does not have", function()
			local data = newData()
			data.Pets = {
				pet("x1", "Fox"),
				pet("x2", "Fox"),
				pet("x3", "Bunny"),
				pet("x4", "Fox", { inPen = true }),
				pet("x5", "Fox"),
				pet("g1", "LavaGolem"),
				pet("g2", "LavaGolem"),
				pet("g3", "LavaGolem"),
			}
			data.Mount = "x5"
			local random = sequence(0.5)
			expect.equal(select(2, Fuse.apply(data, { "x1", "x2", "x3" }, random, "e", 0)), "MixedSpecies")
			expect.equal(select(2, Fuse.apply(data, { "x1", "x2", "x4" }, random, "e", 0)), "InPen")
			expect.equal(select(2, Fuse.apply(data, { "x1", "x2", "x5" }, random, "e", 0)), "Riding")
			expect.equal(select(2, Fuse.apply(data, { "g1", "g2", "g3" }, random, "e", 0)), "NoEgg")
			expect.equal(select(2, Fuse.apply(data, { "x1", "x2", "zz" }, random, "e", 0)), "NoPet")
			expect.equal(select(2, Fuse.apply(data, { "x1", "x2" }, random, "e", 0)), "WrongCount")
			expect.equal(select(2, Fuse.apply(data, { "x1", "x1", "x2" }, random, "e", 0)), "SamePetTwice")
			expect.equal(#data.Pets, 8, "nothing taken")
			expect.equal(#data.Eggs, 0)
		end)

		it("picks a grown weight within its size", function()
			for _, size in Weights.SIZES do
				for _, roll in { 0, 0.5, 0.999 } do
					expect.equal(Weight.sizeOf(Fuse.weightWithin(size.name, roll)), size.name, size.name)
				end
			end
		end)
	end)
end
