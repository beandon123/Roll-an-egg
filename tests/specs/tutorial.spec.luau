--!nocheck
-- Tests for the tutorial for new players (decided 3 Dec 2026; Config/Tutorial): its lines and numbers, who gets it and
-- which step they are on (Logic/Tutorial), the starter egg on the runway (Logic/RunwaySim) and in the pen
-- (Logic/Hatchery).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggSpec = harness.load("src/shared/EggSpec")
	local HatchMath = harness.load("src/shared/HatchMath")
	local Hatchery = harness.load("src/server/Logic/Hatchery")
	local Runway = harness.load("src/shared/Runway")
	local RunwaySim = harness.load("src/server/Logic/RunwaySim")
	local Tutorial = harness.load("src/server/Logic/Tutorial")
	local TutorialConfig = harness.load("src/shared/Config/Tutorial")
	local Tuning = harness.load("src/shared/Config/Tuning")

	local ALICE, BOB = 101, 202

	-- A runway with no obstacles (as in the runway tests).
	local CLEAR_RUNWAY = {
		planPath = function(lane, fromZ)
			return { lane = lane, fromZ = fromZ, moves = {} }
		end,
		lateralAt = function(path)
			return path.lane
		end,
		clearLane = function(_, x)
			return x
		end,
		get = function()
			return nil
		end,
		activeAround = function()
			return true
		end,
		hitAt = function()
			return nil
		end,
		touching = function()
			return {}
		end,
	}

	-- A sim with no lineup and no drops, on a runway without obstacles, its random numbers always 0.5.
	local function newSim()
		local sim = RunwaySim.new(function()
			return 0.5
		end, CLEAR_RUNWAY)
		sim.lineup = {}
		sim.nextWildAt = {}
		for zoneId = 1, Runway.ZONE_COUNT do
			sim.nextWildAt[zoneId] = math.huge
		end
		sim.startEggGap = math.huge
		return sim
	end

	local function eventsOfType(events, eventType)
		local found = {}
		for _, event in events do
			if event.type == eventType then
				table.insert(found, event)
			end
		end
		return found
	end

	local function firstOfType(events, eventType)
		return eventsOfType(events, eventType)[1]
	end

	local function newData()
		return {
			Tutorial = "",
			Eggs = {},
			Hatching = {},
			Pets = {},
			PenLevel = 1,
			Dollars = 0,
			Mount = "",
			Stats = { EggsClaimed = 0 },
		}
	end

	-- A moment well inside the open part of a cycle (as in the hatchery tests).
	local OPEN = 180 * 500 + 30

	describe("Tutorial: its lines and numbers", function()
		it("has a few short lines for every step, no guide's name in them, and a ready starter egg", function()
			local longestControls = 0
			for _, text in TutorialConfig.CONTROLS do
				longestControls = math.max(longestControls, #text)
			end
			for _, step in TutorialConfig.STEPS do
				local lines = TutorialConfig.LINES[step]
				expect.truthy(lines and #lines >= 1, step)
				for _, line in lines do
					-- One line in the bubble, even with the longest words filled in.
					local filled = line:gsub("{controls}", string.rep("x", longestControls))
						:gsub("{click}", "click")
						:gsub("{pet}", "Squirrel")
					expect.truthy(#filled <= 72, `"{line}" is too long`)
				end
			end
			for _, extra in { "Retry", "Closed" } do
				expect.truthy(#TutorialConfig.LINES[extra] >= 1, extra)
			end
			-- Pip the guide was taken out (decided 4 Dec 2026): nobody says "me" or "I'm" any more.
			for name, lines in TutorialConfig.LINES do
				for _, line in lines do
					expect.falsy(line:find("Pip"), `{name}: "{line}"`)
					expect.falsy(line:find("%f[%a][Mm]e%f[%A]"), `{name}: "{line}"`)
					expect.falsy(line:find("I'm"), `{name}: "{line}"`)
				end
			end
			local jump = TutorialConfig.LINES.Jump
			expect.truthy(jump[#jump]:find("GO"), "the Jump step ends by sending them off")

			-- A Forest Common egg there is to catch, slower than the Forest's other Common eggs.
			expect.truthy(EggSpec.pickEgg(TutorialConfig.STARTER_ZONE, TutorialConfig.STARTER_RARITY, 0))
			local spec =
				EggSpec.get(TutorialConfig.STARTER_ZONE, TutorialConfig.STARTER_RARITY, TutorialConfig.STARTER_KG)
			expect.truthy(TutorialConfig.STARTER_SPEED < spec.rollSpeed, "slower")
			expect.truthy(
				TutorialConfig.GROW_TIME
					<= HatchMath.hatchTime(
						TutorialConfig.STARTER_ZONE,
						TutorialConfig.STARTER_RARITY,
						TutorialConfig.STARTER_KG
					),
				"no slower"
			)
			expect.truthy(TutorialConfig.STAMINA_FLOOR > 0 and TutorialConfig.STAMINA_FLOOR < 1)
		end)

		it("only changes the starter egg's speed", function()
			local spec = EggSpec.get(1, "Common", TutorialConfig.STARTER_KG)
			local starter = EggSpec.forStarter(spec)
			expect.equal(starter.rollSpeed, TutorialConfig.STARTER_SPEED)
			for key, value in spec do
				if key ~= "rollSpeed" then
					expect.equal(starter[key], value, key)
				end
			end
			expect.truthy(spec.rollSpeed ~= TutorialConfig.STARTER_SPEED, "the original is left as it was")
		end)
	end)

	describe("Tutorial: who gets it", function()
		it("starts for brand-new players only, so players who were already playing never see it", function()
			local data = newData()
			expect.equal(Tutorial.onLoad(data), TutorialConfig.STARTED)
			expect.equal(data.Tutorial, TutorialConfig.STARTED)

			for _, setUp in
				{
					function(old)
						table.insert(old.Pets, { uid = "p", kind = "Squirrel" })
					end,
					function(old)
						table.insert(old.Eggs, { uid = "e" })
					end,
					function(old)
						table.insert(old.Hatching, { uid = "h" })
					end,
					function(old)
						old.Stats.EggsClaimed = 3
					end,
					function(old)
						-- A save from before the tutorial, with no Tutorial at all.
						old.Tutorial = nil
						table.insert(old.Pets, { uid = "p", kind = "Squirrel" })
					end,
				}
			do
				local old = newData()
				setUp(old)
				expect.equal(Tutorial.onLoad(old), TutorialConfig.DONE)
			end
		end)

		it("keeps how far a player got", function()
			for _, status in { TutorialConfig.STARTED, TutorialConfig.CAUGHT, TutorialConfig.DONE } do
				local data = newData()
				data.Tutorial = status
				table.insert(data.Pets, { uid = "p", kind = "Squirrel" })
				expect.equal(Tutorial.onLoad(data), status)
			end
		end)
	end)

	describe("Tutorial: the steps", function()
		it("goes Jump, then Ride on an egg, before the catch", function()
			expect.equal(Tutorial.beforeCatch(false), "Jump")
			expect.equal(Tutorial.beforeCatch(true), "Ride")
			expect.equal(TutorialConfig.STEPS[1], "Jump", "they start on the START ZONE")
			-- The START ZONE is just before the runway (z = 0), across the middle of its mouth.
			expect.truthy(TutorialConfig.START_SPOT.z < 0 and TutorialConfig.START_SPOT.z > -20)
			expect.equal(TutorialConfig.START_SPOT.x, 0)
		end)

		it("looks again at a save from the day the tutorial began at the pen", function()
			-- Saved as "Pen" before the catch on 3 Dec 2026: still new, so it starts again.
			local data = newData()
			data.Tutorial = "Pen"
			expect.equal(Tutorial.onLoad(data), TutorialConfig.STARTED)
		end)

		it("follows the starter egg after the catch: Plant, Grow, Open, then Pet", function()
			local data = newData()
			table.insert(data.Eggs, { uid = "starter", zone = 1, rarity = "Common", kind = "Leafy", starter = true })
			expect.equal((Tutorial.afterCatch(data, OPEN)), "Plant")

			local entry = Hatchery.place(data, "starter", 20, 0, OPEN)
			local step, growing = Tutorial.afterCatch(data, OPEN + 1)
			expect.equal(step, "Grow")
			expect.equal(growing, entry)
			expect.near(Tutorial.readyAt(entry, OPEN + 1), OPEN + TutorialConfig.GROW_TIME)
			expect.equal((Tutorial.afterCatch(data, OPEN + TutorialConfig.GROW_TIME)), "Open")

			Hatchery.open(data, "starter", OPEN + TutorialConfig.GROW_TIME, "pet-1", 0.5)
			expect.equal((Tutorial.afterCatch(data, OPEN + TutorialConfig.GROW_TIME)), "Pet")
		end)

		it("looks for the starter egg first, and counts another egg they caught instead", function()
			-- The starter egg in the inventory beats a pet they somehow have already.
			local data = newData()
			table.insert(data.Pets, { uid = "p", kind = "Squirrel" })
			table.insert(data.Eggs, { uid = "starter", zone = 1, rarity = "Common", kind = "Leafy", starter = true })
			expect.equal((Tutorial.afterCatch(data, OPEN)), "Plant")

			-- Another egg caught instead of the starter egg leads them through just the same.
			local other = newData()
			table.insert(other.Eggs, { uid = "other", zone = 1, rarity = "Rare", kind = "Toadstool" })
			expect.equal((Tutorial.afterCatch(other, OPEN)), "Plant")
			Hatchery.place(other, "other", 20, 0, OPEN)
			expect.equal((Tutorial.afterCatch(other, OPEN + 1)), "Grow")
			expect.equal(
				(Tutorial.afterCatch(other, OPEN + HatchMath.hatchTime(1, "Rare", other.Hatching[1].kg))),
				"Open"
			)

			-- Once they have a pet and no starter egg, it is done; and with nothing at all (sold), too.
			local done = newData()
			table.insert(done.Pets, { uid = "p", kind = "Squirrel" })
			table.insert(done.Eggs, { uid = "other", zone = 1, rarity = "Rare", kind = "Toadstool" })
			expect.equal((Tutorial.afterCatch(done, OPEN)), "Pet")
			expect.equal((Tutorial.afterCatch(newData(), OPEN)), "Pet")
		end)
	end)

	describe("Tutorial: the starter egg in the pen", function()
		it("grows in a few seconds and always hatches a plain pet", function()
			local data = newData()
			-- Both heavy eggs: a plain one grows slower for its weight, the starter egg still in GROW_TIME.
			table.insert(
				data.Eggs,
				{ uid = "starter", zone = 1, rarity = "Common", kind = "Leafy", kg = 1_000_000, starter = true }
			)
			table.insert(data.Eggs, { uid = "plain", zone = 1, rarity = "Common", kind = "Leafy", kg = 1_000_000 })
			local entry = Hatchery.place(data, "starter", 20, 0, OPEN)
			expect.equal(entry.starter, true)
			local plain = Hatchery.place(data, "plain", 40, 0, OPEN)
			expect.equal(plain.starter, nil)
			expect.near(HatchMath.timeLeft(entry, OPEN), TutorialConfig.GROW_TIME)
			expect.near(HatchMath.timeLeft(plain, OPEN), HatchMath.hatchTime(1, "Common", plain.kg))
			expect.equal(#Hatchery.ready(data, OPEN + TutorialConfig.GROW_TIME - 0.1), 0)
			expect.equal(#Hatchery.ready(data, OPEN + TutorialConfig.GROW_TIME), 1)
			expect.truthy(HatchMath.hatchTime(1, "Common", plain.kg) > TutorialConfig.GROW_TIME, "the plain one later")

			-- A roll of 0 is the rarest mutation for any other egg; never for the starter egg.
			local pet = Hatchery.open(data, "starter", OPEN + TutorialConfig.GROW_TIME, "pet-1", 0)
			expect.equal(pet.variant, "Normal")
			expect.equal(pet.kind, "Squirrel")
			local other = Hatchery.open(data, "plain", OPEN + HatchMath.hatchTime(1, "Common", plain.kg), "pet-2", 0)
			expect.truthy(other.variant ~= "Normal", "the roll counts for other eggs")
		end)
	end)

	describe("Tutorial: the starter egg on the runway", function()
		it("waits ahead of the Forest's eggs in the middle of the runway, for its player only", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, Tuning.BASE_AGILITY, 0)
			sim:addRider(BOB, 100, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 10)
			expect.truthy(egg)
			expect.equal(egg.zone, TutorialConfig.STARTER_ZONE)
			expect.equal(egg.rarity, TutorialConfig.STARTER_RARITY)
			expect.equal(egg.starterFor, ALICE)
			expect.equal(egg.spec.rollSpeed, TutorialConfig.STARTER_SPEED)
			local spec = EggSpec.get(1, "Common", TutorialConfig.STARTER_KG)
			expect.near(egg.startZ, spec.startZ + TutorialConfig.STARTER_AHEAD)
			local spawned = firstOfType(sim:takeEvents(), "EggSpawned")
			expect.equal(spawned.egg.starter, ALICE, "every device knows whose it is")

			-- It waits where it is.
			expect.truthy(sim:isWaiting(egg, 500))
			local x, _, z = sim:eggCenter(egg, 500)
			expect.near(z, egg.startZ)
			expect.near(x, Runway.worldX(0, z))

			-- Nobody else can get on it, wherever they are.
			local ok, reason = sim:requestMount(BOB, egg.id, 20, true)
			expect.falsy(ok)
			expect.equal(reason, "NotYours")
			ok, reason = sim:requestMount(BOB, egg.id, 21, false)
			expect.equal(reason, "NotYours")

			-- A new one for the same player replaces it.
			local again = sim:addStarterEgg(ALICE, 30)
			expect.falsy(sim:getEgg(egg.id), "the old one went")
			expect.truthy(sim:getEgg(again.id))
		end)

		it("sets off when its player leaps, and goes back to wait if they miss it", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 0)
			sim:takeEvents()
			expect.falsy(sim:resetStarterEgg(egg.id, 5), "already waiting")
			expect.truthy(sim:startStarterEgg(egg.id, 5))
			local restarted = firstOfType(sim:takeEvents(), "EggRestarted")
			expect.equal(restarted.id, egg.id)
			expect.equal(restarted.spawnTime, 5)
			expect.falsy(sim:isWaiting(egg, 5))
			local _, _, z = sim:eggCenter(egg, 7)
			expect.near(z, egg.startZ + TutorialConfig.STARTER_SPEED * 2)
			expect.falsy(sim:startStarterEgg(egg.id, 6), "already rolling")

			-- Missed: back where it waits.
			expect.truthy(sim:resetStarterEgg(egg.id, 8))
			restarted = firstOfType(sim:takeEvents(), "EggRestarted")
			expect.truthy(restarted.spawnTime > 8 + 60)
			expect.equal(restarted.lateral, 0)
			expect.truthy(sim:isWaiting(egg, 9))
			_, _, z = sim:eggCenter(egg, 9)
			expect.near(z, egg.startZ)
		end)

		it("sets off at once if its player lands on it while it waits", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 0)
			expect.truthy((sim:requestMount(ALICE, egg.id, 3, true)))
			expect.equal(egg.spawnTime, 3)
			expect.falsy(sim:resetStarterEgg(egg.id, 4), "not while ridden")
			expect.falsy(sim:removeStarterEgg(egg.id), "not while ridden")
		end)

		it(
			"gives a ride that can't fail: stamina stops short of running out, and bumps can't throw them off",
			function()
				-- Max Stamina too low for a Forest Common egg: on any other egg, she would be thrown off.
				local sim = newSim()
				local spec = EggSpec.get(1, "Common", TutorialConfig.STARTER_KG)
				local max = spec.requirement * 0.5
				expect.truthy(spec.drain * spec.claimTime > max, "too little for a usual ride")
				sim:addRider(ALICE, max, Tuning.BASE_AGILITY, 0)
				local egg = sim:addStarterEgg(ALICE, 0)
				sim:takeEvents()
				expect.truthy((sim:requestMount(ALICE, egg.id, 1, true)))
				local floor = max * TutorialConfig.STAMINA_FLOOR
				local started = firstOfType(sim:takeEvents(), "RideStarted")
				expect.near(started.drain, (max - floor) / spec.claimTime)

				-- Crashes on the way: each costs stamina, never below the floor, and the rest of the ride drains less.
				local rider = sim:getRider(ALICE)
				for _, at in { 2, 2.5, 3, 3.5 } do
					sim:step(at)
					sim:_payForHit(rider, egg, "Crash", at)
					expect.truthy(sim:getStamina(ALICE, at) >= floor - 1e-6, "above the floor")
				end
				local claimAt = 1 + spec.claimTime
				-- Slowed by the crashes, but the claim is time on the egg, not distance.
				for at = 4, claimAt + 0.5, 0.25 do
					sim:step(at)
					expect.truthy(sim:getStamina(ALICE, at) >= floor - 1e-6, `above the floor at {at}`)
				end
				local events = sim:takeEvents()
				expect.equal(#eventsOfType(events, "RideEnded"), 0, "never thrown off")
				local claimed = firstOfType(events, "Claimed")
				expect.truthy(claimed, "caught")
				expect.equal(claimed.starter, true)
				expect.equal(claimed.rider, ALICE)
			end
		)

		it("takes no more than a usual ride when the player has plenty of stamina", function()
			local sim = newSim()
			sim:addRider(ALICE, 1000, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 0)
			sim:takeEvents()
			sim:requestMount(ALICE, egg.id, 1, true)
			expect.near(firstOfType(sim:takeEvents(), "RideStarted").drain, egg.spec.drain)
		end)

		it("bounces off the edge at a gap in the banks instead of going over", function()
			local gap
			for _, each in Runway.wallGaps(1) do
				if each.side == 1 then
					gap = each
					break
				end
			end
			expect.truthy(gap, "the Forest has a gap")
			local sim = newSim()
			sim:addRider(ALICE, 1e6, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 0)
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:takeEvents()
			local middle = (gap.startZ + gap.endZ) / 2
			local at = 1 + (middle - egg.startZ) / egg.spec.rollSpeed
			egg.drive.lateral = Runway.maxLateral(egg.spec.halfLength, middle, 1) - 2
			expect.truthy(sim:reportEdge(ALICE, at))
			local events = sim:takeEvents()
			expect.equal(#eventsOfType(events, "RideEnded"), 0, "still on")
			expect.truthy(firstOfType(events, "EdgeHit"), "bounced")
			expect.equal(sim:getRider(ALICE).eggId, egg.id)
		end)

		it("is left alone by meteors", function()
			local sim = newSim()
			sim:addRider(ALICE, 1e6, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 0)
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:takeEvents()
			local _, _, z = sim:eggCenter(egg, 2)
			sim:_meteorLands({ lateral = egg.lateral, z = z, radius = 20 }, 2)
			expect.equal(#eventsOfType(sim:takeEvents(), "RideEnded"), 0, "not knocked off")
			expect.equal(sim:getRider(ALICE).eggId, egg.id)
		end)

		it("goes when the tutorial is over, and never comes back by itself", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, Tuning.BASE_AGILITY, 0)
			local egg = sim:addStarterEgg(ALICE, 0)
			sim:takeEvents()
			expect.truthy(sim:removeStarterEgg(egg.id))
			expect.falsy(sim:getEgg(egg.id))
			expect.equal(firstOfType(sim:takeEvents(), "EggRemoved").id, egg.id)
			for at = 1, 120, 5 do
				sim:step(at)
			end
			expect.equal(#eventsOfType(sim:takeEvents(), "EggSpawned"), 0, "no new egg in its place")
			expect.falsy(sim:removeStarterEgg(egg.id), "already gone")
		end)
	end)
end
