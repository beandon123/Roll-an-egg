--!strict
-- Each zone saddle's own design (decided 2 Dec 2026: "each saddle should have its own design based off the theme of
-- their zone", then "make the saddles cooler and more distinct"), drawn on the saddle every one shares (Shared/PetRig:
-- a blanket draped over the pet's back, a seat with a high back and a horn in front, and the zone's glowing gem on the
-- horn and each side). Each has a shape of its own, so they tell apart even in the Index's small pictures:
--   Forest       leafy branches growing up behind like antlers, a leaf fringe, red toadstools, an acorn on the horn
--   Desert       golden wings spread wide round a glowing sun, striped drapes with tassels, a gold pyramid on the horn
--   Snow         a back of clear ice with a fur roll, a crown of glowing ice shards, fur and icicles, crystals in front
--   Jungle       a great fan of bright feathers with eyes, tiger stripes, palm fronds trailing, a tiki mask on the horn
--   Ocean        a scallop shell back, a wave curling away behind it breaking in foam, starfish, an open clam with a pearl
--   Volcano      an obsidian throne with great glowing-tipped horns, lava cracks and drips, a magma orb in claws
--   Prehistoric  stegosaurus plates glowing amber, tail spikes, ribs down the hide, teeth, a triceratops skull in front
-- Parts only, with sphere meshes for round ones, like every model in the game.
--
-- Positions are in the seat's own space (Shared/PetRig.addSaddle): the seat at the origin, the pet facing -z, up +y.

export type Piece = (
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	round: boolean?,
	material: Enum.Material?
) -> ()

export type Design = {
	-- Whether it draws its own back in place of the leather one, and its own top for the horn in place of the knob.
	ownBack: boolean?,
	ownKnob: boolean?,
	draw: (piece: Piece) -> (),
}

local SaddleDesigns = {}

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- A point on a drape: `side` 1 (the pet's right, +x) or -1; `x` out from its face, `y` along it (its foot at -0.45),
-- `z` along its length (-1.55 to 1.55, the front at -z).
local function drape(side: number, x: number, y: number, z: number): CFrame
	return CFrame.new(1.45 * side, -0.32, 0) * CFrame.Angles(0, 0, -0.45 * side) * CFrame.new(x * side, y, z)
end
SaddleDesigns.drape = drape

-- The seat's high back, tilted back like it, with `x`, `y` and `z` from its middle (+z its outside, behind).
local function back(x: number, y: number, z: number): CFrame
	return CFrame.new(0, 0.68, 1.05) * CFrame.Angles(0.25, 0, 0) * CFrame.new(x, y, z)
end

-- A curved run of `count` blocks from `at`, each `length` long along its +y and turned by `bend` from the one before,
-- `width` by `depth` at first and thinner by `taper` of that each block, coloured in turn from `colors` (the last
-- colour for the rest); the last block glows with `tipMaterial` if given. Returns where it ends.
local function curve(
	piece: Piece,
	name: string,
	at: CFrame,
	count: number,
	length: number,
	width: number,
	depth: number,
	taper: number,
	bend: CFrame,
	colors: { Color3 },
	tipMaterial: Enum.Material?
): CFrame
	local cf = at
	for k = 1, count do
		local shrink = 1 - taper * (k - 1)
		piece(
			name,
			Vector3.new(width * shrink, length + depth * shrink * 0.5, depth * shrink),
			cf * CFrame.new(0, length / 2, 0),
			colors[math.min(k, #colors)],
			false,
			if k == count then tipMaterial else nil
		)
		cf = cf * CFrame.new(0, length, 0) * bend
	end
	return cf
end

local SIDES = { 1, -1 }

local designs: { [string]: Design } = {}

designs.Forest = {
	ownKnob = true,
	draw = function(piece)
		local BARK = rgb(112, 76, 44)
		local LEAF, LEAF_DARK, LEAF_LIGHT = rgb(96, 178, 62), rgb(52, 120, 42), rgb(150, 214, 80)
		for _, side in SIDES do
			-- A fringe of big leaves along the drape's foot.
			for k = -2, 2 do
				piece(
					"Leaf",
					Vector3.new(0.08, 0.62, 0.42),
					drape(side, 0, -0.72, k * 0.6) * CFrame.Angles(if k % 2 == 0 then 0.35 else -0.35, 0, 0),
					if k % 2 == 0 then LEAF else LEAF_DARK,
					true
				)
			end
			-- A branch growing up out of the back like an antler, a twig off it, both leafy at their ends.
			local root = back(0.7 * side, 0.3, 0.05) * CFrame.Angles(0, 0, -0.6 * side)
			local tip = curve(piece, "Branch", root, 3, 0.5, 0.2, 0.2, 0.2, CFrame.Angles(0, 0, 0.32 * side), { BARK })
			piece("LeafTuft", Vector3.new(0.8, 0.62, 0.8), tip * CFrame.new(0, 0.12, 0), LEAF, true)
			piece(
				"LeafTuft",
				Vector3.new(0.5, 0.42, 0.5),
				tip * CFrame.new(-0.32 * side, -0.22, 0.15),
				LEAF_LIGHT,
				true
			)
			local twig = curve(
				piece,
				"Branch",
				root * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, -0.75 * side),
				2,
				0.34,
				0.13,
				0.13,
				0.2,
				CFrame.Angles(0, 0, 0.4 * side),
				{ BARK }
			)
			piece("LeafTuft", Vector3.new(0.52, 0.44, 0.52), twig, LEAF_DARK, true)
			-- A red toadstool, spotted white, on the blanket's front corner.
			piece("Toadstool", Vector3.new(0.14, 0.26, 0.14), CFrame.new(1.12 * side, 0.28, -1.42), rgb(250, 240, 220))
			piece(
				"Toadstool",
				Vector3.new(0.46, 0.26, 0.46),
				CFrame.new(1.12 * side, 0.46, -1.42),
				rgb(220, 50, 40),
				true
			)
			piece(
				"Toadstool",
				Vector3.new(0.12, 0.08, 0.12),
				CFrame.new(1.2 * side, 0.58, -1.38),
				rgb(255, 250, 240),
				true
			)
		end
		-- An acorn on the horn: its nut under a scaly cap with a stalk.
		piece("Acorn", Vector3.new(0.5, 0.6, 0.5), CFrame.new(0, 1.0, -1.12), rgb(196, 134, 64), true)
		piece("AcornCap", Vector3.new(0.64, 0.3, 0.64), CFrame.new(0, 1.26, -1.12), rgb(110, 72, 40), true)
		piece("AcornStalk", Vector3.new(0.08, 0.22, 0.08), CFrame.new(0, 1.44, -1.12), rgb(90, 60, 34))
	end,
}

designs.Desert = {
	ownKnob = true,
	draw = function(piece)
		local RED, GOLD, BLUE = rgb(186, 70, 44), rgb(255, 200, 70), rgb(40, 110, 170)
		for _, side in SIDES do
			-- Bands across the drape: red over blue, edged in gold, and gold tassels hanging from its foot.
			piece("Band", Vector3.new(0.04, 0.12, 3.0), drape(side, 0.1, 0.2, 0), RED)
			piece("Band", Vector3.new(0.04, 0.06, 3.0), drape(side, 0.1, 0.08, 0), GOLD)
			piece("Band", Vector3.new(0.04, 0.12, 3.0), drape(side, 0.1, -0.22, 0), BLUE)
			for _, z in { -1.2, 0, 1.2 } do
				piece("Cord", Vector3.new(0.07, 0.34, 0.07), drape(side, 0, -0.62, z), GOLD)
				piece("Tassel", Vector3.new(0.24, 0.36, 0.24), drape(side, 0, -0.88, z), RED, true)
			end
			-- Golden wings spread wide from the back, in rows of gold, blue and gold, rising to their tips.
			for k = 1, 3 do
				local span = 1.6 - (k - 1) * 0.3
				piece(
					"Wing",
					Vector3.new(span, 0.2, 0.08),
					back(0.38 * side, 0.78 - (k - 1) * 0.19, 0.14)
						* CFrame.Angles(0, 0, (0.12 + 0.08 * k) * side)
						* CFrame.new(span / 2 * side, 0, 0),
					if k == 2 then BLUE else GOLD
				)
			end
		end
		-- A glowing sun between them, ringed in gold, risen over the back.
		piece("Sun", Vector3.new(1.0, 1.0, 0.1), back(0, 0.72, 0.12), GOLD, true)
		piece("SunDisc", Vector3.new(0.76, 0.76, 0.12), back(0, 0.72, 0.15), rgb(255, 120, 50), true, NEON)
		-- A stepped gold pyramid on the horn, capped with a turquoise stone.
		for k = 0, 2 do
			local width = 0.66 - k * 0.2
			piece("Pyramid", Vector3.new(width, 0.2, width), CFrame.new(0, 0.98 + k * 0.18, -1.12), GOLD)
		end
		piece(
			"Capstone",
			Vector3.new(0.16, 0.16, 0.16),
			CFrame.new(0, 1.48, -1.12) * CFrame.Angles(math.pi / 4, 0, math.pi / 4),
			rgb(64, 224, 208),
			false,
			NEON
		)
	end,
}

designs.Snow = {
	ownBack = true,
	ownKnob = true,
	draw = function(piece)
		local FUR, ICE, ICE_DEEP = rgb(248, 250, 255), rgb(170, 226, 255), rgb(110, 180, 240)
		local GLOW = rgb(200, 244, 255)
		-- A back of clear ice with a roll of fur along its top, and a crown of ice shards rising behind it, tallest in
		-- the middle, glowing at their tips.
		piece("IceBack", Vector3.new(2.0, 0.8, 0.42), back(0, 0, 0), ICE, false, GLASS)
		local heights = { 0.9, 1.3, 1.8, 1.3, 0.9 }
		for k = -2, 2 do
			piece("BackFur", Vector3.new(0.46, 0.34, 0.5), back(k * 0.42, 0.42, 0), FUR, true)
			local tall = heights[k + 3]
			local shard = back(k * 0.4, 0.38, 0.24) * CFrame.Angles(0, 0, -k * 0.2) * CFrame.new(0, tall / 2, 0)
			piece(
				"Shard",
				Vector3.new(0.34, tall, 0.34),
				shard * CFrame.Angles(0, math.pi / 4, 0),
				if k % 2 == 0 then ICE else ICE_DEEP,
				false,
				GLASS
			)
			piece(
				"ShardTip",
				Vector3.new(0.24, 0.24, 0.24),
				shard * CFrame.new(0, tall / 2, 0) * CFrame.Angles(0, math.pi / 4, 0) * CFrame.Angles(math.pi / 4, 0, 0),
				GLOW,
				false,
				NEON
			)
		end
		for _, side in SIDES do
			-- White fur along the drape's foot, icicles hanging under it, and a white snowflake.
			for k = -2, 2 do
				piece("Fur", Vector3.new(0.38, 0.34, 0.6), drape(side, 0, -0.55, k * 0.6), FUR, true)
			end
			for _, z in { -0.9, 0.3, 1.2 } do
				piece(
					"Icicle",
					Vector3.new(0.16, 0.6, 0.16),
					drape(side, 0, -0.95, z) * CFrame.Angles(0, math.pi / 4, 0),
					ICE,
					false,
					GLASS
				)
			end
			for k = 0, 2 do
				piece(
					"Snowflake",
					Vector3.new(0.04, 0.6, 0.09),
					drape(side, 0.11, 0.05, -0.95) * CFrame.Angles(k * math.pi / 3, 0, 0),
					FUR
				)
			end
		end
		-- Ice crystals on the horn.
		piece(
			"Crystal",
			Vector3.new(0.34, 1.0, 0.34),
			CFrame.new(0, 1.25, -1.12) * CFrame.Angles(0, math.pi / 4, 0),
			ICE,
			false,
			GLASS
		)
		for _, side in SIDES do
			piece(
				"Crystal",
				Vector3.new(0.22, 0.6, 0.22),
				CFrame.new(0.24 * side, 1.05, -1.12) * CFrame.Angles(0, math.pi / 4, -0.5 * side),
				ICE_DEEP,
				false,
				GLASS
			)
		end
	end,
}

designs.Jungle = {
	ownKnob = true,
	draw = function(piece)
		local STRIPE, LEAF, LEAF_DARK, WOOD = rgb(34, 30, 26), rgb(70, 170, 70), rgb(40, 116, 50), rgb(150, 98, 52)
		for _, side in SIDES do
			-- Tiger stripes across the drape.
			for _, z in { -1.25, -0.65, 0.65, 1.25 } do
				piece(
					"Stripe",
					Vector3.new(0.04, 0.7, 0.16),
					drape(side, 0.1, -0.02, z) * CFrame.Angles(0.45, 0, 0),
					STRIPE
				)
			end
			-- Great palm fronds trailing behind, each with a pale midrib.
			local frond = CFrame.new(0.55 * side, 0.05, 1.95) * CFrame.Angles(-1.0, 0.3 * side, 0.25 * side)
			piece("Frond", Vector3.new(0.6, 0.08, 1.5), frond, if side == 1 then LEAF else LEAF_DARK, true)
			piece("Midrib", Vector3.new(0.06, 0.1, 1.4), frond * CFrame.new(0, 0.03, 0), rgb(170, 220, 120))
		end
		-- A great fan of bright feathers behind the rider, each with a dark eye near its tip, pinned by a green boss.
		local FEATHERS = { rgb(230, 50, 40), rgb(255, 200, 40), rgb(40, 140, 230), rgb(60, 200, 90) }
		local ORDER = { 1, 2, 3, 4, 3, 2, 1 }
		for k = 1, 7 do
			local long = 1.8 - math.abs(k - 4) * 0.12
			local feather = back(0, 0.15, 0.12 + math.abs(k - 4) * 0.03)
				* CFrame.Angles(0, 0, -(k - 4) * 0.27)
				* CFrame.new(0, long / 2 + 0.1, 0)
			piece("Feather", Vector3.new(0.3, long, 0.06), feather, FEATHERS[ORDER[k]], true)
			piece(
				"FeatherEye",
				Vector3.new(0.2, 0.26, 0.08),
				feather * CFrame.new(0, long / 2 - 0.24, 0.02),
				rgb(30, 40, 90),
				true
			)
		end
		piece("FanBoss", Vector3.new(0.5, 0.5, 0.14), back(0, 0.15, 0.28), rgb(60, 230, 120), true, NEON)
		-- A carved tiki mask on the horn, with glowing green eyes.
		piece("Mask", Vector3.new(0.64, 0.74, 0.32), CFrame.new(0, 1.2, -1.12), WOOD)
		piece("MaskBrow", Vector3.new(0.72, 0.14, 0.38), CFrame.new(0, 1.42, -1.14), rgb(96, 60, 30))
		for _, side in SIDES do
			piece(
				"MaskEye",
				Vector3.new(0.16, 0.14, 0.06),
				CFrame.new(0.15 * side, 1.28, -1.29),
				rgb(60, 230, 120),
				false,
				NEON
			)
		end
		piece("MaskMouth", Vector3.new(0.4, 0.12, 0.06), CFrame.new(0, 1.04, -1.29), STRIPE)
	end,
}

designs.Ocean = {
	ownBack = true,
	ownKnob = true,
	draw = function(piece)
		local SHELL, SHELL_PINK, STAR, CORAL =
			rgb(250, 236, 214), rgb(255, 176, 170), rgb(255, 130, 90), rgb(255, 96, 110)
		-- A scallop shell for its back: its ribs, pink at their tips.
		for k = -2, 2 do
			local rib = back(0, -0.35, math.abs(k) * 0.03) * CFrame.Angles(0, 0, k * 0.3) * CFrame.new(0, 0.6, 0)
			piece("Rib", Vector3.new(0.36, 1.2, 0.16), rib, SHELL)
			piece("RibTip", Vector3.new(0.38, 0.22, 0.18), rib * CFrame.new(0, 0.56, 0), SHELL_PINK, true)
		end
		-- A wave rising behind it and curling back away from the rider, deep blue to pale, breaking in white foam.
		local crest = curve(
			piece,
			"Wave",
			CFrame.new(0, 0.12, 1.45) * CFrame.Angles(-0.25, 0, 0),
			5,
			0.5,
			2.0,
			0.22,
			0.07,
			CFrame.Angles(0.5, 0, 0),
			{ rgb(24, 96, 170), rgb(30, 124, 192), rgb(40, 154, 208), rgb(70, 184, 222), rgb(150, 222, 238) }
		)
		for k = -1, 1 do
			piece(
				"Foam",
				Vector3.new(0.62, 0.36, 0.46),
				crest * CFrame.new(k * 0.55, -0.05, 0),
				rgb(250, 254, 255),
				true
			)
		end
		-- An open clam on the horn holding a glowing pearl.
		piece("Clam", Vector3.new(0.74, 0.2, 0.62), CFrame.new(0, 0.96, -1.12), SHELL_PINK, true)
		piece(
			"Clam",
			Vector3.new(0.74, 0.2, 0.62),
			CFrame.new(0, 1.0, -0.86) * CFrame.Angles(0.9, 0, 0) * CFrame.new(0, 0, -0.3),
			SHELL,
			true
		)
		piece("Pearl", Vector3.new(0.34, 0.34, 0.34), CFrame.new(0, 1.14, -1.14), rgb(255, 250, 240), true, NEON)
		for _, side in SIDES do
			-- A starfish on the drape's front, coral on its back, and a fin at its back corner.
			local star = drape(side, 0.11, 0, -0.95)
			piece("Starfish", Vector3.new(0.08, 0.2, 0.2), star, STAR, true)
			for k = 0, 4 do
				piece(
					"StarArm",
					Vector3.new(0.05, 0.34, 0.12),
					star * CFrame.Angles(k * math.pi * 2 / 5, 0, 0) * CFrame.new(0, 0.17, 0),
					STAR
				)
			end
			local base = drape(side, 0.12, -0.1, 0.95)
			piece("Coral", Vector3.new(0.1, 0.55, 0.1), base, CORAL)
			piece(
				"Coral",
				Vector3.new(0.08, 0.32, 0.08),
				base * CFrame.new(0, 0.1, 0.12) * CFrame.Angles(0.7, 0, 0),
				CORAL
			)
			piece(
				"Coral",
				Vector3.new(0.08, 0.32, 0.08),
				base * CFrame.new(0, 0.05, -0.12) * CFrame.Angles(-0.7, 0, 0),
				CORAL
			)
			piece(
				"Fin",
				Vector3.new(0.06, 0.5, 0.7),
				drape(side, 0, -0.55, 1.45) * CFrame.Angles(0.7, 0, 0),
				rgb(20, 110, 140),
				true
			)
		end
	end,
}

designs.Volcano = {
	ownBack = true,
	ownKnob = true,
	draw = function(piece)
		local OBSIDIAN, LAVA = rgb(30, 24, 30), rgb(255, 110, 20)
		-- A throne back of obsidian, a glowing crack down it and three spikes along its top, glowing at their tips.
		piece("Throne", Vector3.new(2.1, 1.1, 0.44), back(0, 0.15, 0), OBSIDIAN)
		piece("Crack", Vector3.new(0.08, 0.8, 0.04), back(0.2, 0.1, 0.23) * CFrame.Angles(0, 0, 0.4), LAVA, false, NEON)
		for k = -1, 1 do
			local tall = if k == 0 then 0.8 else 0.55
			local spike = back(k * 0.45, 0.6 + tall / 2, 0) * CFrame.Angles(0, math.pi / 4, 0)
			piece("Spike", Vector3.new(0.24, tall, 0.24), spike, OBSIDIAN)
			piece("SpikeTip", Vector3.new(0.14, 0.16, 0.14), spike * CFrame.new(0, tall / 2, 0), LAVA, false, NEON)
		end
		-- Great horns sweeping out, up and back from its corners like a ram's, glowing at their tips.
		for _, side in SIDES do
			curve(
				piece,
				"DemonHorn",
				back(0.85 * side, 0.5, 0.05) * CFrame.Angles(0, 0, -0.75 * side),
				5,
				0.36,
				0.44,
				0.44,
				0.17,
				CFrame.Angles(0.2, 0, 0.28 * side),
				{ OBSIDIAN, OBSIDIAN, OBSIDIAN, OBSIDIAN, LAVA },
				NEON
			)
		end
		for _, side in SIDES do
			-- Glowing lava cracks zigzagging across the drape, and lava dripping from its foot.
			for k, z in { -1.2, -0.75, 0.75, 1.2 } do
				piece(
					"Crack",
					Vector3.new(0.04, 0.6, 0.06),
					drape(side, 0.1, -0.05, z) * CFrame.Angles(if k % 2 == 0 then 0.6 else -0.6, 0, 0),
					LAVA,
					false,
					NEON
				)
			end
			for _, z in { -0.6, 0.9 } do
				piece("Drip", Vector3.new(0.16, 0.3, 0.16), drape(side, 0.02, -0.62, z), LAVA, true, NEON)
			end
		end
		-- A glowing magma orb on the horn, held in three obsidian claws.
		piece("MagmaOrb", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 1.14, -1.12), LAVA, true, NEON)
		for k = 0, 2 do
			piece(
				"Claw",
				Vector3.new(0.12, 0.56, 0.12),
				CFrame.new(0, 0.9, -1.12)
					* CFrame.Angles(0, k * math.pi * 2 / 3, 0)
					* CFrame.new(0, 0.22, 0.26)
					* CFrame.Angles(-0.45, 0, 0),
				OBSIDIAN
			)
		end
	end,
}

designs.Prehistoric = {
	ownKnob = true,
	draw = function(piece)
		local BONE, DARK = rgb(242, 234, 210), rgb(110, 70, 40)
		local PLATE, PLATE_LIGHT, AMBER = rgb(204, 92, 50), rgb(240, 156, 70), rgb(255, 176, 40)
		-- Great plates along the spine behind the rider, like a stegosaurus's, glowing amber inside, and two tail
		-- spikes after them.
		for k, plate in { { 1.4, 1.1, 0.1 }, { 1.75, 1.5, -0.1 }, { 2.1, 1.25, 0.1 }, { 2.4, 0.9, -0.1 } } do
			local z, tall, x = plate[1], plate[2], plate[3]
			local at = CFrame.new(x, tall / 2 - 0.05, z) * CFrame.Angles(math.pi / 4, 0, 0)
			piece("Plate", Vector3.new(0.12, tall * 0.71, tall * 0.71), at, if k % 2 == 0 then PLATE_LIGHT else PLATE)
			piece("PlateGlow", Vector3.new(0.16, tall * 0.32, tall * 0.32), at, AMBER, false, NEON)
		end
		for _, side in SIDES do
			piece(
				"TailSpike",
				Vector3.new(0.14, 0.7, 0.14),
				CFrame.new(0.2 * side, 0.3, 2.6) * CFrame.Angles(0.5, 0, -0.9 * side),
				BONE
			)
		end
		for _, side in SIDES do
			-- Ribs down the hide, and a fringe of teeth along its foot.
			for _, z in { -1.0, -0.5, 0.5, 1.0 } do
				piece("RibBone", Vector3.new(0.08, 0.86, 0.12), drape(side, 0.1, -0.02, z), BONE)
			end
			for k = -2, 2 do
				piece(
					"Tooth",
					Vector3.new(0.14, 0.32, 0.14),
					drape(side, 0, -0.6, k * 0.6) * CFrame.Angles(0, math.pi / 4, 0),
					BONE
				)
			end
		end
		-- A triceratops skull on the horn: its frill, head and beak, three horns and glowing amber eyes.
		piece(
			"FrillRim",
			Vector3.new(1.22, 0.9, 0.08),
			CFrame.new(0, 1.3, -0.95) * CFrame.Angles(0.4, 0, 0),
			DARK,
			true
		)
		piece("Frill", Vector3.new(1.1, 0.8, 0.12), CFrame.new(0, 1.3, -0.98) * CFrame.Angles(0.4, 0, 0), BONE, true)
		piece("Skull", Vector3.new(0.5, 0.44, 0.56), CFrame.new(0, 1.08, -1.3), BONE)
		piece("Beak", Vector3.new(0.3, 0.3, 0.34), CFrame.new(0, 0.98, -1.66) * CFrame.Angles(0.3, 0, 0), BONE)
		for _, side in SIDES do
			piece(
				"BrowHorn",
				Vector3.new(0.1, 0.6, 0.1),
				CFrame.new(0.16 * side, 1.36, -1.46) * CFrame.Angles(-1.1, 0, 0),
				BONE
			)
			piece("SkullEye", Vector3.new(0.06, 0.1, 0.12), CFrame.new(0.26 * side, 1.14, -1.36), AMBER, false, NEON)
		end
		piece("NoseHorn", Vector3.new(0.1, 0.3, 0.1), CFrame.new(0, 1.2, -1.66) * CFrame.Angles(-0.4, 0, 0), BONE)
	end,
}

-- The design of a zone's saddle (Config/Saddles ids), or nil.
function SaddleDesigns.get(id: string): Design?
	return designs[id]
end

return SaddleDesigns
