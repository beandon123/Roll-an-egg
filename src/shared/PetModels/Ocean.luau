--!strict
-- The Ocean's pets: the Sea Turtle, Dolphin, Manta Ray, Great Shark, Narwhal, Hippocampus, Kraken and Leviathan,
-- drawn in the style PetModels/Designs describes. The sea's glow is cyan, teal and violet light, like the deep.

local Kit = require(script.Parent.Kit)
local Segmented = require(script.Parent.Segmented)
local Common = require(script.Parent.Common)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb
type Tile = Segmented.Tile

local rgb = Kit.rgb
local NEON = Kit.NEON
local vadd = Kit.vadd
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local plate = Segmented.plate
local chain = Segmented.chain
local frame = Segmented.frame
local place = Segmented.place

local glare = Common.glare
local on = Common.on

local CYAN = rgb(90, 240, 255)
local SEA_GREEN = rgb(20, 220, 100)

local Ocean: { [string]: Design } = {}

-- A fin: a flat plate through `points` (fanning from the first), alternate shades, its outer edge glowing.
local function fin(limb: Limb, points: { Vec }, thick: number, color: Color, dark: Color, edge: Color?)
	for k = 2, #points - 1 do
		plate(limb, W, points[1], points[k], points[k + 1], thick, if k % 2 == 0 then color else dark)
	end
	if edge then
		for k = 2, #points - 1 do
			seg(limb, W, points[k], points[k + 1], thick * 0.7, thick * 1.6, edge, NEON, nil, thick * 0.6)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Sea Turtle: a sea turtle with a closed, domed shell of green and brown plates rimmed in dark green over a
-- cream underside, teal light glowing in the seams, coral, a starfish and a pearl on its back, a beaked head with big
-- bright eyes, and broad paddle flippers.

Ocean.SeaTurtle = {
	name = "Sea Turtle",
	skeleton = "LowSlung",
	scale = 1,
	draw = function(pet)
		local SHELL = rgb(96, 120, 70)
		local SHELL_TOP = rgb(130, 150, 90)
		local SHELL_DARK = rgb(84, 70, 50)
		local SHELL_RIM = rgb(78, 100, 60)
		local SKIN = rgb(120, 150, 120)
		local SKIN_DARK = rgb(80, 104, 84)
		local BELLY = rgb(226, 214, 170)
		local CORAL = rgb(255, 120, 140)
		local CORAL_2 = rgb(255, 170, 80)
		local STAR = rgb(255, 140, 60)
		local PEARL = rgb(250, 246, 240)
		local DARK = rgb(24, 30, 30)

		local body = pet:limb("Body", { 0, 2.0, 0 })
		Segmented.boulder(body, W, { 0, 2.25, -0.6 }, { 4.2, 2.0, 4.8 }, 4, 12, {
			thick = 0.5,
			gap = 0.16,
			core = rgb(60, 220, 200),
			seed = 4,
			pick = function(t: Tile): (Color?, string?)
				if t.row == 4 then
					return BELLY, nil
				elseif t.row == 3 then
					return SHELL_RIM, nil
				elseif t.row == 1 then
					return SHELL_TOP, nil
				end
				return if Kit.noise({ t.row, math.floor(t.angle * 3), 2 }) > 0.6 then SHELL_DARK else SHELL, nil
			end,
		})
		-- Coral, a starfish and a pearl on its back.
		Common.branch(body, { { 1.2, 3.85, -1.4 }, { 1.5, 4.85, -1.6 }, { 1.4, 5.65, -1.2 } }, 0.4, CORAL, CORAL)
		Common.branch(body, { { 1.5, 4.85, -1.6 }, { 2.1, 5.35, -1.8 } }, 0.3, CORAL, CORAL)
		Common.branch(body, { { 0.6, 4.05, -2.2 }, { 0.3, 4.85, -2.6 }, { 0.5, 5.25, -3.0 } }, 0.35, CORAL_2, CORAL_2)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			Kit.taper(
				body,
				{ -1.2, 4.1, 0.4 },
				{ -1.2 + 0.8 * math.cos(a), 4.0, 0.4 + 0.8 * math.sin(a) },
				0.4,
				0.2,
				{ 0, 1, 0 },
				STAR
			)
		end
		Kit.egg(body, { -0.4, 4.15, -2.4 }, { 0.6, 0.6, 0.6 }, nil, PEARL, NEON)
		local head = pet:limb("Head", { 0, 1.8, 3.6 })
		seg(head, W, { 0, 1.8, 3.4 }, { 0, 2.0, 4.6 }, 1.4, 1.2, SKIN, nil, nil, 0.3)
		block(head, W, { 0, 2.1, 5.0 }, { 1.6, 1.3, 1.6 }, SKIN)
		block(head, W, { 0, 2.8, 4.9 }, { 1.2, 0.2, 1.2 }, SKIN_DARK)
		spike(head, W, { 0, 1.9, 5.7 }, { 0, 1.5, 6.1 }, 0.8, 0.6, { 1, 0, 0 }, SHELL_DARK)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.82 * s, 2.25, 5.25 }, -0.4 * s, 0, 0, nil, 0.34), s, DARK, DARK, DARK)
		end
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", { 2.6, 1.4, 2.4 }, function(flipper)
			fin(
				flipper,
				{ { 2.6, 1.4, 2.4 }, { 4.4, 1.3, 3.4 }, { 6.0, 1.0, 2.4 }, { 5.8, 0.9, 0.8 }, { 3.6, 1.2, 1.0 } },
				0.4,
				SKIN,
				SKIN_DARK
			)
		end)
		pet:limbPair("BackLeftLeg", "BackRightLeg", { 2.4, 1.3, -3.6 }, function(flipper)
			fin(
				flipper,
				{ { 2.4, 1.3, -3.6 }, { 3.8, 1.1, -3.8 }, { 4.2, 0.9, -5.0 }, { 2.8, 1.1, -5.2 } },
				0.35,
				SKIN,
				SKIN_DARK
			)
		end)
		local tail = pet:limb("Tail", { 0, 1.4, -5.0 })
		spike(tail, W, { 0, 1.4, -4.8 }, { 0, 1.2, -6.2 }, 0.8, 0.6, { 1, 0, 0 }, SKIN)
		pet:seat(0, 4.2, -0.9)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Dolphin: a sleek blue-grey dolphin with a pale belly, a glowing cyan stripe sweeping down each side, a
-- curved dorsal fin edged in light, a bright eye, a smiling beak, and flukes edged in light.

Ocean.Dolphin = {
	name = "Dolphin",
	skeleton = "Swimmer",
	gait = "Swim",
	hover = 5,
	scale = 1,
	draw = function(pet)
		local BLUE = rgb(96, 130, 170)
		local TOP = rgb(70, 100, 140)
		local BELLY = rgb(230, 236, 244)
		local DARK = rgb(24, 30, 44)

		local body = pet:limb("Body", { 0, 2.2, 0 })
		local trunk = chain(body, W, {
			{ 0, 2.3, 2.8, 2.0, 2.2 },
			{ 0, 2.4, 0.8, 2.6, 2.8 },
			{ 0, 2.2, -1.6, 2.4, 2.4 },
			{ 0, 2.0, -3.4, 1.6, 1.6 },
		}, { color = BLUE, top = TOP, belly = BELLY })
		for i, b in trunk do
			for _, s in { 1, -1 } do
				body:part(
					on(b, s * (b[3][1] * 0.5 + 0.02), -0.1 + i * 0.05, 0),
					{ 0.12, 0.3, b[3][3] * 1.05 },
					b[2],
					CYAN,
					NEON
				)
			end
		end
		fin(body, { { 0, 3.6, 0.6 }, { 0, 3.6, -1.4 }, { 0, 5.0, -2.2 } }, 0.4, TOP, TOP, CYAN)
		local head = pet:limb("Head", { 0, 2.3, 3.0 })
		block(head, W, { 0, 2.4, 3.8 }, { 1.8, 1.8, 1.8 }, BLUE)
		block(head, W, { 0, 3.35, 3.7 }, { 1.4, 0.2, 1.4 }, TOP)
		block(head, W, { 0, 1.9, 5.0 }, { 0.9, 0.7, 1.6 }, BLUE)
		block(head, W, { 0, 1.6, 4.8 }, { 0.8, 0.3, 1.6 }, BELLY)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 0.92 * s, 2.5, 4.0 }, -0.3 * s, 0, 0, nil, 0.3), s, DARK, DARK, DARK)
		end
		pet:limbPair("LeftFin", "RightFin", { 1.0, 1.6, 1.8 }, function(f)
			fin(f, { { 1.0, 1.6, 1.8 }, { 2.4, 1.0, 1.4 }, { 2.6, 0.8, 0.2 }, { 1.2, 1.4, 0.8 } }, 0.3, TOP, BLUE)
		end)
		local tail = pet:limb("Tail", { 0, 2.0, -3.6 })
		chain(
			tail,
			W,
			{ { 0, 2.0, -3.6, 1.4, 1.4 }, { 0, 2.0, -5.4, 0.8, 0.8 } },
			{ color = BLUE, top = TOP, belly = BELLY }
		)
		for _, s in { 1, -1 } do
			fin(
				tail,
				{ { 0, 2.0, -5.2 }, { 1.8 * s, 2.0, -6.4 }, { 1.4 * s, 2.0, -7.0 }, { 0.2 * s, 2.0, -6.2 } },
				0.3,
				TOP,
				BLUE,
				CYAN
			)
		end
		pet:seat(0, 3.8, 1.0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Manta Ray: a vast ray gliding through the air, its dark back patterned with glowing cyan chevrons and
-- spots, its belly pale, its great wings edged in light, curled lobes either side of its wide mouth, and a long
-- whip of a tail with a glowing tip.

Ocean.MantaRay = {
	name = "Manta Ray",
	skeleton = "Swimmer",
	gait = "Swim",
	hover = 6,
	scale = 1,
	draw = function(pet)
		local BACK = rgb(34, 44, 70)
		local BACK_LIGHT = rgb(54, 66, 100)
		local BELLY = rgb(226, 232, 240)
		local DARK = rgb(14, 18, 30)

		local body = pet:limb("Body", { 0, 1.0, 0 })
		block(body, W, { 0, 1.1, 0 }, { 4.4, 1.2, 6.4 }, BACK)
		block(body, W, { 0, 0.5, 0 }, { 4.0, 0.2, 6.0 }, BELLY)
		block(body, W, { 0, 1.75, -0.2 }, { 3.0, 0.2, 5.0 }, BACK_LIGHT)
		for k = 0, 2 do
			for _, s in { 1, -1 } do
				seg(
					body,
					W,
					{ 0, 1.88, 2.0 - k * 1.8 },
					{ 1.4 * s, 1.88, 1.0 - k * 1.8 },
					0.24,
					0.12,
					CYAN,
					NEON,
					{ 0, 1, 0 }
				)
			end
		end
		local head = pet:limb("Head", { 0, 1.0, 3.2 })
		block(head, W, { 0, 1.0, 3.8 }, { 3.6, 0.9, 1.4 }, BACK)
		block(head, W, { 0, 0.7, 4.5 }, { 2.4, 0.3, 0.2 }, DARK)
		for _, s in { 1, -1 } do
			block(head, W, { 1.7 * s, 1.2, 4.0 }, { 0.3, 0.3, 0.3 }, CYAN, NEON)
			Common.branch(
				head,
				{ { 1.6 * s, 1.0, 4.2 }, { 1.8 * s, 0.6, 5.4 }, { 1.4 * s, 0.2, 5.8 } },
				0.6,
				BACK,
				BACK_LIGHT
			)
		end
		pet:limbPair("LeftFin", "RightFin", { 2.0, 1.0, 0.6 }, function(wing)
			local points = {
				{ 2.0, 1.0, 0.6 },
				{ 4.6, 1.0, 3.2 },
				{ 8.4, 1.2, 1.8 },
				{ 11.0, 1.6, -0.6 },
				{ 7.4, 1.0, -2.8 },
				{ 2.0, 1.0, -3.0 },
			}
			fin(wing, points, 0.5, BACK, BACK_LIGHT, CYAN)
			for k = 0, 3 do
				local p = vlerp({ 3.0, 1.3, 0.2 }, { 9.0, 1.5, -0.4 }, k / 3)
				block(wing, W, p, { 0.5, 0.2, 0.5 }, CYAN, NEON, 0.785)
			end
			fin(
				wing,
				{ { 2.0, 0.7, 0.6 }, { 4.6, 0.7, 3.0 }, { 8.2, 0.9, 1.6 }, { 7.2, 0.7, -2.6 } },
				0.2,
				BELLY,
				BELLY
			)
		end)
		local tail = pet:limb("Tail", { 0, 1.0, -3.2 })
		chain(
			tail,
			W,
			{ { 0, 1.0, -3.2, 0.8, 0.6 }, { 0, 1.1, -7.0, 0.4, 0.3 }, { 0, 1.4, -11.0, 0.2, 0.2 } },
			{ color = BACK }
		)
		Kit.egg(tail, { 0, 1.4, -11.2 }, { 0.5, 0.5, 0.7 }, nil, CYAN, NEON)
		pet:seat(0, 2.4, -0.4)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Great Shark: a menacing great shark, slate grey over a white belly, scarred, a tall dorsal fin and great
-- pectoral fins, gill slits glowing cyan, a long tapering snout with narrow eyes glaring cyan, a gaping mouth under it
-- full of jagged teeth, and a tall tail fin.

Ocean.GreatShark = {
	name = "Great Shark",
	skeleton = "Swimmer",
	gait = "Swim",
	hover = 3,
	scale = 1,
	draw = function(pet)
		local GREY = rgb(96, 110, 124)
		local TOP = rgb(70, 82, 96)
		local BELLY = rgb(236, 238, 240)
		local DARK = rgb(20, 24, 30)
		local MOUTH = rgb(120, 40, 50)
		local TOOTH = rgb(250, 248, 240)
		local SCAR = rgb(160, 170, 180)

		local body = pet:limb("Body", { 0, 3.2, 0 })
		local trunk = chain(body, W, {
			{ 0, 3.2, 3.6, 3.0, 3.2 },
			{ 0, 3.4, 1.0, 3.8, 4.0 },
			{ 0, 3.2, -1.8, 3.4, 3.6 },
			{ 0, 3.0, -4.0, 2.4, 2.6 },
		}, { color = GREY, top = TOP, belly = BELLY })
		for _, s in { 1, -1 } do
			for g = 0, 2 do
				body:part(
					on(trunk[1], s * (trunk[1][3][1] * 0.5 + 0.02), 0.1, -0.4 + g * 0.5),
					{ 0.1, 1.0, 0.16 },
					trunk[1][2],
					CYAN,
					NEON
				)
			end
		end
		seg(body, W, { 1.88, 4.4, 0.4 }, { 1.88, 3.0, 1.6 }, 0.24, 0.24, SCAR, nil, { 1, 0, 0 })
		fin(body, { { 0, 5.2, 1.6 }, { 0, 5.2, -1.2 }, { 0, 8.6, -1.6 } }, 0.5, TOP, TOP, CYAN)
		-- The head: the body carried on into a long, tapering snout with a rounded tip, narrow eyes glaring cyan on
		-- its sides, and under it a gaping mouth, dark inside, rows of jagged teeth above and below.
		local head = pet:limb("Head", { 0, 3.2, 4.0 })
		chain(head, W, {
			{ 0, 3.2, 3.6, 3.0, 3.2 },
			{ 0, 3.35, 5.6, 2.7, 2.8 },
			{ 0, 3.4, 7.0, 2.0, 2.0 },
			{ 0, 3.35, 8.1, 0.9, 0.9 },
		}, { color = GREY, top = TOP, belly = BELLY })
		block(head, W, { 0, 3.32, 8.25 }, { 0.8, 0.7, 0.4 }, GREY)
		block(head, W, { 0, 2.2, 5.6 }, { 2.3, 0.6, 2.6 }, MOUTH)
		block(head, W, { 0, 1.75, 5.2 }, { 2.4, 0.5, 2.6 }, BELLY)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.22 * s, 3.75, 5.9 }, -0.25 * s, 0, 0, nil, 0.6), s, DARK, CYAN, 0.9, 0.3)
			block(head, W, { 0.4 * s, 2.75, 7.6 }, { 0.2, 0.12, 0.3 }, DARK)
			-- Teeth along each side of the mouth, above and below.
			for t = 0, 3 do
				local z = 4.7 + t * 0.5
				spike(head, W, { 1.17 * s, 2.55, z }, { 1.17 * s, 1.95, z + 0.05 }, 0.3, 0.2, { s, 0, 0 }, TOOTH)
				spike(head, W, { 1.22 * s, 1.95, z + 0.25 }, { 1.22 * s, 2.4, z + 0.2 }, 0.26, 0.2, { s, 0, 0 }, TOOTH)
			end
		end
		-- Teeth across the front of the mouth.
		for t = -2, 2 do
			local x = t * 0.42
			spike(head, W, { x, 2.55, 6.93 }, { x, 1.95, 6.98 }, 0.3, 0.2, { 0, 0, 1 }, TOOTH)
			spike(head, W, { x * 0.95, 1.95, 6.55 }, { x * 0.95, 2.4, 6.58 }, 0.26, 0.2, { 0, 0, 1 }, TOOTH)
		end
		pet:limbPair("LeftFin", "RightFin", { 1.6, 2.4, 2.4 }, function(f)
			fin(f, { { 1.6, 2.4, 2.4 }, { 4.2, 1.4, 1.2 }, { 4.6, 1.0, -0.2 }, { 1.8, 2.2, 0.8 } }, 0.4, TOP, GREY)
		end)
		local tail = pet:limb("Tail", { 0, 3.0, -4.2 })
		chain(
			tail,
			W,
			{ { 0, 3.0, -4.2, 2.0, 2.2 }, { 0, 3.0, -6.8, 1.0, 1.2 } },
			{ color = GREY, top = TOP, belly = BELLY }
		)
		fin(tail, {
			{ 0, 3.0, -6.6 },
			{ 0, 7.0, -8.6 },
			{ 0, 6.0, -9.2 },
			{ 0, 3.0, -7.6 },
			{ 0, 0.4, -8.6 },
			{ 0, 1.0, -7.2 },
		}, 0.4, TOP, GREY)
		pet:seat(0, 5.2, -1.7)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Narwhal: a grey-blue whale mottled with pale spots, a long spiral tusk wound with glowing light, a pale
-- belly, soft eyes, small flippers and wide flukes edged in light.

Ocean.Narwhal = {
	name = "Narwhal",
	skeleton = "Swimmer",
	gait = "Swim",
	hover = 4,
	scale = 1,
	draw = function(pet)
		local GREY = rgb(110, 126, 146)
		local TOP = rgb(84, 98, 120)
		local BELLY = rgb(226, 230, 236)
		local SPOT = rgb(190, 200, 214)
		local TUSK = rgb(240, 234, 216)
		local DARK = rgb(24, 30, 40)

		local body = pet:limb("Body", { 0, 2.6, 0 })
		local trunk = chain(body, W, {
			{ 0, 2.6, 4.0, 3.2, 3.2 },
			{ 0, 2.7, 1.0, 4.2, 4.0 },
			{ 0, 2.6, -2.2, 4.0, 3.8 },
			{ 0, 2.4, -5.0, 2.8, 2.6 },
		}, { color = GREY, top = TOP, belly = BELLY })
		for i, b in trunk do
			for k = 0, 4 do
				local n1, n2 = Kit.noise({ i, k, 1 }), Kit.noise({ k, i, 2 })
				body:part(
					on(b, (n1 - 0.5) * b[3][1] * 0.6, b[3][2] * 0.57 + 0.02, (n2 - 0.5) * b[3][3] * 0.8),
					{ 0.5, 0.1, 0.5 },
					b[2],
					SPOT
				)
			end
			-- Lights glowing in a row down each side, like the glow of the deep.
			for _, s in { 1, -1 } do
				for d = 0, 1 do
					body:part(
						on(b, s * (b[3][1] * 0.5 + 0.02), -b[3][2] * 0.15, (d - 0.5) * b[3][3] * 0.5),
						{ 0.14, 0.4, 0.4 },
						b[2],
						CYAN,
						NEON
					)
				end
			end
		end
		Common.scutes(body, trunk, TOP)
		local head = pet:limb("Head", { 0, 2.6, 4.2 })
		block(head, W, { 0, 2.7, 5.2 }, { 3.0, 2.8, 2.4 }, GREY)
		block(head, W, { 0, 4.15, 5.1 }, { 2.4, 0.2, 2.0 }, TOP)
		block(head, W, { 0, 1.5, 5.3 }, { 2.6, 0.5, 2.0 }, BELLY)
		for _, s in { 1, -1 } do
			Common.eye(head, frame({ 1.52 * s, 2.6, 5.6 }, -0.3 * s, 0, 0, nil, 0.4), s, DARK, DARK, DARK)
		end
		-- The tusk, wound with a spiral of light.
		local root, tip = { 0.4, 3.0, 6.3 }, { 0.6, 3.6, 16.6 }
		Kit.taper(head, root, tip, 0.7, 0.7, { 0, 1, 0 }, TUSK)
		for k = 0, 5 do
			local t = 0.08 + k * 0.14
			local p = vlerp(root, tip, t)
			local w = 0.72 * (1 - t) + 0.1
			seg(head, W, vadd(p, { 0, w * 0.4, -0.15 }), vadd(p, { 0, -w * 0.4, 0.25 }), w * 1.05, 0.18, CYAN, NEON)
		end
		pet:limbPair("LeftFin", "RightFin", { 1.6, 1.8, 2.6 }, function(f)
			fin(
				f,
				{ { 1.6, 1.8, 2.6 }, { 3.6, 1.2, 2.0 }, { 3.8, 1.0, 0.8 }, { 1.8, 1.6, 1.2 } },
				0.35,
				TOP,
				GREY,
				CYAN
			)
		end)
		local tail = pet:limb("Tail", { 0, 2.4, -5.4 })
		chain(
			tail,
			W,
			{ { 0, 2.4, -5.4, 2.2, 2.0 }, { 0, 2.4, -7.8, 1.0, 0.9 } },
			{ color = GREY, top = TOP, belly = BELLY }
		)
		for _, s in { 1, -1 } do
			fin(
				tail,
				{ { 0, 2.4, -7.6 }, { 2.6 * s, 2.4, -9.0 }, { 2.0 * s, 2.4, -9.8 }, { 0.2 * s, 2.4, -8.8 } },
				0.35,
				TOP,
				GREY,
				CYAN
			)
		end
		pet:light(CYAN, 2, 22)
		pet:particles("Bubbles", rgb(200, 240, 255), 14)
		pet:aura(rgb(90, 220, 255), rgb(220, 250, 255))
		pet:seat(0, 4.8, 0)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Hippocampus: a sea-horse of legend, a horse's head and chest in sea-green scales with a crest and mane of
-- glowing fins, webbed forelegs with fins for hooves, and behind, a long fish's tail curling up and round, scaled and
-- finned, edged in light, with pearls and strands of seaweed caught in its mane.

Ocean.Hippocampus = {
	name = "Hippocampus",
	skeleton = "Swimmer",
	gait = "Swim",
	hover = 3,
	scale = 1,
	draw = function(pet)
		local SCALE = rgb(60, 160, 150)
		local TOP = rgb(40, 120, 120)
		local BELLY = rgb(206, 236, 226)
		local FIN = rgb(80, 200, 220)
		local FIN_DARK = rgb(50, 140, 180)
		local WEED = rgb(70, 150, 70)
		local PEARL = rgb(250, 246, 240)
		local DARK = rgb(16, 36, 40)

		local body = pet:limb("Body", { 0, 6.4, 0 })
		local chest = chain(
			body,
			W,
			{ { 0, 7.0, 2.2, 3.0, 3.6 }, { 0, 6.6, 0.0, 3.2, 3.6 }, { 0, 6.2, -2.0, 3.0, 3.2 } },
			{
				color = SCALE,
				top = TOP,
				belly = BELLY,
				stripe = FIN,
			}
		)
		-- The neck, arched, maned in glowing fins with pearls and seaweed caught in them.
		local neck = chain(body, W, {
			{ 0, 11.6, 4.2, 1.6, 1.8 },
			{ 0, 10.2, 3.8, 2.0, 2.2 },
			{ 0, 8.6, 3.0, 2.6, 2.8 },
		}, { color = SCALE, top = TOP, belly = BELLY, dorsal = { 0, 0.5, -1 } })
		for i, b in neck do
			local axes, size = b[2], b[3]
			fin(body, {
				on(b, 0, size[2] * 0.45, -size[3] * 0.4),
				on(b, 0, size[2] * 0.45, size[3] * 0.5),
				vadd(
					on(b, 0, size[2] * 0.45, size[3] * 0.6),
					vadd(vscale(axes[2], size[2] * 0.9), vscale(axes[3], size[3] * 0.6))
				),
			}, 0.3, FIN, FIN_DARK, CYAN)
			if i == 2 then
				Kit.egg(body, on(b, 0.6, size[2] * 0.6, 0), { 0.5, 0.5, 0.5 }, nil, PEARL, NEON)
				Common.tendril(body, on(b, -0.5, size[2] * 0.4, 0), vscale(axes[1], -1), 2.0, 0.24, WEED, WEED, 3)
			end
		end
		local head = pet:limb("Head", { 0, 11.8, 4.4 })
		local H = frame({ 0, 12.2, 5.2 }, 0, -0.5, nil, nil, 0.6)
		block(head, H, { 0, 0.2, 0 }, { 2.8, 2.8, 3.0 }, SCALE)
		block(head, H, { 0, -0.4, 3.0 }, { 2.0, 2.0, 3.4 }, SCALE)
		block(head, H, { 0, 0.7, 2.8 }, { 1.6, 0.3, 3.2 }, TOP)
		block(head, H, { 0, -1.4, 2.8 }, { 1.8, 0.3, 3.0 }, BELLY)
		block(head, H, { 0, -0.5, 4.75 }, { 1.6, 1.4, 0.2 }, DARK)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.42 * s, 0.6, 0.8 }, -0.25 * s, 0, 0, H), s, DARK, CYAN, 1.0, 0.36)
			fin(
				head,
				{ place(H, { 1.2 * s, 1.4, -0.6 }), place(H, { 1.4 * s, 3.4, -1.6 }), place(H, { 2.8 * s, 2.0, -2.0 }) },
				0.24,
				FIN,
				FIN_DARK,
				CYAN
			)
		end
		fin(
			head,
			{ place(H, { 0, 1.4, 0.6 }), place(H, { 0, 1.4, -1.4 }), place(H, { 0, 4.0, -2.6 }) },
			0.3,
			FIN,
			FIN_DARK,
			CYAN
		)
		-- Webbed forelegs with fins for hooves.
		pet:limbPair("LeftFin", "RightFin", { 1.2, 6.0, 2.4 }, function(leg)
			local knee, hoof = { 1.4, 3.6, 3.6 }, { 1.4, 2.0, 2.6 }
			seg(leg, W, { 1.2, 6.0, 2.4 }, knee, 1.0, 1.0, SCALE, nil, nil, 0.4)
			seg(leg, W, knee, hoof, 0.8, 0.8, SCALE, nil, nil, 0.3)
			fin(leg, { hoof, { 2.4, 1.0, 3.6 }, { 1.4, 0.6, 3.8 }, { 0.4, 1.0, 3.6 } }, 0.24, FIN, FIN_DARK, CYAN)
		end)
		-- The fish's tail, curling up and round behind, finned along its back and edged in light.
		local tail = pet:limb("Tail", { 0, 6.0, -2.4 })
		local tailBlocks = chain(tail, W, {
			{ 0, 6.0, -2.4, 2.8, 3.0 },
			{ 0, 5.0, -5.6, 2.4, 2.6 },
			{ 0, 4.6, -9.0, 2.0, 2.2 },
			{ 0, 5.6, -12.2, 1.6, 1.8 },
			{ 0, 8.0, -14.4, 1.2, 1.4 },
			{ 0, 10.6, -14.4, 0.9, 1.0 },
			{ 0, 12.2, -12.6, 0.6, 0.7 },
		}, { color = SCALE, top = TOP, belly = BELLY, stripe = FIN })
		for i, b in tailBlocks do
			local axes, size = b[2], b[3]
			if i % 2 == 1 then
				fin(tail, {
					on(b, 0, size[2] * 0.45, -size[3] * 0.4),
					on(b, 0, size[2] * 0.45, size[3] * 0.4),
					vadd(on(b, 0, size[2] * 0.45, size[3] * 0.5), vadd(vscale(axes[2], 1.4), vscale(axes[3], 0.6))),
				}, 0.24, FIN, FIN_DARK, CYAN)
			end
			-- Lights down its sides, and side fins on its broadest lengths.
			for _, s in { 1, -1 } do
				for d = 0, 1 do
					tail:part(
						on(b, s * (size[1] * 0.5 + 0.02), 0, (d - 0.5) * size[3] * 0.5),
						{ 0.12, 0.3, 0.3 },
						axes,
						CYAN,
						NEON
					)
				end
				if i <= 3 then
					fin(tail, {
						on(b, s * size[1] * 0.4, -size[2] * 0.2, -size[3] * 0.3),
						on(b, s * size[1] * 0.4, -size[2] * 0.2, size[3] * 0.3),
						vadd(on(b, s * size[1] * 0.4, -size[2] * 0.3, size[3] * 0.4), vscale(axes[1], s * 1.6)),
					}, 0.2, FIN, FIN_DARK, CYAN)
				end
			end
		end
		Common.scutes(tail, tailBlocks, TOP)
		Common.scutes(body, chest, TOP)
		-- A crown of coral on its brow.
		for k = -1, 1 do
			local base = place(H, { k * 0.8, 1.6, 0.4 })
			Common.branch(
				head,
				{ base, vadd(base, { k * 0.4, 1.0, -0.2 }), vadd(base, { k * 0.7, 1.6, 0.2 }) },
				0.3,
				rgb(255, 120, 140),
				rgb(255, 170, 190)
			)
		end
		fin(
			tail,
			{ { 0, 12.2, -12.6 }, { 0, 14.2, -12.0 }, { 0, 13.6, -10.6 }, { 0, 12.4, -10.8 } },
			0.3,
			FIN,
			FIN_DARK,
			CYAN
		)
		pet:light(CYAN, 2.6, 28)
		pet:particles("Bubbles", rgb(200, 240, 255), 18)
		pet:aura(rgb(60, 220, 200), rgb(200, 250, 255))
		pet:seat(0, 8.8, -0.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Kraken: the colossal kraken, its towering mantle deep purple and red banded with glowing violet and
-- dotted with glowing spots, a ridge of fins down its back, one great eye glowing gold, a hooked beak, and eight thick
-- tentacles in segments, pale suckers along them and glowing curls at their tips: two raised in front, two sprawled to
-- the sides, two trailing behind and two rearing over its back, one hung with an anchor.

Ocean.Kraken = {
	name = "Kraken",
	skeleton = "Tentacled",
	gait = "Crawl",
	scale = 1,
	draw = function(pet)
		local PURPLE = rgb(110, 40, 90)
		local RED = rgb(160, 46, 70)
		local TOP = rgb(140, 60, 110)
		local SUCKER = rgb(246, 200, 210)
		local GLOW = rgb(200, 110, 255)
		local EYE = rgb(255, 196, 40)
		local DARK = rgb(30, 12, 26)
		local IRON = rgb(70, 66, 72)
		local GOLD = rgb(255, 194, 56)
		local style = { color = PURPLE, top = TOP, belly = SUCKER }

		local body = pet:limb("Body", { 0, 4.75, 0 })
		block(body, W, { 0, 5.4, 0 }, { 11.0, 6.0, 10.0 }, PURPLE)
		block(body, W, { 0, 8.5, 0 }, { 9.0, 0.4, 8.0 }, TOP)
		-- One great eye and the beak, at the front of the body under the mantle: a dark socket, a glowing gold eye
		-- with a deeper orange iris, a slit pupil and a glint, red lids above and below.
		block(body, W, { 0, 6.9, 4.85 }, { 5.0, 3.8, 0.8 }, DARK)
		block(body, W, { 0, 6.9, 5.15 }, { 4.2, 3.0, 0.4 }, EYE, NEON)
		block(body, W, { 0, 6.9, 5.3 }, { 2.6, 2.6, 0.3 }, rgb(255, 140, 30), NEON)
		block(body, W, { 0, 6.9, 5.45 }, { 0.7, 2.7, 0.2 }, DARK)
		block(body, W, { 0.9, 7.8, 5.5 }, { 0.45, 0.45, 0.2 }, rgb(255, 255, 255), NEON)
		block(body, W, { 0, 9.0, 5.1 }, { 5.6, 0.7, 1.0 }, RED)
		block(body, W, { 0, 4.95, 5.05 }, { 4.8, 0.4, 0.9 }, RED)
		spike(body, W, { 0, 3.85, 4.8 }, { 0, 2.6, 6.3 }, 1.5, 1.4, { 1, 0, 0 }, DARK)
		-- The mantle: towering, banded in glowing violet, glowing spots down it, fins down its back.
		local head = pet:limb("Head", { 0, 8.55, 0 })
		local mantle = chain(head, W, {
			{ 0, 27.0, -4.0, 4.0, 4.0 },
			{ 0, 23.0, -2.6, 8.0, 8.0 },
			{ 0, 18.0, -1.4, 10.4, 10.0 },
			{ 0, 13.0, -0.4, 11.0, 10.4 },
			{ 0, 8.6, 0.0, 10.0, 9.6 },
		}, {
			color = PURPLE,
			top = RED,
			belly = TOP,
			stripe = GLOW,
			stripes = 2,
			stripeLean = 0.2,
			dorsal = { 0, 0, -1 },
		})
		for i, b in mantle do
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				for d = 0, 1 do
					head:part(
						on(b, s * (size[1] * 0.5 + 0.02), (d - 0.5) * size[2] * 0.5, 0),
						{ 0.2, 0.8, 0.8 },
						axes,
						GLOW,
						NEON
					)
				end
			end
			if i < #mantle then
				fin(head, {
					on(b, 0, size[2] * 0.5, -size[3] * 0.3),
					on(b, 0, size[2] * 0.5, size[3] * 0.4),
					vadd(on(b, 0, size[2] * 0.5, size[3] * 0.2), vscale(axes[2], 2.4)),
				}, 0.5, RED, PURPLE, GLOW)
			end
		end
		Common.flame(head, { 0, 28.2, -4.4 }, { 0, -0.2, -1 }, { 0, 1, 0 }, 2.4, 2.0, 0.4, { GLOW, rgb(255, 200, 255) })

		-- The tentacles, along the routes the game's first kraken's took (so they curl and haul the way its
		-- animation moves them).
		local function curl(
			centre: Vec,
			plane: { number },
			from: number,
			turns: number,
			radius: { number },
			width: { number }
		): { { number } }
			return Kit.curl({
				centre = centre,
				plane = plane,
				from = from,
				turns = turns,
				radius = radius,
				width = width,
			})
		end
		local back = Kit.andThen(
			{ { 4, 4, -4, 2.97 }, { 7, 2.2, -7, 2.56 }, { 10, 1.6, -10, 2.03 }, { 12, 1.2, -13, 1.49 } },
			curl({ 12, 3.6, -13 }, { 3, 2 }, -math.pi / 2, -0.8, { 2.4, 1.1 }, { 1.49, 0.68 })
		)
		local tentacles = {
			{
				"Tentacle1",
				Kit.andThen({
					{ 3, 5, 4, 3.24 },
					{ 6, 4, 7.5, 2.97 },
					{ 9, 5, 9, 2.56 },
					{ 11.5, 8.5, 9.5, 2.16 },
					{ 12.5, 12.5, 9, 1.89 },
					{ 12.5, 16.5, 8.5, 1.62 },
				}, curl({ 15.5, 16.5, 8.5 }, { 1, 2 }, math.pi, -0.8, { 3, 1.2 }, { 1.62, 0.68 })),
			},
			{
				"Tentacle2",
				{
					{ -4, 5, 4, 3.24 },
					{ -7, 4, 7.5, 2.97 },
					{ -10, 5.5, 9, 2.56 },
					{ -12, 9, 9.5, 2.03 },
					{ -13, 12.5, 9.5, 1.69 },
					{ -14, 15, 9.5, 1.35 },
					{ -15.5, 16.5, 9.5, 1.08 },
					{ -16.5, 15.5, 9.5, 0.81 },
					{ -16, 14, 9.5, 0.68 },
				},
			},
			{
				"Tentacle3",
				Kit.andThen(
					{ { 5, 4, 0, 3.1 }, { 9, 2.2, 1, 2.7 }, { 13, 1.8, 1.5, 2.16 }, { 16.5, 1.3, 1.5, 1.62 } },
					curl({ 16.5, 4, 1.5 }, { 1, 2 }, -math.pi / 2, 0.8, { 2.7, 1.2 }, { 1.62, 0.68 })
				),
			},
			{
				"Tentacle4",
				Kit.andThen(
					{ { -6, 4, 0, 3.1 }, { -10, 2.2, 0, 2.7 }, { -14, 1.8, -0.5, 2.16 }, { -17.5, 1.3, -1, 1.62 } },
					curl({ -17.5, 3.8, -1 }, { 1, 2 }, -math.pi / 2, -0.85, { 2.5, 1.1 }, { 1.62, 0.68 })
				),
			},
			{ "Tentacle5", back },
			{ "Tentacle6", Kit.mirrorPoints(back) },
			{
				"Tentacle7",
				Kit.andThen({
					{ 3, 5, -6, 2.97 },
					{ 5, 6, -10, 2.56 },
					{ 8, 9, -12, 2.29 },
					{ 10, 14, -12, 2.03 },
					{ 11, 19, -11, 1.76 },
					{ 11, 24, -10, 1.49 },
				}, curl({ 14, 24, -10 }, { 1, 2 }, math.pi, -0.75, { 3, 1.2 }, { 1.49, 0.68 })),
			},
			{
				"Tentacle8",
				Kit.andThen({
					{ -4, 5, -6, 2.97 },
					{ -6, 6, -10, 2.56 },
					{ -9, 10, -12, 2.29 },
					{ -11, 15, -12, 2.03 },
					{ -12, 20, -11, 1.76 },
					{ -12, 25, -10, 1.49 },
				}, curl({ -12, 25, -13 }, { 3, 2 }, 0, 0.75, { 3, 1.2 }, { 1.49, 0.68 })),
			},
		}
		local S = 0.95
		for index, tentacle in tentacles do
			local route = tentacle[2]
			local links = {}
			for _, p in route do
				table.insert(links, { p[1] * S, p[2] * S, p[3] * S, p[4] * S * 1.9, p[4] * S * 1.9 })
			end
			local limb = pet:limb(tentacle[1], { links[1][1], links[1][2], links[1][3] })
			local blocks = chain(limb, W, links, style)
			for k, b in blocks do
				local axes, size = b[2], b[3]
				if k > #blocks - 4 then
					limb:part(b[1], { size[1] * 1.08, size[2] * 1.08, size[3] * 0.8 }, axes, GLOW, NEON)
				else
					for _, d in { -0.25, 0.25 } do
						limb:part(
							on(b, 0, -size[2] * 0.5 - 0.02, d * size[3]),
							{ size[1] * 0.42, 0.24, size[1] * 0.42 },
							axes,
							SUCKER
						)
					end
				end
			end
			-- An anchor of iron trimmed in gold hanging from the tentacle that rears up behind on the left.
			if index == 7 then
				local hang = vscale({ 10, 14, -12 }, S)
				seg(limb, W, hang, vadd(hang, { 0.4, -3.6, 0 }), 0.3, 0.3, IRON, nil, nil, 0.2)
				local foot = vadd(hang, { 0.4, -6.4, 0 })
				seg(limb, W, vadd(hang, { 0.4, -3.4, 0 }), foot, 0.6, 0.6, IRON, nil, nil, 0.2)
				seg(limb, W, vadd(foot, { -1.8, 1.0, 0 }), foot, 0.5, 0.5, IRON)
				seg(limb, W, foot, vadd(foot, { 1.8, 1.0, 0 }), 0.5, 0.5, IRON)
				seg(limb, W, vadd(hang, { -0.6, -4.2, 0 }), vadd(hang, { 1.4, -4.2, 0 }), 0.4, 0.4, GOLD)
			end
		end

		pet:light(GLOW, 3.6, 46)
		pet:particles("Bubbles", rgb(220, 190, 255), 24)
		pet:aura(rgb(170, 90, 255), rgb(255, 200, 120))
		pet:seat(0, 27.4, -3.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Leviathan: the colossal serpent of the deep, rearing its neck high: dark sea-blue scales over a pale
-- belly, rows of glowing cyan and sea-green lights down its sides, a crest of long glowing ribbon fins down its back, a
-- dragon's head with swept-back horns, a frill of finned spines, narrow glowing eyes and jaws full of teeth, great
-- finned forelimbs, a coil arching out of the water where a rider sits, and a tail ending in a great glowing fan.
-- To set it apart from the Lunar Dragon as a monster of the deep (decided 27 Nov 2026: the owner liked its design but
-- found it "too similar to the lunar dragon", and asked for more on it, not a new look): a glowing lure dangling on a
-- long stalk over its snout like an anglerfish's, glowing gill slits down its neck, a row of small glowing dots along
-- its belly, and barnacles, coral and strands of kelp grown over its coils. Its side lights were cyan and violet like
-- the Lunar Dragon's, and are cyan and sea green since (decided 28 Nov 2026).

Ocean.Leviathan = {
	name = "Leviathan",
	skeleton = "Serpent",
	gait = "Swim",
	scale = 1,
	draw = function(pet)
		local SCALE = rgb(30, 60, 100)
		local TOP = rgb(20, 42, 76)
		local BELLY = rgb(200, 220, 230)
		local FIN = rgb(40, 110, 160)
		local FIN_DARK = rgb(30, 80, 130)
		local HORN = rgb(210, 220, 230)
		local DARK = rgb(10, 20, 36)
		local TOOTH = rgb(246, 248, 250)
		local LURE = rgb(214, 255, 248)
		local DOT = rgb(150, 250, 255)
		local BARNACLE = rgb(206, 200, 182)
		local BARNACLE_DARK = rgb(56, 62, 70)
		local CORAL = rgb(255, 110, 130)
		local CORAL_TIP = rgb(255, 196, 120)
		local KELP = rgb(46, 120, 76)
		local KELP_DARK = rgb(30, 86, 56)
		local style = { color = SCALE, top = TOP, belly = BELLY }

		-- Down a stretch of its body: lights in rows along its sides, and long ribbon fins down its back, all the way
		-- along (the owner asked for no gap where a rider sits).
		local function deep(limb: Limb, blocks: { Common.ChainBlock }, seed: number)
			for i, b in blocks do
				local axes, size = b[2], b[3]
				for _, s in { 1, -1 } do
					for d = 0, 1 do
						limb:part(
							on(b, s * (size[1] * 0.5 + 0.02), -size[2] * 0.1, (d - 0.5) * size[3] * 0.5),
							{ 0.2, 0.7, 0.7 },
							axes,
							if (i + d + seed) % 2 == 0 then CYAN else SEA_GREEN,
							NEON
						)
					end
				end
				-- A row of small glowing dots along its belly, as deep-sea fish have.
				for _, s in { 1, -1 } do
					limb:part(on(b, s * size[1] * 0.28, -size[2] * 0.6 - 0.05, 0), { 0.7, 0.25, 0.7 }, axes, DOT, NEON)
				end
				fin(limb, {
					on(b, 0, size[2] * 0.48, -size[3] * 0.45),
					on(b, 0, size[2] * 0.48, size[3] * 0.45),
					vadd(
						on(b, 0, size[2] * 0.48, size[3] * 0.6),
						vadd(vscale(axes[2], size[2] * 1.0), vscale(axes[3], size[3] * 0.5))
					),
				}, 0.4, FIN, FIN_DARK, CYAN)
			end
		end

		-- Barnacles crusting a stretch of its body, along the upper side of a block, `dx` across it.
		local function barnacles(limb: Limb, b: Common.ChainBlock, dx: number, seed: number)
			local axes, size = b[2], b[3]
			for k = 0, 5 do
				local n = Kit.noise({ seed, k, 2.1 })
				local at = on(b, dx + (n - 0.5) * 2.0, size[2] * 0.4, (k - 2.5) * size[3] * 0.14)
				local big = 1.0 + 0.8 * n
				Kit.egg(limb, at, { big, big * 0.8, big }, axes, BARNACLE)
				Kit.egg(
					limb,
					vadd(at, vscale(axes[2], big * 0.32)),
					{ big * 0.4, big * 0.2, big * 0.4 },
					axes,
					BARNACLE_DARK
				)
			end
		end
		-- A tuft of branching coral growing from a block's upper side, `dx` across and `dz` along it.
		local function coral(limb: Limb, b: Common.ChainBlock, dx: number, dz: number, tall: number)
			local axes, size = b[2], b[3]
			local up = axes[2]
			local base = on(b, dx, size[2] * 0.45, dz)
			for k = -1, 1 do
				local out =
					vnorm(vadd(up, vadd(vscale(axes[1], k * 0.55), vscale(axes[3], if k == 0 then -0.3 else 0.25))))
				local mid = vadd(base, vscale(out, tall * 0.6))
				local tip = vadd(mid, vscale(vnorm(vadd(out, up)), tall * 0.45))
				seg(limb, W, base, mid, tall * 0.26, tall * 0.26, CORAL, nil, nil, tall * 0.1)
				seg(limb, W, mid, tip, tall * 0.2, tall * 0.2, CORAL, nil, nil, tall * 0.08)
				Kit.egg(limb, tip, { tall * 0.3, tall * 0.3, tall * 0.3 }, nil, CORAL_TIP)
			end
		end
		-- A strand of kelp caught on a block's side (`side` 1 or -1), trailing down and back.
		local function kelp(limb: Limb, b: Common.ChainBlock, side: number, long: number)
			local axes, size = b[2], b[3]
			local root = on(b, side * size[1] * 0.5, size[2] * 0.3, 0)
			local mid = vadd(root, vadd(vscale(axes[1], side * 0.5), { 0, -long * 0.5, 0 }))
			local tip = vadd(mid, vadd(vscale(axes[3], long * 0.3), { 0, -long * 0.4, 0 }))
			seg(limb, W, root, mid, 1.5, 0.35, KELP, nil, vscale(axes[1], side), 0.35)
			seg(limb, W, mid, tip, 1.2, 0.3, KELP_DARK, nil, vscale(axes[1], side), 0.3)
		end

		-- The neck, rearing high from the front of the body.
		local body = pet:limb("Body", { 0, 6.0, -3.0 })
		local neck = chain(body, W, {
			{ 0, 30.6, 8.6, 4.4, 4.6 },
			{ 0, 27.0, 8.8, 5.2, 5.4 },
			{ 0, 22.6, 7.6, 6.0, 6.2 },
			{ 0, 17.6, 5.0, 6.8, 7.0 },
			{ 0, 12.6, 2.0, 7.4, 7.6 },
			{ 0, 8.0, -0.8, 7.8, 8.0 },
			{ 0, 6.0, -3.0, 8.0, 8.0 },
		}, {
			color = SCALE,
			top = TOP,
			belly = BELLY,
			dorsal = { 0, 0.4, -1 },
		})
		deep(body, neck, 1)
		barnacles(body, neck[5], neck[5][3][1] * 0.28, 6)
		barnacles(body, neck[6], -neck[6][3][1] * 0.28, 7)
		-- Glowing gill slits down each side of its neck, below its head.
		do
			local b = neck[1]
			local axes, size = b[2], b[3]
			for _, side in { 1, -1 } do
				for k = -1, 1 do
					body:part(
						on(b, side * (size[1] * 0.5 + 0.05), size[2] * 0.2, k * size[3] * 0.22),
						{ 0.2, size[2] * 0.36, 0.3 },
						axes,
						CYAN,
						NEON
					)
				end
			end
		end
		-- The head: a dragon's head, swept-back horns, a frill of finned spines, narrow glowing eyes, jaws of teeth.
		local head = pet:limb("Head", { 0, 30.8, 8.8 })
		local H = frame({ 0, 32.0, 11.0 }, 0, -0.15, nil, nil, 1.4)
		block(head, H, { 0, 0.3, 0 }, { 4.6, 3.6, 4.4 }, SCALE)
		block(head, H, { 0, 2.2, -0.2 }, { 3.6, 0.4, 3.8 }, TOP)
		block(head, H, { 0, 0.2, 4.0 }, { 3.4, 2.4, 4.0 }, SCALE)
		block(head, H, { 0, 1.5, 3.8 }, { 2.6, 0.3, 3.6 }, TOP)
		block(head, H, { 0, -1.05, 3.6 }, { 3.2, 0.5, 4.4 }, DARK)
		block(head, H, { 0, -1.5, 1.8 }, { 2.6, 1.0, 2.6 }, CYAN, NEON)
		seg(head, H, { 0, -1.8, -0.4 }, { 0, -3.2, 5.4 }, 3.0, 1.0, SCALE)
		seg(head, H, { 0, -2.4, -0.2 }, { 0, -3.7, 5.0 }, 2.5, 0.4, BELLY)
		for _, s in { 1, -1 } do
			glare(head, frame({ 2.35 * s, 0.9, 1.2 }, -0.2 * s, 0, 0, H), s, DARK, CYAN, 1.6, 0.4)
			block(head, H, { 1.7 * s, 1.9, 1.4 }, { 1.6, 0.8, 3.0 }, TOP, nil, -0.2 * s, -0.3, -0.15 * s)
			for t = 0, 4 do
				local z = 2.0 + t * 0.9
				spike(head, H, { 1.45 * s, -1.1, z }, { 1.4 * s, -1.9, z + 0.1 }, 0.4, 0.34, { s, 0, 0 }, TOOTH)
				local f = (z + 0.4) / 5.8
				local y = -1.8 - 1.4 * f + 0.5
				spike(head, H, { 1.25 * s, y, z }, { 1.2 * s, y + 0.7, z - 0.1 }, 0.36, 0.3, { s, 0, 0 }, TOOTH)
			end
			Common.branch(head, {
				place(H, { 1.4 * s, 2.2, -1.0 }),
				place(H, { 2.0 * s, 3.4, -3.0 }),
				place(H, { 2.4 * s, 4.0, -5.4 }),
				place(H, { 2.2 * s, 5.2, -7.0 }),
			}, 1.2, HORN, CYAN, NEON)
			for f = 0, 2 do
				local root = place(H, { 2.1 * s, 0.2 - f * 0.8, -1.4 })
				local tip = place(H, { (4.0 + f * 0.3) * s, 1.4 - f * 1.4, -4.0 + f * 0.6 })
				fin(head, { root, tip, place(H, { 2.1 * s, -0.4 - f * 0.8, -3.0 }) }, 0.3, FIN, FIN_DARK, CYAN)
			end
		end
		-- The lure: a stalk arching up from its brow and over its snout, dangling a glowing bulb before its jaws.
		local stalk = {
			place(H, { 0, 2.3, 0.6 }),
			place(H, { 0, 4.2, 1.6 }),
			place(H, { 0, 5.2, 3.8 }),
			place(H, { 0, 4.8, 6.2 }),
			place(H, { 0, 3.5, 7.6 }),
		}
		for k = 1, #stalk - 1 do
			local wide = 0.8 - k * 0.1
			seg(
				head,
				W,
				stalk[k],
				stalk[k + 1],
				wide,
				wide,
				if k % 2 == 0 then FIN_DARK else SCALE,
				nil,
				nil,
				wide * 0.5
			)
		end
		local bulb = place(H, { 0, 2.6, 7.9 })
		Kit.egg(head, bulb, { 3.0, 3.4, 3.0 }, nil, LURE, NEON)
		Kit.egg(head, place(H, { 0, 3.45, 7.75 }), { 1.2, 0.6, 1.2 }, nil, FIN_DARK)
		-- Great finned forelimbs, rowing.
		pet:limbPair("LeftFin", "RightFin", { 3.6, 6.4, -1.6 }, function(f)
			local shoulder, elbow, wrist = { 3.6, 6.4, -1.6 }, { 7.0, 5.2, 0.6 }, { 9.6, 4.0, 0.0 }
			seg(f, W, shoulder, elbow, 2.0, 1.8, SCALE, nil, nil, 0.6)
			seg(f, W, elbow, wrist, 1.6, 1.4, SCALE, nil, nil, 0.5)
			fin(
				f,
				{ wrist, { 13.0, 3.6, 1.6 }, { 14.0, 3.2, -1.0 }, { 12.0, 3.4, -3.4 }, { 8.6, 4.0, -2.4 } },
				0.5,
				FIN,
				FIN_DARK,
				CYAN
			)
			for c = -1, 1 do
				Kit.taper(f, wrist, vadd(wrist, { 1.6, -0.6, c * 1.2 }), 0.5, 0.4, { 0, 1, 0 }, HORN)
			end
		end)
		-- The body, arching up out of the water (where a rider sits) and back down, swaying as it swims.
		local segment1 = pet:limb("Segment1", { 0, 6.0, -3.0 })
		local arch = chain(segment1, W, {
			{ 0, 6.0, -3.0, 8.0, 8.0 },
			{ 0, 11.0, -8.6, 7.8, 7.8 },
			{ 0, 14.6, -15.0, 7.6, 7.6 },
			{ 0, 11.6, -21.2, 7.2, 7.2 },
			{ 0, 6.0, -26.0, 6.8, 6.8 },
		}, style)
		deep(segment1, arch, 2)
		-- Grown over with barnacles and kelp (but not where its rider sits).
		barnacles(segment1, arch[1], -arch[1][3][1] * 0.28, 1)
		barnacles(segment1, arch[1], arch[1][3][1] * 0.28, 5)
		barnacles(segment1, arch[4], arch[4][3][1] * 0.28, 2)
		coral(segment1, arch[4], -arch[4][3][1] * 0.26, 0, 3.6)
		kelp(segment1, arch[1], -1, 9)
		kelp(segment1, arch[1], 1, 7)
		kelp(segment1, arch[4], 1, 8)
		local segment2 = pet:limb("Segment2", { 0, 6.0, -26.0 }, "Segment1")
		local trough = chain(segment2, W, {
			{ 0, 6.0, -26.0, 6.8, 6.8 },
			{ -2.0, 3.6, -31.4, 6.2, 6.2 },
			{ -3.0, 5.6, -37.0, 5.6, 5.6 },
			{ -2.0, 10.0, -42.0, 5.0, 5.0 },
		}, style)
		deep(segment2, trough, 3)
		coral(segment2, trough[1], trough[1][3][1] * 0.28, 0, 3.4)
		barnacles(segment2, trough[2], -trough[2][3][1] * 0.28, 3)
		barnacles(segment2, trough[3], trough[3][3][1] * 0.28, 4)
		kelp(segment2, trough[2], 1, 7)
		kelp(segment2, trough[3], -1, 6)
		Common.spines(segment2, trough, 0.5, HORN)
		local tail = pet:limb("Tail", { -2.0, 10.0, -42.0 }, "Segment2")
		local tailBlocks = chain(tail, W, {
			{ -2.0, 10.0, -42.0, 5.0, 5.0 },
			{ 0, 11.6, -48.0, 4.0, 4.0 },
			{ 2.0, 9.4, -54.0, 3.0, 3.0 },
			{ 3.0, 6.4, -59.0, 2.0, 2.0 },
		}, style)
		deep(tail, tailBlocks, 4)
		coral(tail, tailBlocks[1], -tailBlocks[1][3][1] * 0.25, 0, 2.6)
		local fan = { 3.0, 6.4, -59.0 }
		fin(
			tail,
			{ fan, { 3.4, 14.0, -64.0 }, { 3.6, 10.0, -67.0 }, { 3.6, 5.0, -68.0 }, { 3.4, 0.6, -64.0 } },
			0.6,
			FIN,
			FIN_DARK,
			CYAN
		)
		pet:light(CYAN, 4, 56)
		pet:particles("Bubbles", rgb(200, 240, 255), 26)
		pet:aura(rgb(60, 160, 255), rgb(60, 240, 140))
		pet:seat(0, 18.8, -15.0)
	end,
}

return Ocean
