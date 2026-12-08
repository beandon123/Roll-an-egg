--!nocheck
-- Tests for the server events (decided 1 Dec 2026; Config/Events): the Titan Egg (its egg's size, speed and stamina,
-- which egg it is, landing, laps, trampling, claiming) and Magma Rain (meteors, knocking riders off, magma eggs).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggSpec = harness.load("src/shared/EggSpec")
	local Events = harness.load("src/shared/Config/Events")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Runway = harness.load("src/shared/Runway")
	local RunwaySim = harness.load("src/server/Logic/RunwaySim")
	local Tuning = harness.load("src/shared/Config/Tuning")
	local Weight = harness.load("src/shared/Weight")
	local Zones = harness.load("src/shared/Config/Zones")

	local ALICE, BOB = 101, 202
	local PREHISTORIC = 7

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

	-- A sim on a runway without obstacles, with no lineup or mid-cycle eggs, whose random numbers are all `value`
	-- (0.5 if not given: eggs land on the centre line).
	local function quietSim(value)
		local sim = RunwaySim.new(function()
			return value or 0.5
		end, CLEAR_RUNWAY)
		sim.lineup = {}
		for zoneId = 1, Runway.ZONE_COUNT do
			sim.nextWildAt[zoneId] = math.huge
		end
		sim.nextRareRollAt = math.huge
		sim.startEggGap = math.huge
		return sim
	end

	local function ofType(events, eventType)
		local list = {}
		for _, event in events do
			if event.type == eventType then
				table.insert(list, event)
			end
		end
		return list
	end

	local function firstOfType(events, eventType)
		return ofType(events, eventType)[1]
	end

	-- The heaviest any runway egg can be, and the most stamina any egg of a zone can need.
	local HEAVIEST_RUNWAY = 49_999_999

	describe("Titan eggs", function()
		it("are the eggs of 50 million kg and up", function()
			expect.falsy(Weight.isTitanic(HEAVIEST_RUNWAY))
			expect.truthy(Weight.isTitanic(50_000_000))
			expect.truthy(Weight.isTitanic(99_000_000))
			expect.falsy(EggSpec.get(1, "Common", HEAVIEST_RUNWAY).titan)
			expect.truthy(EggSpec.get(1, "Common", 50_000_000).titan)
			expect.truthy(EggSpec.get(1, "Common", 50_000_000).tramples)
		end)

		it(
			"are much bigger than any other egg, and vary with their weight, but never wider than most of their zone",
			function()
				local biggestRunway = 0
				for zoneId, zone in Zones.List do
					for rarity in zone.stamina do
						biggestRunway = math.max(biggestRunway, EggSpec.get(zoneId, rarity, HEAVIEST_RUNWAY).radius)
					end
				end
				for zoneId, zone in Zones.List do
					local widest = Runway.zoneWidth(zoneId) * Events.TITAN.maxWidthShare / 2
					for rarity in zone.stamina do
						local light = EggSpec.get(zoneId, rarity, 50_000_000)
						local heavy = EggSpec.get(zoneId, rarity, 99_000_000)
						expect.truthy(light.radius > biggestRunway * 1.4, `{zone.name} {rarity}: {light.radius}`)
						expect.truthy(heavy.radius >= light.radius)
						expect.truthy(heavy.halfLength <= widest + 1e-9, `{zone.name} {rarity} fits its zone`)
					end
				end
				-- In a wide zone the weight shows: twice the size of a runway egg of that weight.
				local light = EggSpec.get(PREHISTORIC, "Epic", 50_000_000)
				local heavy = EggSpec.get(PREHISTORIC, "Epic", 99_000_000)
				expect.near(light.radius, Weight.eggRadius(50_000_000) * Rarities.Info.Epic.size * Events.TITAN.size)
				expect.truthy(heavy.radius > light.radius * 1.3, "the heaviest clearly bigger")
			end
		)

		it("roll a little faster than their rarity, and take twice as long to claim", function()
			local spec = EggSpec.get(PREHISTORIC, "Legendary", 70_000_000)
			expect.equal(spec.rollSpeed, math.round(Rarities.Info.Legendary.rollSpeed * Events.TITAN.speed))
			expect.equal(spec.claimTime, Rarities.Info.Legendary.claimTime * Events.TITAN.claimTime)
		end)

		it("need more stamina than any other egg of their zone, but not much more", function()
			for zoneId, zone in Zones.List do
				local _, hardest = EggSpec.staminaRange(zoneId)
				for rarity in zone.stamina do
					for _, kg in { 50_000_000, 75_000_000, 99_000_000 } do
						local need = EggSpec.get(zoneId, rarity, kg).requirement
						expect.truthy(need > hardest, `{zone.name} {rarity} {kg}: {need} over {hardest}`)
						expect.truthy(
							need <= hardest * Events.TITAN.stamina.most + 1,
							`{zone.name} {rarity}: not much more`
						)
					end
				end
			end
			-- Rarer and heavier Titans need more.
			expect.truthy(
				EggSpec.requirement(1, "Mythic", 50_000_000) > EggSpec.requirement(1, "Common", 50_000_000),
				"rarer"
			)
			expect.truthy(
				EggSpec.requirement(1, "Common", 99_000_000) > EggSpec.requirement(1, "Common", 50_000_000),
				"heavier"
			)
			-- The commonest, lightest and the rarest, heaviest of the Forest's.
			local _, forestHardest = EggSpec.staminaRange(1)
			expect.equal(
				EggSpec.requirement(1, "Common", 50_000_000),
				math.round(forestHardest * Events.TITAN.stamina.least)
			)
			expect.equal(
				EggSpec.requirement(1, "Mythic", 99_000_000),
				math.round(forestHardest * Events.TITAN.stamina.most)
			)
		end)

		it("can be any of their zone's eggs, each rarity less likely than the one before", function()
			for zoneId, zone in Zones.List do
				local odds = EggSpec.titanOdds(zoneId)
				local total, last = 0, math.huge
				local seen = {}
				for _, entry in odds do
					total += entry.chance
					expect.truthy(entry.chance > 0 and entry.chance < last, `{zone.name} {entry.rarity}`)
					last = entry.chance
					seen[entry.rarity] = true
				end
				expect.near(total, 1, 1e-9, zone.name)
				for _, entry in zone.eggs do
					expect.truthy(seen[entry.rarity], `{zone.name}'s {entry.egg} can be a Titan`)
				end
			end
			-- Tilted toward the rarer: a Forest Titan is more often Rare than a Forest runway egg is.
			local rare = 0
			for _, entry in EggSpec.titanOdds(1) do
				if entry.rarity == "Rare" then
					rare = entry.chance
				end
			end
			local weights = Zones.List[1].weights
			local runwayTotal = 0
			for _, weight in weights do
				runwayTotal += weight
			end
			expect.truthy(rare > weights.Rare / runwayTotal, "tilted toward rarer eggs")
		end)

		it("picks one of the zone's eggs of the rarity it rolls", function()
			for zoneId, zone in Zones.List do
				for step = 0, 19 do
					local rarity, kind = EggSpec.rollTitan(zoneId, step / 20, 0.99)
					expect.truthy(table.find(EggSpec.eggsOf(zoneId, rarity), kind), `{zone.name}: {kind}`)
				end
				local rarest = EggSpec.titanOdds(zoneId)
				expect.equal((EggSpec.rollTitan(zoneId, 0.999999, 0)), rarest[#rarest].rarity)
				expect.equal((EggSpec.rollTitan(zoneId, 0, 0)), rarest[1].rarity)
			end
		end)
	end)

	describe("the Titan Egg event", function()
		it("lands one Titan egg at the start of its zone, and announces it", function()
			local sim = quietSim()
			local egg = sim:startTitan(PREHISTORIC, "Legendary", "Triceratops", 60_000_000, 10)
			expect.truthy(egg)
			expect.truthy(egg.spec.titan)
			expect.equal(egg.startZ, EggSpec.get(PREHISTORIC, "Legendary", 60_000_000).startZ)
			local events = sim:takeEvents()
			local landed = firstOfType(events, "TitanLanded")
			expect.equal(landed.id, egg.id)
			expect.equal(landed.zone, PREHISTORIC)
			expect.truthy(landed.first)
			expect.equal(firstOfType(events, "EggSpawned").announce, false, "no rare-egg alert on top")
			expect.equal(sim:getTitans()[1].eggId, egg.id)
			-- Not an egg of that zone: refused.
			expect.falsy(sim:startTitan(1, "Legendary", "Triceratops", 60_000_000, 10))
		end)

		it("can have several Titan eggs on at once, each won on its own", function()
			local sim = quietSim()
			local first = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			local second = sim:startTitan(5, "Rare", "Turtle", 70_000_000, 0)
			expect.truthy(first and second)
			expect.equal(#sim:getTitans(), 2)
			local landed = ofType(sim:takeEvents(), "TitanLanded")
			expect.equal(#landed, 2)
			expect.truthy(landed[1].titanId ~= landed[2].titanId)
			-- Claiming one leaves the other on.
			sim:addRider(ALICE, 1e9, Tuning.BASE_AGILITY, 0)
			expect.truthy((sim:requestMount(ALICE, second.id, 1, true)))
			sim:step(1 + second.spec.claimTime + 0.01)
			local won = firstOfType(sim:takeEvents(), "TitanClaimed")
			expect.equal(won.titanId, landed[2].titanId)
			local left = sim:getTitans()
			expect.equal(#left, 1)
			expect.equal(left[1].eggId, first.id)
			-- Stopping the event stops them all.
			sim:stopTitan()
			expect.equal(#sim:getTitans(), 0)
		end)

		it("is always a Titanic weight", function()
			local sim = quietSim()
			local egg = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 1000, 0)
			expect.equal(egg.spec.kg, 50_000_000)
		end)

		it("rolls down its zone lap after lap, and lands again a few seconds after cracking", function()
			local sim = quietSim()
			local egg = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			sim:takeEvents()
			local lap = (egg.fadeZ - egg.startZ) / egg.spec.rollSpeed
			sim:step(lap + 0.1)
			expect.falsy(sim:getEgg(egg.id), "faded at the end of its lap")
			sim:step(lap + 0.2)
			local again = firstOfType(sim:takeEvents(), "TitanLanded")
			expect.truthy(again, "lands again")
			expect.falsy(again.first)
			-- A rider runs out of stamina on it: it cracks and comes back EGG_RESPAWN_DELAY later.
			local titanEgg = sim:getEgg(again.id)
			local t = lap + 1
			sim:addRider(ALICE, titanEgg.spec.requirement * 0.1, Tuning.BASE_AGILITY, t)
			expect.truthy((sim:requestMount(ALICE, again.id, t, true)))
			local thrownAt = sim:getRider(ALICE).ride.emptyAt
			sim:step(thrownAt + 0.01)
			sim:step(thrownAt + Tuning.CRACK_BOUNCE_TIME + 0.02)
			expect.falsy(sim:getEgg(again.id), "cracked")
			sim:takeEvents()
			sim:step(thrownAt + Tuning.CRACK_BOUNCE_TIME + 1)
			expect.falsy(firstOfType(sim:takeEvents(), "TitanLanded"), "not back yet")
			sim:step(thrownAt + Tuning.CRACK_BOUNCE_TIME + Tuning.EGG_RESPAWN_DELAY + 0.1)
			expect.truthy(firstOfType(sim:takeEvents(), "TitanLanded"), "back after the delay")
		end)

		it("is won once: claimed, it lands no more", function()
			local sim = quietSim()
			local egg = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 99_000_000, 0)
			sim:addRider(ALICE, 1e9, Tuning.BASE_AGILITY, 0)
			expect.truthy((sim:requestMount(ALICE, egg.id, 1, true)))
			sim:takeEvents()
			sim:step(1 + egg.spec.claimTime + 0.01)
			local events = sim:takeEvents()
			local claimed = firstOfType(events, "Claimed")
			expect.truthy(claimed)
			expect.truthy(claimed.titan)
			expect.equal(claimed.kg, 99_000_000)
			local won = firstOfType(events, "TitanClaimed")
			expect.equal(won.rider, ALICE)
			expect.equal(won.kind, "Raptor")
			sim:requestDismount(ALICE, 20)
			sim:step(20.1)
			sim:step(20.2)
			expect.falsy(firstOfType(sim:takeEvents(), "TitanLanded"), "no more Titans")
		end)

		it("ends when the runway closes", function()
			local sim = quietSim()
			local egg = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			sim:takeEvents()
			sim:setPhase("Closed")
			expect.falsy(sim:getEgg(egg.id))
			expect.equal(#sim:getTitans(), 0)
			sim:setPhase("Open")
			sim.lineup = {}
			sim:step(1)
			expect.falsy(firstOfType(sim:takeEvents(), "TitanLanded"))
		end)

		it("flattens an egg it catches up with, and the egg comes back like a cracked one", function()
			local sim = quietSim()
			local titan = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			local t = 2
			local titanZ = titan.startZ + titan.spec.rollSpeed * t
			local slow =
				sim:spawnEgg(PREHISTORIC, t, "Epic", "Pteranodon", { z = titanZ + titan.spec.radius, lateral = 0 })
			sim:takeEvents()
			sim:step(t + 0.01)
			local left = firstOfType(sim:takeEvents(), "EggLeft")
			expect.truthy(left, "flattened")
			expect.equal(left.id, slow.id)
			expect.truthy(left.cracking)
		end)

		it("lets a faster egg ahead of it get away", function()
			local sim = quietSim()
			local titan = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			local t = 2
			local titanZ = titan.startZ + titan.spec.rollSpeed * t
			local fast =
				sim:spawnEgg(PREHISTORIC, t, "Eternal", "Mosasaurus", { z = titanZ + titan.spec.radius, lateral = 0 })
			expect.truthy(fast.spec.rollSpeed > titan.spec.rollSpeed)
			sim:takeEvents()
			sim:step(t + 0.01)
			expect.falsy(firstOfType(sim:takeEvents(), "EggLeft"))
		end)

		it("flattens whatever is under it as it lands", function()
			local sim = quietSim()
			local under = sim:spawnEgg(PREHISTORIC, 0, "Eternal", "Mosasaurus")
			sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			sim:takeEvents()
			sim:step(0.1)
			local left = firstOfType(sim:takeEvents(), "EggLeft")
			expect.truthy(left)
			expect.equal(left.id, under.id)
		end)

		it("knocks a rider off the egg it rolls over", function()
			local sim = quietSim()
			local titan = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			local t = 2
			local titanZ = titan.startZ + titan.spec.rollSpeed * t
			local ridden =
				sim:spawnEgg(PREHISTORIC, t, "Epic", "Pteranodon", { z = titanZ + titan.spec.radius, lateral = 0 })
			sim:addRider(BOB, 1e9, Tuning.BASE_AGILITY, 0)
			expect.truthy((sim:requestMount(BOB, ridden.id, t, true)))
			sim:takeEvents()
			sim:step(t + 0.01)
			local events = sim:takeEvents()
			local ended = firstOfType(events, "RideEnded")
			expect.equal(ended.rider, BOB)
			expect.equal(ended.reason, "Trampled")
			expect.truthy(firstOfType(events, "EggLeft").cracking, "their egg is flattened")
			expect.truthy(sim:getRider(BOB).stunnedUntil > t, "stunned for a moment")
		end)

		it("knocks anyone on a pet in its way off it", function()
			local sim = quietSim()
			local titan = sim:startTitan(PREHISTORIC, "Epic", "Raptor", 60_000_000, 0)
			sim:addRider(ALICE, 1000, Tuning.BASE_AGILITY, 0)
			expect.truthy(sim:setOnPet(ALICE, true, 1, 5))
			local titanZ = titan.startZ + titan.spec.rollSpeed * 2
			sim:checkPet(ALICE, { lateral = 0, z = titanZ + titan.spec.radius, reachX = 3, reachZ = 6, speed = 60 }, 2)
			sim:takeEvents()
			sim:step(2.01)
			local knocked = firstOfType(sim:takeEvents(), "PetKnocked")
			expect.truthy(knocked)
			expect.equal(knocked.rider, ALICE)
			expect.equal(knocked.by, "Titan")
			expect.falsy(sim:getRider(ALICE).onPet)
			-- Someone on a pet well clear of it is left alone.
			sim:addRider(BOB, 1000, Tuning.BASE_AGILITY, 2)
			sim:setOnPet(BOB, true, 2, 5)
			sim:checkPet(BOB, { lateral = 0, z = titanZ + 400, reachX = 3, reachZ = 6, speed = 60 }, 2.02)
			sim:step(2.03)
			expect.falsy(firstOfType(sim:takeEvents(), "PetKnocked"))
		end)
	end)

	describe("getting on a Titan egg", function()
		local JumpAim = harness.load("src/shared/JumpAim")

		it("lets the jump magnet take hold from beside it at any height, and pull the jumper up onto it", function()
			local spec = EggSpec.get(PREHISTORIC, "Epic", 80_000_000)
			local seatY = 10 + spec.radius * 2 + 3
			local titan = {
				id = 1,
				x = 0,
				z = 0,
				seatY = seatY,
				speed = spec.rollSpeed,
				halfLength = spec.halfLength,
				radius = spec.radius,
				tall = true,
			}
			-- A leaping player low down beside it, far below its middle.
			local jumper = {
				x = 0,
				y = 18,
				z = -spec.radius - 4,
				vx = 0,
				vy = 30,
				vz = 66,
				gravity = 40,
			}
			expect.truthy(jumper.y < seatY - spec.radius, "below its middle")
			expect.truthy(JumpAim.inMagnetRange(jumper, titan, Tuning.JUMP_MAGNET_RANGE, Tuning.JUMP_MAGNET_HEIGHT))
			-- Not so for an ordinary egg: the jumper must be up level with its middle.
			local ordinary = table.clone(titan)
			ordinary.tall = nil
			expect.falsy(JumpAim.inMagnetRange(jumper, ordinary, Tuning.JUMP_MAGNET_RANGE, Tuning.JUMP_MAGNET_HEIGHT))
			-- The circle picks it, and the pull lifts them toward its top.
			expect.equal(JumpAim.pick(jumper, { titan }, nil, Tuning.JUMP_AIM_RANGE, 3, 3), 1)
			local _, up = JumpAim.pull(jumper, titan, Tuning.JUMP_MAGNET_PULL, Tuning.JUMP_MAGNET_TALL_SPEED)
			expect.truthy(up > 0, "pulled up")
		end)
	end)

	describe("magma eggs", function()
		local EggModels = harness.load("src/shared/EggModels")

		it("draws every egg black with glowing cracks, a fiery light and embers, and holds together", function()
			for _, entry in EggModels.lineup() do
				local plain = EggModels.get(entry.kind)
				local magma = EggModels.get(entry.kind, "Molten")
				expect.truthy(magma, entry.kind)
				expect.equal(magma.loose, 0, `{entry.kind}: nothing floating`)
				expect.truthy(#magma.boxes <= #plain.boxes + 90, `{entry.kind}: {#magma.boxes} boxes`)
				local glowing, black = 0, 0
				for _, box in magma.boxes do
					if box.material == "Neon" then
						glowing += 1
					elseif box.color[1] < 60 and box.color[2] < 40 then
						black += 1
					end
				end
				expect.truthy(glowing >= 3, `{entry.kind}: glowing cracks`)
				expect.truthy(black >= 1, `{entry.kind}: a black shell`)
				expect.equal(magma.particles.style, "Embers")
				expect.truthy(magma.light)
			end
			-- The plain egg is untouched.
			expect.truthy(EggModels.get("Leafy") ~= EggModels.get("Leafy", "Molten"))
			expect.equal(EggModels.get("Leafy", "Gold"), EggModels.get("Leafy"), "other mutations draw as usual")
		end)
	end)

	describe("Magma Rain", function()
		-- Steps the sim on until a meteor falls, and returns it.
		local function nextMeteor(sim, from)
			for step = 0, 200 do
				local t = from + step * 0.1
				sim:step(t)
				local falling = firstOfType(sim:takeEvents(), "MeteorFalling")
				if falling then
					return falling.meteor, t
				end
			end
			return nil
		end

		it("drops meteors now and then, each landing a few seconds after its marker shows", function()
			local sim = quietSim(0.1)
			sim:spawnEgg(1, 0, "Common")
			sim:setMagmaRain(true, 0)
			local count = 0
			local landAt
			for step = 0, 200 do
				local t = step * 0.1
				sim:step(t)
				for _, event in ofType(sim:takeEvents(), "MeteorFalling") do
					count += 1
					expect.near(event.meteor.landAt, t + Events.MAGMA.warning, 1e-9)
					landAt = event.meteor.landAt
				end
			end
			-- 20 seconds of rain (while the egg is still on the runway to aim at) at about one every
			-- Events.MAGMA.meteorEvery seconds (gaps of 0.6 of it with these random numbers).
			expect.truthy(count >= 20 / Events.MAGMA.meteorEvery, `{count} meteors`)
			expect.truthy(landAt)
			sim:setMagmaRain(false, 20)
			sim:step(30)
			sim:step(31)
			expect.falsy(firstOfType(sim:takeEvents(), "MeteorFalling"), "none once it stops")
		end)

		it("may turn an egg nobody is riding into a magma egg, which hatches Molten", function()
			-- Decided 2 Dec 2026: 40% of the eggs nobody is riding that a meteor hits turn to magma (it was 30%).
			expect.equal(Events.MAGMA.moltenChance, 0.4)
			-- random 0.3: it lands a little behind the egg, still on it, and the chance comes up.
			local sim = quietSim(0.3)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:setMagmaRain(true, 0)
			local meteor = nextMeteor(sim, 0)
			expect.truthy(meteor, "aimed at the egg")
			sim:step(meteor.landAt + 0.01)
			local mutated = firstOfType(sim:takeEvents(), "EggMutated")
			expect.truthy(mutated)
			expect.equal(mutated.id, egg.id)
			expect.equal(mutated.variant, "Molten")
			expect.equal(sim:getEgg(egg.id).variant, "Molten")
			expect.equal(sim:snapshot()[1].variant, "Molten", "late joiners see it")
			-- Claimed, it goes into the inventory a magma egg.
			sim:setMagmaRain(false, meteor.landAt)
			local t = meteor.landAt + 0.1
			sim:addRider(ALICE, 1e6, Tuning.BASE_AGILITY, t)
			expect.truthy((sim:requestMount(ALICE, egg.id, t, true)))
			sim:step(t + egg.spec.claimTime + 0.01)
			expect.equal(firstOfType(sim:takeEvents(), "Claimed").variant, "Molten")
		end)

		it("leaves an egg as it is when the chance does not come up", function()
			-- random 0.6: it lands a little in front of the egg, on it, but the chance does not come up.
			local sim = quietSim(0.6)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:setMagmaRain(true, 0)
			local meteor = nextMeteor(sim, 0)
			sim:step(meteor.landAt + 0.01)
			expect.falsy(firstOfType(sim:takeEvents(), "EggMutated"))
			expect.equal(sim:getEgg(egg.id).variant, nil)
		end)

		it("knocks a rider off their egg, which rolls on and does not turn to magma", function()
			local sim = quietSim(0.4)
			local egg = sim:spawnEgg(1, 0, "Common")
			sim:addRider(ALICE, 1e6, Tuning.BASE_AGILITY, 0)
			expect.truthy((sim:requestMount(ALICE, egg.id, 0, true)))
			sim:setWatchers({ { id = ALICE, lateral = 0, z = egg.startZ } })
			sim:setMagmaRain(true, 0)
			local meteor = nextMeteor(sim, 0)
			expect.truthy(meteor)
			sim:step(meteor.landAt + 0.01)
			local events = sim:takeEvents()
			local ended = firstOfType(events, "RideEnded")
			expect.truthy(ended, "knocked off")
			expect.equal(ended.reason, "Knocked")
			expect.falsy(firstOfType(events, "EggLeft").cracking, "the egg rolls on")
			expect.falsy(firstOfType(events, "EggMutated"), "it was being ridden")
			expect.truthy(sim:getEgg(egg.id))
		end)

		it("knocks a rider off their pet", function()
			local sim = quietSim(0.1)
			sim:addRider(ALICE, 1000, Tuning.BASE_AGILITY, 0)
			expect.truthy(sim:setOnPet(ALICE, true, 0, 5))
			local spot = { lateral = 0, z = 500, reachX = 3, reachZ = 6, speed = 0 }
			sim:checkPet(ALICE, spot, 0)
			sim:setWatchers({ { id = ALICE, lateral = 0, z = 500 } })
			-- An egg rolling in front of them, whose path the meteor lands on.
			sim:spawnEgg(1, 0, "Common", nil, { z = 540, lateral = 0 })
			sim:setMagmaRain(true, 0)
			local meteor = nextMeteor(sim, 0)
			expect.truthy(meteor, "on the egg's path")
			-- Where it lands as it lands.
			local landed = { lateral = meteor.lateral, z = meteor.z, reachX = 3, reachZ = 6, speed = 0 }
			sim:checkPet(ALICE, landed, meteor.landAt)
			sim:step(meteor.landAt + 0.01)
			local knocked = firstOfType(sim:takeEvents(), "PetKnocked")
			expect.truthy(knocked)
			expect.equal(knocked.by, "Meteor")
			expect.falsy(sim:getRider(ALICE).onPet)
		end)

		it("lands on the path of an egg rolling in front of a player, even one standing at the hub", function()
			-- Decided 2 Dec 2026: "have the meteors land randomly on the paths eggs travel". random 0.5: right where the
			-- egg will be.
			local sim = quietSim(0.5)
			local near = sim:spawnEgg(1, 0, "Common", nil, { z = 100, lateral = 20 })
			local far = sim:spawnEgg(1, 0, "Common", nil, { z = 640, lateral = -20 })
			-- At the hub (behind the start of the runway): an egg in front of them, from the start of the runway.
			sim:setWatchers({ { id = BOB, lateral = 0, z = -120 } })
			sim:setMagmaRain(true, 0)
			local meteor, t = nextMeteor(sim, 0)
			expect.truthy(meteor)
			local x, _, z = sim:eggCenter(near, meteor.landAt)
			expect.near(meteor.z, z, 1e-6)
			expect.near(meteor.lateral, Runway.lateralOf(x, z), 1e-6)
			-- Further down the runway: the egg in front of them there.
			sim:setWatchers({ { id = BOB, lateral = 0, z = 560 } })
			meteor = nextMeteor(sim, t + 0.1)
			expect.truthy(meteor)
			x, _, z = sim:eggCenter(far, meteor.landAt)
			expect.near(meteor.z, z, 1e-6)
			expect.near(meteor.lateral, Runway.lateralOf(x, z), 1e-6)
		end)

		it("now and then falls on any egg on the runway instead, not one in front of a player", function()
			-- Decided 2 Dec 2026 ("middle option"): 3 in 4 in front of a player, 1 in 4 on any egg's path.
			local magma = Events.MAGMA
			expect.equal(magma.anywhere, 0.25)
			-- Random numbers that look random, the same every run.
			local seed = 20261202
			local sim = quietSim()
			sim.random = function()
				seed = (seed * 1103515245 + 12345) % 2147483648
				return seed / 2147483648
			end
			-- One egg in front of the only player, one far down the runway where nobody is.
			sim:spawnEgg(1, 0, "Common", nil, { z = 200, lateral = 0 })
			local farZ = Runway.zoneStartZ(4) + 300
			expect.truthy(sim:spawnEgg(1, 0, "Common", nil, { z = farZ, lateral = 0 }), "dropped far down the runway")
			sim:setWatchers({ { id = BOB, lateral = 0, z = 50 } })
			local far, count = 0, 2000
			for _ = 1, count do
				local _, z = sim:_meteorTarget(0, magma.warning)
				if z > farZ - 100 then
					far += 1
				end
			end
			-- "Anywhere" is either egg, so half of those are on the far one.
			expect.near(far / count, magma.anywhere / 2, 0.03)
		end)

		it("lands about where its egg will be, give or take a little along its path", function()
			local magma = Events.MAGMA
			for _, value in { 0.02, 0.3, 0.7, 0.98 } do
				local sim = quietSim(value)
				local egg = sim:spawnEgg(1, 0, "Common", nil, { z = 200, lateral = 10 })
				sim:setWatchers({ { id = BOB, lateral = 0, z = 50 } })
				sim:setMagmaRain(true, 0)
				local meteor = nextMeteor(sim, 0)
				local x, _, z = sim:eggCenter(egg, meteor.landAt)
				local along = meteor.z - z
				expect.truthy(math.abs(along) <= magma.pathScatter + 1e-6, `{along} studs along its path`)
				expect.near(along, (value * 2 - 1) * magma.pathScatter, 1e-6)
				expect.truthy(math.abs(meteor.lateral - Runway.lateralOf(x, z)) <= magma.laneScatter + 1e-6)
			end
			-- Most land on the egg: within the meteor's reach of its shell for over half the scatter.
			local spec = EggSpec.get(1, "Common")
			expect.truthy(magma.radius + spec.radius >= magma.pathScatter * 0.6, "most hit")
		end)

		it("falls only where there are eggs, and on any egg's path with nobody about", function()
			local sim = quietSim(0.5)
			sim:setMagmaRain(true, 0)
			expect.falsy(nextMeteor(sim, 0), "no egg on the runway")
			local egg = sim:spawnEgg(1, 20, "Common")
			local meteor = nextMeteor(sim, 20.05)
			expect.truthy(meteor)
			local x, _, z = sim:eggCenter(egg, meteor.landAt)
			expect.near(meteor.z, z, 1e-6)
			expect.near(meteor.lateral, Runway.lateralOf(x, z), 1e-6)
		end)

		it("falls more often the more players there are, about once every few seconds near each", function()
			local function meteorsInAMinute(players)
				local sim = quietSim(0.5)
				local watchers = {}
				for index = 1, players do
					table.insert(watchers, { id = index, lateral = 0, z = index * 400 })
				end
				sim:setWatchers(watchers)
				sim:setMagmaRain(true, 0)
				local count = 0
				for tick = 0, 600 do
					local t = tick / 10
					-- Eggs keep coming, rolling in front of each of them.
					if tick % 50 == 0 then
						for index = 1, players do
							local z = index * 400 + 100
							sim:spawnEgg(Runway.zoneAt(z), t, "Common", nil, { z = z, lateral = 0 })
						end
					end
					sim:step(t)
					count += #ofType(sim:takeEvents(), "MeteorFalling")
				end
				return count
			end
			local one, four = meteorsInAMinute(1), meteorsInAMinute(4)
			expect.near(one, 60 / Events.MAGMA.meteorEvery, 3)
			expect.truthy(four >= one * 3.5, `{four} with four players, {one} with one`)
		end)

		it("keeps a lineup egg magma lap after lap", function()
			local sim = quietSim(0.1)
			local spec = EggSpec.get(1, "Common")
			sim.lineup = {
				{
					zone = 1,
					rarity = "Common",
					kind = "Leafy",
					kg = spec.kg,
					nextLaunch = 0,
					lapTime = (Runway.fadeZ(1) - spec.startZ) / spec.rollSpeed,
				},
			}
			sim:step(0)
			local egg = firstOfType(sim:takeEvents(), "EggSpawned").egg
			sim:_mutate(sim:getEgg(egg.id), "Molten")
			local lap = sim.lineup[1].lapTime
			sim:step(lap + 0.01)
			sim:step(lap + 0.02)
			local again = firstOfType(sim:takeEvents(), "EggSpawned")
			expect.truthy(again)
			expect.equal(again.egg.variant, "Molten")
		end)
	end)
end
