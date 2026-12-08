--!nocheck
-- Checks the eggs not yet put down (decided 5 Dec 2026): they share a stack (one tool in the hotbar, one card in the
-- Inventory) only when exactly the same (Shared/EggStacks), and are drawn as big as their weight makes them, in the pen
-- and in the hand (Shared/EggSizes).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggSizes = harness.load("src/shared/EggSizes")
	local EggStacks = harness.load("src/shared/EggStacks")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Weights = harness.load("src/shared/Config/Weights")

	local function egg(uid, fields)
		local item = { uid = uid, kind = "Acorn", zone = 1, rarity = "Common", kg = 1200 }
		for key, value in fields or {} do
			item[key] = value
		end
		return item
	end

	describe("Egg stacks", function()
		it("stacks eggs only when they are exactly the same", function()
			local base = EggStacks.key(egg("a"))
			expect.equal(EggStacks.key(egg("b")), base, "the same egg twice")
			expect.equal(EggStacks.key(egg("b", { variant = "Normal" })), base, "Normal is no mutation")
			expect.equal(EggStacks.key(egg("b", { variant = "" })), base, "nor is an empty one")
			for label, fields in
				{
					weight = { kg = 1201 },
					mutation = { variant = "Molten" },
					kind = { kind = "Leafy" },
					rarity = { rarity = "Rare" },
					zone = { zone = 2 },
					starter = { starter = true },
				}
			do
				expect.truthy(EggStacks.key(egg("b", fields)) ~= base, `a different {label} is its own stack`)
			end
		end)

		it("groups eggs in the order each stack was first claimed, counting them", function()
			local stacks = EggStacks.group({
				egg("1"),
				egg("2", { kg = 3000 }),
				egg("3"),
				egg("4", { variant = "Molten" }),
				egg("5", { kg = 3000 }),
				egg("6"),
			})
			expect.equal(#stacks, 3)
			expect.equal(stacks[1].count, 3)
			expect.equal(table.concat(stacks[1].uids, ","), "1,3,6")
			expect.equal(stacks[2].kg, 3000)
			expect.equal(stacks[2].count, 2)
			expect.equal(stacks[3].variant, "Molten")
			expect.equal(stacks[3].count, 1)
			expect.equal(stacks[1].key, EggStacks.key(egg("1")))
		end)

		it("counts an old save's egg as the kind it is given", function()
			local old = egg("1")
			old.kind = nil
			local stacks = EggStacks.group({ old, egg("2", { kind = "Leafy" }) }, function(item)
				return item.kind or "Leafy"
			end)
			expect.equal(#stacks, 1)
			expect.equal(stacks[1].kind, "Leafy")
			expect.equal(stacks[1].count, 2)
		end)

		it("fills in a missing zone, rarity and weight", function()
			local stack = EggStacks.group({ { uid = "1", kind = "Acorn" } })[1]
			expect.equal(stack.zone, 0)
			expect.equal(stack.rarity, "Common")
			expect.equal(stack.kg, Weights.TYPICAL_KG)
			expect.equal(stack.variant, nil)
			expect.equal(stack.starter, false)
		end)

		it("names a stack for its mutation, egg, weight and count", function()
			expect.equal(EggStacks.label("Acorn Egg", { kg = 1200, count = 1 }), "Acorn Egg (1.2K kg)")
			expect.equal(EggStacks.label("Acorn Egg", { kg = 1200, count = 3 }), "Acorn Egg (1.2K kg) x3")
			expect.equal(
				EggStacks.label("Acorn Egg", { variant = "Molten", kg = 50000, count = 2 }),
				"Molten Acorn Egg (50K kg) x2"
			)
			expect.equal(
				EggStacks.label("Acorn Egg", { variant = "Normal", kg = 100, count = 1 }),
				"Acorn Egg (100 kg)"
			)
		end)
	end)

	describe("Egg sizes", function()
		it("draws a typical Common egg at the pen's usual size, and half that in the hand", function()
			local pen = EggSizes.pen(Weights.TYPICAL_KG, "Common")
			expect.near(pen.radius, EggSizes.PEN_EGG.radius, 1e-6)
			expect.near(pen.halfLength, EggSizes.PEN_EGG.halfLength, 1e-6)
			local held = EggSizes.held(Weights.TYPICAL_KG, "Common")
			expect.near(held.radius, EggSizes.PEN_EGG.radius * EggSizes.HELD_SCALE, 1e-6)
			expect.near(held.halfLength / held.radius, EggSizes.PEN_EGG.halfLength / EggSizes.PEN_EGG.radius, 1e-6)
		end)

		it("makes heavier and rarer eggs bigger, in the pen and in the hand", function()
			local last = 0
			for _, kg in { 100, 1000, 10_000, 50_000, 500_000, 5_000_000 } do
				local held = EggSizes.held(kg, "Common").radius
				expect.truthy(held >= last, `a {kg} kg egg is no smaller in the hand than a lighter one`)
				last = held
			end
			expect.truthy(
				EggSizes.held(5_000_000, "Common").radius > EggSizes.held(100, "Common").radius,
				"a giant egg is bigger in the hand than a tiny one"
			)
			expect.truthy(EggSizes.pen(500_000, "Common").radius > EggSizes.pen(1000, "Common").radius)
			for index = 2, #Rarities.Order do
				local rarity, lower = Rarities.Order[index], Rarities.Order[index - 1]
				expect.truthy(
					EggSizes.held(1000, rarity).radius >= EggSizes.held(1000, lower).radius,
					`a {rarity} egg is no smaller than a {lower} one`
				)
			end
		end)

		it("keeps pen eggs on their beds and held eggs within reason", function()
			for _, kg in { 1, 100, 50_000, 49_999_999, 1e12 } do
				for _, rarity in Rarities.Order do
					local pen = EggSizes.pen(kg, rarity)
					expect.truthy(pen.radius <= Weights.PEN_EGG_MAX_RADIUS + 1e-9, `{kg} kg {rarity} fits its bed`)
					local held = EggSizes.held(kg, rarity)
					expect.truthy(held.radius >= EggSizes.HELD_MIN_RADIUS - 1e-9, `{kg} kg {rarity} can be seen`)
					expect.truthy(held.radius <= EggSizes.HELD_MAX_RADIUS + 1e-9, `{kg} kg {rarity} is a handful`)
				end
			end
		end)
	end)
end
