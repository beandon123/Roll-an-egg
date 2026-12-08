--!nocheck
-- Tests for the blocky egg models (Shared/EggModels): every egg in the zones' lineups (and every shelved one)
-- exists, is different from the others, holds together, and stays within a part budget. How the eggs look is checked by eye in the egg gallery
-- (lune run tools/egg-gallery).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggModels = harness.load("src/shared/EggModels")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Rewards = harness.load("src/shared/Config/Rewards")
	local Zones = harness.load("src/shared/Config/Zones")

	local MATERIALS = { SmoothPlastic = true, Neon = true, Glass = true }
	-- Most eggs on the runway are Common or Uncommon, so those stay light. Rarer eggs are seldom on screen.
	local COMMON_BUDGET = 70
	local BUDGET = 230
	-- The Golem Egg is sold in the shop and only ever drawn one at a time (its card, the Index, opening it), never on the
	-- runway, so it may be a showpiece.
	local PREMIUM_BUDGET = 320

	-- Every egg with a design: the 56 in the zones' lineups, then the shelved ones, then the Golem Egg (sold in the
	-- shop) and the Obsidian Drake's (won on the Lucky Wheel), neither dropped on the runway.
	local function each(body)
		for _, entry in EggModels.lineup() do
			body(EggModels.get(entry.kind), entry.rarity)
		end
		for _, kind in EggModels.shelved() do
			local model = EggModels.get(kind)
			body(model, model.rarity)
		end
		local golemEgg = EggModels.get("GolemEgg")
		body(golemEgg, golemEgg.rarity)
		local drakeEgg = EggModels.get(Rewards.WHEEL_PET.egg)
		body(drakeEgg, drakeEgg.rarity)
	end

	describe("the Golem Egg", function()
		it("is drawn at Divine, neither in a zone nor shelved", function()
			local model = EggModels.get("GolemEgg")
			expect.truthy(model, "the Golem Egg has a design")
			expect.equal(model.rarity, "Divine")
			expect.equal(model.shelved, false)
			expect.equal(model.zone, 0)
			expect.falsy(table.find(EggModels.shelved(), "GolemEgg"), "not listed as shelved")
			expect.equal(EggModels.describe("GolemEgg").name, "Titan Egg")
		end)
	end)

	describe("the Obsidian Drake's egg", function()
		it("is drawn at Eternal, neither in a zone nor shelved, and as a magma egg", function()
			local model = EggModels.get(Rewards.WHEEL_PET.egg)
			expect.truthy(model, "the drake's egg has a design")
			expect.equal(model.rarity, "Eternal")
			expect.equal(model.shelved, false)
			expect.equal(model.zone, 0)
			expect.falsy(table.find(EggModels.shelved(), Rewards.WHEEL_PET.egg), "not listed as shelved")
			expect.equal(EggModels.describe(Rewards.WHEEL_PET.egg).hatches, "Obsidian Drake")
			local magma = EggModels.get(Rewards.WHEEL_PET.egg, "Molten")
			expect.equal(magma.loose, 0)
			expect.equal(magma.light.color[1], 255, "a fiery light")
		end)
	end)

	-- Whether any box reaches outside the plain shell (ears, horns, fins and so on).
	local function sticksOut(model): boolean
		local reach = EggModels.RADIUS + 0.2
		local half = EggModels.LAYERS / 2 + 0.2
		for _, box in model.boxes do
			if
				math.abs(box.x) + box.sx / 2 > reach
				or math.abs(box.z) + box.sz / 2 > reach
				or math.abs(box.y) + box.sy / 2 > half
			then
				return true
			end
		end
		return false
	end

	describe("EggModels", function()
		it("has a model for every egg in every zone, 8 per zone", function()
			local lineup = EggModels.lineup()
			expect.equal(#lineup, 56)
			local perZone = {}
			for _, entry in lineup do
				local model = EggModels.get(entry.kind)
				expect.truthy(model, entry.kind)
				expect.equal(model.zone, entry.zone, entry.kind .. " zone")
				expect.equal(model.rarity, entry.rarity, entry.kind .. " rarity")
				expect.falsy(model.shelved, entry.kind .. " shelved")
				perZone[entry.zone] = (perZone[entry.zone] or 0) + 1
			end
			for zoneId, zone in Zones.List do
				expect.equal(perZone[zoneId] or 0, #zone.eggs, "zone " .. zoneId)
				expect.equal(#zone.eggs, 8, zone.key .. " eggs")
			end
			expect.equal(EggModels.get("NoSuchEgg"), nil)
			expect.equal(EggModels.describe("MossStag").name, "Moss Stag Egg")
			expect.equal(EggModels.describe("NoSuchEgg"), nil)
		end)

		it("keeps shelved eggs out of the zones, ready to come back", function()
			local shelved = EggModels.shelved()
			expect.equal(
				table.concat(shelved, ","),
				"Ash,Seafoam,MagmaToad,CinderBoar,KingCrab,LavaGolem,Treant,FrostDragon,MagmaDragon,JadeGuardian"
			)
			for _, kind in shelved do
				local model = EggModels.get(kind)
				expect.truthy(model.shelved, kind)
				expect.equal(model.zone, 0, kind .. " zone")
			end
			expect.equal(EggModels.get("MagmaDragon").rarity, "Secret")
			-- Taken out of their zones on 26 Nov 2026: the golems' eggs (their pets moved to the Golem Egg) and the
			-- Cinder Boar's (the Blaze Stallion took its place).
			expect.equal(EggModels.get("LavaGolem").rarity, "Mythic")
			expect.equal(EggModels.get("JadeGuardian").rarity, "Eternal")
			expect.equal(EggModels.get("CinderBoar").rarity, "Epic")
			-- And on 27 Nov 2026 the Treant's, when the Toadstool King took its place and the Treant went to the Golem
			-- Egg.
			expect.equal(EggModels.get("Treant").rarity, "Mythic")
			expect.equal(EggModels.get("ToadstoolKing").rarity, "Mythic")
			expect.equal(EggModels.get("ToadstoolKing").zone, 1)
			-- Renamed so the two toadstool eggs' names are not alike (27 Nov 2026); their kinds stay for saves.
			expect.equal(EggModels.get("Toadstool").name, "Mushroom Egg")
			expect.equal(EggModels.get("ToadstoolKing").name, "Crowned Toad Egg")
			-- Deleted with their pets at the owner's request (23 Nov 2026), not shelved.
			for _, kind in { "Chameleon", "Morpho", "Silverback", "TitanBeetle", "EternalPhoenix" } do
				expect.equal(EggModels.get(kind), nil, kind)
			end
		end)

		it("gives every egg its own name and its own look", function()
			local names, looks = {}, {}
			each(function(model)
				expect.falsy(names[model.name], "duplicate name " .. model.name)
				names[model.name] = true
				local parts = {}
				for _, box in model.boxes do
					table.insert(
						parts,
						string.format(
							"%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%s",
							box.x,
							box.y,
							box.z,
							box.sx,
							box.sy,
							box.sz,
							box.color[1],
							box.color[2],
							box.color[3],
							box.material
						)
					)
				end
				table.sort(parts)
				local signature = table.concat(parts, ";")
				expect.falsy(looks[signature], model.name .. " looks the same as " .. tostring(looks[signature]))
				looks[signature] = model.name
				expect.truthy(model.hatches ~= nil and model.hatches ~= "", model.name .. " says what hatches")
			end)
		end)

		it("has no decorations floating loose", function()
			each(function(model)
				expect.equal(model.loose, 0, model.name .. " loose cells")
			end)
		end)

		it("stays within its part budget and close to the egg", function()
			each(function(model, rarity)
				local limit = if model.kind == "GolemEgg"
					then PREMIUM_BUDGET
					elseif Rarities.Info[rarity].order <= 2 then COMMON_BUDGET
					else BUDGET
				expect.truthy(#model.boxes <= limit, `{model.name} has {#model.boxes} boxes (limit {limit})`)
				for _, box in model.boxes do
					expect.truthy(MATERIALS[box.material], model.name .. " material " .. box.material)
					expect.truthy(box.sx > 0 and box.sy > 0 and box.sz > 0, model.name .. " box size")
					expect.truthy(math.abs(box.x) <= 10 and math.abs(box.z) <= 10, model.name .. " sideways reach")
					expect.truthy(box.y >= -12 and box.y <= 17, model.name .. " length reach")
				end
			end)
		end)

		it("goes from plain Commons to eggs that look like their pet", function()
			each(function(model, rarity)
				local order = Rarities.Info[rarity].order
				if rarity == "Common" then
					expect.falsy(sticksOut(model), model.name .. " should be a plain egg")
				end
				if order >= 4 then
					expect.truthy(sticksOut(model), model.name .. " should have pet features (ears, horns, fins...)")
				end
			end)
		end)

		it("makes Legendary and rarer eggs glow, and Mythic and rarer sparkle", function()
			each(function(model, rarity)
				local order = Rarities.Info[rarity].order
				expect.equal(model.light ~= nil, order >= 5, model.name .. " light")
				if order >= 6 then
					expect.truthy(model.particles, model.name .. " particles")
				end
				if order <= 4 then
					expect.falsy(model.particles, model.name .. " particles")
				end
				-- Secret's rarity colour is nearly black; its glow must still show.
				for _, effect in { model.light, model.particles } do
					local c = effect.color
					expect.truthy(math.max(c[1], c[2], c[3]) > 120, model.name .. " glow is bright enough")
				end
			end)
		end)

		it("builds the same egg every time", function()
			local first = EggModels.get("Cerberus")
			expect.truthy(first == EggModels.get("Cerberus"), "cached")
			expect.equal(first.rarity, "Secret")
		end)
	end)
end
