--!nocheck
-- Tests for eggs, pens, pets and money: the plot layout, hatch timing (with the closure boost), what pets are worth,
-- and the hatchery rules.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local CycleClock = harness.load("src/shared/CycleClock")
	local HatchMath = harness.load("src/shared/HatchMath")
	local Hatchery = harness.load("src/server/Logic/Hatchery")
	local NumberFormat = harness.load("src/shared/NumberFormat")
	local Plots = harness.load("src/shared/Plots")
	local Runway = harness.load("src/shared/Runway")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Tuning = harness.load("src/shared/Config/Tuning")
	local Zones = harness.load("src/shared/Config/Zones")

	local function newData()
		return { Eggs = {}, Hatching = {}, Pets = {}, PenLevel = 1, Dollars = 0, Mount = "" }
	end

	local function addEgg(data, uid, zone, rarity, kind)
		table.insert(data.Eggs, { uid = uid, zone = zone, rarity = rarity, kind = kind, claimedAt = 0 })
	end

	-- A moment well inside the open part of a cycle.
	local OPEN = 180 * 500 + 30

	describe("Plots", function()
		it("fits eight plots in the hub, four across the back and two down each side, clear of each other", function()
			local boxes = {}
			local rows = { Back = 0, Left = 0, Right = 0 }
			for index = 1, Plots.COUNT do
				local x, z, sizeX, sizeZ = Plots.rect(index)
				local box = { x - sizeX / 2, x + sizeX / 2, z - sizeZ / 2, z + sizeZ / 2 }
				local row = Plots.rowOf(index)
				rows[row] += 1
				if row == "Back" then
					-- Gates facing the runway, across the back of the hub.
					expect.near(box[4], Plots.BACK_GATE_Z, 1e-6, "gate side faces the plaza")
					expect.near(sizeX, Plots.DEPTH)
					expect.near(sizeZ, Plots.WIDTH)
				else
					-- Gates facing across the plaza, in front of the back row's gates.
					expect.truthy(math.abs(x) - sizeX / 2 >= Plots.PLAZA_HALF_WIDTH - 1e-6, "beside the plaza")
					expect.truthy(box[3] >= Plots.BACK_GATE_Z + 40, "clear of the back row's gates")
					expect.equal(row, if x < 0 then "Left" else "Right")
				end
				expect.truthy(box[1] >= -Runway.HUB_WIDTH / 2 and box[2] <= Runway.HUB_WIDTH / 2, "in the hub")
				expect.truthy(box[3] >= -Runway.HUB_LENGTH and box[4] <= 0, "behind the runway")
				for _, other in boxes do
					local apart = box[2] <= other[1] or other[2] <= box[1] or box[4] <= other[3] or other[4] <= box[3]
					expect.truthy(apart, "plots overlap")
				end
				table.insert(boxes, box)
			end
			expect.equal(rows.Back, 4)
			expect.equal(rows.Left, 2)
			expect.equal(rows.Right, 2)
			-- The back row comes first, so the first players to join face the runway.
			for index = 1, 4 do
				expect.equal(Plots.rowOf(index), "Back")
			end
		end)

		it("grows each pen a level at a time, holding more eggs and pets", function()
			expect.equal(Plots.penWidth(1), Plots.START_WIDTH)
			expect.equal(Plots.penWidth(Plots.MAX_LEVEL), Plots.WIDTH, "the biggest pen fills the plot")
			expect.equal(Plots.eggCapacity(1), 2)
			expect.equal(Plots.petCapacity(1), 10)
			expect.equal(Plots.eggCapacity(Plots.MAX_LEVEL), 10)
			expect.equal(Plots.petCapacity(Plots.MAX_LEVEL), 18)
			for level = 2, Plots.MAX_LEVEL do
				expect.truthy(Plots.penWidth(level) > Plots.penWidth(level - 1))
			end
			expect.truthy(Plots.inPen(1, 30, 0, 0))
			expect.falsy(Plots.inPen(1, Plots.START_WIDTH + 5, 0, 0), "past the fence")
			expect.truthy(Plots.inPen(2, Plots.START_WIDTH + 5, 0, 0), "inside the bigger pen")
			expect.falsy(Plots.inPen(1, -2, 0, 0), "in the plaza")
		end)

		it("turns points of a plot to the world and back, whichever way the plot faces", function()
			for index = 1, Plots.COUNT do
				local x, z = Plots.point(index, 25, -10)
				local inward, along = Plots.toLocal(index, x, z)
				expect.near(inward, 25)
				expect.near(along, -10)
				local frame = Plots.frame(index)
				if Plots.rowOf(index) == "Back" then
					expect.truthy(z < Plots.BACK_GATE_Z, "in from the plaza, away from the runway")
				else
					expect.truthy(math.abs(x) > Plots.PLAZA_HALF_WIDTH, "in from the plaza")
				end
				-- The yaw turns +X to point inward.
				local yaw = Plots.yaw(index)
				expect.near(math.cos(yaw), frame.inX, 1e-9)
				expect.near(-math.sin(yaw), frame.inZ, 1e-9)
			end
		end)

		it("keeps pets in the pen, and puts the spawn and the upgrade button in the plaza", function()
			for index = 1, Plots.COUNT do
				for _, level in { 1, Plots.MAX_LEVEL } do
					local x0, x1, z0, z1 = Plots.roamArea(index, level, 5)
					expect.truthy(x0 < x1 and z0 < z1)
					for _, corner in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } } do
						local inward, along = Plots.toLocal(index, corner[1], corner[2])
						expect.truthy(inward >= 5 - 1e-6 and inward <= Plots.penWidth(level) - 5 + 1e-6, "inside")
						expect.truthy(math.abs(along) <= Plots.DEPTH / 2 - 5 + 1e-6, "inside along")
					end
				end
				-- The spawn is just outside the gate, and nobody's plot.
				local sx, sz = Plots.spawnPoint(index)
				local inward = Plots.toLocal(index, sx, sz)
				expect.truthy(inward < 0, "spawn outside the gate")
				for other = 1, Plots.COUNT do
					local x, z, sizeX, sizeZ = Plots.rect(other)
					local inside = math.abs(sx - x) < sizeX / 2 and math.abs(sz - z) < sizeZ / 2
					expect.falsy(inside, `plot {index}'s spawn is in plot {other}`)
				end
				expect.truthy(Plots.BUTTON_SPOT[1] < 0, "button in front of the fence")
				expect.truthy(math.abs(Plots.BUTTON_SPOT[2]) > Plots.GATE_HALF_WIDTH + 3, "beside the gate")
			end
		end)
	end)

	describe("HatchMath", function()
		it("hatches on its timer", function()
			-- A typical Desert Common egg takes 20 seconds.
			local nest = { placedAt = OPEN, bonus = 0, zone = 2, rarity = "Common", kg = 50_000 }
			expect.equal(HatchMath.hatchTime(2, "Common", 50_000), 20)
			expect.near(HatchMath.progress(nest, OPEN + 10), 0.5)
			expect.near(HatchMath.timeLeft(nest, OPEN + 10), 10)
			expect.equal(HatchMath.progress(nest, OPEN + 60), 1)
			expect.equal(HatchMath.timeLeft(nest, OPEN + 60), 0)
			-- Banked bonus counts as time already spent.
			nest.bonus = 10
			expect.near(HatchMath.timeLeft(nest, OPEN + 5), 5)
		end)

		it("grows each rarity in the owner's range, longer zone by zone (decided 4 Dec 2026)", function()
			local minute, hour = 60, 60 * 60
			-- Typical weight, first and last zone with each rarity: Common 10-20 s, Uncommon up to a minute, Rare 1-2
			-- minutes, Epic 3-6, Legendary 7-15, Mythic 15-30, Secret 30 minutes to 2 hours, Eternal 2-6 hours.
			local ranges = {
				Common = { 1, 10, 2, 20 },
				Uncommon = { 1, 30, 4, minute },
				Rare = { 1, minute, 6, 2 * minute },
				Epic = { 1, 3 * minute, 7, 6 * minute },
				Legendary = { 1, 7 * minute, 7, 15 * minute },
				Mythic = { 1, 15 * minute, 7, 30 * minute },
				Secret = { 3, 30 * minute, 7, 2 * hour },
				Eternal = { 4, 2 * hour, 7, 6 * hour },
			}
			for rarity, range in ranges do
				expect.equal(HatchMath.hatchTime(range[1], rarity, 50_000), range[2], `{rarity} in zone {range[1]}`)
				expect.equal(HatchMath.hatchTime(range[3], rarity, 50_000), range[4], `{rarity} in zone {range[3]}`)
			end
			-- Divine has no runway egg yet: 8 hours.
			expect.equal(HatchMath.hatchTime(nil, "Divine", 50_000), 8 * hour)
			-- Every zone's eggs stay inside their rarity's range, and take longer zone by zone.
			for _, rarity in Rarities.Order do
				local range = Rarities.Info[rarity].hatchTime
				local last = 0
				for _, zone in Zones.List do
					local has = false
					for _, egg in zone.eggs do
						has = has or egg.rarity == rarity
					end
					if has then
						local time = HatchMath.hatchTime(zone.id, rarity, 50_000)
						expect.truthy(time >= range.from and time <= range.to, `{rarity} in {zone.name}: {time}`)
						expect.truthy(time > last, `{rarity} in {zone.name} longer than the zone before`)
						last = time
					end
				end
			end
			-- An egg saved with no weight counts as typical.
			expect.equal(HatchMath.hatchTime(7, "Secret", nil), 2 * hour)
		end)

		it("grows lighter eggs quicker and heavier ones slower", function()
			local hour = 60 * 60
			-- A typical T-Rex egg (the Prehistoric Secret) takes 2 hours; the heaviest runway one (just under 50M kg)
			-- about 4.3 times that, and the heaviest Titanic one (99M kg) 7 times (decided 4 Dec 2026).
			expect.equal(HatchMath.hatchTime(7, "Secret", 50_000), 2 * hour)
			expect.near(HatchMath.hatchTime(7, "Secret", 49_999_999), 4.3 * 2 * hour, 1)
			expect.equal(HatchMath.hatchTime(7, "Secret", 99_000_000), 14 * hour)
			expect.equal(HatchMath.hatchTime(7, "Secret", 100), 1 * hour)
			local last = 0
			for _, kg in { 100, 500, 1_000, 10_000, 50_000, 200_000, 1_000_000, 10_000_000, 49_999_999, 99_000_000 } do
				local time = HatchMath.hatchTime(7, "Secret", kg)
				expect.truthy(time > last, `{kg} kg takes longer than lighter`)
				last = time
			end
			-- Never under a second.
			expect.truthy(HatchMath.hatchTime(1, "Common", 100) >= 1)
		end)

		it("hatches 30 times as fast while the runway is closed", function()
			local cycleStart = 180 * 600
			local closedAt = cycleStart - CycleClock.CLOSED_LENGTH
			local placed = closedAt - 100
			local boost = Tuning.HATCH_BOOST - 1
			expect.near(HatchMath.elapsed(placed, 0, closedAt - 1), 99)
			expect.near(HatchMath.elapsed(placed, 0, closedAt + 4), 104 + boost * 4)
			-- A whole closure banks 29 x 10 = 290 extra seconds; one placed partway through, only its share.
			expect.near(HatchMath.closureBonus(placed, cycleStart), boost * CycleClock.CLOSED_LENGTH)
			expect.near(HatchMath.closureBonus(closedAt + 6, cycleStart), boost * 4)
			expect.equal(HatchMath.closureBonus(cycleStart + 1, cycleStart), 0)
			-- Once banked, the live boost is gone and the total carries on smoothly.
			local banked = HatchMath.closureBonus(placed, cycleStart)
			expect.near(HatchMath.elapsed(placed, banked, cycleStart + 1), 111 + banked)
		end)

		it("writes long times in hours and minutes", function()
			expect.equal(NumberFormat.duration(45), "45s")
			expect.equal(NumberFormat.duration(125), "2m 05s")
			expect.equal(NumberFormat.duration(6 * 3600 - 30), "5h 59m")
			expect.equal(NumberFormat.duration(-3), "0s")
		end)
	end)

	describe("PetWorth", function()
		local PetWorth = harness.load("src/shared/PetWorth")
		local Economy = harness.load("src/shared/Config/Economy")

		it("pays more for rarer pets, deeper zones and rarer variants", function()
			local forestCommon = PetWorth.income({ zone = 1, rarity = "Common" })
			expect.equal(forestCommon, 1)
			expect.truthy(PetWorth.income({ zone = 1, rarity = "Mythic" }) > forestCommon)
			-- A zone's Common pets earn about what the zone before's best do.
			local forestBest = PetWorth.income({ zone = 1, rarity = "Mythic" })
			local desertCommon = PetWorth.income({ zone = 2, rarity = "Common" })
			expect.truthy(desertCommon >= forestBest * 0.5 and desertCommon <= forestBest * 2)
			expect.equal(PetWorth.income({ zone = 1, rarity = "Common", variant = "Gold" }), 1.5)
			expect.equal(PetWorth.income({ zone = 1, rarity = "Common", variant = "Diamond" }), 3)
			expect.equal(PetWorth.income({ zone = 1, rarity = "Common", variant = "Rainbow" }), 10)
			expect.equal(PetWorth.sellPrice({ zone = 1, rarity = "Common" }), Economy.SELL_SECONDS)
		end)

		it("makes rarer pets faster to ride, and walking slowest of all", function()
			local slowest = PetWorth.mountSpeed({ zone = 1, rarity = "Common" })
			expect.truthy(slowest > 16, "faster than walking")
			expect.truthy(PetWorth.mountSpeed({ zone = 6, rarity = "Eternal" }) > slowest)
			expect.truthy(
				PetWorth.mountSpeed({ zone = 1, rarity = "Common", variant = "Rainbow" }) > slowest,
				"mutations are a little faster"
			)
			local gold = PetWorth.mountSpeed({ zone = 1, rarity = "Common", variant = "Gold" })
			local diamond = PetWorth.mountSpeed({ zone = 1, rarity = "Common", variant = "Diamond" })
			local rainbow = PetWorth.mountSpeed({ zone = 1, rarity = "Common", variant = "Rainbow" })
			expect.truthy(gold < diamond and diamond < rainbow, "rarer mutations are faster")
		end)

		it("hatches Gold, Diamond and Rainbow mutations, each rarer than the last, and no more Silver", function()
			local counts = { Normal = 0, Gold = 0, Diamond = 0, Rainbow = 0 }
			local total = 20000
			for index = 0, total - 1 do
				local variant = PetWorth.rollVariant((index + 0.5) / total)
				expect.truthy(counts[variant] ~= nil, "hatched " .. variant)
				counts[variant] += 1
			end
			expect.truthy(counts.Rainbow > 0 and counts.Rainbow < counts.Diamond)
			expect.truthy(counts.Diamond < counts.Gold and counts.Gold < counts.Normal)
			expect.near(counts.Gold / total, 0.08, 0.002)
			expect.near(counts.Diamond / total, 0.04, 0.002)
			expect.near(counts.Rainbow / total, 0.01, 0.002)
		end)

		it("prices a bigger pen, more for each level, until it is as big as it gets", function()
			local last = 0
			for level = 1, Economy.MAX_PEN_LEVEL - 1 do
				local cost = PetWorth.penUpgradeCost(level)
				expect.truthy(cost and cost > last, "level " .. level)
				last = cost
			end
			expect.equal(PetWorth.penUpgradeCost(Economy.MAX_PEN_LEVEL), nil)
		end)
	end)

	describe("Hatchery", function()
		local Economy = harness.load("src/shared/Config/Economy")
		local PetWorth = harness.load("src/shared/PetWorth")

		local function pet(uid, rarity, zone, variant, inPen)
			return {
				uid = uid,
				kind = "Bear",
				egg = "Bear",
				zone = zone or 1,
				rarity = rarity,
				variant = variant or "Normal",
				inPen = inPen or false,
				hatchedAt = 0,
			}
		end

		it("brings an old save up to date", function()
			local data = {
				Eggs = {},
				Nests = {
					{ slot = 1, uid = "n1", zone = 1, rarity = "Common", kind = "Leafy", placedAt = 5, bonus = 0 },
					{ slot = 2, uid = "n2", zone = 1, rarity = "Rare", kind = "Toadstool", placedAt = 6, bonus = 9 },
				},
				NestCount = 2,
				Coins = 40,
				Pets = { { uid = "p", kind = "Bear", egg = "Bear", zone = 1, rarity = "Epic", hatchedAt = 1 } },
			}
			Hatchery.migrate(data)
			expect.equal(data.Nests, nil)
			expect.equal(data.NestCount, nil)
			expect.equal(data.Coins, nil)
			expect.equal(data.Dollars, 40)
			expect.equal(data.PenLevel, 1)
			expect.equal(data.Mount, "")
			expect.equal(#data.Hatching, 2)
			expect.equal(data.Hatching[2].bonus, 9)
			for _, entry in data.Hatching do
				expect.truthy(Plots.inPen(1, entry.inward, entry.along, Plots.EGG_MARGIN), "in the pen")
			end
			expect.equal(data.Pets[1].variant, "Normal")
			expect.equal(data.Pets[1].inPen, true, "the best pets go in the pen")
			-- Running it again changes nothing.
			Hatchery.migrate(data)
			expect.equal(#data.Hatching, 2)
		end)

		it("turns an older save's Silver pets, now removed, into Gold ones, in the collection too", function()
			local data = {
				Pets = {
					{
						uid = "s",
						kind = "Owl",
						egg = "Owl",
						zone = 1,
						rarity = "Rare",
						variant = "Silver",
						inPen = true,
					},
					{
						uid = "n",
						kind = "Fox",
						egg = "Fox",
						zone = 1,
						rarity = "Epic",
						variant = "Normal",
						inPen = true,
					},
				},
				Discovered = { ["Owl/Silver"] = true, ["Bear/Silver"] = true, ["Fox/Normal"] = true },
			}
			Hatchery.migrate(data, 3)
			expect.equal(data.Pets[1].variant, "Gold")
			expect.equal(data.Pets[2].variant, "Normal")
			expect.equal(data.Discovered["Owl/Silver"], nil)
			expect.equal(data.Discovered["Bear/Silver"], nil, "a sold Silver pet")
			expect.truthy(data.Discovered["Owl/Gold"] and data.Discovered["Bear/Gold"], "counted as Gold")
			expect.equal(Hatchery.discoveredCount(data), 3)
			expect.equal(PetWorth.variant("Silver").name, "Normal", "Silver is no longer a mutation")
		end)

		it("renames an older save's Meerkats to Horned Lizards, and swaps the Sandy and Fennec rarities", function()
			local data = {
				Eggs = {
					{ uid = "e1", zone = 2, rarity = "Common", kind = "Sandy", claimedAt = 0 },
					{ uid = "e2", zone = 2, rarity = "Uncommon", kind = "Fennec", claimedAt = 0 },
					{ uid = "e3", zone = 2, rarity = "Uncommon", kind = "Sandstone", claimedAt = 0 },
				},
				Hatching = {
					{ uid = "h1", zone = 2, rarity = "Common", kind = "Sandy", placedAt = 0, bonus = 0 },
				},
				Pets = {
					{
						uid = "m",
						kind = "Meerkat",
						egg = "Sandy",
						zone = 2,
						rarity = "Common",
						variant = "Gold",
						inPen = true,
					},
					{
						uid = "f",
						kind = "FennecFox",
						egg = "Fennec",
						zone = 2,
						rarity = "Uncommon",
						variant = "Normal",
						inPen = true,
					},
				},
				Discovered = { ["Meerkat/Normal"] = true, ["Meerkat/Gold"] = true, ["FennecFox/Normal"] = true },
			}
			for _ = 1, 2 do
				Hatchery.migrate(data, 3)
				expect.equal(data.Pets[1].kind, "HornedLizard")
				expect.equal(data.Pets[1].rarity, "Uncommon")
				expect.equal(data.Pets[2].kind, "FennecFox")
				expect.equal(data.Pets[2].rarity, "Common")
				expect.equal(data.Eggs[1].rarity, "Uncommon", "Sandy egg")
				expect.equal(data.Eggs[2].rarity, "Common", "Fennec egg")
				expect.equal(data.Eggs[3].rarity, "Uncommon", "other eggs keep theirs")
				expect.equal(data.Hatching[1].rarity, "Uncommon", "a Sandy egg hatching")
				expect.equal(Hatchery.petOf("Sandy"), "HornedLizard")
				expect.equal(data.Discovered["Meerkat/Normal"], nil)
				expect.truthy(data.Discovered["HornedLizard/Normal"] and data.Discovered["HornedLizard/Gold"])
				expect.equal(Hatchery.discoveredCount(data), 3)
			end
		end)

		it("swaps a save's deleted eggs and pets for what their zone gives at that rarity now", function()
			local data = {
				Eggs = {
					{ uid = "e1", zone = 4, rarity = "Rare", kind = "Chameleon", claimedAt = 0 },
					{ uid = "e2", zone = 4, rarity = "Secret", kind = "TitanBeetle", claimedAt = 0 },
					{ uid = "e3", zone = 4, rarity = "Rare", kind = "Leafcutter", claimedAt = 0 },
				},
				Hatching = {
					{ uid = "h1", zone = 4, rarity = "Mythic", kind = "Morpho", placedAt = 0, bonus = 0 },
				},
				Pets = {
					{
						uid = "p",
						kind = "EternalPhoenix",
						egg = "EternalPhoenix",
						zone = 6,
						rarity = "Eternal",
						variant = "Gold",
						inPen = true,
					},
					{
						uid = "s",
						kind = "SilverbackKing",
						egg = "Silverback",
						zone = 4,
						rarity = "Secret",
						variant = "Normal",
						inPen = false,
					},
				},
				Discovered = { ["EternalPhoenix/Gold"] = true, ["SilverbackKing/Normal"] = true },
			}
			for _ = 1, 2 do
				Hatchery.migrate(data, 3)
				expect.equal(data.Eggs[1].kind, "Leafcutter", "a Chameleon egg")
				expect.equal(data.Eggs[2].kind, "Mantis", "a Titan Beetle egg")
				expect.equal(data.Eggs[3].kind, "Leafcutter", "other eggs stay")
				expect.equal(data.Hatching[1].kind, "Anaconda", "a Morpho egg hatching")
				local phoenix, silverback = data.Pets[1], data.Pets[2]
				expect.equal(phoenix.kind, "LavaDragon")
				expect.equal(phoenix.egg, "LavaDragon")
				expect.equal(phoenix.variant, "Gold", "keeps its mutation")
				expect.equal(silverback.kind, "MantisEmpress")
				expect.equal(silverback.rarity, "Secret")
				expect.equal(data.Discovered["EternalPhoenix/Gold"], nil)
				expect.truthy(data.Discovered["LavaDragon/Gold"] and data.Discovered["MantisEmpress/Normal"])
				expect.equal(Hatchery.discoveredCount(data), 2)
			end
		end)

		it("makes a save's Clock Tower and Orrery Titans Clockwork Titans, since they were deleted", function()
			-- In the Titan Egg for a day, then deleted at the owner's request (3 Dec 2026).
			local function titan(uid: string, kind: string, variant: string)
				return {
					uid = uid,
					kind = kind,
					egg = "GolemEgg",
					zone = 7,
					rarity = "Eternal",
					variant = variant,
					kg = 4000,
					inPen = true,
				}
			end
			local data = {
				Eggs = {},
				Hatching = {},
				Pets = {
					titan("t", "ClockTowerTitan", "Molten"),
					titan("o", "OrreryTitan", "Normal"),
					titan("c", "ClockworkGolem", "Normal"),
				},
				Discovered = { ["ClockTowerTitan/Molten"] = true, ["OrreryTitan/Normal"] = true },
			}
			for _ = 1, 2 do
				Hatchery.migrate(data, 3)
				for _, item in data.Pets do
					expect.equal(item.kind, "ClockworkGolem", item.uid)
					expect.equal(item.egg, "GolemEgg", item.uid)
					expect.equal(item.rarity, "Eternal", item.uid)
				end
				expect.equal(data.Pets[1].variant, "Molten", "keeps its mutation")
				expect.equal(data.Pets[1].kg, 4000, "and its weight")
				expect.equal(data.Discovered["ClockTowerTitan/Molten"], nil)
				expect.equal(data.Discovered["OrreryTitan/Normal"], nil)
				expect.truthy(data.Discovered["ClockworkGolem/Molten"] and data.Discovered["ClockworkGolem/Normal"])
				expect.equal(Hatchery.discoveredCount(data), 2)
			end
		end)

		it("swaps a save's unhatched golem, Cinder Boar and Treant eggs for the eggs that took their places", function()
			local data = {
				Eggs = {
					{ uid = "e1", zone = 6, rarity = "Mythic", kind = "LavaGolem", claimedAt = 0 },
					{ uid = "e2", zone = 6, rarity = "Epic", kind = "CinderBoar", claimedAt = 0 },
					{ uid = "e3", zone = 6, rarity = "Mythic", kind = "Chimera", claimedAt = 0 },
				},
				Hatching = {
					{ uid = "h1", zone = 4, rarity = "Eternal", kind = "JadeGuardian", placedAt = 0, bonus = 0 },
					{ uid = "h2", zone = 1, rarity = "Mythic", kind = "Treant", placedAt = 0, bonus = 0 },
				},
				Pets = {
					{
						uid = "p",
						kind = "LavaGolem",
						egg = "LavaGolem",
						zone = 6,
						rarity = "Mythic",
						variant = "Normal",
						inPen = true,
					},
				},
			}
			for _ = 1, 2 do
				Hatchery.migrate(data, 3)
				expect.equal(data.Eggs[1].kind, "MoltenRhino", "a Lava Golem egg")
				expect.equal(data.Eggs[1].rarity, "Mythic")
				expect.equal(data.Eggs[2].kind, "BlazeStallion", "a Cinder Boar egg")
				expect.equal(data.Eggs[3].kind, "Chimera", "other eggs stay")
				expect.equal(data.Hatching[1].kind, "EclipseJaguar", "a Jade Guardian egg hatching")
				expect.equal(data.Hatching[2].kind, "ToadstoolKing", "a Treant egg hatching (27 Nov 2026)")
				expect.equal(Hatchery.petOf("ToadstoolKing"), "ToadstoolKing")
				expect.equal(Hatchery.petOf("EclipseJaguar"), "EclipseJaguar")
				expect.equal(data.Pets[1].kind, "LavaGolem", "a golem already hatched is kept")
			end
		end)

		it("moves an older save's eggs and pets from the Ocean on one zone along, past the new Jungle", function()
			local function save()
				return {
					Eggs = {
						{ uid = "e1", zone = 1, rarity = "Common", kind = "Leafy", claimedAt = 0 },
						{ uid = "e4", zone = 4, rarity = "Rare", kind = "Turtle", claimedAt = 0 },
					},
					Hatching = {
						{ uid = "h5", zone = 5, rarity = "Rare", kind = "Obsidian", placedAt = 0, bonus = 0 },
					},
					Pets = {
						{ uid = "p3", kind = "Yeti", egg = "Yeti", zone = 3, rarity = "Secret", hatchedAt = 1 },
						{ uid = "p6", kind = "TRex", egg = "TRex", zone = 6, rarity = "Secret", hatchedAt = 1 },
					},
				}
			end
			-- Saved before the Jungle (version 2, or older saves with no version at all, which count as 1).
			for _, version in { 1, 2 } do
				local data = save()
				Hatchery.migrate(data, version)
				expect.equal(data.Eggs[1].zone, 1, "Forest egg stays")
				expect.equal(data.Eggs[2].zone, 5, "Ocean egg")
				expect.equal(data.Hatching[1].zone, 6, "Volcano egg hatching")
				expect.equal(data.Pets[1].zone, 3, "Snow pet stays")
				expect.equal(data.Pets[2].zone, 7, "Prehistoric pet")
				expect.equal(Hatchery.eggKindOf(data.Eggs[2]), "Turtle", "still a Turtle egg")
			end
			-- Saved with the Jungle already in place: nothing moves, however often it loads.
			local data = save()
			Hatchery.migrate(data, 3)
			Hatchery.migrate(data, 3)
			expect.equal(data.Eggs[2].zone, 4)
			expect.equal(data.Pets[2].zone, 6)
		end)

		it("puts an egg down where the player stands, clear of the others", function()
			local data = newData()
			addEgg(data, "a", 1, "Rare", "Toadstool")
			addEgg(data, "b", 1, "Common", "Leafy")
			local entry = Hatchery.place(data, "b", 20, 5, OPEN)
			expect.equal(entry.kind, "Leafy")
			expect.equal(entry.inward, 20)
			expect.equal(entry.along, 5)
			expect.equal(entry.placedAt, OPEN)
			expect.equal(#data.Eggs, 1)
			-- The same spot is taken: the next egg goes down nearby instead.
			local second = Hatchery.place(data, "a", 20, 5, OPEN)
			local dx, dz = second.inward - 20, second.along - 5
			expect.truthy(math.sqrt(dx * dx + dz * dz) >= Plots.EGG_SPACING - 1e-6, "spaced apart")
			expect.truthy(Plots.inPen(1, second.inward, second.along, Plots.EGG_MARGIN))
		end)

		it("keeps eggs inside the pen, and refuses eggs it does not have or has no room for", function()
			local data = newData()
			for index = 1, 3 do
				addEgg(data, "egg" .. index, 1, "Common", "Leafy")
			end
			local entry, reason = Hatchery.place(data, "nope", 10, 0, OPEN)
			expect.falsy(entry)
			expect.equal(reason, "NoEgg")
			entry = Hatchery.place(data, "egg1", 500, 500, OPEN)
			expect.truthy(Plots.inPen(1, entry.inward, entry.along, Plots.EGG_MARGIN), "pulled inside the fence")
			Hatchery.place(data, "egg2", 10, 0, OPEN)
			entry, reason = Hatchery.place(data, "egg3", 30, 0, OPEN)
			expect.falsy(entry)
			expect.equal(reason, "Full")
			expect.equal(#data.Eggs, 1, "still in the inventory")
			-- A bigger pen hatches more at once.
			data.PenLevel = 2
			expect.truthy(Hatchery.place(data, "egg3", 30, 0, OPEN))
		end)

		it("hatches an egg into its pet when its time is up, sometimes a Gold, Diamond or Rainbow mutation", function()
			local data = newData()
			addEgg(data, "a", 1, "Common", "Leafy")
			local entry = Hatchery.place(data, "a", 20, 0, OPEN)
			expect.equal(#Hatchery.ready(data, OPEN + 9), 0)
			local ready = Hatchery.ready(data, OPEN + 10)
			expect.equal(#ready, 1)
			local hatched = Hatchery.hatch(data, ready[1], OPEN + 10, "pet-1", 0.5)
			expect.equal(hatched.kind, "Squirrel")
			expect.equal(hatched.egg, "Leafy")
			expect.equal(hatched.variant, "Normal")
			expect.equal(hatched.inPen, true, "straight into the pen")
			expect.equal(#data.Hatching, 0)
			expect.falsy(Hatchery.hatch(data, entry, OPEN + 11, "again", 0.5), "an egg hatches once")

			for _, case in { { 0.005, "Rainbow" }, { 0.03, "Diamond" }, { 0.1, "Gold" }, { 0.2, "Normal" } } do
				addEgg(data, "v" .. case[2], 1, "Common", "Leafy")
				local next = Hatchery.place(data, "v" .. case[2], 30, 0, OPEN)
				expect.equal(Hatchery.hatch(data, next, OPEN + 30, "pv" .. case[2], case[1]).variant, case[2])
			end
		end)

		it("hatches while the player is away: the timer is just timestamps", function()
			local data = newData()
			addEgg(data, "a", 7, "Eternal", "LunarDragon")
			Hatchery.place(data, "a", 20, 0, OPEN)
			expect.equal(#Hatchery.ready(data, OPEN + 5 * 3600), 0)
			expect.equal(#Hatchery.ready(data, OPEN + 6 * 3600), 1)
		end)

		it("waits for the player to open a grown egg, and refuses at the pet limit", function()
			local data = newData()
			addEgg(data, "a", 1, "Common", "Leafy")
			Hatchery.place(data, "a", 20, 0, OPEN)
			local opened, reason = Hatchery.open(data, "a", OPEN + 9, "pet-1", 0.5)
			expect.falsy(opened)
			expect.equal(reason, "NotReady")
			expect.equal(select(2, Hatchery.open(data, "nope", OPEN + 30, "pet-1", 0.5)), "NoEgg")

			-- At the limit the egg waits, ready, until a pet goes.
			for index = 1, Tuning.MAX_PETS do
				table.insert(data.Pets, pet("full" .. index, "Common"))
			end
			opened, reason = Hatchery.open(data, "a", OPEN + 30, "pet-1", 0.5)
			expect.falsy(opened)
			expect.equal(reason, "TooManyPets")
			expect.equal(#data.Hatching, 1, "still in the pen")
			table.remove(data.Pets)
			opened = Hatchery.open(data, "a", OPEN + 3600, "pet-1", 0.5)
			expect.equal(opened.kind, "Squirrel")
			expect.equal(#data.Hatching, 0)
			expect.equal(#data.Pets, Tuning.MAX_PETS)
		end)

		it("hatches a fused egg's pet with the egg's mutation", function()
			local data = newData()
			addEgg(data, "a", 1, "Common", "Leafy")
			data.Eggs[1].variant = "Molten"
			local entry = Hatchery.place(data, "a", 20, 0, OPEN)
			expect.equal(entry.variant, "Molten")
			expect.equal(Hatchery.open(data, "a", OPEN + 30, "pet-1", 0.5).variant, "Molten")
		end)

		it("adds up the growth left and finishes it (Skip Growth)", function()
			local data = newData()
			data.PenLevel = 2
			addEgg(data, "a", 1, "Common", "Leafy")
			addEgg(data, "b", 1, "Epic", "Bear")
			Hatchery.place(data, "a", 20, 0, OPEN)
			Hatchery.place(data, "b", 40, 0, OPEN)
			expect.near(Hatchery.growthLeft(data, OPEN + 5), 10 + 3 * 60 - 10, 1e-6)
			expect.near(Hatchery.growthLeft(data, OPEN + 5, "b"), 3 * 60 - 5, 1e-6)

			-- Skip on one egg.
			expect.equal(Hatchery.finishGrowing(data, OPEN + 5, "b"), 1)
			expect.equal(Hatchery.growthLeft(data, OPEN + 5, "b"), 0)
			expect.truthy(Hatchery.open(data, "b", OPEN + 5, "pet-b", 0.5), "ready to open")
			-- Grow All: every growing egg.
			expect.equal(Hatchery.finishGrowing(data, OPEN + 5), 1)
			expect.equal(Hatchery.growthLeft(data, OPEN + 5), 0)
			expect.equal(Hatchery.finishGrowing(data, OPEN + 5), 0, "nothing left to finish")
			expect.truthy(Hatchery.open(data, "a", OPEN + 5, "pet-a", 0.5))
		end)

		it("banks each closure's boost on every hatching egg", function()
			local data = newData()
			addEgg(data, "a", 1, "Epic", "Bear")
			local cycleStart = 180 * 600
			Hatchery.place(data, "a", 20, 0, cycleStart - 60)
			Hatchery.commitClosure(data, cycleStart)
			expect.near(data.Hatching[1].bonus, (Tuning.HATCH_BOOST - 1) * CycleClock.CLOSED_LENGTH)
		end)

		it("lets the player choose the pets in the pen, up to its size, or equip the best", function()
			local data = newData()
			for index = 1, 12 do
				table.insert(data.Pets, pet("p" .. index, "Common"))
			end
			local best = pet("best", "Common", 2, "Gold")
			table.insert(data.Pets, best)
			for index = 1, 10 do
				expect.truthy(Hatchery.setInPen(data, "p" .. index, true))
			end
			local ok, reason = Hatchery.setInPen(data, "p11", true)
			expect.falsy(ok)
			expect.equal(reason, "Full")
			expect.truthy(Hatchery.setInPen(data, "p1", false))
			expect.truthy(Hatchery.setInPen(data, "p11", true))
			expect.equal(#Hatchery.penPets(data), 10)
			expect.near(Hatchery.income(data), 10)

			Hatchery.equipBest(data)
			expect.equal(best.inPen, true, "the Gold Desert pet earns the most")
			expect.equal(#Hatchery.penPets(data), 10)
			expect.near(Hatchery.income(data), 9 + PetWorth.income(best))
		end)

		it("sells pets for dollars", function()
			local data = newData()
			local sold = pet("p", "Epic", 1, "Gold", true)
			table.insert(data.Pets, sold)
			data.Mount = "p"
			local price = Hatchery.sell(data, "p")
			expect.equal(price, PetWorth.sellPrice(sold))
			expect.equal(data.Dollars, price)
			expect.equal(#data.Pets, 0)
			expect.equal(data.Mount, "", "no longer riding a sold pet")
			expect.equal(Hatchery.sell(data, "p"), nil)
		end)

		it("chooses a pet to ride only from the player's own", function()
			local data = newData()
			table.insert(data.Pets, pet("mine", "Rare"))
			expect.truthy(Hatchery.setMount(data, "mine"))
			expect.equal(Hatchery.mount(data).uid, "mine")
			expect.falsy(Hatchery.setMount(data, "theirs"))
			expect.equal(data.Mount, "mine")
			expect.truthy(Hatchery.setMount(data, ""))
			expect.equal(Hatchery.mount(data), nil)
		end)

		it("buys a bigger pen with dollars, a level at a time", function()
			local data = newData()
			local ok, reason, cost = Hatchery.upgradePen(data)
			expect.falsy(ok)
			expect.equal(reason, "Money")
			expect.equal(cost, Economy.PEN_UPGRADE_COST[2])
			data.Dollars = cost + 10
			expect.truthy(Hatchery.upgradePen(data))
			expect.equal(data.PenLevel, 2)
			expect.equal(data.Dollars, 10)
			expect.equal(Hatchery.eggCapacity(data), 3)
			expect.equal(Hatchery.petCapacity(data), 11)
			data.PenLevel = Economy.MAX_PEN_LEVEL
			data.Dollars = 1e12
			ok, reason = Hatchery.upgradePen(data)
			expect.falsy(ok)
			expect.equal(reason, "Max")
		end)

		it("tells the device about everything, filling in eggs from before kinds existed", function()
			local data = newData()
			table.insert(data.Eggs, { uid = "old", zone = 1, rarity = "Common", claimedAt = 0 })
			table.insert(data.Pets, pet("p", "Rare", 1, "Normal", true))
			data.Dollars = 77
			local state = Hatchery.state(data)
			expect.equal(state.eggs[1].kind, "Leafy")
			expect.equal(state.penLevel, 1)
			expect.equal(state.eggCapacity, 2)
			expect.equal(state.petCapacity, 10)
			expect.equal(state.dollars, 77)
			expect.equal(state.income, 2.5)
			expect.equal(#state.hatching, 0)
			expect.equal(#state.pets, 1)
		end)
	end)
end
