--!nocheck
-- Tests for the shared math modules.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local CycleClock = harness.load("src/shared/CycleClock")
	local EggMotion = harness.load("src/shared/EggMotion")
	local EggSpec = harness.load("src/shared/EggSpec")
	local JumpAim = harness.load("src/shared/JumpAim")
	local LuckBoost = harness.load("src/shared/LuckBoost")
	local NumberFormat = harness.load("src/shared/NumberFormat")
	local RiderPose = harness.load("src/shared/RiderPose")
	local Runway = harness.load("src/shared/Runway")
	local StaminaMath = harness.load("src/shared/StaminaMath")
	local StaminaRing = harness.load("src/shared/StaminaRing")
	local ZoneMoods = harness.load("src/shared/ZoneMoods")

	describe("CycleClock", function()
		it("runs 5-minute cycles: open for 4 minutes 50 seconds, then a 10-second closure", function()
			expect.equal(CycleClock.CYCLE_LENGTH, 300)
			expect.equal(CycleClock.CLOSED_LENGTH, 10)
			expect.equal(CycleClock.CLOSE_AT, 290)

			local open = CycleClock.getState(300 * 7 + 30)
			expect.equal(open.index, 7)
			expect.equal(open.phase, "Open")
			expect.near(open.untilClose, 260)
			expect.near(open.untilNextCycle, 270)

			expect.equal(CycleClock.getState(300 * 7 + 279.9).phase, "Open")
			expect.equal(CycleClock.getState(300 * 7 + 280).phase, "Warning")
			expect.equal(CycleClock.getState(300 * 7 + 289.9).phase, "Warning")

			local closed = CycleClock.getState(300 * 7 + 290)
			expect.equal(closed.phase, "Closed")
			expect.equal(closed.untilClose, 0)
			expect.near(closed.untilNextCycle, 10)

			expect.equal(CycleClock.getState(300 * 8).index, 8)
			expect.equal(CycleClock.getState(300 * 8).phase, "Open")
		end)

		it("makes each cycle one day and one night: a 4:50 day while the runway is open, a 10-second night", function()
			local start = 300 * 12
			local dayLength = CycleClock.CYCLE_LENGTH * CycleClock.DAY_FRACTION
			local nightLength = CycleClock.CYCLE_LENGTH - dayLength
			expect.near(dayLength, 290, 1e-9)
			expect.near(nightLength, 10, 1e-9)
			-- Morning as the cycle begins, past noon half way through, afternoon as the runway closes.
			expect.equal(CycleClock.clockTime(start), CycleClock.MORNING)
			expect.near(CycleClock.clockTime(start + dayLength / 2), (CycleClock.MORNING + CycleClock.AFTERNOON) / 2)
			expect.near(CycleClock.clockTime(start + CycleClock.CLOSE_AT - 0.001), CycleClock.AFTERNOON, 1e-3)
			expect.near(CycleClock.clockTime(start + CycleClock.CLOSE_AT), CycleClock.AFTERNOON)
			-- Dusk takes NIGHTFALL seconds (1), then it is midnight for the rest of the night (the clock runs 0 to
			-- 24, so a hair before midnight is nearly 24).
			expect.equal(CycleClock.NIGHTFALL, 1)
			local dusk = CycleClock.clockTime(start + CycleClock.CLOSE_AT + 0.5)
			expect.truthy(dusk > CycleClock.AFTERNOON, "dusk")
			for _, into in { 1, 3, 5, 9.9 } do
				local midnight = CycleClock.clockTime(start + CycleClock.CLOSE_AT + into)
				expect.near(math.min(midnight, 24 - midnight), 0, 1e-9, `midnight {into}s into the night`)
			end
			-- Morning again the moment the next cycle begins: no dawn.
			expect.near(CycleClock.clockTime(start + 299.999), 0, 1e-9)
			expect.equal(CycleClock.clockTime(start + 300), CycleClock.MORNING)

			-- Full daylight all day, from the first moment of the cycle to the last before the runway closes.
			for _, second in { 0, 0.01, 60, 145, 289.99 } do
				expect.equal(CycleClock.daylight(start + second), 1, `daylight at {second}s`)
			end
			-- Night falls in a second as the runway closes, and stays until the next cycle, which is day at once.
			expect.near(CycleClock.daylight(start + CycleClock.CLOSE_AT + 0.5), 0.5)
			expect.equal(CycleClock.daylight(start + CycleClock.CLOSE_AT + 1), 0)
			expect.equal(CycleClock.daylight(start + 299.999), 0)
			expect.equal(CycleClock.daylight(start + 300), 1)
		end)

		it("moves the sun on in small steps, and straight to midnight as the runway closes", function()
			-- Decided 30 Nov 2026: every move of the sun makes each device work its light and shadows out again.
			local start = 300 * 12
			local step = 0.05
			expect.equal(CycleClock.sunTime(start, step), CycleClock.MORNING)
			local moves = 0
			local last = CycleClock.sunTime(start, step)
			for tenth = 1, CycleClock.CLOSE_AT * 10 - 1 do
				local time = start + tenth / 10
				local sun = CycleClock.sunTime(time, step)
				-- Never ahead of the true time of day, and never more than a step behind it.
				local hours = CycleClock.clockTime(time)
				expect.truthy(sun <= hours + 1e-9 and sun > hours - step - 1e-9, `the sun at {tenth / 10}s`)
				if sun ~= last then
					expect.near(sun - last, step, 1e-9, "one step at a time")
					moves += 1
				end
				last = sun
			end
			-- About one move every two seconds of the day, not one a frame.
			local expected = (CycleClock.AFTERNOON - CycleClock.MORNING) / step
			expect.truthy(moves >= expected - 1 and moves <= expected, `{moves} moves`)
			-- The moon is up the moment the runway closes (the light still dims over the second: daylight).
			for _, into in { 0, 0.3, 1, 9.9 } do
				expect.equal(CycleClock.sunTime(start + CycleClock.CLOSE_AT + into, step), CycleClock.MIDNIGHT)
			end
			expect.equal(CycleClock.sunTime(start + 300, step), CycleClock.MORNING)
			-- With no step, it is the time of day itself.
			expect.equal(CycleClock.sunTime(start + 100, 0), CycleClock.clockTime(start + 100))
		end)

		it("raises the night wall across the runway for the 10-second night, counting down to day", function()
			local start = 300 * 12
			-- Nowhere to be seen all day.
			for _, second in { 0, 100, 289.99 } do
				local rise, left = CycleClock.nightWall(start + second)
				expect.equal(rise, 0, `rise at {second}s`)
				expect.equal(left, 0, `seconds left at {second}s`)
			end
			-- Springs up over WALL_RISE seconds as the runway closes, counting the 10 seconds down.
			local rise, left = CycleClock.nightWall(start + CycleClock.CLOSE_AT + CycleClock.WALL_RISE / 2)
			expect.near(rise, 0.5)
			expect.near(left, 10 - CycleClock.WALL_RISE / 2)
			rise, left = CycleClock.nightWall(start + CycleClock.CLOSE_AT + 3)
			expect.equal(rise, 1)
			expect.near(left, 7)
			expect.equal(math.ceil(left), 7, "shows 7s")
			rise, left = CycleClock.nightWall(start + 299.5)
			expect.equal(rise, 1)
			expect.equal(math.ceil(left), 1, "shows 1s last")
			-- Gone the moment the next cycle begins.
			rise, left = CycleClock.nightWall(start + 300)
			expect.equal(rise, 0)
			expect.equal(left, 0)
		end)

		it("tells the HUD whether it is day, and how long until that changes", function()
			local start = 300 * 12
			local sunset = CycleClock.CLOSE_AT
			local isDay, untilChange = CycleClock.dayNight(start + 5)
			expect.equal(isDay, true)
			expect.near(untilChange, 285)
			isDay, untilChange = CycleClock.dayNight(start + sunset - 0.5)
			expect.equal(isDay, true, "day right up to the closure")
			expect.near(untilChange, 0.5)
			isDay, untilChange = CycleClock.dayNight(start + sunset)
			expect.equal(isDay, false, "night falls as the runway closes")
			expect.near(untilChange, 10, 1e-9, "until the next sunrise")
			isDay, untilChange = CycleClock.dayNight(start + CycleClock.CLOSE_AT + 2)
			expect.equal(isDay, false, "night while the runway is closed")
			expect.near(untilChange, CycleClock.CLOSED_LENGTH - 2)
			-- It is night exactly when the runway is closed.
			for second = 0, 299 do
				local closed = CycleClock.getState(start + second + 0.5).phase == "Closed"
				expect.equal(CycleClock.dayNight(start + second + 0.5), not closed, "at " .. second)
			end
		end)

		it("takes turns between the Titan Egg and Magma Rain, each once an hour, 30 minutes apart", function()
			expect.equal(CycleClock.EVENT_PERIOD * CycleClock.CYCLE_LENGTH, 3600)
			expect.equal((CycleClock.MAGMA_CYCLE - CycleClock.TITAN_CYCLE) * CycleClock.CYCLE_LENGTH, 1800)
			local titans, rains = 0, 0
			for index = 0, 23 do
				local event = CycleClock.eventForCycle(index)
				if event == "Titan" then
					titans += 1
				elseif event == "MagmaRain" then
					rains += 1
				else
					expect.equal(event, nil, "no other event")
				end
			end
			-- 24 cycles x 5 minutes = 2 hours.
			expect.equal(titans, 2)
			expect.equal(rains, 2)
			expect.equal(CycleClock.eventForCycle(12), "Titan")
			expect.equal(CycleClock.eventForCycle(18), "MagmaRain")
			expect.equal(CycleClock.eventForCycle(15), nil)
		end)

		it("lists the events on, one or both at once", function()
			expect.equal(CycleClock.eventsValue({}), nil)
			expect.equal(CycleClock.eventsValue({ MagmaRain = true }), "MagmaRain")
			expect.equal(CycleClock.eventsValue({ MagmaRain = true, Titan = true }), "Titan,MagmaRain")
			local both = CycleClock.eventsOn("Titan,MagmaRain")
			expect.truthy(both.Titan and both.MagmaRain)
			expect.truthy(CycleClock.eventsOn("MagmaRain").MagmaRain)
			expect.falsy(CycleClock.eventsOn("MagmaRain").Titan)
			expect.equal(next(CycleClock.eventsOn(nil)), nil)
			expect.equal(next(CycleClock.eventsOn("Avalanche")), nil, "no such event")
		end)

		it("counts down to the next event, which begins at the start of its cycle", function()
			local period = CycleClock.EVENT_PERIOD * CycleClock.CYCLE_LENGTH
			-- An hour's worth of cycles from a Titan cycle.
			local start = 1000 * period
			local event, seconds = CycleClock.nextEvent(start + 10)
			expect.equal(event, "MagmaRain", "during the Titan Egg, Magma Rain is next")
			expect.near(seconds, 1800 - 10)
			event, seconds = CycleClock.nextEvent(start + 1799)
			expect.equal(event, "MagmaRain")
			expect.near(seconds, 1)
			event, seconds = CycleClock.nextEvent(start + 1800)
			expect.equal(event, "Titan", "once Magma Rain begins, the Titan Egg is next")
			expect.near(seconds, 1800)
			event, seconds = CycleClock.nextEvent(start + period - 5)
			expect.equal(event, "Titan")
			expect.near(seconds, 5)
		end)

		it("can be moved ahead, for every device at once", function()
			local time = 300 * 7 + 30
			expect.equal(CycleClock.getOffset(), 0)
			CycleClock.setOffset(260)
			local moved = CycleClock.getState(time)
			CycleClock.setOffset(0)
			expect.equal(moved.phase, "Closed", "260 s on, the runway has closed")
			expect.equal(moved.index, 7)
			expect.equal(CycleClock.getState(time).phase, "Open", "and back")
		end)
	end)

	describe("Showroom", function()
		local Showroom = harness.load("src/shared/Showroom")

		it("is far from the hub and the runway, level with the hub", function()
			expect.truthy(math.abs(Showroom.X) - Runway.HUB_WIDTH / 2 >= 2000, "well away from the hub")
			expect.equal(Showroom.FLOOR_Y, Runway.BASE_Y)
			expect.truthy(Showroom.contains(Showroom.X + 100, Showroom.Z + 200))
			expect.falsy(Showroom.contains(0, 0), "the hub is not in it")
			expect.falsy(Showroom.contains(0, 1500), "nor is the runway")
			local x, y, z = Showroom.arrivalPoint()
			expect.equal(x, Showroom.X)
			expect.equal(y, Showroom.FLOOR_Y)
			expect.truthy(z < Showroom.Z, "arrive in front of the displays")
		end)
	end)

	describe("Runway", function()
		it("is level all the way to the end past the short ramp at its start, below the raised hub", function()
			expect.equal(Runway.surfaceY(Runway.RAMP_LENGTH), Runway.BASE_Y)
			expect.equal(Runway.surfaceY(1800), Runway.BASE_Y)
			expect.equal(Runway.surfaceY(Runway.LENGTH), Runway.BASE_Y)
			-- The hub stands higher, flat right to its front edge (z = 0), and the runway begins with a short ramp down
			-- from it where the first zone's eggs roll down (decided 4 Dec 2026, from the owner's references).
			expect.truthy(Runway.HUB_Y > Runway.BASE_Y, "the hub is raised")
			expect.truthy(Runway.RAMP_LENGTH <= 30, "a short ramp")
			expect.truthy(Runway.HUB_RISE / Runway.RAMP_LENGTH <= 0.4, "a slope, not a cliff")
			expect.equal(Runway.surfaceY(0), Runway.HUB_Y)
			expect.equal(Runway.surfaceY(-10), Runway.HUB_Y)
			expect.equal(Runway.surfaceY(-Runway.HUB_LENGTH / 2), Runway.HUB_Y)
			expect.near(Runway.surfaceY(Runway.RAMP_LENGTH / 2), (Runway.BASE_Y + Runway.HUB_Y) / 2)
			expect.truthy(Runway.surfaceY(5) > Runway.surfaceY(10), "downhill along the runway")
			-- The ramp is as wide as the start of the runway, and part of it.
			expect.truthy(Runway.onRamp(0, 0))
			expect.truthy(Runway.onRamp(Runway.START_WIDTH / 2 - 1, Runway.RAMP_LENGTH - 1))
			expect.falsy(Runway.onRamp(Runway.START_WIDTH / 2 + 1, 10), "beside it")
			expect.falsy(Runway.onRamp(0, Runway.RAMP_LENGTH + 1), "past its foot")
			expect.falsy(Runway.onRamp(0, -1), "on the hub")
			-- The ground: the hub, all at one height, everywhere behind the runway.
			expect.equal(Runway.groundY(0, -5), Runway.HUB_Y)
			expect.equal(Runway.groundY(Runway.START_WIDTH / 2 + 10, -5), Runway.HUB_Y)
			expect.equal(Runway.groundY(100, -200), Runway.HUB_Y)
			expect.near(Runway.groundY(0, 10), Runway.surfaceY(10))
			expect.equal(Runway.groundY(0, 100), Runway.BASE_Y)
		end)

		it("gets wider zone by zone, then keeps the last zone's width through its endless repeats", function()
			expect.equal(Runway.START_WIDTH, 140)
			expect.equal(Runway.widthAt(-10), Runway.START_WIDTH, "where it leaves the hub")
			expect.equal(Runway.widthAt(0), Runway.START_WIDTH)
			for zoneId = 2, Runway.ZONE_COUNT do
				local start = Runway.zoneStartZ(zoneId)
				expect.truthy(Runway.widthAt(start) > Runway.widthAt(start - 1), `zone {zoneId} is wider`)
				expect.equal(Runway.widthAt(start), Runway.zoneWidth(zoneId))
				expect.equal(
					Runway.widthAt(start + Runway.zoneLength(zoneId) - 1),
					Runway.zoneWidth(zoneId),
					"all along it"
				)
				expect.equal(Runway.zoneWidth(zoneId) % 20, 0, "a whole number of ground tiles")
			end
			-- The widths the owner chose (23 Nov 2026): the Ocean, the fifth zone, about as wide as their reference.
			local widths = {}
			for zoneId = 1, Runway.ZONE_COUNT do
				widths[zoneId] = Runway.zoneWidth(zoneId)
			end
			expect.equal(table.concat(widths, ","), "140,180,200,260,320,400,500")
			expect.equal(Runway.zoneWidth(Runway.ZONE_COUNT), Runway.MAX_WIDTH)
			-- The last zone's copies, and everywhere an egg can be carried back to, are as wide as it.
			for _, z in { Runway.FINAL_ZONE_START, Runway.LENGTH, Runway.LOOP_START, Runway.LOOP_END, 1e6 } do
				expect.equal(Runway.widthAt(z), Runway.MAX_WIDTH, `at {z}`)
			end
			expect.equal(Runway.zoneWidth(Runway.ZONE_COUNT + 2), Runway.MAX_WIDTH)
			-- Wider runway, more room to steer.
			expect.truthy(Runway.maxLateral(4, Runway.LENGTH) > Runway.maxLateral(4, 0))
		end)

		it("knows which zone a position is in", function()
			expect.equal(Runway.zoneAt(-1), nil)
			expect.equal(Runway.zoneAt(0), 1)
			expect.equal(Runway.zoneAt(799.9), 1)
			expect.equal(Runway.zoneAt(800), 2)
			expect.equal(Runway.zoneAt(Runway.zoneStartZ(7) - 1), 6)
			expect.equal(Runway.zoneAt(Runway.zoneStartZ(7)), 7)
			expect.equal(Runway.zoneAt(Runway.LENGTH - 1), 7)
			-- The last zone never ends.
			expect.equal(Runway.zoneAt(Runway.LENGTH), 7)
			expect.equal(Runway.zoneAt(50000), 7)
			expect.equal(Runway.zoneStartZ(3), 2800)
		end)

		it("makes each zone as long as the owner asked, the last one looping", function()
			-- Decided 25 Nov 2026: "zone 1 800 studs, zone 2 ... 2000 studs, every zone after should be this many
			-- studs; 2200, 2400, 2600, 2800, and prehistoric loops" (3,000 for the Prehistoric zone carries the pattern
			-- on, proposed).
			expect.equal(table.concat(Runway.ZONE_LENGTHS, ","), "800,2000,2200,2400,2600,2800,3000")
			expect.equal(Runway.LENGTH, 15800)
			expect.equal(Runway.LOOP_LENGTH, 3000)
			for zoneId = 1, Runway.ZONE_COUNT do
				expect.equal(Runway.zoneLength(zoneId) % 20, 0, "a whole number of ground tiles")
			end
		end)

		it("loops the last zone: anything reaching the end of the loop is carried back one loop", function()
			expect.equal(Runway.FINAL_ZONE_START, Runway.zoneStartZ(Runway.ZONE_COUNT))
			expect.equal(Runway.LOOP_LENGTH, Runway.zoneLength(Runway.ZONE_COUNT))
			expect.equal(Runway.LOOP_END - Runway.LOOP_START, Runway.LOOP_LENGTH)
			expect.truthy(Runway.LOOP_START > Runway.FINAL_ZONE_START, "the loop starts inside the last zone")
			expect.truthy(Runway.LOOP_END < Runway.LENGTH + Runway.REPEATS * Runway.LOOP_LENGTH, "built that far")

			expect.equal(Runway.wrapZ(100), 100)
			expect.equal(Runway.wrapZ(Runway.LOOP_END - 1), Runway.LOOP_END - 1)
			expect.near(Runway.wrapZ(Runway.LOOP_END), Runway.LOOP_START)
			expect.near(Runway.wrapZ(Runway.LOOP_END + 10), Runway.LOOP_START + 10)
			expect.near(Runway.wrapZ(Runway.LOOP_END + 5 * Runway.LOOP_LENGTH + 10), Runway.LOOP_START + 10)
			for _, z in { Runway.LOOP_END + 1, 23456.7, 1e6 } do
				local wrapped = Runway.wrapZ(z)
				expect.truthy(wrapped >= Runway.LOOP_START and wrapped < Runway.LOOP_END, tostring(z))
			end
		end)

		it("draws things in the last zone at their copy nearest the viewer", function()
			local L = Runway.LOOP_LENGTH
			local final = Runway.FINAL_ZONE_START
			-- Before the last zone there is only one copy.
			expect.equal(Runway.nearestImage(1000, final + 200), 1000)
			-- A viewer near the end of the loop sees an egg just past the loop's start as one loop ahead.
			expect.equal(Runway.nearestImage(Runway.LOOP_START + 10, Runway.LOOP_END - 5), Runway.LOOP_START + 10 + L)
			expect.equal(Runway.nearestImage(Runway.LOOP_START + 10, Runway.LOOP_START), Runway.LOOP_START + 10)
			-- Never a copy before the last zone starts, even for a viewer far behind it.
			expect.equal(Runway.nearestImage(final + 50, 0), final + 50)
			expect.equal(Runway.nearestImage(final + 50 + L, 0), final + 50)
			-- The copy chosen is always within half a loop of the viewer (when the viewer is on the loop).
			for viewer = Runway.LOOP_START, Runway.LOOP_END, 37 do
				for z = final, Runway.LOOP_END, 53 do
					expect.truthy(math.abs(Runway.nearestImage(z, viewer) - viewer) <= L / 2 + 1e-9)
				end
			end
		end)

		it(
			"fades the last zone's riderless eggs a quarter of the way into its first copy, before the loop ends",
			function()
				-- A quarter of the way into the Desert.
				expect.equal(Runway.fadeZ(1), 800 + 2000 / 4)
				local last = Runway.fadeZ(Runway.ZONE_COUNT)
				expect.equal(last, Runway.LENGTH + Runway.zoneLength(Runway.ZONE_COUNT) / 4)
				expect.truthy(last < Runway.LOOP_END)
			end
		)

		it("knows when an egg is pressed against the side", function()
			for _, z in { 10, Runway.zoneStartZ(4) + 10, Runway.LOOP_END - 10 } do
				local limit = Runway.maxLateral(4, z)
				expect.equal(Runway.isAtEdge(limit, 4, z), true)
				expect.equal(Runway.isAtEdge(-limit, 4, z), true)
				expect.equal(Runway.isAtEdge(limit - 1, 4, z), false)
			end
			-- Pressed against the first zone's bank is well clear of the wider zone's.
			expect.equal(Runway.isAtEdge(Runway.maxLateral(4, 10), 4, Runway.zoneStartZ(2) + 10), false)
		end)

		it("keeps eggs on the runway", function()
			for _, z in { 10, Runway.zoneStartZ(3) + 10, Runway.LENGTH + 10 } do
				local limit = Runway.maxLateral(4, z)
				expect.near(limit, Runway.widthAt(z) / 2 - 5)
				expect.equal(Runway.clampLateral(999, 4, z), limit)
				expect.equal(Runway.clampLateral(-999, 4, z), -limit)
				expect.equal(Runway.clampLateral(3, 4, z), 3)
			end
		end)
	end)

	describe("EggMotion", function()
		it("rolls at a steady speed from the spawn point", function()
			expect.equal(EggMotion.zAt(100, 612, 12, 100), 612)
			expect.equal(EggMotion.zAt(100, 612, 12, 110), 732)
			-- Never behind its starting point, even if a client's clock is slightly behind.
			expect.equal(EggMotion.zAt(100, 612, 12, 99), 612)
		end)

		it("bounces once, slightly, before cracking", function()
			expect.equal(EggMotion.bounceOffset(nil, 10, 0.6, 2.5), 0)
			expect.equal(EggMotion.bounceOffset(10, 10, 0.6, 2.5), 0)
			expect.near(EggMotion.bounceOffset(10, 10.3, 0.6, 2.5), 2.5)
			expect.near(EggMotion.bounceOffset(10, 10.6, 0.6, 2.5), 0, 1e-9)
			expect.equal(EggMotion.bounceOffset(10, 12, 0.6, 2.5), 0)
		end)

		it("turns one full circle per circumference rolled", function()
			expect.near(EggMotion.rollAngle(2 * math.pi * 3, 3), 2 * math.pi)
		end)

		it("carries a ridden egg on the way it faces, as far as it rolls (decided 4 Dec 2026)", function()
			local Tuning = harness.load("src/shared/Config/Tuning")
			local drive = { z = 100, lateral = 5, heading = 0, time = 10 }
			-- Straight down the runway: just like an egg nobody rides.
			local z, lateral = EggMotion.driveAt(drive, 0, 20, 12)
			expect.near(z, 140)
			expect.near(lateral, 5)
			-- Turned a quarter, towards +lateral: across the runway.
			drive.heading = math.pi / 2
			z, lateral = EggMotion.driveAt(drive, 0, 20, 12)
			expect.near(z, 100, 1e-9)
			expect.near(lateral, 45)
			-- Turned right round: back up toward the hub, still rolling forward.
			drive.heading = math.pi
			z, lateral = EggMotion.driveAt(drive, 0, 20, 12)
			expect.near(z, 60)
			expect.near(lateral, 5, 1e-9)
			-- Slowed by an obstacle, it covers less ground.
			local slow = EggMotion.addSlow(nil, 10, 2)
			z = EggMotion.driveAt({ z = 100, lateral = 0, heading = 0, time = 10 }, 0, 20, 12, slow)
			expect.near(z, 100 + 20 * 2 * Tuning.SLOW_FACTOR)
		end)

		it("turns a ridden egg toward where its rider steers, the shorter way round, a little at a time", function()
			expect.near(EggMotion.turnToward(0, 1, 0.25), 0.25)
			expect.near(EggMotion.turnToward(0, -1, 0.25), -0.25)
			expect.near(EggMotion.turnToward(0, 0.1, 0.25), 0.1)
			-- From just short of pi round to just past -pi is the short way, across the back.
			expect.near(EggMotion.turnToward(3, -3, 0.1), 3.1)
			expect.near(EggMotion.turnToward(3, -3, 0.5), -3)
			expect.near(EggMotion.wrapAngle(2 * math.pi + 0.5), 0.5)
			expect.near(EggMotion.wrapAngle(-2 * math.pi - 0.5), -0.5)
		end)

		it("bounces a ridden egg off the start of the runway and off its sides", function()
			-- Rolling back into the foot of the ramp, it turns to roll away from it, keeping its drift across.
			expect.near(EggMotion.bounceOffStart(math.pi), 0, 1e-9)
			expect.near(EggMotion.bounceOffStart(math.pi * 0.75), math.pi * 0.25)
			expect.near(EggMotion.bounceOffStart(0.3), 0.3)
			-- Into the +lateral side it is mirrored away from it; heading away already, it is left alone.
			expect.near(EggMotion.bounceOffSide(0.5, 1), -0.5)
			expect.near(EggMotion.bounceOffSide(-0.5, 1), -0.5)
			expect.near(EggMotion.bounceOffSide(-0.5, -1), 0.5)
			expect.near(EggMotion.bounceOffSide(math.pi * 0.75, 1), -math.pi * 0.75)
		end)

		it("lets an egg its rider left roll on from where it was, without a jump", function()
			local startZ = EggMotion.startZFrom(250, 0, 20, 10)
			expect.near(EggMotion.zAt(0, startZ, 20, 10), 250)
			expect.near(EggMotion.zAt(0, startZ, 20, 11), 270)
		end)

		it("reaches further along the runway, and less far across it, when turned across it", function()
			local across, along = EggMotion.footprint(6, 3, 0)
			expect.near(across, 6)
			expect.near(along, 3)
			across, along = EggMotion.footprint(6, 3, math.pi / 2)
			expect.near(across, 3, 1e-9)
			expect.near(along, 6, 1e-9)
			across, along = EggMotion.footprint(6, 3, math.pi)
			expect.near(across, 6)
			expect.near(along, 3)
		end)

		it("flickers an egg for its last few seconds before it disappears, faster and faster", function()
			local Tuning = harness.load("src/shared/Config/Tuning")
			local window = Tuning.EGG_FLICKER_TIME
			expect.falsy(EggMotion.flickerOut(window + 5), "steady until then")
			expect.falsy(EggMotion.flickerOut(window), "steady until then")
			expect.falsy(EggMotion.flickerOut(window - 0.01), "starts shown")
			expect.falsy(EggMotion.flickerOut(0 / 0), "steady without a time")
			-- How many times it blinks out as its time left runs down from `from` to `to`.
			local function blinksBetween(from: number, to: number): number
				local count, was = 0, EggMotion.flickerOut(from)
				for step = 1, math.round((from - to) * 1000) do
					local out = EggMotion.flickerOut(from - step / 1000)
					if out and not was then
						count += 1
					end
					was = out
				end
				return count
			end
			local average = (Tuning.EGG_FLICKER_START_RATE + Tuning.EGG_FLICKER_END_RATE) / 2
			expect.near(blinksBetween(window, 0), average * window, 1, "blinks through the window")
			expect.truthy(blinksBetween(1, 0) > blinksBetween(window, window - 1), "faster near the end")
			-- Still there when its time is up (the server's word that it has gone is on its way): it keeps flickering.
			expect.near(blinksBetween(0, -1), Tuning.EGG_FLICKER_END_RATE, 1, "keeps flickering")
		end)
	end)

	describe("LeftPet", function()
		local LeftPet = harness.load("src/shared/LeftPet")
		local Tuning = harness.load("src/shared/Config/Tuning")
		local run, fade = Tuning.PET_LEFT_RUN, Tuning.PET_LEFT_FADE

		it("runs a left pet on at full speed, then slows it evenly to a stop as it fades away", function()
			expect.equal(LeftPet.lifetime(), run + fade)
			expect.equal(LeftPet.distance(40, 0), 0)
			expect.near(LeftPet.distance(40, run), 40 * run, 1e-9, "full speed")
			expect.near(LeftPet.distance(40, run + fade), 40 * (run + fade / 2), 1e-9, "slowing evenly to a stop")
			expect.near(LeftPet.distance(40, run + fade + 5), LeftPet.distance(40, run + fade), 1e-9, "then stopped")
			local early = LeftPet.distance(40, run + 0.1) - LeftPet.distance(40, run)
			local late = LeftPet.distance(40, run + fade) - LeftPet.distance(40, run + fade - 0.1)
			expect.truthy(late < early, "slower and slower")
			expect.equal(LeftPet.distance(0, 1), 0, "left standing still, it stays")

			expect.equal(LeftPet.fade(0), 0)
			expect.equal(LeftPet.fade(run), 0, "not fading while it runs")
			expect.near(LeftPet.fade(run + fade / 2), 0.5)
			expect.equal(LeftPet.fade(run + fade), 1, "gone as it stops")
			expect.truthy(LeftPet.running(40, run - 0.1))
			expect.falsy(LeftPet.running(40, run), "slowing down now")
			expect.falsy(LeftPet.running(0, 0.5), "never ran")
		end)

		it("runs a pet left going down the runway on down it, and anywhere else straight on", function()
			-- Down the runway, 30 studs across from its middle: it stays 30 studs across, turning with the bends.
			local start = { x = Runway.worldX(30, 300), y = 20, z = 300, dirX = 0, dirZ = 1, speed = 50 }
			expect.truthy(LeftPet.followsRunway(start))
			local x, y, z, turn = LeftPet.position(start, 1)
			expect.near(z, 350)
			expect.near(Runway.lateralOf(x, z), 30, 1e-6, "as far across")
			expect.near(y, 20)
			expect.near(turn, Runway.heading(350) - Runway.heading(300))

			-- At the hub, going sideways: straight on.
			local hub = { x = 10, y = 15, z = -80, dirX = 1, dirZ = 0, speed = 20 }
			expect.falsy(LeftPet.followsRunway(hub))
			x, y, z, turn = LeftPet.position(hub, 1)
			expect.near(x, 30)
			expect.near(z, -80)
			expect.equal(turn, 0)
			-- On the runway but heading back up it: straight on too.
			expect.falsy(LeftPet.followsRunway({ x = 0, y = 20, z = 300, dirX = 0, dirZ = -1, speed = 20 }))
		end)

		it("walks a pet left at the hub home: to just outside its pen's gate, then in through it", function()
			local Plots = harness.load("src/shared/Plots")
			local speed = Tuning.PET_HOME_SPEED
			-- In the plaza, 30 studs out from plot 2's gate and 20 along the fence.
			local x, z = Plots.point(2, -30, 20)
			local way = LeftPet.wayHome(2, x, z)
			expect.equal(#way, 2)
			local inward, along = Plots.toLocal(2, way[1][1], way[1][2])
			expect.near(inward, -8, 1e-6, "just outside the gate")
			expect.near(along, 0, 1e-6)
			inward, along = Plots.toLocal(2, way[2][1], way[2][2])
			expect.near(inward, 12, 1e-6, "in through it")
			expect.near(along, 0, 1e-6)
			-- From inside its own pen, straight to the spot inside the gate.
			local penX, penZ = Plots.point(2, 40, 10)
			expect.equal(#LeftPet.wayHome(2, penX, penZ), 1)

			local first = math.sqrt(22 ^ 2 + 20 ^ 2)
			local length = first + 20
			expect.near(LeftPet.homeTime(2, x, z), length / speed)
			expect.near(LeftPet.homeLifetime(2, x, z), length / speed + fade)

			-- Partway along the first stretch: walking, facing along it, not fading.
			local hx, hz, dirX, dirZ, walking, faded = LeftPet.walkHome(2, x, z, 0.5)
			expect.truthy(walking)
			expect.equal(faded, 0)
			expect.near(math.sqrt((hx - x) ^ 2 + (hz - z) ^ 2), speed * 0.5, 1e-6, "walked its speed")
			expect.near(dirX, (way[1][1] - x) / first, 1e-6)
			expect.near(dirZ, (way[1][2] - z) / first, 1e-6)
			-- Home: standing just inside the gate, facing into the pen, fading.
			local frame = Plots.frame(2)
			hx, hz, dirX, dirZ, walking, faded = LeftPet.walkHome(2, x, z, length / speed + fade / 2)
			expect.falsy(walking)
			expect.near(faded, 0.5)
			expect.near(hx, way[2][1], 1e-6)
			expect.near(hz, way[2][2], 1e-6)
			expect.near(dirX, frame.inX, 1e-6)
			expect.near(dirZ, frame.inZ, 1e-6)
		end)
	end)

	describe("StaminaRing", function()
		it("fills clockwise from the top: the right half first, then the left", function()
			local right, left = StaminaRing.rotations(0)
			expect.equal(right, 0)
			expect.equal(left, 180)
			right, left = StaminaRing.rotations(0.25)
			expect.near(right, 90)
			expect.equal(left, 180)
			right, left = StaminaRing.rotations(0.5)
			expect.near(right, 180)
			expect.near(left, 180)
			right, left = StaminaRing.rotations(0.75)
			expect.near(right, 180)
			expect.near(left, 270)
			right, left = StaminaRing.rotations(1)
			expect.near(right, 180)
			expect.near(left, 360)
			-- Out of range, or not a number: an empty or a full ring.
			expect.equal((StaminaRing.rotations(-2)), 0)
			expect.equal(select(2, StaminaRing.rotations(5)), 360)
			expect.equal((StaminaRing.rotations(0 / 0)), 0)
		end)

		it("is green, turning yellow and then red as stamina runs low", function()
			local r, g, b = StaminaRing.color(1)
			expect.truthy(g > r and g > b, "green when full")
			expect.equal(select(2, StaminaRing.color(StaminaRing.LOW)), g, "still green")
			local yellowR, yellowG, yellowB = StaminaRing.color(StaminaRing.LOW / 2)
			expect.truthy(yellowR > 200 and yellowG > 180 and yellowB < 100, "yellow on the way down")
			local redR, redG = StaminaRing.color(0)
			expect.truthy(redR > 200 and redG < 100, "red when empty")
		end)
	end)

	describe("StaminaMath", function()
		it("regenerates up to the maximum and drains down to zero", function()
			expect.equal(StaminaMath.current(40, 100, 12, 100, 100), 40)
			expect.equal(StaminaMath.current(40, 100, 12, 100, 102), 64)
			expect.equal(StaminaMath.current(40, 100, 12, 100, 200), 100)
			expect.equal(StaminaMath.current(40, 100, -8, 100, 102), 24)
			expect.equal(StaminaMath.current(40, 100, -8, 100, 200), 0)
		end)

		it("drains 80% of the requirement over the claim time", function()
			expect.near(StaminaMath.drainRate(50, 5, 0.8), 8)
			expect.near(StaminaMath.timeUntilEmpty(100, 8), 12.5)
			expect.equal(StaminaMath.timeUntilEmpty(100, 0), math.huge)
			-- When it runs out: only while running down.
			expect.near(StaminaMath.runsOutAt(100, 20, -8), 32.5)
			expect.near(StaminaMath.runsOutAt(-5, 20, -8), 20)
			expect.equal(StaminaMath.runsOutAt(100, 20, 0), nil)
			expect.equal(StaminaMath.runsOutAt(100, 20, 12), nil)
		end)
	end)

	describe("RiderPose", function()
		local function riding(extra)
			local state = { phase = 0, time = 0, pace = 0.3, steer = 0, tired = 0, cheer = 0 }
			for key, value in extra or {} do
				state[key] = value
			end
			return state
		end

		local function finite(pose, names, label)
			for _, name in names do
				local joint = pose[name]
				expect.truthy(joint, label .. ": " .. name)
				expect.equal(#joint, 6, label .. ": " .. name)
				for _, value in joint do
					expect.truthy(value == value and math.abs(value) < 10, `{label}: {name} = {value}`)
				end
			end
		end

		it("poses every joint, whatever is going on", function()
			local states = {
				riding(),
				riding({ phase = 2, time = 7, pace = 1, steer = 1, tired = 1, cheer = 1, landed = 0, bumped = 0 }),
				riding({ phase = 5, time = 3, pace = 0, steer = -1, tired = 0.5, landed = 0.1, bumped = 0.3 }),
				riding({ pace = 40, steer = 9, tired = 4, cheer = -2, landed = -1, bumped = -1 }),
			}
			for index, state in states do
				local pose = RiderPose.pose(state)
				finite(pose, RiderPose.JOINTS, "state " .. index)
				finite(RiderPose.toR6(pose), RiderPose.R6_JOINTS, "R6 state " .. index)
			end
			finite(RiderPose.tumble(3, 0.4), RiderPose.JOINTS, "tumble")

			-- A pose can be reused from frame to frame.
			local reused = RiderPose.pose(riding({ phase = 1 }))
			local again = RiderPose.pose(riding({ phase = 1 }), RiderPose.tumble(3, 0.4))
			for _, name in RiderPose.JOINTS do
				for channel = 1, 6 do
					expect.near(again[name][channel], reused[name][channel], 1e-9, name)
				end
			end
		end)

		it("runs with quicker feet on faster eggs, the legs taking turns", function()
			-- Pace runs from the slowest eggs (Common) to the fastest (Eternal).
			local Rarities = harness.load("src/shared/Config/Rarities")
			local slowest, fastest = Rarities.Info.Common.rollSpeed, Rarities.Info.Eternal.rollSpeed
			expect.near(RiderPose.paceOf(slowest), 0, 1e-9)
			expect.near(RiderPose.paceOf(fastest), 1, 1e-9)
			expect.near(RiderPose.paceOf(fastest * 3), 1, 1e-9)
			expect.truthy(RiderPose.paceOf(Rarities.Info.Rare.rollSpeed) > 0, "faster than a Common egg")
			expect.truthy(RiderPose.strideRate(0) < RiderPose.strideRate(1))
			expect.truthy(RiderPose.strideRate(0) >= 2 and RiderPose.strideRate(1) <= 3.5)
			expect.near(RiderPose.advance(0, 0.4, 1 / RiderPose.strideRate(0.4)), 0, 1e-9, "one stride a turn")

			local quarter = RiderPose.pose(riding({ phase = math.pi / 2 }))
			local threeQuarters = RiderPose.pose(riding({ phase = 3 * math.pi / 2 }))
			expect.truthy(quarter.LeftHip[1] > quarter.RightHip[1] + 0.8, "left leg forward")
			expect.truthy(threeQuarters.RightHip[1] > threeQuarters.LeftHip[1] + 0.8, "right leg forward")
			-- Each arm swings against the leg on its side.
			expect.truthy(quarter.RightShoulder[1] > quarter.LeftShoulder[1], "right arm forward")
			-- Leaning into the run, bobbing up between steps.
			expect.truthy(quarter.Root[1] < -0.1, "leaning forward")
			expect.truthy(quarter.Root[5] > RiderPose.pose(riding({ phase = 0 })).Root[5], "bobs up between steps")
		end)

		it("leans into a turn, with the outside arm out", function()
			local right = RiderPose.pose(riding({ steer = 1 }))
			local left = RiderPose.pose(riding({ steer = -1 }))
			expect.truthy(right.Root[3] < -0.2, "tips to the right")
			expect.truthy(left.Root[3] > 0.2, "tips to the left")
			-- The left arm swings out to the left (negative turn about z) in a right turn.
			expect.truthy(-right.LeftShoulder[3] > -left.LeftShoulder[3] + 0.3)
			expect.truthy(right.RightShoulder[3] >= 0.05 and left.LeftShoulder[3] <= -0.05, "never across the body")
		end)

		it("wobbles and windmills when tired, punches the air when the egg is theirs", function()
			local calm, tired = 0, 0
			for step = 0, 59 do
				local t = step / 30
				calm = math.max(calm, math.abs(RiderPose.pose(riding({ time = t, phase = t * 15 })).Root[3]))
				local pose = RiderPose.pose(riding({ time = t, phase = t * 15, tired = 1 }))
				tired = math.max(tired, math.abs(pose.Root[3]))
				expect.truthy(pose.LeftShoulder[3] < -0.3 and pose.RightShoulder[3] > 0.3, "arms out wide")
			end
			expect.truthy(tired > calm + 0.1, `sways more: {tired} vs {calm}`)

			local cheering = RiderPose.pose(riding({ cheer = 1 }))
			expect.truthy(cheering.RightShoulder[1] > 2.5, "right arm up")
		end)

		it("squashes on landing and is jolted by a bump, then runs on", function()
			local plain = RiderPose.pose(riding())
			local landing = RiderPose.pose(riding({ landed = 0 }))
			expect.truthy(landing.Root[5] < plain.Root[5] - 0.3, "crouches")
			expect.truthy(landing.LeftKnee[1] < -1 and landing.RightKnee[1] < -1, "both knees bend")
			local landed = RiderPose.pose(riding({ landed = RiderPose.LANDING_TIME }))
			expect.near(landed.Root[5], plain.Root[5], 1e-9)

			local bumped = RiderPose.pose(riding({ bumped = 0.05 }))
			expect.truthy(-bumped.LeftShoulder[3] > -plain.LeftShoulder[3] + 0.5, "arms thrown out")
			local over = RiderPose.pose(riding({ bumped = RiderPose.STUMBLE_TIME }))
			expect.near(over.LeftShoulder[3], plain.LeftShoulder[3], 1e-9)
		end)

		it("folds onto R6 joints", function()
			local pose = RiderPose.pose(riding({ phase = 1, steer = 0.5 }))
			local r6 = RiderPose.toR6(pose)
			expect.near(r6.RootJoint[1], pose.Root[1] + pose.Waist[1], 1e-9)
			expect.near(r6.Neck[1], pose.Neck[1], 1e-9)
			expect.near(r6["Left Hip"][1], pose.LeftHip[1] + 0.3 * pose.LeftKnee[1], 1e-9)
			expect.near(r6["Right Shoulder"][3], pose.RightShoulder[3], 1e-9)
		end)
	end)

	describe("NumberFormat", function()
		it("abbreviates big numbers", function()
			expect.equal(NumberFormat.abbreviate(0), "0")
			expect.equal(NumberFormat.abbreviate(950), "950")
			expect.equal(NumberFormat.abbreviate(999.9), "999")
			expect.equal(NumberFormat.abbreviate(1000), "1K")
			expect.equal(NumberFormat.abbreviate(1250), "1.25K")
			expect.equal(NumberFormat.abbreviate(12500), "12.5K")
			expect.equal(NumberFormat.abbreviate(30000), "30K")
			expect.equal(NumberFormat.abbreviate(150000), "150K")
			expect.equal(NumberFormat.abbreviate(999999), "999K")
			expect.equal(NumberFormat.abbreviate(4500000), "4.5M")
			expect.equal(NumberFormat.abbreviate(2.5e9), "2.5B")
			expect.equal(NumberFormat.abbreviate(-1500), "-1.5K")
		end)

		it("formats countdowns", function()
			expect.equal(NumberFormat.clock(0), "0:00")
			expect.equal(NumberFormat.clock(9.2), "0:10")
			expect.equal(NumberFormat.clock(133), "2:13")
			expect.equal(NumberFormat.countdown(0), "0s")
			expect.equal(NumberFormat.countdown(44.2), "45s")
			expect.equal(NumberFormat.countdown(60), "1m")
			expect.equal(NumberFormat.countdown(80), "1m 20s")
			expect.equal(NumberFormat.countdown(121), "2m 1s")
		end)
	end)

	describe("LuckBoost", function()
		it("runs a boost for its duration", function()
			local boosts = LuckBoost.add({}, 2, 900, 100)
			expect.equal(LuckBoost.current(boosts, 100), 2)
			local luck, endsAt = LuckBoost.current(boosts, 500)
			expect.equal(luck, 2)
			expect.equal(endsAt, 1000)
			expect.equal(LuckBoost.current(boosts, 1000), 1)
			expect.equal(select(2, LuckBoost.current(boosts, 1000)), nil)
		end)

		it("adds the time of a boost bought while the same one is running", function()
			local boosts = LuckBoost.add({}, 2, 900, 0)
			LuckBoost.add(boosts, 2, 900, 300)
			expect.equal(#boosts, 1)
			expect.equal(boosts[1].endsAt, 1800)
		end)

		it("uses the strongest boost, keeping a weaker one waiting underneath", function()
			local boosts = LuckBoost.add({}, 2, 900, 0)
			LuckBoost.add(boosts, 4, 300, 100)
			local luck, endsAt = LuckBoost.current(boosts, 200)
			expect.equal(luck, 4)
			expect.equal(endsAt, 400)
			-- The x4 runs out; the x2 still has its time left.
			luck, endsAt = LuckBoost.current(boosts, 401)
			expect.equal(luck, 2)
			expect.equal(endsAt, 900)
		end)

		it("forgets boosts that have run out", function()
			local boosts = LuckBoost.add({}, 2, 10, 0)
			LuckBoost.add(boosts, 4, 100, 0)
			LuckBoost.prune(boosts, 50)
			expect.equal(#boosts, 1)
			expect.equal(boosts[1].multiplier, 4)
			-- An expired boost bought again starts fresh.
			LuckBoost.add(boosts, 4, 100, 500)
			expect.equal(boosts[1].endsAt, 600)
		end)
	end)

	describe("EggSpec luck", function()
		local function countRare(zoneId, luck)
			local rare = 0
			for step = 0, 9999 do
				if EggSpec.rollRarity(zoneId, step / 10000, luck) ~= "Common" then
					rare += 1
				end
			end
			return rare
		end

		it("changes nothing at luck 1", function()
			for step = 0, 999 do
				expect.equal(EggSpec.rollRarity(2, step / 1000, 1), EggSpec.rollRarity(2, step / 1000))
			end
		end)

		it("makes rarer eggs more likely without breaking the zone's rarity cap", function()
			local normal, lucky, luckier = countRare(1, 1), countRare(1, 2), countRare(1, 4)
			expect.truthy(lucky > normal, "x2 beats x1")
			expect.truthy(luckier > lucky, "x4 beats x2")
			-- Luck only reweights what a zone can drop: it never adds a rarity the zone does not have.
			local Zones = harness.load("src/shared/Config/Zones")
			for zoneId, zone in Zones.List do
				-- (A zone waiting for its creatures has nothing to roll.)
				for step = 0, if next(zone.weights) then 999 else -1 do
					local rarity = EggSpec.rollRarity(zoneId, step / 1000, 4)
					expect.truthy((zone.weights[rarity] or 0) > 0, `{zone.name} {rarity}`)
				end
			end
		end)
	end)

	describe("EggSpec rare eggs", function()
		local Tuning = harness.load("src/shared/Config/Tuning")
		local AdminTools = harness.load("src/shared/Config/AdminTools")
		local Shop = harness.load("src/shared/Config/Shop")

		-- How many of a rare rarity turn up on the whole runway in a cycle, on average: at sunrise, then by day.
		local function sunrisePerCycle(rarity, luck)
			return EggSpec.rareZoneCount(rarity) * EggSpec.sunriseRareChance(rarity, luck)
		end
		local function daytimePerCycle(rarity, luck)
			return EggSpec.rareZoneCount(rarity) * EggSpec.daytimeRareRolls() * EggSpec.daytimeRareChance(rarity, luck)
		end
		local function perCycle(rarity, luck)
			return sunrisePerCycle(rarity, luck) + daytimePerCycle(rarity, luck)
		end

		it("uses the decided chances", function()
			-- At sunrise, per zone (decided 22 Nov 2026).
			expect.equal(Tuning.RARE_EGGS.Secret.sunrise, 0.15)
			expect.equal(Tuning.RARE_EGGS.Eternal.sunrise, 0.05)
			expect.equal(Tuning.RARE_EGGS.Divine.sunrise, 0.015)
			-- By day, somewhere on the runway: a Secret every 2-3 cycles, an Eternal every 8-12, a Divine every 35-40.
			local function within(value, low, high, what)
				expect.truthy(value >= low and value <= high, `{what}: {value}`)
			end
			within(Tuning.RARE_EGGS.Secret.dayEvery, 2, 3, "Secret")
			within(Tuning.RARE_EGGS.Eternal.dayEvery, 8, 12, "Eternal")
			within(Tuning.RARE_EGGS.Divine.dayEvery, 35, 40, "Divine")
			expect.equal(Tuning.RARE_ROLL_INTERVAL, 10)
		end)

		it("lists the rare rarities in the game, and the zones that have each", function()
			-- Divine is a rarity (the Fortress Golem), but waits in the config until a zone has a Divine egg.
			expect.equal(table.concat(EggSpec.rareRarities(), ","), "Secret,Eternal")
			expect.equal(EggSpec.rareZoneCount("Secret"), 5)
			expect.equal(EggSpec.rareZoneCount("Eternal"), 3)
			expect.equal(EggSpec.rareZoneCount("Divine"), 0)
			expect.falsy(EggSpec.hasRare(1, "Secret"), "the Forest has no Secret")
			expect.truthy(EggSpec.hasRare(3, "Secret"), "the Snow has the Yeti")
			expect.falsy(EggSpec.hasRare(3, "Eternal"))
			expect.falsy(EggSpec.hasRare(3, "Mythic"), "Mythic is an ordinary rarity")
			expect.equal(EggSpec.daytimeRareChance("Divine"), 0)
		end)

		it("shares the daytime chance out so the runway gets one every `dayEvery` cycles", function()
			for _, rarity in EggSpec.rareRarities() do
				local info = Tuning.RARE_EGGS[rarity]
				expect.near(daytimePerCycle(rarity, 1), 1 / info.dayEvery, 1e-9, rarity)
				-- A very small chance on each roll.
				expect.truthy(EggSpec.daytimeRareChance(rarity) < 0.005, rarity)
			end
			-- About 1 in 340 for a Secret, 1 in 810 for an Eternal, in each zone that has one.
			expect.near(1 / EggSpec.daytimeRareChance("Secret"), 337.5, 1e-6)
			expect.near(1 / EggSpec.daytimeRareChance("Eternal"), 810, 1e-6)
		end)

		it("makes rare eggs rarer by day than at sunrise", function()
			for _, rarity in EggSpec.rareRarities() do
				expect.truthy(daytimePerCycle(rarity, 1) < sunrisePerCycle(rarity, 1), rarity)
			end
		end)

		it("raises both chances with server luck, by less for Divines", function()
			expect.equal(EggSpec.rareLuck("Secret", 2), 2)
			expect.equal(EggSpec.rareLuck("Secret", 4), 4)
			expect.equal(EggSpec.rareLuck("Eternal", 4), 4)
			-- Decided 22 Nov 2026: for Divines, x2 luck counts as x1.5 and x4 as x2.5.
			expect.equal(EggSpec.rareLuck("Divine", 2), 1.5)
			expect.equal(EggSpec.rareLuck("Divine", 4), 2.5)
			expect.equal(EggSpec.rareLuck("Divine", 1), 1)
			expect.equal(EggSpec.rareLuck("Mythic", 4), 1, "not a rare rarity")
			expect.equal(EggSpec.rareLuck("Secret", 0.5), 1)
			expect.equal(EggSpec.rareLuck("Secret", 0 / 0), 1)
			expect.equal(EggSpec.rareLuck("Secret"), 1)
			expect.near(EggSpec.sunriseRareChance("Secret", 2), 0.3, 1e-9)
			expect.near(EggSpec.sunriseRareChance("Eternal", 4), 0.2, 1e-9)
			expect.near(EggSpec.daytimeRareChance("Secret", 4), 4 * EggSpec.daytimeRareChance("Secret"), 1e-12)
			expect.equal(EggSpec.sunriseRareChance("Mythic", 4), 0)
		end)

		it("keeps each rare rarity rarer, even at the strongest luck, than the one before it at normal luck", function()
			local strongest = 1
			for _, multiplier in AdminTools.LUCK_MULTIPLIERS do
				strongest = math.max(strongest, multiplier)
			end
			for _, product in Shop.Products do
				if product.grant.kind == "Luck" then
					strongest = math.max(strongest, product.grant.multiplier)
				end
			end
			expect.equal(strongest, 4)
			local rare = EggSpec.rareRarities()
			for index = 2, #rare do
				local lucky, before = perCycle(rare[index], strongest), perCycle(rare[index - 1], 1)
				expect.truthy(lucky < before, `{rare[index]} at x{strongest} ({lucky}) vs {rare[index - 1]} ({before})`)
			end
			-- Today: about 1.15 Secrets a cycle on the runway at normal luck, 1 Eternal a cycle at x4.
			expect.near(perCycle("Secret", 1), 1.15, 1e-9)
			expect.near(perCycle("Eternal", 4), 1, 1e-9)
		end)
	end)

	describe("Runway wall gaps", function()
		it("puts fairly large gaps in both banks of every zone, clear of the zone's start and end", function()
			for zoneId = 1, Runway.ZONE_COUNT do
				local startZ = Runway.zoneStartZ(zoneId)
				local sides = {}
				local wide = { [1] = 0, [-1] = 0 }
				local lastEnd = { [1] = -math.huge, [-1] = -math.huge }
				for _, gap in Runway.wallGaps(zoneId) do
					expect.truthy(gap.side == 1 or gap.side == -1, "side")
					sides[gap.side] = true
					local length = gap.endZ - gap.startZ
					expect.truthy(length >= Runway.GAP_MIN_LENGTH - 1e-9, "gap of " .. length)
					-- An ordinary gap, or one of the very wide ones (decided 25 Nov 2026: "at least 3-4x larger").
					if length > Runway.GAP_MAX_LENGTH + 1e-9 then
						wide[gap.side] += 1
						expect.truthy(length >= Runway.WIDE_GAP_MIN_LENGTH - 1e-9, "gap of " .. length)
						expect.truthy(length <= Runway.WIDE_GAP_MAX_LENGTH + 1e-9, "gap of " .. length)
					end
					expect.truthy(
						gap.startZ >= startZ + Runway.GAPLESS_START,
						"clear of the gate and where eggs appear"
					)
					expect.truthy(
						gap.endZ <= startZ + Runway.zoneLength(zoneId) - Runway.GAPLESS_END,
						"clear of the next zone"
					)
					expect.truthy(gap.startZ >= lastEnd[gap.side] + Runway.BANK_MIN_LENGTH - 1e-9, "bank between gaps")
					lastEnd[gap.side] = gap.endZ
				end
				expect.truthy(sides[1] and sides[-1], "zone " .. zoneId .. " has gaps on both sides")
				expect.truthy(wide[1] >= 1 and wide[-1] >= 1, `zone {zoneId} has a very wide gap on each side`)
			end
			-- The wide ones are 3 to 5 times an ordinary gap.
			local ordinary = (Runway.GAP_MIN_LENGTH + Runway.GAP_MAX_LENGTH) / 2
			expect.truthy(Runway.WIDE_GAP_MIN_LENGTH >= 3 * ordinary, "at least 3 times")
			expect.truthy(Runway.WIDE_GAP_MAX_LENGTH >= 4 * ordinary, "up to 4 times or more")
		end)

		it("does not repeat the same pattern in neighbouring zones", function()
			for zoneId = 2, Runway.ZONE_COUNT do
				local here = Runway.wallGaps(zoneId)[1].startZ - Runway.zoneStartZ(zoneId)
				local before = Runway.wallGaps(zoneId - 1)[1].startZ - Runway.zoneStartZ(zoneId - 1)
				expect.truthy(math.abs(here - before) > 1e-6, "zone " .. zoneId)
			end
		end)

		it("repeats the last zone's gaps in each copy of it past the end, so the loop is seamless", function()
			local last = Runway.wallGaps(Runway.ZONE_COUNT)
			for copy = 1, Runway.REPEATS do
				local gaps = Runway.wallGaps(Runway.ZONE_COUNT + copy)
				expect.equal(#gaps, #last)
				for index, gap in gaps do
					expect.equal(gap.side, last[index].side)
					expect.near(gap.startZ, last[index].startZ + copy * Runway.LOOP_LENGTH, 1e-9)
				end
			end
		end)

		it("tells a bank from a gap at an egg's position", function()
			local gap = Runway.wallGaps(2)[1]
			local middle = (gap.startZ + gap.endZ) / 2
			expect.equal(Runway.wallAt(gap.side, middle, 3), false)
			expect.equal(Runway.wallAt(-gap.side, middle, 3) or Runway.wallAt(gap.side, gap.startZ + 1, 3), true)
			-- An egg wider than what is left of the gap touches the bank beside it.
			expect.equal(Runway.wallAt(gap.side, gap.startZ + 1, 3), true)
			-- The gate's stretch has no gaps.
			expect.equal(Runway.wallAt(1, Runway.zoneStartZ(3) + 10, 3), true)
			expect.equal(Runway.wallAt(-1, Runway.zoneStartZ(3) + 10, 3), true)
		end)

		it("says where the edge drops away at a gap, where an egg pressed against it goes over", function()
			-- Decided 25 Nov 2026: no railings across the gaps.
			local gap = Runway.wallGaps(2)[1]
			expect.equal(Runway.overGap(gap.side, (gap.startZ + gap.endZ) / 2), true)
			expect.equal(Runway.overGap(-gap.side, Runway.zoneStartZ(2) + 10), false, "the gate's stretch")
			expect.equal(Runway.overGap(gap.side, gap.startZ - 5), false, "beside the bank")
			expect.equal(Runway.overGap(gap.side, gap.startZ - 5, 6), true, "give or take")
			-- The endless last zone's copies have its gaps.
			local last = Runway.wallGaps(Runway.ZONE_COUNT)[1]
			local middle = (last.startZ + last.endZ) / 2
			expect.equal(Runway.overGap(last.side, middle + Runway.LOOP_LENGTH), true)
		end)
	end)

	describe("Runway bends", function()
		it("winds through every zone, straight and in the middle at the hub and at every zone's start", function()
			expect.equal(Runway.centerX(-50), 0)
			expect.equal(Runway.slope(-50), 0)
			for zoneId = 1, Runway.ZONE_COUNT + Runway.REPEATS do
				local startZ = Runway.zoneStartZ(zoneId)
				expect.near(Runway.centerX(startZ), 0, 1e-9, `zone {zoneId} start`)
				expect.near(Runway.slope(startZ), 0, 1e-9, `zone {zoneId} runs straight at its gate`)
				-- And it really winds: well off to one side somewhere in the zone.
				local furthest = 0
				for step = 0, 60 do
					furthest = math.max(furthest, math.abs(Runway.centerX(startZ + step * 10)))
				end
				expect.truthy(furthest >= 30, `zone {zoneId} swings {furthest} studs`)
			end
		end)

		it("bends smoothly and gently: no jumps, and never more than about 30 degrees off straight", function()
			local lastX = Runway.centerX(0)
			for z = 0.5, Runway.LOOP_END, 0.5 do
				local x = Runway.centerX(z)
				expect.truthy(math.abs(x - lastX) < 0.5 * 0.6, `no jump at {z}`)
				expect.truthy(math.abs(Runway.heading(z)) < math.rad(30), `gentle at {z}`)
				-- The slope is how fast the centre line moves.
				expect.near(Runway.slope(z), (Runway.centerX(z + 0.01) - Runway.centerX(z - 0.01)) / 0.02, 1e-2)
				lastX = x
			end
		end)

		it("repeats its last zone's bends, so being carried back one loop does not move anything", function()
			for z = Runway.FINAL_ZONE_START, Runway.LOOP_END, 7 do
				expect.near(Runway.centerX(z), Runway.centerX(z + Runway.LOOP_LENGTH), 1e-6)
				expect.near(
					Runway.centerX(Runway.wrapZ(z + Runway.LOOP_LENGTH)),
					Runway.centerX(z + Runway.LOOP_LENGTH),
					1e-6
				)
			end
		end)

		it("never stands an obstacle outside the runway, however wide its zone", function()
			local Obstacles = harness.load("src/shared/Obstacles")
			for _, row in Obstacles.rowsBetween(-math.huge, math.huge) do
				for _, obstacle in row.obstacles do
					for z = obstacle.z - obstacle.hz, obstacle.z + obstacle.hz, 1 do
						expect.truthy(
							obstacle.x + obstacle.hx <= Runway.edgeAt(1, z) + 1e-6
								and obstacle.x - obstacle.hx >= Runway.edgeAt(-1, z) - 1e-6,
							`{obstacle.kind} #{obstacle.id} off the runway`
						)
					end
				end
			end
		end)

		it("turns runway positions into the world and back", function()
			for _, z in { 0, 130, 777, 2100, 3333 } do
				for _, lateral in { -50, 0, 12.5 } do
					local x = Runway.worldX(lateral, z)
					expect.near(x, Runway.centerX(z) + lateral, 1e-9)
					expect.near(Runway.lateralOf(x, z), lateral, 1e-9)
				end
			end
		end)
	end)

	describe("JumpAim", function()
		-- A Common-sized egg at the middle of the runway, 100 studs down it, rolling at 27 studs a second.
		local function egg(id, x, z, speed)
			return { id = id, x = x, z = z, seatY = 18, speed = speed or 0, halfLength = 3.9, radius = 3 }
		end
		local function jumper(x, y, z, vx, vy, vz, gravity)
			return { x = x, y = y, z = z, vx = vx or 0, vy = vy or 0, vz = vz or 0, gravity = gravity or 0 }
		end

		it("works out when a jump comes back down to a height", function()
			-- Dropped from 20 studs up with gravity 10: sqrt(2 * 20 / 10) = 2 s.
			expect.near(JumpAim.timeToHeight(20, 0, 10, 0), 2)
			-- Thrown up at 10 from the ground: back down after 2 s.
			expect.near(JumpAim.timeToHeight(0, 10, 10, 0), 2)
			-- Below the height and never rising to it, or no gravity: where it is now.
			expect.equal(JumpAim.timeToHeight(0, 1, 10, 5), 0)
			expect.equal(JumpAim.timeToHeight(5, -3, 0, 0), 0)
		end)

		it("measures how far outside an egg's footprint a spot is", function()
			expect.equal(JumpAim.footprintGap(0, 0, 4, 3), 0)
			expect.equal(JumpAim.footprintGap(3.9, -2.9, 4, 3), 0, "inside, near a corner")
			expect.near(JumpAim.footprintGap(10, 0, 4, 3), 6, 1e-9)
			expect.near(JumpAim.footprintGap(0, -8, 4, 3), 5, 1e-9)
			expect.near(JumpAim.footprintGap(7, 7, 4, 3), 5, 1e-9)
		end)

		it("picks the egg a jump will come down on, allowing for the eggs rolling on meanwhile", function()
			-- Falling straight down from 38 studs with gravity 10: lands at the seat height after 2 s. The egg 40 studs
			-- behind rolls under them at 20 studs a second; the one right below now has rolled 40 studs on by then.
			local falling = jumper(0, 38, 100, 0, 0, 0, 10)
			local below = egg(1, 0, 100, 20)
			local behind = egg(2, 0, 60, 20)
			expect.equal(JumpAim.pick(falling, { below, behind }, nil, 14, 3, 3), 2)
			expect.near(JumpAim.miss(falling, behind, 3), 0, 1e-9)
			-- Moving forward with the eggs, the one below stays below.
			local riding = jumper(0, 38, 100, 0, 0, 20, 10)
			expect.equal(JumpAim.pick(riding, { below, behind }, nil, 14, 3, 3), 1)
			-- Nothing near where the jump comes down: no egg.
			expect.equal(JumpAim.pick(jumper(0, 38, 100, 40, 0, 0, 10), { below, behind }, nil, 14, 3, 3), nil)
			-- Judged from where they are now when there is no gravity (a player on a pet).
			expect.equal(JumpAim.pick(jumper(10, 40, 100), { egg(1, 0, 100), egg(2, 0, 60) }, nil, 14, 3, 3), 1)
		end)

		it("keeps the egg it picked unless another is clearly nearer", function()
			local here = jumper(0, 18, 100)
			local left = egg(1, -9, 100)
			local right = egg(2, 10, 100)
			-- Left is 1 stud nearer than right: it wins from scratch, but does not take over from right.
			expect.equal(JumpAim.pick(here, { left, right }, nil, 14, 3, 3), 1)
			expect.equal(JumpAim.pick(here, { left, right }, 2, 14, 3, 3), 2)
			-- Clearly nearer: it takes over.
			expect.equal(JumpAim.pick(here, { egg(1, -5, 100), right }, 2, 14, 3, 3), 1)
			-- An egg picked last frame that has gone (or is out of range) is dropped.
			expect.equal(JumpAim.pick(here, { left }, 2, 14, 3, 3), 1)
			expect.equal(JumpAim.pick(here, { left, egg(2, 40, 100) }, 2, 14, 3, 3), 1)
		end)

		it("catches a jumper passing close by an egg, ahead of one they would only come down on later", function()
			-- Rising high over the runway, beside an egg rolling with them; coming down 57 studs on (after 2.84 s), right
			-- on another egg standing there.
			local rising = jumper(8, 30, 100, 0, 10, 20, 10)
			local beside = egg(1, 0, 100, 20)
			local later = egg(2, 8, 157, 0)
			local reach = { range = 10, height = 20 }
			expect.equal(JumpAim.pick(rising, { beside, later }, nil, 14, 3, 6), 2, "by where they come down")
			expect.equal(JumpAim.pick(rising, { beside, later }, nil, 14, 3, 6, reach), 1, "the egg they pass")
			-- And it keeps it, even when the other is where they would come down.
			expect.equal(JumpAim.pick(rising, { beside, later }, 1, 14, 3, 6, reach), 1)
			-- Of two eggs within reach, the nearer; out of reach, by where they come down, as before.
			local nearer = egg(3, 12, 100, 20)
			expect.equal(JumpAim.pick(rising, { beside, nearer, later }, nil, 14, 3, 6, reach), 3)
			local far = jumper(40, 30, 100, 0, 10, 20, 10)
			expect.equal(JumpAim.pick(far, { beside, later }, nil, 14, 3, 6, reach), nil)
		end)

		it("takes hold of a jumper close to the egg, not far off, far above it, or below its middle", function()
			local target = egg(1, 0, 100)
			expect.truthy(JumpAim.inMagnetRange(jumper(0, 18, 100), target, 10, 20), "on top")
			expect.truthy(JumpAim.inMagnetRange(jumper(12, 30, 100), target, 10, 20), "close by, above")
			expect.falsy(JumpAim.inMagnetRange(jumper(16, 18, 100), target, 10, 20), "too far across")
			expect.falsy(JumpAim.inMagnetRange(jumper(0, 18, 115), target, 10, 20), "too far ahead")
			expect.falsy(JumpAim.inMagnetRange(jumper(0, 39, 100), target, 10, 20), "too high")
			-- The seat is 18; the egg's middle is 18 - radius - 2 = 13.
			expect.truthy(JumpAim.inMagnetRange(jumper(0, 13.5, 100), target, 10, 20), "level with it")
			expect.falsy(JumpAim.inMagnetRange(jumper(0, 12, 100), target, 10, 20), "below its middle")
		end)

		it("draws the jumper onto the egg's top, moving with it", function()
			local target = egg(1, 0, 100, 27)
			-- Right on the seat: just roll along with the egg.
			local x, y, z = JumpAim.pull(jumper(0, 18, 100), target, 9, 70)
			expect.near(x, 0, 1e-9)
			expect.near(y, 0, 1e-9)
			expect.near(z, 27, 1e-9)
			-- A little way off: pulled toward the seat in proportion.
			x, y, z = JumpAim.pull(jumper(2, 19, 100), target, 9, 70)
			expect.near(x, -18, 1e-9)
			expect.near(y, -9, 1e-9)
			expect.near(z, 27, 1e-9)
			-- Far off: the pull is capped, but the egg's own speed is always added.
			x, y, z = JumpAim.pull(jumper(30, 18, 100), target, 9, 70)
			expect.near(x, -70, 1e-9)
			expect.near(z, 27, 1e-9)
			-- Following the pull closes in on the seat within a fraction of a second.
			local at = jumper(8, 26, 96)
			local eggZ = 100
			for _ = 1, 20 do
				local vx, vy, vz = JumpAim.pull(at, egg(1, 0, eggZ, 27), 9, 70)
				at.x += vx / 60
				at.y += vy / 60
				at.z += vz / 60
				eggZ += 27 / 60
			end
			expect.truthy(JumpAim.footprintGap(at.x, at.z - eggZ, 0, 0) < 1, "within a stud after a third of a second")
			expect.truthy(math.abs(at.y - 18) < 1, "and at the seat's height")
		end)

		it("follows an egg round the runway's bends: it drifts sideways as it rolls", function()
			-- An egg 20 studs off to the side of where it would be if the runway ran straight, by the time the jumper
			-- comes down (2 s): aimed at where it will be, not where it is.
			local drifting = egg(1, 0, 100, 27)
			drifting.xAt = function(t)
				return 10 * t
			end
			drifting.vx = 10
			local falling = jumper(20, 38, 154, 0, 0, 0, 10)
			expect.near(JumpAim.miss(falling, drifting, 3), 0, 1e-9)
			expect.truthy(JumpAim.miss(falling, egg(2, 0, 100, 27), 3) > 10, "straight down +z, it would miss")
			-- The magnet moves the jumper sideways with it too.
			local x, _, z = JumpAim.pull(jumper(0, 18, 100), drifting, 9, 70)
			expect.near(x, 10, 1e-9)
			expect.near(z, 27, 1e-9)
		end)
	end)
	describe("ZoneMoods", function()
		it("puts the camera under the sea between the Ocean's walls of water, and nowhere else", function()
			local fromZ, toZ = ZoneMoods.waterSpan()
			expect.equal(fromZ, Runway.zoneStartZ(5) + ZoneMoods.WATER_INSET)
			expect.equal(toZ, Runway.zoneStartZ(6) - ZoneMoods.WATER_INSET)
			local middle = (fromZ + toZ) / 2
			local x = Runway.centerX(middle)
			local mood, weight = ZoneMoods.at(x, Runway.BASE_Y + 12, middle)
			expect.equal(mood, ZoneMoods.UNDERWATER)
			expect.equal(weight, 1)
			-- Passing through a wall of water changes the light within a few studs.
			expect.equal(select(2, ZoneMoods.at(x, Runway.BASE_Y + 12, fromZ - ZoneMoods.WATER_BLEND)), 0)
			expect.equal(select(2, ZoneMoods.at(x, Runway.BASE_Y + 12, fromZ + ZoneMoods.WATER_BLEND)), 1)
			expect.equal(select(2, ZoneMoods.at(x, Runway.BASE_Y + 12, toZ + ZoneMoods.WATER_BLEND)) > 0, false)
			-- Above the surface (an admin flying), it is not.
			expect.equal(ZoneMoods.at(x, Runway.BASE_Y + ZoneMoods.WATER_TOP + 10, middle), nil)
			-- In the water or out of it, for showing the water's light from the side it is seen from: in once more
			-- than halfway through a wall of water.
			expect.equal(ZoneMoods.inWater(x, Runway.BASE_Y + 12, middle), true)
			expect.equal(ZoneMoods.inWater(x, Runway.BASE_Y + 12, fromZ - 10), false)
			expect.equal(ZoneMoods.inWater(x, Runway.BASE_Y + 12, fromZ + 1), true)
			expect.equal(ZoneMoods.inWater(x, Runway.BASE_Y + 12, fromZ - 1), false)
			expect.equal(ZoneMoods.inWater(x, Runway.BASE_Y + ZoneMoods.WATER_TOP + 10, middle), false)
			expect.equal(ZoneMoods.inWater(Runway.centerX(500), Runway.BASE_Y + 12, 500), false)
			-- The sea is deep blue and close.
			expect.truthy(ZoneMoods.UNDERWATER.fog[3] > ZoneMoods.UNDERWATER.fog[1] * 2, "blue")
			expect.truthy(ZoneMoods.UNDERWATER.fogEnd < ZoneMoods.FOG_END / 2, "close")
		end)

		it("hangs a warm haze over the Volcano, thickening over its first stretch", function()
			local startZ = Runway.zoneStartZ(6)
			local middle = startZ + Runway.zoneLength(6) / 2
			local mood, weight = ZoneMoods.at(Runway.centerX(middle), Runway.BASE_Y + 10, middle)
			expect.equal(mood, ZoneMoods.HAZE)
			expect.equal(weight, 1)
			local _, early = ZoneMoods.at(0, Runway.BASE_Y + 10, startZ + ZoneMoods.ZONE_BLEND / 2)
			expect.truthy(early > 0 and early < 1, "fading in")
		end)

		it("turns the light down a little through the Snow, so all that white is not blinding", function()
			local middle = Runway.zoneStartZ(3) + Runway.zoneLength(3) / 2
			local mood, weight = ZoneMoods.at(Runway.centerX(middle), Runway.BASE_Y + 10, middle)
			expect.equal(mood, ZoneMoods.SNOW)
			expect.equal(weight, 1)
			expect.truthy(ZoneMoods.SNOW.exposure < 0, "darker")
			expect.equal(ZoneMoods.UNDERWATER.exposure, 0)
		end)

		it("leaves the hub and the other zones in the plain day and night", function()
			for _, z in { -200, 10, Runway.zoneStartZ(2) + 100, Runway.zoneStartZ(4) + 300, Runway.zoneStartZ(7) + 300 } do
				local mood, weight = ZoneMoods.at(Runway.centerX(z), Runway.BASE_Y + 10, z)
				expect.equal(mood, nil, `at {z}`)
				expect.equal(weight, 0)
			end
		end)

		it("keeps the hub's fog light and closes it in out on the runway", function()
			-- Decided 26 Nov 2026: the owner found the fog "has either been reduced or isnt active anymore". The hub
			-- stays crisp (decided 23 Nov 2026), and the runway fades ahead into a haze.
			local hubStart, hubEnd = ZoneMoods.baseFog(-100)
			expect.equal(hubStart, ZoneMoods.FOG_START)
			expect.equal(hubEnd, ZoneMoods.FOG_END)
			local start, finish = ZoneMoods.baseFog(Runway.zoneStartZ(2))
			expect.equal(start, ZoneMoods.RUNWAY_FOG_START)
			expect.equal(finish, ZoneMoods.RUNWAY_FOG_END)
			expect.truthy(finish < hubEnd / 2, "much closer on the runway")
			-- Thick before the edge of what a device loads (its streaming radius, 1024 studs), so the runway fades
			-- away rather than stopping short.
			expect.truthy(finish < 1024, "gone before the map stops loading")
			-- Changing smoothly from one to the other just past the start.
			local _, between = ZoneMoods.baseFog(ZoneMoods.RUNWAY_FOG_BLEND / 2)
			expect.truthy(between < hubEnd and between > finish, "in between")
			-- The Snow and the Volcano are no clearer than the rest of the runway.
			for _, mood in { ZoneMoods.SNOW, ZoneMoods.HAZE } do
				expect.truthy(mood.fogEnd <= finish, `{mood.name} at least as thick`)
			end
		end)
	end)
end
