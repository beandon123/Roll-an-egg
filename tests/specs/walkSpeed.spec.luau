--!nocheck
-- Checks how fast players walk on foot (Logic/WalkSpeed, Config/Tuning) and the x2 Speed game pass that doubles it
-- (Config/Shop), directly on the config tables.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local AdminTools = harness.load("src/shared/Config/AdminTools")
	local Shop = harness.load("src/shared/Config/Shop")
	local Tuning = harness.load("src/shared/Config/Tuning")

	local WalkSpeed = harness.load("src/server/Logic/WalkSpeed")

	describe("Walking speed", function()
		it("walks everyone at 32 studs a second, and twice that with the x2 Speed pass", function()
			expect.equal(Tuning.WALK_SPEED, 32, "decided 4 Dec 2026")
			expect.equal(Tuning.SPEED_PASS_MULTIPLIER, 2)
			expect.equal(WalkSpeed.of(false), 32)
			expect.equal(WalkSpeed.of(true), 64)
		end)

		it("lets an admin's own pick on the admin panel win over both", function()
			expect.equal(WalkSpeed.of(false, 120), 120)
			expect.equal(WalkSpeed.of(true, 16), 16)
			expect.equal(WalkSpeed.of(true, 0), 64, "no pick")
			expect.equal(AdminTools.DEFAULT_WALK_SPEED, Tuning.WALK_SPEED, "the panel shows everyone's speed picked")
			expect.truthy(table.find(AdminTools.WALK_SPEEDS, Tuning.WALK_SPEED), "and offers it")
		end)

		it("sells the x2 Speed pass for 30 Robux, after the x2 Dollars pass", function()
			local pass = Shop.PassesById.DoubleSpeed
			expect.truthy(pass, "in the shop")
			expect.equal(pass.robux, 30, "decided 4 Dec 2026")
			expect.equal(pass.title, "x2 SPEED")
			expect.equal(pass.tagline, "FOREVER!")
			expect.equal(pass.gamePassId, 0, "until the owner makes it on the Creator Dashboard")
			expect.truthy(pass.order > Shop.PassesById.DoubleDollars.order)
		end)
	end)
end
