--!nocheck
-- Checks that the config tables agree with each other and with the design request (docs/REQUEST.md).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local Rarities = harness.load("src/shared/Config/Rarities")
	local Zones = harness.load("src/shared/Config/Zones")
	local Runway = harness.load("src/shared/Runway")
	local EggSpec = harness.load("src/shared/EggSpec")
	local Settings = harness.load("src/shared/Config/Settings")
	local Shop = harness.load("src/shared/Config/Shop")
	local PetWorth = harness.load("src/shared/PetWorth")
	local Plots = harness.load("src/shared/Plots")
	local Tuning = harness.load("src/shared/Config/Tuning")

	describe("Rarities", function()
		it("has info for every rarity, in order", function()
			expect.equal(#Rarities.Order, 9)
			expect.equal(Rarities.Order[9], "Divine", "Divine, the rarest (decided 29 Nov 2026)")
			for index, rarity in Rarities.Order do
				local info = Rarities.Info[rarity]
				expect.truthy(info, rarity)
				expect.equal(info.order, index, rarity .. " order")
			end
		end)

		it("gets a bit bigger, slower to claim, and faster as rarity rises", function()
			expect.equal(Rarities.Info.Common.size, 1)
			for index = 2, #Rarities.Order do
				local lower = Rarities.Info[Rarities.Order[index - 1]]
				local higher = Rarities.Info[Rarities.Order[index]]
				-- A bit bigger on top of the size an egg's weight gives it (decided 27 Nov 2026).
				expect.truthy(higher.size > lower.size and higher.size <= 1.5, "size")
				expect.truthy(higher.claimTime > lower.claimTime, "claimTime")
				expect.truthy(higher.rollSpeed > lower.rollSpeed, "rollSpeed")
				-- A rarer egg's grow times start where the rarity below's end (decided 4 Dec 2026).
				expect.truthy(higher.hatchTime.from >= lower.hatchTime.to, "hatchTime")
				expect.truthy(higher.hatchTime.to >= higher.hatchTime.from, "hatchTime range")
			end
		end)

		it("rolls eggs by rarity alone, from the Common speed up to twice as fast for the rarest", function()
			local common = Rarities.Info.Common.rollSpeed
			-- 27 studs a second (half as fast again as the first pass), 30% faster, then 25% faster again.
			expect.equal(common, 44, "27 x 1.3 x 1.25")
			local expected = { 44, 50, 56, 63, 69, 75, 81, 88, 94 }
			for index, rarity in Rarities.Order do
				expect.equal(Rarities.Info[rarity].rollSpeed, expected[index], rarity)
			end
			-- The rarest on the runway (Eternal) twice as fast; Divine, which no runway egg has yet, one step more.
			expect.equal(Rarities.Info.Eternal.rollSpeed, common * 2, "the rarest on the runway: twice as fast")
			for _, rarity in Rarities.Order do
				local speed = Rarities.Info[rarity].rollSpeed
				expect.truthy(speed >= common and (speed <= common * 2 or rarity == "Divine"), rarity)
				-- The same in every zone: all Mythic eggs roll at one speed.
				for _, zone in Zones.List do
					local spec = EggSpec.get(zone.id, rarity)
					if spec then
						expect.equal(spec.rollSpeed, speed, `{zone.name} {rarity}`)
					end
				end
			end
		end)

		it("rolls every egg faster than walking, and outrun by a pet of its rarity from any zone", function()
			for _, rarity in Rarities.Order do
				local speed = Rarities.Info[rarity].rollSpeed
				expect.truthy(speed > 16, rarity .. " outpaces a player on foot")
				for zone = 1, #Zones.List do
					local pet = PetWorth.mountSpeed({ zone = zone, rarity = rarity })
					-- At least 10% faster.
					expect.truthy(pet >= math.round(speed * 1.1), `{rarity}, zone {zone}: pet {pet}, egg {speed}`)
				end
			end
		end)

		it("runs every pet 20% faster than an egg of its rarity rolled before the eggs' last speed-up", function()
			local Economy = harness.load("src/shared/Config/Economy")
			expect.equal(Economy.PET_SPEED_OVER_EGG, 1.2)
			expect.equal(Economy.PET_MIN_OVER_EGG, 1.1)
			-- The Common egg speed before the eggs were made 25% faster (24 Nov 2026): 35, up to 70 for an Eternal.
			expect.equal(Rarities.rollSpeedOf(1, Economy.PET_EGG_BASE_SPEED), 35)
			expect.equal(Rarities.rollSpeedOf(Rarities.RUNWAY_TOP_ORDER, Economy.PET_EGG_BASE_SPEED), 70)
			-- On top of that: Mythic pets 50% faster, Secret 75%, Eternal 100%; and always at least 10% faster than an
			-- egg of its rarity rolls now.
			local boost = { Mythic = 1.5, Secret = 1.75, Eternal = 2, Divine = 2.25 }
			for index, rarity in Rarities.Order do
				local egg = Rarities.rollSpeedOf(index, Economy.PET_EGG_BASE_SPEED)
				local floor = math.round(Rarities.Info[rarity].rollSpeed * 1.1)
				local expected = math.max(math.round(egg * 1.2 * (boost[rarity] or 1)), floor)
				expect.equal(Economy.MOUNT_SPEED[rarity], expected, rarity)
				expect.equal(PetWorth.mountSpeed({ zone = 1, rarity = rarity }), Economy.MOUNT_SPEED[rarity], rarity)
			end
			expect.equal(Economy.MOUNT_SPEED.Common, 48, "a Common egg rolls 44, 10% faster")
			expect.equal(Economy.MOUNT_SPEED.Legendary, 76, "a Legendary egg rolls 69, 10% faster")
			expect.equal(Economy.MOUNT_SPEED.Mythic, 108, "72 (a Mythic egg rolled 60), 50% faster")
			expect.equal(Economy.MOUNT_SPEED.Secret, 137, "78, 75% faster")
			expect.equal(Economy.MOUNT_SPEED.Eternal, 168, "84, twice as fast")
			expect.equal(
				PetWorth.mountSpeed({ zone = 1, rarity = "Mythic", variant = "Gold" }),
				108 + 4,
				"plus Gold's bonus"
			)
		end)

		it("runs each zone's pets 10% faster than the zone before's of the same rarity", function()
			local Economy = harness.load("src/shared/Config/Economy")
			expect.equal(Economy.PET_ZONE_SPEEDUP, 1.1)
			for _, rarity in Rarities.Order do
				for zone = 1, #Zones.List do
					for _, variant in { "Normal", "Rainbow" } do
						local pet = { zone = zone, rarity = rarity, variant = variant }
						local forest = PetWorth.mountSpeed({ zone = 1, rarity = rarity, variant = variant })
						expect.equal(PetWorth.mountSpeed(pet), math.round(forest * 1.1 ^ (zone - 1)), `{rarity} {zone}`)
					end
				end
			end
			expect.equal(PetWorth.mountSpeed({ zone = 2, rarity = "Common" }), 53, "48, 10% faster")
			expect.equal(PetWorth.mountSpeed({ zone = 6, rarity = "Eternal" }), 271, "a Volcano Eternal")
			expect.equal(PetWorth.mountSpeed({ zone = 7, rarity = "Eternal" }), 298, "a Prehistoric Eternal")
		end)

		it("costs more stamina to ride a rarer or heavier pet", function()
			local Weights = harness.load("src/shared/Config/Weights")
			local function drain(rarity, kg)
				return PetWorth.rideDrain({ zone = 1, rarity = rarity, kg = kg })
			end
			expect.equal(drain("Common", nil), Tuning.PET_RIDE_DRAIN, "a Common without a weight: the base")
			expect.equal(drain("Common", Weights.TYPICAL_KG), 5, "a typical weight: the base")
			expect.equal(drain("Eternal", nil), 50, "x10 for an Eternal")
			expect.equal(drain("Eternal", Weights.MAX_KG), 250, "and x5 for the heaviest")
			expect.equal(drain("Common", 100), 2.5, "and half for the lightest")
			for index = 2, #Rarities.Order do
				local lower, higher = Rarities.Order[index - 1], Rarities.Order[index]
				expect.truthy(drain(higher, nil) > drain(lower, nil), higher .. " costs more")
			end
			for _, pair in { { 100, 1_000 }, { 10_000, 1_000_000 }, { 1_000_000, 50_000_000 } } do
				expect.truthy(drain("Rare", pair[2]) > drain("Rare", pair[1]), `{pair[2]} kg costs more`)
			end
			-- The mutation changes nothing; the zone neither.
			expect.equal(PetWorth.rideDrain({ zone = 6, rarity = "Rare", variant = "Rainbow" }), drain("Rare", nil))
			-- Too tired to get on with less than two seconds' riding left.
			expect.equal(PetWorth.rideMinStamina({ zone = 1, rarity = "Common" }), 10)
			expect.equal(PetWorth.rideMinStamina({ zone = 1, rarity = "Eternal" }), 100)
		end)
	end)

	describe("Zones", function()
		it("has one zone per runway segment, in order", function()
			expect.equal(#Zones.List, Runway.ZONE_COUNT)
			local names = { "Forest", "Desert", "Snow", "Jungle", "Ocean", "Volcano", "Prehistoric" }
			for index, zone in Zones.List do
				expect.equal(zone.id, index)
				expect.equal(zone.name, names[index])
			end
		end)

		it("gives every zone 8 eggs in the agreed mix of rarities", function()
			local mixes = {
				{ Common = 2, Uncommon = 2, Rare = 1, Epic = 1, Legendary = 1, Mythic = 1 },
				{ Common = 1, Uncommon = 2, Rare = 1, Epic = 1, Legendary = 1, Mythic = 2 },
				{ Uncommon = 2, Rare = 1, Epic = 1, Legendary = 1, Mythic = 2, Secret = 1 },
				{ Uncommon = 1, Rare = 1, Epic = 1, Legendary = 1, Mythic = 1, Secret = 1, Eternal = 2 },
				{ Rare = 2, Epic = 2, Legendary = 1, Mythic = 1, Secret = 2 },
				{ Rare = 1, Epic = 1, Legendary = 2, Mythic = 2, Secret = 1, Eternal = 1 },
				{ Epic = 2, Legendary = 2, Mythic = 1, Secret = 1, Eternal = 2 },
			}
			for index, zone in Zones.List do
				local wanted = 0
				for _, count in mixes[index] do
					wanted += count
				end
				expect.equal(wanted, 8, zone.name .. " mix")
				expect.equal(#zone.eggs, 8, zone.name .. " eggs")
				local counts = {}
				local lastOrder = 0
				for _, entry in zone.eggs do
					counts[entry.rarity] = (counts[entry.rarity] or 0) + 1
					local order = Rarities.Info[entry.rarity].order
					expect.truthy(order >= lastOrder, zone.name .. " lists its eggs from most common to rarest")
					lastOrder = order
				end
				for _, rarity in Rarities.Order do
					expect.equal(counts[rarity] or 0, mixes[index][rarity] or 0, `{zone.name} {rarity} eggs`)
				end
			end
		end)

		it("only drops the rarities a zone has eggs for", function()
			for _, zone in Zones.List do
				for _, rarity in Rarities.Order do
					local hasEgg = false
					for _, entry in zone.eggs do
						hasEgg = hasEgg or entry.rarity == rarity
					end
					expect.equal(zone.stamina[rarity] ~= nil, hasEgg, `{zone.name} {rarity}`)
				end
			end
		end)

		it("never puts the same egg in two places", function()
			local seen = {}
			for _, zone in Zones.List do
				for _, entry in zone.eggs do
					expect.falsy(seen[entry.egg], entry.egg .. " is listed twice")
					seen[entry.egg] = true
				end
			end
		end)

		it("gives every droppable rarity a stamina requirement, and every ordinary one a drop weight", function()
			for _, zone in Zones.List do
				for rarity in zone.stamina do
					expect.truthy(Rarities.Info[rarity], rarity)
					if Tuning.RARE_EGGS[rarity] then
						-- Secret and rarer eggs come from rolls of their own, never the ordinary odds.
						expect.falsy(zone.weights[rarity], zone.name .. " has no ordinary weight for " .. rarity)
					else
						expect.truthy((zone.weights[rarity] or 0) > 0, zone.name .. " weight for " .. rarity)
					end
				end
				for rarity in zone.weights do
					expect.truthy(zone.stamina[rarity], zone.name .. " stamina for " .. rarity)
				end
			end
		end)

		it("needs more stamina for rarer eggs and for deeper zones", function()
			local previousTop = 0
			for _, zone in Zones.List do
				local last = 0
				for _, rarity in Rarities.Order do
					local requirement = zone.stamina[rarity]
					if requirement then
						expect.truthy(requirement > last, zone.name .. " " .. rarity)
						last = requirement
					end
				end
				local lowest = math.huge
				for _, requirement in zone.stamina do
					lowest = math.min(lowest, requirement)
				end
				expect.truthy(lowest > previousTop, zone.name .. " starts above the previous zone")
				previousTop = last
			end
		end)

		it("uses the zone baselines from the request", function()
			expect.equal(Zones.List[1].stamina.Common, 50)
			expect.equal(Zones.List[2].stamina.Common, 500)
			-- Snow starts at Uncommon now; its old Common baseline (2,000) is gone with its Commons.
			expect.equal(Zones.List[3].stamina.Uncommon, 2500)
		end)
	end)

	describe("EggSpec", function()
		it("builds a spec for every egg that can drop", function()
			for _, zone in Zones.List do
				for rarity in zone.stamina do
					local spec = EggSpec.get(zone.id, rarity)
					expect.truthy(spec, zone.name .. " " .. rarity)
					expect.equal(spec.requirement, zone.stamina[rarity])
					-- A full claim drains 80% of the requirement.
					expect.near(spec.drain * spec.claimTime, spec.requirement * 0.8, 1e-6)
				end
			end
		end)

		it("returns nil for an egg that cannot drop in a zone", function()
			expect.falsy(EggSpec.get(1, "Secret"))
			expect.falsy(EggSpec.get(3, "Common"))
			expect.falsy(EggSpec.get(5, "Eternal"))
			expect.truthy(EggSpec.get(4, "Eternal"), "the Jungle has Eternals")
			expect.falsy(EggSpec.get(9, "Common"))
		end)

		it("only rolls rarities the zone allows", function()
			for _, zone in Zones.List do
				if #zone.eggs == 0 then
					-- A zone waiting for its creatures rolls nothing that drops.
					expect.falsy(EggSpec.pickEgg(zone.id, EggSpec.rollRarity(zone.id, 0.5), 0.5), zone.name)
					continue
				end
				for step = 0, 999 do
					local rarity = EggSpec.rollRarity(zone.id, step / 1000)
					expect.truthy(zone.stamina[rarity], zone.name .. " rolled " .. rarity)
					expect.falsy(Tuning.RARE_EGGS[rarity], zone.name .. " rolled a rare " .. rarity)
				end
				expect.equal(EggSpec.rollRarity(zone.id, 0), zone.eggs[1].rarity, zone.name .. " most common")
			end
			expect.equal(EggSpec.rollRarity(1, 0.99999), "Mythic")
			expect.equal(EggSpec.rollRarity(5, 0), "Rare")
			-- The rarest ordinary rarity: Secret and Eternal eggs have rolls of their own.
			expect.equal(EggSpec.rollRarity(6, 0.99999), "Mythic")
			expect.equal(EggSpec.rollRarity(7, 0), "Epic")
			expect.equal(EggSpec.rollRarity(7, 0.99999, 4), "Mythic")
		end)

		it("picks evenly between a zone's eggs of the same rarity", function()
			expect.equal(table.concat(EggSpec.eggsOf(1, "Common"), ","), "Leafy,Cottontail")
			expect.equal(EggSpec.pickEgg(1, "Common", 0), "Leafy")
			expect.equal(EggSpec.pickEgg(1, "Common", 0.49), "Leafy")
			expect.equal(EggSpec.pickEgg(1, "Common", 0.5), "Cottontail")
			expect.equal(EggSpec.pickEgg(1, "Common", 0.9999), "Cottontail")
			expect.equal(EggSpec.pickEgg(5, "Secret", 0.7), "Abyss")
			expect.equal(EggSpec.pickEgg(1, "Epic", 0.9), "Bear")
			expect.equal(EggSpec.pickEgg(7, "Eternal", 0.2), "Mosasaurus")
			expect.equal(EggSpec.pickEgg(7, "Eternal", 0.8), "LunarDragon")
			expect.falsy(EggSpec.pickEgg(3, "Common", 0))
			local zone, rarity = EggSpec.placeOf("Yeti")
			expect.equal(zone, 3)
			expect.equal(rarity, "Secret")
			expect.falsy(EggSpec.placeOf("MagmaDragon"), "shelved")
		end)

		it("fits every egg on the runway with room to steer", function()
			for _, zone in Zones.List do
				for rarity in zone.stamina do
					local spec = EggSpec.get(zone.id, rarity)
					expect.truthy(Runway.maxLateral(spec.halfLength, spec.startZ) > 10, rarity .. " steering room")
				end
			end
		end)

		it("lets every egg be claimed within two and a half zones of riding", function()
			-- The runway has no end (the last zone repeats), so a claim cannot run out of it; but claiming one egg
			-- should not take a tour of the whole runway either. (The rarest eggs roll fastest and take longest to
			-- claim, so they go furthest.)
			for _, zone in Zones.List do
				for rarity in zone.stamina do
					local spec = EggSpec.get(zone.id, rarity)
					local rideDistance = spec.rollSpeed * spec.claimTime
					expect.truthy(rideDistance < Runway.zoneLength(zone.id) * 2.5, zone.name .. " " .. rarity)
				end
			end
		end)
	end)

	describe("AdminTools", function()
		local AdminTools = harness.load("src/shared/Config/AdminTools")

		it("offers its default speeds, and sensible limits", function()
			expect.truthy(table.find(AdminTools.FLY_SPEEDS, AdminTools.DEFAULT_FLY_SPEED), "default fly speed offered")
			expect.truthy(
				table.find(AdminTools.WALK_SPEEDS, AdminTools.DEFAULT_WALK_SPEED),
				"default walk speed offered"
			)
			expect.equal(
				AdminTools.DEFAULT_WALK_SPEED,
				Tuning.WALK_SPEED,
				"everyone's own walk speed (32 since 4 Dec 2026)"
			)
			expect.truthy(AdminTools.MAX_GIVE <= AdminTools.MAX_INVENTORY)
			local hungriest = 0
			for _, zone in Zones.List do
				for _, requirement in zone.stamina do
					hungriest = math.max(hungriest, requirement)
				end
			end
			expect.truthy(AdminTools.MAX_STAMINA >= hungriest, "enough for the hungriest egg")
		end)

		it(
			"offers every mutation but the shelved ones, and only real ones, for the pets it gives and spawns",
			function()
				local PetTraits = harness.load("src/shared/Config/PetTraits")
				local Economy = harness.load("src/shared/Config/Economy")
				expect.equal(AdminTools.MUTATIONS[1], "Normal", "Normal first, the default")
				for _, mutation in AdminTools.MUTATIONS do
					expect.truthy(PetTraits.isVariant(mutation), mutation)
				end
				for _, variant in Economy.VARIANTS do
					if variant.shelved then
						expect.falsy(
							table.find(AdminTools.MUTATIONS, variant.name),
							"leaves out the shelved " .. variant.name
						)
					else
						expect.truthy(table.find(AdminTools.MUTATIONS, variant.name), "offers " .. variant.name)
					end
				end
				expect.truthy(PetTraits.isVariant("Crystal"), "Crystal is shelved, so a pet that has it keeps it")
			end
		)
	end)

	describe("Shop", function()
		it("lists every product once, in a known section, with a price and a reward", function()
			local seen = {}
			local sections = {}
			for _, name in Shop.Sections do
				sections[name] = true
			end
			local kinds = { Dollars = true, MaxStamina = true, Luck = true, Revives = true }
			for _, product in Shop.Products do
				expect.falsy(seen[product.id], "duplicate id " .. product.id)
				seen[product.id] = true
				expect.truthy(sections[product.section], product.id .. " section")
				expect.truthy(product.robux > 0, product.id .. " price")
				expect.equal(product.productId, math.floor(product.productId), product.id .. " product ID")
				expect.truthy(kinds[product.grant.kind], product.id .. " grant")
				expect.truthy(Shop.ProductsById[product.id] == product, product.id .. " lookup")
			end
			for _, pass in Shop.Passes do
				expect.falsy(seen[pass.id], "duplicate id " .. pass.id)
				seen[pass.id] = true
				expect.truthy(pass.robux > 0, pass.id .. " price")
			end
			for _, pack in Shop.Packs do
				expect.falsy(seen[pack.id], "duplicate id " .. pack.id)
				seen[pack.id] = true
				expect.truthy(pack.robux > 0, pack.id .. " price")
				expect.truthy(Shop.PacksById[pack.id] == pack, pack.id .. " lookup")
			end
			expect.falsy(seen[Shop.PEN_UPGRADE_ID], "the pen upgrade id is not used by anything else")
			expect.falsy(seen[Shop.STAMINA_DOUBLING_ID], "the stamina doubling id is not used by anything else")
		end)

		it("lists each section's products in order, bigger packs costing more", function()
			for _, section in { "Luck", "Stamina", "Revives", "Dollars" } do
				local products = Shop.productsIn(section)
				expect.truthy(#products >= 2, section)
				for index = 2, #products do
					expect.truthy(products[index].order > products[index - 1].order, section .. " order")
					expect.truthy(products[index].robux > products[index - 1].robux, section .. " price")
				end
			end
		end)

		it(
			"sells pen levels 2 to 9 at the green button's prices, holding 10 pets at level 1 and 18 at the top",
			function()
				expect.equal(Shop.penCapacity(1), 10)
				expect.equal(Shop.penCapacity(Shop.MAX_PEN_LEVEL), 18)
				expect.equal(Shop.PenLevels[1], nil)
				for level = 2, Shop.MAX_PEN_LEVEL do
					local penLevel = Shop.PenLevels[level]
					expect.truthy(penLevel, "level " .. level)
					expect.equal(penLevel.level, level)
					expect.equal(penLevel.dollars, PetWorth.penUpgradeCost(level - 1))
					expect.equal(Shop.penCapacity(level), Plots.petCapacity(level))
					if level > 2 then
						expect.truthy(penLevel.dollars > Shop.PenLevels[level - 1].dollars, "dollars rise")
						expect.truthy(penLevel.robux > Shop.PenLevels[level - 1].robux, "Robux rise")
					end
				end
				expect.equal(Shop.PenLevels[Shop.MAX_PEN_LEVEL + 1], nil)
			end
		)

		it("doubles Max Stamina one step at a time, from x2 up to x1024", function()
			expect.equal(Shop.MAX_STAMINA_MULTIPLIER, 1024)
			local steps = 0
			local to = 2
			while to <= Shop.MAX_STAMINA_MULTIPLIER do
				local doubling = Shop.StaminaDoublings[to]
				expect.truthy(doubling, "step to x" .. to)
				expect.equal(doubling.from, to / 2)
				expect.equal(doubling.to, to)
				if to > 2 then
					expect.truthy(doubling.robux > Shop.StaminaDoublings[to / 2].robux, "price rises at x" .. to)
				end
				steps += 1
				to *= 2
			end
			expect.equal(steps, 10)
			expect.equal(Shop.StaminaDoublings[1], nil)
			expect.equal(Shop.StaminaDoublings[2048], nil)
		end)

		it("prices the doublings as agreed: 3, 9, 27, then the owner's prices, a few hundred at most", function()
			local expected = { 3, 9, 27, 54, 99, 139, 199, 279, 329, 499 }
			expect.equal(#Shop.DOUBLING_ROBUX, 10, "one price per step")
			local to = 2
			for _, robux in expected do
				expect.equal(Shop.StaminaDoublings[to].robux, robux, "x" .. to)
				to *= 2
			end
		end)

		it("knows what each developer product ID pays for, and never matches the unset ID 0", function()
			expect.equal(Shop.rewardForProductId(0), nil)
			Shop.StaminaDoublings[8].productId = 555
			Shop.PenLevels[3].productId = 556
			Shop.ProductsById.Dollars2.productId = 557
			local reward, itemId = Shop.rewardForProductId(555)
			expect.equal(reward.kind, "StaminaDoubling")
			expect.equal(itemId, Shop.STAMINA_DOUBLING_ID)
			reward, itemId = Shop.rewardForProductId(556)
			expect.equal(reward.kind, "PenLevel")
			expect.equal(itemId, Shop.PEN_UPGRADE_ID)
			reward, itemId = Shop.rewardForProductId(557)
			expect.equal(reward.amount, 50000)
			expect.equal(itemId, "Dollars2")
			expect.equal(Shop.rewardForProductId(999), nil)
			Shop.StaminaDoublings[8].productId = 0
			Shop.PenLevels[3].productId = 0
			Shop.ProductsById.Dollars2.productId = 0
		end)

		it("prices Skip Growth by the time left, in the owner's steps", function()
			-- The owner's examples and the table in docs/REQUEST.md.
			local hour = 3600
			local cases = {
				{ 0.25, 9 },
				{ 0.5, 19 },
				{ 1, 29 },
				{ 2, 49 },
				{ 3, 69 },
				{ 3.5, 79 },
				{ 6, 119 },
				{ 12, 189 },
				{ 24, 349 },
				{ 48, 549 },
				{ 72, 749 },
			}
			for _, case in cases do
				expect.equal(Shop.skipGrowthPrice(case[1] * hour), case[2], `{case[1]} hours`)
			end
			expect.equal(Shop.skipGrowthPrice(1), 9, "never less than the first step")
			expect.equal(Shop.skipGrowthPrice(1000 * hour), 999, "999 at the top")
			expect.equal(Shop.skipGrowthPrice(0), 0, "nothing to skip")
			-- Every 10 up to 299, then every 50 up to 999.
			expect.equal(#Shop.SkipGrowthSteps, 30 + 14)
			for _, step in Shop.SkipGrowthSteps do
				expect.equal(step.robux % 10, 9)
				expect.truthy(step.robux <= 299 or (step.robux - 299) % 50 == 0, step.robux)
			end

			-- Every step is a developer product of its own, all paying for Skip Growth.
			Shop.SkipGrowthSteps[4].productId = 558
			local reward, itemId = Shop.rewardForProductId(558)
			expect.equal(reward.kind, "SkipGrowth")
			expect.equal(itemId, Shop.GROW_ALL_ID)
			Shop.SkipGrowthSteps[4].productId = 0
		end)

		it("works out Max Stamina from the base, the bonus bought, and the doublings", function()
			expect.equal(Shop.maxStamina(100, 0, 1), 100)
			expect.equal(Shop.maxStamina(100, 500, 1), 600)
			expect.equal(Shop.maxStamina(100, 500, 32), 19200)
		end)
	end)

	describe("Settings", function()
		it("lists every setting once, under a known section, with a default of the right type", function()
			local seen = {}
			local sections = {}
			for _, name in Settings.Sections do
				sections[name] = 0
			end
			for _, setting in Settings.List do
				expect.falsy(seen[setting.key], "duplicate " .. setting.key)
				seen[setting.key] = true
				expect.truthy(sections[setting.section], setting.key .. " section")
				sections[setting.section] += 1
				if setting.kind == "Slider" then
					expect.equal(type(setting.default), "number", setting.key)
					expect.truthy(setting.default >= 0 and setting.default <= 1, setting.key .. " range")
				else
					expect.equal(type(setting.default), "boolean", setting.key)
				end
			end
			for name, count in sections do
				expect.truthy(count > 0, name .. " has settings")
			end
		end)

		it("only lets valid values be saved", function()
			expect.equal(Settings.sanitize("MusicVolume", 0.456), 0.46)
			expect.equal(Settings.sanitize("MusicVolume", 7), 1)
			expect.equal(Settings.sanitize("MusicVolume", -2), 0)
			expect.equal(Settings.sanitize("MusicVolume", 0 / 0), nil)
			expect.equal(Settings.sanitize("MusicVolume", true), nil)
			expect.equal(Settings.sanitize("ShowMyPets", false), false)
			expect.equal(Settings.sanitize("ShowMyPets", 1), nil)
			expect.equal(Settings.sanitize("NotASetting", 1), nil)
			expect.equal(Settings.sanitize(5, 1), nil)
		end)

		it("fills in defaults around valid saved values", function()
			local values = Settings.withDefaults({ MusicVolume = 0.3, ShowMyPets = "no", Junk = 1 })
			expect.equal(values.MusicVolume, 0.3)
			expect.equal(values.ShowMyPets, true)
			expect.equal(values.Junk, nil)
			expect.equal(Settings.withDefaults(nil).Vibration, true)
		end)

		it("keeps Performance Mode apart for phones and tablets (on at first) and computers (off at first)", function()
			-- Decided 30 Nov 2026.
			local touchKey, computerKey = Settings.performanceKey("Touch"), Settings.performanceKey("Computer")
			expect.truthy(touchKey ~= computerKey, "one setting for each kind of device")
			expect.equal(Settings.ByKey[touchKey].device, "Touch")
			expect.equal(Settings.ByKey[touchKey].default, true)
			expect.equal(Settings.ByKey[computerKey].device, "Computer")
			expect.equal(Settings.ByKey[computerKey].default, false)
			expect.equal(
				Settings.ByKey[touchKey].label,
				Settings.ByKey[computerKey].label,
				"the same switch to the player"
			)
			-- Each device shows only its own.
			local function keys(device)
				local found = {}
				for _, setting in Settings.inSection("Graphics", device) do
					table.insert(found, setting.key)
				end
				return found
			end
			expect.equal(#keys("Touch"), 1)
			expect.equal(keys("Touch")[1], touchKey)
			expect.equal(#keys("Computer"), 1)
			expect.equal(keys("Computer")[1], computerKey)
			-- Settings for every device show on both.
			expect.equal(#Settings.inSection("Audio", "Touch"), #Settings.inSection("Audio"))
			expect.equal(Settings.sanitize(touchKey, false), false)
		end)
	end)

	describe("Performance", function()
		local Performance = harness.load("src/shared/Config/Performance")

		it("draws eggs out to just past the fog, and puts them away a little further out", function()
			expect.equal(Performance.eggDrawDistance(650), 650 + Performance.EGG_DRAW_MARGIN)
			expect.equal(Performance.eggHideDistance(650), 650 + Performance.EGG_HIDE_MARGIN)
			expect.truthy(Performance.EGG_HIDE_MARGIN > Performance.EGG_DRAW_MARGIN, "put away further out")
			-- Never further than about what a device loads of the map, never nearer than EGG_DRAW_MIN.
			expect.equal(Performance.eggDrawDistance(100000), Performance.EGG_DRAW_MAX)
			expect.equal(Performance.eggDrawDistance(10), Performance.EGG_DRAW_MIN)
			expect.truthy(Performance.eggHideDistance(100000) > Performance.EGG_DRAW_MAX)
			expect.truthy(Performance.EGG_DRAW_MAX <= 1024 + 100, "about the 1024-stud streaming radius")
		end)

		it("lets only parts big enough to notice cast shadows", function()
			-- Studs, trims, floor tiles, pebbles: none.
			expect.falsy(Performance.castsShadow(1, 0.4, 1), "a stud")
			expect.falsy(Performance.castsShadow(8, 0.4, 8), "a floor tile")
			expect.falsy(Performance.castsShadow(3, 3, 3), "a pebble")
			expect.falsy(Performance.castsShadow(0.6, 30, 0.6), "a thin pole")
			-- Big blocks, roofs and wide slabs: yes.
			expect.truthy(Performance.castsShadow(4, 4, 4), "a block")
			expect.truthy(Performance.castsShadow(20, 60, 12), "a wall")
			expect.truthy(Performance.castsShadow(14, 0.5, 14), "a roof")
			expect.truthy(Performance.castsShadow(2, 40, 2), "a tree trunk")
		end)

		it("thins what Performance Mode draws without turning anything off entirely", function()
			for name, value in Performance.MODE do
				expect.truthy(value > 0 and value < 1, name)
			end
			expect.equal(Performance.SUN_STEP > 0 and Performance.SUN_STEP <= 0.1, true, "small sun steps")
		end)
	end)
end
