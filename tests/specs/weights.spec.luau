--!nocheck
-- Checks eggs' and pets' weights (decided 26 Nov 2026; Config/Weights, Shared/Weight): how they are rolled, what size
-- they make an egg and a pet, how they scale an egg's stamina (within its zone's range) and a pet's income and riding
-- cost, which ones trample obstacles, and that they are kept from the runway to the pet.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggSpec = harness.load("src/shared/EggSpec")
	local Hatchery = harness.load("src/server/Logic/Hatchery")
	local Obstacles = harness.load("src/shared/Obstacles")
	local PetModels = harness.load("src/shared/PetModels")
	local PetWorth = harness.load("src/shared/PetWorth")
	local Plots = harness.load("src/shared/Plots")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Stalls = harness.load("src/server/Logic/Stalls")
	local Weight = harness.load("src/shared/Weight")
	local Weights = harness.load("src/shared/Config/Weights")
	local Zones = harness.load("src/shared/Config/Zones")

	-- A player is about 5 studs tall.
	local PLAYER_HEIGHT = 5

	-- The share of `rolls` evenly spread rolls (0 to 1) whose weight passes `test`.
	local function shareOf(roll, test, rolls)
		local count = 0
		for step = 0, rolls - 1 do
			if test(roll((step + 0.5) / rolls)) then
				count += 1
			end
		end
		return count / rolls
	end

	describe("Weights: rolling", function()
		it("weighs runway eggs from 100 kg to 49,999,999 kg, never Titanic", function()
			expect.equal(Weight.rollEgg(0), 100)
			expect.truthy(Weight.rollEgg(0.9999999) <= 49_999_999)
			local lightest, heaviest = math.huge, 0
			for step = 0, 19999 do
				local kg = Weight.rollEgg(step / 20000)
				lightest, heaviest = math.min(lightest, kg), math.max(heaviest, kg)
				expect.truthy(kg == math.floor(kg), "whole kg")
				expect.truthy(Weight.sizeOf(kg) ~= "Titanic", "not Titanic")
			end
			expect.truthy(lightest < 110 and heaviest > 40_000_000, "the whole range turns up")
		end)

		it("rolls most eggs between 10,000 kg and 1 million kg, and very small and very large ones rarely", function()
			local rolls = 100000
			local average = shareOf(Weight.rollEgg, function(kg)
				return kg >= 10_000 and kg <= 1_000_000
			end, rolls)
			expect.truthy(average > 0.65, `most are average ({average})`)
			local tiny = shareOf(Weight.rollEgg, function(kg)
				return kg < 1_000
			end, rolls)
			local huge = shareOf(Weight.rollEgg, function(kg)
				return kg >= 5_000_000
			end, rolls)
			expect.truthy(tiny < 0.05 and huge < 0.05, "very small and very large are rare")
			-- 1 million kg is rarer than 10,000 kg: fewer eggs near it.
			local near10k = shareOf(Weight.rollEgg, function(kg)
				return kg >= 7_000 and kg < 14_000
			end, rolls)
			local near1m = shareOf(Weight.rollEgg, function(kg)
				return kg >= 700_000 and kg < 1_400_000
			end, rolls)
			expect.truthy(near1m < near10k, "1 million kg is rarer than 10,000 kg")
			-- A typical weight is the middle one.
			local lighter = shareOf(Weight.rollEgg, function(kg)
				return kg < Weights.TYPICAL_KG
			end, rolls)
			expect.near(lighter, 0.5, 0.05, "half are lighter than a typical egg")
		end)

		it("makes each size rarer the further it is from the middle", function()
			local odds = Weight.sizeOdds(Weights.RUNWAY_ROLL)
			local total = 0
			for _, chance in odds do
				total += chance
			end
			expect.near(total, 1, 1e-9)
			expect.equal(odds.Titanic, nil, "no Titanic runway eggs")
			expect.truthy(odds.Normal > odds.Big and odds.Big > odds.Huge and odds.Huge > odds.Giant)
			expect.truthy(odds.Giant > odds.Colossal)
			expect.truthy(odds.Normal > odds.Small and odds.Small > odds.Tiny)
		end)

		it("weighs the Titanic event's eggs from 50 million kg to 99 million kg, the heaviest the rarest", function()
			expect.equal(Weight.rollTitanic(0), 50_000_000)
			for step = 0, 999 do
				local kg = Weight.rollTitanic(step / 1000)
				expect.truthy(kg >= 50_000_000 and kg <= 99_000_000)
				expect.equal(Weight.sizeOf(kg), "Titanic")
			end
			local heavy = shareOf(Weight.rollTitanic, function(kg)
				return kg >= 90_000_000
			end, 10000)
			expect.truthy(heavy < 0.1, "the heaviest are rare")
			expect.equal(Weights.MAX_KG, 99_000_000)
		end)

		it("works the same weight out of the same id every time, for saves from before weights", function()
			expect.equal(Weight.fromSeed("pet-1"), Weight.fromSeed("pet-1"))
			local different = false
			for index = 1, 20 do
				local kg = Weight.fromSeed("pet-" .. index)
				expect.truthy(kg >= 100 and kg < 50_000_000)
				different = different or kg ~= Weight.fromSeed("pet-1")
			end
			expect.truthy(different, "different ids, different weights")
		end)

		it("names, writes and cleans weights", function()
			expect.equal(Weight.sizeOf(100), "Tiny")
			expect.equal(Weight.sizeOf(999), "Tiny")
			expect.equal(Weight.sizeOf(1_000), "Small")
			expect.equal(Weight.sizeOf(Weights.TYPICAL_KG), "Normal")
			expect.equal(Weight.sizeOf(49_999_999), "Colossal")
			expect.equal(Weight.sizeOf(50_000_000), "Titanic")
			expect.equal(Weight.format(850), "850 kg")
			expect.equal(Weight.format(12_400), "12.4K kg")
			expect.equal(Weight.format(2_450_000), "2.45M kg")
			expect.equal(Weight.clean(nil), Weights.TYPICAL_KG)
			expect.equal(Weight.clean(0 / 0), Weights.TYPICAL_KG)
			expect.equal(Weight.clean("heavy"), Weights.TYPICAL_KG)
			expect.equal(Weight.clean(-5), 100)
			expect.equal(Weight.clean(1e12), 99_000_000)
			expect.equal(Weight.clean(1234.7), 1234)
		end)

		it("keeps every slide at 1 for a typical weight, and never lower for a heavier one", function()
			for name, points in
				{
					EGG_STAMINA = Weights.EGG_STAMINA,
					PET_INCOME = Weights.PET_INCOME,
					PET_RIDE_COST = Weights.PET_RIDE_COST,
					HATCH_TIME = Weights.HATCH_TIME,
				}
			do
				expect.near(Weight.slide(points, Weights.TYPICAL_KG), 1, 1e-9, name)
			end
			for _, points in
				{
					Weights.EGG_RADIUS,
					Weights.EGG_STAMINA,
					Weights.PET_INCOME,
					Weights.PET_RIDE_COST,
					Weights.PET_BULK,
					Weights.HATCH_TIME,
				}
			do
				local last = -math.huge
				for step = 0, 200 do
					local kg = 100 * (99_000_000 / 100) ^ (step / 200)
					local value = Weight.slide(points, kg)
					expect.truthy(value >= last - 1e-9)
					last = value
				end
			end
			-- Between two points it moves evenly along the scale of powers of ten.
			local middle = math.sqrt(1_000_000 * 10_000_000)
			expect.near(Weight.slide(Weights.EGG_RADIUS, middle), (5.5 + 10) / 2, 1e-6)
		end)
	end)

	describe("Weights: eggs", function()
		it("draws the smallest eggs half the size of a player, and the biggest many times bigger", function()
			expect.near(Weight.eggRadius(100) * 2, PLAYER_HEIGHT / 2, 0.5, "100 kg: half a player")
			expect.truthy(Weight.eggRadius(49_999_999) * 2 > PLAYER_HEIGHT * 6, "50 million kg: over 6 players")
			expect.truthy(Weight.eggRadius(99_000_000) * 2 > PLAYER_HEIGHT * 9, "a Titanic egg: over 9 players")
			local spec = EggSpec.get(1, "Common", 10_000_000)
			expect.equal(spec.kg, 10_000_000)
			expect.near(spec.radius, Weight.eggRadius(10_000_000))
			expect.near(spec.halfLength, spec.radius * 1.3)
		end)

		it("draws a rarer egg a bit bigger than a commoner one of the same weight", function()
			-- Decided 27 Nov 2026: "rarer eggs should be a bit bigger on top of weight".
			for _, kg in { 100, Weights.TYPICAL_KG, 49_999_999 } do
				local last = 0
				for _, rarity in Rarities.Order do
					local spec = EggSpec.get(7, rarity, kg) or EggSpec.get(3, rarity, kg) or EggSpec.get(1, rarity, kg)
					if spec == nil and rarity == "Divine" then
						-- No zone drops a Divine egg yet (only the Golem Egg's Fortress Golem is Divine).
						continue
					end
					expect.truthy(spec, rarity)
					expect.near(spec.radius, Weight.eggRadius(kg) * Rarities.Info[rarity].size, 1e-9)
					expect.truthy(spec.radius > last, `{rarity} at {kg} kg is bigger`)
					last = spec.radius
				end
				expect.truthy(last <= Weight.eggRadius(kg) * 1.5, "but only a bit")
			end
			-- Still, a heavy Common egg is far bigger than a light Eternal one.
			expect.truthy(EggSpec.get(1, "Common", 10_000_000).radius > EggSpec.get(7, "Eternal", 100).radius * 3)
		end)

		it("makes heavier eggs need more stamina, always within their zone's range", function()
			for zoneId, zone in Zones.List do
				local lowest, highest = EggSpec.staminaRange(zoneId)
				for rarity, base in zone.stamina do
					expect.equal(EggSpec.get(zoneId, rarity).requirement, base, "a typical egg needs what it did")
					local last = 0
					for _, kg in { 100, 1_000, 10_000, Weights.TYPICAL_KG, 1_000_000, 10_000_000, 49_999_999 } do
						local spec = EggSpec.get(zoneId, rarity, kg)
						expect.truthy(spec.requirement >= last, `{zone.name} {rarity} at {kg} kg needs no less`)
						expect.truthy(spec.requirement >= lowest and spec.requirement <= highest, "within range")
						-- Riding it to a claim still drains 80% of what it needs.
						expect.near(spec.drain * spec.claimTime, spec.requirement * 0.8, 1e-6)
						last = spec.requirement
					end
				end
			end
			-- In the Forest, the heaviest egg never needs more than a Desert Common; the lightest never less than a
			-- Forest Common.
			expect.truthy(EggSpec.get(1, "Mythic", 49_999_999).requirement <= Zones.List[2].stamina.Common)
			expect.equal(EggSpec.get(1, "Common", 100).requirement, Zones.List[1].stamina.Common)
			expect.truthy(EggSpec.get(1, "Rare", 49_999_999).requirement > Zones.List[1].stamina.Rare)
			expect.truthy(EggSpec.get(1, "Rare", 100).requirement < Zones.List[1].stamina.Rare)
		end)

		it("sells a heavier egg for more", function()
			local light = EggSpec.sellValue(1, "Rare", 100)
			local typical = EggSpec.sellValue(1, "Rare")
			local heavy = EggSpec.sellValue(1, "Rare", 49_999_999)
			expect.truthy(light < typical and typical < heavy)
			expect.equal(typical, Zones.List[1].stamina.Rare / 2)
			expect.equal(Stalls.eggValue({ zone = 1, rarity = "Rare", kg = 49_999_999 }), heavy)
		end)

		it("sells the lightest egg of a kind first", function()
			local data = {
				Dollars = 0,
				Eggs = {
					{ uid = "heavy", zone = 1, rarity = "Rare", kind = "Toadstool", kg = 40_000_000, claimedAt = 0 },
					{ uid = "light", zone = 1, rarity = "Rare", kind = "Toadstool", kg = 200, claimedAt = 0 },
					{ uid = "mid", zone = 1, rarity = "Rare", kind = "Toadstool", kg = 60_000, claimedAt = 0 },
				},
				Stats = { EggsSold = 0 },
			}
			local sold, dollars = Stalls.sellEggs(data, "Toadstool", 2)
			expect.equal(sold, 2)
			expect.equal(dollars, EggSpec.sellValue(1, "Rare", 200) + EggSpec.sellValue(1, "Rare", 60_000))
			expect.equal(#data.Eggs, 1)
			expect.equal(data.Eggs[1].uid, "heavy")
		end)

		it("tramples obstacles from Giant eggs up, rolling straight through them", function()
			expect.falsy(Weight.tramples(4_999_999))
			expect.truthy(Weight.tramples(5_000_000))
			expect.falsy(EggSpec.get(1, "Common", 1_000_000).tramples)
			expect.truthy(EggSpec.get(1, "Common", 20_000_000).tramples)
			-- Under the rule from before 2 Dec 2026 (eggs without a rider steer round obstacles: now they roll straight
			-- through, Config/Obstacles.RIDERLESS_PASS_THROUGH), where an ordinary egg swerves round a row of obstacles,
			-- a trampling one carries straight on.
			Obstacles.Config.RIDERLESS_PASS_THROUGH = false
			local swerved = false
			local ok, problem = pcall(function()
				for _, obstacle in Obstacles.all() do
					if obstacle.zone == 1 and obstacle.timing == nil then
						local from = obstacle.z - 80
						local ordinary = Obstacles.planPath(obstacle.x, from, obstacle.z + 40, 4.5, 3.5)
						local trampling = Obstacles.planPath(obstacle.x, from, obstacle.z + 40, 22, 17, true)
						expect.equal(#trampling.moves, 0)
						swerved = swerved or #ordinary.moves > 0
					end
				end
			end)
			Obstacles.Config.RIDERLESS_PASS_THROUGH = true
			if not ok then
				error(problem, 0)
			end
			expect.truthy(swerved, "an ordinary egg swerves")
		end)
	end)

	describe("Weights: pets", function()
		-- A pet's size in studs (x, y, z) drawn at a weight.
		local function petSize(kind, kg)
			local design = PetModels.get(kind)
			local build = (design.size[1] * design.size[2] * design.size[3]) ^ (1 / 3) * design.scale
			local scale = design.scale * Weight.petScale(build, kg)
			return design.size[1] * scale, design.size[2] * scale, design.size[3] * scale
		end

		it(
			"draws the Lunar Dragon about the size of a player at 100 kg, and bigger than a full pen at the top",
			function()
				local _, height, length = petSize("LunarDragon", 100)
				expect.truthy(height > PLAYER_HEIGHT * 0.7 and height < PLAYER_HEIGHT * 1.5, `{height} studs tall`)
				expect.truthy(length < 20, `{length} studs long`)
				local width, _, longest = petSize("LunarDragon", Weights.MAX_KG)
				local penLong = Plots.penWidth(Plots.MAX_LEVEL)
				expect.truthy(longest >= penLong * 1.5, `{longest} studs long, a full pen {penLong}`)
				-- The owner, 27 Nov 2026: at least 50% larger at the top than first built (144 studs long).
				expect.truthy(longest >= 144 * 1.5, `{longest} studs long`)
				expect.truthy(width < Plots.DEPTH, "but not wider than one")
			end
		)

		it("draws every pet bigger the heavier it is, and keeps some of each pet's own build", function()
			for _, kind in { "Bunny", "Bear", "TRex", "LunarDragon" } do
				local last = 0
				for _, kg in { 100, 10_000, Weights.TYPICAL_KG, 1_000_000, 50_000_000, 99_000_000 } do
					local x, y, z = petSize(kind, kg)
					local bulk = (x * y * z) ^ (1 / 3)
					expect.truthy(bulk > last, `{kind} at {kg} kg`)
					last = bulk
				end
			end
			-- At the same weight, a Lunar Dragon is bulkier than a Bunny, but not by as much as their models are.
			local bx, by, bz = petSize("Bunny", Weights.TYPICAL_KG)
			local dx, dy, dz = petSize("LunarDragon", Weights.TYPICAL_KG)
			local ratio = (dx * dy * dz) ^ (1 / 3) / (bx * by * bz) ^ (1 / 3)
			expect.truthy(ratio > 1.2 and ratio < 4, `{ratio}`)
		end)

		it("grows pets evenly along the scale, from the lightest up to the heaviest", function()
			-- Decided 28 Nov 2026: the sizes below the top were "too small now, scale them up to match the size
			-- progression up to their max sizes". Each tenfold weight makes a pet the same share bigger.
			local even = (Weight.slide(Weights.PET_BULK, 99_000_000) / Weight.slide(Weights.PET_BULK, 100))
				^ (1 / math.log10(99_000_000 / 100))
			for _, kg in { 100, 1_000, 10_000, 100_000, 1_000_000, 9_900_000 } do
				local step = Weight.slide(Weights.PET_BULK, kg * 10) / Weight.slide(Weights.PET_BULK, kg)
				expect.near(step, even, 0.05, `{kg} kg to ten times that`)
			end
			-- The ends stay where they were: about a player at 100 kg, half a fully upgraded pen longer at the top.
			expect.equal(Weight.slide(Weights.PET_BULK, 100), 4.2)
			expect.equal(Weight.slide(Weights.PET_BULK, 99_000_000), 66)
		end)

		it("pays more for heavier pets and charges more to ride them", function()
			local function pet(kg)
				return { zone = 3, rarity = "Epic", variant = "Gold", kg = kg }
			end
			expect.equal(
				PetWorth.income(pet(Weights.TYPICAL_KG)),
				PetWorth.income({ zone = 3, rarity = "Epic", variant = "Gold" })
			)
			expect.truthy(PetWorth.income(pet(100)) < PetWorth.income(pet(Weights.TYPICAL_KG)))
			expect.truthy(PetWorth.income(pet(1_000_000)) > PetWorth.income(pet(Weights.TYPICAL_KG)))
			expect.near(PetWorth.income(pet(99_000_000)), PetWorth.income(pet(Weights.TYPICAL_KG)) * 10, 1e-6)
			expect.truthy(PetWorth.rideDrain(pet(100)) < PetWorth.rideDrain(pet(Weights.TYPICAL_KG)))
			expect.truthy(PetWorth.rideDrain(pet(10_000_000)) > PetWorth.rideDrain(pet(Weights.TYPICAL_KG)))
			expect.truthy(PetWorth.sellPrice(pet(10_000_000)) > PetWorth.sellPrice(pet(Weights.TYPICAL_KG)))
			-- (Whether a pet tramples an obstacle is by its size, not a weight: Shared/Obstacles.petTramples.)
		end)

		it("hatches a pet weighing what its egg did", function()
			local data = { Eggs = {}, Hatching = {}, Pets = {}, PenLevel = 1, Dollars = 0, Mount = "" }
			table.insert(
				data.Eggs,
				{ uid = "e", zone = 1, rarity = "Common", kind = "Leafy", kg = 3_456_789, claimedAt = 0 }
			)
			local entry = Hatchery.place(data, "e", 20, 0, 0)
			expect.equal(entry.kg, 3_456_789)
			local pet = Hatchery.hatch(data, entry, 1e6, "p", 0.5)
			expect.equal(pet.kg, 3_456_789)
			expect.equal(Hatchery.state(data).pets[1].kg, 3_456_789)
		end)

		it("gives eggs and pets saved before weights a weight of their own, the same on every load", function()
			local data = {
				Eggs = { { uid = "egg-a", zone = 1, rarity = "Common", kind = "Leafy", claimedAt = 0 } },
				Hatching = {},
				Pets = {
					{
						uid = "pet-a",
						kind = "Bear",
						egg = "Bear",
						zone = 1,
						rarity = "Epic",
						hatchedAt = 1,
						inPen = true,
					},
					{
						uid = "pet-b",
						kind = "Bear",
						egg = "Bear",
						zone = 1,
						rarity = "Epic",
						hatchedAt = 1,
						inPen = true,
					},
					{
						uid = "pet-c",
						kind = "Bear",
						egg = "Bear",
						zone = 1,
						rarity = "Epic",
						hatchedAt = 1,
						inPen = true,
						kg = 1e12,
					},
				},
			}
			Hatchery.migrate(data)
			expect.equal(data.Eggs[1].kg, Weight.fromSeed("egg-a"))
			expect.equal(data.Pets[1].kg, Weight.fromSeed("pet-a"))
			expect.equal(data.Pets[2].kg, Weight.fromSeed("pet-b"))
			expect.equal(data.Pets[3].kg, Weights.MAX_KG, "an impossible weight is put back in range")
			Hatchery.migrate(data)
			expect.equal(data.Pets[1].kg, Weight.fromSeed("pet-a"), "the same again")
		end)

		it("names the same sizes as the pets' size ladder, smallest first", function()
			local last = 0
			for _, size in Weights.SIZES do
				expect.truthy(size.from > last)
				last = size.from
			end
			expect.equal(Weights.SIZES[1].from, Weights.MIN_KG)
			expect.equal(Weights.SIZES[#Weights.SIZES].name, "Titanic")
			expect.equal(Weights.SIZES[#Weights.SIZES].from, 50_000_000)
			expect.truthy(#Rarities.Order > 0)
		end)
	end)
end
