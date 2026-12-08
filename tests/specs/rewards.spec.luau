--!nocheck
-- Tests for the reward systems (asked for 5 Dec 2026): Config/Rewards' numbers, and Logic/Rewards' rules for the daily
-- rewards' 7-day loop, the playtime gifts, the Lucky Wheel's spins and odds, the personal boosts (Money, Training and
-- Hatch, with the Hatch boost's growth in Shared/HatchMath) and paying prizes out. How the panels look and the wheel
-- turns is checked in a Studio play test.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggModels = harness.load("src/shared/EggModels")
	local HatchMath = harness.load("src/shared/HatchMath")
	local PetModels = harness.load("src/shared/PetModels")
	local Rewards = harness.load("src/shared/Config/Rewards")
	local Shop = harness.load("src/shared/Config/Shop")
	local Zones = harness.load("src/shared/Config/Zones")

	local Hatchery = harness.load("src/server/Logic/Hatchery")
	local RewardRules = harness.load("src/server/Logic/Rewards")
	local Training = harness.load("src/server/Logic/Training")

	local DAY = Rewards.DAY_LENGTH
	-- An hour into a day, long after 1970.
	local START = 20000 * DAY + 3600

	local function newData()
		return {
			Dollars = 0,
			Revives = 0,
			Eggs = {},
			Hatching = {},
			Pets = {},
			PenLevel = 1,
			Discovered = {},
			Stats = {},
			Daily = { claims = 0, lastDay = -1 },
			Playtime = { day = -1, played = 0, claimed = {} },
			Wheel = { freeDay = -1, freeUsed = 0, spins = 0 },
			Boosts = {},
		}
	end

	local function context(now, income)
		local made = 0
		return {
			now = now,
			income = income or 0,
			newUid = function()
				made += 1
				return `uid{made}`
			end,
			random = function()
				return 0.5
			end,
		}
	end

	describe("Rewards: config", function()
		it("has the owner's seven days, twelve gifts every five minutes, and a wheel that adds up", function()
			expect.equal(#Rewards.DAILY, 7)
			-- The owner's seven days (decided 7 Dec 2026).
			local function said(prize): string
				if prize.kind == "Boost" then
					return `x{prize.multiplier} {prize.boost} {prize.duration // 60} min`
				elseif prize.kind == "Luck" then
					return `x{prize.multiplier} Luck {prize.duration // 60} min`
				elseif prize.kind == "Income" then
					return `{prize.minutes} min income`
				end
				return `+{prize.amount} {prize.kind}`
			end
			local function day(index: number): string
				local words = {}
				for _, prize in Rewards.DAILY[index].prizes do
					table.insert(words, said(prize))
				end
				return table.concat(words, ", ")
			end
			expect.equal(day(1), "x2 Training 5 min")
			expect.equal(day(2), "10 min income")
			expect.equal(day(3), "x2 Luck 5 min")
			expect.equal(day(4), "+1 Revives, +1 Spins")
			expect.equal(day(5), "x2 Training 10 min, x2 Money 10 min")
			expect.equal(day(6), "x2 Hatch 15 min")
			expect.equal(day(7), "15 min income, x4 Luck 5 min, +2 Spins")

			expect.equal(#Rewards.GIFTS, 12)
			expect.equal(Rewards.GIFT_EVERY * #Rewards.GIFTS, 3600, "the last gift comes after an hour")

			local total, chances = 0, 0
			for index, slice in Rewards.WHEEL do
				expect.truthy(slice.weight > 0, `slice {index} can come up`)
				expect.equal(#slice.color, 3, `slice {index} colour`)
				total += slice.weight
				chances += Rewards.wheelChance(index)
			end
			expect.equal(total, 1000)
			expect.near(chances, 1, 1e-9)
			-- Ten prizes, the drake's egg first (decided 7 Dec 2026).
			expect.equal(#Rewards.WHEEL, 10)
			expect.equal(Rewards.WHEEL[1].prize.kind, "Egg")
			local seen = {}
			for _, slice in Rewards.WHEEL do
				local prize = slice.prize :: any
				local key = prize.kind .. (prize.boost or "") .. (prize.minutes or "") .. (prize.multiplier or "")
				expect.falsy(seen[key], "no prize twice: " .. key)
				seen[key] = true
			end
			expect.truthy(seen.Income5, "5 minutes of cash")
			expect.falsy(seen.Income10, "in place of 10")
		end)

		it("makes the 30 minutes of cash and the x4 luck the rarest prizes after the drake's egg", function()
			local rare = {}
			for index, slice in Rewards.WHEEL do
				local prize = slice.prize :: any
				if
					(prize.kind == "Income" and prize.minutes == 30)
					or (prize.kind == "Luck" and prize.multiplier == 4 and prize.duration == 600)
				then
					table.insert(rare, index)
				end
			end
			expect.equal(#rare, 2, "both on the wheel")
			for index, slice in Rewards.WHEEL do
				if slice.prize.kind ~= "Egg" and not table.find(rare, index) then
					for _, rareIndex in rare do
						expect.truthy(
							Rewards.wheelChance(rareIndex) < Rewards.wheelChance(index),
							`slice {rareIndex} rarer than slice {index}`
						)
					end
				end
			end
		end)

		it("makes the Obsidian Drake's egg its rarest prize, an Eternal egg no zone drops", function()
			local eggSlice
			for index, slice in Rewards.WHEEL do
				if slice.prize.kind == "Egg" then
					eggSlice = index
				end
			end
			expect.truthy(eggSlice, "the wheel has the drake's egg")
			for index in Rewards.WHEEL do
				if index ~= eggSlice then
					expect.truthy(Rewards.wheelChance(index) > Rewards.wheelChance(eggSlice), `slice {index}`)
				end
			end
			-- The owner's numbers (5 Dec 2026): 0.5% a spin, and 5% of those magma eggs during Magma Rain.
			expect.equal(Rewards.wheelChance(eggSlice), 0.005)
			expect.equal(Rewards.WHEEL_PET.magmaChance, 0.05)

			local model = PetModels.get(Rewards.WHEEL_PET.kind)
			expect.truthy(model, "the Obsidian Drake is drawn")
			expect.equal(model.name, "Obsidian Drake")
			expect.equal(model.name, Rewards.WHEEL_PET.name)
			expect.equal(model.rarity, "Eternal")
			expect.equal(model.rarity, Rewards.WHEEL_PET.rarity)
			local egg = EggModels.get(Rewards.WHEEL_PET.egg)
			expect.truthy(egg, "its egg is drawn")
			expect.equal(egg.name, "Obsidian Drake Egg")
			expect.equal(egg.rarity, "Eternal")
			expect.equal(egg.shelved, false)
			expect.truthy(EggModels.get(Rewards.WHEEL_PET.egg, "Molten"), "and as a magma egg")
			expect.equal(PetModels.fromEgg(Rewards.WHEEL_PET.egg), Rewards.WHEEL_PET.kind, "its egg hatches it")
			expect.equal(Hatchery.petOf(Rewards.WHEEL_PET.egg), Rewards.WHEEL_PET.kind)
			for _, zone in Zones.List do
				for _, entry in zone.eggs do
					expect.truthy(entry.pet ~= Rewards.WHEEL_PET.kind, "no runway egg hatches it: " .. zone.name)
					expect.truthy(entry.egg ~= Rewards.WHEEL_PET.egg, "its egg never drops: " .. zone.name)
				end
			end
			expect.equal(Rewards.describe({ kind = "Egg" }).title, "Obsidian Drake Egg")
			expect.equal(Rewards.describe({ kind = "Egg", magma = true }).title, "Magma Obsidian Drake Egg")
			expect.equal(Rewards.shortLabel({ kind = "Egg" }), "DRAKE!")
		end)

		it("picks the wheel's slices by their weights", function()
			-- Each slice takes the next stretch of [0, 1), as long as its chance.
			local from = 0
			for index in Rewards.WHEEL do
				local to = from + Rewards.wheelChance(index)
				expect.equal(Rewards.wheelSlice(from + 1e-6), index, `slice {index} starts`)
				expect.equal(Rewards.wheelSlice(to - 1e-6), index, `slice {index} ends`)
				from = to
			end
			expect.equal(Rewards.wheelSlice(0), 1)
			expect.equal(Rewards.wheelSlice(0.0049), 1, "the drake's egg: the first 0.5%")
			expect.equal(Rewards.wheelSlice(0.005), 2)
			expect.equal(Rewards.wheelSlice(1), #Rewards.WHEEL, "clamped")
			-- Over many even steps, each slice comes up its share of the time.
			local counts = {}
			local steps = 100000
			for k = 0, steps - 1 do
				local index = Rewards.wheelSlice((k + 0.5) / steps)
				counts[index] = (counts[index] or 0) + 1
			end
			for index in Rewards.WHEEL do
				expect.near(counts[index] / steps, Rewards.wheelChance(index), 0.0001, `slice {index}`)
			end
		end)

		it("sells spins and gifts sooner as developer products the shop knows", function()
			for _, product in Rewards.Products do
				expect.truthy(product.robux > 0, product.id .. " price")
				expect.truthy((product.spins ~= nil) ~= (product.gifts ~= nil), product.id .. " gives one thing")
				expect.truthy(Rewards.ProductsById[product.id] == product, product.id .. " lookup")
				expect.falsy(Shop.ProductsById[product.id], product.id .. " is not also a shop product")
			end
			-- More spins at once cost less each.
			local one, five, fifteen =
				Rewards.ProductsById.WheelSpin1, Rewards.ProductsById.WheelSpin5, Rewards.ProductsById.WheelSpin15
			expect.truthy(five.robux / five.spins < one.robux, "5 spins")
			expect.truthy(fifteen.robux / fifteen.spins < five.robux / five.spins, "15 spins")
			expect.truthy(Rewards.ProductsById.GiftAll.robux > Rewards.ProductsById.GiftNext.robux)

			-- Once the owner gives one an ID, a purchase of it is known.
			Rewards.ProductsById.WheelSpin5.productId = 9001
			local grant, id = Shop.rewardForProductId(9001)
			Rewards.ProductsById.WheelSpin5.productId = 0
			expect.equal(id, "WheelSpin5")
			expect.equal(grant.kind, "Rewards")
			expect.equal(grant.product, "WheelSpin5")
			expect.equal(Shop.rewardForProductId(0), nil)
		end)

		it("describes every prize in words and a short label", function()
			local all = {}
			for _, day in Rewards.DAILY do
				for _, prize in day.prizes do
					table.insert(all, prize)
				end
			end
			for _, gift in Rewards.GIFTS do
				for _, prize in gift.prizes do
					table.insert(all, prize)
				end
			end
			for _, slice in Rewards.WHEEL do
				table.insert(all, slice.prize)
			end
			for _, prize in all do
				local about = Rewards.describe(prize)
				expect.truthy(about.icon ~= "" and about.title ~= "", prize.kind)
				expect.truthy(#Rewards.shortLabel(prize) <= 9, Rewards.shortLabel(prize) .. " fits a slice")
			end
			expect.equal(
				Rewards.describe({ kind = "Boost", boost = "Money", multiplier = 2, duration = 600 }).title,
				"x2 Money"
			)
			expect.equal(Rewards.shortLabel({ kind = "Income", minutes = 10 }), "10m CASH")
		end)
	end)

	describe("Rewards: daily rewards", function()
		it("gives one reward a day, in a loop of seven", function()
			local data = newData()
			expect.equal(RewardRules.dailyIndex(data), 1)
			expect.truthy(RewardRules.canClaimDaily(data, START))
			expect.equal(RewardRules.claimDaily(data, START), 1)
			local index, reason = RewardRules.claimDaily(data, START + 60)
			expect.equal(index, nil)
			expect.equal(reason, "Claimed")
			expect.falsy(RewardRules.canClaimDaily(data, START + DAY - 3601), "still the same day")
			expect.truthy(RewardRules.canClaimDaily(data, START + DAY - 3600), "a new day at midnight")
			for day = 2, 7 do
				expect.equal(RewardRules.claimDaily(data, START + (day - 1) * DAY), day)
			end
			expect.equal(RewardRules.claimDaily(data, START + 7 * DAY), 1, "back to day 1 after day 7")
			expect.equal(data.Daily.claims, 8)
		end)

		it("keeps the player's place when they miss days", function()
			local data = newData()
			RewardRules.claimDaily(data, START)
			RewardRules.claimDaily(data, START + DAY)
			expect.equal(RewardRules.claimDaily(data, START + 10 * DAY), 3, "day 3 after missing a week")
		end)

		it("works out when the next day starts", function()
			expect.equal(RewardRules.dayOf(START), 20000)
			expect.equal(RewardRules.nextDayAt(START), 20001 * DAY)
			local state = RewardRules.state(newData(), nil, START)
			expect.equal(state.nextDayAt, 20001 * DAY)
			expect.equal(state.daily.next, 1)
			expect.equal(state.daily.ready, true)
		end)
	end)

	describe("Rewards: playtime gifts", function()
		it("unlocks a gift every five minutes of play, each claimed once", function()
			local data = newData()
			local since = RewardRules.startSession(data, START)
			local now = START + 4 * 60
			expect.equal(RewardRules.giftsReady(data, RewardRules.played(data, since, now)), 0)
			expect.equal(RewardRules.nextGiftIn(data, RewardRules.played(data, since, now)), 60)
			local ok, reason = RewardRules.claimGift(data, 1, RewardRules.played(data, since, now))
			expect.equal(ok, false)
			expect.equal(reason, "Locked")

			now = START + 11 * 60
			local played = RewardRules.played(data, since, now)
			expect.equal(RewardRules.giftsReady(data, played), 2)
			expect.equal(RewardRules.claimGift(data, 2, played), true)
			ok, reason = RewardRules.claimGift(data, 2, played)
			expect.equal(ok, false)
			expect.equal(reason, "Claimed")
			ok, reason = RewardRules.claimGift(data, 99, played)
			expect.equal(reason, "NoGift")
			local gifts = RewardRules.gifts(data, played)
			expect.equal(gifts[1], "Ready")
			expect.equal(gifts[2], "Claimed")
			expect.equal(gifts[3], "Locked")
			expect.equal(RewardRules.giftsLocked(data, played), 10)
		end)

		it("counts play across sessions of a day, and starts again on the first session of a new day", function()
			local data = newData()
			local since = RewardRules.startSession(data, START)
			RewardRules.bankPlaytime(data, since, START + 7 * 60)
			RewardRules.claimGift(data, 1, RewardRules.played(data, nil, START + 7 * 60))
			-- Back later that day: the 7 minutes still count.
			since = RewardRules.startSession(data, START + 3 * 3600)
			expect.equal(RewardRules.played(data, since, START + 3 * 3600 + 180), 600)
			expect.equal(RewardRules.giftClaimed(data, 1), true)
			-- Playing past midnight carries on; it is the next session that starts again.
			local lateStart = START + DAY - 3600 - 300
			since = RewardRules.startSession(data, lateStart)
			expect.equal(RewardRules.played(data, since, lateStart + 600), 1020, "still counting after midnight")
			RewardRules.bankPlaytime(data, since, lateStart + 600)
			since = RewardRules.startSession(data, START + DAY)
			expect.equal(RewardRules.played(data, since, START + DAY), 0)
			expect.equal(RewardRules.giftClaimed(data, 1), false, "new gifts on a new day")
		end)

		it("unlocks the next gift, or every gift, when bought", function()
			local data = newData()
			local since = RewardRules.startSession(data, START)
			local now = START + 6 * 60
			expect.equal(RewardRules.unlockGifts(data, RewardRules.played(data, since, now), "Next"), 1)
			local played = RewardRules.played(data, since, now)
			expect.equal(played, 600, "counted as played up to gift 2")
			expect.equal(RewardRules.giftsReady(data, played), 2)
			expect.equal(RewardRules.unlockGifts(data, played, "All"), 10)
			played = RewardRules.played(data, since, now)
			expect.equal(RewardRules.giftsLocked(data, played), 0)
			expect.equal(RewardRules.nextGiftIn(data, played), nil)
			expect.equal(RewardRules.unlockGifts(data, played, "Next"), 0, "nothing left to unlock")
		end)
	end)

	describe("Rewards: the Lucky Wheel", function()
		it("gives one free spin a day, then uses spins bought or won", function()
			local data = newData()
			expect.equal(RewardRules.freeSpins(data, START), 1)
			expect.equal(RewardRules.spin(data, START, 0), 1)
			expect.equal(RewardRules.freeSpins(data, START), 0)
			local slice, reason = RewardRules.spin(data, START + 10, 0)
			expect.equal(slice, nil)
			expect.equal(reason, "NoSpins")
			RewardRules.addSpins(data, 2)
			expect.equal(RewardRules.spin(data, START + 20, 0.999), #Rewards.WHEEL)
			expect.equal(RewardRules.spins(data), 1)
			-- A new day's free spin is used before the ones held.
			RewardRules.spin(data, START + DAY, 0.5)
			expect.equal(RewardRules.spins(data), 1)
			local state = RewardRules.state(data, nil, START + DAY)
			expect.equal(state.wheel.free, 0)
			expect.equal(state.wheel.spins, 1)
		end)
	end)

	describe("Rewards: boosts", function()
		it("keeps a timer for each multiplier, adds time to a running one, and counts the strongest", function()
			local data = newData()
			expect.equal(RewardRules.boost(data, "Money", START), 1)
			RewardRules.addBoost(data, "Money", 2, 300, START)
			RewardRules.addBoost(data, "Money", 2, 300, START + 100)
			local multiplier, endsAt = RewardRules.boost(data, "Money", START + 100)
			expect.equal(multiplier, 2)
			expect.equal(endsAt, START + 600, "time on top")
			RewardRules.addBoost(data, "Money", 3, 60, START + 100)
			expect.equal(RewardRules.boost(data, "Money", START + 120), 3, "the strongest counts")
			expect.equal(RewardRules.boost(data, "Money", START + 200), 2, "then the next strongest")
			expect.equal(RewardRules.boost(data, "Training", START + 200), 1, "each kind apart")
			expect.equal(#RewardRules.activeBoosts(data, START + 200), 1)
			expect.equal(RewardRules.pruneBoosts(data, START + 200), true)
			expect.equal(#data.Boosts, 1)
			expect.equal(RewardRules.boost(data, "Money", START + 600), 1, "over")
		end)

		it("stops boosts while the player is away and carries on when they come back", function()
			local data = newData()
			RewardRules.addBoost(data, "Training", 2, 600, START)
			RewardRules.pauseBoosts(data, START + 200)
			expect.equal(RewardRules.boost(data, "Training", START + 300), 1, "paused")
			expect.equal(data.Boosts[1].left, 400)
			RewardRules.resumeBoosts(data, START + 5000)
			local multiplier, endsAt = RewardRules.boost(data, "Training", START + 5000)
			expect.equal(multiplier, 2)
			expect.equal(endsAt, START + 5400)
		end)

		it("makes each training rep count the Training boost's times more", function()
			local data = newData()
			local plain = Training.gainPerRep(data)
			expect.equal(Training.gainPerRep(data, false, 2), plain * 2)
			expect.equal(Training.gainPerRep(data, true, 2), plain * 4, "on top of the 2x bubble")
			expect.equal(Training.addRep(data, false, 2), plain * 2)
		end)

		it("grows eggs faster under the Hatch boost, banking what it gave when it ends", function()
			local data = newData()
			local egg = { uid = "e1", placedAt = START, bonus = 0, zone = 1, rarity = "Common", kg = 1 }
			data.Hatching = { egg }
			expect.equal(HatchMath.speedBonus(egg, START + 100), 0, "no boost yet")
			RewardRules.addBoost(data, "Hatch", 2, 300, START + 100)
			expect.equal(RewardRules.syncHatch(data, START + 100), true)
			expect.equal(egg.speed.rate, 2)
			expect.equal(egg.speed.to, START + 400)
			expect.equal(RewardRules.syncHatch(data, START + 150), false, "nothing changed")
			expect.equal(HatchMath.speedBonus(egg, START + 250), 150)
			expect.equal(HatchMath.speedBonus(egg, START + 1000), 300, "only while the boost runs")
			-- More time for the boost: what it gave so far is banked, and the egg goes on at the new end.
			RewardRules.addBoost(data, "Hatch", 2, 300, START + 250)
			expect.equal(RewardRules.syncHatch(data, START + 250), true)
			expect.equal(egg.bonus, 150)
			expect.equal(egg.speed.from, START + 250)
			expect.equal(egg.speed.to, START + 700)
			-- It ends: everything it gave is in the bonus, counted once.
			RewardRules.pruneBoosts(data, START + 800)
			expect.equal(RewardRules.syncHatch(data, START + 800), true)
			expect.equal(egg.speed, nil)
			expect.equal(egg.bonus, 600)
			local plain = { placedAt = START, bonus = 600, zone = 1, rarity = "Common", kg = 1 }
			expect.near(HatchMath.timeLeft(egg, START + 800), HatchMath.timeLeft(plain, START + 800), 1e-9)
		end)

		it("counts the Hatch boost only from when an egg was put down", function()
			local egg = {
				placedAt = START + 100,
				bonus = 0,
				rarity = "Common",
				speed = { rate = 3, from = START, to = START + 300 },
			}
			expect.equal(HatchMath.speedBonus(egg, START + 50), 0, "not down yet")
			expect.equal(HatchMath.speedBonus(egg, START + 200), 200, "twice the extra for 100 seconds")
			expect.equal(HatchMath.speedBonus(egg, START + 900), 400)
		end)
	end)

	describe("Rewards: paying out", function()
		it("pays income, boosts, revives, spins and server luck", function()
			local data = newData()
			-- Day 7: income, x4 server luck and spins.
			local payout = RewardRules.pay(data, Rewards.DAILY[7].prizes, context(START, 50))
			expect.equal(payout.dollars, 50 * 15 * 60)
			expect.equal(data.Dollars, 50 * 15 * 60)
			expect.equal(RewardRules.spins(data), 2)
			expect.equal(#payout.luck, 1)
			expect.equal(payout.luck[1].multiplier, 4)
			-- Day 5: boosts.
			payout = RewardRules.pay(data, Rewards.DAILY[5].prizes, context(START))
			expect.equal(payout.boosts, true)
			expect.equal(RewardRules.boost(data, "Training", START + 10), 2)
			expect.equal(RewardRules.boost(data, "Money", START + 10), 2)
			expect.equal(#payout.luck, 0)
			-- Day 4: a revive and a spin.
			payout = RewardRules.pay(data, Rewards.DAILY[4].prizes, context(START))
			expect.equal(data.Revives, 1)
			expect.equal(payout.revives, 1)
			expect.equal(RewardRules.spins(data), 3, "one more spin")
		end)

		it("pays a little income even with an empty pen", function()
			expect.equal(RewardRules.incomeAmount(0, 5), Rewards.MIN_INCOME * 300)
			expect.equal(RewardRules.incomeAmount(10.5, 2), 1260)
		end)

		it("gives the drake's egg as a Prehistoric egg, whatever zone the player reached, to hatch", function()
			local prehistoric = #Zones.List
			expect.equal(Zones.List[prehistoric].key, "Prehistoric")
			expect.equal(Rewards.WHEEL_PET.zone, "Prehistoric")
			expect.equal(RewardRules.wheelPetZone(), prehistoric)
			local data = newData()
			table.insert(data.Pets, { uid = "p1", kind = "Fox", zone = 3, rarity = "Common", variant = "Normal" })
			local payout = RewardRules.pay(data, { { kind = "Egg" } }, context(START))
			local egg = payout.egg
			expect.truthy(egg, "won the egg")
			expect.equal(#data.Pets, 1, "no pet until it hatches")
			expect.equal(data.Eggs[#data.Eggs], egg)
			expect.equal(egg.kind, Rewards.WHEEL_PET.egg)
			expect.equal(egg.rarity, "Eternal")
			expect.equal(egg.zone, prehistoric, "Prehistoric, though the player only has a pet from zone 3")
			expect.equal(egg.claimedAt, START)
			expect.equal(egg.variant, nil, "not a magma egg outside Magma Rain")
			expect.truthy(typeof(egg.kg) == "number" and egg.kg > 0, "has a weight")
			-- It stays itself in a zone with no Eternal eggs of its own.
			expect.equal(Hatchery.eggKindOf(egg), Rewards.WHEEL_PET.egg)

			-- Put down in the pen, it grows like an Eternal egg of its zone, then hatches the drake.
			local placed = Hatchery.place(data, egg.uid, 0, 0, START)
			expect.truthy(placed, "put down in the pen")
			expect.equal(placed.kind, Rewards.WHEEL_PET.egg)
			local grows = HatchMath.hatchTime(prehistoric, "Eternal", egg.kg)
			expect.equal(HatchMath.timeLeft(placed, START), grows)
			expect.equal(Hatchery.open(data, egg.uid, START + 1, "pet1", 0.99), nil, "still growing")
			local pet = Hatchery.open(data, egg.uid, START + grows + 1, "pet1", 0.99)
			expect.truthy(pet, "hatched")
			expect.equal(pet.kind, Rewards.WHEEL_PET.kind)
			expect.equal(pet.egg, Rewards.WHEEL_PET.egg)
			expect.equal(pet.rarity, "Eternal")
			expect.equal(pet.zone, prehistoric)
			expect.equal(pet.kg, egg.kg, "as heavy as its egg")
			expect.equal(pet.variant, "Normal")
		end)

		it("rolls the drake egg's weight, like a runway egg's", function()
			local light, heavy = newData(), newData()
			local function weighing(roll)
				local ctx = context(START)
				ctx.random = function()
					return roll
				end
				return ctx
			end
			local a = RewardRules.pay(light, { { kind = "Egg" } }, weighing(0.01)).egg
			local b = RewardRules.pay(heavy, { { kind = "Egg" } }, weighing(0.99)).egg
			expect.truthy(a.kg < b.kg, `{a.kg} < {b.kg}`)
		end)

		it("makes the drake's egg a magma egg 5% of the time, only during Magma Rain", function()
			local function won(magma: boolean, roll: number)
				local data = newData()
				local ctx = context(START)
				ctx.magma = magma
				local calls = 0
				ctx.random = function()
					calls += 1
					-- The first roll is its weight, the second whether it is a magma egg.
					return if calls == 1 then 0.5 else roll
				end
				return RewardRules.pay(data, { { kind = "Egg" } }, ctx).egg
			end
			expect.equal(won(true, 0.01).variant, "Molten", "a low roll during Magma Rain")
			expect.equal(won(true, 0.049).variant, "Molten")
			expect.equal(won(true, 0.051).variant, nil, "5% only")
			expect.equal(won(false, 0.01).variant, nil, "never outside Magma Rain")

			-- A magma egg hatches a Molten drake.
			local data = newData()
			local egg = RewardRules.giveWheelEgg(data, 2000, true, START, "egg1")
			expect.equal(egg.variant, "Molten")
			expect.equal(egg.kg, 2000)
			Hatchery.place(data, egg.uid, 0, 0, START)
			local pet = Hatchery.open(data, egg.uid, START + 10 * DAY, "pet1", 0.5)
			expect.equal(pet.kind, Rewards.WHEEL_PET.kind)
			expect.equal(pet.variant, "Molten")
		end)
	end)
end
