--!nocheck
-- Checks the numbers behind leaping from egg to egg and steering on the runway (Config/Tuning, Shared/Leap), decided
-- 4 Dec 2026: "the jumps must last at least 5 seconds", and eggs and pets always go forward on the runway while their
-- riders turn them, right round if they like; and 5 Dec 2026: a leap goes "slightly faster than the fastest egg in a
-- zone" that the player's pet keeps up with, and is "easier to control".

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggSpec = harness.load("src/shared/EggSpec")
	local Leap = harness.load("src/shared/Leap")
	local PetWorth = harness.load("src/shared/PetWorth")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Runway = harness.load("src/shared/Runway")
	local Tuning = harness.load("src/shared/Config/Tuning")
	local Weight = harness.load("src/shared/Weight")
	local Weights = harness.load("src/shared/Config/Weights")

	-- Roblox's gravity, in studs a second squared; a leap feels only LEAP_GRAVITY of it (a force holds up the rest).
	local GRAVITY = 196.2
	local leapGravity = GRAVITY * Tuning.LEAP_GRAVITY

	-- Seconds a leap from `height` studs above the runway takes to come down on it.
	local function airTime(height: number): number
		local up = Tuning.LEAP_UP_SPEED
		return (up + math.sqrt(up * up + 2 * leapGravity * height)) / leapGravity
	end

	describe("Leaping", function()
		it("keeps a leaping player in the air for at least 5 seconds", function()
			expect.truthy(airTime(0) >= 5, `a leap from the runway lasts {airTime(0)} s`)
			-- And not so high they lose sight of the eggs.
			local top = Tuning.LEAP_UP_SPEED ^ 2 / (2 * leapGravity)
			expect.truthy(top <= 40, `{top} studs high at the top`)
		end)

		it("gives them time to come down from a leap off the top of the biggest egg", function()
			local radius = Weight.eggRadius(Weights.MAX_KG)
			-- Standing on top of it: no more than two and a half times its radius off the ground (lying on its side, its
			-- blocky corners reaching a little past its round), and the character's height.
			local height = radius * 2.5 + 3
			expect.truthy(
				Tuning.LEAP_TIME >= airTime(height),
				`{Tuning.LEAP_TIME} s to land, a leap off it lasts {airTime(height)} s`
			)
			-- The server only steps in once a device should have sent its player back.
			expect.truthy(Tuning.LEAP_SERVER_GRACE > 0)
		end)

		it("reaches out with the magnet over most of a leap's height", function()
			expect.truthy(Tuning.JUMP_MAGNET_HEIGHT >= 30)
		end)
	end)

	describe("Leap speed", function()
		-- The roll speed of a zone's egg of a rarity.
		local function egg(zone: number, rarity: string): number
			return EggSpec.get(zone, rarity).rollSpeed
		end
		local FOREST, OCEAN, PREHISTORIC = 1, 5, 7

		it("knows how fast each zone's eggs roll, slowest first", function()
			expect.equal(table.concat(Leap.eggSpeeds(FOREST), " "), "44 50 56 63 69 75")
			local speeds = Leap.eggSpeeds(PREHISTORIC)
			expect.equal(speeds[1], egg(PREHISTORIC, "Epic"), "its slowest egg is an Epic")
			expect.equal(speeds[#speeds], egg(PREHISTORIC, "Eternal"))
		end)

		it("is a little faster than the zone's fastest egg, with a pet at least as fast as that egg", function()
			expect.truthy(Tuning.LEAP_CATCH_UP > 0 and Tuning.LEAP_CATCH_UP <= 15, "slightly faster")
			-- A Forest Mythic pet (108) outruns every Forest egg (the Mythic, 75, is the fastest).
			local mythic = PetWorth.mountSpeed({ zone = FOREST, rarity = "Mythic" })
			expect.equal(Leap.speed(FOREST, mythic), egg(FOREST, "Mythic") + Tuning.LEAP_CATCH_UP)
			expect.equal(Leap.speed(FOREST, mythic), 85)
			-- The fastest pet there is, in the last zone: a little faster than its Eternal egg, nowhere near the pet.
			local fastest = PetWorth.mountSpeed({ zone = PREHISTORIC, rarity = "Eternal", variant = "Molten" })
			expect.truthy(fastest > 298, `{fastest}`)
			expect.equal(Leap.speed(PREHISTORIC, fastest), egg(PREHISTORIC, "Eternal") + Tuning.LEAP_CATCH_UP)
			expect.equal(Leap.speed(PREHISTORIC, fastest), 98)
		end)

		it("is a little faster than the fastest egg the pet keeps up with, below the zone's fastest", function()
			-- A Forest Rare pet (62) keeps up with a Rare egg (56), not an Epic one (63).
			local rare = PetWorth.mountSpeed({ zone = FOREST, rarity = "Rare" })
			expect.truthy(rare >= egg(FOREST, "Rare") and rare < egg(FOREST, "Epic"), `{rare}`)
			expect.equal(Leap.keepUpWith(FOREST, rare), egg(FOREST, "Rare"))
			expect.equal(Leap.speed(FOREST, rare), egg(FOREST, "Rare") + Tuning.LEAP_CATCH_UP)
			-- Exactly as fast as an egg counts.
			expect.equal(Leap.keepUpWith(FOREST, egg(FOREST, "Epic")), egg(FOREST, "Epic"))
		end)

		it("keeps up with the zone's slowest egg with no pet, or one slower than every egg there", function()
			expect.equal(Leap.speed(FOREST, nil), Rarities.Info.Common.rollSpeed + Tuning.LEAP_CATCH_UP)
			expect.equal(Leap.speed(FOREST, nil), 54)
			-- A Forest Common pet (48) in the Ocean, whose slowest egg is a Rare (56).
			local common = PetWorth.mountSpeed({ zone = FOREST, rarity = "Common" })
			expect.truthy(common < egg(OCEAN, "Rare"), `{common}`)
			expect.equal(Leap.speed(OCEAN, common), egg(OCEAN, "Rare") + Tuning.LEAP_CATCH_UP)
		end)

		it("gains a little on the egg it keeps up with, for every pet in every zone", function()
			local top = Rarities.rollSpeedOf(Rarities.RUNWAY_TOP_ORDER) + Tuning.LEAP_CATCH_UP
			for zone = 1, Runway.ZONE_COUNT do
				for _, rarity in Rarities.Order do
					local pet = PetWorth.mountSpeed({ zone = zone, rarity = rarity })
					local kept = Leap.keepUpWith(zone, pet)
					expect.truthy(kept <= math.max(pet, Leap.eggSpeeds(zone)[1]), `{zone} {rarity}`)
					expect.equal(Leap.speed(zone, pet) - kept, Tuning.LEAP_CATCH_UP, `{zone} {rarity}`)
					expect.truthy(Leap.speed(zone, pet) <= top, `never faster than the fastest egg anywhere`)
				end
			end
		end)

		it("never slows a player leaping off an egg that rolls faster", function()
			local eternal = Rarities.Info.Eternal.rollSpeed
			expect.equal(Leap.speed(FOREST, nil, eternal), eternal)
			expect.equal(Leap.speed(FOREST, nil, 20), Leap.speed(FOREST, nil))
		end)
	end)

	describe("Steering a leap", function()
		it("carries the player straight down the runway when they let go, following its bends like an egg", function()
			local vx, vz = Leap.wanted(80, 0, 0, 0)
			expect.near(vx, 0, 1e-9)
			expect.near(vz, 80, 1e-9)
			-- Where the runway swings sideways, as an egg rolling at that speed does (Controllers/EggController).
			vx, vz = Leap.wanted(80, 0.3, 0, 0)
			expect.near(vx, 0.3 * 80, 1e-9)
			expect.near(vz, 80, 1e-9)
		end)

		it("moves them across the runway without slowing them down", function()
			-- Steering toward -x (right, with the camera looking down the runway).
			local vx, vz = Leap.wanted(80, 0, -1, 0)
			expect.near(vx, -Tuning.LEAP_STRAFE_SPEED, 1e-9)
			expect.near(vz, 80, 1e-9, "as fast down the runway")
			-- Half a push, half as fast across.
			vx = Leap.wanted(80, 0, 0.5, 0)
			expect.near(vx, Tuning.LEAP_STRAFE_SPEED / 2, 1e-9)
			-- Fast enough to cross half the widest zone in one leap.
			expect.truthy(Tuning.LEAP_STRAFE_SPEED * 5 >= Runway.MAX_WIDTH / 2)
		end)

		it("slows them when they steer back, so the eggs behind catch up", function()
			local _, vz = Leap.wanted(80, 0, 0, -1)
			expect.near(vz, 80 * (1 - Tuning.LEAP_BRAKE), 1e-9)
			expect.truthy(vz > 0, "still going down the runway")
			expect.truthy(vz < Rarities.Info.Common.rollSpeed, "slower than any egg")
			-- Forward is the leap's own speed: no faster.
			_, vz = Leap.wanted(80, 0, 0, 1)
			expect.near(vz, 80, 1e-9)
		end)

		it("eases toward where they steer within a fraction of a second, without a jerk", function()
			local vx, vz = Leap.steer(0, 80, 80, 0, -1, 0, 1 / 60)
			expect.truthy(vx < 0 and vx > -Tuning.LEAP_STRAFE_SPEED / 4, `one frame: {vx}`)
			expect.near(vz, 80, 1e-9)
			for _ = 2, 30 do
				vx, vz = Leap.steer(vx, vz, 80, 0, -1, 0, 1 / 60)
			end
			expect.truthy(vx < -Tuning.LEAP_STRAFE_SPEED * 0.9, `half a second: {vx}`)
			-- Thrown sideways (off an egg, tumbling): back to straight down the runway.
			vx, vz = 30, 40
			for _ = 1, 60 do
				vx, vz = Leap.steer(vx, vz, 80, 0, 0, 0, 1 / 60)
			end
			expect.near(vx, 0, 1)
			expect.near(vz, 80, 1)
		end)
	end)

	describe("Turning on the runway", function()
		it("turns an egg and a pet right round in about a second", function()
			expect.truthy(Tuning.EGG_TURN_RATE >= 180, "egg")
			expect.truthy(Tuning.PET_TURN_RATE >= 180, "pet")
		end)

		it("sends a rider's egg ten times a second, and allows a slow network a second", function()
			expect.equal(Tuning.LATERAL_SEND_RATE, 10)
			expect.truthy(Tuning.DRIVE_REPORT_SLACK >= 1 / Tuning.LATERAL_SEND_RATE)
		end)
	end)
end
