--!nocheck
-- Checks offline earnings (Logic/Offline) and the "Claim x3" product (Config/Shop), directly on saved-data tables.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local Shop = harness.load("src/shared/Config/Shop")
	local Tuning = harness.load("src/shared/Config/Tuning")
	local Offline = harness.load("src/server/Logic/Offline")

	local function newData(lastSeen: number?)
		return { Dollars = 0, LastSeen = lastSeen or 0, Offline = { amount = 0, given = 0, away = 0 } }
	end

	describe("Offline earnings", function()
		it("pays what the pen earns in the first hour away, and nothing beyond it", function()
			expect.equal(Tuning.OFFLINE_CAP, 3600)
			expect.equal(Offline.earnings(10, 600), 6000)
			expect.equal(Offline.earnings(10, 3600), 36000)
			expect.equal(Offline.earnings(10, 3600 * 24), 36000, "a day away earns the same as an hour")
			expect.equal(Offline.earnings(0, 3600), 0, "a pen that earns nothing")
			expect.equal(Offline.earnings(2.5, 3), 7, "whole dollars")
		end)

		it("welcomes a player back with what their pen earned while away, and marks them as here", function()
			local data = newData(1000)
			local amount, away = Offline.welcome(data, 5, 1000 + 1800)
			expect.equal(amount, 9000)
			expect.equal(away, 1800)
			expect.equal(data.LastSeen, 2800)
			expect.equal(data.Offline.amount, 9000)
			expect.equal(data.Offline.away, 1800)
			expect.equal(Offline.unpaid(data), 9000)
			expect.equal(data.Dollars, 0, "not paid until claimed")
		end)

		it("shows nothing to a new player or a pen that earns nothing, but something on every other login", function()
			local new = newData(0)
			expect.equal(Offline.welcome(new, 100, 5000), 0, "never seen before")
			expect.equal(new.LastSeen, 5000)
			expect.equal(Offline.welcome(newData(1000), 0, 9000), 0, "empty pen")
			expect.equal(Tuning.OFFLINE_MIN_AWAY, 0)
			expect.equal(Offline.welcome(newData(1000), 100, 1000 + 5), 500, "a quick rejoin still shows the popup")
			expect.equal(Offline.welcome(newData(1000), 100, 1000 + 60), 6000)
			expect.equal(Offline.welcome(newData(5000), 100, 4000), 0, "a clock that went backwards")
		end)

		it("pays at x1 on Claim!, once", function()
			local data = newData(0)
			data.LastSeen = 100
			Offline.welcome(data, 2, 100 + 1000)
			expect.equal(Offline.claim(data, 1), 2000)
			expect.equal(data.Dollars, 2000)
			expect.equal(Offline.claim(data, 1), 0, "claiming again adds nothing")
			expect.equal(data.Dollars, 2000)
			expect.equal(Offline.unpaid(data), 0)
		end)

		it("pays three times as much with Claim x3, even after claiming at x1 first", function()
			expect.equal(Tuning.OFFLINE_CLAIM_MULTIPLIER, 3)
			local data = newData(100)
			Offline.welcome(data, 1, 100 + 600)
			expect.equal(Offline.canTriple(data), true)
			expect.equal(Offline.triple(data), 1800)
			expect.equal(data.Dollars, 1800)
			expect.equal(Offline.canTriple(data), false, "already tripled")
			expect.equal(Offline.claim(data, 1), 0, "Claim! afterwards adds nothing")

			local first = newData(100)
			Offline.welcome(first, 1, 100 + 600)
			Offline.claim(first, 1)
			expect.equal(Offline.canTriple(first), true)
			expect.equal(Offline.triple(first), 1200, "the other two thirds")
			expect.equal(first.Dollars, 1800)
		end)

		it("always gives something for a Claim x3 purchase, even one that arrives late", function()
			-- Bought twice (the server never offers it twice, but a purchase must always pay).
			local data = newData(100)
			Offline.welcome(data, 1, 100 + 600)
			Offline.triple(data)
			expect.equal(Offline.triple(data), 1200)
			expect.equal(data.Dollars, 3000)
			-- Bought just before leaving; the purchase only arrives after a quick rejoin with nothing new earned.
			local late = newData(100)
			Offline.welcome(late, 1, 100 + 600)
			Offline.bank(late)
			expect.equal(late.Dollars, 600, "paid at x1 on leaving")
			expect.equal(Offline.welcome(late, 0, 100 + 600 + 30), 0, "nothing new earned")
			expect.equal(Offline.triple(late), 1200, "the earlier earnings are still there to triple")
			expect.equal(late.Dollars, 1800)
		end)

		it("never loses earnings: anything unclaimed is paid on leaving or coming back", function()
			local data = newData(100)
			Offline.welcome(data, 3, 100 + 1000)
			expect.equal(Offline.bank(data), 3000, "paid as they leave")
			expect.equal(data.Dollars, 3000)
			-- A server that crashed before they left: paid as they come back, with the new earnings on top.
			local crashed = newData(100)
			Offline.welcome(crashed, 3, 100 + 1000)
			local amount = Offline.welcome(crashed, 3, 1100 + 500)
			expect.equal(crashed.Dollars, 3000, "last time's, paid")
			expect.equal(amount, 1500, "this time's, to claim")
		end)

		it("copes with saved data from before offline earnings", function()
			local old = { Dollars = 50 }
			expect.equal(Offline.awayFor(old, 1000), 0)
			expect.equal(Offline.unpaid(old), 0)
			expect.equal(Offline.welcome(old, 10, 1000), 0)
			expect.equal(old.LastSeen, 1000)
			expect.equal(old.Dollars, 50)
			expect.equal(Offline.canTriple(old), false)
		end)

		it("sells Claim x3 as a developer product the shop does not list", function()
			local triple = Shop.OfflineTriple
			expect.equal(triple.id, "OfflineTriple")
			expect.equal(triple.robux, 49)
			expect.equal(Shop.ProductsById[triple.id], nil, "not a shop card")
			-- Until it has an ID, no purchase can match it; once it has one, a purchase grants it.
			expect.equal(Shop.rewardForProductId(0), nil)
			local saved = triple.productId
			triple.productId = 123456
			local reward, itemId = Shop.rewardForProductId(123456)
			triple.productId = saved
			expect.equal(reward and reward.kind, "OfflineTriple")
			expect.equal(itemId, "OfflineTriple")
		end)
	end)
end
