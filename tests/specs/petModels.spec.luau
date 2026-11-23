--!nocheck
-- Tests for the blocky pet models (Shared/PetModels): the pets made so far exist, match the eggs they hatch from,
-- have the limbs their skeleton needs, hold together, and stand on the ground. How they look and move is
-- checked by eye in the gallery (lune run tools/egg-gallery).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggModels = harness.load("src/shared/EggModels")
	local PetModels = harness.load("src/shared/PetModels")
	local PetAnimations = harness.load("src/shared/PetAnimations")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Zones = harness.load("src/shared/Config/Zones")

	-- The pets made so far, zone by zone.
	local DONE = {
		{ "Squirrel", "Bunny", "Hedgehog", "Fox", "Owl", "Bear", "MossStag", "Treant" },
		{
			"FennecFox",
			"Armadillo",
			"HornedLizard",
			"Camel",
			"GiantScorpion",
			"PharaohJackal",
			"Sphinx",
			"GoldenScarab",
		},
		{ "SnowHare", "ArcticFox", "Reindeer", "FrostWolf", "SabertoothCat", "AuroraOwl", "WoollyMammoth", "Yeti" },
		{
			"PoisonDartFrog",
			"GiantLeafcutterAnt",
			"GiantCentipede",
			"HerculesBeetle",
			"TitanAnaconda",
			"MantisEmpress",
			"VineHydra",
			"JadeTempleGuardian",
		},
		{ "SeaTurtle", "Dolphin", "MantaRay", "GreatShark", "Narwhal", "Hippocampus", "Kraken", "Leviathan" },
		{
			"ObsidianGoat",
			"CinderBoar",
			"VolcanoTortoise",
			"FireSalamander",
			"Chimera",
			"LavaGolem",
			"Cerberus",
			"LavaDragon",
		},
		{
			"Velociraptor",
			"Pteranodon",
			"Triceratops",
			"Stegosaurus",
			"Brachiosaurus",
			"TRex",
			"Mosasaurus",
			"LunarDragon",
		},
	}
	local MATERIALS = { SmoothPlastic = true, Neon = true, Glass = true }
	local SHAPES = { Block = true, Wedge = true, Ball = true }
	-- Pets have no block budget: quality comes first. Secret and Eternal pets are the showpieces, built in fine
	-- detail, so each has at least this many blocks.
	local SHOWPIECE_MINIMUM = 150

	local function isShowpiece(model): boolean
		return model.rarity == "Secret" or model.rarity == "Eternal"
	end

	local function blockCount(model): number
		local count = 0
		for _, limb in model.limbs do
			count += #limb.boxes
		end
		return count
	end

	local function each(body)
		for _, kind in PetModels.all() do
			body(PetModels.get(kind), kind)
		end
	end

	describe("PetModels", function()
		it("has every pet in the game, in the order of their eggs", function()
			for zoneId, wanted in DONE do
				local made = {}
				for _, kind in PetModels.all() do
					if PetModels.get(kind).zone == zoneId then
						table.insert(made, kind)
					end
				end
				expect.equal(table.concat(made, ","), table.concat(wanted, ","), "zone " .. zoneId)
			end
			expect.equal(PetModels.get("NoSuchPet"), nil)
			expect.equal(PetModels.fromEgg("Toadstool"), "Owl")
			expect.equal(PetModels.fromEgg("NoSuchEgg"), nil)
		end)

		it("names every egg's pet after what its egg says hatches", function()
			for _, zone in Zones.List do
				for _, entry in zone.eggs do
					local hatches = EggModels.describe(entry.egg).hatches
					expect.equal(entry.pet, (string.gsub(hatches, "[^%w]", "")), entry.egg .. " pet")
					local model = PetModels.get(entry.pet)
					expect.truthy(model, entry.pet .. " has a model")
					if model then
						expect.equal(model.name, hatches, entry.pet .. " name")
						expect.equal(model.rarity, entry.rarity, entry.pet .. " rarity")
						expect.equal(model.zone, zone.id, entry.pet .. " zone")
					end
				end
			end
		end)

		it("gives each pet exactly the limbs its skeleton needs, hanging from Body", function()
			each(function(model)
				local wanted = PetModels.SKELETONS[model.skeleton]
				expect.truthy(wanted, model.name .. " skeleton " .. tostring(model.skeleton))
				local names = {}
				for _, limb in model.limbs do
					names[limb.name] = limb
					expect.truthy(#limb.boxes > 0, model.name .. " " .. limb.name .. " has blocks")
				end
				for _, name in wanted do
					expect.truthy(names[name], model.name .. " has a " .. name)
				end
				expect.equal(#model.limbs, #wanted, model.name .. " limb count")
				expect.equal(names.Body.parent, nil, model.name .. " Body hangs from the root")
				for _, limb in model.limbs do
					if limb.name ~= "Body" then
						expect.truthy(names[limb.parent], model.name .. " " .. limb.name .. " parent")
					end
				end
				expect.truthy(
					({
						Walk = true,
						Hop = true,
						Waddle = true,
						Stomp = true,
						Swim = true,
						Crawl = true,
						Slither = true,
					})[model.gait],
					model.name .. " gait"
				)
			end)
		end)

		it("has no blocks floating loose", function()
			each(function(model)
				expect.equal(model.loose, 0, model.name .. " loose blocks")
			end)
		end)

		it("has no differently coloured blocks sharing a face, which would flicker", function()
			each(function(model)
				expect.equal(
					model.flicker,
					0,
					model.name .. " flickering faces: " .. table.concat(model.flickerAt, "; ")
				)
			end)
		end)

		it("stands on the ground, with its seat on its back", function()
			each(function(model)
				local lowest = math.huge
				for _, limb in model.limbs do
					for _, box in limb.boxes do
						expect.truthy(MATERIALS[box.material], model.name .. " material " .. box.material)
						expect.truthy(SHAPES[box.shape or "Block"], model.name .. " shape " .. tostring(box.shape))
						local low = PetModels.extent(box)
						lowest = math.min(lowest, low[2])
					end
				end
				expect.near(lowest, 0, 0.2, model.name .. " feet on the ground")
				-- The seat is on top of the pet, roughly over its middle.
				expect.truthy(model.seat[2] > model.size[2] * 0.3, model.name .. " seat height")
				expect.truthy(math.abs(model.seat[1]) < 1, model.name .. " seat is centred")
			end)
		end)

		it("builds Secret and Eternal pets in showpiece detail", function()
			local showpieces = 0
			each(function(model)
				if not isShowpiece(model) then
					return
				end
				showpieces += 1
				local count = blockCount(model)
				expect.truthy(count >= SHOWPIECE_MINIMUM, `{model.name} has only {count} blocks`)
			end)
			expect.truthy(showpieces >= 1, "at least one Secret or Eternal pet is made")
		end)

		it("gives every pet its own look", function()
			local looks = {}
			each(function(model)
				local parts = {}
				for _, limb in model.limbs do
					for _, box in limb.boxes do
						table.insert(
							parts,
							string.format("%s %.2f %.2f %.2f %d", limb.name, box.x, box.y, box.z, box.color[1])
						)
					end
				end
				table.sort(parts)
				local signature = table.concat(parts, ";")
				expect.falsy(looks[signature], model.name .. " looks the same as " .. tostring(looks[signature]))
				looks[signature] = model.name
			end)
		end)

		it("makes Legendary and rarer pets glow, and Mythic and rarer sparkle", function()
			each(function(model)
				local order = Rarities.Info[model.rarity].order
				expect.equal(model.light ~= nil, order >= 5, model.name .. " light")
				-- Legendary pets may give off particles too (the Moss Stag's fireflies); Mythic and rarer always do.
				if order >= 6 then
					expect.truthy(model.particles ~= nil, model.name .. " particles")
				elseif order < 5 then
					expect.equal(model.particles, nil, model.name .. " particles")
				end
			end)
		end)

		it("gives only Legendary and rarer pets an aura round their feet", function()
			each(function(model)
				if model.aura then
					expect.truthy(Rarities.Info[model.rarity].order >= 5, model.name .. " aura")
				end
			end)
		end)
	end)

	describe("New looks (PetModels/NewLooks)", function()
		it(
			"gives every older pet in the game a new look, listed in the order of their eggs, each named after its pet",
			function()
				local list, wanted = {}, {}
				for _, pair in PetModels.newLooks() do
					table.insert(list, pair.old)
					expect.equal(pair.new, pair.old .. "New")
				end
				-- A pet drawn in the new style from the start (the Horned Lizard) has no older look to compare.
				for _, kind in PetModels.all() do
					if not PetModels.get(kind).trueWedges then
						table.insert(wanted, kind)
					end
				end
				expect.equal(table.concat(list, ","), table.concat(wanted, ","))
				expect.truthy(PetModels.get("HornedLizard").trueWedges, "the Horned Lizard is in the new style")
			end
		)

		-- The least detail a new look may have: more the rarer the pet, so the rarest are the grandest while the
		-- commonest (of which a player may own many) stay light.
		local DETAIL = {
			Common = 30,
			Uncommon = 40,
			Rare = 50,
			Epic = 60,
			Legendary = 90,
			Mythic = 140,
			Secret = 240,
			Eternal = 240,
		}

		-- The owner asked for the Lunar Dragon's new look to be a different kind of dragon: a serpent of the sky that
		-- swims through the air, so it has a skeleton (and a way of moving) of its own.
		local RESHAPED = { LunarDragonNew = { skeleton = "Serpent", gait = "Swim" } }

		-- How much bigger or smaller than its old pet a new look may be (tall and long): about the same, so riding it
		-- feels the same, except where the owner asked otherwise (the Fire Salamander, twice as big).
		local SIZES = { FireSalamanderNew = { 0.8, 2.4 } }

		it("builds each new look whole, on its pet's skeleton, zone and rarity, hatching from no egg", function()
			local hatched = {}
			for _, kind in PetModels.all() do
				hatched[kind] = true
			end
			for _, pair in PetModels.newLooks() do
				local old, new = PetModels.get(pair.old), PetModels.get(pair.new)
				expect.truthy(new, pair.new)
				expect.falsy(hatched[pair.new], pair.new .. " hatches from no egg")
				local shape = RESHAPED[pair.new] or { skeleton = old.skeleton, gait = old.gait }
				expect.equal(new.skeleton, shape.skeleton, pair.new .. " skeleton")
				expect.equal(new.gait, shape.gait, pair.new .. " gait")
				expect.equal(new.zone, old.zone, pair.new .. " zone")
				expect.equal(new.rarity, old.rarity, pair.new .. " rarity")
				expect.equal(new.loose, 0, pair.new .. " loose blocks")
				expect.equal(new.flicker, 0, pair.new .. " flickering faces")
				expect.equal(new.trueWedges, true, pair.new .. " places its wedges as drawn")
				expect.equal(old.trueWedges, false, pair.old .. " keeps the old wedges")
				local wanted = PetModels.SKELETONS[new.skeleton]
				expect.equal(#new.limbs, #wanted, pair.new .. " limb count")
				local blocks = 0
				for _, limb in new.limbs do
					expect.truthy(table.find(wanted, limb.name), pair.new .. " " .. limb.name)
					expect.truthy(#limb.boxes > 0, pair.new .. " " .. limb.name .. " has blocks")
					blocks += #limb.boxes
				end
				expect.truthy(DETAIL[new.rarity] ~= nil, pair.new .. " rarity " .. tostring(new.rarity))
				expect.truthy(blocks >= DETAIL[new.rarity], pair.new .. " blocks: " .. blocks)
				-- About as big as the pet it is a new look for (see SIZES).
				local range = SIZES[pair.new] or { 0.8, 1.9 }
				for axis = 2, 3 do
					local ratio = (new.size[axis] * new.scale) / (old.size[axis] * old.scale)
					expect.truthy(
						ratio > range[1] and ratio < range[2],
						pair.new .. " size along " .. axis .. ": " .. ratio
					)
				end
				expect.truthy(new.seat[2] > 0, pair.new .. " seat")
			end
		end)
	end)

	describe("Segmented (the new looks' toolkit)", function()
		local Segmented = harness.load("src/shared/PetModels/Segmented")

		local function near(a, b, label)
			for i = 1, 3 do
				expect.near(a[i], b[i], 1e-6, label .. " " .. i)
			end
		end

		it("places points in frames that are moved, turned and grown", function()
			local f = Segmented.frame({ 1, 2, 3 }, math.pi / 2)
			near(Segmented.place(f, { 0, 0, 1 }), { 2, 2, 3 }, "a yaw turns forward towards +x")
			local g = Segmented.frame({ 0, 0, 0 }, 0, math.pi / 2)
			near(Segmented.place(g, { 0, 0, 1 }), { 0, 1, 0 }, "a pitch lifts the nose")
			local h = Segmented.frame({ 0, 1, 0 }, nil, nil, nil, f, 2)
			near(Segmented.place(h, { 0, 0, 1 }), { 3, 3, 3 }, "inside its parent, twice as big")
		end)

		it("runs a chain's blocks along its links, tops towards its back", function()
			local parts = {}
			local limb = {
				part = function(_, centre, size, axes)
					table.insert(parts, { centre = centre, size = size, axes = axes })
				end,
			}
			local blocks = Segmented.chain(limb, Segmented.WORLD, {
				{ 0, 10, 0, 4, 2 },
				{ 0, 10, -6, 4, 2 },
			}, { color = { 1, 2, 3 } })
			expect.equal(#blocks, 1)
			expect.equal(#parts, 1, "only the block: no cap, belly, bands or fin asked for")
			near(parts[1].centre, { 0, 10, -3 }, "centre")
			expect.near(parts[1].size[1], 4, 1e-6)
			expect.near(parts[1].size[2], 2, 1e-6)
			expect.truthy(parts[1].size[3] > 6, "a little longer than the gap, to close round bends")
			near(parts[1].axes[2], { 0, 1, 0 }, "its top faces up")
			near(parts[1].axes[3], { 0, 0, -1 }, "it runs towards the back")
		end)

		it(
			"tiles boulders and pillars with slabs round a glowing core, leaving out the slabs a design picks out",
			function()
				local parts = {}
				local limb = {
					part = function(_, centre, size, _axes, color, material, _transparency, shape)
						table.insert(
							parts,
							{ centre = centre, size = size, color = color, material = material, shape = shape }
						)
					end,
				}
				local CORE, ROCK = { 255, 128, 30 }, { 80, 70, 66 }
				-- A boulder with every slab facing straight forward left out, for a hollow in its front.
				local drawn = Segmented.boulder(limb, Segmented.WORLD, { 0, 10, 0 }, { 4, 3, 3 }, 5, 10, {
					thick = 0.5,
					core = CORE,
					seed = 1,
					pick = function(tile)
						if tile.normal[3] > 0.9 then
							return nil, nil
						end
						return ROCK, nil
					end,
				})
				expect.truthy(drawn >= 28 and drawn < 34, "slabs, a few left out for the hollow: " .. drawn)
				expect.equal(#parts, drawn + 1, "the slabs and the core, with no cracks asked for")
				expect.equal(parts[1].shape, "Ball", "the core is an egg shape")
				expect.equal(parts[1].material, "Neon", "and glows")
				for i = 2, #parts do
					local c = parts[i].centre
					local d = math.sqrt((c[1] / 4) ^ 2 + ((c[2] - 10) / 3) ^ 2 + (c[3] / 3) ^ 2)
					expect.truthy(d > 0.75 and d < 1.1, "slab " .. i .. " lies on the boulder's surface: " .. d)
					expect.equal(parts[i].color, ROCK)
				end

				-- A pillar of two rings of eight slabs, every slab with a crack across it.
				table.clear(parts)
				local slabs = Segmented.pillar(limb, Segmented.WORLD, { 0, 10, 0 }, { 0, 2, 0 }, 2, 2, 2, 8, {
					thick = 0.5,
					core = CORE,
					seed = 2,
					crack = CORE,
					crackShare = 1,
					pick = function()
						return ROCK, nil
					end,
				})
				expect.equal(slabs, 16)
				expect.equal(#parts, 1 + 16 * 3, "the core, and each slab with a crack in two pieces")
				local rock = 0
				for _, p in parts do
					if p.color == ROCK then
						rock += 1
						local c = p.centre
						local r = math.sqrt(c[1] ^ 2 + c[3] ^ 2)
						expect.truthy(r > 1.2 and r < 2.2, "a slab round the pillar: " .. r)
						expect.truthy(c[2] > 1.5 and c[2] < 10.5, "a slab along the pillar: " .. c[2])
					end
				end
				expect.equal(rock, 16)
			end
		)
	end)

	describe("PetAnimations", function()
		it("gives every skeleton an idle and a way to get about, moving only limbs it has", function()
			for skeleton, limbs in PetModels.SKELETONS do
				local moves = PetAnimations.MOVES[skeleton]
				expect.truthy(moves, skeleton .. " has moves")
				expect.truthy(moves.Idle, skeleton .. " idles")
				expect.truthy(PetAnimations.moveFor(skeleton, "Walk") ~= "Idle", skeleton .. " gets about")
				for name, waves in moves do
					for _, w in waves do
						expect.truthy(table.find(limbs, w.limb), `{skeleton} {name} moves a {w.limb}`)
						expect.truthy(({ rx = 1, ry = 1, rz = 1, px = 1, py = 1, pz = 1 })[w.channel], w.channel)
					end
				end
			end
		end)

		it("has every pet's gait as a move, or a sensible stand-in", function()
			each(function(model)
				local move = PetAnimations.moveFor(model.skeleton, model.gait)
				expect.truthy(PetAnimations.MOVES[model.skeleton][move], model.name .. " " .. move)
				expect.truthy(move ~= "Idle", model.name .. " gets about")
			end)
		end)

		it("flies and hovers winged pets (birds and dragons) off the ground, wings spread and beating", function()
			each(function(model)
				if PetAnimations.MOVES[model.skeleton].Hover == nil then
					return
				end
				expect.equal(PetAnimations.defaultMove(model.skeleton, model.gait), "Hover")
				for _, move in { "Fly", "Hover" } do
					local lowest, beat = math.huge, {}
					for step = 0, 40 do
						local pose =
							PetAnimations.pose(model.skeleton, move, step * 0.05, model.wingSpread, model.size[2])
						lowest = math.min(lowest, pose.Body[5])
						table.insert(beat, pose.LeftWing[3])
						-- The wings stay mirror images of each other.
						expect.near(pose.LeftWing[3], -pose.RightWing[3], 1e-9, model.name .. " wings mirrored")
					end
					expect.truthy(lowest > model.size[2] * 0.15, `{model.name} stays up while it {move}s: {lowest}`)
					expect.truthy(
						math.max(table.unpack(beat)) - math.min(table.unpack(beat)) > 0.8,
						model.name .. " beats its wings"
					)
				end
				-- Folded wings open out for flight.
				local resting = PetAnimations.pose(model.skeleton, "Idle", 0, model.wingSpread).LeftWing[3]
				local flying = PetAnimations.pose(model.skeleton, "Hover", 0, model.wingSpread).LeftWing[3]
				expect.truthy(flying - resting >= model.wingSpread, model.name .. " spreads its wings to fly")
			end)
		end)

		it("bends every jointed leg and arm at the knee or elbow as the pet gets about", function()
			for skeleton, limbs in PetModels.SKELETONS do
				local move = PetAnimations.moveFor(skeleton, "Walk")
				for _, limb in limbs do
					if string.find(limb, "Shin$") or string.find(limb, "Forearm$") then
						local low, high = math.huge, -math.huge
						for step = 0, 60 do
							local p = PetAnimations.pose(skeleton, move, step * 0.03)[limb]
							local bend = if p then p[1] else 0
							low, high = math.min(low, bend), math.max(high, bend)
						end
						expect.truthy(high - low > 0.15, `{skeleton} {move} bends its {limb}: {high - low}`)
					end
				end
			end
		end)

		it("moves each of a three-headed pet's heads on its own", function()
			for _, move in { "Idle", "Walk" } do
				local apart = 0
				for step = 0, 80 do
					local pose = PetAnimations.pose("ThreeHeaded", move, step * 0.1)
					local left, right = pose.LeftHead, pose.RightHead
					apart = math.max(apart, math.abs(left[2] + right[2]), math.abs(left[1] - right[1]))
				end
				-- Mirror images of each other would cancel out (or match) at every moment.
				expect.truthy(apart > 0.1, `the side heads move out of step when they {move}: {apart}`)
			end
		end)

		it("eases from one move into the next", function()
			local from = { Head = { 0.4, 0, 0, 0, 0, 0 }, Tail = { 0, 0.2, 0, 0, 0, 0 } }
			local to = { Head = { 0, 0, 0, 0, 1, 0 }, Jaw = { 0.6, 0, 0, 0, 0, 0 } }
			local start = PetAnimations.blend(from, to, 0)
			expect.near(start.Head[1], 0.4, 1e-9, "starts where it was")
			expect.near(start.Tail[2], 0.2, 1e-9, "a limb only the old move turned starts where it was")
			expect.near(start.Jaw[1], 0, 1e-9, "a limb only the new move turns starts at rest")
			local done = PetAnimations.blend(from, to, 1)
			expect.near(done.Head[5], 1, 1e-9, "ends on the new move")
			expect.near(done.Tail[2], 0, 1e-9, "the old move's limb comes to rest")
			local middle = PetAnimations.blend(from, to, 0.5)
			expect.near(middle.Head[1], 0.2, 1e-9, "halfway, half of each")
			-- Eased: slow to leave and slow to arrive.
			local early = PetAnimations.blend(from, to, 0.1)
			expect.truthy(early.Head[1] > 0.4 - 0.1 * 0.4, "eases out of the old move")
		end)
	end)

	describe("Mutations (Shared/PetVariants)", function()
		-- PetVariants works in Color3s, so it is loaded with Lune's own Roblox types rather than through the harness.
		local fs = require("@lune/fs")
		local luau = require("@lune/luau")
		local Color3 = require("@lune/roblox").Color3
		local PetVariants = luau.load(fs.readFile("src/shared/PetVariants.luau"), {
			debugName = "src/shared/PetVariants",
			environment = { Color3 = Color3 },
		})()

		local BROWN = Color3.fromRGB(150, 100, 60)
		local CREAM = Color3.fromRGB(240, 226, 200)
		local EYE = Color3.fromRGB(20, 16, 14)

		it("keeps dark details dark in every mutation", function()
			for _, mutation in { "Gold", "Diamond", "Rainbow" } do
				local eye = PetVariants.tint(EYE, mutation, 0.9)
				expect.equal(eye, EYE, mutation)
			end
		end)

		it("makes Diamond pets bright icy white-blue glass, unlike see-through Crystal", function()
			for _, color in { BROWN, CREAM } do
				local ice, material, transparency = PetVariants.paint(color, "SmoothPlastic", 0, "Diamond", 0.5)
				expect.truthy(math.min(ice.R, ice.G, ice.B) > 0.55, "pale")
				expect.truthy(ice.B >= ice.R, "blue-white")
				expect.equal(material, "Glass")
				expect.equal(transparency, 0, "solid")
			end
			local _, glowing = PetVariants.paint(CREAM, "Neon", 0, "Diamond", 0.5)
			expect.equal(glowing, "Neon", "what glowed keeps glowing")
			local _, _, crystal = PetVariants.paint(BROWN, "SmoothPlastic", 0, "Crystal", 0.5)
			expect.truthy(crystal > 0, "Crystal stays the see-through one")
			expect.truthy(PetVariants.reflectance("Diamond") > PetVariants.reflectance("Gold"), "the shiniest")
		end)

		it("runs Rainbow pets through every colour from teal at the tail to green at the nose", function()
			local function hueAt(along: number): number
				local hue, saturation = PetVariants.tint(BROWN, "Rainbow", along):ToHSV()
				expect.truthy(saturation > 0.8, "bright, saturated colours")
				return hue
			end
			expect.near(hueAt(0), 0.5, 0.02, "teal tail")
			expect.near(hueAt(0.3), 0.75, 0.02, "purple body")
			expect.near(hueAt(1), 0.33, 0.02, "green head")
			local red = hueAt(0.6)
			expect.truthy(red > 0.95 or red < 0.05, "red towards the neck")
		end)

		it(
			"makes Gold pets gold, and leaves a name that is not a mutation (such as the removed Silver) as it was",
			function()
				local gold = PetVariants.tint(BROWN, "Gold", 0.5)
				expect.truthy(gold.R > gold.G and gold.G > gold.B, "gold")
				expect.equal(PetVariants.tint(BROWN, "Silver", 0.5), BROWN)
			end
		)
	end)
end
