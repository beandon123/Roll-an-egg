--!nocheck
-- Checks the Friend Boost's rules (Logic/Friends): how much friends in the server add to a pen's earnings, and the
-- tracker of who is friends with whom.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local Tuning = harness.load("src/shared/Config/Tuning")
	local Friends = harness.load("src/server/Logic/Friends")

	describe("Friend Boost", function()
		it("adds +10% for each friend in the server, up to +50% (proposed)", function()
			expect.equal(Tuning.FRIEND_BOOST_PER_FRIEND, 0.1)
			expect.equal(Tuning.FRIEND_BOOST_MAX_FRIENDS, 5)
			expect.equal(Friends.percent(0), 0)
			expect.equal(Friends.percent(1), 10)
			expect.equal(Friends.percent(3), 30)
			expect.equal(Friends.percent(5), 50)
			expect.equal(Friends.percent(9), 50, "no more than five friends count")
			expect.near(Friends.multiplier(0), 1, 1e-9)
			expect.near(Friends.multiplier(2), 1.2, 1e-9)
			expect.near(Friends.multiplier(12), 1.5, 1e-9)
			expect.equal(Friends.percent(-1), 0)
		end)

		it("keeps track of who is friends with whom, both ways, and forgets a player who leaves", function()
			local tracker = Friends.tracker()
			tracker:add(1, 2)
			tracker:add(1, 3)
			tracker:add(2, 1)
			tracker:add(4, 4)
			expect.equal(tracker:count(1), 2)
			expect.equal(tracker:count(2), 1)
			expect.equal(tracker:count(3), 1)
			expect.equal(tracker:count(4), 0, "nobody is their own friend")
			expect.equal(tracker:areFriends(2, 1), true)
			expect.equal(tracker:areFriends(2, 3), false)

			local left = tracker:remove(1)
			expect.equal(#left, 2)
			expect.equal(left[1], 2)
			expect.equal(left[2], 3)
			expect.equal(tracker:count(1), 0)
			expect.equal(tracker:count(2), 0)
			expect.equal(tracker:count(3), 0)
			expect.equal(#tracker:remove(99), 0, "someone it never heard of")
		end)
	end)
end
