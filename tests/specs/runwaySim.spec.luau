--!nocheck
-- Tests for the runway rules: the egg lineup, riding, stamina, claiming, obstacles, cracking, the banks, the endless
-- last zone, closures.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local RunwaySim = harness.load("src/server/Logic/RunwaySim")
	local EggSpec = harness.load("src/shared/EggSpec")
	local Obstacles = harness.load("src/shared/Obstacles")
	local Runway = harness.load("src/shared/Runway")
	local Tuning = harness.load("src/shared/Config/Tuning")
	local Weight = harness.load("src/shared/Weight")
	local Zones = harness.load("src/shared/Config/Zones")

	local ALICE, BOB = 101, 202

	-- Runs `test` under the rule from before 2 Dec 2026 (Config/Obstacles.RIDERLESS_PASS_THROUGH off): eggs without a
	-- rider steer round obstacles, and those heavy enough to trample knock them flat.
	local function withSteering(test)
		return function()
			Obstacles.Config.RIDERLESS_PASS_THROUGH = false
			local ok, problem = pcall(test)
			Obstacles.Config.RIDERLESS_PASS_THROUGH = true
			if not ok then
				error(problem, 0)
			end
		end
	end

	-- A runway with no obstacles, for tests about everything else.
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

	local function half()
		return 0.5
	end

	-- A sim whose random numbers are always 0.5, on a runway without obstacles: eggs land on the centre line and
	-- drops are predictable.
	local function newSim()
		return RunwaySim.new(half, CLEAR_RUNWAY)
	end

	-- The same, with the real obstacles.
	local function newSimWithObstacles()
		return RunwaySim.new(half)
	end

	-- Stops mid-cycle drops in every zone.
	local function noMidCycle(sim)
		sim.nextWildAt = {}
		for zoneId = 1, Runway.ZONE_COUNT do
			sim.nextWildAt[zoneId] = math.huge
		end
	end

	-- The zones with eggs (a new zone can stand on the runway before its creatures are chosen).
	local function zonesWithEggs(): number
		local count = 0
		for zoneId = 1, Runway.ZONE_COUNT do
			if EggSpec.lineupSize(zoneId) > 0 then
				count += 1
			end
		end
		return count
	end

	-- Stops the sunrise lineup and mid-cycle drops, for tests that place their own eggs.
	local function quiet(sim)
		sim.lineup = {}
		noMidCycle(sim)
		return sim
	end

	-- Stops mid-cycle drops and the extra eggs that keep every zone's start stocked, for tests about the lineup's own
	-- laps.
	local function lapsOnly(sim)
		noMidCycle(sim)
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

	describe("RunwaySim: the egg lineup", function()
		it("rolls a lineup for every zone at sunrise and sends it out a few seconds apart", function()
			local sim = lapsOnly(newSim())
			sim:step(0)
			local events = sim:takeEvents()
			local rolled = firstOfType(events, "LineupRolled")
			-- One egg for every LINEUP_EGG_SPACING studs of zone: more in the longer zones.
			local total, longest = 0, 0
			for zoneId = 1, Runway.ZONE_COUNT do
				local size = EggSpec.lineupSize(zoneId)
				local hasEggs = #Zones.List[zoneId].eggs > 0
				expect.equal(
					size,
					if hasEggs then math.round(Runway.zoneLength(zoneId) / Tuning.LINEUP_EGG_SPACING) else 0,
					"zone " .. zoneId
				)
				total += size
				longest = math.max(longest, (size - 1) * EggSpec.lineupGap(zoneId))
				-- Out within a lap, a few seconds apart.
				expect.truthy(EggSpec.lineupGap(zoneId) <= Tuning.LINEUP_LAUNCH_GAP, "gap")
			end
			-- One egg every 62.5 studs: 13 in the Forest (800 studs long since 25 Nov 2026), 48 in the Prehistoric zone
			-- (3,000).
			expect.equal(EggSpec.lineupSize(1), 13)
			expect.equal(EggSpec.lineupSize(Runway.ZONE_COUNT), 48)
			expect.equal(#rolled.eggs, total)
			-- The first egg of every zone (with eggs) leaves straight away.
			expect.equal(#eventsOfType(events, "EggSpawned"), zonesWithEggs())

			for second = 1, math.ceil(longest) + 1 do
				sim:step(second)
			end
			local perZone = {}
			for _, egg in sim.eggs do
				perZone[egg.zone] = (perZone[egg.zone] or 0) + 1
				expect.falsy(egg.wild)
			end
			for zoneId = 1, Runway.ZONE_COUNT do
				expect.equal(perZone[zoneId] or 0, EggSpec.lineupSize(zoneId), "zone " .. zoneId)
			end
		end)

		it(
			"fades a riderless egg a quarter of the way into the next zone and starts it at the zone's start again",
			function()
				local sim = lapsOnly(newSim())
				sim:step(0)
				local first
				for _, egg in sim.eggs do
					if egg.zone == 1 then
						first = egg
					end
				end
				-- Random numbers of 0.5 roll Forest Common eggs, which roll from the start of the zone to a quarter of
				-- the way into the Desert.
				expect.equal(first.rarity, "Common")
				expect.equal(first.fadeZ, Runway.fadeZ(1))
				local lapTime = (Runway.fadeZ(1) - first.startZ) / first.spec.rollSpeed
				sim:takeEvents()

				sim:step(lapTime - 0.01)
				expect.truthy(sim:getEgg(first.id))
				sim:step(lapTime)
				local events = sim:takeEvents()
				local faded
				for _, event in eventsOfType(events, "EggRemoved") do
					if event.id == first.id then
						faded = event
					end
				end
				expect.truthy(faded, "faded")
				expect.equal(faded.reason, "Faded")
				local again
				for _, event in eventsOfType(events, "EggSpawned") do
					if event.egg.zone == 1 then
						again = event.egg
					end
				end
				expect.truthy(again, "back at the start of the zone")
				expect.equal(again.kind, first.kind)
				expect.near(again.spawnTime, lapTime)
				local x, _, z = sim:eggCenter(sim:getEgg(again.id), lapTime)
				expect.equal(z, first.spec.startZ)
				-- In the world, on the runway's centre line there (eggs are steered in runway space; the runway winds).
				expect.near(x, Runway.worldX(again.lateral, z))
			end
		)

		it("fades the last zone's eggs a quarter of the way into its first copy (the runway has no end)", function()
			expect.equal(Runway.fadeZ(7), Runway.LENGTH + Runway.zoneLength(7) / 4)
			expect.equal(Runway.fadeZ(6), Runway.zoneStartZ(7) + Runway.zoneLength(7) / 4)
		end)

		it("brings a claimed lineup egg back on its next lap", function()
			local sim = lapsOnly(newSim())
			sim:addRider(ALICE, 1000, 14, 0)
			sim:step(0)
			local first
			for _, egg in sim.eggs do
				if egg.zone == 1 then
					first = egg
				end
			end
			sim:requestMount(ALICE, first.id, 1, true)
			sim:step(6)
			expect.equal(firstOfType(sim:takeEvents(), "Claimed").kind, first.kind)
			-- Alice rolls on for a while on her claimed egg, then gets off, and it disappears.
			sim:requestDismount(ALICE, 20)
			expect.falsy(sim:getEgg(first.id))

			-- (Eggs roll fast enough that some of the lineup is still waiting to set off by then, so look for this
			-- egg's own slot.)
			local function slotFilled()
				for _, egg in sim.eggs do
					if egg.slot == first.slot then
						return true
					end
				end
				return false
			end
			local lapTime = (Runway.fadeZ(1) - first.startZ) / first.spec.rollSpeed
			sim:step(lapTime - 0.01)
			expect.falsy(slotFilled(), "gone until its next lap")
			sim:step(lapTime)
			expect.truthy(slotFilled(), "the claimed egg's slot is back")
		end)

		it("never leaves the start of a zone without an egg for long, so there is always one to jump on", function()
			local sim = newSim()
			noMidCycle(sim)
			local lastAtStart = {}
			local longest = 0
			-- A whole day, a tenth of a second at a time, noting every egg that leaves the start of its zone.
			for tenth = 0, 1700 do
				local now = tenth / 10
				sim:step(now)
				for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
					local egg = event.egg
					if egg.startZ == EggSpec.get(egg.zone, egg.rarity).startZ then
						if lastAtStart[egg.zone] then
							longest = math.max(longest, egg.spawnTime - lastAtStart[egg.zone])
						end
						lastAtStart[egg.zone] = egg.spawnTime
					end
				end
				-- And there is always an egg in the first stretch of every zone (that has eggs).
				if now > Tuning.START_EGG_GAP then
					for zoneId = 1, Runway.ZONE_COUNT do
						if EggSpec.lineupSize(zoneId) == 0 then
							continue
						end
						local near = false
						for _, egg in sim.eggs do
							local _, _, z = sim:eggCenter(egg, now)
							if egg.zone == zoneId and z - Runway.zoneStartZ(zoneId) < 120 then
								near = true
							end
						end
						expect.truthy(near, `zone {zoneId} at {now}s`)
					end
				end
			end
			expect.truthy(longest <= Tuning.START_EGG_GAP + 0.1 + 1e-6, `longest wait at a zone's start: {longest}s`)
		end)

		it("keeps one or two eggs at the start of the first zone at all times (decided 4 Dec 2026)", function()
			expect.equal(Tuning.START_POOL.zone, 1)
			expect.equal(Tuning.START_POOL.max, 2)
			local sim = newSim()
			noMidCycle(sim)
			local fewest, most = math.huge, 0
			-- A whole day, a tenth of a second at a time.
			for tenth = 0, 1700 do
				local now = tenth / 10
				sim:step(now)
				sim:takeEvents()
				if now >= 2 then
					local count = sim:eggsAtStart(1, now)
					fewest = math.min(fewest, count)
					most = math.max(most, count)
				end
			end
			expect.truthy(fewest >= 1, `fewest eggs at the start: {fewest}`)
			expect.truthy(most <= 2, `most eggs at the start: {most}`)
		end)

		it("keeps the lineup's own eggs coming round when it sends one early", function()
			local sim = newSim()
			noMidCycle(sim)
			for second = 0, 170 do
				sim:step(second)
				sim:takeEvents()
			end
			-- Only the lineup's eggs (no mid-cycle eggs), and only the zone's own kinds.
			for _, egg in sim.eggs do
				expect.falsy(egg.wild)
				local found = false
				for _, slot in sim.lineup do
					found = found or (slot.zone == egg.zone and slot.kind == egg.kind)
				end
				expect.truthy(found, egg.kind)
			end
		end)

		it("drops mid-cycle eggs that roll once", function()
			local sim = newSim()
			sim.lineup = {}
			sim:step(0)
			-- With random numbers of 0.5, the first mid-cycle drop comes 30 s in.
			sim:step(Tuning.WILD_DROP_INTERVAL)
			local wild = {}
			for _, egg in sim.eggs do
				expect.truthy(egg.wild)
				wild[egg.zone] = egg
			end
			for zoneId = 1, Runway.ZONE_COUNT do
				if EggSpec.lineupSize(zoneId) > 0 then
					expect.truthy(wild[zoneId], "zone " .. zoneId)
				else
					expect.falsy(wild[zoneId], "no eggs yet in zone " .. zoneId)
				end
			end

			-- It fades at the end of its lap and does not come back.
			local forest = wild[1]
			local fadeAt = Tuning.WILD_DROP_INTERVAL + (forest.fadeZ - forest.startZ) / forest.spec.rollSpeed
			noMidCycle(sim)
			sim:takeEvents()
			sim:step(fadeAt)
			expect.falsy(sim:getEgg(forest.id))
			for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
				expect.truthy(event.egg.zone ~= 1, "no Forest egg replaces it")
			end
		end)

		-- Secret and rarer eggs: their own rolls at sunrise and every RARE_ROLL_INTERVAL seconds by day.
		local function isRare(rarity)
			return Tuning.RARE_EGGS[rarity] ~= nil
		end

		it("never makes a Secret or rarer egg from the ordinary rolls", function()
			-- Random numbers just under 1 pick the rarest rarity the ordinary odds have, in every zone.
			local sim = RunwaySim.new(function()
				return 0.99999
			end, CLEAR_RUNWAY)
			sim:setLuck(4)
			sim:step(0)
			sim:step(Tuning.WILD_DROP_INTERVAL * 2)
			local rolled = firstOfType(sim:takeEvents(), "LineupRolled")
			expect.truthy(#rolled.eggs > 0)
			for _, entry in rolled.eggs do
				expect.falsy(isRare(entry.rarity), entry.rarity)
			end
			for _, egg in sim.eggs do
				expect.falsy(isRare(egg.rarity), egg.rarity)
			end
		end)

		it("rolls a Secret and an Eternal into a zone's lineup at sunrise when their chances come up", function()
			-- Random numbers of 0 make every chance come up (and pick the first egg of each rarity).
			local sim = lapsOnly(RunwaySim.new(function()
				return 0
			end, CLEAR_RUNWAY))
			sim:step(0)
			local rolled = firstOfType(sim:takeEvents(), "LineupRolled")
			local count, rare = {}, {}
			for _, entry in rolled.eggs do
				count[entry.zone] = (count[entry.zone] or 0) + 1
				if isRare(entry.rarity) then
					rare[entry.zone] = rare[entry.zone] or {}
					rare[entry.zone][entry.rarity] = (rare[entry.zone][entry.rarity] or 0) + 1
				end
			end
			for zoneId = 1, Runway.ZONE_COUNT do
				-- The rare eggs take the place of ordinary ones: the lineup is no bigger.
				expect.equal(count[zoneId] or 0, EggSpec.lineupSize(zoneId), "zone " .. zoneId)
				for _, rarity in EggSpec.rareRarities() do
					local got = rare[zoneId] and rare[zoneId][rarity] or 0
					expect.equal(got, if EggSpec.hasRare(zoneId, rarity) then 1 else 0, `zone {zoneId} {rarity}`)
				end
			end
			expect.equal(rare[3].Secret, 1, "the Snow has a Secret (the Yeti)")
			expect.falsy(rare[1], "the Forest has none")
			expect.equal(rare[7].Eternal, 1, "the Prehistoric zone has Eternals")
			-- The lineup holds them as well, lapping all day like the rest.
			local lapping = 0
			for _, slot in sim.lineup do
				if isRare(slot.rarity) then
					lapping += 1
					local spec = EggSpec.get(slot.zone, slot.rarity)
					expect.near(slot.lapTime, (Runway.fadeZ(slot.zone) - spec.startZ) / spec.rollSpeed, 1e-6)
				end
			end
			expect.equal(lapping, 5 + 3, "5 zones with a Secret, 3 with an Eternal")
		end)

		it("rolls no rare eggs at sunrise or by day when the chances do not come up", function()
			local sim = newSim()
			for second = 0, 300 do
				sim:step(second)
			end
			for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
				expect.falsy(isRare(event.egg.rarity), event.egg.rarity)
			end
		end)

		it("rolls for Secret and rarer eggs every 10 seconds by day, until the closing warning", function()
			local sim = quiet(RunwaySim.new(function()
				return 0
			end, CLEAR_RUNWAY))
			local function rareDrops()
				local drops = {}
				for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
					if isRare(event.egg.rarity) then
						expect.truthy(event.wild, "it rolls once")
						expect.truthy(event.announce, "everyone is told")
						table.insert(drops, event.egg)
					end
				end
				return drops
			end
			sim:step(0)
			sim:step(Tuning.RARE_ROLL_INTERVAL - 0.1)
			expect.equal(#rareDrops(), 0, "nothing before the first roll")
			-- With every chance coming up, each zone drops one of each rare rarity it has, all on the same roll.
			sim:step(Tuning.RARE_ROLL_INTERVAL)
			local drops = rareDrops()
			expect.equal(#drops, 5 + 3)
			for _, egg in drops do
				expect.truthy(EggSpec.hasRare(egg.zone, egg.rarity), `zone {egg.zone} {egg.rarity}`)
				expect.equal(egg.startZ, EggSpec.get(egg.zone, egg.rarity).startZ, "at the start of its zone")
			end
			-- One roll per interval, however often the rules are stepped.
			sim:step(Tuning.RARE_ROLL_INTERVAL + 5)
			expect.equal(#rareDrops(), 0)
			-- A server that stalled skips the rolls it missed, rather than making them all at once.
			sim:step(Tuning.RARE_ROLL_INTERVAL * 5)
			expect.equal(#rareDrops(), 8, "one roll")
			sim:step(Tuning.RARE_ROLL_INTERVAL * 6 - 0.1)
			expect.equal(#rareDrops(), 0)
			-- None during the closing warning or the night.
			sim:setPhase("Warning")
			sim:step(Tuning.RARE_ROLL_INTERVAL * 8)
			expect.equal(#rareDrops(), 0, "warning")
			sim:setPhase("Closed")
			sim:step(Tuning.RARE_ROLL_INTERVAL * 9)
			expect.equal(#rareDrops(), 0, "night")
			-- The next day starts its rolls from sunrise.
			sim:setPhase("Open")
			quiet(sim)
			sim:step(1000)
			sim:takeEvents()
			sim:step(1000 + Tuning.RARE_ROLL_INTERVAL)
			expect.equal(#rareDrops(), 8, "next day")
		end)

		it("makes 27 daytime rare rolls a cycle", function()
			local CycleClock = harness.load("src/shared/CycleClock")
			expect.equal(EggSpec.daytimeRareRolls(), 27)
			local sim = RunwaySim.new(function()
				return 0
			end, CLEAR_RUNWAY)
			noMidCycle(sim)
			local rolls = 0
			-- One cycle from sunrise, every half second, with the phases CycleClock gives.
			for tick = 0, CycleClock.CYCLE_LENGTH * 2 - 1 do
				local time = tick / 2
				sim:setPhase(
					if time >= CycleClock.CLOSE_AT
						then "Closed"
						elseif time >= CycleClock.CLOSE_AT - CycleClock.WARNING_LENGTH then "Warning"
						else "Open"
				)
				sim:step(time)
				for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
					-- Count the Snow's Secret drops: one a roll.
					if event.wild and event.egg.zone == 3 and event.egg.rarity == "Secret" then
						rolls += 1
					end
				end
			end
			expect.equal(rolls, EggSpec.daytimeRareRolls())
		end)

		it("places a new egg on the ground at the start of its zone", function()
			local sim = quiet(newSim())
			local egg = sim:spawnEgg(3, 50, "Uncommon")
			local x, y, z = sim:eggCenter(egg, 50)
			-- On the centre line (the runway is straight, in the middle, at every zone's start).
			expect.near(x, Runway.worldX(0, z))
			expect.truthy(math.abs(x) < 1, "the runway is in the middle at a zone's start")
			-- The back of the egg sits just past the zone's start line.
			expect.near(z - egg.spec.radius, Runway.zoneStartZ(3) + Tuning.EGG_SPAWN_GAP)
			expect.near(y, Runway.surfaceY(z) + egg.spec.radius)
			expect.falsy(sim:spawnEgg(1, 50, "Eternal"), "Eternal cannot drop in the Forest")
			expect.falsy(sim:spawnEgg(3, 50, "Common"), "Snow has no Common eggs")
		end)

		it("drops one of the zone's eggs of the rolled rarity", function()
			local sim = newSim()
			-- Random numbers are 0.5, which picks the second of two eggs.
			local egg = sim:spawnEgg(1, 0, "Common")
			expect.equal(egg.kind, "Cottontail")
			local spawned = firstOfType(sim:takeEvents(), "EggSpawned")
			expect.equal(spawned.egg.kind, "Cottontail")
			expect.equal(sim:spawnEgg(5, 0, "Secret").kind, "Abyss")

			-- A particular egg can be dropped by name, in its own zone only.
			local yeti = sim:spawnEgg(3, 0, nil, "Yeti")
			expect.equal(yeti.rarity, "Secret")
			expect.equal(yeti.spec.requirement, 7500)
			expect.falsy(sim:spawnEgg(1, 0, nil, "Yeti"), "Yeti is a Snow egg")
			expect.falsy(sim:spawnEgg(6, 0, nil, "MagmaDragon"), "shelved")
			expect.falsy(sim:spawnEgg(1, 0, nil, "NoSuchEgg"))
		end)

		it("drops an egg somewhere else when told to, keeping its own zone's numbers", function()
			local sim = newSim()
			-- A Volcano egg dropped in the Forest, off to one side.
			local egg = sim:spawnEgg(6, 10, nil, "MoltenRhino", { z = 300, lateral = 12 })
			expect.equal(egg.zone, 6)
			expect.equal(egg.spec.requirement, 250000)
			local x, _, z = sim:eggCenter(egg, 10)
			expect.equal(z, 300)
			-- 12 studs across the runway from its centre line there (it winds).
			expect.near(x, Runway.worldX(12, 300))
			local spawned = firstOfType(sim:takeEvents(), "EggSpawned")
			expect.equal(spawned.egg.startZ, 300, "players' devices are told where it landed")
			expect.equal(spawned.egg.lateral, 12)

			-- Kept on the runway: not past its sides or beyond the end.
			local wide = sim:spawnEgg(1, 0, "Common", nil, { z = 1e6, lateral = -500 })
			expect.truthy(wide.startZ < Runway.LOOP_END, "before the end of the loop")
			expect.truthy(wide.fadeZ < Runway.LOOP_END, "and fades before it")
			expect.equal(wide.lateral, -Runway.maxLateral(wide.spec.halfLength, wide.startZ))
			local common = EggSpec.get(1, "Common")
			expect.equal(sim:spawnEgg(1, 0, "Common", nil, { z = 0 / 0 }).startZ, common.startZ, "nonsense is ignored")
			-- Without a placement, eggs appear at the start of their zone, and say so.
			expect.equal(sim:spawnEgg(2, 0, "Common").startZ, EggSpec.get(2, "Common").startZ)
		end)

		it("clears every egg nobody is riding", function()
			local sim = newSim()
			sim:addRider(ALICE, 1000, 14, 0)
			local ridden = sim:spawnEgg(1, 0, "Common")
			sim:spawnEgg(1, 0, "Common")
			sim:spawnEgg(2, 0, "Common")
			sim:requestMount(ALICE, ridden.id, 0, true)
			sim:takeEvents()
			expect.equal(sim:clearUnridden(), 2)
			local removed = eventsOfType(sim:takeEvents(), "EggRemoved")
			expect.equal(#removed, 2)
			expect.equal(removed[1].reason, "Closure")
			expect.truthy(sim:getEgg(ridden.id), "the ridden egg rolls on")
		end)
	end)

	describe("RunwaySim: riding and claiming", function()
		it("claims an egg when the rider has enough stamina", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Common") -- needs 50 stamina, 5 s to claim
			sim:takeEvents()

			local ok = sim:requestMount(ALICE, egg.id, 1, true)
			expect.truthy(ok)
			local started = sim:takeEvents()
			expect.equal(firstOfType(started, "EggMounted").rider, ALICE)
			local ride = firstOfType(started, "RideStarted")
			expect.equal(ride.id, egg.id)
			expect.equal(ride.claimTime, 5)
			expect.near(ride.drain, 8)
			expect.equal(ride.startStamina, 100)

			sim:step(5.9)
			expect.equal(#eventsOfType(sim:takeEvents(), "Claimed"), 0, "not claimed early")
			expect.near(sim:getStamina(ALICE, 5.9), 100 - 8 * 4.9)

			sim:step(6)
			local finished = sim:takeEvents()
			local claimed = firstOfType(finished, "Claimed")
			expect.equal(claimed.rider, ALICE)
			expect.equal(claimed.zone, 1)
			expect.equal(claimed.rarity, "Common")
			expect.equal(claimed.kind, egg.kind)
			expect.equal(claimed.id, egg.id)
			-- The rider stays on, and the egg stays on the runway.
			expect.equal(#eventsOfType(finished, "RideEnded"), 0)
			expect.equal(#eventsOfType(finished, "EggRemoved"), 0)
			expect.equal(sim:getEgg(egg.id).ownerId, ALICE)
			expect.equal(sim:getRider(ALICE).eggId, egg.id)

			-- 80% of the 50 requirement was spent, and stamina now regenerates even though she is still on.
			expect.near(sim:getStamina(ALICE, 6), 60)
			expect.truthy(sim:getStamina(ALICE, 7) > 60)
		end)

		it("throws off a rider whose stamina is below the requirement, before the claim", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Epic") -- needs 200 stamina, 12 s to claim
			local spare = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:takeEvents()

			-- Drain is 200 * 0.8 / 12 = 13.33/s, so 100 stamina lasts 7.5 s.
			sim:step(8.4)
			expect.equal(#eventsOfType(sim:takeEvents(), "RideEnded"), 0)
			sim:step(8.6)
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "RideEnded").reason, "ThrownOff")
			expect.equal(#eventsOfType(events, "Claimed"), 0)
			-- She lost her balance: the egg bounces, about to crack.
			local left = firstOfType(events, "EggLeft")
			expect.equal(left.cracking, true)
			expect.truthy(sim:getEgg(egg.id))

			-- Stunned for 1.5 s.
			local ok, reason = sim:requestMount(ALICE, spare.id, 9, true)
			expect.falsy(ok)
			expect.equal(reason, "Stunned")
			expect.truthy(sim:requestMount(ALICE, spare.id, 10.2, true))
		end)

		it("lets a player who exactly meets the requirement claim with a 20% buffer", function()
			local sim = newSim()
			sim:addRider(ALICE, 350, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Legendary") -- needs 350
			sim:requestMount(ALICE, egg.id, 0, true)
			sim:step(15)
			expect.truthy(firstOfType(sim:takeEvents(), "Claimed"))
			expect.near(sim:getStamina(ALICE, 15), 70)
		end)

		it("rejects mounts that are too far, too frequent, or onto a taken egg", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			sim:addRider(BOB, 100, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Common")

			local ok, reason = sim:requestMount(ALICE, egg.id, 1, false)
			expect.falsy(ok)
			expect.equal(reason, "TooFar")

			ok, reason = sim:requestMount(ALICE, egg.id, 1.05, true)
			expect.falsy(ok)
			expect.equal(reason, "TooSoon")

			expect.truthy(sim:requestMount(ALICE, egg.id, 1.5, true))

			ok, reason = sim:requestMount(BOB, egg.id, 2, true)
			expect.falsy(ok)
			expect.equal(reason, "Occupied")

			ok, reason = sim:requestMount(BOB, 9999, 3, true)
			expect.falsy(ok)
			expect.equal(reason, "NoEgg")

			ok, reason = sim:requestMount(ALICE, egg.id, 3, true)
			expect.falsy(ok)
			expect.equal(reason, "AlreadyRiding")
		end)
	end)

	describe("RunwaySim: leaving and cracking", function()
		it("leaves the egg rolling on the ground, free for anyone, when its rider jumps off", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 500, 14, 0)
			sim:addRider(BOB, 500, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Rare") -- 9 s to claim
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:takeEvents()

			sim:requestDismount(ALICE, 6)
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "RideEnded").reason, "Dismount")
			local left = firstOfType(events, "EggLeft")
			expect.equal(left.id, egg.id)
			expect.equal(left.cracking, false, "no bounce, no crack")
			expect.equal(#eventsOfType(events, "EggRemoved"), 0)

			-- Bob's claim starts from zero: 9 s from when he got on.
			sim:step(8)
			expect.truthy(sim:requestMount(BOB, egg.id, 8, true))
			sim:step(16.9)
			expect.equal(#eventsOfType(sim:takeEvents(), "Claimed"), 0)
			sim:step(17)
			expect.equal(firstOfType(sim:takeEvents(), "Claimed").rider, BOB)
		end)

		it("leaves the egg rolling when its rider dies, leaves the game, or is knocked off", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:addRider(BOB, 100, 14, 0)
			local first = sim:spawnEgg(1, 0, "Common")
			local second = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, first.id, 1, true)
			sim:requestMount(BOB, second.id, 1, true)
			sim:takeEvents()

			sim:killRider(ALICE, 2)
			sim:removeRider(BOB, 2)
			sim:step(3)
			local events = sim:takeEvents()
			expect.equal(#eventsOfType(events, "RideEnded"), 2)
			expect.equal(#eventsOfType(events, "EggLeft"), 2)
			expect.equal(#eventsOfType(events, "EggRemoved"), 0)
			expect.truthy(sim:getEgg(first.id) and sim:getEgg(second.id))
		end)

		it("bounces the egg slightly and cracks it when its rider runs out of stamina, then brings it back", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:addRider(BOB, 100, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Epic") -- a mid-cycle egg
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:takeEvents()

			sim:step(8.6) -- out of stamina at 8.5 s
			local left = firstOfType(sim:takeEvents(), "EggLeft")
			expect.equal(left.id, egg.id)
			expect.equal(left.cracking, true)
			expect.equal(sim:snapshot()[1].bounceTime, 8.6)

			-- Mid-bounce: still there, but nobody can get on.
			local ok, reason = sim:requestMount(BOB, egg.id, 8.8, true)
			expect.falsy(ok)
			expect.equal(reason, "Cracking")

			sim:step(8.6 + Tuning.CRACK_BOUNCE_TIME)
			expect.equal(firstOfType(sim:takeEvents(), "EggRemoved").reason, "Cracked")
			expect.falsy(sim:getEgg(egg.id))

			-- The same egg comes back at the start of its zone a few seconds later.
			local crackedAt = 8.6 + Tuning.CRACK_BOUNCE_TIME
			sim:step(crackedAt + Tuning.EGG_RESPAWN_DELAY - 0.1)
			expect.equal(#eventsOfType(sim:takeEvents(), "EggSpawned"), 0)
			sim:step(crackedAt + Tuning.EGG_RESPAWN_DELAY)
			local spawned = firstOfType(sim:takeEvents(), "EggSpawned")
			expect.truthy(spawned, "back")
			expect.equal(spawned.egg.kind, egg.kind)
			expect.equal(spawned.egg.startZ, egg.spec.startZ)
		end)

		it("brings a cracked lineup egg back sooner than its next lap", function()
			local sim = newSim()
			noMidCycle(sim)
			sim:addRider(ALICE, 30, 14, 0) -- not enough for a Common egg (50)
			sim:step(0)
			local first
			for _, egg in sim.eggs do
				if egg.zone == 1 then
					first = egg
				end
			end
			sim:requestMount(ALICE, first.id, 1, true)
			sim:step(4.75) -- 30 stamina at 8 a second
			sim:step(4.75 + Tuning.CRACK_BOUNCE_TIME)
			sim:takeEvents()
			local back = 4.75 + Tuning.CRACK_BOUNCE_TIME + Tuning.EGG_RESPAWN_DELAY
			sim:step(back)
			local found = false
			for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
				if event.egg.zone == 1 and math.abs(event.egg.spawnTime - back) < 1e-6 then
					found = true
				end
			end
			expect.truthy(found, "the cracked egg's slot left the start again")
		end)

		it("refunds stamina for hopping straight onto another egg", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			local first = sim:spawnEgg(1, 0, "Common")
			local second = sim:spawnEgg(1, 0, "Common")
			local third = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, first.id, 1, true)
			sim:requestDismount(ALICE, 3) -- 2 s at 8/s: 84 left
			sim:takeEvents()

			expect.truthy(sim:requestMount(ALICE, second.id, 3.5, true))
			local ride = firstOfType(sim:takeEvents(), "RideStarted")
			expect.equal(ride.combo, 1)
			-- 84 + 0.5 s of regen (12/s) + the 10 hop refund = 100, capped at the maximum.
			expect.near(ride.startStamina, 100)

			-- Too slow: no bonus, and the combo resets.
			sim:requestDismount(ALICE, 5.5)
			sim:takeEvents()
			expect.truthy(sim:requestMount(ALICE, third.id, 7, true))
			expect.equal(firstOfType(sim:takeEvents(), "RideStarted").combo, 0)
		end)

		it("gives no hop bonus after being thrown off", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 30, 14, 0)
			local first = sim:spawnEgg(1, 0, "Common")
			local second = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, first.id, 1, true)
			sim:step(6) -- 30 stamina at 8/s runs out at 4.75 s
			expect.equal(firstOfType(sim:takeEvents(), "RideEnded").reason, "ThrownOff")
			expect.truthy(sim:requestMount(ALICE, second.id, 8, true))
			expect.equal(firstOfType(sim:takeEvents(), "RideStarted").combo, 0)
		end)
	end)

	describe("RunwaySim: riding a claimed egg", function()
		-- Alice rides a Common egg (5 s claim) from t = 1 and claims it at t = 6.
		local function claimedEgg(maxStamina)
			local sim = quiet(newSim())
			sim:addRider(ALICE, maxStamina or 100, 14, 0)
			sim:addRider(BOB, 100, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:step(6)
			expect.truthy(firstOfType(sim:takeEvents(), "Claimed"), "claimed")
			return sim, egg
		end

		it("keeps the owner rolling with no drain and no throw-off until they get off", function()
			-- 50 stamina is just enough to claim a Common egg: 10 is left at the claim.
			local sim, egg = claimedEgg(50)
			expect.near(sim:getStamina(ALICE, 6), 10)
			sim:step(60)
			local events = sim:takeEvents()
			expect.equal(#eventsOfType(events, "RideEnded"), 0, "still riding a minute later")
			expect.equal(#eventsOfType(events, "Claimed"), 0, "claimed once")
			expect.equal(sim:getStamina(ALICE, 60), 50, "stamina refilled while riding")
			expect.truthy(sim:getEgg(egg.id), "carried past its fade line by its rider")

			-- Steering still works, and nobody else can get on.
			expect.truthy(sim:setLateral(ALICE, 3, 60.5))
			local ok, reason = sim:requestMount(BOB, egg.id, 61, true)
			expect.falsy(ok)
			expect.equal(reason, "Occupied")
		end)

		it("makes the egg disappear as soon as the owner gets off", function()
			local sim, egg = claimedEgg()
			sim:requestDismount(ALICE, 20)
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "RideEnded").reason, "Dismount")
			local removed = firstOfType(events, "EggRemoved")
			expect.equal(removed.reason, "Claimed")
			expect.equal(removed.by, ALICE)
			expect.equal(#eventsOfType(events, "EggLeft"), 0)
			expect.falsy(sim:getEgg(egg.id))
			-- It is in the inventory already, so it does not come back early.
			sim:step(40)
			expect.equal(#eventsOfType(sim:takeEvents(), "EggSpawned"), 0)
		end)

		it("shows the owner in the snapshot, so players who join later see the egg is taken", function()
			local sim, egg = claimedEgg()
			local entry = sim:snapshot()[1]
			expect.equal(entry.id, egg.id)
			expect.equal(entry.owner, ALICE)
			expect.equal(entry.rider, ALICE)
		end)
	end)

	describe("RunwaySim: the banks and the endless runway", function()
		-- Alice gets on a Common Forest egg a second before it reaches `z` (well before she could claim it) and steers
		-- it hard against the +x side there. Returns the sim, the egg, and when it got there.
		local function steerIntoSideAt(z)
			local sim = quiet(newSim())
			sim:addRider(ALICE, 1e6, 200, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			local at = (z - egg.startZ) / egg.spec.rollSpeed
			expect.truthy(at > 1, "far enough down the runway to get on first")
			sim:requestMount(ALICE, egg.id, at - 1, true)
			sim:setLateral(ALICE, 999, at)
			sim:takeEvents()
			sim:step(at)
			return sim, egg, at
		end

		local function firstGap(side)
			for _, gap in Runway.wallGaps(1) do
				if gap.side == side then
					return gap
				end
			end
			error("no gap")
		end

		it(
			"bounces an egg steered into a bank back toward the middle, at a cost in stamina, and never kills",
			function()
				local sim, egg, at = steerIntoSideAt(60) -- the gate's stretch: no gaps
				-- She got on a second ago with a full 1M stamina, draining since.
				local before = 1e6 - egg.spec.drain
				local events = sim:takeEvents()
				expect.equal(#eventsOfType(events, "RideEnded"), 0, "she stays on")
				local edge = firstOfType(events, "EdgeHit")
				expect.equal(edge.id, egg.id)
				expect.equal(edge.rider, ALICE)
				expect.near(edge.lateral, Runway.maxLateral(egg.spec.halfLength, 60, 1) - Tuning.WALL_KNOCKBACK)
				expect.near(egg.lateral, edge.lateral)
				expect.equal(sim:getRider(ALICE).eggId, egg.id)
				local cost = egg.spec.requirement * Tuning.HIT_EFFECTS.Wall.stamina
				expect.near(sim:getStamina(ALICE, at), before - cost, 1e-3)
				-- It slows down for a moment.
				local slowed = firstOfType(events, "EggSlowed")
				expect.equal(slowed.id, egg.id)
				expect.near(slowed.slow.duration, Tuning.HIT_EFFECTS.Wall.slow)
				-- One knock counts once: still pressed against the side a moment later, it does not bounce again.
				sim:setLateral(ALICE, 999, at + 0.1)
				sim:step(at + 0.1)
				expect.equal(#eventsOfType(sim:takeEvents(), "EdgeHit"), 0)
			end
		)

		it(
			"sends an egg steered into the edge at a gap over it with its rider, and brings the egg back later",
			function()
				-- Decided 25 Nov 2026: no railings; "player should be able to fall off and die".
				local gap = firstGap(1)
				local sim, egg, at = steerIntoSideAt((gap.startZ + gap.endZ) / 2)
				local events = sim:takeEvents()
				expect.equal(#eventsOfType(events, "EdgeHit"), 0, "no bounce")
				local ended = firstOfType(events, "RideEnded")
				expect.equal(ended.rider, ALICE)
				expect.equal(ended.reason, "FellOff")
				local removed = firstOfType(events, "EggRemoved")
				expect.equal(removed.id, egg.id)
				expect.equal(removed.reason, "Fell")
				expect.equal(sim:getEgg(egg.id), nil)
				expect.equal(sim:getRider(ALICE).eggId, nil)
				-- The same egg comes back at the start of its zone, like a cracked one.
				sim:step(at + Tuning.EGG_RESPAWN_DELAY)
				local spawned = firstOfType(sim:takeEvents(), "EggSpawned")
				expect.truthy(spawned, "back")
				expect.equal(spawned.egg.kind, egg.kind)
			end
		)

		it("goes over the edge when the rider's device says so at a gap, and bounces off a bank otherwise", function()
			local gap = firstGap(1)
			local sim = quiet(newSim())
			sim:addRider(ALICE, 1e6, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			local at = ((gap.startZ + gap.endZ) / 2 - egg.startZ) / egg.spec.rollSpeed
			sim:requestMount(ALICE, egg.id, at - 1, true)
			sim:takeEvents()
			-- (Where its rider has steered it.)
			egg.drive.lateral = Runway.maxLateral(egg.spec.halfLength, (gap.startZ + gap.endZ) / 2, 1) - 2
			expect.truthy(sim:reportEdge(ALICE, at))
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "RideEnded").reason, "FellOff")
			expect.equal(#eventsOfType(events, "EdgeHit"), 0)
		end)

		it("believes a rider's device that says the egg hit the side, if it was near the side", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 1e6, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, egg.id, 2, true)
			sim:takeEvents()
			expect.falsy(sim:reportEdge(ALICE, 2.1), "in the middle of the runway")
			expect.falsy(sim:reportEdge(BOB, 2.1), "not riding")
			egg.drive.lateral = Runway.maxLateral(egg.spec.halfLength, egg.startZ) - 2
			expect.truthy(sim:reportEdge(ALICE, 2.2))
			expect.truthy(firstOfType(sim:takeEvents(), "EdgeHit"))
			expect.falsy(sim:reportEdge(ALICE, 2.3), "the same knock")
		end)

		it("is safe anywhere short of the side", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 1e6, 200, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, egg.id, 2, true)
			local _, _, z = sim:eggCenter(egg, 3)
			sim:setLateral(ALICE, Runway.maxLateral(egg.spec.halfLength, z) - 0.5, 3)
			sim:takeEvents()
			sim:step(3)
			expect.equal(#eventsOfType(sim:takeEvents(), "RideEnded"), 0)
		end)

		it("never ends: a ridden egg rolls on through the last zone forever, carried back each loop", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 1e9, 14, 0)
			local egg = sim:spawnEgg(7, 0, "Eternal")
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:takeEvents()
			for second = 2, 600, 2 do
				sim:step(second)
				local _, y, z = sim:eggCenter(egg, second)
				expect.truthy(z >= Runway.FINAL_ZONE_START and z < Runway.LOOP_END, "z " .. z)
				expect.near(y, Runway.surfaceY(z) + egg.spec.radius)
			end
			local events = sim:takeEvents()
			expect.equal(#eventsOfType(events, "RideEnded"), 0, "nobody went over an end")
			expect.equal(#eventsOfType(events, "EggRemoved"), 0)
			expect.truthy(egg.startZ + egg.spec.rollSpeed * 600 > Runway.LENGTH * 3, "far past where it used to end")
		end)
	end)

	describe("RunwaySim: the runway cycle", function()
		it("removes every egg without a rider when the runway closes, and keeps riders going", function()
			local sim = newSim()
			sim:addRider(ALICE, 500, 14, 0)
			local ridden = sim:spawnEgg(1, 0, "Rare")
			local loose = sim:spawnEgg(1, 0, "Common")
			local alsoLoose = sim:spawnEgg(2, 0, "Common")
			sim:requestMount(ALICE, ridden.id, 1, true)
			sim:takeEvents()

			sim:setPhase("Closed")
			local removed = eventsOfType(sim:takeEvents(), "EggRemoved")
			expect.equal(#removed, 2)
			for _, event in removed do
				expect.equal(event.reason, "Closure")
			end
			expect.falsy(sim:getEgg(loose.id))
			expect.falsy(sim:getEgg(alsoLoose.id))
			expect.truthy(sim:getEgg(ridden.id))

			-- The rider can still finish the claim while the runway is closed.
			sim:step(10)
			expect.equal(firstOfType(sim:takeEvents(), "Claimed").rider, ALICE)
		end)

		it("removes an egg that loses its rider during the closure", function()
			local sim = newSim()
			sim:addRider(ALICE, 500, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Legendary") -- 3 bounces
			sim:requestMount(ALICE, egg.id, 1, true)
			sim:setPhase("Closed")
			sim:takeEvents()

			sim:requestDismount(ALICE, 2)
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "EggRemoved").reason, "Closure")
			expect.equal(#eventsOfType(events, "EggLeft"), 0)
		end)

		it("drops nothing while closed and starts a fresh lineup when it reopens", function()
			local sim = newSim()
			sim:setPhase("Closed")
			for second = 0, 20 do
				sim:step(second)
			end
			expect.equal(#eventsOfType(sim:takeEvents(), "EggSpawned"), 0)

			sim:setPhase("Open")
			for second = 21, 30 do
				sim:step(second)
			end
			expect.truthy(#eventsOfType(sim:takeEvents(), "EggSpawned") >= Runway.ZONE_COUNT)
		end)

		it("keeps a ridden egg going past its fade line, and fades it once nobody is on it", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 1e6, 14, 0)
			-- A Mythic egg takes 18 s to claim. Alice gets on 5 s before it reaches its fade line (750) and is still
			-- on it, unclaimed, when it gets there.
			local egg = sim:spawnEgg(1, 0, "Mythic")
			local atLine = (egg.fadeZ - egg.startZ) / egg.spec.rollSpeed
			sim:step(atLine - 5)
			sim:requestMount(ALICE, egg.id, atLine - 5, true)
			sim:step(atLine + 2)
			expect.truthy(sim:getEgg(egg.id), "carried past the line by its rider")
			sim:takeEvents()
			sim:requestDismount(ALICE, atLine + 3)
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "EggRemoved").reason, "Faded")
			expect.equal(#eventsOfType(events, "EggLeft"), 0)
		end)
	end)

	describe("RunwaySim: obstacles", function()
		local function findObstacle(zoneId, tier, timed)
			for _, obstacle in Obstacles.all() do
				if obstacle.zone == zoneId and obstacle.tier == tier and (obstacle.timing ~= nil) == timed then
					return obstacle
				end
			end
			error(`no {tier} obstacle in zone {zoneId}`)
		end

		-- Alice (or `rider`) rides an egg of the zone and steers it onto the obstacle. Returns the egg and when it gets
		-- there.
		local function rideInto(sim, obstacle, rarity, spawnTime, rider)
			local who = rider or ALICE
			sim:addRider(who, 1e7, 1000, spawnTime or 0)
			local egg = sim:spawnEgg(obstacle.zone, spawnTime or 0, rarity)
			local arrive = (spawnTime or 0) + (obstacle.z - egg.startZ) / egg.spec.rollSpeed
			-- Gets on up to 2 s before (the first rows are under 2 s from the start for the faster eggs), steers on
			-- halfway between.
			local mountAt = math.max(spawnTime or 0, arrive - 2)
			sim:requestMount(who, egg.id, mountAt, true)
			sim:setLateral(who, obstacle.x, (mountAt + arrive) / 2)
			sim:takeEvents()
			return egg, arrive
		end

		it("lays out zone-themed obstacles, clear of each zone's chute", function()
			local kindsPerZone = {}
			for id, obstacle in Obstacles.all() do
				expect.equal(obstacle.id, id)
				expect.equal(Runway.zoneAt(obstacle.z), obstacle.zone)
				local fromStart = obstacle.z - Runway.zoneStartZ(obstacle.zone)
				expect.truthy(fromStart >= Obstacles.Config.FIRST_ROW - Obstacles.Config.ROW_JITTER, `{obstacle.kind}`)
				expect.truthy(Obstacles.Config.Zones[obstacle.zone].weights[obstacle.kind], obstacle.kind)
				local halfWidth = Runway.zoneWidth(obstacle.zone) / 2
				expect.truthy(math.abs(obstacle.x) + obstacle.hx <= halfWidth + 1e-6, "on the runway")
				kindsPerZone[obstacle.zone] = kindsPerZone[obstacle.zone] or {}
				kindsPerZone[obstacle.zone][obstacle.kind] = (kindsPerZone[obstacle.zone][obstacle.kind] or 0) + 1
			end
			for zoneId = 1, Runway.ZONE_COUNT do
				local kinds, count = 0, 0
				for _, number in kindsPerZone[zoneId] or {} do
					kinds += 1
					count += number
				end
				expect.truthy(kinds >= 3, `zone {zoneId} has {kinds} kinds of obstacle`)
				expect.truthy(count >= 8, `zone {zoneId} has {count} obstacles`)
			end
		end)

		it("leaves a gap in every row for the biggest egg", function()
			local biggest = EggSpec.get(7, "Eternal")
			for _, row in Obstacles.rowsBetween(-math.huge, math.huge) do
				local lane = Obstacles.clearLane(row, 0, biggest.halfLength)
				for _, obstacle in row.obstacles do
					expect.truthy(math.abs(lane - obstacle.x) >= obstacle.hx + biggest.halfLength, "clear")
				end
			end
		end)

		it("rolls eggs nobody is riding straight on through obstacles, knocking nothing", function()
			-- Decided 2 Dec 2026: "Eggs shouldnt move out of the way of obstacles while not being ridden, any unridden
			-- eggs would simply clip through obstacles".
			expect.equal(Obstacles.Config.RIDERLESS_PASS_THROUGH, true)
			for zoneId = 1, Runway.ZONE_COUNT do
				local spec
				for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Eternal" } do
					spec = spec or EggSpec.get(zoneId, rarity)
				end
				local fadeZ = Runway.fadeZ(zoneId)
				for lane = -40, 40, 8 do
					local path = Obstacles.planPath(lane, spec.startZ, fadeZ, spec.halfLength, spec.radius)
					expect.equal(#path.moves, 0, `zone {zoneId} lane {lane}: straight on`)
					-- Still kept off the walls where they bend in.
					local z = spec.startZ
					while z <= fadeZ do
						local x = Obstacles.lateralAt(path, z)
						local low, high = Runway.lateralRange(spec.halfLength, z)
						expect.truthy(x >= low - 1e-6 and x <= high + 1e-6, "stays on the runway")
						z += 25
					end
				end
			end
		end)

		it("lets a rider off the obstacle their egg is rolling through when they get on", function()
			-- Eggs nobody rides roll through obstacles, so a player can climb onto one halfway through a rock: that
			-- rock does not count for the ride. One the egg has not reached yet does.
			local obstacle = findObstacle(1, "Crash", false)

			-- Gets on an egg placed `lead` seconds before it reaches the obstacle (negative: already in it), rides on
			-- through it and past, and returns whether it was hit.
			local function hitAfterMounting(lead)
				local sim = quiet(newSimWithObstacles())
				sim:addRider(ALICE, 1e7, 1000, 0)
				local probe = EggSpec.get(1, "Rare")
				local front = obstacle.z - obstacle.hz - probe.radius
				local egg = sim:spawnEgg(1, 0, "Rare", nil, {
					lateral = obstacle.x,
					z = front - probe.rollSpeed * lead,
				})
				expect.truthy(sim:requestMount(ALICE, egg.id, 0, true), "riding")
				sim:takeEvents()
				local hit = false
				local past = (obstacle.z + obstacle.hz + egg.spec.radius - egg.startZ) / egg.spec.rollSpeed + 0.5
				local now = 0
				while now < past do
					now += 1 / 30
					sim:setLateral(ALICE, obstacle.x, now)
					sim:reportHit(ALICE, obstacle.id, now)
					sim:step(now)
					for _, event in eventsOfType(sim:takeEvents(), "ObstacleHit") do
						hit = hit or event.obstacle == obstacle.id
					end
				end
				return hit
			end

			expect.falsy(hitAfterMounting(-0.2), "already in it")
			expect.truthy(hitAfterMounting(0.1), "a moment from it")
			expect.truthy(hitAfterMounting(1), "steered into it after getting on")
		end)

		it(
			"steered eggs without a rider round every obstacle, staying on the runway (shelved)",
			withSteering(function()
				for zoneId = 1, Runway.ZONE_COUNT do
					local sizes = {}
					for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Eternal", "Secret", "Mythic" } do
						local spec = EggSpec.get(zoneId, rarity)
						if spec then
							table.insert(sizes, spec)
						end
					end
					local smallest, biggest = sizes[1], sizes[#sizes]
					for _, spec in { smallest, biggest } do
						local startZ = spec.startZ
						local fadeZ = Runway.fadeZ(zoneId)
						for _, fromZ in { startZ, startZ + 230, startZ + 470 } do
							for lane = -60, 60, 4 do
								local path = Obstacles.planPath(lane, fromZ, fadeZ, spec.halfLength, spec.radius)
								local z = fromZ
								while z <= fadeZ do
									local x = Obstacles.lateralAt(path, z)
									local low, high = Runway.lateralRange(spec.halfLength, z)
									expect.truthy(x >= low - 1e-6 and x <= high + 1e-6, "stays on the runway")
									for _, row in Obstacles.rowsBetween(z - spec.radius, z + spec.radius) do
										for _, obstacle in row.obstacles do
											local touching = math.abs(x - obstacle.x) < obstacle.hx + spec.halfLength
												and math.abs(z - obstacle.z) < obstacle.hz + spec.radius
											-- An egg that starts beside an obstacle is left to roll on past it.
											if touching and obstacle.z - obstacle.hz > fromZ + spec.radius then
												error(
													`zone {zoneId} {spec.rarity} egg from lane {lane} at {fromZ} hits {obstacle.kind} {obstacle.id} at z {z}`
												)
											end
										end
									end
									z += 0.5
								end
							end
						end
					end
				end
			end)
		)

		it(
			"moved riderless eggs along their path, and let a rider take over from where it had got to (shelved)",
			withSteering(function()
				local sim = quiet(newSimWithObstacles())
				sim:addRider(ALICE, 1e6, 14, 0)
				-- Find an egg that has to swerve.
				local egg
				for spawnTime = 0, 200 do
					local candidate = sim:spawnEgg(1, spawnTime, "Common")
					if #candidate.path.moves > 0 then
						egg = candidate
						break
					end
				end
				expect.truthy(egg, "some egg swerves")
				local move = egg.path.moves[1]
				local atMove = egg.spawnTime + (move.z1 - egg.startZ) / egg.spec.rollSpeed
				expect.near(sim:eggLateral(egg, egg.spawnTime), move.from)
				expect.near(sim:eggLateral(egg, atMove), move.to)
				expect.truthy(sim:requestMount(ALICE, egg.id, atMove, true))
				expect.near(egg.lateral, move.to)
			end)
		)

		it("slows an egg down for a moment and catches it up again with time, the same on every device", function()
			local EggMotion = harness.load("src/shared/EggMotion")
			local slow = EggMotion.addSlow(nil, 10, 2)
			-- Before the slow-down: as normal. During it: rolling at SLOW_FACTOR. After it: as normal, a little behind.
			expect.near(EggMotion.zAt(0, 0, 20, 10, slow), 200)
			expect.near(EggMotion.zAt(0, 0, 20, 11, slow), 200 + 20 * Tuning.SLOW_FACTOR)
			local lost = 2 * (1 - Tuning.SLOW_FACTOR)
			expect.near(EggMotion.zAt(0, 0, 20, 15, slow), 20 * (15 - lost))
			-- A second slow-down while the first is still going keeps what the first had already cost.
			local again = EggMotion.addSlow(slow, 11, 2)
			expect.near(again.lost, 1 - Tuning.SLOW_FACTOR)
			expect.near(EggMotion.zAt(0, 0, 20, 11, again), EggMotion.zAt(0, 0, 20, 11, slow))
			expect.near(EggMotion.zAt(0, 0, 20, 20, again), 20 * (20 - 3 * (1 - Tuning.SLOW_FACTOR)))
			-- It never rolls backwards.
			local last = -math.huge
			for tenth = 0, 200 do
				local z = EggMotion.zAt(0, 0, 20, tenth / 10, again)
				expect.truthy(z >= last)
				last = z
			end
		end)

		it("charges stamina for a Bump, slows the egg a little, and knocks the obstacle down", function()
			-- Decided 26 Nov 2026: obstacles "temporarily should slow anyone and take a hit to the players stamina that
			-- run into them, they should also shake and then disappear after being hit".
			local sim = quiet(newSimWithObstacles())
			local obstacle = findObstacle(1, "Bump", false)
			local egg, arrive = rideInto(sim, obstacle, "Rare")
			local before = sim:getStamina(ALICE, arrive)

			expect.truthy(sim:reportHit(ALICE, obstacle.id, arrive))
			local events = sim:takeEvents()
			local hit = firstOfType(events, "ObstacleHit")
			expect.equal(hit.obstacle, obstacle.id)
			expect.equal(hit.tier, "Bump")
			expect.near(sim:getStamina(ALICE, arrive), before - egg.spec.requirement * Tuning.HIT_EFFECTS.Bump.stamina)
			expect.truthy(Tuning.HIT_EFFECTS.Bump.slow > 0, "a Bump slows too")
			expect.near(firstOfType(events, "EggSlowed").slow.duration, Tuning.HIT_EFFECTS.Bump.slow)
			-- The egg rolls on through it where its rider steered it: no shove to one side.
			expect.equal(egg.lateral, obstacle.x)
			local knocked = firstOfType(events, "ObstacleKnocked")
			expect.equal(knocked.obstacle, obstacle.original)
			expect.equal(knocked.time, arrive)
			expect.equal(sim:getRider(ALICE).eggId, egg.id, "still riding")
			expect.falsy(sim:reportHit(ALICE, obstacle.id, arrive + 0.1), "each obstacle counts once")
		end)

		it("keeps a knocked obstacle out of everyone's way until it comes back", function()
			local config = Obstacles.Config
			local sim = quiet(newSimWithObstacles())
			local obstacle = findObstacle(1, "Crash", false)
			local carol, dave = 303, 404
			-- Alice and Carol side by side; Alice's device reports the hit first.
			local _, arrive = rideInto(sim, obstacle, "Rare", 0)
			rideInto(sim, obstacle, "Rare", 0, carol)
			expect.truthy(sim:reportHit(ALICE, obstacle.id, arrive))
			expect.equal(#sim:knockedObstacles(arrive), 1)
			expect.equal(sim:knockedObstacles(arrive)[1].obstacle, obstacle.original)
			sim:takeEvents()
			-- Carol's device had not heard yet that it was knocked a moment ago: her hit still counts, and it goes from
			-- the first hit.
			expect.truthy(sim:reportHit(carol, obstacle.id, arrive + Tuning.HIT_REPORT_SLACK / 2))
			expect.equal(#eventsOfType(sim:takeEvents(), "ObstacleKnocked"), 0, "already knocked")

			-- Hits on this obstacle in a list of events.
			local function hitsOn(events)
				local found = {}
				for _, event in eventsOfType(events, "ObstacleHit") do
					if event.obstacle == obstacle.id then
						table.insert(found, event)
					end
				end
				return found
			end
			-- Bob rides straight through where it was a few seconds later: nothing to hit, by his report or the server's
			-- own check.
			local _, bobArrives = rideInto(sim, obstacle, "Rare", 5, BOB)
			sim:step(bobArrives)
			expect.equal(#hitsOn(sim:takeEvents()), 0, "gone")
			expect.falsy(sim:reportHit(BOB, obstacle.id, bobArrives))

			-- Once it is back, it is in the way again.
			local back = arrive + config.KNOCK_RETURN
			sim:step(back)
			sim:takeEvents()
			expect.equal(#sim:knockedObstacles(back), 0)
			local _, daveArrives = rideInto(sim, obstacle, "Rare", back, dave)
			sim:step(daveArrives)
			local hits = hitsOn(sim:takeEvents())
			expect.equal(#hits, 1, "hit again")
			expect.equal(hits[1].rider, dave)
		end)

		it("shakes a knocked obstacle, sinks it away, and brings it back later", function()
			local config = Obstacles.Config
			expect.equal(Obstacles.knockLook(nil, 5), nil, "never hit")
			local phase, progress = Obstacles.knockLook(10, 10 + config.KNOCK_SHAKE / 2)
			expect.equal(phase, "Shaking")
			expect.near(progress, 0.5)
			phase, progress = Obstacles.knockLook(10, 10 + config.KNOCK_SHAKE + config.KNOCK_SINK / 2)
			expect.equal(phase, "Sinking")
			expect.near(progress, 0.5)
			expect.equal(Obstacles.knockLook(10, 10 + config.KNOCK_RETURN / 2), "Gone")
			phase, progress = Obstacles.knockLook(10, 10 + config.KNOCK_RETURN - config.KNOCK_RISE / 2)
			expect.equal(phase, "Rising")
			expect.near(progress, 0.5)
			expect.equal(Obstacles.knockLook(10, 10 + config.KNOCK_RETURN), nil, "back")

			-- Out of everyone's way from the hit until it is back.
			local obstacle = findObstacle(1, "Crash", false)
			local knocked = { [obstacle.original] = 10 }
			expect.falsy(Obstacles.isKnocked(obstacle, knocked, 9.9))
			expect.truthy(Obstacles.isKnocked(obstacle, knocked, 10))
			expect.truthy(Obstacles.isKnocked(obstacle, knocked, 10 + config.KNOCK_RETURN - 0.01))
			expect.falsy(Obstacles.isKnocked(obstacle, knocked, 10 + config.KNOCK_RETURN))
			expect.equal(Obstacles.hitAt(obstacle.x, obstacle.z, 2, 2, 11, 0), obstacle)
			expect.equal(Obstacles.hitAt(obstacle.x, obstacle.z, 2, 2, 11, 0, knocked), nil)
			expect.equal(Obstacles.hitAt(obstacle.x, obstacle.z, 2, 2, 10 + config.KNOCK_RETURN, 0, knocked), obstacle)
		end)

		it("knocks an obstacle in the endless last zone down with its copies", function()
			local copy
			for _, obstacle in Obstacles.all() do
				if obstacle.original ~= obstacle.id then
					copy = obstacle
					break
				end
			end
			expect.truthy(copy, "a copy")
			local original = Obstacles.get(copy.original)
			expect.equal(original.original, original.id)
			expect.equal(original.kind, copy.kind)
			expect.near(copy.z - original.z, Runway.LOOP_LENGTH)
			local family = Obstacles.family(copy.original)
			expect.truthy(table.find(family, copy) and table.find(family, original), "one family")
			-- Hit the copy, and the original goes too: being carried back one loop never brings it back early.
			local knocked = { [copy.original] = 0 }
			expect.truthy(Obstacles.isKnocked(original, knocked, 1))
			expect.truthy(Obstacles.isKnocked(copy, knocked, 1))
		end)

		it("works out how far a pet reaches, further across the runway when it turns sideways", function()
			local config = Obstacles.Config
			-- A pet 4 studs wide and 10 long, running down the runway.
			local x, z = Obstacles.petReach(4, 10, 0, -1)
			expect.near(x, math.max(config.PET_BODY_MIN, 2 * config.PET_BODY_SHARE))
			expect.near(z, 5 * config.PET_BODY_SHARE)
			-- Turned sideways, its length reaches across.
			local sideX, sideZ = Obstacles.petReach(4, 10, 1, 0)
			expect.near(sideX, z)
			expect.near(sideZ, x)
			-- However small, a pet has a body.
			local tinyX, tinyZ = Obstacles.petReach(0.5, 0.5, 0, 1)
			expect.equal(tinyX, config.PET_BODY_MIN)
			expect.equal(tinyZ, config.PET_BODY_MIN)
		end)

		it("charges more for a Crash and slows the egg down, but the rider stays on", function()
			local sim = quiet(newSimWithObstacles())
			local obstacle = findObstacle(1, "Crash", false)
			local egg, arrive = rideInto(sim, obstacle, "Rare")
			local before = sim:getStamina(ALICE, arrive)
			expect.truthy(sim:reportHit(ALICE, obstacle.id, arrive))
			local events = sim:takeEvents()
			expect.equal(#eventsOfType(events, "RideEnded"), 0, "nothing throws a rider off but running out of stamina")
			expect.equal(firstOfType(events, "ObstacleHit").tier, "Crash")
			expect.near(sim:getStamina(ALICE, arrive), before - egg.spec.requirement * Tuning.HIT_EFFECTS.Crash.stamina)
			local slowed = firstOfType(events, "EggSlowed")
			expect.equal(slowed.id, egg.id)
			expect.equal(slowed.slow.at, arrive)
			-- From here it rolls slower for a moment: behind where it would have been.
			local _, _, z = sim:eggCenter(egg, arrive + 1)
			expect.near(z, egg.startZ + egg.spec.rollSpeed * (arrive + Tuning.SLOW_FACTOR))
			expect.equal(sim:getRider(ALICE).eggId, egg.id)
			-- Everyone is told, so every device draws it in the same place.
			expect.equal(sim:snapshot()[1].slow.at, arrive)
		end)

		it("slows the egg in lava or tar, and costs a little stamina, but never kills", function()
			-- Lava in the Volcano, tar in the Prehistoric zone (whose eggs start at Epic).
			for zoneId, rarity in { [6] = "Rare", [7] = "Epic" } do
				local sim = quiet(newSimWithObstacles())
				local obstacle = findObstacle(zoneId, "Slow", false)
				local egg, arrive = rideInto(sim, obstacle, rarity)
				local before = sim:getStamina(ALICE, arrive)
				expect.truthy(sim:reportHit(ALICE, obstacle.id, arrive))
				local events = sim:takeEvents()
				expect.equal(#eventsOfType(events, "RideEnded"), 0)
				expect.near(firstOfType(events, "EggSlowed").slow.duration, Tuning.HIT_EFFECTS.Slow.slow)
				expect.near(
					sim:getStamina(ALICE, arrive),
					before - egg.spec.requirement * Tuning.HIT_EFFECTS.Slow.stamina
				)
			end
		end)

		it("has no obstacle anywhere that throws a rider off or kills them", function()
			for _, obstacle in Obstacles.all() do
				expect.truthy(Tuning.HIT_EFFECTS[obstacle.tier], `{obstacle.kind} is a {obstacle.tier}`)
			end
			for name, kind in Obstacles.Config.Kinds do
				expect.truthy(kind.tier == "Bump" or kind.tier == "Crash" or kind.tier == "Slow", name)
			end
		end)

		it("lays out big obstacles too, with room to get past them", function()
			local big = {}
			for _, obstacle in Obstacles.all() do
				if obstacle.hx >= 9 then
					big[obstacle.zone] = (big[obstacle.zone] or 0) + 1
				end
			end
			for zoneId = 1, Runway.ZONE_COUNT do
				expect.truthy((big[zoneId] or 0) >= 1, `zone {zoneId} has a big obstacle`)
			end
		end)

		it("makes obstacles of every size, from a little smaller than usual to about twice the size", function()
			local config = Obstacles.Config
			local smallest, largest = math.huge, 0
			-- Colossal stretches (decided 24 Nov 2026): every zone has its own, and in them its big obstacles are
			-- bigger still.
			local colossalCount = {}
			for _, obstacle in Obstacles.all() do
				local kind = config.Kinds[obstacle.kind]
				-- As a multiple of its kind's size in a zone that does not scale its obstacles up.
				local scale = obstacle.hx / kind.hx / (config.Zones[obstacle.zone].scale or 1)
				expect.near(obstacle.hz / kind.hz / (config.Zones[obstacle.zone].scale or 1), scale, 1e-9, "both ways")
				local inStretch = false
				-- The last zone's copies share its layout, one loop further on.
				local rowZ = obstacle.row.zMin + (obstacle.row.zMax - obstacle.row.zMin) / 2
				while rowZ >= Runway.LENGTH do
					rowZ -= Runway.LOOP_LENGTH
				end
				for _, stretch in Obstacles.colossalStretches(obstacle.zone) do
					local z = rowZ
					if
						math.abs(z - (stretch[1] + stretch[2]) / 2)
						<= (stretch[2] - stretch[1]) / 2 + config.COLOSSAL_ROOM + 10
					then
						inStretch = true
					end
				end
				local small = config.Zones[obstacle.zone].small
				local largestHere = (kind.grow + (if small then 0 else config.GROW_BONUS))
					* (if inStretch then config.COLOSSAL_MAX else 1)
				expect.truthy(
					scale >= config.SIZE_MIN - 1e-9 and scale <= largestHere + 1e-9,
					`{obstacle.kind} at {scale}`
				)
				if scale > kind.grow + config.GROW_BONUS + 1e-9 then
					colossalCount[obstacle.zone] = (colossalCount[obstacle.zone] or 0) + 1
					expect.truthy(kind.hx >= config.BIG_HX, `{obstacle.kind} is a big kind`)
					local width = Runway.zoneWidth(obstacle.zone)
					expect.truthy(obstacle.hx * 2 <= width * config.COLOSSAL_SHARE + 1e-6, "leaves room to pass")
				end
				smallest, largest = math.min(smallest, scale), math.max(largest, scale)
			end
			-- Not in the first three zones, which are kept small (decided 25 Nov 2026).
			for zoneId = 1, Runway.ZONE_COUNT do
				if config.Zones[zoneId].small then
					expect.equal(#Obstacles.colossalStretches(zoneId), 0)
					expect.equal(colossalCount[zoneId], nil, `zone {zoneId} has no colossal obstacles`)
				else
					expect.equal(#Obstacles.colossalStretches(zoneId), config.COLOSSAL_STRETCHES)
					expect.truthy((colossalCount[zoneId] or 0) >= 2, `zone {zoneId} has colossal obstacles`)
				end
			end
			expect.truthy(smallest < 0.9, "some a little smaller")
			expect.truthy(largest > 1.8, "some huge")
			local boulder = config.Kinds.Boulder
			expect.near(config.sizeScale(boulder, 0), config.SIZE_MIN)
			expect.near(config.sizeScale(boulder, 1), boulder.grow + config.GROW_BONUS)
			expect.truthy(config.sizeScale(boulder, 0.5) < (config.SIZE_MIN + boulder.grow + config.GROW_BONUS) / 2)
			-- Rows a little further apart than they were (54 to 74 studs).
			expect.truthy(config.ROW_GAP_MIN >= 60 and config.ROW_GAP_MAX >= 85, "less crowded")
		end)

		it("keeps the first three zones' obstacles small, with a wide way past every row", function()
			-- Decided 25 Nov 2026: "the obstacles are too big in the early zones, they take up nearly the whole lane,
			-- players still need to be able to evade them, although large obstacles work well in later zones, 4 and past".
			local config = Obstacles.Config
			for zoneId = 1, Runway.ZONE_COUNT do
				expect.equal(config.Zones[zoneId].small == true, zoneId <= 3, `zone {zoneId}`)
			end
			local rows = 0
			for _, row in Obstacles.rowsBetween(-math.huge, math.huge) do
				local zoneId = row.obstacles[1].zone
				if zoneId <= 3 then
					rows += 1
					local width = Runway.zoneWidth(zoneId)
					local low, high = Runway.lateralRangeOver(-1, row.zMin, row.zMax)
					local spans = {}
					for _, obstacle in row.obstacles do
						expect.truthy(
							obstacle.hx * 2 <= width * config.SMALL_MAX_SHARE + 1e-6,
							`{obstacle.kind} is small`
						)
						table.insert(spans, { obstacle.x - obstacle.hx, obstacle.x + obstacle.hx })
					end
					table.sort(spans, function(a, b)
						return a[1] < b[1]
					end)
					local edge, widest = low, 0
					for _, span in spans do
						widest = math.max(widest, span[1] - edge)
						edge = math.max(edge, span[2])
					end
					widest = math.max(widest, high - edge)
					expect.truthy(
						widest >= width * config.SMALL_MIN_OPEN - 1e-6,
						`zone {zoneId} row leaves {widest} open`
					)
				end
			end
			expect.truthy(rows >= 30, `{rows} rows in the first three zones`)
			-- From the Jungle on, some obstacles are still far bigger.
			local biggest = 0
			for _, obstacle in Obstacles.all() do
				if obstacle.zone >= 4 then
					biggest = math.max(biggest, obstacle.hx * 2)
				end
			end
			expect.truthy(biggest > 60, `big obstacles later on ({biggest} studs across)`)
		end)

		it(
			"makes the Snow's and the Volcano's obstacles a little bigger, and grows giant trees in the Prehistoric zone",
			function()
				-- Decided 25 Nov 2026: "snow can use slightly bigger obstacles, theres space, volcanos can be slightly bigger
				-- as well. prehistoric should have giant trees that can be wide and tall".
				local config = Obstacles.Config
				for zoneId = 1, Runway.ZONE_COUNT do
					local scale = config.Zones[zoneId].scale or 1
					if zoneId == 3 or zoneId == 6 then
						expect.truthy(scale > 1.1 and scale <= 1.5, `zone {zoneId} a little bigger ({scale})`)
					else
						expect.equal(scale, 1, `zone {zoneId}`)
					end
				end
				-- The Snow's are bigger on average than the Forest's and the Desert's, at their kinds' sizes.
				local sums, counts = {}, {}
				for _, obstacle in Obstacles.all() do
					local kind = config.Kinds[obstacle.kind]
					sums[obstacle.zone] = (sums[obstacle.zone] or 0) + obstacle.hx / kind.hx
					counts[obstacle.zone] = (counts[obstacle.zone] or 0) + 1
				end
				local function average(zoneId)
					return sums[zoneId] / counts[zoneId]
				end
				expect.truthy(average(3) > average(1) and average(3) > average(2), "the Snow's bigger")
				expect.truthy(average(6) > average(5), "the Volcano's bigger than the Ocean's")
				-- Giant trees in the Prehistoric zone, some wide, one of its big kinds (so some are colossal).
				expect.truthy(config.Zones[7].weights.GiantTree, "giant trees")
				expect.truthy(config.Kinds.GiantTree.hx >= config.BIG_HX, "a big kind")
				local trees, widest = 0, 0
				for _, obstacle in Obstacles.all() do
					if obstacle.kind == "GiantTree" then
						trees += 1
						widest = math.max(widest, obstacle.hx * 2)
					end
				end
				expect.truthy(trees >= 5, `{trees} giant trees`)
				expect.truthy(widest >= 40, `some wide ({widest} studs)`)
			end
		)

		it("fills the Ocean with stones, shipwrecks and an anchor, and no clams", function()
			-- Decided 25 Nov 2026: "i dont like the clams, it should really just be varying stones and maybe a couple
			-- different looking shipwrecks, maybe an anchor".
			local counts = {}
			for _, obstacle in Obstacles.all() do
				if obstacle.zone == 5 then
					counts[obstacle.kind] = (counts[obstacle.kind] or 0) + 1
				end
			end
			for _, kind in { "SeaRock", "SeaBoulders", "ReefRock", "Wreck", "SunkenBow", "Anchor" } do
				expect.truthy((counts[kind] or 0) >= 1, `the Ocean has {kind}`)
			end
			for _, kind in { "GiantClam", "Coral", "Kelp" } do
				expect.equal(counts[kind], nil, `no {kind} on the Ocean's runway`)
			end
			-- The clams' model is shelved, not deleted.
			expect.truthy(Obstacles.Config.Kinds.GiantClam, "shelved")
		end)

		it("counts a hit on its own when the egg is well inside an obstacle", function()
			local sim = quiet(newSimWithObstacles())
			local obstacle = findObstacle(1, "Crash", false)
			local _, arrive = rideInto(sim, obstacle, "Rare")
			sim:step(arrive)
			local hit = firstOfType(sim:takeEvents(), "ObstacleHit")
			expect.equal(hit.obstacle, obstacle.id)
		end)

		it("ignores reports of hits that could not have happened", function()
			local sim = quiet(newSimWithObstacles())
			local obstacle = findObstacle(1, "Crash", false)
			local _, arrive = rideInto(sim, obstacle, "Rare")
			expect.falsy(sim:reportHit(ALICE, obstacle.id, arrive - 1.5), "not there yet")
			expect.falsy(sim:reportHit(ALICE, 99999, arrive), "no such obstacle")
			expect.falsy(sim:reportHit(BOB, obstacle.id, arrive), "not riding")

			-- A geyser only counts while it is going off.
			local geyser = findObstacle(2, "Crash", true)
			local function arrivalWhen(active)
				for tenth = 0, 600 do
					local spawnTime = 100 + tenth / 10
					local egg = EggSpec.get(2, "Common")
					local reach = spawnTime + (geyser.z - egg.startZ) / egg.rollSpeed
					if Obstacles.activeAround(geyser, reach, Tuning.HIT_REPORT_SLACK) == active then
						return spawnTime
					end
				end
				error("no such moment")
			end
			local idleSim = quiet(newSimWithObstacles())
			local _, idleArrive = rideInto(idleSim, geyser, "Common", arrivalWhen(false))
			expect.falsy(idleSim:reportHit(ALICE, geyser.id, idleArrive))
			local activeSim = quiet(newSimWithObstacles())
			local _, activeArrive = rideInto(activeSim, geyser, "Common", arrivalWhen(true))
			expect.truthy(activeSim:reportHit(ALICE, geyser.id, activeArrive))
		end)
	end)

	describe("RunwaySim: refilling stamina", function()
		it("fills stamina to the max, and a ride keeps draining from there", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Epic") -- drains 160 over 12 s: more than 100 stamina lasts
			sim:requestMount(ALICE, egg.id, 0, true)
			sim:step(5)
			expect.truthy(sim:getStamina(ALICE, 5) < 50, "drained")
			sim:refillStamina(ALICE, 5)
			expect.near(sim:getStamina(ALICE, 5), 100)
			local changed = firstOfType(sim:takeEvents(), "StaminaChanged")
			expect.truthy(changed, "StaminaChanged")
			-- With the refill, 100 stamina at 13.3 a second lasts the 7 s left of the claim.
			sim:step(12.5)
			expect.equal(#eventsOfType(sim:takeEvents(), "Claimed"), 1, "claimed")
			expect.equal(sim:getRider(ALICE).eggId, egg.id, "and still rolling on it")
		end)
	end)

	describe("RunwaySim: steering and stamina", function()
		it("caps steering at the rider's Agility and keeps the egg on the runway", function()
			local sim = newSim()
			sim:addRider(ALICE, 500, 10, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, egg.id, 1, true)

			-- 0.1 s at 10 studs/s allows 1.5 (with slack) + 2 studs of movement.
			sim:setLateral(ALICE, 20, 1.1)
			expect.near(egg.lateral, 3.5)

			-- Given time, the egg can reach the edge but not pass it.
			sim:setLateral(ALICE, 999, 60)
			local _, _, z = sim:eggCenter(egg, 60)
			expect.near(egg.lateral, Runway.maxLateral(egg.spec.halfLength, z))

			-- Garbage is ignored.
			local before = egg.lateral
			expect.falsy(sim:setLateral(ALICE, 0 / 0, 61))
			expect.falsy(sim:setLateral(ALICE, math.huge, 61))
			expect.equal(egg.lateral, before)
		end)

		it(
			"drives a ridden egg the way its rider turns it, never further than it rolls (decided 4 Dec 2026)",
			function()
				local sim = quiet(newSim())
				sim:addRider(ALICE, 500, Tuning.BASE_AGILITY, 0)
				local egg = sim:spawnEgg(1, 0, "Common")
				expect.truthy(sim:requestMount(ALICE, egg.id, 5, true), "on the egg")
				local speed = egg.spec.rollSpeed
				local z = sim:_eggZ(egg, 5)
				-- Left alone, straight on down the runway, just as before.
				expect.near(sim:_eggZ(egg, 6), z + speed, 1e-6)
				expect.equal(sim:eggHeading(egg), 0)
				-- Turned a quarter, towards +lateral: across the runway, at its own speed.
				expect.truthy(sim:setDrive(ALICE, z, 0, math.pi / 2, 5, 5))
				expect.near(sim:_eggZ(egg, 5.2), z, 1e-6)
				expect.near(sim:eggLateral(egg, 5.2), speed * 0.2, 1e-6)
				expect.near(sim:eggHeading(egg), math.pi / 2)
				-- Turned right round: back up the runway toward the hub, still rolling forward.
				expect.truthy(sim:setDrive(ALICE, z, speed * 0.2, math.pi, 5.2, 5.2))
				expect.near(sim:_eggZ(egg, 6.2), z - speed, 1e-6)
				-- Never further than it could have rolled since the last report.
				sim:setDrive(ALICE, z + 500, 0, 0, 6.3, 6.3)
				expect.truthy(sim:_eggZ(egg, 6.3) <= z + speed * 1.1 * 1.25 + 3 + 1e-6, "cut short")
				-- Nor reported from the future, nor from long ago.
				local before = egg.drive.time
				sim:setDrive(ALICE, sim:_eggZ(egg, 6.4), 0, 0, 99, 6.4)
				expect.near(egg.drive.time, 6.4)
				sim:setDrive(ALICE, sim:_eggZ(egg, 6.5), 0, 0, -99, 6.5)
				expect.truthy(egg.drive.time >= before, "not before the last report")
				-- Garbage is ignored.
				expect.falsy(sim:setDrive(ALICE, 0 / 0, 0, 0, 6.6, 6.6))
				expect.falsy(sim:setDrive(ALICE, z, 0, math.huge, 6.6, 6.6))
				expect.falsy(sim:setDrive(BOB, z, 0, 0, 6.6, 6.6), "not riding")

				-- Off it, the egg rolls on straight down the runway from where it was, without a jump.
				local leftZ, leftLateral = sim:_eggZ(egg, 7), sim:eggLateral(egg, 7)
				sim:requestDismount(ALICE, 7)
				expect.near(sim:_eggZ(egg, 7), leftZ, 1e-6)
				expect.near(sim:eggLateral(egg, 7), leftLateral, 1e-6)
				expect.near(sim:_eggZ(egg, 8), leftZ + speed, 1e-6)
				expect.equal(sim:eggHeading(egg), 0)
			end
		)

		it("turns a ridden egg rolling back into the start of the runway round, away from the hub", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 500, Tuning.BASE_AGILITY, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			expect.truthy(sim:requestMount(ALICE, egg.id, 3, true), "on the egg")
			local z = sim:_eggZ(egg, 3)
			sim:setDrive(ALICE, z, 0, math.pi, 3, 3)
			-- Long enough to have rolled back past the start.
			local back = 3 + z / egg.spec.rollSpeed + 1
			sim:step(back)
			sim:takeEvents()
			expect.truthy(sim:_eggZ(egg, back) >= egg.spec.radius - 1e-6, "no further back than the start")
			expect.truthy(math.cos(sim:eggHeading(egg)) > 0, "turned to roll down the runway again")
		end)

		it("ignores steering from players who are not riding", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			expect.falsy(sim:setLateral(ALICE, 5, 1))
			expect.falsy(sim:setLateral(BOB, 5, 1))
		end)

		it("keeps current stamina when Max Stamina changes", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			sim:setMaxStamina(ALICE, 1000, 5)
			expect.equal(sim:getStamina(ALICE, 5), 100)
			-- Regenerates toward the new maximum at 12% of it per second.
			expect.near(sim:getStamina(ALICE, 6), 220)
			expect.equal(sim:getStamina(ALICE, 60), 1000)
		end)

		it("reports every stamina change so the HUD can follow it", function()
			local sim = newSim()
			sim:addRider(ALICE, 100, 14, 0)
			local joined = firstOfType(sim:takeEvents(), "StaminaChanged")
			expect.equal(joined.value, 100)
			expect.equal(joined.max, 100)

			local egg = sim:spawnEgg(1, 0, "Common")
			sim:requestMount(ALICE, egg.id, 1, true)
			local riding = firstOfType(sim:takeEvents(), "StaminaChanged")
			expect.near(riding.rate, -8)

			sim:requestDismount(ALICE, 2)
			local resting = firstOfType(sim:takeEvents(), "StaminaChanged")
			expect.near(resting.value, 92)
			expect.near(resting.rate, 12)
		end)
	end)

	describe("RunwaySim: riding a pet", function()
		it("costs stamina while riding, and the pet bucks its rider off when it runs out", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:takeEvents()
			expect.truthy(sim:setOnPet(ALICE, true, 0))
			local changed = firstOfType(sim:takeEvents(), "StaminaChanged")
			expect.equal(changed.rate, -Tuning.PET_RIDE_DRAIN)
			expect.near(sim:getStamina(ALICE, 10), 100 - 10 * Tuning.PET_RIDE_DRAIN)

			local emptyAt = 100 / Tuning.PET_RIDE_DRAIN
			sim:step(emptyAt - 0.1)
			expect.equal(#eventsOfType(sim:takeEvents(), "PetBucked"), 0)
			sim:step(emptyAt)
			local events = sim:takeEvents()
			expect.equal(firstOfType(events, "PetBucked").rider, ALICE)
			expect.equal(sim:getRider(ALICE).onPet, false)
			-- Off the pet, stamina comes back as usual.
			expect.truthy(sim:getStamina(ALICE, emptyAt + 1) > 0, "regenerates")
		end)

		it("drains a costlier pet faster, and needs more stamina to get on it", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:takeEvents()
			-- An Eternal pet: 50 stamina a second.
			expect.truthy(sim:setOnPet(ALICE, true, 0, 50))
			expect.equal(firstOfType(sim:takeEvents(), "StaminaChanged").rate, -50)
			sim:step(1.9)
			expect.equal(#eventsOfType(sim:takeEvents(), "PetBucked"), 0)
			sim:step(2)
			expect.equal(firstOfType(sim:takeEvents(), "PetBucked").rider, ALICE, "100 stamina lasts 2 s")
			-- Two seconds of it needs 100 stamina: 3 s of rest (12 a second) is not enough, but a cheap pet will do.
			expect.falsy(sim:setOnPet(ALICE, true, 5, 50), "too tired for the Eternal")
			expect.truthy(sim:setOnPet(ALICE, true, 5, 5), "fine for a Common")
			expect.equal(firstOfType(sim:takeEvents(), "StaminaChanged").rate, -5)
		end)

		it("lets a player with more Max Stamina ride for longer", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:addRider(BOB, 1000, 14, 0)
			sim:setOnPet(ALICE, true, 0)
			sim:setOnPet(BOB, true, 0)
			sim:takeEvents()
			sim:step(100 / Tuning.PET_RIDE_DRAIN)
			local bucked = eventsOfType(sim:takeEvents(), "PetBucked")
			expect.equal(#bucked, 1)
			expect.equal(bucked[1].rider, ALICE)
			sim:step(1000 / Tuning.PET_RIDE_DRAIN)
			expect.equal(firstOfType(sim:takeEvents(), "PetBucked").rider, BOB)
		end)

		it("turns away a player too tired to ride", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:setOnPet(ALICE, true, 0)
			sim:step(100 / Tuning.PET_RIDE_DRAIN)
			sim:takeEvents()
			-- Bucked off with nothing left: back on only once some stamina has come back.
			local now = 100 / Tuning.PET_RIDE_DRAIN
			expect.falsy(sim:setOnPet(ALICE, true, now))
			expect.equal(sim:getRider(ALICE).onPet, false)
			expect.truthy(sim:setOnPet(ALICE, true, now + 2), "rested")
		end)

		it("ends the pet ride when the rider gets on an egg", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 500, 14, 0)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:setOnPet(ALICE, true, 0)
			expect.truthy(sim:requestMount(ALICE, egg.id, 1, true))
			expect.equal(sim:getRider(ALICE).onPet, false)
			sim:requestDismount(ALICE, 3)
			sim:takeEvents()
			sim:step(200)
			expect.equal(#eventsOfType(sim:takeEvents(), "PetBucked"), 0, "no pet to buck")
			expect.truthy(sim:getStamina(ALICE, 4) > sim:getStamina(ALICE, 3), "regenerating, not draining")
		end)

		it("keeps draining from the new value when Max Stamina changes mid-ride", function()
			local sim = quiet(newSim())
			sim:addRider(ALICE, 100, 14, 0)
			sim:setOnPet(ALICE, true, 0)
			sim:setMaxStamina(ALICE, 200, 10) -- 50 left
			sim:refillStamina(ALICE, 10) -- 200
			sim:takeEvents()
			sim:step(10 + 200 / Tuning.PET_RIDE_DRAIN - 0.1)
			expect.equal(#eventsOfType(sim:takeEvents(), "PetBucked"), 0)
			sim:step(10 + 200 / Tuning.PET_RIDE_DRAIN)
			expect.truthy(firstOfType(sim:takeEvents(), "PetBucked"))
		end)

		-- Running into obstacles on a pet (decided 26 Nov 2026: obstacles "temporarily should slow anyone and take a hit
		-- to the players stamina that run into them ... regardless whether on an egg or riding a pet").

		-- The real obstacles, and Alice on a pet costing `drain` a second, with `stamina` to start.
		local function onPetAmongObstacles(stamina, drain)
			local sim = quiet(newSimWithObstacles())
			sim:addRider(ALICE, stamina, 14, 0)
			expect.truthy(sim:setOnPet(ALICE, true, 0, drain))
			sim:takeEvents()
			return sim
		end

		local function anObstacle(zoneId, tier)
			for _, obstacle in Obstacles.all() do
				if obstacle.zone == zoneId and obstacle.tier == tier and obstacle.timing == nil then
					return obstacle
				end
			end
			error(`no {tier} obstacle in zone {zoneId}`)
		end

		-- A pet 4 studs across and 6 long, going 60 studs a second, (dx, dz) from the middle of an obstacle.
		local function petAt(obstacle, dx, dz)
			return { lateral = obstacle.x + (dx or 0), z = obstacle.z + (dz or 0), reachX = 2, reachZ = 3, speed = 60 }
		end

		it("charges a pet rider stamina and knocks down an obstacle their pet runs into", function()
			local sim = onPetAmongObstacles(100, 5)
			local rock = anObstacle(1, "Crash")
			sim:checkPet(ALICE, petAt(rock), 1)
			local events = sim:takeEvents()
			local hit = firstOfType(events, "PetHit")
			expect.truthy(hit, "PetHit")
			expect.equal(hit.rider, ALICE)
			expect.equal(hit.obstacle, rock.id)
			expect.equal(hit.tier, "Crash")
			-- A Crash costs 2.4 seconds of riding: 12 stamina on a Common pet.
			expect.near(hit.cost, 5 * Tuning.HIT_EFFECTS.Crash.stamina * Tuning.PET_HIT_BASIS)
			expect.near(hit.cost, 12)
			expect.equal(hit.slow, Tuning.HIT_EFFECTS.Crash.slow)
			expect.near(sim:getStamina(ALICE, 1), 100 - 5 - 12)
			expect.near(firstOfType(events, "StaminaChanged").rate, -5, 1e-9, "still riding, still draining")
			expect.equal(firstOfType(events, "ObstacleKnocked").obstacle, rock.original)
			-- Still in it a moment later, and the device's report arriving: the same hit, counted once.
			sim:checkPet(ALICE, petAt(rock), 1.1)
			expect.falsy(sim:reportPetHit(ALICE, rock.id, petAt(rock), 1.2))
			expect.equal(#eventsOfType(sim:takeEvents(), "PetHit"), 0)
		end)

		it("believes a pet rider's report only near the obstacle, while it is in the way", function()
			local sim = onPetAmongObstacles(1000, 5)
			local rock = anObstacle(1, "Crash")
			expect.falsy(sim:reportPetHit(ALICE, rock.id, petAt(rock, 0, -200), 1), "far away")
			expect.falsy(sim:reportPetHit(ALICE, 99999, petAt(rock), 1), "no such obstacle")
			expect.falsy(sim:reportPetHit(BOB, rock.id, petAt(rock), 1), "not riding anything")
			sim:addRider(BOB, 1000, 14, 0)
			expect.falsy(sim:reportPetHit(BOB, rock.id, petAt(rock), 1), "not on a pet")
			-- Just short of it, as the server sees the pet a moment late: it counts.
			expect.truthy(sim:reportPetHit(ALICE, rock.id, petAt(rock, 0, -(rock.hz + 23)), 1))

			-- Bob's pet knocks a bush down. Alice's device, which had not heard yet, reports running into it a moment
			-- later: that counts (it goes from Bob's hit). Seconds later it is gone.
			local bush = anObstacle(1, "Bump")
			sim:setOnPet(BOB, true, 0, 5)
			sim:checkPet(BOB, petAt(bush), 2)
			sim:takeEvents()
			expect.truthy(sim:reportPetHit(ALICE, bush.id, petAt(bush), 2 + Tuning.HIT_REPORT_SLACK / 2))
			expect.equal(#eventsOfType(sim:takeEvents(), "ObstacleKnocked"), 0, "already knocked")
			local carol = 303
			sim:addRider(carol, 1000, 14, 0)
			sim:setOnPet(carol, true, 0, 5)
			expect.falsy(sim:reportPetHit(carol, bush.id, petAt(bush), 5), "gone")
			sim:checkPet(carol, petAt(bush), 5)
			expect.equal(#eventsOfType(sim:takeEvents(), "PetHit"), 0)
		end)

		it("bucks a pet rider off when a hit takes the last of their stamina", function()
			local sim = onPetAmongObstacles(100, 5)
			local rock = anObstacle(1, "Crash")
			-- 10.5 stamina left, and a Crash costs 12.
			sim:checkPet(ALICE, petAt(rock), 17.9)
			expect.equal(sim:getStamina(ALICE, 17.9), 0)
			sim:step(17.9)
			expect.equal(firstOfType(sim:takeEvents(), "PetBucked").rider, ALICE)
		end)
	end)

	-- Weights (decided 26 Nov 2026): every egg weighs something, which sets its size and stamina; the heaviest trample
	-- obstacles (Shared/Weight).
	describe("RunwaySim: weights", function()
		local Weights = harness.load("src/shared/Config/Weights")
		local HEAVY = 20_000_000

		-- The obstacle of zone 1 (of a tier, always in the way) nearest the middle of the runway, at least 200 studs
		-- in, so an egg has room to get going.
		local function middleObstacle(tier)
			local best = nil
			for _, obstacle in Obstacles.all() do
				local placed = obstacle.zone == 1
					and obstacle.tier == tier
					and obstacle.timing == nil
					and obstacle.z > Runway.zoneStartZ(1) + 200
				if placed and (best == nil or math.abs(obstacle.x) < math.abs(best.x)) then
					best = obstacle
				end
			end
			assert(best, `no {tier} obstacle in zone 1`)
			return best
		end

		it("rolls every egg a weight, keeps a lineup egg's lap after lap, and passes it on when claimed", function()
			local sim = lapsOnly(RunwaySim.new(half, CLEAR_RUNWAY, function()
				return 1234
			end))
			sim:step(0)
			local events = sim:takeEvents()
			for _, rolled in firstOfType(events, "LineupRolled").eggs do
				expect.equal(rolled.kg, 1234)
			end
			local spawned = firstOfType(events, "EggSpawned")
			expect.equal(spawned.egg.kg, 1234)
			local egg = sim:getEgg(spawned.egg.id)
			expect.equal(egg.spec.kg, 1234)
			local Rarities = harness.load("src/shared/Config/Rarities")
			expect.near(egg.spec.radius, Weight.eggRadius(1234) * Rarities.Info[egg.rarity].size)
			-- Its next lap: the same weight.
			local slot = egg.slot
			sim:step(slot.nextLaunch)
			for _, event in eventsOfType(sim:takeEvents(), "EggSpawned") do
				if sim:getEgg(event.egg.id).slot == slot then
					expect.equal(event.egg.kg, 1234)
				end
			end
			-- A forced weight, and a sim without a weigher: every egg typical.
			expect.equal(quiet(newSim()):spawnEgg(1, 0, "Common").spec.kg, Weights.TYPICAL_KG)
			local heavy = sim:spawnEgg(1, 0, "Common", nil, nil, HEAVY)
			expect.equal(heavy.spec.kg, HEAVY)
			expect.truthy(heavy.spec.tramples)
			-- Claimed: the weight goes with it into the inventory.
			sim:addRider(ALICE, 1e6, 14, 0)
			expect.truthy(sim:requestMount(ALICE, heavy.id, 0, true))
			sim:step(heavy.spec.claimTime + 0.1)
			expect.equal(firstOfType(sim:takeEvents(), "Claimed").kg, HEAVY)
		end)

		it("makes a heavier egg bigger and hungrier for stamina, within its zone's range", function()
			local sim = quiet(newSim())
			local light = sim:spawnEgg(1, 0, "Rare", nil, nil, 100)
			local heavy = sim:spawnEgg(1, 0, "Rare", nil, nil, 49_999_999)
			expect.truthy(heavy.spec.radius > light.spec.radius * 5)
			expect.truthy(heavy.spec.requirement > light.spec.requirement)
			expect.truthy(heavy.spec.drain > light.spec.drain)
			expect.truthy(
				heavy.spec.requirement <= Zones.List[2].stamina.Common,
				"no more than the next zone's easiest"
			)
		end)

		it(
			"lets eggs nobody is riding, however heavy, roll straight through obstacles without knocking them",
			function()
				local sim = quiet(newSimWithObstacles())
				local rock = middleObstacle("Crash")
				local placement = { z = rock.z - 120, lateral = rock.x }
				for _, kg in { Weights.TYPICAL_KG, HEAVY } do
					local egg = sim:spawnEgg(1, 0, "Common", nil, placement, kg)
					expect.equal(#egg.path.moves, 0, "straight on")
					expect.near(sim:eggLateral(egg, (rock.z - egg.startZ) / egg.spec.rollSpeed), rock.x, 1e-6)
				end
				sim:takeEvents()
				for t = 0, 40 do
					sim:step(t / 2)
				end
				expect.equal(#eventsOfType(sim:takeEvents(), "ObstacleKnocked"), 0, "the rock stays where it is")
			end
		)

		it(
			"let an egg heavy enough roll straight through obstacles nobody was riding it into, knocking them flat (shelved)",
			withSteering(function()
				local sim = quiet(newSimWithObstacles())
				local rock = middleObstacle("Crash")
				local placement = { z = rock.z - 120, lateral = rock.x }
				local egg = sim:spawnEgg(1, 0, "Common", nil, placement, HEAVY)
				expect.equal(#egg.path.moves, 0, "straight on")
				sim:takeEvents()
				local arrive = (rock.z - egg.startZ) / egg.spec.rollSpeed
				sim:step(arrive)
				local knocked = eventsOfType(sim:takeEvents(), "ObstacleKnocked")
				local found = false
				for _, event in knocked do
					found = found or event.obstacle == rock.original
				end
				expect.truthy(found, "the rock is knocked flat")
				-- An ordinary egg sent the same way swerves round it and knocks nothing.
				local other = quiet(newSimWithObstacles())
				local ordinary = other:spawnEgg(1, 0, "Common", nil, placement, Weights.TYPICAL_KG)
				other:takeEvents()
				other:step((rock.z - ordinary.startZ) / ordinary.spec.rollSpeed)
				expect.equal(#eventsOfType(other:takeEvents(), "ObstacleKnocked"), 0)
			end)
		)

		it("costs the rider of an egg heavy enough nothing when it tramples an obstacle", function()
			local sim = quiet(newSimWithObstacles())
			local rock = middleObstacle("Crash")
			sim:addRider(ALICE, 1e7, 1000, 0)
			local egg = sim:spawnEgg(1, 0, "Rare", nil, nil, HEAVY)
			local arrive = (rock.z - egg.startZ) / egg.spec.rollSpeed
			local mountAt = math.max(0, arrive - 2)
			sim:requestMount(ALICE, egg.id, mountAt, true)
			sim:setLateral(ALICE, rock.x, (mountAt + arrive) / 2)
			sim:takeEvents()
			local before = sim:getStamina(ALICE, arrive)
			expect.truthy(sim:reportHit(ALICE, rock.id, arrive))
			local events = sim:takeEvents()
			expect.truthy(firstOfType(events, "ObstacleHit").trampled)
			expect.equal(firstOfType(events, "ObstacleKnocked").obstacle, rock.original)
			expect.falsy(firstOfType(events, "EggSlowed"), "not slowed")
			expect.near(sim:getStamina(ALICE, arrive), before, 1e-9, "no stamina lost")
			expect.equal(sim:getRider(ALICE).eggId, egg.id, "still riding")
		end)

		it("lets a pet trample obstacles around its size or smaller for nothing, and not bigger ones", function()
			-- Decided 27 Nov 2026: "pets can trample any obstacle that is around their size or smaller, any obstacles
			-- bigger, would have the normal effect".
			local rock = middleObstacle("Crash")
			local size = Obstacles.bulk(rock)
			-- Alice's pet, `bulk` studs big, runs into the rock.
			local function runInto(bulk)
				local sim = quiet(newSimWithObstacles())
				sim:addRider(ALICE, 100, 14, 0)
				expect.truthy(sim:setOnPet(ALICE, true, 0, 5))
				sim:takeEvents()
				local spot = { lateral = rock.x, z = rock.z, reachX = 10, reachZ = 20, speed = 60, bulk = bulk }
				sim:checkPet(ALICE, spot, 1)
				return sim, sim:takeEvents()
			end

			-- As big as the rock: trampled flat, for nothing.
			local sim, events = runInto(size)
			local hit = firstOfType(events, "PetHit")
			expect.truthy(hit.trampled)
			expect.equal(hit.cost, 0)
			expect.equal(hit.slow, 0)
			expect.equal(firstOfType(events, "ObstacleKnocked").obstacle, rock.original)
			expect.near(sim:getStamina(ALICE, 1), 100 - 5, 1e-9, "only the riding itself")
			-- A little smaller than it, "around their size": still trampled.
			_, events = runInto(size / Obstacles.Config.PET_TRAMPLE_MARGIN * 1.01)
			expect.truthy(firstOfType(events, "PetHit").trampled, "around its size")

			-- Clearly smaller: the usual hit, knocked down all the same.
			sim, events = runInto(size / 2)
			hit = firstOfType(events, "PetHit")
			expect.falsy(hit.trampled)
			expect.near(hit.cost, 12)
			expect.equal(hit.slow, Tuning.HIT_EFFECTS.Crash.slow)
			expect.equal(firstOfType(events, "ObstacleKnocked").obstacle, rock.original)
			expect.near(sim:getStamina(ALICE, 1), 100 - 5 - 12, 1e-9)
		end)

		it("sizes every obstacle kind, shelved ones too, bigger ones bigger", function()
			local config = Obstacles.Config
			for name, kind in config.Kinds do
				local measured = config.BULK[name]
				expect.truthy(measured, `{name} has a size`)
				expect.truthy(measured.bulk > 0 and measured.growth >= 0 and measured.growth <= 1.2, name)
				local small = { kind = name, hx = kind.hx * 0.8 }
				local big = { kind = name, hx = kind.hx * 2 }
				expect.truthy(Obstacles.bulk(big) >= Obstacles.bulk(small), `{name} no smaller when bigger`)
			end
			-- A pet's size is the cube root of its box, the way its weight sizes it (Config/Weights.PET_BULK).
			expect.near(Obstacles.petBulk(2, 4, 8), 4)
			expect.equal(Obstacles.petTramples(Obstacles.all()[1], nil), false, "no size, no trampling")
		end)

		it("lets no pet trample a giant tree, and bigger pets trample more", function()
			-- Every pet in the game, at every weight from the lightest to the heaviest (Config/Weights): how big it is
			-- drawn (Shared/PetRig sizes it the same way).
			local PetModels = harness.load("src/shared/PetModels")
			local weights = Weight.Config
			local function petBulk(kind, kg)
				local design = PetModels.get(kind)
				local build = (design.size[1] * design.size[2] * design.size[3]) ^ (1 / 3) * design.scale
				return build * Weight.petScale(build, kg)
			end
			local function share(bulk, zoneId)
				local trampled, count = 0, 0
				for _, obstacle in Obstacles.all() do
					if obstacle.zone == zoneId then
						count += 1
						if Obstacles.petTramples(obstacle, bulk) then
							trampled += 1
						end
					end
				end
				return trampled / count
			end
			local trees = {}
			for _, obstacle in Obstacles.all() do
				if obstacle.kind == "GiantTree" then
					table.insert(trees, obstacle)
				end
			end
			expect.truthy(#trees > 0, "giant trees")
			local weightsToTry = { weights.MIN_KG, 10_000, weights.TYPICAL_KG, 1_000_000, 20_000_000, weights.MAX_KG }
			for _, kind in PetModels.all() do
				local last = -1
				for _, kg in weightsToTry do
					local bulk = petBulk(kind, kg)
					for _, tree in trees do
						expect.falsy(Obstacles.petTramples(tree, bulk), `{kind} at {kg} kg tramples a giant tree`)
					end
					-- Heavier pets are drawn bigger, so they trample at least as much.
					local now = share(bulk, 7)
					expect.truthy(now >= last, `{kind} tramples less at {kg} kg`)
					last = now
				end
				-- The lightest pets trample only the smaller things; the heaviest nearly everything else.
				expect.truthy(share(petBulk(kind, weights.MIN_KG), 5) < 0.5, `{kind} at its lightest`)
				expect.truthy(share(petBulk(kind, weights.MAX_KG), 5) > 0.9, `{kind} at its heaviest`)
			end
			-- Giant trees are never trampled because of the rule (Config/Obstacles.NEVER_TRAMPLED), checked above at every
			-- weight, not because every pet is smaller than them. Since the biggest pets were made 50% larger (28 Nov
			-- 2026), the heaviest Lava Dragons, Leviathans and others are drawn bulkier than the smallest giant trees.
		end)
	end)

	describe("RunwaySim: server luck", function()
		it("rolls rarer eggs while luck is boosted", function()
			-- With every random number at 0.5, a Forest egg is Common at normal luck and Uncommon at x4.
			local sim = newSim()
			expect.equal(sim:spawnEgg(1, 0).rarity, "Common")
			sim:setLuck(4)
			expect.equal(sim:spawnEgg(1, 0).rarity, "Uncommon")
			sim:setLuck(1)
			expect.equal(sim:spawnEgg(1, 0).rarity, "Common")
		end)

		it("ignores luck below 1 or not a number", function()
			local sim = newSim()
			sim:setLuck(0.25)
			expect.equal(sim.luck, 1)
			sim:setLuck(0 / 0)
			expect.equal(sim.luck, 1)
		end)
	end)
end
