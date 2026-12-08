--!nocheck
-- Checks the maths behind the upgrade shows (Shared/UpgradeShow; decided 5 Dec 2026: "Create an animation for every
-- time you upgrade your rolling stick and pen space, make it look excellent"): every piece that springs up ends
-- exactly where the server built it, the sparks run round the fence from the gate to the back, the new roller ends
-- on its axle turned whole turns, and the splash says what the player got.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local PenLooks = harness.load("src/shared/Config/PenLooks")
	local Plots = harness.load("src/shared/Plots")
	local Sticks = harness.load("src/shared/Config/Sticks")
	local UpgradeShow = harness.load("src/shared/UpgradeShow")

	local PEN = UpgradeShow.PEN
	local STICK = UpgradeShow.STICK
	local HALF = Plots.DEPTH / 2

	describe("Upgrade shows: easing", function()
		it("starts every easing at 0 and ends it exactly on 1, the springy ones shooting past first", function()
			for _, overshoot in { 0, PEN.overshoot, STICK.overshoot, STICK.riddenOvershoot } do
				expect.near(UpgradeShow.backOut(0, overshoot), 0, 1e-9)
				expect.equal(UpgradeShow.backOut(1, overshoot), 1)
			end
			expect.near(UpgradeShow.easeOut(0), 0, 1e-9)
			expect.equal(UpgradeShow.easeOut(1), 1)
			expect.equal(UpgradeShow.pop(1), 1)
			local highest = 0
			for step = 0, 100 do
				highest = math.max(highest, UpgradeShow.backOut(step / 100, PEN.overshoot))
			end
			expect.truthy(highest > 1.05 and highest < 1.25, `a piece shoots {highest}x past its spot, then settles`)
		end)

		it("plays only a fresh mark, not one left from before", function()
			expect.equal(UpgradeShow.isFresh(100, 100.2), true)
			expect.equal(UpgradeShow.isFresh(100, 100 + UpgradeShow.FRESH + 0.1), false)
			expect.equal(UpgradeShow.isFresh(nil, 100), false)
			expect.equal(UpgradeShow.isFresh("100", 100), false)
		end)
	end)

	describe("Upgrade shows: the pen", function()
		it("runs the two sparks from the middle of the gate round the fence to the middle of the back", function()
			for level = 2, Plots.MAX_LEVEL do
				local width = Plots.penWidth(level)
				for _, side in { 1, -1 } do
					local inward, along = UpgradeShow.sparkAt(width, 0, side)
					expect.equal(inward, 0)
					expect.equal(along, 0)
					inward, along = UpgradeShow.sparkAt(width, PEN.sweep / 2, side)
					expect.truthy(along * side > 0, "each down its own side")
					inward, along = UpgradeShow.sparkAt(width, PEN.sweep, side)
					expect.near(inward, width, 1e-9)
					expect.near(along, 0, 1e-9)
				end
			end
		end)

		it("raises the gate first, the sides next and the back last, as the sparks pass", function()
			local width = Plots.penWidth(5)
			local gate = UpgradeShow.penDelay(width, 0, Plots.GATE_HALF_WIDTH)
			local corner = UpgradeShow.penDelay(width, 0, HALF)
			local side = UpgradeShow.penDelay(width, width / 2, -HALF)
			local back = UpgradeShow.penDelay(width, width, 0)
			expect.truthy(gate < corner and corner < side and side < back, `{gate} < {corner} < {side} < {back}`)
			expect.near(back, PEN.sweep, 1e-9)
			-- Both sides alike.
			expect.equal(UpgradeShow.penDelay(width, width / 3, HALF), UpgradeShow.penDelay(width, width / 3, -HALF))
			-- Where a spark is when it gets to a piece is where that piece is.
			for _, t in { 0.2, 0.7, 1.1 } do
				local inward, along = UpgradeShow.sparkAt(width, t, 1)
				expect.near(UpgradeShow.penDelay(width, inward, along), t, 1e-6)
			end
		end)

		it("keeps every piece under the ground until the sparks reach it, then ends it exactly on its spot", function()
			local depth = UpgradeShow.penDepth(18)
			expect.equal(depth, 19)
			expect.equal(UpgradeShow.penDepth(0.5), PEN.shallowest)
			expect.equal(UpgradeShow.penDepth(80), PEN.deepest)
			local delay = 0.6
			expect.equal(UpgradeShow.penLift(0, delay, depth), -depth)
			expect.equal(UpgradeShow.penLift(delay, delay, depth), -depth)
			local shot = false
			for step = 1, 99 do
				local lift = UpgradeShow.penLift(delay + PEN.rise * step / 100, delay, depth)
				shot = shot or lift > 0
			end
			expect.truthy(shot, "it springs up past its spot")
			expect.equal(UpgradeShow.penLift(delay + PEN.rise, delay, depth), 0)
			expect.equal(UpgradeShow.penLift(UpgradeShow.penLength(), delay, depth), 0)
			-- The last piece (at the back) has settled before the show's end.
			expect.truthy(PEN.sweep + PEN.rise <= UpgradeShow.penLength())
		end)

		it("spreads the sandy floor from the old pen's size to the new one's", function()
			local old, new = Plots.penWidth(3), Plots.penWidth(4)
			expect.equal(UpgradeShow.floorWidth(0, old, new), old)
			local middle = UpgradeShow.floorWidth(PEN.sweep / 2, old, new)
			expect.truthy(middle > old and middle < new)
			expect.equal(UpgradeShow.floorWidth(PEN.sweep, old, new), new)
			expect.equal(UpgradeShow.floorWidth(10, old, new), new)
		end)

		it("sends up fireworks while the pen comes up, fewer in Performance Mode", function()
			local times = UpgradeShow.fireworkTimes(false)
			expect.equal(#times, PEN.fireworks)
			expect.equal(#UpgradeShow.fireworkTimes(true), PEN.fireworksLite)
			for index = 2, #times do
				expect.truthy(times[index] > times[index - 1])
			end
			expect.truthy(times[#times] < UpgradeShow.penLength())
		end)

		it("says what the new pen is called and what it holds", function()
			local lines = UpgradeShow.penLines(3)
			expect.equal(lines.title, "PEN UPGRADED!")
			expect.equal(lines.name, PenLooks.get(3).name)
			expect.equal(lines.level, "LEVEL 3")
			expect.equal(lines.detail, `Room for {Plots.eggCapacity(3)} eggs and {Plots.petCapacity(3)} pets`)
		end)
	end)

	describe("Upgrade shows: the stick", function()
		it("brings the new roller up out of the pool and ends it on its axle, turned whole turns", function()
			for level = 1, Sticks.MAX_LEVEL do
				for _, ridden in { false, true } do
					local lift, spin = UpgradeShow.roller(0, level, ridden)
					expect.equal(lift, -UpgradeShow.rollerDepth(level))
					expect.equal(spin, 0)
					-- Its top starts under the plaza, hidden.
					expect.truthy(Sticks.axleHeight(level) + lift + Sticks.tier(level).reach < 0)
					lift, spin = UpgradeShow.roller(UpgradeShow.stickLength(), level, ridden)
					expect.equal(lift, 0)
					expect.near(spin % (2 * math.pi), 0, 1e-9)
					expect.truthy(spin > 0, "it turned")
				end
			end
		end)

		it("lets the roller shoot only a little past its axle with someone standing on it", function()
			local most, mostRidden = 0, 0
			for step = 0, 200 do
				local t = STICK.riseAt + STICK.rise * step / 200
				most = math.max(most, (UpgradeShow.roller(t, 4, false)))
				mostRidden = math.max(mostRidden, (UpgradeShow.roller(t, 4, true)))
			end
			expect.truthy(most > 0.3, `it bounces past its axle ({most} studs)`)
			expect.truthy(mostRidden < most and mostRidden < 0.6, `gently under a rider ({mostRidden} studs)`)
		end)

		it("brings the posts up first and ends them exactly on their spots", function()
			expect.truthy(UpgradeShow.postsLift(0, 3) < 0)
			expect.equal(UpgradeShow.postsLift(STICK.postsAt + STICK.postsRise, 3), 0)
			expect.equal(UpgradeShow.postsLift(UpgradeShow.stickLength(), 3), 0)
		end)

		it("says which tier the stick is now and what a roll gives", function()
			local lines = UpgradeShow.stickLines(2)
			expect.equal(lines.title, "STICK UPGRADED!")
			expect.equal(lines.name, Sticks.tier(2).name)
			expect.equal(lines.level, "LEVEL 2")
			expect.equal(lines.detail, `+{Sticks.tier(2).perRep} Stamina a roll`)
			expect.equal(lines.color, Sticks.tier(2).color)
		end)

		it("letters the titles in the rainbow, skipping spaces", function()
			local text = UpgradeShow.rainbowText("PEN UP")
			local _, letters = string.gsub(text, "<font", "")
			expect.equal(letters, 5)
			expect.truthy(string.find(text, "</font> <font", 1, true), "the space is left plain")
		end)
	end)
end
