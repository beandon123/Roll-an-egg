--!strict
-- Shelved pets, kept for later: no egg hatches them. They are drawn in the game's first, sculpted style (PetModels/Kit:
-- `newSculpt`, `ellipsoid`, `rod` and the rest), not the chunky style every pet in the game is now drawn in, so one
-- brought back would want redrawing in that style. Four Jungle candidates the owner did not pick (the Chameleon, Morpho
-- Queen, Silverback King and Titan Beetle; their eggs are shelved too) and the Eternal Phoenix.

local Kit = require(script.Parent.Kit)

type Color = Kit.Color
type Design = Kit.Design
type Limb = Kit.Limb
type Look = Kit.Look
type Sculpt = Kit.Sculpt
type Vec = Kit.Vec

local rgb = Kit.rgb
local look = Kit.look
local noise = Kit.noise
local ellipsoid = Kit.ellipsoid
local rod = Kit.rod
local newSculpt = Kit.newSculpt
local inUnits = Kit.inUnits
local sideOf = Kit.sideOf
local topOf = Kit.topOf
local vadd = Kit.vadd
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm
local shape = Kit.shape
local vsub = Kit.vsub
local vdot = Kit.vdot
local blade = Kit.blade
local taper = Kit.taper
local egg = Kit.egg
local feather = Kit.feather

local NEON = Kit.NEON
local SHINE = Kit.SHINE

local Shelved: { [string]: Design } = {}

-- An insect's leg through `points`, `widths` across each length, with a knobbly joint at every bend and a hooked
-- claw at the foot. `T` is the design's `inUnits`.
local function insectLeg(limb: Limb, T: any, points: { Vec }, widths: { number }, color: { number }, joint: { number })
	for i = 1, #points - 1 do
		if i == #points - 1 then
			T.taper(limb, points[i], points[i + 1], widths[i], widths[i], { 0, 1, 0 }, color)
		else
			T.blade(limb, points[i], points[i + 1], widths[i], widths[i], { 0, 1, 0 }, color)
			T.ball(limb, points[i + 1], widths[i] * 1.3, joint)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Chameleon (Rare, shelved): taller than a player, its colours shifting in bands from lime through teal to sunset
-- orange, a tall crest down its back, a helmet-shaped casque, turret eyes ringed in light, gripping two-toed feet, and
-- a long tail curled in a spiral.

Shelved.Chameleon = {
	name = "Chameleon",
	skeleton = "LowSlung",
	gait = "Crawl",
	scale = 0.34,
	draw = function(pet)
		local U = 1
		local T = inUnits(U)
		local GREEN = look(80, 196, 98)
		local GREEN_TOP = look(140, 226, 120)
		local GREEN_UNDER = look(44, 130, 70)
		local TEAL = look(46, 170, 186)
		local LIME = look(196, 226, 70)
		local ORANGE = look(250, 140, 52)
		local PINK = look(240, 100, 140)
		local STRIPE = look(250, 244, 220)
		local DARK = rgb(34, 96, 64)
		local IRIS = rgb(255, 214, 70)
		local RING = rgb(120, 255, 200)

		local tones = {
			[GREEN] = { top = GREEN_TOP, under = GREEN_UNDER },
			[TEAL] = { under = look(28, 120, 136) },
			[LIME] = { under = GREEN },
			[ORANGE] = { under = look(200, 100, 40) },
		}
		-- A panther chameleon's colours: green flanks crossed by broad bars that shift from orange at the front
		-- through pink to teal behind, a lime back, and a pale stripe low along each side.
		local LIPS = look(40, 70, 50)
		local function skin(p: Vec, _: any, n: Vec): Look?
			if n[2] < -0.55 then
				return STRIPE
			end
			if math.abs(p[2] - 8.4 + p[3] * 0.08) < 0.6 and math.abs(n[1]) > 0.5 then
				return STRIPE
			end
			if n[2] > 0.6 then
				return LIME
			end
			local bar = (p[3] + 0.4 * p[2] + 40) % 4.4
			if bar < 1.6 and math.abs(n[1]) > 0.3 then
				return if p[3] > 3 then ORANGE elseif p[3] > -3 then PINK else TEAL
			end
			return nil
		end

		-- A tall, narrow body, a crest of scales down its back.
		local body = newSculpt(U)
		body:add(ellipsoid({ 0, 10.6, 0 }, { 3.2, 5.4, 8 }), GREEN)
		body:add(ellipsoid({ 0, 12.6, 1 }, { 2.4, 4.4, 6 }), GREEN)
		body:coat(skin)
		body:bake(tones)
		-- The head: a long jaw and a tall helmet (casque) sweeping back.
		local head = newSculpt(U)
		head:add(ellipsoid({ 0, 12.4, 9.2 }, { 2.8, 3, 3.6 }), GREEN)
		head:add(rod({ { 0, 12, 10, 2.2 }, { 0, 11.4, 13.4, 1.3 } }), GREEN)
		head:add(rod({ { 0, 14, 9.6, 1.6 }, { 0, 16.6, 7, 1.1 }, { 0, 16.2, 5.4, 0.7 } }), GREEN)
		head:coat(function(p, open, n)
			if p[3] > 10.4 and math.abs(p[2] - 11.2 + (p[3] - 10.4) * 0.1) < 0.35 then
				return LIPS
			end
			return skin(p, open, n)
		end)
		head:bake(tones)

		-- Thin legs bent at the elbow, standing tall.
		local front, back = newSculpt(U), newSculpt(U)
		front:add(rod({ { 2.4, 9, 5, 1.4 }, { 4.2, 5.2, 6.6, 1.1 }, { 4.2, 1.6, 8, 0.9 } }), GREEN)
		back:add(rod({ { 2.4, 9, -5, 1.6 }, { 4.4, 5.6, -7.6, 1.1 }, { 4.2, 1.6, -6.4, 0.9 } }), GREEN)
		for _, s in { front, back } do
			s:coat(skin)
			s:bake(tones)
		end

		-- The tail runs back and down, then curls up in a spiral.
		local spine = Kit.andThen(
			{ { 0, 10, -7, 2 }, { 0, 8, -11, 1.5 }, { 0, 5.4, -13.4, 1.2 } },
			Kit.curl({
				centre = { 0, 5.4, -10.6 },
				plane = { 3, 2 },
				from = math.pi,
				turns = 1.1,
				radius = { 2.8, 0.8 },
				width = { 1.2, 0.5 },
			})
		)
		local tail = newSculpt(U)
		tail:add(rod(spine), GREEN)
		tail:coat(skin)
		tail:bake(tones)

		local frontMirror, backMirror = front:mirror(), back:mirror()
		local bodyLimb = pet:limb("Body", T.at({ 0, 10, 0 }))
		body:draw(bodyLimb, { head, front, frontMirror, back, backMirror, tail }, GREEN)
		-- A sawtooth crest of scales down the spine (leaving a gap where the rider sits).
		for _, z in { 6.4, 5, 3.6, -3, -4.6, -6 } do
			local y = topOf(body, z)
			T.taper(bodyLimb, { 0, y - 0.6, z + 0.5 }, { 0, y + 1.2, z - 0.3 }, 1, 0.5, { 1, 0, 0 }, DARK)
		end

		local headLimb = pet:limb("Head", T.at({ 0, 12, 7 }))
		head:draw(headLimb, { body }, GREEN)
		-- Turret eyes: cones of scaly skin, a ring of light, a gold eye with a pinpoint pupil, each looking its own way.
		for _, s in { 1, -1 } do
			local x = sideOf(head, 13, 9.8)
			local c = { (x + 0.2) * s, 13, 9.8 }
			T.ball(headLimb, c, { 2.2, 2.4, 2.4 }, GREEN.color)
			T.ball(headLimb, vadd(c, { 0.8 * s, 0, 0.3 }), { 1.2, 1.6, 1.6 }, RING, NEON)
			T.ball(headLimb, vadd(c, { 1 * s, 0, 0.4 }), { 1, 1.2, 1.2 }, IRIS)
			T.ball(headLimb, vadd(c, { 1.3 * s, 0, 0.5 }), { 0.5, 0.5, 0.5 }, rgb(20, 20, 20))
		end

		-- Two-toed gripping feet: a pair of toes forward, a pair back.
		local function grip(limb: Limb, foot: Vec)
			for _, dz in { 1.4, -1.2 } do
				T.taper(limb, foot, vadd(foot, { 0.4, -1.1, dz }), 1, 0.7, { 0, 1, 0 }, GREEN.color)
			end
		end
		pet:limbPair("FrontLeftLeg", "FrontRightLeg", T.at({ 2.4, 9, 5 }), function(limb)
			front:draw(limb, { body }, GREEN)
			grip(limb, { 4.2, 1.4, 8 })
		end)
		pet:limbPair("BackLeftLeg", "BackRightLeg", T.at({ 2.4, 9, -5 }), function(limb)
			back:draw(limb, { body }, GREEN)
			grip(limb, { 4.2, 1.4, -6.4 })
		end)
		tail:draw(pet:limb("Tail", T.at({ 0, 10, -7 })), { body }, GREEN)

		pet:seat(0, (topOf(body, 0.6) + 0.4) / U, 0.6 / U)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Morpho Queen (Mythic, shelved): a butterfly with wings spanning six players, brilliant iridescent blue edged in black
-- with white spots, glowing veins running out through them, a velvety dark body, great glossy eyes, a coiled proboscis,
-- and long clubbed antennae with glowing tips. She hovers on slow, deep wingbeats.

Shelved.MorphoQueen = {
	name = "Morpho Queen",
	skeleton = "Winged",
	gait = "Walk",
	scale = 0.42 * 1.6,
	draw = function(pet)
		-- Built in cells 1.6 design units across.
		local U = 1.6
		local T = inUnits(U)
		local VELVET = look(30, 34, 70)
		local VELVET_TOP = look(54, 62, 120)
		local VELVET_UNDER = look(16, 18, 40)
		local FUZZ = rgb(70, 90, 170)
		local BLACK = rgb(16, 18, 34)
		local BLUE = rgb(40, 130, 255)
		local SKY = rgb(120, 206, 255)
		local WHITE = rgb(246, 248, 255)
		local VEIN = rgb(130, 236, 255)
		local EYEBALL = rgb(24, 30, 60)
		local LEG = rgb(40, 44, 80)
		local UNDERSIDE = rgb(126, 92, 64)
		local EYESPOT = rgb(240, 196, 90)

		local tones = {
			[VELVET] = { top = VELVET_TOP, under = VELVET_UNDER },
		}
		-- A furry thorax and a long tapering abdomen behind it.
		local body = newSculpt(U)
		body:add(ellipsoid({ 0, 14, 2 }, { 3, 3, 3.8 }), VELVET)
		body:bake(tones)
		local head = newSculpt(U)
		head:add(ellipsoid({ 0, 15, 6.6 }, { 2.4, 2.4, 2.2 }), VELVET)
		head:bake(tones)
		local tail = newSculpt(U)
		tail:add(rod({ { 0, 13.6, -1, 2.6 }, { 0, 12.8, -7, 2 }, { 0, 12, -12, 1 } }), VELVET)
		local BAND = look(60, 80, 160)
		tail:coat(function(p, _, n)
			if (p[3] + 40) % 2 < 0.6 and n[2] > -0.3 then
				return BAND
			end
			return nil
		end)
		tail:bake(tones)

		local bodyLimb = pet:limb("Body", T.at({ 0, 14, 0 }))
		body:draw(bodyLimb, { head, tail }, VELVET)
		Kit.fur(
			bodyLimb,
			T,
			body,
			function(p: Vec, n: Vec): boolean
				return n[2] > -0.2 and noise(p) < 0.35
			end,
			1.4,
			0.7,
			{ 0, 0.2, -0.6 },
			function(): { number }
				return FUZZ
			end
		)

		local headLimb = pet:limb("Head", T.at({ 0, 14.6, 5 }))
		head:draw(headLimb, { body }, VELVET)
		for _, s in { 1, -1 } do
			-- Great glossy compound eyes.
			T.ball(headLimb, { 1.9 * s, 15.6, 7.2 }, { 2.4, 2.6, 2.6 }, EYEBALL)
			T.ball(headLimb, { 2.4 * s, 16.4, 7.8 }, { 0.7, 0.7, 0.7 }, SHINE)
			-- Long antennae ending in glowing clubs.
			local base = { 0.8 * s, 16.8, 7.4 }
			local a1, a2 = { 2.4 * s, 22, 10 }, { 4.4 * s, 26, 11 }
			T.blade(headLimb, base, a1, 0.5, 0.5, { 0, 0, 1 }, BLACK)
			T.blade(headLimb, a1, a2, 0.45, 0.45, { 0, 0, 1 }, BLACK)
			T.ball(headLimb, a2, { 1.2, 1.6, 1.2 }, VEIN, NEON)
		end
		-- The proboscis, coiled up under the head.
		local coil = Kit.curl({
			centre = { 0, 12.6, 8.4 },
			plane = { 3, 2 },
			from = math.pi / 2,
			turns = -1.4,
			radius = { 1.4, 0.4 },
			width = { 0.3, 0.2 },
		})
		for k = 1, #coil - 1 do
			T.blade(headLimb, coil[k], coil[k + 1], 0.4, 0.4, { 1, 0, 0 }, rgb(200, 120, 60))
		end

		-- Six thin legs, three each side, down to the ground.
		pet:limbPair("LeftLeg", "RightLeg", T.at({ 1.6, 12.6, 2 }), function(limb)
			for _, dz in { 2.4, 0, -2.4 } do
				local hip = { 1.6, 12.4, 2 + dz * 0.4 }
				local knee = { 5, 12.4, 2 + dz * 1.6 }
				local foot = { 6.4, 0, 2 + dz * 2.2 }
				T.blade(limb, hip, knee, 0.6, 0.6, { 0, 1, 0 }, LEG)
				T.ball(limb, knee, 0.8, LEG)
				T.taper(limb, knee, foot, 0.55, 0.55, { 0, 1, 0 }, LEG)
			end
		end)
		tail:draw(pet:limb("Tail", T.at({ 0, 13.6, -1 })), { body }, VELVET)

		-- The wings: a forewing and a hindwing, each a fan from the body out to its scalloped edge. Black border
		-- with white spots; inside it, brilliant blue, paler towards the body; glowing veins running out.
		local function fan(limb: Limb, root: Vec, edge: { Vec }, fraction: number, lift: number, color: { number })
			for k = 1, #edge - 1 do
				local a = vadd(vlerp(root, edge[k], fraction), { 0, lift, 0 })
				local b = vadd(vlerp(root, edge[k + 1], fraction), { 0, lift, 0 })
				T.triangle(limb, vadd(root, { 0, lift, 0 }), a, b, 0.4, color)
			end
		end
		pet:limbPair("LeftWing", "RightWing", T.at({ 2.4, 14.6, 2 }), function(wing)
			local foreRoot = { 2.4, 14.8, 3.4 }
			local fore = {
				{ 6, 17, 9 },
				{ 14, 21, 12 },
				{ 24, 25, 11 },
				{ 32, 27.6, 6 },
				{ 35, 27, 0 },
				{ 32, 24.6, -5 },
				{ 22, 19.6, -5 },
				{ 10, 16, -2 },
			}
			local hindRoot = { 2.4, 14, -0.4 }
			local hind = {
				{ 10, 16, -2 },
				{ 22, 18.4, -6 },
				{ 26, 17.6, -12 },
				{ 22, 15.4, -18 },
				{ 13, 13.4, -19 },
				{ 5, 13.2, -11 },
			}
			for _, part in { { foreRoot, fore }, { hindRoot, hind } } do
				local root, edge = part[1], part[2]
				-- Underneath: dusky brown with a row of eyespots.
				fan(wing, root, edge, 0.92, -0.3, UNDERSIDE)
				for k = 2, #edge - 1, 2 do
					local spot = vadd(vlerp(root, edge[k], 0.62), { 0, -0.6, 0 })
					T.ball(wing, spot, { 2.4, 0.4, 2.4 }, EYESPOT)
					T.ball(wing, vadd(spot, { 0, -0.1, 0 }), { 1.2, 0.4, 1.2 }, BLACK)
				end
				fan(wing, root, edge, 1, 0, BLACK)
				fan(wing, root, edge, 0.84, 0.3, BLUE)
				fan(wing, root, edge, 0.42, 0.55, SKY)
				-- White spots in the black border.
				for k = 2, #edge - 1, 2 do
					T.ball(wing, vadd(vlerp(root, edge[k], 0.93), { 0, 0.35, 0 }), { 1.4, 0.4, 1.4 }, WHITE)
				end
				-- Glowing veins from the root out towards the edge.
				for k = 1, #edge, 2 do
					T.blade(
						wing,
						vadd(root, { 0, 0.8, 0 }),
						vadd(vlerp(root, edge[k], 0.82), { 0, 0.8, 0 }),
						0.35,
						0.3,
						{ 0, 1, 0 },
						VEIN,
						NEON
					)
				end
			end
		end)

		pet:light(VEIN, 2.6, 26)
		pet:particles("Sparkles", rgb(170, 230, 255), 14)
		pet:aura(rgb(70, 160, 255), rgb(190, 240, 255))
		pet:seat(0, (topOf(body, 1) + 0.4) / U, 1 / U)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Silverback King (Secret, shelved): a colossal gorilla, six times a player's height: near-black fur with a silver
-- saddle down its broad back, a dark bare chest and face under a heavy brow and tall crest, glowing jade war paint, a
-- crown of gold set with glowing jade and ringed with leaves and orchids, gold bands on its huge arms, and great
-- knuckled fists. Its knees and elbows bend as it walks.

Shelved.SilverbackKing = {
	name = "Silverback King",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 0.42 * 2.4,
	draw = function(pet)
		-- Built in cells 2.4 design units across (about a stud each, at its size).
		local U = 2.4
		local T = inUnits(U)
		local FUR = look(52, 48, 58)
		local FUR_TOP = look(98, 94, 108)
		local FUR_UNDER = look(28, 26, 32)
		local SILVER = look(184, 186, 196)
		local SILVER_TOP = look(222, 224, 232)
		local SKIN = look(104, 92, 100)
		local SKIN_TOP = look(136, 124, 132)
		local WARPAINT = look(100, 255, 170, NEON)
		local CHESTPAINT = look(90, 210, 150)
		local MOUTH = look(30, 20, 24)
		local GOLD = rgb(246, 196, 62)
		local GOLD_DARK = rgb(196, 140, 40)
		local JADE = rgb(100, 255, 170)
		local LEAF = rgb(70, 160, 70)
		local ORCHID = rgb(250, 140, 210)
		local HAIR = rgb(26, 24, 30)
		local NAIL = rgb(40, 36, 36)

		local tones = {
			[FUR] = { top = FUR_TOP, under = FUR_UNDER },
			[SILVER] = { top = SILVER_TOP, under = FUR },
			[SKIN] = { top = SKIN_TOP },
		}
		-- The silver saddle over the back and hips.
		local function coat(p: Vec, _: any, n: Vec): Look?
			if n[3] < -0.2 and p[2] > 24 and p[2] < 52 and math.abs(p[1]) < 12 then
				return SILVER
			end
			return nil
		end

		-- A huge barrel of a chest and shoulders, a hunched back, narrower hips.
		local body = newSculpt(U)
		body:add(ellipsoid({ 0, 44, 4 }, { 16, 14, 12 }), FUR)
		body:add(ellipsoid({ 0, 50, -3 }, { 14, 10, 10 }), FUR)
		body:add(ellipsoid({ 0, 33, 2 }, { 12, 11, 10 }), FUR)
		body:add(ellipsoid({ 0, 26, 0 }, { 11, 7, 9 }), FUR)
		body:coat(function(p, open, n)
			-- The bare chest.
			if n[3] > 0.5 and p[2] > 36 and p[2] < 50 and math.abs(p[1]) < 11 then
				local mark = math.abs(math.abs(p[1]) - 5.6) < 0.9 and p[2] > 41 and p[2] < 47
				return if mark then CHESTPAINT else SKIN
			end
			return coat(p, open, n)
		end)
		body:bake(tones)

		-- The head: a tall crest, a heavy brow, a broad muzzle; the face bare and dark, war paint on the cheeks.
		local head = newSculpt(U)
		head:add(ellipsoid({ 0, 60, 9 }, { 7, 8, 7 }), FUR)
		head:add(ellipsoid({ 0, 66, 5 }, { 3, 5, 5 }), FUR)
		head:add(ellipsoid({ 0, 62.4, 14.4 }, { 6.6, 1.8, 2.4 }), SKIN)
		head:add(ellipsoid({ 0, 56, 14.6 }, { 5, 4, 3.6 }), SKIN)
		head:coat(function(p, _, n)
			if n[3] > 0.3 and p[2] < 63 and p[2] > 51 and math.abs(p[1]) < 6 then
				if math.abs(p[2] - 54.4) < 0.5 and math.abs(p[1]) < 3 then
					return MOUTH
				end
				if math.abs(math.abs(p[1]) - 4.4) < 0.8 and p[2] > 56 and p[2] < 60 then
					return WARPAINT
				end
				return SKIN
			end
			return nil
		end)
		head:bake(tones)

		-- Arms: huge upper arms, forearms thicker still, knuckled fists; legs short and thick.
		local arm, forearm = newSculpt(U), newSculpt(U)
		arm:add(ellipsoid({ 15, 50, 4 }, { 7, 7, 7 }), FUR)
		arm:add(rod({ { 16, 46, 5, 6.2 }, { 20, 34, 8, 5.2 } }), FUR)
		forearm:add(rod({ { 20, 34, 8, 5.4 }, { 21.4, 22, 11, 6 }, { 21.6, 14, 12, 5 } }), FUR)
		forearm:add(ellipsoid({ 21.6, 9, 13 }, { 5.4, 5, 5.6 }), SKIN)
		local leg, shin = newSculpt(U), newSculpt(U)
		leg:add(rod({ { 7, 26, 0, 7 }, { 9, 15, 2, 6 } }), FUR)
		shin:add(rod({ { 9, 15, 2, 5.8 }, { 9.4, 5, 1, 5 } }), FUR)
		shin:add(ellipsoid({ 9.6, 2.6, 4.4 }, { 5.4, 2.6, 7.4 }), SKIN)
		for _, s in { arm, forearm, leg, shin } do
			s:coat(coat)
			s:bake(tones)
		end

		local armMirror, legMirror = arm:mirror(), leg:mirror()
		local bodyLimb = pet:limb("Body", T.at({ 0, 26, 0 }))
		body:draw(bodyLimb, { head, arm, armMirror, leg, legMirror }, FUR)
		-- Shaggy tufts over its shoulders and back.
		Kit.fur(
			bodyLimb,
			T,
			body,
			function(p: Vec, n: Vec): boolean
				return n[2] > 0.2 and n[3] < 0.4 and p[2] > 48 and noise(p) < 0.3
			end,
			3,
			1.6,
			{ 0, -0.3, -0.6 },
			function(): { number }
				return HAIR
			end
		)
		-- A jade pendant on a gold chain across its chest.
		for k = 0, 6 do
			local a = math.rad(200 + k * 23.3)
			T.ball(bodyLimb, { math.cos(a) * 8, 50 + math.sin(a) * 6, 15.6 - math.abs(math.cos(a)) * 1.6 }, 1.2, GOLD)
		end
		T.ball(bodyLimb, { 0, 43.4, 16.4 }, { 3, 3.6, 1.6 }, GOLD_DARK)
		T.ball(bodyLimb, { 0, 43.4, 17 }, { 2, 2.6, 1.2 }, JADE, NEON)

		local headLimb = pet:limb("Head", T.at({ 0, 54, 8 }))
		head:draw(headLimb, { body }, FUR)
		Kit.glossyEye(headLimb, T, head, 60.4, 14, 1.6, rgb(40, 30, 26), rgb(120, 70, 30), nil, rgb(20, 14, 10))
		for _, s in { 1, -1 } do
			T.ball(headLimb, { 1.4 * s, 56.6, 18.2 }, { 1.2, 0.9, 0.6 }, MOUTH.color)
		end
		-- The crown: a ring of gold round the crest, points rising from it, a glowing jade gem in each, leaves and
		-- orchids woven between them.
		local ring = 8
		for k = 0, ring - 1 do
			local a = k / ring * math.pi * 2
			local c = { math.sin(a) * 6.4, 66, 6 + math.cos(a) * 6 }
			local nxt = { math.sin(a + math.pi * 2 / ring) * 6.4, 66, 6 + math.cos(a + math.pi * 2 / ring) * 6 }
			T.blade(headLimb, c, nxt, 2, 1.4, { 0, 1, 0 }, GOLD)
			T.taper(
				headLimb,
				vadd(c, { 0, 0.6, 0 }),
				vadd(c, { 0, 6.4, 0 }),
				1.8,
				0.8,
				vnorm({ c[1], 0, c[3] - 6 }),
				GOLD
			)
			T.ball(headLimb, vadd(c, { 0, 1.6, 0 }), 1.1, JADE, NEON)
			local mid = vlerp(c, nxt, 0.5)
			T.taper(
				headLimb,
				mid,
				vadd(mid, { math.sin(a) * 1.6, 2.6, math.cos(a) * 1.6 }),
				1.6,
				0.3,
				{ 0, 1, 0 },
				LEAF
			)
			if k % 2 == 0 then
				T.ball(headLimb, vadd(mid, { 0, 1.4, 0 }), { 1.4, 0.9, 1.4 }, ORCHID)
			end
		end

		-- Gold bands on the upper arms, each set with a glowing jade gem; knuckles and nails on the fists.
		pet:limbPair("LeftArm", "RightArm", T.at({ 15, 50, 4 }), function(limb)
			arm:draw(limb, { body, forearm }, FUR)
			for _, t in { 0.35, 0.55 } do
				local c = vlerp({ 16, 46, 5 }, { 20, 34, 8 }, t)
				for k = 0, 7 do
					local a = k / 8 * math.pi * 2
					T.ball(limb, vadd(c, { math.cos(a) * 5.8, 0, math.sin(a) * 5.8 }), { 1.6, 1.4, 1.6 }, GOLD)
				end
			end
			T.ball(limb, vadd(vlerp({ 16, 46, 5 }, { 20, 34, 8 }, 0.45), { 5.4, 0, 1 }), { 1, 1.6, 1.6 }, JADE, NEON)
		end)
		pet:limbPair("LeftForearm", "RightForearm", T.at({ 20, 34, 8 }), function(limb)
			forearm:draw(limb, { arm }, FUR)
			for _, dx in { -2.4, -0.8, 0.8, 2.4 } do
				T.ball(limb, { 21.6 + dx, 7, 17.4 }, { 1.6, 1.8, 1.4 }, SKIN_TOP.color)
				T.ball(limb, { 21.6 + dx, 6, 18 }, { 1, 0.6, 0.6 }, NAIL)
			end
		end, "LeftArm")
		pet:limbPair("LeftLeg", "RightLeg", T.at({ 7, 26, 0 }), function(limb)
			leg:draw(limb, { body, shin }, FUR)
		end)
		pet:limbPair("LeftShin", "RightShin", T.at({ 9, 15, 2 }), function(limb)
			shin:draw(limb, { leg }, FUR)
			for _, dx in { -2.8, -0.9, 0.9, 2.8 } do
				T.ball(limb, { 9.6 + dx, 1.4, 10 }, { 1.8, 1.6, 1.8 }, SKIN_TOP.color)
			end
		end, "LeftLeg")

		pet:light(JADE, 3.4, 40)
		pet:particles("Fireflies", rgb(160, 255, 190), 16)
		pet:aura(rgb(80, 240, 160), rgb(250, 220, 120))
		pet:seat(0, (topOf(body, -4) + 0.4) / U, -4 / U)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Titan Beetle (Secret, shelved): a colossal beetle, longer than eight players, carrying a ruined jungle temple on its
-- back: glossy bronze wing cases, a dark saw-edged shield, huge curved mandibles lined with teeth, glowing amber eyes,
-- and on its back a stepped pyramid of mossy stone with a glowing jade doorway, vines trailing down, braziers of green
-- fire at its corners, and a glowing jade gem at its peak.

Shelved.TitanBeetle = {
	name = "Titan Beetle",
	skeleton = "ManyLegged",
	gait = "Stomp",
	scale = 0.5 * 2.4,
	draw = function(pet)
		-- Built in cells 2.4 design units across (well over a stud each, at its size).
		local U = 2.4
		local T = inUnits(U)
		local BRONZE = look(126, 80, 42)
		local BRONZE_TOP = look(176, 120, 66)
		local BRONZE_UNDER = look(70, 42, 22)
		local RIDGE = look(92, 56, 30)
		local DARK = look(46, 32, 24)
		local DARK_TOP = look(84, 62, 46)
		local STONE = rgb(150, 150, 130)
		local STONE_DARK = rgb(112, 114, 98)
		local MOSS = rgb(86, 152, 64)
		local VINE = rgb(52, 120, 54)
		local JADE = rgb(100, 255, 170)
		local AMBER = rgb(255, 170, 40)
		local TOOTH = rgb(236, 220, 190)
		local JOINT = rgb(60, 40, 28)
		local FIRE = rgb(80, 255, 140)
		local FIRE_HOT = rgb(210, 255, 220)

		local tones = {
			[BRONZE] = { top = BRONZE_TOP, under = BRONZE_UNDER },
			[DARK] = { top = DARK_TOP, under = BRONZE_UNDER },
		}
		-- Ridges along the wing cases, split down the middle.
		local function shell(p: Vec, _: any, n: Vec): Look?
			if n[2] < -0.4 then
				return DARK
			end
			if math.abs(p[1]) < 1.2 and n[2] > 0.3 then
				return DARK
			end
			if math.abs(p[1]) % 5 < 1 and n[2] > 0 then
				return RIDGE
			end
			return nil
		end

		local body = newSculpt(U)
		body:add(ellipsoid({ 0, 16, -12 }, { 16, 9, 24 }), BRONZE)
		body:coat(shell)
		body:add(ellipsoid({ 0, 17, 15 }, { 14, 8, 7.4 }), DARK)
		body:bake(tones)
		local head = newSculpt(U)
		head:add(ellipsoid({ 0, 13, 24 }, { 8, 5.6, 5.4 }), DARK)
		head:bake(tones)
		local tail = newSculpt(U)
		tail:add(ellipsoid({ 0, 12, -35 }, { 9, 4.6, 3.4 }), DARK)
		tail:bake(tones)

		local bodyLimb = pet:limb("Body", T.at({ 0, 16, 0 }))
		body:draw(bodyLimb, { head, tail }, DARK)
		-- Saw teeth along both sides of the shield.
		for _, s in { 1, -1 } do
			for k = 0, 3 do
				local z = 10 + k * 3.4
				local root = { (sideOf(body, 17, z) - 1) * s, 17, z }
				T.taper(bodyLimb, root, vadd(root, { 3 * s, 0.4, 1 }), 1.8, 1.2, { 0, 1, 0 }, DARK.color)
			end
		end

		-- The temple: two stepped platforms on its back, a stepped tower behind, moss on every ledge, vines down the
		-- sides, a glowing jade doorway, green fire in braziers at the corners, a jade gem at the peak.
		local function slab(
			limb: Limb,
			x: number,
			y0: number,
			y1: number,
			z: number,
			width: number,
			depth: number,
			color: { number }
		)
			T.blade(limb, { x, y0, z }, { x, y1, z }, width, depth, { 0, 0, 1 }, color)
		end
		local deck = topOf(body, -12) - 2
		slab(bodyLimb, 0, deck, deck + 4, -12, 24, 30, STONE_DARK)
		slab(bodyLimb, 0, deck + 4, deck + 4.6, -12, 25, 31, MOSS)
		slab(bodyLimb, 0, deck + 4, deck + 8, -14, 18, 22, STONE)
		slab(bodyLimb, 0, deck + 8, deck + 8.6, -14, 19, 23, MOSS)
		local tower = { { 14, 6 }, { 11, 5 }, { 8, 5 }, { 5.6, 4 } }
		local y = deck + 8
		for i, tier in tower do
			-- (Each tier sinks a little into the one below, so they hold together.)
			slab(bodyLimb, 0, y - 1, y + tier[2], -18, tier[1], tier[1], if i % 2 == 0 then STONE else STONE_DARK)
			slab(bodyLimb, 0, y + tier[2], y + tier[2] + 0.5, -18, tier[1] + 1, tier[1] + 1, MOSS)
			y += tier[2]
		end
		-- The doorway into the tower, glowing.
		T.blade(bodyLimb, { 0, deck + 8.4, -18 + 7.2 }, { 0, deck + 14, -18 + 7.2 }, 4, 0.8, { 0, 0, 1 }, JADE, NEON)
		-- The peak: a shrine roof and a glowing gem.
		T.ball(bodyLimb, { 0, y + 1.6, -18 }, 3.6, JADE, NEON)
		T.taper(bodyLimb, { 0, y + 2.6, -18 }, { 0, y + 6.6, -18 }, 2, 2, { 1, 0, 0 }, AMBER)
		-- Braziers of green fire at the front corners of the upper platform.
		for _, s in { 1, -1 } do
			local brazier = { 7.4 * s, deck + 8.6, -5 }
			slab(bodyLimb, brazier[1], brazier[2] - 1.4, brazier[2] + 2, brazier[3], 2.4, 2.4, STONE_DARK)
			bodyLimb:fire(T.at({ brazier[1], brazier[2] + 3.4, brazier[3] }), 4, FIRE, FIRE_HOT)
			-- Vines hanging over the sides of the platforms.
			for _, z in { -24, -16, -6 } do
				local top = { 12.4 * s, deck + 4.4, z }
				T.blade(bodyLimb, top, vadd(top, { 0.6 * s, -6, 0 }), 0.6, 0.6, { 1, 0, 0 }, VINE)
				T.taper(
					bodyLimb,
					vadd(top, { 0.6 * s, -6, 0 }),
					vadd(top, { 0.4 * s, -9, 0 }),
					0.6,
					0.6,
					{ 1, 0, 0 },
					VINE
				)
			end
		end

		local headLimb = pet:limb("Head", T.at({ 0, 13, 20 }))
		head:draw(headLimb, { body }, DARK)
		for _, s in { 1, -1 } do
			T.ball(headLimb, { 6 * s, 14.6, 26 }, { 2.6, 2.4, 2.6 }, AMBER, NEON)
			-- The great mandibles: curving forward and in, a row of teeth along the inside.
			local jaw = { { 4.6 * s, 12, 27.6 }, { 9 * s, 12.4, 34 }, { 8 * s, 12.6, 40 }, { 3.6 * s, 12.6, 44 } }
			T.branch(headLimb, jaw, 3.6, { 0, 1, 0 }, DARK_TOP.color)
			for k = 1, 3 do
				local q = vlerp(jaw[2], jaw[3], k / 4)
				T.taper(headLimb, q, vadd(q, { -2.2 * s, 0, 0.4 }), 1, 0.8, { 0, 1, 0 }, TOOTH)
			end
			-- Antennae sweeping back.
			T.branch(headLimb, { { 6 * s, 16, 27 }, { 10 * s, 21, 28 }, { 14 * s, 24, 24 } }, 1, { 0, 0, 1 }, JOINT)
		end

		local function legs(left: string, right: string, z: number, dz: number)
			pet:limbPair(left, right, T.at({ 10, 12, z }), function(limb)
				insectLeg(limb, T, {
					{ 10, 12, z },
					{ 21, 20, z + dz },
					{ 26, 6, z + dz * 1.5 },
					{ 27, 0, z + dz * 1.8 },
				}, { 3.4, 2.8, 2 }, DARK.color, JOINT)
				-- Spines along the shin.
				for k = 1, 3 do
					local q = vlerp({ 21, 20, z + dz }, { 26, 6, z + dz * 1.5 }, k / 4)
					T.taper(limb, q, vadd(q, { 2, 0.6, 0 }), 1, 1, { 0, 1, 0 }, BRONZE.color)
				end
			end)
		end
		legs("FrontLeftLeg", "FrontRightLeg", 10, 5)
		legs("MiddleLeftLeg", "MiddleRightLeg", -4, 0)
		legs("BackLeftLeg", "BackRightLeg", -18, -5)

		tail:draw(pet:limb("Tail", T.at({ 0, 12, -32 })), { body }, DARK)

		pet:light(JADE, 3.6, 46)
		pet:particles("Fireflies", rgb(140, 255, 180), 18)
		pet:aura(rgb(100, 230, 150), rgb(255, 200, 100))
		pet:seat(0, (deck + 8.8) / U, -4 / U)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Eternal Phoenix (Eternal, shelved).

Shelved.EternalPhoenix = {
	name = "Eternal Phoenix",
	skeleton = "Winged",
	gait = "Walk",
	scale = 0.42,
	draw = function(pet)
		local RED = rgb(214, 30, 24)
		local RED_DARK = rgb(146, 14, 18)
		local ORANGE = rgb(255, 118, 22)
		local AMBER = rgb(255, 166, 30)
		local YELLOW = rgb(255, 218, 60)
		local GOLD = rgb(255, 190, 40)
		local GOLD_DEEP = rgb(226, 140, 22)
		local BEAK = rgb(255, 208, 80)
		local BEAK_TIP = rgb(206, 112, 20)
		local EYE_RED = rgb(255, 36, 20)
		local PUPIL = rgb(36, 8, 8)
		local WHITE = rgb(255, 255, 255)
		local TALON = rgb(64, 30, 22)
		local ETERNAL = rgb(150, 255, 245)
		local UP, FRONT = { 0, 1, 0 }, { 0, 0, 1 }

		local function band(color: Color, to: number, material: string?): Band
			return { color = color, to = to, material = material }
		end
		-- The burning feathers: deep red at the root, through orange to a glowing yellow tip.
		local FLIGHT = { band(RED, 0.38), band(ORANGE, 0.66), band(AMBER, 0.86, NEON), band(YELLOW, 1, NEON) }
		local COVERT = { band(RED, 0.68), band(ORANGE, 1) }
		local PLUME = { band(RED, 0.4), band(ORANGE, 0.7), band(YELLOW, 0.9, NEON), band(ETERNAL, 1, NEON) }

		-- Its body: an upright red torso leaning forward, a golden breast covered in overlapping feathers of red,
		-- orange and gold, and a ruff of red feathers round its neck.
		local body = pet:limb("Body", { 0, 16, 0 })
		local lean = { { 1, 0, 0 }, { 0, 0.978, 0.208 }, { 0, -0.208, 0.978 } }
		egg(body, { 0, 16, 0 }, { 10, 15, 9.5 }, lean, RED)
		egg(body, { 0, 15, 2.4 }, { 8.4, 12.5, 6 }, lean, GOLD)
		egg(body, { 0, 22.5, 1.6 }, { 6.4, 8, 6.4 }, nil, RED)
		egg(body, { 0, 22, 3.4 }, { 4.6, 7, 3.6 }, nil, GOLD)
		-- Overlapping scale feathers over the breast, each pointing down, in a mottle of red, orange and gold.
		local tones = { RED, ORANGE, GOLD_DEEP, AMBER, RED, YELLOW, ORANGE }
		for row = 0, 7 do
			local y = 20.2 - row * 1.45
			for column = -3, 3 do
				local x = column * 1.35 + (if row % 2 == 1 then 0.68 else 0)
				local inside = 1 - (x / 4.2) ^ 2 - ((y - 15) / 6.25) ^ 2
				if inside > 0.15 and math.abs(x) < 3.9 then
					local z = 2.4 + 3 * math.sqrt(inside) + 0.2 * (y - 15) / 6.25 + 0.15
					local normal = vnorm({ x / 4.2 ^ 2, (y - 15) / 6.25 ^ 2 * 0.6, (z - 2.4) / 9 })
					local down = vnorm(vsub({ 0, -1, 0.15 }, vscale(normal, vdot({ 0, -1, 0.15 }, normal))))
					local tone = tones[(row * 3 + column + 9) % #tones + 1]
					local top = vadd({ x, y + 0.7, z }, vscale(normal, 0.05 * (row % 2)))
					taper(body, top, vadd(top, vscale(down, 2)), 1.6, 0.45, normal, tone)
				end
			end
		end
		-- Rows of feathers down its back, between the wings.
		for row = 0, 2 do
			for column = -1, 1 do
				local x = column * 2.2 + (if row % 2 == 1 then 1.1 else 0)
				local root = { x, 21 - row * 3, -3.6 + row * 0.3 }
				feather(body, root, { x * 0.08, -1, -0.45 }, 4.2, 2.2, 0.5, vnorm({ x * 0.1, 0.3, -1 }), COVERT)
			end
		end
		for layer = 0, 1 do
			for index = 0, 8 do
				local a = math.rad(-160 + index * 40 + layer * 20)
				local radius = 3 + layer * 0.35
				local root = { math.sin(a) * radius, 21.5 - layer * 1.6, 1.4 + math.cos(a) * radius }
				local out = { math.sin(a) * 0.8, -1.5, math.cos(a) * 0.7 - 0.35 }
				local length = 4.5 + layer * 1.5
				feather(
					body,
					root,
					out,
					length,
					1.9,
					0.5,
					{ math.sin(a), 0.35, math.cos(a) },
					if layer == 0 then COVERT else FLIGHT
				)
			end
		end

		-- A fierce eagle's head, sculpted in fine blocks as one solid piece: a flat crown, a hard brow jutting over
		-- the eyes, angular cheeks, and a long hooked beak growing out of the face, parted on the fire in its throat.
		-- The eyes are painted flat on the face, narrow and pointed, slanting up and back under the brow. A crest of
		-- five flame plumes sweeps back from the crown, burning at its tip.
		local head = pet:limb("Head", { 0, 24, 2.5 })
		local function tone(color: Color, material: string?): Look
			return { color = color, material = material }
		end
		local FACE, FACE_DEEP, NAPE = tone(rgb(255, 206, 62)), tone(rgb(240, 160, 34)), tone(RED)
		local BILL, HOOK, CERE = tone(BEAK), tone(BEAK_TIP), tone(rgb(255, 228, 120))
		local GAPE, LID = tone(rgb(90, 30, 18)), tone(rgb(70, 10, 12))
		-- Narrower from side to side than it is round: a raptor's beak.
		local function narrow(s: Shape, squeeze: number): Shape
			return shape(s.centre, s.radius, function(x, y, z)
				return s.inside(x * squeeze, y, z)
			end)
		end
		local skull = newSculpt(0.5)
		skull:add(ellipsoid({ 0, 27.6, 3.4 }, { 3.1, 2.8, 3.9 }), FACE)
		skull:add(ellipsoid({ 0, 26.2, 4.7 }, { 2.7, 1.9, 3.2 }), FACE)
		skull:add(ellipsoid({ 0, 26.9, 1 }, { 2.8, 2.8, 2.6 }), NAPE)
		skull:carve(shape({ 0, 31, 3 }, 6, function(x, y)
			return y > 30.1 + math.abs(x) * 0.1
		end))
		-- The brow: a hard shelf over each eye, low at the beak and rising back, frowning.
		for _, s in { 1, -1 } do
			skull:add(
				rod({ { 1 * s, 29, 6.3, 0.6 }, { 2.3 * s, 29.2, 5.3, 0.65 }, { 3 * s, 29.4, 3.9, 0.5 } }),
				FACE_DEEP
			)
		end
		skull:add(
			narrow(
				rod({
					{ 0, 27.5, 6.4, 1.45 },
					{ 0, 27.2, 8.6, 1.1 },
					{ 0, 26.4, 10.3, 0.75 },
					{ 0, 25.2, 11, 0.45 },
					{ 0, 24.4, 10.7, 0.3 },
				}),
				1.35
			),
			BILL
		)
		skull:add(narrow(rod({ { 0, 25.4, 6.8, 0.85 }, { 0, 25.1, 9.2, 0.5 } }), 1.3), BILL)
		skull:carve(shape({ 0, 25.9, 8.6 }, 3, function(x, y, z)
			return math.abs(y - 25.9) < 0.3 and z > 7.4 and z < 10 and math.abs(x) < 1.2
		end))
		skull:add(ellipsoid({ 0, 25.9, 7.4 }, { 0.9, 0.35, 0.6 }), tone(ORANGE, NEON))
		skull:coat(function(p, open)
			local x, y, z = p[1], p[2], p[3]
			local side = if x > 0 then 1 else -1
			-- The hooked tip, darker; the waxy band at the base of the beak; the nostrils.
			if z > 9.4 and y < 26.2 and math.abs(x) < 1.3 then
				return HOOK
			end
			if z > 6.2 and z < 7.1 and y > 26.2 and math.abs(x) < 1.4 then
				return CERE
			end
			if z > 7.6 and z < 8.3 and y > 27.1 and y < 27.7 and math.abs(x) > 0.45 and open(side, 0, 0) then
				return GAPE
			end
			-- The line of the mouth running back under the eye.
			if math.abs(y - 25.95) < 0.3 and z > 5.2 and z < 7.6 and open(side, 0, 0) then
				return GAPE
			end
			-- The eye: flat on the side of the face, pointed at both ends, slanting up towards the back, with a
			-- dark rim round it and a slit pupil.
			if math.abs(x) > 1.6 and open(side, 0, 0) and z > 3 and z < 6.6 then
				local t = (6.3 - z) / 3
				local top = 27.95 + 0.55 * t
				local thick = 0.95 * math.max(0, math.sin(math.pi * math.clamp(t, 0, 1))) ^ 0.7
				if t >= 0 and t <= 1 and y <= top and y >= top - thick then
					if z > 4.7 and z < 5.1 then
						return tone(PUPIL)
					end
					if z >= 5.1 and z < 5.5 and y > top - 0.45 then
						return tone(WHITE, NEON)
					end
					return tone(EYE_RED, NEON)
				end
				if t >= -0.12 and t <= 1.12 and y <= top + 0.35 and y >= top - thick - 0.3 then
					return LID
				end
			end
			-- Red feathers at the back of the head, in a point down the nape.
			if z < 2 - (y - 26) * 0.35 then
				return NAPE
			end
			return nil
		end)
		skull:draw(head, nil, FACE, true)
		-- The crest: five plumes sweeping back from the crown, the middle one longest and burning at its tip.
		for k = -2, 2 do
			local a = math.abs(k)
			local root = { k * 0.9, 29.4, 2.4 - a * 0.4 }
			local reach = 1 - a * 0.25
			local mid = { k * 1.3, 32 + 2.5 * reach, -0.8 - a * 0.3 }
			local tip = { k * 1.7, 34 + 6 * reach, -5.5 - a * 0.6 }
			local facing = vnorm({ k * 0.25, 0.6, 1 })
			blade(head, root, mid, 1.6, 0.5, facing, RED)
			local three = vlerp(mid, tip, 0.5)
			blade(head, mid, three, 1.35, 0.45, facing, ORANGE)
			taper(head, three, tip, 1.15, 0.45, facing, if k == 0 then ETERNAL else YELLOW, NEON)
		end
		head:fire({ 0, 40.6, -6.2 }, 9, ORANGE, YELLOW)

		-- Great wings spread wide, layer over layer: short red coverts along the arm, then long secondaries, then
		-- the longest flight feathers fanning out at the tip, each burning from red to a glowing yellow tip.
		pet:limbPair("LeftWing", "RightWing", { 4.2, 21, -1 }, function(wing)
			local arm = { { 4.2, 21, -1 }, { 10.5, 23, -2.6 }, { 16.5, 22.4, -4 }, { 22, 20.4, -5.4 } }
			local function along(t: number): Vec
				local f = t * (#arm - 1)
				local index = math.min(#arm - 1, math.floor(f) + 1)
				return vlerp(arm[index], arm[index + 1], f - (index - 1))
			end
			local surface = vnorm({ 0, 0.15, 1 })
			for index = 1, #arm - 1 do
				blade(wing, arm[index], arm[index + 1], 2.8 - index * 0.5, 1.6, surface, RED_DARK)
			end
			egg(wing, arm[2], { 2.8, 2.8, 2 }, nil, RED)
			egg(wing, arm[3], { 2.3, 2.3, 1.8 }, nil, RED)
			for index = 0, 11 do
				local t = 0.04 + index * 0.08
				local root = vadd(along(t), { 0, -0.6, 0.55 + (index % 2) * 0.14 })
				local tilt = vnorm({ 0.1 + t * 0.4, -1, -0.15 })
				feather(
					wing,
					root,
					tilt,
					4.8 - t * 1.4,
					2.3,
					0.5,
					vnorm({ 0.03 * (index % 2 * 2 - 1), 0.15, 1 }),
					COVERT
				)
			end
			for index = 0, 5 do
				local t = 0.05 + index * 0.1
				local root = vadd(along(t), { 0, -2.2, 0.1 + (index % 2) * 0.14 })
				local tilt = vnorm({ 0.12 + t * 0.45, -1, -0.2 })
				feather(
					wing,
					root,
					tilt,
					9.5 + index * 0.4,
					2.5,
					0.5,
					vnorm({ 0.03 * (index % 2 * 2 - 1), 0.12, 1 }),
					FLIGHT
				)
			end
			for index = 0, 6 do
				local t = 0.58 + index * 0.07
				local root = vadd(along(t), { 0, -1.2, -0.35 + (index % 2) * 0.14 })
				local fan = index / 6
				local tilt = vnorm({ 0.3 + fan * 0.55, -1 + fan * 0.22, -0.25 })
				feather(
					wing,
					root,
					tilt,
					11.5 + index * 0.45,
					2.3,
					0.5,
					vnorm({ 0.03 * (index % 2 * 2 - 1), 0.12, 1 }),
					FLIGHT
				)
			end
			-- Small feathers over the top of the arm, overlapping back from its leading edge.
			for index = 0, 9 do
				local t = 0.05 + index * 0.1
				local root = vadd(along(t), { 0, 1, 0.9 })
				feather(
					wing,
					root,
					{ 0.25, -0.35, -1 },
					2.6,
					2,
					0.45,
					vnorm({ 0, 1, 0.25 }),
					{ band(RED, 0.6), band(ORANGE, 1) }
				)
			end
			wing:fire(vadd(along(1), { 7.5, -5, -0.5 }), 4, ORANGE, YELLOW)
		end)

		-- Strong red thighs over golden legs, gripping talons, and fire burning round its feet.
		pet:limbPair("LeftLeg", "RightLeg", { 2.6, 9, 0.5 }, function(leg)
			egg(leg, { 2.7, 8.8, 0.6 }, { 4.2, 6, 4.6 }, nil, RED)
			for _, flake in
				{
					{ 2.4, 10.4, 2.7, ORANGE },
					{ 3.6, 10, 2.4, RED },
					{ 2.6, 8.6, 2.8, AMBER },
					{ 3.9, 8.2, 2.2, ORANGE },
					{ 3.1, 6.9, 2.4, GOLD_DEEP },
					{ 4.6, 9, 0.9, AMBER },
					{ 4.7, 7.4, 0.6, ORANGE },
				}
			do
				local normal = vnorm({ flake[1] - 2.7, 0.2, flake[3] - 0.6 })
				local top = { flake[1], flake[2] + 0.8, flake[3] }
				taper(leg, top, vadd(top, { 0, -2, 0.2 }), 1.7, 0.45, normal, flake[4])
			end
			blade(leg, { 2.9, 6.2, 1.2 }, { 3.1, 2, 1.8 }, 1.4, 1.4, FRONT, GOLD)
			egg(leg, { 3.1, 1.9, 1.9 }, { 1.8, 1.6, 1.8 }, nil, GOLD)
			for _, dx in { -1.3, 0, 1.3 } do
				blade(leg, { 3.1, 1.4, 2.2 }, { 3.1 + dx, 0.7, 4.8 }, 0.9, 0.9, UP, GOLD)
				taper(leg, { 3.1 + dx, 0.75, 4.7 }, { 3.1 + dx * 1.1, 0.4, 5.7 }, 0.8, 0.7, { 1, 0, 0 }, TALON)
			end
			blade(leg, { 3.1, 1.4, 1.6 }, { 3.1, 0.6, -0.4 }, 0.9, 0.9, UP, GOLD)
			taper(leg, { 3.1, 0.65, -0.3 }, { 3.1, 0.4, -1.2 }, 0.8, 0.7, { 1, 0, 0 }, TALON)
			leg:fire({ 3, 0.8, 2.6 }, 8, rgb(255, 80, 20), YELLOW)
		end)

		-- A long tail of fanned flame feathers, the middle ones longest and tipped with eternal blue.
		local tail = pet:limb("Tail", { 0, 10, -3.5 })
		for k = -3, 3 do
			local a = math.abs(k)
			local facing = vnorm({ 0, 1, -0.3 })
			local root = vadd({ k * 0.5, 10, -4 }, vscale(facing, (a % 2) * 0.16))
			feather(
				tail,
				root,
				{ k * 0.28, -0.36, -1 },
				15 + (3 - a) * 2.5,
				2.4,
				0.5,
				facing,
				if a == 0 then PLUME else FLIGHT
			)
		end
		for k = -2, 2 do
			local facing = vnorm({ 0, 1, -0.2 })
			local root = vadd({ k * 0.7, 11, -4.2 }, vscale(facing, 0.6 + (math.abs(k) % 2) * 0.15))
			feather(tail, root, { k * 0.3, -0.3, -1 }, 8, 2.3, 0.5, facing, COVERT)
		end
		-- Two long streamers trailing far behind, tipped with eternal blue.
		for _, s in { 1, -1 } do
			local points = {
				{ 0.8 * s, 9.5, -4.5 },
				{ 2.5 * s, 7, -12 },
				{ 4.5 * s, 5.5, -20 },
				{ 6 * s, 6, -27 },
				{ 6.5 * s, 8.5, -32 },
			}
			local colors = { RED, ORANGE, AMBER, YELLOW }
			for index = 1, #points - 2 do
				blade(
					tail,
					points[index],
					points[index + 1],
					1.5 - index * 0.15,
					0.4,
					UP,
					colors[index],
					if index >= 3 then NEON else nil
				)
			end
			taper(tail, points[#points - 1], points[#points], 1.1, 0.4, UP, ETERNAL, NEON)
		end
		tail:fire({ 0, 3, -25 }, 6, ORANGE, YELLOW)

		pet:light(rgb(255, 140, 40), 3.4, 26)
		pet:particles("Embers", rgb(255, 200, 70), 20)
		pet:seat(0, 23.5, -3)
	end,
}

return Shelved
