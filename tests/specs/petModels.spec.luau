--!nocheck
-- Tests for the pet models (Shared/PetModels): the pets made so far exist, match the eggs they hatch from,
-- have the limbs their skeleton needs, hold together, and stand on the ground. How they look and move is
-- checked by eye in the gallery (lune run tools/egg-gallery).

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect

	local EggModels = harness.load("src/shared/EggModels")
	local GolemEgg = harness.load("src/shared/Config/GolemEgg")
	local PetModels = harness.load("src/shared/PetModels")
	local PetAnimations = harness.load("src/shared/PetAnimations")
	local Rarities = harness.load("src/shared/Config/Rarities")
	local Rewards = harness.load("src/shared/Config/Rewards")
	local Zones = harness.load("src/shared/Config/Zones")

	-- The pets made so far, zone by zone.
	local DONE = {
		{ "Squirrel", "Bunny", "Hedgehog", "Fox", "Owl", "Bear", "MossStag", "ToadstoolKing" },
		{
			"FennecFox",
			"Armadillo",
			"HornedLizard",
			"Camel",
			"GiantScorpion",
			"PharaohJackal",
			"GoldenScarab",
			"Sphinx",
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
			"EclipseJaguar",
		},
		{ "SeaTurtle", "Dolphin", "MantaRay", "GreatShark", "Narwhal", "Hippocampus", "Kraken", "Leviathan" },
		{
			"ObsidianGoat",
			"BlazeStallion",
			"VolcanoTortoise",
			"FireSalamander",
			"Chimera",
			"MoltenRhino",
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
		return model.rarity == "Secret" or model.rarity == "Eternal" or model.rarity == "Divine"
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

		it("has the Lucky Wheel's own pet last, an Eternal that hatches from its own egg", function()
			local all = PetModels.all()
			expect.equal(all[#all], Rewards.WHEEL_PET.kind)
			expect.equal(Rewards.WHEEL_PET.kind, "ObsidianDrake")
			local model = PetModels.get(Rewards.WHEEL_PET.kind)
			expect.equal(model.zone, 0, "not a zone's pet")
			expect.equal(model.rarity, "Eternal")
			expect.equal(model.skeleton, "Beast")
			expect.equal(PetModels.fromEgg(Rewards.WHEEL_PET.egg), Rewards.WHEEL_PET.kind)
			-- The wheel's pet before it, the Jackpot Jackalope, is shelved: players who won one keep it.
			expect.truthy(table.find(PetModels.shelved(), "JackpotJackalope"), "the Jackalope is shelved")
			expect.equal(PetModels.get("JackpotJackalope").rarity, "Secret")
		end)

		it("has the Golem Egg's golems after the zones' pets, at the rarities it gives them", function()
			local golems = {}
			for _, kind in PetModels.all() do
				if PetModels.get(kind).zone == 0 and kind ~= Rewards.WHEEL_PET.kind then
					table.insert(golems, kind)
				end
			end
			expect.equal(
				table.concat(golems, ","),
				"CoralGolem,Treant,MossyRuinsGolem,LavaGolem,ClockworkGolem,FortressGolem",
				"the Treant too, since the Toadstool King took its place in the Forest"
			)
			-- The owner's six (27 Nov 2026): two Mythic, two Secret, one Eternal and one Divine. (The Clock Tower and Orrery
			-- Titans were in it on 3 Dec 2026, then taken out and deleted.)
			local picked = {}
			for _, entry in GolemEgg.pets do
				table.insert(picked, entry.pet .. ":" .. entry.rarity)
			end
			expect.equal(
				table.concat(picked, ","),
				"CoralGolem:Mythic,Treant:Mythic,MossyRuinsGolem:Secret,LavaGolem:Secret,ClockworkGolem:Eternal,"
					.. "FortressGolem:Divine"
			)
			-- The Lava Golem took its new look (27 Nov 2026): no longer the shape of the game's first golem, which the
			-- Mossy Ruins Golem has now; the Lava Golem carries a volcano on its back.
			expect.equal(PetModels.get("LavaGolem").name, "Lava Titan")
			expect.equal(PetModels.get("LavaGolemAlt"), nil)
			expect.equal(PetModels.get("AmethystGolem"), nil, "tried, then swapped")
			expect.equal(PetModels.get("MossyRuinsGolem").name, "Mossy Ruins Titan")
			expect.equal(PetModels.get("MossyRuinsGolem").particles.style, "Fireflies")
			for _, entry in GolemEgg.pets do
				local model = PetModels.get(entry.pet)
				expect.truthy(model, entry.pet .. " has a model")
				expect.truthy(Rarities.Info[entry.rarity], entry.pet .. " rarity")
				expect.equal(model.rarity, entry.rarity, entry.pet .. " rarity")
				expect.equal(model.skeleton, "Giant", entry.pet .. " is built like a golem")
				-- No egg on the runway hatches a golem: the Golem Egg is bought with Robux. The Treant was the Forest's
				-- Mythic too until the Toadstool King took its place (decided 27 Nov 2026).
				expect.equal(PetModels.fromEgg(entry.pet), nil, entry.pet .. " is not a runway egg")
				for _, zone in Zones.List do
					for _, egg in zone.eggs do
						expect.truthy(egg.pet ~= entry.pet, entry.pet .. " hatches from " .. egg.egg)
					end
				end
			end
		end)

		it("has the Toadstool King as the Forest's Mythic, a great crowned toad that hops", function()
			local king = PetModels.get("ToadstoolKing")
			expect.equal(king.name, "Toadstool King")
			expect.equal(king.zone, 1)
			expect.equal(king.rarity, "Mythic")
			expect.equal(king.skeleton, "LowSlung")
			expect.equal(king.gait, "Hop")
			expect.equal(king.particles.style, "Fireflies")
			expect.equal(PetModels.fromEgg("ToadstoolKing"), "ToadstoolKing")
			expect.equal(PetModels.fromEgg("Treant"), nil, "the Treant's egg is shelved")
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
				if model.hover > 0 then
					-- A swimmer floats off the ground, nothing of it dipping into it.
					expect.truthy(lowest + model.hover > 0 and lowest < 1, `{model.name} floats: {lowest}`)
				else
					-- Feet on the ground: claws and the tips of insects' legs may dig into it a little.
					expect.truthy(lowest > -1.5 and lowest < 0.2, `{model.name} feet on the ground: {lowest}`)
				end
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

		-- Pets below Legendary that glow anyway, in a look the owner approved: the Frost Wolf (Epic), in frost light
		-- and drifting snow with an icy aura.
		local GLOWS_EARLY = { FrostWolf = true }

		it("makes Legendary and rarer pets glow, and Mythic and rarer sparkle", function()
			each(function(model, kind)
				local order = Rarities.Info[model.rarity].order
				expect.equal(model.light ~= nil, order >= 5 or GLOWS_EARLY[kind] == true, model.name .. " light")
				-- Legendary pets may give off particles too (the Moss Stag's fireflies); Mythic and rarer always do.
				if order >= 6 then
					expect.truthy(model.particles ~= nil, model.name .. " particles")
				elseif order < 5 and not GLOWS_EARLY[kind] then
					expect.equal(model.particles, nil, model.name .. " particles")
				end
			end)
		end)

		it("gives only Legendary and rarer pets an aura round their feet", function()
			each(function(model, kind)
				if model.aura then
					expect.truthy(Rarities.Info[model.rarity].order >= 5 or GLOWS_EARLY[kind], model.name .. " aura")
				end
			end)
		end)
	end)

	describe("The chunky style every pet is drawn in", function()
		-- The least detail a pet may have: more the rarer the pet, so the rarest are the grandest while the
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
			Divine = 240,
		}

		it("draws every pet in the game in it, in detail by rarity", function()
			each(function(model)
				local blocks = blockCount(model)
				expect.truthy(DETAIL[model.rarity] ~= nil, model.name .. " rarity " .. tostring(model.rarity))
				expect.truthy(blocks >= DETAIL[model.rarity], model.name .. " blocks: " .. blocks)
			end)
			-- The Lunar Dragon is a serpent of the sky that swims through the air (the owner's choice).
			expect.equal(PetModels.get("LunarDragon").skeleton, "Serpent")
			expect.equal(PetModels.get("LunarDragon").gait, "Swim")
		end)

		it("has a model only for the pets the eggs hatch and the shelved ones, with the old looks gone", function()
			local Designs = harness.load("src/shared/PetModels/Designs")
			local hatched = {}
			for _, kind in PetModels.all() do
				hatched[kind] = true
			end
			for kind, design in Designs do
				expect.truthy(
					hatched[kind] or design.shelved or design.alternateOf,
					kind .. " hatches from an egg, or is shelved, or is a new look for a pet"
				)
			end
			-- New looks for pets, to compare until the owner picks: each has its pet's rarity and skeleton, and no egg
			-- hatches it. None is waiting now: the Lava Golem's became its look (27 Nov 2026), the Treant's was removed,
			-- and the Clockwork Titan's three were deleted (3 Dec 2026).
			expect.equal(table.concat(PetModels.alternates(), ","), "")
			for _, kind in PetModels.alternates() do
				local look, original = PetModels.get(kind), PetModels.get(Designs[kind].alternateOf)
				expect.truthy(original, kind .. " is a look for a pet in the game")
				expect.equal(look.rarity, original.rarity, kind .. " rarity")
				expect.equal(look.skeleton, original.skeleton, kind .. " skeleton")
				expect.equal(look.zone, 0, kind .. " zone")
				expect.falsy(hatched[kind], kind .. " hatches from no egg")
				expect.equal(look.loose, 0, kind .. " loose blocks")
				expect.truthy(blockCount(look) >= SHOWPIECE_MINIMUM, kind .. " in showpiece detail")
				expect.truthy(look.light and look.particles and look.aura, kind .. " glows, sparkles and has an aura")
			end
			-- Shelved (26 Nov 2026): the Cinder Boar when the Blaze Stallion took its place, and the Celestial Golem and
			-- Jade Temple Guardian when the owner took them out of the Golem Egg. Players keep theirs. Then (27 Nov 2026)
			-- the Glacier, Moon, Rune, Sand and Storm Golems, when the owner picked the egg's six.
			expect.equal(
				table.concat(PetModels.shelved(), ","),
				"CelestialGolem,CinderBoar,GlacierGolem,JackpotJackalope,JadeTempleGuardian,MoonGolem,RuneGolem,SandGolem,"
					.. "StormGolem"
			)
			expect.equal(PetModels.get("SandGolem").rarity, "Legendary")
			expect.equal(PetModels.get("StormGolem").zone, 0)
			expect.equal(PetModels.get("JadeTempleGuardian").rarity, "Eternal")
			expect.equal(PetModels.get("CinderBoar").rarity, "Epic")
			expect.equal(PetModels.get("CinderBoar").zone, 0)
			-- The old looks of the pets in the game, the Meerkat, and the pets that were shelved in the first,
			-- sculpted style (deleted at the owner's request, 23 Nov 2026); the Clock Tower and Orrery Titans and the
			-- Wind-Up (deleted at the owner's request, 3 Dec 2026: "Delete them").
			for _, kind in
				{
					"Meerkat",
					"FoxNew",
					"LavaDragonNew",
					"Chameleon",
					"MorphoQueen",
					"SilverbackKing",
					"TitanBeetle",
					"EternalPhoenix",
					"ClockTowerTitan",
					"OrreryTitan",
					"ClockworkGolemWindup",
				}
			do
				expect.equal(PetModels.get(kind), nil, kind)
			end
		end)
	end)

	describe("Segmented (the pets' toolkit)", function()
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

		-- Decided 27 Nov 2026: out of its pen (ridden, or running on down the runway) every pet runs flat out, bounds,
		-- swims hard or flies low, as its kind does.
		it("gives every pet a run of its own for the runway", function()
			each(function(model)
				local run = PetAnimations.runFor(model.skeleton, model.gait, model.run)
				expect.truthy(PetAnimations.MOVES[model.skeleton][run], model.name .. " " .. run)
				expect.truthy(string.find(run, "Run$") ~= nil, `{model.name} runs: {run}`)
				if model.run then
					expect.equal(run, model.run, `{model.name}'s skeleton has the run its design picks`)
				end
			end)
			expect.equal(PetAnimations.runFor("Quadruped", "Hop"), "HopRun", "hoppers bound")
			expect.equal(PetAnimations.runFor("LowSlung", "Hop"), "HopRun")
			expect.equal(PetAnimations.runFor("Serpent", "Crawl"), "CrawlRun", "the centipede scurries")
			expect.equal(PetAnimations.runFor("Serpent", "Swim"), "Run")
			-- Faster than its walk: its legs (or tail, or tentacles, or coils) go quicker. Fliers fly instead.
			local driven = { Snake = "Segment", Swimmer = "Tail", Serpent = "Tail", Tentacled = "Tentacle" }
			for skeleton, moves in PetAnimations.MOVES do
				local walk = PetAnimations.moveFor(skeleton, "Walk")
				local function fastest(name: string, limb: string): number
					local top = 0
					for _, w in moves[name] do
						if string.find(w.limb, limb) then
							top = math.max(top, w.speed)
						end
					end
					return top
				end
				local limb = driven[skeleton] or "Leg"
				if skeleton ~= "Winged" and skeleton ~= "Dragon" then
					expect.truthy(fastest(walk, limb) > 0, `{skeleton} {walk} moves its {limb}s`)
					expect.truthy(fastest("Run", limb) > fastest(walk, limb), `{skeleton} runs faster than it {walk}s`)
				end
			end
			-- Flying pets fly with their rider, off the ground and beating their wings.
			for _, skeleton in { "Winged", "Dragon" } do
				for step = 0, 20 do
					local pose = PetAnimations.pose(skeleton, "Run", step * 0.05, 1, 20)
					expect.truthy(pose.Body[5] > 2, `{skeleton} flies low: {pose.Body[5]}`)
				end
			end
		end)

		-- Decided 28 Nov 2026, after the owner looked through every pet's run: the heaviest stomp in a hurry, the
		-- stallion and the goat truly gallop, the Lunar Dragon flies, and the Leviathan swims harder.
		it("gives some pets runs of their own, picked by their designs", function()
			local picked = {
				Brachiosaurus = "HeavyRun",
				WoollyMammoth = "HeavyRun",
				MoltenRhino = "HeavyRun",
				BlazeStallion = "GallopRun",
				ObsidianGoat = "GallopRun",
				LunarDragon = "FlyRun",
			}
			for kind, run in picked do
				local model = PetModels.get(kind)
				expect.equal(PetAnimations.runFor(model.skeleton, model.gait, model.run), run, kind)
			end
			-- The rest keep the runs their kinds share (the Bear and Triceratops stomp about their pens but still
			-- gallop); a pick the skeleton lacks is ignored.
			for _, kind in { "Bear", "Triceratops", "Camel" } do
				local model = PetModels.get(kind)
				expect.equal(model.gait, "Stomp")
				expect.equal(PetAnimations.runFor(model.skeleton, model.gait, model.run), "Run", kind)
			end
			expect.equal(PetAnimations.runFor("Strider", "Stomp", "FlyRun"), "Run")
			expect.equal(PetModels.get("Leviathan").run, nil, "the Leviathan swims the serpents' Run")

			-- How far (radians) and how fast a limb's waves on one channel swing it at most.
			local function reach(skeleton: string, move: string, limb: string, channel: string): (number, number)
				local size, speed = 0, 0
				for _, w in PetAnimations.MOVES[skeleton][move] do
					if w.limb == limb and w.channel == channel then
						size += math.abs(w.size)
						speed = math.max(speed, w.speed)
					end
				end
				return size, speed
			end
			-- A stomp in a hurry: legs swinging less than a gallop, but quicker than the stomp, and the body heaving.
			local stompSwing, stompSpeed = reach("Strider", "HeavyRun", "FrontLeftLeg", "rx")
			local gallopSwing = reach("Strider", "Run", "FrontLeftLeg", "rx")
			local _, walkSpeed = reach("Strider", "Stomp", "FrontLeftLeg", "rx")
			expect.truthy(stompSwing < gallopSwing, `stomps rather than gallops: {stompSwing}`)
			expect.truthy(stompSpeed > walkSpeed, "hurries")
			expect.truthy(reach("Strider", "HeavyRun", "Body", "py") >= 0.5, "heaves onto each footfall")

			-- A gallop: the hind feet land, then the front ones, then it leaps, its body rocking nose up and down.
			for _, skeleton in { "Strider", "Quadruped" } do
				local waves = PetAnimations.MOVES[skeleton].GallopRun
				-- When in the stride (radians) each foot lands: where its swing puts it furthest forward.
				local function lands(leg: string): number
					for _, w in waves do
						if w.limb == leg and w.channel == "rx" then
							-- A leg is furthest forward where its swing (size * sin(t + shift)) is most negative: for a
							-- front leg (size -a) at t + shift = pi/2, for a hind leg (size +a) at -pi/2.
							local front = if string.find(leg, "Front") then 1 else -1
							return ((front * math.pi / 2 - (w.shift or 0)) % (2 * math.pi))
						end
					end
					error(leg)
				end
				local order =
					{ lands("BackLeftLeg"), lands("BackRightLeg"), lands("FrontLeftLeg"), lands("FrontRightLeg") }
				for i = 2, 4 do
					expect.truthy(order[i] > order[i - 1], `{skeleton} feet land one after another: {order[i]}`)
				end
				expect.truthy(order[4] - order[1] < math.pi, `{skeleton} then leaps`)
				expect.truthy(reach(skeleton, "GallopRun", "Body", "rx") >= 0.1, `{skeleton} rocks`)
			end

			-- The Lunar Dragon flies: off the ground all the way through, climbing and diving, a wave running down
			-- its body from the neck to the tail.
			local dragon = PetModels.get("LunarDragon")
			local low, high = math.huge, -math.huge
			for step = 0, 80 do
				local pose = PetAnimations.pose("Serpent", "FlyRun", step * 0.05, dragon.wingSpread, dragon.size[2])
				low = math.min(low, pose.Body[5])
				high = math.max(high, pose.Body[5])
			end
			expect.truthy(low > 0, `flies clear of where it hovers: {low}`)
			expect.truthy(high - low >= 8, `swoops: {high - low}`)
			local lift1 = reach("Serpent", "FlyRun", "Segment1", "rx")
			local liftTail = reach("Serpent", "FlyRun", "Tail", "rx")
			expect.truthy(lift1 > 0.2 and liftTail > lift1, "the wave grows towards the tail")

			-- The Leviathan's tail sweeps hard from side to side, and its coils roll up and down too.
			expect.truthy(reach("Serpent", "Run", "Tail", "ry") >= 0.45, "sweeps its tail")
			expect.truthy(reach("Serpent", "Run", "Segment2", "rx") >= 0.1, "rolls its humps")
		end)

		-- Decided 27 Nov 2026: a rider moves with the limb they sit on (and its saddle), so they never sink into a
		-- pet that rears, bobs or sways under them (the Kraken's head, the Leviathan's coils).
		it("seats each pet's rider on the limb under its seat", function()
			each(function(model)
				local found = false
				for _, limb in model.limbs do
					found = found or limb.name == model.seatLimb
				end
				expect.truthy(found, `{model.name} seats its rider on a limb it has: {model.seatLimb}`)
			end)
			expect.equal(PetModels.get("Kraken").seatLimb, "Head", "on the Kraken's mantle")
			expect.equal(PetModels.get("Leviathan").seatLimb, "Segment1", "on the Leviathan's arching coil")
			expect.equal(PetModels.get("Bear").seatLimb, "Body")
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

		describe("Molten, like the owner's reference", function()
			-- A pet drawn like the reference's triceratops: a blue hide with a lighter top, darker navy stripes,
			-- a gold frill, ivory horns, a near-black beak, a dull dark-brown hoof, and glowing eyes.
			local HIDE = Color3.fromRGB(40, 90, 200)
			local TOP = Color3.fromRGB(60, 110, 220)
			local STRIPE = Color3.fromRGB(24, 40, 110)
			local FRILL = Color3.fromRGB(230, 140, 40)
			local HORN = Color3.fromRGB(240, 236, 226)
			local BEAK = Color3.fromRGB(16, 14, 20)
			local HOOF = Color3.fromRGB(60, 52, 44)
			local GLOW = Color3.fromRGB(255, 200, 60)
			local function block(color, volume, material)
				return { color = color, material = material or "SmoothPlastic", volume = volume }
			end
			local plan = PetVariants.plan("Molten", {
				block(HIDE, 700),
				block(TOP, 60),
				block(STRIPE, 30),
				block(FRILL, 50),
				block(HORN, 15),
				block(BEAK, 10),
				block(HOOF, 8),
				block(GLOW, 20, "Neon"),
			})
			local function paint(color, material)
				return PetVariants.paint(color, material or "SmoothPlastic", 0, "Molten", 0.5, plan)
			end
			local function isBlack(color)
				return math.max(color.R, color.G, color.B) < 0.12
			end

			it("turns the hide, its lighter shades and dull dark details jet black, not glowing", function()
				for _, color in { HIDE, TOP, BEAK, HOOF } do
					local black, material = paint(color)
					expect.truthy(isBlack(black), color:ToHex())
					expect.equal(material, "SmoothPlastic", color:ToHex())
				end
				expect.equal(PetVariants.reflectance("Molten"), 0, "matte")
			end)

			it("makes the hide's darker stripes glow red", function()
				local red, material = paint(STRIPE)
				expect.equal(material, "Neon")
				expect.truthy(red.R > 0.8 and red.G < 0.2 and red.B < 0.1, red:ToHex())
			end)

			it("makes its other details glow orange to gold, the lighter the yellower", function()
				local frill, frillMaterial = paint(FRILL)
				local horn, hornMaterial = paint(HORN)
				expect.equal(frillMaterial, "Neon")
				expect.equal(hornMaterial, "Neon")
				for _, color in { frill, horn } do
					expect.truthy(color.R > 0.95 and color.G > 0.25 and color.B < 0.15, color:ToHex())
				end
				expect.truthy(horn.G > frill.G, "the ivory horns glow yellower than the frill")
			end)

			it("burns whatever already glowed hottest", function()
				local sun, material = paint(GLOW, "Neon")
				local horn = paint(HORN)
				expect.equal(material, "Neon")
				expect.truthy(sun.G > horn.G and sun.R > 0.95, sun:ToHex())
			end)

			it("keeps black the big part of every pet, and only plans for Molten", function()
				local glowing, total = 0, 0
				for _, entry in { { HIDE, 700 }, { TOP, 60 }, { STRIPE, 30 }, { FRILL, 50 }, { HORN, 15 } } do
					local _, material = paint(entry[1])
					total += entry[2]
					if material == "Neon" then
						glowing += entry[2]
					end
				end
				expect.truthy(glowing / total < 0.25, `{glowing / total}`)
				expect.equal(PetVariants.plan("Gold", { block(HIDE, 1) }), nil)
			end)

			it("gives off embers and a fiery aura but no light of its own, which would turn the black brown", function()
				local light, particles, aura = PetVariants.effects(
					"Molten",
					{ color = { 255, 150, 40 }, brightness = 2, range = 30 },
					{ color = { 120, 200, 255 }, style = "Snow", rate = 6 },
					{ color = { 120, 200, 255 }, accent = { 255, 255, 255 } }
				)
				expect.equal(light, nil)
				expect.equal(particles.style, "Embers")
				expect.truthy(particles.color[1] == 255 and particles.color[3] < 60, "orange embers")
				expect.truthy(aura.color[1] == 255 and aura.color[2] < 80, "a red aura")
				local same = { color = { 1, 2, 3 }, brightness = 1, range = 10 }
				expect.equal(PetVariants.effects("Gold", same, nil, nil), same, "other mutations keep the pet's own")
			end)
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
