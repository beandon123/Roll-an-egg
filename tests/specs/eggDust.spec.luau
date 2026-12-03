--!nocheck
-- Checks the cloud a rolling egg kicks up (decided 27 Nov 2026; Shared/EggDust): themed for each zone (white powder
-- in the Snow, silt and bubbles in the Ocean, embers in the Volcano ...), more visible than before, and as big as the
-- egg.

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggDust = harness.load("src/shared/EggDust")
	local Weight = harness.load("src/shared/Weight")
	local Weights = harness.load("src/shared/Config/Weights")
	local Zones = harness.load("src/shared/Config/Zones")

	local function zoneId(name)
		for id, zone in Zones.List do
			if zone.name == name then
				return id
			end
		end
		error("no zone " .. name)
	end

	local function typical(name)
		return EggDust.layers(zoneId(name), EggDust.REFERENCE_RADIUS)
	end

	local BLOCK = "rbxasset://textures/particles/SquareParticle.png"

	describe("EggDust: each zone's look", function()
		it("gives every zone a cloud and bits of its own, that make good particle sequences", function()
			local names = EggDust.zoneNames()
			local clouds = {}
			for id, zone in Zones.List do
				expect.truthy(table.find(names, zone.name), zone.name .. " has a look of its own")
				local layers = EggDust.layers(id, EggDust.REFERENCE_RADIUS)
				expect.equal(#layers, 2, zone.name)
				for _, layer in layers do
					expect.truthy(#layer.colors >= 1, layer.name)
					for _, color in layer.colors do
						for _, channel in color do
							expect.truthy(channel >= 0 and channel <= 255, layer.name .. " colour")
						end
					end
					-- A NumberSequence runs from 0 to 1.
					for _, sequence in { layer.size, layer.transparency } do
						expect.equal(sequence[1][1], 0, layer.name)
						expect.equal(sequence[#sequence][1], 1, layer.name)
					end
					expect.truthy(layer.life[1] > 0 and layer.life[1] <= layer.life[2], layer.name .. " life")
					expect.truthy(layer.speed[1] >= 0 and layer.speed[1] <= layer.speed[2], layer.name .. " speed")
					expect.truthy(layer.rate > 0 and layer.puff > 0, layer.name)
				end
				local color = layers[1].colors[1]
				table.insert(clouds, `{color[1]},{color[2]},{color[3]}`)
			end
			-- No two zones' clouds start the same colour.
			for index, color in clouds do
				expect.equal(table.find(clouds, color), index, "zone " .. index .. "'s cloud is its own colour")
			end
		end)

		it("kicks up white snow dust in the Snow", function()
			local snow = typical("Snow")
			for _, layer in snow do
				for _, channel in layer.colors[1] do
					expect.truthy(channel >= 236, layer.name .. " is white")
				end
			end
			expect.equal(snow[1].name, "Powder")
		end)

		it("stirs up silt and bubbles in the Ocean, the bubbles round and rising", function()
			local ocean = typical("Ocean")
			expect.equal(ocean[1].name, "Silt")
			local bubbles = ocean[2]
			expect.equal(bubbles.name, "Bubbles")
			expect.truthy(bubbles.texture ~= BLOCK, "round, not blocks")
			expect.truthy(bubbles.acceleration[2] > 0, "rising")
			-- Silt hangs in the water longer than dust in the air.
			expect.truthy(ocean[1].life[2] > typical("Forest")[1].life[2])
		end)

		it("throws up grey ash and glowing embers in the Volcano", function()
			local volcano = typical("Volcano")
			expect.equal(volcano[2].name, "Embers")
			expect.equal(volcano[2].glow, 1)
			expect.equal(volcano[2].lightInfluence, 0, "glowing in the dark")
			expect.truthy(volcano[2].acceleration[2] > 0, "floating up on the heat")
			-- The ash is lighter than the Volcano's dark ground, so it shows.
			local ash = volcano[1].colors[1]
			expect.truthy(ash[1] + ash[2] + ash[3] > 3 * 100)
		end)

		it("flings little blocks everywhere else, which fall", function()
			for _, name in { "Forest", "Desert", "Snow", "Jungle", "Prehistoric" } do
				local bits = typical(name)[2]
				expect.equal(bits.texture, BLOCK, name)
				expect.truthy(bits.acceleration[2] < 0, name .. " bits fall")
			end
			expect.equal(typical("Forest")[2].name, "Leaves")
			expect.equal(typical("Desert")[2].name, "Grains")
			expect.equal(typical("Prehistoric")[2].name, "Pebbles")
		end)
	end)

	describe("EggDust: easy to see", function()
		it("is more solid, bigger and longer lasting than the old dust", function()
			for id, zone in Zones.List do
				local cloud = EggDust.layers(id, EggDust.REFERENCE_RADIUS)[1]
				-- The old dust started 20% see-through, grew to 2.3 radii and lasted 1.1 to 2 seconds.
				expect.truthy(cloud.transparency[1][2] <= 0.05, zone.name .. " solid")
				local size = cloud.size[#cloud.size][2] / EggDust.REFERENCE_RADIUS
				expect.truthy(size >= 2.7 - 1e-9, zone.name .. " big")
				expect.truthy(cloud.life[2] >= 2.4, zone.name .. " lasting")
				-- It still shows in shadow, at night and in the dimmed zones.
				expect.truthy(cloud.lightInfluence < 1, zone.name)
			end
		end)

		it("draws the bits in front of the cloud", function()
			for id in Zones.List do
				local layers = EggDust.layers(id, EggDust.REFERENCE_RADIUS)
				expect.truthy(layers[2].zOffset > layers[1].zOffset)
			end
		end)
	end)

	describe("EggDust: as big as the egg", function()
		it("scales sizes, speeds and pushes with the egg's radius", function()
			for id in Zones.List do
				local small = EggDust.layers(id, 3.5)
				local large = EggDust.layers(id, 14)
				for index, layer in small do
					local big = large[index]
					for point, value in layer.size do
						expect.near(big.size[point][2], value[2] * 4, 1e-9, layer.name .. " size")
					end
					expect.near(big.speed[2], layer.speed[2] * 4, 1e-9, layer.name .. " speed")
					expect.near(big.acceleration[2], layer.acceleration[2] * 4, 1e-9, layer.name .. " push")
					-- The particles grow with it, so their count only doubles (the square root of 4).
					local cap = if index == 1 then EggDust.MAX_RATE.cloud else EggDust.MAX_RATE.bits
					if layer.rate * 2 < cap then
						expect.near(big.rate, layer.rate * 2, 1e-9, layer.name .. " rate")
					end
					expect.truthy(big.puff >= layer.puff, layer.name .. " puff")
					-- Colours and how long each lasts stay the same.
					expect.equal(big.colors, layer.colors)
					expect.equal(big.life, layer.life)
				end
			end
		end)

		it("keeps the heaviest eggs' clouds to a sensible number of particles", function()
			local heaviest = Weight.eggRadius(99_000_000) * 1.4
			for id in Zones.List do
				local layers = EggDust.layers(id, heaviest)
				expect.truthy(layers[1].rate <= EggDust.MAX_RATE.cloud)
				expect.truthy(layers[2].rate <= EggDust.MAX_RATE.bits)
				expect.truthy(layers[1].size[#layers[1].size][2] > 50, "but huge puffs")
			end
		end)

		it("still gives the tiniest eggs a cloud you can see", function()
			local tiniest = Weight.eggRadius(Weights.EGG_RADIUS[1].kg)
			expect.truthy(tiniest < EggDust.MIN_RADIUS)
			local tiny = EggDust.layers(1, tiniest)
			local floor = EggDust.layers(1, EggDust.MIN_RADIUS)
			expect.equal(tiny[1].size[1][2], floor[1].size[1][2])
			expect.equal(EggDust.scaleRadius(tiniest), EggDust.MIN_RADIUS)
		end)

		it("shows a big egg's cloud from further off, up to a limit", function()
			local typicalRange = EggDust.maxDistance(EggDust.REFERENCE_RADIUS)
			expect.truthy(typicalRange >= 280, "at least as far as the old dust")
			expect.truthy(EggDust.maxDistance(17) > typicalRange)
			expect.equal(EggDust.maxDistance(1000), EggDust.MAX_DISTANCE)
		end)
	end)
end
