--!strict
-- The Titan Egg's pets (Config/GolemEgg; the Golem Egg until 1 Dec 2026, its golems titans since 2 Dec 2026, though
-- the code still calls them golems): the Coral, Mossy Ruins, Lava, Clockwork and Fortress Titans and the Treant (the
-- Forest's Mythic once), and the shelved Storm, Moon, Celestial, Rune, Glacier and Sand Titans and Jade Temple
-- Guardian. (The Clock Tower and Orrery Titans and the Wind-Up, drawn as new looks for the Clockwork Titan on 2 Dec
-- 2026, were deleted at the owner's request on 3 Dec 2026.) Most have a shape of their own, after the owner's reference
-- pictures of golems (26 Nov 2026): a reef carried on its back, a castle with a face, a clock with gears for a halo, a
-- volcano on its back. The Mossy Ruins and Rune Titans share the game's first golem's shape (`slabGolem`); and,
-- shelved, a body all of ice, one great boulder of a head, rough piled moon rocks, a heap of pouring sand, crescent
-- blades rising behind it and a pagoda roof. See PetModels/Designs for the style they are drawn in.

local Kit = require(script.Parent.Kit)
local Segmented = require(script.Parent.Segmented)
local Common = require(script.Parent.Common)

type Design = Kit.Design
type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb
type Tile = Segmented.Tile
type RockStyle = Segmented.RockStyle
type Frame = Segmented.Frame

local rgb = Kit.rgb
local NEON = Kit.NEON
local GLASS = "Glass"
local SOLID = Common.SOLID
local vadd = Kit.vadd
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm
local vcross = Kit.vcross

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike
local frame = Segmented.frame
local place = Segmented.place

local T1 = Common.T1
local band = Common.band
local glare = Common.glare

local Golems: { [string]: Design } = {}

----------------------------------------------------------------------------------------------------------------
-- What the golems share

-- A golem's frame: its own studs, `s` times bigger, and helpers to place points in it and find a slab's place in it.
type GolemFrame = { G: Frame, at: (Vec) -> Vec, spot: (Tile) -> Vec, s: number }

local function golemFrame(s: number): GolemFrame
	local G = frame({ 0, 0, 0 }, nil, nil, nil, nil, s)
	return {
		G = G,
		s = s,
		at = function(p: Vec): Vec
			return place(G, p)
		end,
		spot = function(t: Tile): Vec
			return vscale(t.at, 1 / s)
		end,
	}
end

-- A ring of `count` points round `centre` in the plane of `a` and `b` (unit directions), `r` from it.
local function ring(centre: Vec, a: Vec, b: Vec, r: number, count: number, turn: number?): { Vec }
	local points = {}
	for k = 0, count - 1 do
		local angle = (k / count) * math.pi * 2 + (turn or 0)
		table.insert(points, vadd(centre, vadd(vscale(a, math.cos(angle) * r), vscale(b, math.sin(angle) * r))))
	end
	return points
end

-- A closed loop of blocks through `points`, `w` across and `h` deep, its broad face towards `facing`.
local function loop(limb: Limb, points: { Vec }, w: number, h: number, color: Color, material: string?, facing: Vec)
	for k = 1, #points do
		local a, b = points[k], points[k % #points + 1]
		seg(limb, W, a, b, w, h, color, material, facing, math.min(w, h) * 0.6)
	end
end

-- How a golem's rock is tiled: slabs `thick` deep round a glowing `core`, cracks of `crack` across some of them.
local function rockStyle(
	thick: number,
	seed: number,
	core: Color,
	crack: Color?,
	crackShare: number?,
	pick: (Tile) -> (Color?, string?)
): RockStyle
	return { thick = thick, gap = 0.26, core = core, crack = crack, crackShare = crackShare, seed = seed, pick = pick }
end

-- A puff of cloud (or foam, or smoke): `count` balls crowding round `centre` within half-sizes `r`, in the colours
-- given, with one ball filling the middle.
local function puff(limb: Limb, centre: Vec, r: Vec, count: number, colors: { Color }, seed: number, material: string?)
	Kit.egg(limb, centre, vscale(r, 1.5), nil, colors[1], material)
	for k = 1, count do
		local n1, n2, n3 = Kit.noise({ seed, k, 1.3 }), Kit.noise({ k, seed, 2.9 }), Kit.noise({ seed + k, 5.1, 3 })
		local theta = (n1 - 0.35) * math.pi * 0.8
		local phi = n2 * math.pi * 2
		local p = vadd(centre, {
			r[1] * math.cos(theta) * math.sin(phi) * 0.75,
			r[2] * math.sin(theta) * 0.75,
			r[3] * math.cos(theta) * math.cos(phi) * 0.75,
		})
		local size = (r[1] + r[2] + r[3]) / 3 * (0.7 + 0.5 * n3)
		Kit.egg(limb, p, { size, size * 0.9, size }, nil, colors[(k - 1) % #colors + 1], material)
	end
end

-- A gear standing at `centre`, its face towards `normal`: a disc `r` across with `teeth` teeth round it, a hub and
-- three spokes cut into its face.
local function gear(
	limb: Limb,
	centre: Vec,
	normal: Vec,
	r: number,
	teeth: number,
	color: Color,
	hub: Color,
	turn: number?
)
	local n = vnorm(normal)
	local a = Kit.squareTo(n)
	local b = vcross(n, a)
	Kit.egg(limb, centre, { r * 2, r * 2, r * 0.3 }, { a, b, n }, color)
	for k = 0, teeth - 1 do
		local angle = (k / teeth) * math.pi * 2 + (turn or 0)
		local out = vadd(vscale(a, math.cos(angle)), vscale(b, math.sin(angle)))
		limb:part(
			vadd(centre, vscale(out, r * 0.98)),
			{ r * 0.3, r * 0.3, r * 0.28 },
			{ vcross(n, out), out, n },
			color
		)
	end
	Kit.egg(limb, vadd(centre, vscale(n, r * 0.12)), { r * 0.6, r * 0.6, r * 0.2 }, { a, b, n }, hub)
	for k = 0, 2 do
		local angle = (k / 3) * math.pi * 2 + (turn or 0) + 0.5
		local out = vadd(vscale(a, math.cos(angle)), vscale(b, math.sin(angle)))
		seg(
			limb,
			W,
			vadd(centre, vscale(n, r * 0.1)),
			vadd(vadd(centre, vscale(n, r * 0.1)), vscale(out, r * 0.8)),
			r * 0.16,
			r * 0.1,
			hub,
			nil,
			n
		)
	end
end

-- Battlements round the top of a box centred on `c` with half-sizes `h`: merlons `size` across standing along each
-- top edge, about `every` apart.
local function battlements(limb: Limb, c: Vec, h: Vec, size: number, every: number, color: Color, cap: Color?)
	local I = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
	local top = c[2] + h[2] + size * 0.5
	for _, along in { 1, 3 } do
		local other = if along == 1 then 3 else 1
		local count = math.max(2, math.floor(h[along] * 2 / every + 0.5) + 1)
		for _, s in { 1, -1 } do
			for k = 0, count - 1 do
				local p = table.clone(c)
				p[2] = top
				p[along] += -h[along] + size * 0.5 + k * (h[along] * 2 - size) / (count - 1)
				p[other] += s * (h[other] - size * 0.5)
				limb:part(p, { size, size, size }, I, color)
				if cap then
					limb:part(vadd(p, { 0, size * 0.55, 0 }), { size * 1.1, size * 0.14, size * 1.1 }, I, cap)
				end
			end
		end
	end
end

-- A stepped spire standing on `base`: `steps` blocks narrowing from `width` across to a point `tall` above, each
-- turned an eighth of a turn from the one below, in `color` with a `tip` at the top.
local function spire(
	limb: Limb,
	base: Vec,
	width: number,
	tall: number,
	steps: number,
	color: Color,
	tip: Color,
	tipMaterial: string?
)
	local step = tall * 0.8 / steps
	for k = 0, steps - 1 do
		local w = width * (1 - k / steps) + 0.2
		block(limb, W, vadd(base, { 0, step * (k + 0.5), 0 }), { w, step + 0.05, w }, color, nil, (k % 2) * math.pi / 4)
	end
	spike(
		limb,
		W,
		vadd(base, { 0, tall * 0.8 - 0.05, 0 }),
		vadd(base, { 0, tall, 0 }),
		width * 0.3,
		width * 0.3,
		{ 0, 0, 1 },
		tip,
		tipMaterial
	)
end

-- A flag on a pole standing on `base`: the pole `tall` high and a pennant `long` streaming out along `out`.
local function flag(
	limb: Limb,
	base: Vec,
	tall: number,
	long: number,
	out: Vec,
	pole: Color,
	cloth: Color,
	trim: Color?
)
	local top = vadd(base, { 0, tall, 0 })
	seg(limb, W, base, top, 0.3, 0.3, pole, nil, { 0, 0, 1 }, 0.1)
	local o = vnorm(out)
	local a, b = vadd(top, { 0, -0.15, 0 }), vadd(top, { 0, -long * 0.55, 0 })
	Kit.triangle(limb, a, b, vadd(vlerp(a, b, 0.4), vscale(o, long)), 0.16, cloth)
	if trim then
		seg(limb, W, a, b, 0.2, 0.22, trim, nil, vcross(o, { 0, 1, 0 }))
	end
end

----------------------------------------------------------------------------------------------------------------
-- Cut stones, craters, chains and crescents: what the golems built of big flat-faced stones are drawn with.

-- A cut stone with clean flat faces: a block at `c` in frame `f`, `size` across, turned by `turn` ({ yaw, pitch, roll
-- }), in `shades` ({ body, top, underside, bevel }): a lighter facet across its top, a darker one under it and a
-- bevel along its top front edge, so it reads as a stone lit from above. A `rough` stone is a rock instead: a second
-- block of it turned against the first breaks up its outline into many faces, with no bevel.
local function stone(
	limb: Limb,
	f: Frame,
	c: Vec,
	size: Vec,
	turn: { number }?,
	shades: { Color },
	material: string?,
	rough: boolean?
)
	local t = turn or { 0, 0, 0 }
	local S = frame(c, t[1], t[2], t[3], f)
	local th = math.min(0.3, size[2] * 0.1)
	block(limb, S, { 0, 0, 0 }, size, shades[1], material)
	block(limb, S, { 0, size[2] / 2, 0 }, { size[1] * 0.8, th, size[3] * 0.8 }, shades[2], material)
	block(limb, S, { 0, -size[2] / 2, 0 }, { size[1] * 0.84, th, size[3] * 0.84 }, shades[3], material)
	if rough then
		local n = Kit.noise(c)
		block(
			limb,
			S,
			{ (n - 0.5) * size[1] * 0.12, size[2] * 0.06, 0 },
			{ size[1] * 0.86, size[2] * 0.84, size[3] * 0.86 },
			shades[4] or shades[1],
			material,
			0.55 + n * 0.3,
			0.22,
			(n - 0.5) * 0.5
		)
	else
		block(
			limb,
			S,
			{ 0, size[2] / 2 - th, size[3] / 2 - th },
			{ size[1] * 0.9, th * 2.2, th * 2.2 },
			shades[4] or shades[2],
			material,
			0,
			math.pi / 4,
			0
		)
	end
end

-- A crater on a surface at `centre` facing `normal`: a rim `r` round, light glowing in its middle.
local function crater(limb: Limb, centre: Vec, normal: Vec, r: number, rim: Color, glow: Color)
	local n = vnorm(normal)
	local a = Kit.squareTo(n)
	local b = vcross(n, a)
	Kit.egg(limb, centre, { r * 2.2, r * 2.2, r * 0.6 }, { a, b, n }, rim)
	Kit.egg(limb, vadd(centre, vscale(n, r * 0.12)), { r * 1.5, r * 1.5, r * 0.5 }, { a, b, n }, glow, NEON)
end

-- A chain from `top` to `bottom` in `count` links, `w` thick, each link a loop turned a quarter turn from the last.
local function chainLinks(limb: Limb, top: Vec, bottom: Vec, count: number, w: number, color: Color)
	local step = vscale(vsub(bottom, top), 1 / count)
	local dir = vnorm(step)
	local sides = { Kit.squareTo(dir), vcross(dir, Kit.squareTo(dir)) }
	for k = 0, count - 1 do
		local a = vadd(top, vscale(step, k))
		local b = vadd(top, vscale(step, k + 1.15))
		local side = sides[k % 2 + 1]
		local half = w * 1.2
		for _, s in { 1, -1 } do
			seg(limb, W, vadd(a, vscale(side, s * half)), vadd(b, vscale(side, s * half)), w, w, color, nil, side)
		end
		seg(limb, W, vadd(a, vscale(side, half)), vadd(a, vscale(side, -half)), w, w, color, nil, dir, w)
		seg(limb, W, vadd(b, vscale(side, half)), vadd(b, vscale(side, -half)), w, w, color, nil, dir, w)
	end
end

-- The two edges of a crescent: an outer arc round `centre` in the plane of `u` and `v`, `r` out, from angle `from` to
-- `to`, and an inner edge `width` in from it at the middle, narrowing towards the tips.
local function crescent(centre: Vec, u: Vec, v: Vec, r: number, from: number, to: number, width: number, count: number)
	local outer, inner = {}, {}
	for k = 0, count do
		local t = k / count
		local a = from + (to - from) * t
		local dir = vadd(vscale(u, math.cos(a)), vscale(v, math.sin(a)))
		table.insert(outer, vadd(centre, vscale(dir, r)))
		table.insert(inner, vadd(centre, vscale(dir, r - width * (0.12 + 0.88 * math.sin(math.pi * t)))))
	end
	return outer, inner
end

-- Fills the band between two edges with flat triangles `thick` through.
local function fillBetween(limb: Limb, outer: { Vec }, inner: { Vec }, thick: number, color: Color, material: string?)
	for k = 1, #outer - 1 do
		Kit.triangle(limb, outer[k], outer[k + 1], inner[k], thick, color, material)
		Kit.triangle(limb, outer[k + 1], inner[k + 1], inner[k], thick, color, material)
	end
end

-- Blocks along a line through `points`, `w` across and `h` deep, their tops towards `up` (if given).
local function edge(limb: Limb, points: { Vec }, w: number, h: number, color: Color, material: string?, up: Vec?)
	for k = 1, #points - 1 do
		seg(limb, W, points[k], points[k + 1], w, h, color, material, up, math.min(w, h) * 0.5)
	end
end

-- A gear drawn open, finely: a rim carrying `teeth` teeth, an inner ring, six spokes between them, a hub with a ring of
-- bolts and a cap on its axle; `r` across to the tips of its teeth, `depth` thick, its face towards `normal`.
local function fineGear(
	limb: Limb,
	centre: Vec,
	normal: Vec,
	r: number,
	teeth: number,
	depth: number,
	color: Color,
	dark: Color,
	turn: number?
)
	local n = vnorm(normal)
	local a = Kit.squareTo(n)
	local b = vcross(n, a)
	local t0 = turn or 0
	local function point(radius: number, angle: number, lift: number?): Vec
		local out = vadd(vscale(a, math.cos(angle) * radius), vscale(b, math.sin(angle) * radius))
		return vadd(centre, vadd(out, vscale(n, lift or 0)))
	end
	local rimWidth = r * 0.13
	local rim = {}
	for k = 0, teeth - 1 do
		table.insert(rim, point(r * 0.8, k / teeth * math.pi * 2 + t0))
	end
	loop(limb, rim, rimWidth, depth, color, nil, n)
	for k = 0, teeth - 1 do
		local angle = (k + 0.5) / teeth * math.pi * 2 + t0
		local out = vadd(vscale(a, math.cos(angle)), vscale(b, math.sin(angle)))
		local width = math.pi * 2 * r / teeth * 0.42
		limb:part(point(r * 0.91, angle), { width, r * 0.2, depth * 0.9 }, { vcross(n, out), out, n }, color)
	end
	local inner = {}
	for k = 0, 9 do
		table.insert(inner, point(r * 0.32, k / 10 * math.pi * 2 + t0))
	end
	loop(limb, inner, rimWidth * 0.8, depth * 1.1, color, nil, n)
	for k = 0, 5 do
		local angle = k / 6 * math.pi * 2 + t0 + 0.26
		seg(limb, W, point(r * 0.34, angle), point(r * 0.76, angle), rimWidth * 0.7, depth * 0.8, dark, nil, n)
	end
	Kit.egg(limb, centre, { r * 0.44, r * 0.44, depth * 1.5 }, { a, b, n }, dark)
	for k = 0, 5 do
		Kit.egg(
			limb,
			point(r * 0.15, k / 6 * math.pi * 2 + t0, depth * 0.62),
			{ r * 0.07, r * 0.07, r * 0.07 },
			nil,
			color
		)
	end
	Kit.egg(limb, vadd(centre, vscale(n, depth * 0.8)), { r * 0.16, r * 0.16, depth * 0.8 }, { a, b, n }, color)
end

----------------------------------------------------------------------------------------------------------------
-- Storm Golem: one great boulder that is its body and its head, built of big flat-faced stones of storm slate with
-- charge glowing in the gaps between them; a wide mouth crackling with teeth of lightning, lightning dripping from its
-- jaw; narrow eyes blazing under a heavy brow; a crown of thundercloud with bolts bursting up from it; huge arms on
-- the sides of the boulder ending in great hands near the ground, a ring of lightning on the back of each, clouds
-- wrapped round its wrists and ankles; and short thick legs.

Golems.StormGolem = {
	name = "Storm Titan",
	-- Taken out of the Golem Egg at the owner's request (27 Nov 2026).
	shelved = "Secret",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local SLATE = rgb(62, 68, 100)
		local LIGHT = rgb(110, 120, 158)
		local DARK = rgb(34, 38, 62)
		local MID = rgb(86, 94, 128)
		local SHADES = { SLATE, LIGHT, DARK, MID }
		local JAW = { DARK, SLATE, rgb(22, 24, 42), SLATE }
		local BOLT = rgb(255, 236, 80)
		local CHARGE = rgb(110, 180, 255)
		local MOUTH = rgb(14, 14, 30)
		local CLOUD = rgb(196, 204, 224)
		local CLOUD_DARK = rgb(112, 120, 152)

		local F = golemFrame(1.3)
		local G, s, at = F.G, F.s, F.at
		-- A zigzag of light through `points` (in the golem's own studs), `w` thick.
		local function zig(limb: Limb, points: { Vec }, w: number, color: Color?)
			local world = {}
			for _, p in points do
				table.insert(world, at(p))
			end
			edge(limb, world, w * s, w * s, color or BOLT, NEON)
		end

		-- The boulder, its charge glowing through the gaps between its stones.
		local body = pet:limb("Body", at({ 0, 7, 0 }))
		Kit.egg(body, at({ 0, 13.6, 0 }), vscale({ 10, 8, 7.4 }, s), nil, CHARGE, NEON)
		stone(body, G, { 0, 14.4, -0.2 }, { 11.0, 6.6, 8.2 }, nil, SHADES, nil, true)
		stone(body, G, { 0, 18.4, -0.8 }, { 9.0, 2.4, 6.6 }, { 0, 0.08, 0 }, SHADES, nil, true)
		stone(body, G, { 0, 16.2, -4.0 }, { 9.2, 5.6, 2.6 }, { 0, -0.3, 0 }, SHADES, nil, true)
		for _, x in { 1, -1 } do
			stone(body, G, { 5.6 * x, 13.8, 0.8 }, { 2.4, 5.4, 6.2 }, { 0.2 * x, 0, 0.12 * x }, SHADES, nil, true)
			stone(body, G, { 4.4 * x, 18.0, -0.4 }, { 3.0, 2.6, 4.4 }, { 0.3 * x, 0.1, -0.25 * x }, SHADES, nil, true)
			stone(body, G, { 3.6 * x, 15.6, -3.6 }, { 3.4, 3.2, 2.6 }, { -0.2 * x, -0.2, 0.1 * x }, SHADES, nil, true)
			stone(body, G, { 2.6 * x, 19.4, -2.6 }, { 2.4, 1.4, 2.4 }, { 0.5 * x, 0.2, 0.1 }, SHADES, nil, true)
			zig(
				body,
				{ { 4.2 * x, 16.6, 3.95 }, { 3.4 * x, 15.4, 4.0 }, { 3.9 * x, 14.2, 4.0 }, { 3.0 * x, 13.0, 4.0 } },
				0.3,
				CHARGE
			)
		end
		zig(body, { { -2.0, 19.65, 0.6 }, { -0.6, 19.7, -0.4 }, { 0.8, 19.65, 0.4 }, { 2.2, 19.7, -0.6 } }, 0.3, CHARGE)
		-- The jaw and the hips under it.
		stone(body, G, { 0, 9.8, 1.0 }, { 9.6, 3.4, 7.6 }, nil, JAW, nil, true)
		stone(body, G, { 0, 9.2, 4.4 }, { 6.4, 2.4, 1.6 }, { 0, 0.1, 0 }, JAW, nil, true)
		stone(body, G, { 0, 7.8, 0 }, { 7.4, 2.4, 5.6 }, nil, JAW, nil, true)
		-- The mouth: teeth of lightning, charge blazing behind them, lightning dripping from the jaw.
		block(body, G, { 0, 11.7, 3.8 }, { 8.8, 1.8, 1.4 }, MOUTH)
		block(body, G, { 0, 11.7, 3.3 }, { 8.2, 1.3, 0.6 }, CHARGE, NEON)
		for k = -3, 3 do
			local x = k * 1.15
			spike(body, G, { x, 12.6, 4.4 }, { x + 0.25, 11.2, 4.5 }, 0.8, 0.4, { 0, 0, 1 }, BOLT, NEON)
			spike(body, G, { x + 0.55, 10.8, 4.5 }, { x + 0.3, 12.0, 4.55 }, 0.6, 0.36, { 0, 0, 1 }, BOLT, NEON)
		end
		for _, x in { -2.6, 0.4, 2.8 } do
			zig(body, { { x, 8.2, 4.9 }, { x + 0.5, 7.0, 5.0 }, { x - 0.1, 6.0, 5.0 }, { x + 0.4, 4.8, 5.1 } }, 0.32)
		end

		-- The brow, the eyes and the crown of thundercloud.
		local head = pet:limb("Head", at({ 0, 16.6, 2.6 }))
		stone(head, G, { 0, 16.6, 4.3 }, { 10.2, 1.8, 2.4 }, { 0, -0.15, 0 }, SHADES, nil, true)
		for _, x in { 1, -1 } do
			block(head, G, { 2.3 * x, 15.3, 4.05 }, { 2.4, 0.8, 0.5 }, MOUTH, nil, 0, 0, 0.12 * x)
			block(head, G, { 2.3 * x, 15.3, 4.25 }, { 1.9, 0.38, 0.3 }, BOLT, NEON, 0, 0, 0.12 * x)
		end
		puff(head, at({ 0, 20.2, 1.2 }), vscale({ 5.2, 1.7, 3.0 }, s), 12, { CLOUD_DARK, CLOUD, CLOUD_DARK, CLOUD }, 5)
		zig(head, { { -2.4, 20.4, 1.6 }, { -2.0, 21.8, 1.4 }, { -2.6, 22.6, 1.5 }, { -2.1, 23.8, 1.2 } }, 0.34)
		zig(head, { { 0.6, 20.6, 2.0 }, { 1.1, 22.0, 1.9 }, { 0.6, 22.9, 2.0 }, { 1.2, 24.6, 1.8 } }, 0.36)
		zig(head, { { 2.8, 20.4, 1.2 }, { 3.4, 21.4, 1.0 }, { 3.0, 22.0, 1.1 }, { 3.6, 23.0, 0.9 } }, 0.3)

		-- Huge arms on the sides of the boulder, great hands near the ground.
		pet:limbPair("LeftArm", "RightArm", at({ 6.4, 15.4, 0.2 }), function(arm)
			stone(arm, G, { 6.8, 15.4, 0.2 }, { 4.2, 4.0, 4.6 }, { 0, 0, -0.2 }, SHADES, nil, true)
			stone(arm, G, { 7.6, 11.8, 0.7 }, { 3.2, 4.8, 3.4 }, { 0.1, 0, 0.12 }, SHADES, nil, true)
			zig(arm, { { 7.4, 17.2, 0 }, { 8.2, 18.4, -0.3 }, { 7.5, 19.2, -0.2 }, { 8.4, 20.8, -0.6 } }, 0.42)
			zig(arm, { { 9.0, 13.6, 0.6 }, { 9.3, 12.6, 0.8 }, { 9.0, 11.4, 0.7 }, { 9.3, 10.2, 1.0 } }, 0.24, CHARGE)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 8.0, 9.6, 0.9 }), function(forearm)
			stone(forearm, G, { 8.2, 6.8, 1.4 }, { 3.8, 5.4, 4.0 }, { 0.12, 0.12, 0.05 }, SHADES, nil, true)
			stone(forearm, G, { 8.2, 2.8, 2.0 }, { 4.8, 3.6, 5.0 }, { 0.1, 0, 0 }, JAW, nil, true)
			for k = -1, 1 do
				stone(forearm, G, { 8.2 + k * 1.4, 1.6, 4.4 }, { 1.2, 1.8, 1.8 }, { 0, 0.3, 0 }, SHADES, nil, true)
			end
			loop(
				forearm,
				ring(at({ 10.7, 3.0, 2.0 }), { 0, 1, 0 }, { 0, 0, 1 }, 1.25 * s, 12),
				0.26 * s,
				0.26 * s,
				CHARGE,
				NEON,
				{ 1, 0, 0 }
			)
			zig(forearm, { { 10.75, 3.8, 1.6 }, { 10.8, 3.0, 2.3 }, { 10.75, 2.2, 1.8 } }, 0.24)
			puff(forearm, at({ 8.2, 8.6, 1.2 }), vscale({ 2.4, 0.8, 2.4 }, s), 7, { CLOUD_DARK, CLOUD }, 11)
		end, "LeftArm")

		-- Short thick legs, clouds round the ankles.
		pet:limbPair("LeftLeg", "RightLeg", at({ 3.0, 7.6, 0 }), function(leg)
			stone(leg, G, { 3.2, 5.6, 0.2 }, { 3.8, 4.0, 4.0 }, nil, SHADES, nil, true)
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 3.2, 4.0, 0.2 }), function(shin)
			stone(shin, G, { 3.3, 2.6, 0.4 }, { 3.6, 2.6, 3.8 }, nil, SHADES, nil, true)
			stone(shin, G, { 3.4, 0.7, 1.0 }, { 4.2, 1.4, 5.2 }, nil, JAW, nil, true)
			puff(shin, at({ 3.3, 3.4, 0.4 }), vscale({ 2.4, 0.7, 2.4 }, s), 6, { CLOUD_DARK, CLOUD }, 13)
		end, "LeftLeg")

		pet:light(CHARGE, 3.2, 36)
		pet:particles("Sparkles", rgb(200, 230, 255), 22)
		pet:aura(CHARGE, BOLT)
		pet:seat(0, 19.8 * s, -2.6 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Moon Golem: a golem of big flat-faced stones of moon rock piled into its shape, moonlight glowing in the gaps between
-- them and up out of craters in them; a small head with eyes of moonlight under a heavy brow, a great glowing crescent
-- moon standing on it; and a ring of light round its chest, low at the front and high at the back, with three little
-- moons riding on it.

Golems.MoonGolem = {
	name = "Moon Titan",
	-- Taken out of the Golem Egg at the owner's request (27 Nov 2026).
	shelved = "Eternal",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local SH = { rgb(150, 154, 180), rgb(200, 204, 224), rgb(94, 100, 132), rgb(176, 180, 204) }
		local RIM = rgb(112, 118, 150)
		local CORE = rgb(100, 150, 255)
		local GLOW = rgb(170, 214, 255)
		local CRESCENT = rgb(255, 206, 80)
		local DARK = rgb(40, 44, 72)

		local F = golemFrame(1.4)
		local G, s, at = F.G, F.s, F.at
		local function pit(limb: Limb, p: Vec, n: Vec, r: number)
			crater(limb, at(p), n, r * 1.4 * s, RIM, GLOW)
		end

		local body = pet:limb("Body", at({ 0, 8, 0 }))
		Kit.egg(body, at({ 0, 12.8, 0 }), vscale({ 7.4, 8.0, 4.8 }, s), nil, CORE, NEON)
		stone(body, G, { 0, 8.0, 0 }, { 6.4, 2.4, 4.0 }, nil, SH, nil, true)
		stone(body, G, { 0, 9.9, 0.1 }, { 4.8, 2.2, 3.6 }, { 0.1, 0, 0 }, SH, nil, true)
		stone(body, G, { 0, 16.6, 0.2 }, { 5.6, 2.0, 4.0 }, { 0, -0.05, 0 }, SH, nil, true)
		stone(body, G, { 0, 12.6, -2.2 }, { 4.4, 3.4, 2.0 }, nil, SH, nil, true)
		for _, x in { 1, -1 } do
			stone(body, G, { 2.1 * x, 14.0, 1.4 }, { 4.0, 3.4, 3.2 }, { 0.15 * x, 0.1, -0.08 * x }, SH, nil, true)
			stone(body, G, { 3.7 * x, 12.4, -0.2 }, { 2.4, 4.2, 4.0 }, { 0.1 * x, 0, 0.12 * x }, SH, nil, true)
			stone(body, G, { 1.3 * x, 11.2, 1.3 }, { 2.8, 2.4, 2.6 }, { 0.22 * x, -0.1, 0.04 * x }, SH, nil, true)
			stone(body, G, { 3.4 * x, 16.4, -0.6 }, { 3.0, 2.4, 3.2 }, { 0.3 * x, 0, -0.25 * x }, SH, nil, true)
			stone(body, G, { 2.0 * x, 14.6, -2.0 }, { 3.6, 4.6, 2.4 }, { -0.12 * x, 0.08, 0.05 * x }, SH, nil, true)
			stone(body, G, { 2.6 * x, 8.6, -0.8 }, { 2.0, 1.6, 2.2 }, { 0.4 * x, 0.2, 0.1 }, SH, nil, true)
		end
		pit(body, { 2.5, 14.4, 3.0 }, { 0.15, 0.1, 1 }, 0.6)
		pit(body, { -1.5, 13.6, 3.0 }, { -0.15, 0, 1 }, 0.45)
		pit(body, { 1.4, 11.3, 2.6 }, { 0.2, -0.1, 1 }, 0.4)
		pit(body, { -2.2, 15.2, -3.2 }, { 0, 0.1, -1 }, 0.7)
		pit(body, { 2.4, 13.6, -3.2 }, { 0, 0, -1 }, 0.45)
		pit(body, { 4.9, 12.0, 0.4 }, { 1, 0, 0 }, 0.5)
		pit(body, { -4.9, 13.0, -0.6 }, { -1, 0, 0 }, 0.6)
		pit(body, { -2.4, 14.9, 3.0 }, { -0.15, 0.1, 1 }, 0.35)
		pit(body, { 0.9, 16.9, 2.25 }, { 0, 0.4, 1 }, 0.4)
		pit(body, { -1.2, 10.9, 2.6 }, { -0.2, -0.1, 1 }, 0.3)
		pit(body, { 0.4, 8.2, 2.05 }, { 0, 0, 1 }, 0.4)
		-- A ring of light round its chest, low at the front and high at the back, three little moons on it.
		do
			local centre = at({ 0, 14.0, -0.4 })
			local a, b = { 1, 0, 0 }, vnorm({ 0, -0.3, 1 })
			local points = ring(centre, a, b, 6.2 * s, 28)
			loop(body, points, 0.3 * s, 0.3 * s, GLOW, NEON, vcross(a, b))
			for _, k in { 1, 15, 22 } do
				local p = points[k]
				Kit.egg(body, p, vscale({ 1.6, 1.6, 1.6 }, s), nil, SH[1])
				Kit.egg(body, vadd(p, vscale({ 0.3, 0.35, 0.55 }, s)), vscale({ 0.55, 0.55, 0.55 }, s), nil, SH[3])
			end
			for _, x in { 1, -1 } do
				seg(
					body,
					W,
					at({ 4.6 * x, 13.6, -0.4 }),
					vadd(centre, vscale(a, 6.2 * s * x)),
					0.3 * s,
					0.3 * s,
					GLOW,
					NEON
				)
			end
		end

		-- The head: eyes of moonlight under a heavy brow, a great crescent moon standing on it.
		local head = pet:limb("Head", at({ 0, 17.4, 0.8 }))
		stone(head, G, { 0, 18.6, 1.0 }, { 2.8, 2.4, 2.6 }, { 0.1, 0.05, 0 }, SH, nil, true)
		stone(head, G, { 0, 19.5, 1.9 }, { 3.0, 0.9, 1.2 }, { 0, -0.3, 0 }, SH, nil, true)
		block(head, G, { 0, 18.6, 2.25 }, { 2.2, 0.55, 0.3 }, DARK)
		for _, x in { 1, -1 } do
			block(head, G, { 0.6 * x, 18.6, 2.38 }, { 0.6, 0.3, 0.15 }, GLOW, NEON)
		end
		seg(head, G, { 0, 19.6, 1.0 }, { 0, 21.0, 1.0 }, 0.9, 0.9, SH[2])
		do
			local outer, inner = crescent(
				at({ 0, 23.2, 1.0 }),
				{ 1, 0, 0 },
				{ 0, 1, 0 },
				2.8 * s,
				math.pi + 0.35,
				2 * math.pi - 0.35,
				1.3 * s,
				12
			)
			fillBetween(head, outer, inner, 0.6 * s, CRESCENT, NEON)
			edge(head, outer, 0.3 * s, 0.7 * s, rgb(255, 236, 150), NEON, { 0, 0, 1 })
		end

		-- Arms and legs of piled stones, craters glowing in them.
		pet:limbPair("LeftArm", "RightArm", at({ 4.8, 15.6, 0 }), function(arm)
			stone(arm, G, { 5.2, 15.6, 0 }, { 3.4, 3.2, 3.4 }, { 0.2, 0.15, -0.2 }, SH, nil, true)
			stone(arm, G, { 5.9, 12.6, 0.2 }, { 2.6, 3.6, 2.8 }, { 0.1, 0, 0.1 }, SH, nil, true)
			stone(arm, G, { 5.4, 13.6, -1.2 }, { 1.6, 1.8, 1.4 }, { 0.5, 0.3, 0.2 }, SH, nil, true)
			crater(arm, at({ 6.9, 15.8, 0.2 }), { 1, 0.3, 0 }, 0.5 * s, RIM, GLOW)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 6.1, 10.8, 0.4 }), function(forearm)
			stone(forearm, G, { 6.2, 8.6, 0.8 }, { 2.8, 4.0, 3.0 }, { -0.1, 0.1, 0.05 }, SH, nil, true)
			stone(forearm, G, { 6.3, 5.6, 1.2 }, { 3.4, 3.0, 3.4 }, { 0.3, 0.1, 0 }, SH, nil, true)
			for k = -1, 1 do
				stone(forearm, G, { 6.3 + k * 1.0, 4.6, 2.7 }, { 0.9, 1.2, 1.0 }, { 0, 0.2, 0 }, SH, nil, true)
			end
			crater(forearm, at({ 7.6, 8.8, 0.8 }), { 1, 0, 0 }, 0.45 * s, RIM, GLOW)
		end, "LeftArm")
		pet:limbPair("LeftLeg", "RightLeg", at({ 2.0, 8.0, 0 }), function(leg)
			stone(leg, G, { 2.2, 5.9, 0.1 }, { 2.8, 4.0, 3.0 }, { 0.1, 0, 0 }, SH, nil, true)
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.3, 4.0, 0.2 }), function(shin)
			stone(shin, G, { 2.4, 2.6, 0.3 }, { 2.6, 2.8, 2.8 }, nil, SH, nil, true)
			stone(shin, G, { 2.4, 0.7, 0.9 }, { 3.2, 1.4, 4.0 }, nil, SH, nil, true)
			crater(shin, at({ 3.72, 2.6, 0.3 }), { 1, 0, 0 }, 0.4 * s, RIM, GLOW)
		end, "LeftLeg")

		pet:light(CORE, 3.2, 40)
		pet:particles("Sparkles", rgb(214, 232, 255), 22)
		pet:aura(rgb(140, 186, 255), rgb(255, 250, 220))
		pet:seat(0, 17.8 * s, -1.4 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Celestial Golem: a tall guardian of white marble and gold. Two great crescent blades rise from its back and sweep
-- out above it, dark as the night sky and set with stars, edged in gold; a radiant star blazes in its chest, and
-- chains of gold hang from it, a star at the end of each; a smooth marble helm with a gold mask, eyes of starlight, a
-- tall crest and a golden halo; layered marble pauldrons, gold gauntlets and greaves, and marble pieces floating
-- beside its hands on threads of light.

Golems.CelestialGolem = {
	name = "Celestial Titan",
	-- Taken out of the Golem Egg at the owner's request (26 Nov 2026).
	shelved = "Eternal",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local MARBLE = rgb(232, 224, 212)
		local MARBLE_DARK = rgb(178, 168, 166)
		local MSH = { MARBLE, rgb(250, 246, 238), MARBLE_DARK, rgb(244, 238, 228) }
		local GSH = { rgb(255, 190, 50), rgb(255, 226, 120), rgb(206, 140, 34), rgb(255, 210, 90) }
		local GOLD = rgb(255, 190, 50)
		local GOLD_DARK = rgb(206, 140, 34)
		local NIGHT = rgb(30, 24, 90)
		local STAR = rgb(255, 248, 210)
		local CORE = rgb(255, 200, 80)

		local F = golemFrame(1.45)
		local G, s, at = F.G, F.s, F.at
		-- A little star: a glowing point with four rays, its face towards `n`.
		local function star(limb: Limb, p: Vec, n: Vec, size: number)
			local a = Kit.squareTo(n)
			local b = vcross(n, a)
			Kit.egg(limb, p, { size * 0.6, size * 0.6, size * 0.4 }, { a, b, n }, STAR, NEON)
			for _, d in { a, b, vscale(a, -1), vscale(b, -1) } do
				Kit.taper(
					limb,
					vadd(p, vscale(d, size * 0.15)),
					vadd(p, vscale(d, size)),
					size * 0.3,
					size * 0.16,
					n,
					STAR,
					NEON
				)
			end
		end

		-- The torso, the star in its chest, and chains of gold hanging from it.
		local body = pet:limb("Body", at({ 0, 9.0, 0 }))
		stone(body, G, { 0, 15.0, 0.3 }, { 6.6, 4.4, 3.8 }, nil, MSH)
		block(body, G, { 0, 12.85, 0.3 }, { 6.4, 0.4, 3.9 }, GOLD)
		block(body, G, { 0, 17.15, 0.3 }, { 6.0, 0.36, 3.6 }, GOLD)
		stone(body, G, { 0, 11.8, 0.1 }, { 4.4, 2.4, 3.0 }, nil, MSH)
		stone(body, G, { 0, 10.2, 0 }, { 3.6, 1.4, 2.6 }, nil, MSH)
		stone(body, G, { 0, 9.0, 0 }, { 5.6, 1.8, 3.4 }, nil, MSH)
		block(body, G, { 0, 10.0, 0 }, { 4.0, 0.5, 2.9 }, GOLD)
		for _, x in { 1, -1 } do
			block(body, G, { 1.4 * x, 7.4, 1.55 }, { 1.9, 2.8, 0.3 }, MARBLE, nil, 0, 0.1, 0)
			block(body, G, { 1.4 * x, 6.1, 1.42 }, { 2.0, 0.3, 0.4 }, GOLD, nil, 0, 0.1, 0)
		end
		Kit.egg(body, at({ 0, 15.0, 2.2 }), vscale({ 2.2, 2.2, 0.8 }, s), nil, CORE, NEON)
		star(body, at({ 0, 15.0, 2.5 }), { 0, 0, 1 }, 1.9 * s)
		for _, x in { -2.3, -0.8, 0.8, 2.3 } do
			local top = at({ x, 12.85, 2.1 })
			local bottom = at({ x * 1.05, 12.85 - 3.0 - math.abs(x) * 0.5, 2.3 })
			chainLinks(body, top, bottom, 5, 0.15 * s, GOLD)
			star(body, vadd(bottom, { 0, -0.3 * s, 0.1 * s }), { 0, 0, 1 }, 0.7 * s)
		end

		-- The blades: crescents rising from its back and sweeping out above it.
		for _, x in { 1, -1 } do
			local origin = at({ 1.6 * x, 16.4, -2.2 })
			block(body, G, { 1.6 * x, 16.4, -1.8 }, { 1.6, 1.8, 1.4 }, GOLD)
			local u = vnorm({ x, 0, -0.12 })
			local v = vnorm({ x * 0.3, 1, -0.18 })
			local n = vnorm(vcross(u, v))
			local r = 7.2 * s
			local from, to = -1.05, 1.15
			local centre = vsub(origin, vscale(vadd(vscale(u, math.cos(from)), vscale(v, math.sin(from))), r))
			local outer, inner = crescent(centre, u, v, r, from, to, 2.6 * s, 12)
			fillBetween(body, outer, inner, 0.4 * s, NIGHT)
			edge(body, outer, 0.55 * s, 0.55 * s, GOLD, nil, n)
			edge(body, inner, 0.36 * s, 0.45 * s, GOLD_DARK, nil, n)
			for k = 3, 11, 2 do
				star(body, vlerp(outer[k], inner[k], 0.45), n, 0.7 * s)
			end
		end

		-- The head: a smooth marble helm, a gold mask with eyes of starlight, a tall crest and a golden halo.
		local head = pet:limb("Head", at({ 0, 17.4, 0.4 }))
		seg(head, G, { 0, 17.0, 0.4 }, { 0, 18.2, 0.6 }, 1.4, 1.4, MARBLE_DARK)
		Kit.egg(head, at({ 0, 19.0, 0.6 }), vscale({ 2.6, 3.0, 2.6 }, s), nil, MARBLE)
		block(head, G, { 0, 18.8, 1.72 }, { 2.0, 1.6, 0.4 }, GOLD)
		for _, x in { 1, -1 } do
			block(head, G, { 0.5 * x, 19.0, 1.95 }, { 0.55, 0.22, 0.12 }, STAR, NEON, 0, 0, -0.12 * x)
		end
		block(head, G, { 0, 18.5, 1.95 }, { 0.25, 0.8, 0.12 }, GOLD_DARK)
		Segmented.plate(head, G, { 0, 20.3, 0.9 }, { 0, 20.4, -0.9 }, { 0, 23.2, -1.9 }, 0.35, MARBLE)
		seg(head, G, { 0, 20.4, 0.9 }, { 0, 23.2, -1.9 }, 0.3, 0.42, GOLD)
		seg(head, G, { 0, 19.6, -0.4 }, { 0, 19.8, -1.3 }, 0.4, 0.4, GOLD)
		loop(
			head,
			ring(at({ 0, 20.0, -1.4 }), { 1, 0, 0 }, { 0, 1, 0 }, 2.1 * s, 18),
			0.3 * s,
			0.3 * s,
			GOLD,
			NEON,
			{ 0, 0, 1 }
		)

		-- Layered pauldrons, marble arms, gold gauntlets, marble pieces floating on threads of light.
		pet:limbPair("LeftArm", "RightArm", at({ 4.0, 16.0, 0.2 }), function(arm)
			for k = 0, 2 do
				stone(
					arm,
					G,
					{ 4.3 + k * 0.35, 16.6 - k * 0.8, 0.2 },
					{ 3.2 - k * 0.3, 0.8, 3.4 - k * 0.3 },
					{ 0, 0, -0.5 + k * 0.15 },
					if k == 1 then GSH else MSH
				)
			end
			seg(arm, G, { 4.4, 15.4, 0.2 }, { 5.2, 11.6, 0.5 }, 1.6, 1.6, MARBLE)
			band(arm, at({ 4.4, 15.4, 0.2 }), at({ 5.2, 11.6, 0.5 }), 0.55, 1.6 * s, 1.6 * s, GOLD, nil, SOLID)
			local piece = at({ 7.2, 17.4, -0.8 })
			Kit.egg(arm, piece, vscale({ 1.3, 1.0, 1.1 }, s), nil, MARBLE)
			seg(arm, W, at({ 5.8, 16.4, -0.2 }), piece, 0.12 * s, 0.12 * s, STAR, NEON)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 5.2, 11.6, 0.5 }), function(forearm)
			Kit.egg(forearm, at({ 5.2, 11.6, 0.5 }), vscale({ 1.9, 1.9, 1.9 }, s), nil, GOLD)
			seg(forearm, G, { 5.2, 11.6, 0.5 }, { 5.6, 7.8, 1.0 }, 1.8, 1.8, MARBLE)
			seg(forearm, G, { 5.45, 9.4, 0.8 }, { 5.6, 7.6, 1.0 }, 2.2, 2.2, GOLD)
			Kit.egg(forearm, at({ 5.65, 6.6, 1.2 }), vscale({ 2.2, 2.4, 2.2 }, s), nil, MARBLE)
			local piece = at({ 7.4, 7.8, 1.6 })
			Kit.egg(forearm, piece, vscale({ 0.9, 0.8, 0.9 }, s), nil, GOLD)
			seg(forearm, W, at({ 6.3, 7.8, 1.1 }), piece, 0.12 * s, 0.12 * s, STAR, NEON)
		end, "LeftArm")

		-- Marble legs, gold knees and greaves, gold toe caps.
		pet:limbPair("LeftLeg", "RightLeg", at({ 1.8, 9.0, 0 }), function(leg)
			seg(leg, G, { 1.8, 9.2, 0 }, { 2.0, 5.0, 0.2 }, 2.0, 2.0, MARBLE)
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.0, 5.0, 0.2 }), function(shin)
			Kit.egg(shin, at({ 2.0, 5.0, 0.2 }), vscale({ 2.1, 2.1, 2.1 }, s), nil, GOLD)
			seg(shin, G, { 2.0, 5.0, 0.2 }, { 2.1, 1.3, 0.4 }, 1.8, 1.8, MARBLE)
			seg(shin, G, { 2.05, 4.2, 0.3 }, { 2.1, 2.2, 0.4 }, 2.1, 2.1, GOLD)
			stone(shin, G, { 2.1, 0.7, 0.9 }, { 2.4, 1.4, 3.6 }, nil, MSH)
			block(shin, G, { 2.1, 0.8, 2.65 }, { 2.2, 1.0, 0.3 }, GOLD)
		end, "LeftLeg")

		pet:light(CORE, 3.6, 44)
		pet:particles("Sparkles", rgb(255, 236, 170), 26)
		pet:aura(GOLD, STAR)
		pet:seat(0, 17.6 * s, -0.8 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Jade Temple Guardian: a stocky temple guardian of carved jade stone under a two-tiered roof of glazed jade tiles with
-- golden eaves curling up at their corners, its rider sitting on top. Under the roof a calm carved face with level
-- glowing eyes and gold ear spools; a round jade medallion on its chest ringed in gold with a glowing spiral cut in it;
-- glowing runes down its sides and moss on its shoulders; and from a gold bracer on each wrist an iron chain dragging a
-- great stone ball along the ground.

Golems.JadeTempleGuardian = {
	name = "Jade Temple Guardian",
	-- Taken out of the Golem Egg at the owner's request (26 Nov 2026); players who had one from the Jungle keep it.
	shelved = "Eternal",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local JSH = { rgb(52, 150, 106), rgb(96, 196, 146), rgb(28, 96, 68), rgb(74, 172, 126) }
		local BALL = { rgb(126, 130, 112), rgb(160, 164, 142), rgb(88, 92, 80), rgb(144, 148, 128) }
		local TILE = rgb(34, 124, 88)
		local TILE_DARK = rgb(18, 80, 56)
		local GOLD = rgb(246, 196, 62)
		local GOLD_DARK = rgb(196, 140, 36)
		local GLOW = rgb(100, 255, 170)
		local MOSS = rgb(92, 156, 60)
		local IRON = rgb(58, 58, 66)
		local DARK = rgb(16, 46, 34)

		local F = golemFrame(1.5)
		local G, s, at = F.G, F.s, F.at
		local function carved(limb: Limb, c: Vec, size: Vec, turn: { number }?)
			stone(limb, G, c, size, turn, JSH)
		end

		-- The torso of carved jade, a gold belt, the medallion, runes down its sides and moss on its shoulders.
		local body = pet:limb("Body", at({ 0, 8, 0 }))
		Kit.egg(body, at({ 0, 12.8, 0 }), vscale({ 7.4, 6.4, 4.4 }, s), nil, GLOW, NEON)
		carved(body, { 0, 13.2, 0 }, { 8.2, 5.6, 5.0 })
		carved(body, { 0, 16.3, -0.2 }, { 7.4, 1.0, 4.4 })
		carved(body, { 0, 9.0, 0 }, { 6.8, 2.4, 4.4 })
		block(body, G, { 0, 10.4, 0 }, { 7.0, 1.0, 4.6 }, GOLD)
		block(body, G, { 0, 10.4, 2.36 }, { 1.2, 1.2, 0.2 }, GLOW, NEON, 0, 0, math.pi / 4)
		Kit.egg(body, at({ 0, 13.4, 2.5 }), vscale({ 4.0, 4.0, 0.6 }, s), nil, JSH[2])
		loop(
			body,
			ring(at({ 0, 13.4, 2.7 }), { 1, 0, 0 }, { 0, 1, 0 }, 2.0 * s, 16),
			0.32 * s,
			0.32 * s,
			GOLD,
			nil,
			{ 0, 0, 1 }
		)
		do
			local points = {}
			for k = 0, 20 do
				local t = k / 20
				local a = t * math.pi * 3.2
				local r = 0.2 + 1.3 * t
				table.insert(points, at({ math.cos(a) * r, 13.4 + math.sin(a) * r, 2.82 }))
			end
			edge(body, points, 0.2 * s, 0.14 * s, GLOW, NEON, { 0, 0, 1 })
		end
		for _, x in { 1, -1 } do
			edge(body, {
				at({ 4.15 * x, 15.4, 1.2 }),
				at({ 4.15 * x, 14.2, 0.4 }),
				at({ 4.15 * x, 13.0, 1.0 }),
				at({ 4.15 * x, 11.6, 0.2 }),
			}, 0.24 * s, 0.24 * s, GLOW, NEON, { x, 0, 0 })
			edge(
				body,
				{ at({ 4.15 * x, 15.2, -1.2 }), at({ 4.15 * x, 13.8, -0.6 }), at({ 4.15 * x, 12.4, -1.4 }) },
				0.24 * s,
				0.24 * s,
				GLOW,
				NEON,
				{ x, 0, 0 }
			)
			block(body, G, { 2.6 * x, 16.86, -0.4 }, { 2.4, 0.3, 3.2 }, MOSS)
		end

		-- Gold posts on its shoulders holding up a two-tiered roof of glazed tiles, golden eaves curling up at their
		-- corners, and a flat top where its rider sits.
		for _, x in { 1, -1 } do
			for _, z in { 1, -1 } do
				seg(body, G, { 3.0 * x, 16.4, 1.7 * z }, { 3.0 * x, 19.1, 1.7 * z }, 0.6, 0.6, GOLD)
			end
		end
		local function tier(y: number, half: number, rise: number, top: number)
			local centre = { 0, y, 0.2 }
			block(body, G, { 0, y - 0.1, 0.2 }, { half * 1.8, 0.3, half * 1.8 }, TILE_DARK)
			for side = 0, 3 do
				local a = side * math.pi / 2
				local out = { math.sin(a), 0, math.cos(a) }
				local along = { math.cos(a), 0, -math.sin(a) }
				local inner = vadd(vadd(centre, { 0, rise, 0 }), vscale(out, top))
				local eave = vadd(centre, vscale(out, half))
				local il, ir = at(vadd(inner, vscale(along, -top))), at(vadd(inner, vscale(along, top)))
				local ol, orr = at(vadd(eave, vscale(along, -half))), at(vadd(eave, vscale(along, half)))
				Kit.triangle(body, il, ir, orr, 0.5 * s, TILE)
				Kit.triangle(body, il, orr, ol, 0.5 * s, TILE)
				for k = -2, 2 do
					local f = k / 3
					seg(
						body,
						W,
						vlerp(il, ir, 0.5 + f * 0.5),
						vlerp(ol, orr, 0.5 + f * 0.5),
						0.3 * s,
						0.4 * s,
						TILE_DARK
					)
				end
				seg(body, W, ol, orr, 0.5 * s, 0.5 * s, GOLD, nil, nil, 0.4 * s)
				local corner = vadd(eave, vscale(along, half))
				local curl = {
					corner,
					vadd(corner, vscale(vadd(out, along), 0.5)),
					vadd(corner, vadd(vscale(vadd(out, along), 0.9), { 0, 0.6, 0 })),
					vadd(corner, vadd(vscale(vadd(out, along), 1.0), { 0, 1.5, 0 })),
				}
				Segmented.horn(body, G, curl, 0.6, GOLD, nil, GOLD_DARK)
			end
		end
		tier(19.2, 6.4, 2.3, 1.6)
		block(body, G, { 0, 21.8, 0.2 }, { 3.4, 0.8, 3.4 }, TILE_DARK)
		tier(22.0, 3.8, 1.4, 1.8)
		block(body, G, { 0, 23.45, 0.2 }, { 3.6, 0.3, 3.6 }, GOLD)
		for _, x in { 1, -1 } do
			for _, z in { 1, -1 } do
				Kit.egg(body, at({ 1.75 * x, 23.75, 0.2 + 1.75 * z }), vscale({ 0.5, 0.5, 0.5 }, s), nil, GLOW, NEON)
			end
		end

		-- The face under the roof: level glowing eyes, a straight brow, a closed mouth, gold ear spools.
		local head = pet:limb("Head", at({ 0, 16.4, 0.6 }))
		carved(head, { 0, 17.6, 0.9 }, { 3.4, 2.6, 2.8 })
		block(head, G, { 0, 18.4, 2.35 }, { 3.4, 0.6, 0.5 }, JSH[3])
		for _, x in { 1, -1 } do
			block(head, G, { 0.75 * x, 17.85, 2.3 }, { 1.0, 0.5, 0.15 }, DARK)
			block(head, G, { 0.75 * x, 17.85, 2.38 }, { 0.8, 0.32, 0.12 }, GLOW, NEON)
			Kit.egg(head, at({ 1.85 * x, 17.6, 0.9 }), vscale({ 0.4, 0.9, 0.9 }, s), nil, GOLD)
		end
		block(head, G, { 0, 17.3, 2.45 }, { 0.6, 0.9, 0.4 }, JSH[1])
		block(head, G, { 0, 16.7, 2.32 }, { 1.6, 0.22, 0.2 }, JSH[3])

		-- Great arms of carved jade, gold bracers, and chains dragging stone balls.
		pet:limbPair("LeftArm", "RightArm", at({ 4.6, 15.0, 0 }), function(arm)
			carved(arm, { 5.0, 15.0, 0 }, { 3.6, 3.6, 3.8 }, { 0, 0, -0.15 })
			block(arm, G, { 5.0, 16.85, 0 }, { 2.4, 0.3, 2.6 }, MOSS, nil, 0, 0, -0.15)
			carved(arm, { 5.6, 12.0, 0.3 }, { 2.8, 4.2, 3.0 }, { 0.05, 0, 0.1 })
			edge(
				arm,
				{ at({ 7.05, 13.4, 0.2 }), at({ 7.1, 12.4, 0.8 }), at({ 7.05, 11.4, 0.1 }) },
				0.22 * s,
				0.22 * s,
				GLOW,
				NEON,
				{ 1, 0, 0 }
			)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 5.9, 10.0, 0.5 }), function(forearm)
			carved(forearm, { 6.0, 7.8, 0.8 }, { 3.0, 4.6, 3.2 }, { -0.05, 0.08, 0.04 })
			block(forearm, G, { 6.0, 6.4, 0.9 }, { 3.4, 1.0, 3.6 }, GOLD)
			carved(forearm, { 6.1, 4.4, 1.2 }, { 3.2, 2.8, 3.2 }, { 0.2, 0, 0 })
			chainLinks(forearm, at({ 7.6, 6.3, 1.0 }), at({ 8.4, 2.6, 2.0 }), 5, 0.2 * s, IRON)
			local ball = at({ 8.5, 1.4, 2.2 })
			Kit.egg(forearm, ball, vscale({ 2.8, 2.8, 2.8 }, s), nil, BALL[1])
			for k = 0, 3 do
				local a = k / 4 * math.pi * 2
				stone(
					forearm,
					G,
					{ 8.5 + math.cos(a) * 1.2, 1.6 + (k % 2) * 0.5, 2.2 + math.sin(a) * 1.2 },
					{ 1.0, 0.9, 1.0 },
					{ a, 0.3, 0.2 },
					BALL,
					nil,
					true
				)
			end
		end, "LeftArm")

		-- Stout legs, gold anklets, broad feet.
		pet:limbPair("LeftLeg", "RightLeg", at({ 2.2, 8.4, 0 }), function(leg)
			carved(leg, { 2.4, 6.3, 0.1 }, { 3.2, 4.2, 3.4 })
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.4, 4.4, 0.2 }), function(shin)
			carved(shin, { 2.5, 2.8, 0.3 }, { 3.0, 3.0, 3.2 })
			block(shin, G, { 2.5, 1.6, 0.3 }, { 3.2, 0.6, 3.4 }, GOLD)
			carved(shin, { 2.6, 0.7, 0.9 }, { 3.6, 1.4, 4.4 })
		end, "LeftLeg")

		pet:light(GLOW, 3, 40)
		pet:particles("Fireflies", rgb(170, 255, 190), 18)
		pet:aura(GLOW, GOLD)
		pet:seat(0, 23.7 * s, 0.2 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Fortress Golem: a walking castle whose keep is its body and its face: two arrow slits blazing with firelight for
-- eyes under scowling brows of stone, its gate for a mouth with an iron portcullis for teeth and firelight behind,
-- blue banners either side, ivy on its walls, battlements round its top where its rider sits behind a little watch
-- turret flying a flag; round towers for shoulders under red spires flying flags; arms of rough stone, fists with iron
-- knuckle plates, and stubby legs on broad footings.

Golems.FortressGolem = {
	name = "Fortress Titan",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local WALL = { rgb(150, 146, 140), rgb(190, 184, 174), rgb(100, 96, 96), rgb(168, 162, 154) }
		local ROCK = { rgb(124, 120, 116), rgb(162, 156, 148), rgb(84, 80, 80), rgb(140, 134, 128) }
		local COURSE = rgb(108, 104, 102)
		local IVY = rgb(80, 140, 60)
		local TORCH = rgb(255, 160, 50)
		local ROOF = rgb(200, 54, 46)
		local BANNER = rgb(40, 72, 186)
		local GOLD = rgb(255, 200, 60)
		local IRON = rgb(46, 46, 54)
		local WOOD = rgb(120, 80, 46)
		local DARK = rgb(28, 24, 26)

		local F = golemFrame(1.5)
		local G, s, at = F.G, F.s, F.at
		local function wall(limb: Limb, c: Vec, size: Vec, turn: { number }?)
			stone(limb, G, c, size, turn, WALL)
		end
		local function rock(limb: Limb, c: Vec, size: Vec, turn: { number }?)
			stone(limb, G, c, size, turn, ROCK, nil, true)
		end

		-- The keep, courses of stone across its walls, battlements round its top.
		local body = pet:limb("Body", at({ 0, 7.5, 0 }))
		Kit.egg(body, at({ 0, 13.0, 0 }), vscale({ 9.0, 7.0, 6.0 }, s), nil, TORCH, NEON)
		wall(body, { 0, 13.5, 0 }, { 10.0, 8.0, 7.0 })
		for k = 1, 4 do
			local y = 9.5 + k * 1.6
			block(body, G, { 0, y, 3.52 }, { 9.8, 0.14, 0.1 }, COURSE)
			block(body, G, { 0, y, -3.52 }, { 9.8, 0.14, 0.1 }, COURSE)
			block(body, G, { 5.02, y, 0 }, { 0.1, 0.14, 6.8 }, COURSE)
			block(body, G, { -5.02, y, 0 }, { 0.1, 0.14, 6.8 }, COURSE)
		end
		battlements(body, at({ 0, 13.5, 0 }), vscale({ 5.0, 4.0, 3.5 }, s), 1.0 * s, 1.8 * s, WALL[1], WALL[2])
		rock(body, { 0, 8.8, 0 }, { 8.0, 2.4, 5.6 })
		-- The gate: firelight behind an iron portcullis whose spikes are its teeth, an arch of pale stone round it.
		block(body, G, { 0, 11.5, 3.42 }, { 4.0, 3.4, 0.2 }, TORCH, NEON)
		for k = -3, 3 do
			local x = k * 0.6
			seg(body, G, { x, 13.3, 3.62 }, { x, 10.3, 3.62 }, 0.22, 0.22, IRON)
			spike(body, G, { x, 10.4, 3.62 }, { x, 9.7, 3.62 }, 0.3, 0.24, { 0, 0, 1 }, IRON)
		end
		for _, y in { 12.6, 11.4 } do
			seg(body, G, { -2.0, y, 3.66 }, { 2.0, y, 3.66 }, 0.2, 0.2, IRON)
		end
		for k = 0, 8 do
			local a0, a1 = math.pi * k / 9, math.pi * (k + 1) / 9
			seg(
				body,
				G,
				{ 2.3 * math.cos(a0), 13.0 + 1.2 * math.sin(a0), 3.6 },
				{ 2.3 * math.cos(a1), 13.0 + 1.2 * math.sin(a1), 3.6 },
				0.6,
				0.6,
				WALL[2],
				nil,
				{ 0, 0, 1 }
			)
		end
		-- Jambs of the gate, banners either side of it, and ivy climbing its walls.
		for _, x in { 1, -1 } do
			block(body, G, { 2.3 * x, 11.4, 3.6 }, { 0.6, 3.4, 0.6 }, WALL[2])
			block(body, G, { 3.75 * x, 13.0, 3.62 }, { 1.3, 3.2, 0.12 }, BANNER)
			block(body, G, { 3.75 * x, 14.7, 3.66 }, { 1.6, 0.25, 0.25 }, WOOD)
			block(body, G, { 3.75 * x, 13.4, 3.7 }, { 0.6, 0.6, 0.06 }, GOLD, nil, 0, 0, math.pi / 4)
			spike(body, G, { 3.75 * x, 11.45, 3.62 }, { 3.75 * x, 10.8, 3.62 }, 1.3, 0.12, { 0, 0, 1 }, BANNER)
		end
		for k = 0, 6 do
			block(body, G, { -4.5 + (k % 2) * 0.5, 16.6 - k * 0.95, 3.56 }, { 0.9, 0.9, 0.16 }, IVY, nil, 0, 0, k * 0.7)
			block(body, G, { 5.06, 16.2 - k * 0.9, -1.8 + (k % 2) * 0.5 }, { 0.16, 0.9, 0.9 }, IVY, nil, k * 0.7)
		end

		-- The face's eyes and brows, and the watch turret on its top.
		local head = pet:limb("Head", at({ 0, 16.0, 2.6 }))
		for _, x in { 1, -1 } do
			block(head, G, { 2.4 * x, 15.4, 3.58 }, { 1.0, 2.4, 0.2 }, DARK)
			block(head, G, { 2.4 * x, 15.4, 3.66 }, { 0.5, 1.9, 0.12 }, TORCH, NEON)
			block(head, G, { 2.4 * x, 15.7, 3.7 }, { 1.2, 0.3, 0.12 }, TORCH, NEON)
			block(head, G, { 2.3 * x, 16.95, 3.75 }, { 2.6, 0.6, 0.6 }, WALL[2], nil, 0, 0, -0.22 * x)
		end
		wall(head, { 0, 18.8, 2.2 }, { 2.4, 2.6, 2.4 })
		block(head, G, { 0, 18.9, 3.42 }, { 0.5, 1.0, 0.1 }, TORCH, NEON)
		battlements(head, at({ 0, 18.8, 2.2 }), vscale({ 1.2, 1.3, 1.2 }, s), 0.5 * s, 1.0 * s, WALL[1], WALL[2])
		flag(head, at({ 0, 20.1, 2.2 }), 2.6 * s, 1.6 * s, { 0, 0, -1 }, WOOD, BANNER, GOLD)

		-- Round towers for shoulders under red spires flying flags; arms of rough stone; fists with iron knuckles.
		pet:limbPair("LeftArm", "RightArm", at({ 5.4, 15.4, 0 }), function(arm)
			Segmented.pillar(
				arm,
				G,
				{ 6.6, 11.6, 0 },
				{ 6.6, 18.0, 0 },
				2.1,
				2.0,
				4,
				9,
				rockStyle(0.5 * s, 41, TORCH, nil, nil, function(t: Tile): (Color?, string?)
					return if Kit.noise(t.at) < 0.3 then WALL[3] else WALL[1], nil
				end)
			)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				block(
					arm,
					G,
					{ 6.6 + math.cos(a) * 2.0, 18.35, math.sin(a) * 2.0 },
					{ 0.8, 0.8, 0.8 },
					WALL[2],
					nil,
					-a
				)
			end
			spire(arm, at({ 6.6, 18.2, 0 }), 4.4 * s, 4.4 * s, 5, ROOF, GOLD)
			flag(arm, at({ 6.6, 21.4, 0 }), 1.8 * s, 1.3 * s, { 1, 0, -0.4 }, WOOD, GOLD)
			block(arm, G, { 8.62, 15.0, 0 }, { 0.14, 1.4, 0.35 }, TORCH, NEON)
			block(arm, G, { 8.6, 12.6, 0 }, { 0.14, 1.2, 0.3 }, TORCH, NEON)
			rock(arm, { 6.8, 11.0, 0.3 }, { 3.0, 2.4, 3.2 })
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 6.8, 11.0, 0.4 }), function(forearm)
			rock(forearm, { 7.0, 8.6, 0.8 }, { 3.2, 4.8, 3.4 }, { 0.05, 0.08, 0.04 })
			rock(forearm, { 7.1, 5.0, 1.3 }, { 4.0, 3.4, 4.0 })
			block(forearm, G, { 7.1, 5.4, 3.35 }, { 3.4, 1.2, 0.3 }, IRON)
			for k = -1, 1 do
				Kit.egg(forearm, at({ 7.1 + k * 1.0, 5.4, 3.55 }), vscale({ 0.4, 0.4, 0.3 }, s), nil, GOLD)
			end
		end, "LeftArm")

		pet:limbPair("LeftLeg", "RightLeg", at({ 2.8, 8.0, 0 }), function(leg)
			rock(leg, { 3.0, 6.0, 0.2 }, { 3.4, 4.2, 4.0 })
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 3.0, 4.0, 0.3 }), function(shin)
			rock(shin, { 3.1, 2.6, 0.5 }, { 3.6, 3.0, 4.2 })
			wall(shin, { 3.2, 0.7, 1.0 }, { 4.6, 1.4, 5.6 })
		end, "LeftLeg")

		pet:light(TORCH, 3, 40)
		pet:particles("Embers", rgb(255, 190, 90), 14)
		pet:aura(rgb(255, 170, 70), GOLD)
		pet:seat(0, 17.9 * s, -1.2 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Clockwork Golem: a golem of brass and copper. A great clock face in its chest under glass, furnace light round its
-- rim; a huge cog standing behind its shoulders like a halo with a smaller one turning beside it, where its rider sits;
-- steam stacks puffing; a domed head with one great glowing lens of an eye, a grille of a mouth and an antenna; piston
-- arms with gears in their forearms and pincers for hands; legs of coiled springs on round boots.

Golems.ClockworkGolem = {
	name = "Clockwork Titan",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local BRASS = rgb(218, 166, 66)
		local BRASS_DARK = rgb(160, 110, 40)
		local COPPER = rgb(204, 110, 62)
		local COPPER_DARK = rgb(140, 70, 38)
		local STEEL = rgb(110, 114, 126)
		local STEEL_DARK = rgb(58, 60, 70)
		local IVORY = rgb(246, 234, 206)
		local INK = rgb(40, 30, 26)
		local FURNACE = rgb(255, 160, 40)
		local LENS = rgb(80, 230, 255)
		local PANE = rgb(190, 220, 230)
		local STEAM = rgb(228, 232, 238)
		local STEAM_DARK = rgb(176, 182, 192)

		local F = golemFrame(1.3)
		local G, s, at = F.G, F.s, F.at
		local I = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }

		-- The barrel of its body, banded in copper and riveted.
		local body = pet:limb("Body", at({ 0, 8, 0 }))
		Kit.egg(body, at({ 0, 13.4, 0 }), vscale({ 8.2, 7.8, 6.2 }, s), nil, BRASS)
		Kit.egg(body, at({ 0, 9.6, 0 }), vscale({ 5.4, 3.2, 4.4 }, s), nil, COPPER)
		for _, y in { 11.2, 15.6 } do
			local hoop = ring(at({ 0, y, 0 }), { 3.42 * s, 0, 0 }, { 0, 0, 2.6 * s }, 1, 22)
			loop(body, hoop, 0.45 * s, 0.45 * s, COPPER_DARK, nil, { 0, 1, 0 })
			for k = 1, #hoop, 2 do
				Kit.egg(body, vadd(hoop[k], { 0, 0.3 * s, 0 }), vscale({ 0.36, 0.36, 0.36 }, s), nil, BRASS_DARK)
			end
		end
		-- The clock face: an ivory dial in a brass bezel, a ring of furnace light inside it, hour marks, hands, glass.
		Kit.egg(body, at({ 0, 13.6, 3.0 }), vscale({ 5.4, 5.4, 0.6 }, s), nil, IVORY)
		loop(
			body,
			ring(at({ 0, 13.6, 3.15 }), { 1, 0, 0 }, { 0, 1, 0 }, 2.75 * s, 22),
			0.5 * s,
			0.4 * s,
			BRASS_DARK,
			nil,
			{ 0, 0, 1 }
		)
		loop(
			body,
			ring(at({ 0, 13.6, 3.2 }), { 1, 0, 0 }, { 0, 1, 0 }, 2.42 * s, 22),
			0.14 * s,
			0.14 * s,
			FURNACE,
			NEON,
			{ 0, 0, 1 }
		)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local long = if k % 3 == 0 then 0.8 else 0.45
			local d = { math.sin(a), math.cos(a), 0 }
			seg(
				body,
				G,
				vadd({ 0, 13.6, 3.3 }, vscale(d, 2.1 - long)),
				vadd({ 0, 13.6, 3.3 }, vscale(d, 2.1)),
				0.2,
				0.12,
				INK,
				nil,
				{ 0, 0, 1 }
			)
		end
		seg(body, G, { 0, 13.6, 3.38 }, { -1.0, 14.3, 3.38 }, 0.32, 0.12, INK, nil, { 0, 0, 1 })
		seg(body, G, { 0, 13.6, 3.42 }, { 1.2, 15.2, 3.42 }, 0.22, 0.12, INK, nil, { 0, 0, 1 })
		Kit.egg(body, at({ 0, 13.6, 3.45 }), vscale({ 0.45, 0.45, 0.25 }, s), nil, BRASS)
		body:part(at({ 0, 13.6, 3.5 }), vscale({ 4.8, 4.8, 0.12 }, s), I, PANE, GLASS, 0.7, "Ball")
		-- A huge cog behind its shoulders with a smaller one beside it, and steam stacks puffing.
		-- Three open gears meshing behind its shoulders, finely toothed and spoked, on struts from a steel axle.
		seg(body, G, { 0, 15.6, -2.4 }, { 0, 17.6, -3.9 }, 1.0, 1.0, STEEL)
		fineGear(body, at({ 0, 17.6, -3.8 }), { 0, 0, -1 }, 5.0 * s, 26, 0.6 * s, BRASS, BRASS_DARK)
		fineGear(body, at({ 5.3, 21.6, -3.9 }), { 0, 0, -1 }, 2.4 * s, 14, 0.5 * s, COPPER, COPPER_DARK, 0.11)
		fineGear(body, at({ -4.6, 21.5, -3.9 }), { 0, 0, -1 }, 1.7 * s, 10, 0.45 * s, STEEL, STEEL_DARK, 0.2)
		for _, p in { { 5.3, 21.6 }, { -4.6, 21.5 } } do
			seg(body, G, { 0, 17.6, -4.45 }, { p[1], p[2], -4.45 }, 0.3, 0.3, STEEL_DARK)
		end
		for _, x in { 1, -1 } do
			seg(body, G, { 2.4 * x, 16.2, -1.4 }, { 2.7 * x, 19.6, -1.6 }, 0.8, 0.8, STEEL_DARK)
			Kit.egg(body, at({ 2.7 * x, 19.7, -1.6 }), vscale({ 1.2, 0.5, 1.2 }, s), nil, BRASS_DARK)
			puff(body, at({ 2.8 * x, 20.6, -1.7 }), vscale({ 1.2, 0.9, 1.2 }, s), 5, { STEAM_DARK, STEAM }, 3 + x)
			gear(body, at({ 2.72 * x, 9.6, 0 }), { x, 0, 0 }, 0.9 * s, 8, BRASS, COPPER_DARK, x)
		end

		-- A domed head: one great glowing lens of an eye, a grille of a mouth, an antenna.
		local head = pet:limb("Head", at({ 0, 17.0, 1.0 }))
		seg(head, G, { 0, 16.6, 0.9 }, { 0, 17.8, 1.1 }, 1.3, 1.3, STEEL_DARK)
		Kit.egg(head, at({ 0, 18.8, 1.2 }), vscale({ 3.0, 2.8, 2.8 }, s), nil, BRASS)
		Kit.egg(head, at({ 0, 19.8, 1.1 }), vscale({ 1.8, 1.0, 1.8 }, s), nil, COPPER)
		loop(
			head,
			ring(at({ 0, 18.8, 2.5 }), { 1, 0, 0 }, { 0, 1, 0 }, 0.85 * s, 12),
			0.32 * s,
			0.36 * s,
			BRASS_DARK,
			nil,
			{ 0, 0, 1 }
		)
		Kit.egg(head, at({ 0, 18.8, 2.55 }), vscale({ 1.4, 1.4, 0.4 }, s), nil, LENS, NEON)
		Kit.egg(head, at({ 0, 18.8, 2.68 }), vscale({ 0.5, 0.5, 0.25 }, s), nil, rgb(230, 255, 255), NEON)
		for k = 0, 2 do
			block(head, G, { 0, 17.85 - k * 0.22, 2.35 - k * 0.08 }, { 1.2, 0.1, 0.2 }, INK)
		end
		seg(head, G, { 0, 20.2, 1.0 }, { 0, 21.4, 0.9 }, 0.16, 0.16, STEEL)
		Kit.egg(head, at({ 0, 21.5, 0.9 }), vscale({ 0.5, 0.5, 0.5 }, s), nil, FURNACE, NEON)
		for _, x in { 1, -1 } do
			gear(head, at({ 1.5 * x, 18.8, 1.2 }), { x, 0, 0 }, 0.55 * s, 7, COPPER, BRASS_DARK)
		end

		-- Piston arms, gears turning in the forearms, pincers for hands.
		pet:limbPair("LeftArm", "RightArm", at({ 4.4, 15.6, 0 }), function(arm)
			Kit.egg(arm, at({ 4.7, 15.6, 0 }), vscale({ 3.2, 3.0, 3.2 }, s), nil, COPPER)
			seg(arm, G, { 5.0, 14.6, 0.1 }, { 5.8, 11.0, 0.4 }, 1.3, 1.3, STEEL)
			seg(arm, G, { 5.2, 13.8, 0.1 }, { 5.7, 11.8, 0.4 }, 1.8, 1.8, BRASS)
			band(arm, at({ 5.2, 13.8, 0.1 }), at({ 5.7, 11.8, 0.4 }), 0.5, 1.8 * s, 1.8 * s, COPPER_DARK, nil, SOLID)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 5.8, 11.0, 0.4 }), function(forearm)
			Kit.egg(forearm, at({ 5.8, 11.0, 0.4 }), vscale({ 1.9, 1.9, 1.9 }, s), nil, COPPER_DARK)
			seg(forearm, G, { 5.8, 11.0, 0.4 }, { 6.2, 7.0, 1.0 }, 2.2, 2.2, BRASS)
			band(forearm, at({ 5.8, 11.0, 0.4 }), at({ 6.2, 7.0, 1.0 }), 0.62, 2.2 * s, 2.2 * s, FURNACE)
			gear(forearm, at({ 7.3, 9.0, 0.7 }), { 1, 0, 0 }, 0.9 * s, 8, COPPER, BRASS_DARK)
			Kit.egg(forearm, at({ 6.25, 6.4, 1.1 }), vscale({ 1.8, 1.4, 1.8 }, s), nil, STEEL_DARK)
			for _, z in { 1, -1 } do
				local root = { 6.25, 6.0, 1.1 + 0.5 * z }
				local knuckle = { 6.3, 4.8, 1.1 + 1.2 * z }
				local tip = { 6.3, 3.6, 1.1 + 0.4 * z }
				seg(forearm, G, root, knuckle, 0.55, 0.55, STEEL)
				spike(forearm, G, knuckle, tip, 0.55, 0.45, { 1, 0, 0 }, STEEL_DARK)
			end
		end, "LeftArm")

		-- Legs of coiled springs round steel rods, on round boots.
		pet:limbPair("LeftLeg", "RightLeg", at({ 2.0, 8.2, 0 }), function(leg)
			seg(leg, G, { 2.0, 8.4, 0 }, { 2.2, 4.6, 0.2 }, 1.4, 1.4, STEEL)
			seg(leg, G, { 2.05, 7.8, 0.05 }, { 2.15, 5.6, 0.15 }, 2.0, 2.0, BRASS)
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.2, 4.6, 0.2 }), function(shin)
			Kit.egg(shin, at({ 2.2, 4.6, 0.2 }), vscale({ 2.0, 2.0, 2.0 }, s), nil, COPPER_DARK)
			local coil = {}
			for k = 0, 16 do
				local a = k / 16 * math.pi * 8
				table.insert(coil, at({ 2.2 + math.cos(a) * 0.8, 4.0 - k * 0.15, 0.3 + math.sin(a) * 0.8 }))
			end
			edge(shin, coil, 0.28 * s, 0.28 * s, COPPER)
			seg(shin, G, { 2.2, 4.4, 0.3 }, { 2.25, 1.4, 0.4 }, 0.8, 0.8, STEEL_DARK)
			Kit.egg(shin, at({ 2.3, 0.9, 0.9 }), vscale({ 2.8, 1.8, 3.8 }, s), nil, COPPER_DARK)
			block(shin, G, { 2.3, 0.6, 2.5 }, { 2.4, 0.9, 0.6 }, BRASS)
		end, "LeftLeg")

		pet:light(FURNACE, 2.4, 26)
		pet:particles("Sparkles", rgb(255, 200, 120), 12)
		pet:aura(FURNACE, LENS)
		pet:seat(0, 17.8 * s, -0.8 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Lava Golem (drawn first as a new look to compare with its old one, 26 Nov 2026; the owner made it the Lava Golem's
-- look on 27 Nov 2026 and had its old shape reused for other golems, below): a hunched golem of rough black obsidian,
-- lava glowing in every gap and running in cracks, carrying a volcano on its back: a cone of crusted rock erupting
-- fire from its crater, lava pouring down its sides; obsidian shards bursting from its hunch, shoulders and forearms,
-- tipped with fire; a low head with narrow blazing eyes and a jaw full of lava dripping from its teeth; huge fists
-- with glowing knuckles.

Golems.LavaGolem = {
	name = "Lava Titan",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local OBS = { rgb(40, 32, 46), rgb(84, 70, 96), rgb(22, 18, 26), rgb(62, 52, 72) }
		local CRUST = { rgb(70, 58, 56), rgb(110, 94, 88), rgb(40, 34, 34), rgb(90, 76, 72) }
		local LAVA = rgb(255, 110, 24)
		local HOT = rgb(255, 210, 80)
		local MAGMA = rgb(200, 50, 20)
		local SHARD = rgb(30, 22, 40)
		local SHARD_TIP = rgb(255, 120, 30)

		local F = golemFrame(1.3)
		local G, s, at = F.G, F.s, F.at
		local function rock(limb: Limb, c: Vec, size: Vec, turn: { number }?, shades: { Color }?)
			stone(limb, G, c, size, turn, shades or OBS, nil, true)
		end
		local function crackle(limb: Limb, points: { Vec }, w: number)
			local world = {}
			for _, p in points do
				table.insert(world, at(p))
			end
			edge(limb, world, w * s, w * s, LAVA, NEON)
		end
		local function shards(limb: Limb, base: Vec, dir: Vec, size: number, count: number, seed: number)
			Kit.crystalCluster(limb, T1, at(base), dir, size * s, count, SHARD, SHARD_TIP, GLASS, NEON, seed)
		end

		-- The hunched body, lava glowing through its gaps and running in cracks down its chest.
		local body = pet:limb("Body", at({ 0, 7.5, 0 }))
		Kit.egg(body, at({ 0, 13.0, 0 }), vscale({ 9.0, 7.6, 6.4 }, s), nil, LAVA, NEON)
		rock(body, { 0, 14.2, 0.4 }, { 9.4, 5.2, 6.4 }, { 0, 0.2, 0 })
		rock(body, { 0, 10.8, 0.6 }, { 6.6, 3.4, 4.8 })
		rock(body, { 0, 8.4, 0 }, { 6.8, 2.4, 4.6 })
		for _, x in { 1, -1 } do
			rock(body, { 3.8 * x, 13.0, -1.0 }, { 3.0, 4.6, 4.4 }, { 0.2 * x, 0.1, 0.1 * x })
			crackle(
				body,
				{ { 2.6 * x, 15.8, 3.62 }, { 1.8 * x, 14.6, 3.7 }, { 2.4 * x, 13.4, 3.66 }, { 1.6 * x, 12.0, 3.5 } },
				0.3
			)
		end
		-- The volcano on its back, erupting.
		for k, c in { { 16.4, 7.6, 5.4 }, { 18.2, 6.0, 4.2 }, { 19.8, 4.4, 3.2 }, { 21.2, 3.0, 2.4 } } do
			rock(body, { 0, c[1], -2.6 - k * 0.15 }, { c[2], 1.9, c[3] }, { k * 0.35, 0, 0 }, CRUST)
		end
		local vent = at({ 0, 22.3, -3.2 })
		Kit.egg(body, vent, vscale({ 2.0, 0.5, 1.6 }, s), nil, HOT, NEON)
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			rock(body, { math.cos(a) * 1.3, 22.2, -3.2 + math.sin(a) * 1.0 }, { 0.9, 0.8, 0.9 }, { a, 0, 0 }, CRUST)
		end
		body:fire(vadd(vent, { 0, 0.6 * s, 0 }), 4 * s, rgb(255, 96, 20), rgb(255, 214, 70))
		for _, x in { 1, -1 } do
			crackle(body, {
				{ 0.4 * x, 22.0, -2.4 },
				{ 1.4 * x, 20.6, -1.9 },
				{ 1.9 * x, 19.2, -2.2 },
				{ 3.0 * x, 17.6, -1.7 },
				{ 3.6 * x, 16.2, -1.2 },
			}, 0.42)
			shards(body, { 3.4 * x, 17.0, -0.8 }, { 0.6 * x, 1, -0.3 }, 3.2, 3, 2 + x)
			shards(body, { 4.6 * x, 15.6, -2.2 }, { x, 0.6, -0.5 }, 2.4, 2, 5 + x)
		end
		crackle(body, { { 0, 22.0, -4.2 }, { 0.3, 20.4, -4.6 }, { -0.2, 18.8, -5.0 }, { 0.2, 17.0, -5.0 } }, 0.42)

		-- The head: narrow blazing eyes, a jaw full of lava dripping from its teeth.
		local head = pet:limb("Head", at({ 0, 14.0, 3.4 }))
		rock(head, { 0, 15.0, 4.2 }, { 4.4, 2.0, 2.6 }, { 0, -0.2, 0 })
		for _, x in { 1, -1 } do
			block(head, G, { 1.1 * x, 14.3, 5.35 }, { 1.2, 0.36, 0.3 }, HOT, NEON, 0, 0, -0.18 * x)
		end
		rock(head, { 0, 12.2, 4.5 }, { 3.8, 1.6, 2.2 })
		block(head, G, { 0, 13.3, 4.9 }, { 3.4, 0.9, 1.4 }, MAGMA)
		block(head, G, { 0, 13.3, 5.3 }, { 3.0, 0.6, 0.8 }, LAVA, NEON)
		for k = -2, 2 do
			spike(head, G, { k * 0.65, 13.75, 5.5 }, { k * 0.65, 13.1, 5.55 }, 0.4, 0.3, { 0, 0, 1 }, OBS[2])
		end
		for _, d in { { -0.8, 1.4 }, { 0.1, 1.9 }, { 0.9, 1.2 } } do
			spike(head, G, { d[1], 11.5, 5.4 }, { d[1] + 0.05, 11.5 - d[2], 5.45 }, 0.45, 0.4, { 0, 0, 1 }, HOT, NEON)
		end

		-- Huge arms, shards bursting from them, fists with glowing knuckles.
		pet:limbPair("LeftArm", "RightArm", at({ 5.2, 15.4, 0 }), function(arm)
			rock(arm, { 5.8, 15.4, 0 }, { 4.0, 3.8, 4.2 }, { 0, 0, -0.2 })
			rock(arm, { 6.6, 12.0, 0.6 }, { 3.0, 4.6, 3.2 }, { 0.1, 0, 0.12 })
			shards(arm, { 6.4, 17.0, -0.2 }, { 0.6, 1, -0.4 }, 3.0, 3, 11)
			crackle(arm, { { 8.0, 13.6, 0.6 }, { 8.2, 12.4, 0.9 }, { 7.9, 11.0, 0.7 } }, 0.26)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 7.0, 9.8, 0.8 }), function(forearm)
			rock(forearm, { 7.3, 7.2, 1.2 }, { 3.6, 5.2, 3.8 }, { 0.1, 0.12, 0.05 })
			shards(forearm, { 8.8, 8.4, 0.8 }, { 1, 0.5, -0.4 }, 2.2, 2, 13)
			rock(forearm, { 7.4, 3.2, 1.8 }, { 4.4, 3.4, 4.6 })
			for k = -1, 1 do
				rock(forearm, { 7.4 + k * 1.3, 2.0, 3.9 }, { 1.1, 1.6, 1.4 }, { 0, 0.3, 0 })
				Kit.egg(forearm, at({ 7.4 + k * 1.3, 2.2, 4.65 }), vscale({ 0.6, 0.5, 0.3 }, s), nil, LAVA, NEON)
			end
			spike(forearm, G, { 7.6, 1.6, 2.8 }, { 7.7, 0.4, 2.9 }, 0.6, 0.5, { 0, 0, 1 }, HOT, NEON)
		end, "LeftArm")

		pet:limbPair("LeftLeg", "RightLeg", at({ 2.6, 8.0, 0 }), function(leg)
			rock(leg, { 2.8, 6.0, 0.2 }, { 3.4, 4.2, 3.8 })
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.8, 4.0, 0.3 }), function(shin)
			rock(shin, { 2.9, 2.6, 0.4 }, { 3.2, 3.0, 3.6 })
			rock(shin, { 3.0, 0.7, 1.0 }, { 4.0, 1.4, 5.0 }, nil, CRUST)
			crackle(shin, { { 4.5, 3.6, 0.4 }, { 4.6, 2.6, 0.8 }, { 4.5, 1.6, 0.5 } }, 0.24)
		end, "LeftLeg")

		pet:light(LAVA, 3, 30)
		pet:particles("Embers", rgb(255, 180, 60), 16)
		pet:aura(rgb(255, 100, 30), rgb(255, 220, 120))
		pet:seat(0, 17.8 * s, 1.0 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- The game's first golem's shape, a quarter bigger: the Lava Golem's until it took its new look (27 Nov 2026), then
-- tried as an Amethyst Golem, and now shared by the Rune Golem and the Mossy Ruins Golem, which the owner asked to see
-- on it side by side (decided 27 Nov 2026). Hewn slabs over a core that glows through every gap between them and
-- through cracks across them: a great hunched back with a hollow in its chest, a small head low on the front of the
-- hunch under a heavy brow, boulder shoulders, huge forearms ending in great fists of darker stone, and short thick
-- legs. `look` colours it and adds, limb by limb, what makes each golem its own (in the golem's studs, through the
-- frame it is handed).

type SlabLook = {
	rock: Color, -- the slabs
	top: Color, -- their faces turned up
	under: Color, -- their faces turned down
	dark: Color, -- patches of darker stone, and the fists and feet
	patch: Color, -- patches of something else across the slabs, and the rim of the hollow in the chest
	glow: Color, -- through the gaps and in the cracks
	cracks: number?, -- the share of slabs with a crack across them (0.42 if left out)
	body: ((Limb, GolemFrame) -> ())?,
	head: ((Limb, GolemFrame) -> ())?,
	arm: ((Limb, GolemFrame) -> ())?,
	forearm: ((Limb, GolemFrame) -> ())?,
	leg: ((Limb, GolemFrame) -> ())?,
	shin: ((Limb, GolemFrame) -> ())?,
}

local function slabGolem(pet: Kit.Pet, look: SlabLook): GolemFrame
	local F = golemFrame(1.25)
	local G, S, at, spot = F.G, F.s, F.at, F.spot

	-- Slabs lit from above, in patches of darker stone and of whatever else covers them.
	local function slab(t: Tile): (Color?, string?)
		local patch = Kit.patches(t.at, 3.2)
		if patch > 0.76 then
			return look.patch, nil
		elseif t.normal[2] > 0.55 then
			return look.top, nil
		elseif t.normal[2] < -0.55 then
			return look.under, nil
		elseif patch < 0.3 then
			return look.dark, nil
		end
		return look.rock, nil
	end
	-- Darker still, for the fists and feet.
	local function heavy(t: Tile): (Color?, string?)
		local patch = Kit.patches(t.at, 2.6)
		if patch > 0.72 then
			return look.patch, nil
		elseif t.normal[2] > 0.55 then
			return look.top, nil
		elseif patch < 0.45 then
			return look.under, nil
		end
		return look.dark, nil
	end
	local function rock(thick: number, seed: number, pick: ((Tile) -> (Color?, string?))?): RockStyle
		return {
			thick = thick,
			gap = 0.26,
			core = look.glow,
			crack = look.glow,
			crackShare = look.cracks or 0.42,
			seed = seed,
			pick = pick or slab,
		}
	end
	local function add(hook: ((Limb, GolemFrame) -> ())?, limb: Limb)
		if hook then
			hook(limb, F)
		end
	end

	-- The body: a great hunched back with a hollow in the chest, a waist and hips.
	local body = pet:limb("Body", at({ 0, 7.5, 0 }))
	Segmented.boulder(
		body,
		G,
		{ 0, 12.9, 0.34 },
		{ 4.5, 3.1, 2.9 },
		6,
		13,
		rock(0.8, 1, function(t)
			local p = spot(t)
			local front = t.normal[3] > 0.45
			if front and math.abs(p[1]) < 1.6 and p[2] > 11.0 and p[2] < 14.3 then
				return nil, nil
			elseif front and math.abs(p[1]) < 2.9 and p[2] > 10.4 and p[2] < 15.0 then
				return look.patch, nil
			end
			return slab(t)
		end)
	)
	Segmented.boulder(
		body,
		G,
		{ 0, 9.5, 0.34 },
		{ 3.1, 2.5, 2.3 },
		4,
		10,
		rock(0.6, 2, function(t)
			if spot(t)[2] > 10.8 then
				return nil, nil
			end
			return slab(t)
		end)
	)
	Segmented.boulder(
		body,
		G,
		{ 0, 7.5, 0 },
		{ 3.2, 1.3, 2.3 },
		3,
		10,
		rock(0.5, 3, function(t)
			if spot(t)[2] > 8.6 then
				return nil, nil
			end
			return slab(t)
		end)
	)
	add(look.body, body)

	-- The head, small and low on the front of the hunch, under a heavy brow.
	local head = pet:limb("Head", at({ 0, 15.6, 0.68 }))
	Segmented.boulder(head, G, { 0, 16.5, 1.3 }, { 1.8, 1.6, 1.6 }, 4, 8, rock(0.5, 7))
	block(head, G, { 0, 17.3, 2.5 }, { 3.3, 0.85, 1.2 }, look.dark, nil, 0, -0.35)
	block(head, G, { 0, 17.7, 2.35 }, { 2.8, 0.2, 0.9 }, look.top, nil, 0, -0.35)
	add(look.head, head)

	-- Boulder shoulders, the upper arm in slabs.
	pet:limbPair("LeftArm", "RightArm", at({ 4.76, 15, 0 }), function(arm)
		Segmented.boulder(arm, G, { 4.76, 15, 0 }, { 2.2, 2.1, 2.2 }, 5, 10, rock(0.6, 11))
		Segmented.pillar(arm, G, { 4.96, 14.3, 0.14 }, { 6.1, 10.5, 0.7 }, 1.56, 1.5, 2, 7, rock(0.55, 12))
		add(look.arm, arm)
	end)
	-- The forearm and a great fist of darker stone.
	pet:limbPair("LeftForearm", "RightForearm", at({ 6.1, 10.5, 0.7 }), function(forearm)
		Segmented.pillar(forearm, G, { 6.1, 10.5, 0.7 }, { 6.6, 6.5, 1.36 }, 1.7, 2.0, 3, 8, rock(0.6, 13))
		Segmented.boulder(forearm, G, { 6.66, 4.4, 1.7 }, { 2.0, 1.9, 2.0 }, 4, 9, rock(0.6, 14, heavy))
		add(look.forearm, forearm)
	end, "LeftArm")

	-- Short thick legs and broad feet.
	pet:limbPair("LeftLeg", "RightLeg", at({ 2.04, 7.5, 0 }), function(leg)
		Segmented.pillar(leg, G, { 2.04, 7.5, 0 }, { 2.4, 3.4, 0.34 }, 2.0, 1.84, 2, 8, rock(0.6, 15))
		add(look.leg, leg)
	end)
	pet:limbPair("LeftShin", "RightShin", at({ 2.4, 3.4, 0.34 }), function(shin)
		Segmented.pillar(shin, G, { 2.4, 3.4, 0.34 }, { 2.5, 1.84, 0.54 }, 1.82, 1.7, 1, 8, rock(0.55, 16))
		Segmented.boulder(shin, G, { 2.6, 0.95, 1.0 }, { 1.9, 0.95, 2.4 }, 3, 9, rock(0.45, 17, heavy))
		add(look.shin, shin)
	end, "LeftLeg")

	pet:seat(0, 16 * S, -1.8 * S)
	return F
end

-- Points round an upright ellipse (`rx` across, `rz` front to back) at height `y`, in a golem's studs.
local function girdle(centre: Vec, rx: number, rz: number, count: number): { Vec }
	local points = {}
	for k = 0, count - 1 do
		local a = k / count * math.pi * 2
		table.insert(points, { centre[1] + math.cos(a) * rx, centre[2], centre[3] + math.sin(a) * rz })
	end
	return points
end

----------------------------------------------------------------------------------------------------------------
-- Rune Golem: an ancient guardian of grey-blue stone, its slabs carved with runes and blue light glowing through every
-- gap. A ring of light round the hollow in its chest, a heart of pale rune-stone blazing in it; runestones set in its
-- chest and belly and standing on its back and shoulders, each carved with a glowing rune; a glowing belt of light
-- round its hips; eyes of blue light, a rune on its brow and stone horns tipped with light; bands of light round its
-- arms and ankles, and a rune on each fist. Its runes are the game's own: strokes and diamonds, not any real writing.

-- The runes, as strokes across a square a unit wide ({ x1, y1, x2, y2 }, from its middle).
local RUNES: { { { number } } } = {
	{ { 0, -0.5, 0, 0.5 }, { 0, 0.5, 0.4, 0.15 }, { 0, 0.1, 0.4, -0.2 } },
	{ { 0, 0.5, 0.36, 0 }, { 0.36, 0, 0, -0.5 }, { 0, -0.5, -0.36, 0 }, { -0.36, 0, 0, 0.5 } },
	{ { 0, -0.5, 0, 0.5 }, { 0, 0.5, -0.36, 0.14 }, { 0, 0.5, 0.36, 0.14 } },
	{ { -0.3, -0.5, -0.3, 0.5 }, { 0.3, -0.5, 0.3, 0.5 }, { -0.3, 0.32, 0.3, -0.1 } },
	{ { 0, -0.5, 0, 0.5 }, { -0.34, 0.3, 0.34, -0.05 }, { -0.34, -0.05, 0.34, -0.4 } },
	{ { -0.34, 0.5, 0.34, -0.5 }, { 0.34, 0.5, -0.34, -0.5 }, { -0.34, 0.5, 0.34, 0.5 } },
}

Golems.RuneGolem = {
	name = "Rune Titan",
	-- Taken out of the Golem Egg at the owner's request (27 Nov 2026).
	shelved = "Legendary",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local ROCK = rgb(104, 112, 128)
		local TOP = rgb(146, 154, 170)
		local UNDER = rgb(58, 62, 76)
		local DARK = rgb(78, 84, 100)
		local CARVED = rgb(84, 98, 126)
		local RUNE = rgb(70, 206, 255)
		local RUNE_HOT = rgb(196, 246, 255)
		local HEART = rgb(170, 226, 250)

		-- A rune carved on the face of a frame `f` (its z out of the stone), `size` across, `kind` of the runes above.
		local function carve(limb: Limb, f: Frame, z: number, size: number, kind: number)
			for _, k in RUNES[kind] do
				seg(
					limb,
					f,
					{ k[1] * size, k[2] * size, z },
					{ k[3] * size, k[4] * size, z },
					0.17,
					0.14,
					RUNE,
					NEON,
					{ 0, 0, 1 },
					0.17
				)
			end
		end
		-- A runestone at `c`, `size` big, turned by `turn` (yaw, pitch, roll), a rune carved on its front.
		local function runestone(limb: Limb, F: GolemFrame, c: Vec, size: Vec, turn: { number }, kind: number)
			local R = frame(c, turn[1], turn[2], turn[3], F.G)
			block(limb, R, { 0, 0, 0 }, size, DARK)
			block(limb, R, { 0, size[2] / 2, 0 }, { size[1] * 0.84, 0.22, size[3] * 0.84 }, TOP)
			block(limb, R, { 0, 0, size[3] / 2 }, { size[1] * 0.8, size[2] * 0.84, 0.06 }, CARVED)
			carve(limb, R, size[3] / 2 + 0.04, math.min(size[1], size[2]) * 0.62, kind)
		end

		slabGolem(pet, {
			rock = ROCK,
			top = TOP,
			under = UNDER,
			dark = DARK,
			patch = CARVED,
			glow = RUNE,
			body = function(body, F)
				local at, s = F.at, F.s
				-- A heart of rune-stone blazing in the hollow, in a ring of light.
				Kit.egg(body, at({ 0, 12.6, 1.9 }), vscale({ 2.8, 3.0, 1.7 }, s), nil, RUNE, NEON)
				Kit.crystal(
					body,
					T1,
					at({ 0, 12.6, 2.4 }),
					{ 0, 1, 0.15 },
					1.6 * s,
					1.1 * s,
					HEART,
					RUNE_HOT,
					nil,
					NEON
				)
				Kit.crystal(
					body,
					T1,
					at({ 0, 12.6, 2.4 }),
					{ 0, -1, 0.15 },
					1.4 * s,
					1.1 * s,
					HEART,
					RUNE_HOT,
					nil,
					NEON
				)
				loop(
					body,
					ring(at({ 0, 12.65, 3.0 }), { 1, 0, 0 }, { 0, 1, 0 }, 1.85 * s, 14),
					0.32 * s,
					0.3 * s,
					RUNE,
					NEON,
					{ 0, 0, 1 }
				)
				-- Runestones set in its chest and belly, and standing on its back either side of its rider.
				for _, side in { 1, -1 } do
					runestone(
						body,
						F,
						{ 3.0 * side, 14.0, 2.2 },
						{ 1.3, 1.6, 0.5 },
						{ 0.6 * side, -0.1, 0 },
						1 + (side + 1) / 2
					)
					runestone(
						body,
						F,
						{ 3.3 * side, 16.4, -1.5 },
						{ 1.2, 3.0, 0.9 },
						{ 0.3 * side, -0.25, -0.18 * side },
						3 + (side + 1) / 2
					)
				end
				runestone(body, F, { 0, 9.4, 2.62 }, { 1.4, 1.7, 0.5 }, { 0, 0, 0 }, 6)
				-- A belt of light round its hips.
				local belt = {}
				for _, p in girdle({ 0, 8.6, 0.34 }, 2.95, 2.2, 16) do
					table.insert(belt, at(p))
				end
				loop(body, belt, 0.3 * s, 0.45 * s, RUNE, NEON, { 0, 1, 0 })
			end,
			head = function(head, F)
				local at, s = F.at, F.s
				-- Eyes of blue light under the brow, a rune on the brow, and stone horns tipped with light.
				for _, side in { 1, -1 } do
					block(
						head,
						F.G,
						{ 0.66 * side, 16.55, 2.85 },
						{ 0.72, 0.3, 0.4 },
						RUNE_HOT,
						NEON,
						0,
						0,
						-0.12 * side
					)
					Kit.crystal(
						head,
						T1,
						at({ 1.2 * side, 17.5, 0.8 }),
						{ 0.6 * side, 1, -0.4 },
						2.4 * s,
						0.7 * s,
						TOP,
						RUNE,
						nil,
						NEON
					)
				end
				carve(head, frame({ 0, 17.3, 2.5 }, 0, -0.35, 0, F.G), 0.62, 0.62, 2)
			end,
			arm = function(arm, F)
				-- A runestone standing on the shoulder, and a band of light round the upper arm.
				runestone(arm, F, { 4.9, 17.6, 0.2 }, { 1.3, 1.9, 0.55 }, { 0, 0, -0.25 }, 3)
				band(arm, F.at({ 4.96, 14.3, 0.14 }), F.at({ 6.1, 10.5, 0.7 }), 0.55, 2.3 * F.s, 2.3 * F.s, RUNE)
			end,
			forearm = function(forearm, F)
				-- Two bands of light round the forearm, and a rune on the fist.
				for _, t in { 0.3, 0.72 } do
					band(forearm, F.at({ 6.1, 10.5, 0.7 }), F.at({ 6.6, 6.5, 1.36 }), t, 2.7 * F.s, 2.7 * F.s, RUNE)
				end
				runestone(forearm, F, { 6.66, 4.5, 3.55 }, { 1.2, 1.2, 0.45 }, { 0, 0, 0 }, 5)
			end,
			shin = function(shin, F)
				band(shin, F.at({ 2.4, 3.4, 0.34 }), F.at({ 2.5, 1.84, 0.54 }), 0.55, 2.6 * F.s, 2.6 * F.s, RUNE)
			end,
		})

		pet:light(RUNE, 3, 30)
		pet:particles("Sparkles", rgb(150, 230, 255), 14)
		pet:aura(rgb(60, 180, 255), rgb(190, 240, 255))
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Mossy Ruins Golem: a golem of weathered temple stone left to the forest, moss on every face turned up and in patches
-- down its sides, a soft green glow in its cracks. Two little carved columns stand in the hollow of its chest before a
-- glowing green heart; a carved frieze girds its hips; vines hang over its chest and off its shoulders. Its carved
-- stone face has eyes of green light and a carved mouth, moss and a flower on its head and weathered stone horns
-- tipped with moss; mounds of moss with ferns, flowers and mushrooms on its shoulders and back, vines wound round its
-- forearms, moss on its fists, grass and a mushroom at its feet.

Golems.MossyRuinsGolem = {
	name = "Mossy Ruins Titan",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local ROCK = rgb(158, 148, 124)
		local LIGHT = rgb(186, 176, 150)
		local UNDER = rgb(96, 88, 72)
		local DARK = rgb(124, 116, 96)
		local MOSS = rgb(92, 156, 62)
		local MOSS_DARK = rgb(64, 116, 48)
		local MOSS_LIGHT = rgb(132, 190, 74)
		local MOSSES = { MOSS_DARK, MOSS, MOSS_LIGHT, MOSS }
		local FERN = rgb(70, 140, 56)
		local VINE = rgb(56, 104, 40)
		local LEAF = rgb(96, 170, 64)
		local GLOW = rgb(100, 226, 76)
		local HEART = rgb(226, 255, 180)
		local PINK = rgb(255, 140, 190)
		local WHITE = rgb(250, 246, 236)
		local YELLOW = rgb(255, 214, 80)
		local CAP = rgb(214, 70, 50)
		local STEM = rgb(236, 226, 200)

		local function moss(limb: Limb, F: GolemFrame, c: Vec, r: Vec, count: number, seed: number)
			Common.foliage(limb, F.at(c), vscale(r, F.s), count, MOSSES, seed)
		end
		local function fern(limb: Limb, F: GolemFrame, root: Vec, lean: number, seed: number)
			Common.tuft(
				limb,
				F.at(root),
				{ lean, 1, 0 },
				{ 0, 0, 1 },
				4,
				0.36 * F.s,
				1.3 * F.s,
				0.34 * F.s,
				{ 1, 0, 0 },
				{ FERN, MOSS_LIGHT },
				seed
			)
		end
		local function bloom(limb: Limb, F: GolemFrame, c: Vec, normal: Vec, color: Color, seed: number)
			Common.flower(limb, F.at(c), normal, 5, 0.5 * F.s, 0.32 * F.s, color, YELLOW, seed)
		end
		local function mushroom(limb: Limb, F: GolemFrame, base: Vec, tall: number)
			block(limb, F.G, { base[1], base[2] + tall / 2, base[3] }, { 0.3, tall, 0.3 }, STEM)
			Kit.egg(limb, F.at({ base[1], base[2] + tall, base[3] }), vscale({ 0.9, 0.42, 0.9 }, F.s), nil, CAP)
			block(limb, F.G, { base[1] + 0.2, base[2] + tall + 0.18, base[3] + 0.1 }, { 0.16, 0.08, 0.16 }, WHITE)
		end
		local function vine(limb: Limb, F: GolemFrame, root: Vec, out: Vec, long: number, seed: number)
			Common.tendril(limb, F.at(root), out, long * F.s, 0.26 * F.s, VINE, LEAF, seed)
		end

		slabGolem(pet, {
			rock = ROCK,
			top = MOSS,
			under = UNDER,
			dark = DARK,
			patch = MOSS_DARK,
			glow = GLOW,
			cracks = 0.18,
			body = function(body, F)
				local G, at, s = F.G, F.at, F.s
				-- A green heart glowing in the hollow, behind two little carved columns wound with ivy.
				Kit.egg(body, at({ 0, 12.6, 1.9 }), vscale({ 2.8, 3.0, 1.7 }, s), nil, MOSS_DARK)
				Kit.egg(body, at({ 0, 12.6, 2.3 }), vscale({ 1.6, 1.7, 1.1 }, s), nil, GLOW, NEON)
				Kit.egg(body, at({ 0, 12.6, 2.6 }), vscale({ 0.9, 1.0, 0.7 }, s), nil, HEART, NEON)
				for _, x in { -0.75, 0.75 } do
					seg(body, G, { x, 14.4, 2.85 }, { x, 10.9, 2.95 }, 0.55, 0.55, LIGHT, nil, { 0, 0, 1 }, 0.2)
					block(body, G, { x, 14.5, 2.85 }, { 0.95, 0.32, 0.9 }, ROCK)
					block(body, G, { x, 10.8, 2.95 }, { 0.95, 0.32, 0.9 }, ROCK)
					Common.leaf(body, at({ x, 12.8, 3.2 }), at({ x + 0.5 * x, 13.3, 3.6 }), 0.36 * s, { 0, 0, 1 }, LEAF)
					Common.leaf(body, at({ x, 11.7, 3.2 }), at({ x - 0.5 * x, 11.4, 3.6 }), 0.32 * s, { 0, 0, 1 }, LEAF)
				end
				-- A carved frieze round its hips: blocks of lighter and darker stone in turn.
				for k, p in girdle({ 0, 8.6, 0.34 }, 2.95, 2.2, 16) do
					local yaw = math.atan2(p[1], p[3] - 0.34)
					local tall = if k % 2 == 0 then 0.8 else 0.6
					block(body, G, p, { 1.05, tall, 0.5 }, if k % 2 == 0 then LIGHT else DARK, nil, yaw)
				end
				-- Moss, ferns and flowers on the hunch either side of its rider, and vines hanging over its chest.
				for _, side in { 1, -1 } do
					moss(body, F, { 3.0 * side, 15.7, -0.4 }, { 1.5, 0.7, 1.5 }, 9, 20 + side)
					fern(body, F, { 3.3 * side, 16.1, -0.9 }, 0.35 * side, 22 + side)
					bloom(
						body,
						F,
						{ 2.4 * side, 16.2, 0.6 },
						{ 0.1 * side, 1, 0.4 },
						if side > 0 then PINK else WHITE,
						24 + side
					)
					vine(body, F, { 2.2 * side, 15.2, 2.1 }, { 0.3 * side, 0, 1 }, 3.6, 26 + side)
					vine(body, F, { 4.1 * side, 14.0, 0.9 }, { side, 0, 0.3 }, 3.0, 28 + side)
				end
				mushroom(body, F, { -3.6, 15.4, -1.8 }, 0.7)
			end,
			head = function(head, F)
				local G, at, s = F.G, F.at, F.s
				-- Eyes of green light, a carved mouth, moss and a flower on top, and weathered horns tipped with moss.
				for _, side in { 1, -1 } do
					block(head, G, { 0.66 * side, 16.5, 2.95 }, { 0.82, 0.36, 0.4 }, HEART, NEON, 0, 0, -0.12 * side)
					Kit.crystal(
						head,
						T1,
						at({ 1.2 * side, 17.5, 0.8 }),
						{ 0.6 * side, 1, -0.4 },
						2.0 * s,
						0.66 * s,
						DARK,
						MOSS,
						nil,
						nil
					)
				end
				block(head, G, { 0, 15.55, 2.7 }, { 1.7, 0.3, 0.4 }, UNDER)
				for _, x in { -0.55, 0, 0.55 } do
					block(head, G, { x, 15.55, 2.78 }, { 0.14, 0.32, 0.36 }, DARK)
				end
				moss(head, F, { 0, 18.0, 1.0 }, { 1.3, 0.5, 1.2 }, 7, 31)
				bloom(head, F, { 0.6, 18.4, 1.4 }, { 0.1, 1, 0.3 }, PINK, 33)
			end,
			arm = function(arm, F)
				-- A mound of moss on the shoulder with a fern and mushrooms, and a vine hanging off it.
				moss(arm, F, { 4.8, 16.8, 0 }, { 1.6, 0.7, 1.6 }, 9, 41)
				fern(arm, F, { 5.2, 17.2, -0.6 }, 0.4, 42)
				mushroom(arm, F, { 5.7, 17.0, 0.9 }, 0.8)
				mushroom(arm, F, { 4.3, 17.2, 1.0 }, 0.55)
				vine(arm, F, { 6.6, 15.6, 0.2 }, { 1, 0, 0.2 }, 3.4, 43)
			end,
			forearm = function(forearm, F)
				-- Vines wound round the forearm with leaves sprouting from them, and moss round the wrist.
				local a, b = F.at({ 6.1, 10.5, 0.7 }), F.at({ 6.6, 6.5, 1.36 })
				for _, t in { 0.3, 0.68 } do
					band(forearm, a, b, t, 2.7 * F.s, 2.7 * F.s, VINE, nil, SOLID)
				end
				Common.leaf(forearm, F.at({ 7.9, 9.3, 1.0 }), F.at({ 9.0, 9.7, 1.4 }), 0.5 * F.s, { 0, 1, 0 }, LEAF)
				Common.leaf(forearm, F.at({ 7.9, 7.7, 1.4 }), F.at({ 8.9, 7.4, 2.0 }), 0.45 * F.s, { 0, 1, 0 }, LEAF)
				moss(forearm, F, { 6.6, 6.2, 1.5 }, { 1.4, 0.45, 1.4 }, 6, 51)
			end,
			shin = function(shin, F)
				-- Grass growing round the foot, and a mushroom.
				Common.tuft(
					shin,
					F.at({ 2.6, 0.5, 3.0 }),
					{ 0, 1, 0.4 },
					{ 1, 0, 0 },
					5,
					0.42 * F.s,
					0.9 * F.s,
					0.3 * F.s,
					{ 0, 0, 1 },
					{ MOSS, MOSS_LIGHT },
					61
				)
				mushroom(shin, F, { 4.2, 0.9, 1.0 }, 0.6)
			end,
		})

		pet:light(GLOW, 3, 30)
		pet:particles("Fireflies", rgb(220, 255, 120), 12)
		pet:aura(rgb(90, 220, 80), rgb(210, 255, 170))
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Glacier Golem: a hulking golem made all of ice: rough blocks of clear blue glacier ice, frost on every face turned
-- up, a cold blue glow in the gaps between them and a frozen heart blazing in its chest in a ring of shards; ridges of
-- ice crystals down its back and crowns of them on its shoulders; a low head of ice with eyes of cold light, a frosted
-- brow and a jaw of icicles; icicles hanging from its hunch and its arms; caps of snow; fists and feet of ice.

Golems.GlacierGolem = {
	name = "Glacier Titan",
	-- Taken out of the Golem Egg at the owner's request (27 Nov 2026).
	shelved = "Secret",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local ICE = { rgb(110, 200, 250), rgb(226, 246, 255), rgb(46, 116, 206), rgb(160, 226, 255) }
		local DEEP = { rgb(60, 150, 236), rgb(200, 236, 255), rgb(30, 90, 180), rgb(120, 200, 250) }
		local CORE = rgb(60, 190, 255)
		local HEART = rgb(170, 250, 255)
		local FROST = rgb(90, 226, 255)
		local EYE = rgb(235, 255, 255)
		local SNOW = rgb(242, 248, 255)
		local SOCKET = rgb(16, 40, 90)

		local F = golemFrame(1.35)
		local G, s, at = F.G, F.s, F.at
		local function ice(limb: Limb, c: Vec, size: Vec, turn: { number }?, shades: { Color }?)
			stone(limb, G, c, size, turn, shades or ICE, GLASS, true)
		end
		local function shards(limb: Limb, base: Vec, dir: Vec, size: number, count: number, seed: number)
			Kit.crystalCluster(limb, T1, at(base), dir, size * s, count, ICE[4], FROST, GLASS, NEON, seed)
		end
		local function icicle(limb: Limb, root: Vec, long: number)
			spike(limb, G, root, { root[1], root[2] - long, root[3] + 0.1 }, 0.5, 0.45, { 0, 0, 1 }, ICE[4], GLASS)
		end
		local function snow(limb: Limb, c: Vec, size: Vec)
			Kit.egg(limb, at(c), vscale(size, s), nil, SNOW)
		end

		-- The body: blocks of ice round a cold blue glow, a frozen heart in its chest, crystals down its back.
		local body = pet:limb("Body", at({ 0, 8, 0 }))
		Kit.egg(body, at({ 0, 13.0, 0 }), vscale({ 8.6, 7.6, 6.4 }, s), nil, CORE, NEON)
		ice(body, { 0, 15.2, -0.6 }, { 9.6, 4.6, 7.0 }, { 0, 0.2, 0 })
		ice(body, { 0, 12.8, 2.0 }, { 7.6, 4.2, 3.4 }, { 0, -0.15, 0 }, DEEP)
		ice(body, { 0, 10.2, 0.8 }, { 5.8, 3.0, 4.2 })
		ice(body, { 0, 8.4, -0.2 }, { 6.4, 2.4, 4.6 }, nil, DEEP)
		for _, x in { 1, -1 } do
			ice(body, { 4.2 * x, 13.2, -0.6 }, { 2.6, 4.6, 5.0 }, { 0.15 * x, 0.1, 0.1 * x })
			ice(body, { 2.4 * x, 15.6, -3.6 }, { 3.6, 3.4, 2.4 }, { -0.2 * x, -0.15, 0 }, DEEP)
			ice(body, { 3.2 * x, 10.8, 1.4 }, { 2.2, 2.6, 2.4 }, { 0.4 * x, 0.2, 0 })
			for k = 0, 3 do
				shards(
					body,
					{ 1.7 * x, 17.2 - k * 0.4, -1.2 - k * 1.1 },
					{ 0.4 * x, 1, -0.6 },
					3.4 - k * 0.5,
					2,
					k * 3 + x
				)
			end
			for k = 0, 3 do
				icicle(body, { 4.6 * x, 12.4, 1.6 - k * 1.3 }, 1.2 + (k % 2) * 0.8)
			end
			snow(body, { 2.6 * x, 17.5, -0.6 }, { 3.2, 0.9, 3.0 })
		end
		Kit.egg(body, at({ 0, 12.6, 3.75 }), vscale({ 2.2, 2.2, 0.9 }, s), nil, HEART, NEON)
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2 + 0.3
			Kit.crystal(
				body,
				T1,
				at({ math.cos(a) * 1.0, 12.6 + math.sin(a) * 1.0, 3.7 }),
				{ math.cos(a), math.sin(a), 0.6 },
				1.1 * s,
				0.36 * s,
				ICE[4],
				HEART,
				GLASS,
				NEON
			)
		end

		-- The head of ice: eyes of cold light, a frosted brow, a jaw of icicles, a cap of snow.
		local head = pet:limb("Head", at({ 0, 14.6, 3.0 }))
		ice(head, { 0, 15.0, 3.8 }, { 3.6, 2.8, 2.6 })
		ice(head, { 0, 16.3, 4.4 }, { 4.0, 1.0, 1.4 }, { 0, -0.25, 0 }, DEEP)
		block(head, G, { 0, 15.2, 5.1 }, { 2.6, 0.6, 0.3 }, SOCKET)
		for _, x in { 1, -1 } do
			block(head, G, { 0.7 * x, 15.2, 5.22 }, { 0.8, 0.34, 0.2 }, EYE, NEON, 0, 0, -0.15 * x)
		end
		for k = -2, 2 do
			icicle(head, { k * 0.6, 13.8, 4.6 }, 1.0 + (2 - math.abs(k)) * 0.4)
		end
		snow(head, { 0, 16.9, 3.8 }, { 2.6, 0.7, 2.0 })

		-- Arms of ice, crowns of crystals on the shoulders, icicles hanging, fists of ice.
		pet:limbPair("LeftArm", "RightArm", at({ 5.2, 15.2, 0.4 }), function(arm)
			ice(arm, { 5.6, 15.4, 0.4 }, { 4.2, 4.0, 4.4 }, { 0, 0, -0.2 })
			ice(arm, { 6.4, 12.0, 0.8 }, { 3.2, 4.8, 3.4 }, { 0, 0.2, 0.15 }, DEEP)
			shards(arm, { 6.2, 17.2, 0.2 }, { 0.6, 1, -0.2 }, 3.6, 3, 21)
			snow(arm, { 5.4, 17.3, 0.6 }, { 2.4, 0.7, 2.6 })
			icicle(arm, { 7.6, 13.4, 0.4 }, 1.4)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 6.8, 9.8, 1.2 }), function(forearm)
			ice(forearm, { 7.0, 7.0, 1.4 }, { 3.8, 5.4, 4.0 }, { 0.1, 0.15, 0.05 })
			ice(forearm, { 7.1, 3.0, 2.0 }, { 4.6, 3.6, 4.8 }, nil, DEEP)
			for k = -1, 1 do
				ice(forearm, { 7.1 + k * 1.4, 1.6, 4.4 }, { 1.2, 1.8, 1.6 }, { 0, 0.3, 0 })
			end
			shards(forearm, { 8.7, 8.2, 1.0 }, { 1, 0.4, -0.4 }, 2.6, 2, 23)
			icicle(forearm, { 7.6, 4.4, 0.2 }, 1.2)
		end, "LeftArm")

		-- Short legs of ice on broad feet.
		pet:limbPair("LeftLeg", "RightLeg", at({ 2.6, 8.0, 0 }), function(leg)
			ice(leg, { 2.6, 6.0, 0 }, { 3.2, 4.2, 3.6 })
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.7, 4.0, 0.3 }), function(shin)
			ice(shin, { 2.7, 2.6, 0.3 }, { 3.0, 3.0, 3.4 }, nil, DEEP)
			ice(shin, { 2.8, 0.7, 0.9 }, { 3.8, 1.4, 4.6 })
		end, "LeftLeg")

		pet:light(CORE, 3, 32)
		pet:particles("Snow", rgb(235, 248, 255), 18)
		pet:aura(rgb(90, 190, 255), rgb(235, 252, 255))
		pet:seat(0, 17.9 * s, -1.0 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Treant: a walking oak, built of plates of bark split by glowing green cracks. A
-- glowing heart in a hollow of its chest; broad mossy shoulders; a head grown from the trunk with a scowling face
-- (glowing eyes deep under a heavy brow, a gnarled nose and a crooked glowing mouth); a great crown of leaves on
-- branches, in blossom, with glowing sap knots; long branching arms with twig fingers and leafy sprigs; vines and
-- flowers trailing from its shoulders; and legs that end in roots spreading over the ground. It was the Forest's
-- Mythic until the Toadstool King took its place (decided 27 Nov 2026), and was drawn in PetModels/Forest till then.

Golems.Treant = {
	name = "Treant",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local BARK = rgb(96, 68, 46)
		local BARK_DARK = rgb(66, 46, 34)
		local BARK_LIGHT = rgb(128, 96, 64)
		local MOSS = rgb(78, 140, 52)
		local MOSS_DARK = rgb(52, 104, 40)
		local GLOW = rgb(110, 255, 110)
		local SAP = rgb(200, 255, 130)
		local LEAF = rgb(56, 138, 56)
		local LEAF_DARK = rgb(36, 100, 42)
		local LEAF_LIGHT = rgb(104, 180, 74)
		local BLOSSOM = rgb(255, 176, 206)
		local BLOSSOM_DEEP = rgb(240, 120, 170)
		local DARK = rgb(30, 22, 18)

		-- Bark: tall plates, lighter where they face up, in patches of darker bark, mossy here and there.
		local function bark(t: Tile): (Color?, string?)
			local n = Kit.patches(t.at, 3)
			if t.normal[2] > 0.6 then
				return if n > 0.5 then MOSS else BARK_LIGHT, nil
			elseif n < 0.32 then
				return BARK_DARK, nil
			elseif n > 0.8 then
				return MOSS_DARK, nil
			end
			return BARK, nil
		end
		local function style(thick: number, seed: number, pick: ((Tile) -> (Color?, string?))?): Segmented.RockStyle
			return {
				thick = thick,
				gap = 0.24,
				core = GLOW,
				coreSize = 0.86,
				crack = GLOW,
				crackShare = 0.22,
				seed = seed,
				pick = pick or bark,
			}
		end
		-- A sprig of leaves at the end of a twig from `from` along `dir`.
		local function sprig(limb: Limb, from: Vec, dir: Vec, long: number, seed: number)
			local tip = vadd(from, vscale(vnorm(dir), long))
			Common.branch(limb, { from, vlerp(from, tip, 0.5), tip }, 0.4, BARK_DARK)
			for l = 0, 2 do
				local root = vlerp(from, tip, 0.45 + l * 0.22)
				local out = vnorm(vadd(dir, { (l - 1) * 0.8, 0.6, (Kit.noise({ seed, l, 2 }) - 0.5) }))
				Common.leaf(
					limb,
					root,
					vadd(root, vscale(out, 1.2)),
					0.8,
					{ 0, 1, 0 },
					if l == 1 then LEAF_LIGHT else LEAF
				)
			end
		end

		-- The trunk, with a hollow in its chest where its heart glows, broad shoulders and hips of bark, moss on its
		-- shoulders and vines trailing from them.
		local body = pet:limb("Body", { 0, 10, 0 })
		Segmented.pillar(
			body,
			W,
			{ 0, 8.6, 0 },
			{ 0, 19.0, 0.2 },
			3.6,
			4.4,
			3,
			12,
			style(0.7, 1, function(t)
				if t.normal[3] > 0.6 and math.abs(t.at[1]) < 1.6 and t.at[2] > 13.0 and t.at[2] < 17.5 then
					return nil, nil
				end
				return bark(t)
			end)
		)
		Kit.egg(body, { 0, 15.2, 2.4 }, { 3.0, 3.4, 2.2 }, nil, GLOW, NEON)
		Kit.egg(body, { 0, 15.2, 2.9 }, { 1.6, 1.9, 1.2 }, nil, SAP, NEON)
		Segmented.boulder(body, W, { 0, 19.6, 0.1 }, { 5.8, 2.6, 4.0 }, 5, 14, style(0.7, 2))
		Segmented.boulder(body, W, { 0, 8.4, 0 }, { 4.4, 2.0, 3.4 }, 4, 12, style(0.6, 3))
		for _, s in { 1, -1 } do
			-- Moss over the shoulder.
			Common.tuft(
				body,
				{ 4.0 * s, 22.0, 0 },
				{ 0.7 * s, -1, 0 },
				{ 0, 0, 1 },
				5,
				0.8,
				2.0,
				0.8,
				{ 1, 0, 0 },
				{ MOSS, MOSS_DARK },
				40 + s
			)
			-- A vine trailing from the shoulder, leaves along it and a glowing flower at its end.
			local vine =
				{ { 4.6 * s, 20.6, 2.6 }, { 5.0 * s, 18.0, 3.6 }, { 4.6 * s, 15.2, 3.8 }, { 4.9 * s, 12.6, 3.4 } }
			for v = 1, #vine - 1 do
				seg(body, W, vine[v], vine[v + 1], 0.32, 0.32, MOSS_DARK, nil, nil, 0.2)
				Common.leaf(body, vine[v + 1], vadd(vine[v + 1], { 0.8 * s, 0.4, 0.6 }), 0.7, { 0, 0, 1 }, LEAF)
			end
			Common.flower(body, vine[#vine], { s * 0.3, -0.2, 1 }, 5, 0.9, 0.6, BLOSSOM, SAP, 7 + s)
			-- Glowing knots of sap in the bark.
			Kit.egg(body, { 3.4 * s, 11.4, 2.6 }, { 0.9, 0.9, 0.9 }, nil, SAP, NEON)
		end
		Kit.egg(body, { -2.2, 18.4, 3.6 }, { 0.8, 0.8, 0.8 }, nil, SAP, NEON)

		-- The head, grown from the top of the trunk: a scowling face and a great crown of leaves on branches.
		local head = pet:limb("Head", { 0, 21.4, 0.6 })
		Segmented.pillar(
			head,
			W,
			{ 0, 20.8, 0.4 },
			{ 0, 25.4, 0.6 },
			2.8,
			2.3,
			2,
			10,
			style(0.55, 4, function(t)
				if t.normal[3] > 0.7 and t.at[2] < 24.0 then
					return BARK_DARK, nil
				end
				return bark(t)
			end)
		)
		-- The face: a heavy brow of bark over glowing eyes, a gnarled nose and a crooked mouth glowing inside.
		block(head, W, { 0, 24.0, 3.3 }, { 4.6, 0.9, 1.4 }, BARK_LIGHT, nil, 0, -0.25)
		for _, s in { 1, -1 } do
			glare(head, frame({ 1.15 * s, 23.2, 3.3 }, -math.pi / 2 * s, 0, 0), s, DARK, GLOW, 0.9, 0.45)
			block(head, W, { 1.35 * s, 23.75, 3.6 }, { 1.6, 0.5, 0.8 }, BARK_DARK, nil, 0, 0, 0.3 * s)
		end
		block(head, W, { 0, 22.5, 3.6 }, { 1.0, 1.4, 1.2 }, BARK, nil, 0, 0.2)
		block(head, W, { 0.1, 21.4, 3.25 }, { 2.6, 0.45, 0.5 }, SAP, NEON, 0, 0, 0.08)
		block(head, W, { 0.1, 21.4, 3.15 }, { 2.9, 0.7, 0.4 }, DARK, nil, 0, 0, 0.08)
		for t = -1, 1 do
			spike(head, W, { t * 0.8, 21.75, 3.55 }, { t * 0.8, 21.15, 3.6 }, 0.35, 0.3, { 0, 0, 1 }, BARK_LIGHT)
		end
		-- Branches rising from its head into the crown.
		local crown = { 0, 30.0, 0.8 }
		for b, dir in { { 0, 1, 0 }, { 1, 0.8, 0.2 }, { -1, 0.8, 0.2 }, { 0.4, 0.8, -0.8 }, { -0.4, 0.8, 0.8 } } do
			local d = vnorm(dir)
			local from = { d[1] * 1.2, 25.0, 0.6 + d[3] }
			local to = vadd(from, vscale(d, 4.6))
			Common.branch(head, { from, vlerp(from, to, 0.5), to }, 1.0, BARK_DARK)
			if b > 1 then
				Kit.egg(head, vlerp(from, to, 0.55), { 0.7, 0.7, 0.7 }, nil, SAP, NEON)
			end
		end
		-- The crown: masses of leaf, in blossom.
		Common.foliage(head, crown, { 6.2, 3.2, 4.0 }, 26, { LEAF_DARK, LEAF, LEAF_LIGHT, LEAF }, 1)
		Common.foliage(head, vadd(crown, { 4.2, -0.6, 0.2 }), { 3.2, 2.4, 2.8 }, 10, { LEAF_DARK, LEAF, LEAF_LIGHT }, 2)
		Common.foliage(
			head,
			vadd(crown, { -4.2, -0.6, 0.2 }),
			{ 3.2, 2.4, 2.8 },
			10,
			{ LEAF_DARK, LEAF_LIGHT, LEAF },
			3
		)
		Common.foliage(head, vadd(crown, { 0, 2.6, 0 }), { 3.6, 2.0, 3.0 }, 10, { LEAF, LEAF_LIGHT, LEAF_DARK }, 4)
		for f = 1, 9 do
			local a = f / 9 * math.pi * 2
			local p =
				vadd(crown, { 6.0 * math.cos(a) * 0.9, 1.2 + Kit.noise({ f, 2, 9 }) * 2, 3.6 * math.sin(a) * 0.9 })
			local normal = vnorm({ math.cos(a), 0.9, math.sin(a) })
			Common.flower(head, p, normal, 5, 0.9, 0.6, if f % 2 == 0 then BLOSSOM else BLOSSOM_DEEP, SAP, f)
		end

		-- Arms: mossy shoulders, long branching arms of bark, and hands of twigs.
		pet:limbPair("LeftArm", "RightArm", { 6.0, 19.6, 0.2 }, function(arm)
			Segmented.boulder(arm, W, { 6.6, 19.8, 0.2 }, { 2.4, 2.2, 2.4 }, 4, 9, style(0.6, 5))
			Common.tuft(
				arm,
				{ 6.8, 22.0, 0.2 },
				{ 0.4, 1, -0.2 },
				{ 0, 0, 1 },
				4,
				0.7,
				1.4,
				0.7,
				{ 1, 0, 0 },
				{ MOSS, MOSS_DARK },
				6
			)
			Segmented.pillar(arm, W, { 7.2, 18.4, 0.3 }, { 8.6, 13.4, 0.8 }, 1.8, 1.6, 2, 8, style(0.5, 6))
			sprig(arm, { 8.6, 16.6, 0.6 }, { 1, 0.6, -0.2 }, 2.4, 1)
		end)
		pet:limbPair("LeftForearm", "RightForearm", { 8.6, 13.4, 0.8 }, function(forearm)
			Segmented.pillar(forearm, W, { 8.6, 13.4, 0.8 }, { 9.4, 7.8, 2.0 }, 1.7, 1.5, 3, 8, style(0.5, 7))
			Kit.egg(forearm, { 10.2, 11.4, 1.6 }, { 0.8, 0.8, 0.8 }, nil, SAP, NEON)
			sprig(forearm, { 10.0, 11.0, 1.0 }, { 1, 0.2, -0.4 }, 2.2, 2)
			-- Twig fingers, splayed, glowing at their tips.
			local wrist = { 9.5, 7.6, 2.1 }
			for f, dir in { { 0.5, -1, 0.6 }, { 0.1, -1, 0.9 }, { -0.3, -1, 0.7 }, { -0.6, -0.8, 0.1 } } do
				local d = vnorm(dir)
				local mid = vadd(wrist, vscale(d, 1.6))
				local tip = vadd(mid, vscale(vnorm(vadd(d, { 0, 0.4, 0.3 })), 1.4 - f * 0.1))
				Common.branch(forearm, { wrist, mid, tip }, 0.55, BARK_DARK, GLOW, NEON)
			end
		end, "LeftArm")

		-- Legs of bark, flaring into roots that spread over the ground.
		pet:limbPair("LeftLeg", "RightLeg", { 3.0, 9.0, 0 }, function(leg)
			Segmented.pillar(leg, W, { 3.0, 9.0, 0 }, { 3.2, 4.6, 0.2 }, 2.4, 2.2, 2, 10, style(0.55, 8))
		end)
		pet:limbPair("LeftShin", "RightShin", { 3.2, 4.6, 0.2 }, function(shin)
			Segmented.pillar(shin, W, { 3.2, 4.6, 0.2 }, { 3.3, 1.0, 0.4 }, 2.2, 2.7, 2, 10, style(0.55, 9))
			for r, dir in { { 1, 0, 0.5 }, { 0.3, 0, 1 }, { -0.4, 0, 1 }, { 1, 0, -0.6 }, { -0.2, 0, -1 } } do
				local d = vnorm(dir)
				local from = vadd({ 3.3, 1.4, 0.4 }, vscale(d, 1.8))
				local mid = vadd(from, vadd(vscale(d, 1.8), { 0, -0.8, 0 }))
				local tip = vadd(mid, vadd(vscale(d, 1.6 - r * 0.1), { 0, -0.5, 0 }))
				Common.branch(shin, { from, mid, tip }, 1.0, BARK_DARK)
			end
		end, "LeftLeg")

		pet:light(GLOW, 2.4, 26)
		pet:particles("Fireflies", rgb(190, 255, 120), 18)
		pet:aura(rgb(80, 220, 90), rgb(220, 255, 170))
		pet:seat(0, 22.4, -2.6)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Coral Golem: a hulking golem of sea-green stone that walks on its knuckles, its whole back a reef where its rider
-- sits (a bed of sand, branching corals, sea fans, glowing anemones, kelp, a starfish and a clam with a pearl); a mask
-- of bleached coral like a skull for a face, eyes of sea light, coral horns; great scallop shells on its shoulders, a
-- crab clinging to one; seaweed hanging from it; sea urchins and barnacles crusting its arms; a ring of water round it
-- with little fish swimming in it; glowing rings on its fists, and water dripping from them.

Golems.CoralGolem = {
	name = "Coral Titan",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local SH = { rgb(46, 96, 112), rgb(86, 146, 160), rgb(26, 58, 74), rgb(64, 122, 136) }
		local SAND = { rgb(232, 210, 160), rgb(248, 232, 190), rgb(196, 170, 120), rgb(240, 220, 176) }
		local BONE = { rgb(236, 228, 212), rgb(250, 244, 232), rgb(190, 178, 160), rgb(244, 236, 222) }
		local SOCKET = rgb(20, 36, 48)
		local AQUA = rgb(50, 240, 220)
		local DEEP_AQUA = rgb(20, 170, 200)
		local WATER = rgb(120, 220, 255)
		local CORAL = rgb(244, 96, 90)
		local CORAL_LIGHT = rgb(255, 150, 120)
		local ORANGE = rgb(255, 140, 40)
		local PURPLE = rgb(156, 70, 190)
		local MAGENTA = rgb(255, 80, 200)
		local YELLOW = rgb(255, 210, 60)
		local KELP = rgb(50, 150, 70)
		local KELP_LIGHT = rgb(110, 200, 90)
		local BARNACLE = rgb(226, 220, 200)
		local SHELL = rgb(255, 214, 200)
		local SHELL_RIB = rgb(240, 150, 140)
		local CLAM = rgb(240, 222, 236)
		local CLAM_DARK = rgb(206, 170, 200)
		local PEARL = rgb(255, 240, 250)
		local URCHIN = rgb(90, 40, 120)
		local CRAB = rgb(230, 70, 50)
		local FISH = { rgb(255, 150, 30), rgb(60, 160, 255), rgb(255, 220, 60), rgb(255, 90, 140) }

		local F = golemFrame(1.3)
		local G, s, at = F.G, F.s, F.at
		local function rock(limb: Limb, c: Vec, size: Vec, turn: { number }?)
			stone(limb, G, c, size, turn, SH, nil, true)
		end
		-- A branching coral from `root` (in the golem's own studs) along `dir`, `long` long, forking twice.
		local function coral(
			limb: Limb,
			root: Vec,
			dir: Vec,
			long: number,
			width: number,
			color: Color,
			tip: Color,
			seed: number
		)
			local base = at(root)
			local d = vnorm(dir)
			local side = Kit.squareTo(d)
			local mid = vadd(base, vscale(d, long * 0.45 * s))
			local top = vadd(mid, vscale(vnorm(vadd(d, vscale(side, 0.4))), long * 0.55 * s))
			Common.branch(limb, { base, mid, top }, width * s, color, tip, NEON)
			for _, k in { 1, -1 } do
				local n = Kit.noise({ seed, k, 2 })
				local fork = vnorm(vadd(d, vscale(side, k * (0.8 + 0.4 * n))))
				Common.branch(
					limb,
					{ mid, vadd(mid, vscale(fork, long * (0.35 + 0.15 * n) * s)) },
					width * 0.7 * s,
					color,
					tip,
					NEON
				)
			end
		end
		local function anemone(limb: Limb, base: Vec, size: number, color: Color, seed: number)
			local p = at(base)
			local k = size * s
			Kit.egg(limb, p, { k, k * 0.8, k }, nil, SH[3])
			for j = 1, 7 do
				local angle = j / 7 * math.pi * 2 + seed
				local out = { math.cos(angle), 0, math.sin(angle) }
				local root = vadd(p, vadd(vscale(out, k * 0.3), { 0, k * 0.3, 0 }))
				local tip =
					vadd(root, vadd(vscale(out, k * 0.7), { 0, k * (0.8 + 0.4 * Kit.noise({ seed, j, 1 })), 0 }))
				Kit.taper(limb, root, tip, k * 0.22, k * 0.18, out, color, NEON)
			end
		end
		local function seaFan(limb: Limb, base: Vec, facing: Vec, size: number)
			local n = vnorm(facing)
			local across = vnorm(vcross({ 0, 1, 0 }, n))
			local p = at(base)
			for j = -2, 2 do
				local tip =
					vadd(p, vadd(vscale(across, j * 0.55 * size * s), { 0, size * s * (1 - math.abs(j) * 0.12), 0 }))
				seg(limb, W, p, tip, 0.22 * s, 0.22 * s, PURPLE, nil, n)
				Kit.egg(limb, tip, vscale({ 0.4, 0.4, 0.4 }, s), nil, MAGENTA, NEON)
			end
			local top = vadd(p, { 0, size * s, 0 })
			for _, j in { 1, -1 } do
				local edgePoint = vadd(p, vadd(vscale(across, j * 1.1 * size * s), { 0, size * s * 0.76, 0 }))
				Kit.triangle(limb, p, edgePoint, top, 0.12 * s, PURPLE)
			end
		end
		-- A strand of seaweed hanging from `root` (in the golem's own studs), swaying, `long` long.
		local function seaweed(limb: Limb, root: Vec, long: number, seed: number)
			local points = {}
			for j = 0, 5 do
				local sway = math.sin(j * 1.3 + seed) * 0.35
				table.insert(points, at({ root[1] + sway, root[2] - j * long / 5, root[3] + sway * 0.5 }))
			end
			edge(limb, points, 0.42 * s, 0.16 * s, if seed % 2 == 0 then KELP else KELP_LIGHT, nil, { 0, 0, 1 })
		end
		local function barnacles(limb: Limb, points: { Vec })
			for _, p in points do
				Kit.egg(limb, at(p), vscale({ 0.8, 0.7, 0.8 }, s), nil, BARNACLE)
				Kit.egg(limb, at({ p[1], p[2] + 0.28, p[3] }), vscale({ 0.36, 0.2, 0.36 }, s), nil, SH[3])
			end
		end
		local function urchin(limb: Limb, p: Vec, size: number)
			local c = at(p)
			Kit.egg(limb, c, vscale({ size, size, size }, s), nil, URCHIN)
			for j = 0, 7 do
				local theta = (j % 4) / 4 * math.pi * 2 + (j // 4) * 0.8
				local dir = vnorm({ math.cos(theta), (j // 4) * 0.9 - 0.3, math.sin(theta) })
				Kit.taper(
					limb,
					c,
					vadd(c, vscale(dir, size * 1.1 * s)),
					size * 0.18 * s,
					size * 0.14 * s,
					{ 0, 1, 0 },
					URCHIN
				)
			end
		end
		-- A great scallop shell on a shoulder at `c`, fanning out and up: ribs of pink and cream from a hinge.
		local function scallop(limb: Limb, c: Vec, size: number)
			local hinge = at(c)
			local tips = {}
			for j = 0, 6 do
				local a = (j / 6 - 0.5) * math.pi * 0.9
				table.insert(
					tips,
					vadd(
						hinge,
						vscale({ math.sin(a) * 0.9 + 0.5, math.cos(a) * 0.9 + 0.2, -math.cos(a) * 0.15 }, size * s)
					)
				)
			end
			for j = 1, #tips - 1 do
				Kit.triangle(limb, hinge, tips[j], tips[j + 1], 0.3 * s, if j % 2 == 0 then SHELL else SHELL_RIB)
			end
			edge(limb, tips, 0.36 * s, 0.4 * s, SHELL, nil)
			Kit.egg(limb, hinge, vscale({ 1.0, 0.8, 0.9 }, s), nil, SHELL_RIB)
		end

		-- The body, its back tilted forward, aqua light in its gaps and running in cracks down its chest.
		local body = pet:limb("Body", at({ 0, 8.5, 0 }))
		Kit.egg(body, at({ 0, 13.2, 0.4 }), vscale({ 8.4, 7.4, 6.4 }, s), nil, DEEP_AQUA, NEON)
		rock(body, { 0, 15.0, -0.8 }, { 9.4, 4.6, 7.2 }, { 0, 0.25, 0 })
		rock(body, { 0, 13.0, 2.6 }, { 7.6, 4.4, 3.2 }, { 0, -0.2, 0 })
		rock(body, { 0, 10.4, 1.0 }, { 5.8, 3.4, 4.2 })
		rock(body, { 0, 8.6, -0.4 }, { 6.2, 2.6, 4.6 })
		for _, x in { 1, -1 } do
			rock(body, { 4.2 * x, 13.4, -0.4 }, { 2.4, 4.6, 5.4 }, { 0.15 * x, 0.1, 0.1 * x })
			rock(body, { 2.6 * x, 15.4, -3.6 }, { 3.6, 3.6, 2.4 }, { -0.2 * x, -0.15, 0 })
			edge(body, {
				at({ 3.0 * x, 14.6, 4.15 }),
				at({ 2.4 * x, 13.6, 4.25 }),
				at({ 2.9 * x, 12.4, 4.2 }),
				at({ 2.2 * x, 11.4, 4.0 }),
			}, 0.26 * s, 0.26 * s, AQUA, NEON)
			barnacles(body, { { 5.4 * x, 14.0, -1.6 }, { 5.4 * x, 15.2, -0.7 }, { 5.3 * x, 12.6, 0.4 } })
			for k = 0, 2 do
				seaweed(body, { 4.6 * x, 12.2, 1.4 - k * 1.6 }, 3.0 + (k % 2), k + (if x > 0 then 0 else 3))
			end
		end
		-- A starfish clinging to its chest.
		do
			local centre = at({ -1.6, 12.2, 4.25 })
			for k = 0, 4 do
				local angle = k / 5 * math.pi * 2 + 0.3
				Kit.taper(
					body,
					centre,
					vadd(centre, vscale({ math.cos(angle), math.sin(angle), 0.1 }, 0.9 * s)),
					0.45 * s,
					0.22 * s,
					{ 0, 0, 1 },
					ORANGE
				)
			end
			Kit.egg(body, centre, vscale({ 0.6, 0.6, 0.3 }, s), nil, CORAL_LIGHT)
		end
		-- A ring of water round it, little fish swimming in it.
		do
			local centre = at({ 0, 11.4, 0.2 })
			local a, b = { 1, 0, 0 }, vnorm({ 0, 0.18, 1 })
			local points = ring(centre, a, b, 7.4 * s, 30)
			loop(body, points, 0.22 * s, 0.22 * s, WATER, NEON, vcross(a, b))
			for k = 0, 5 do
				local p = points[k * 5 + 3]
				local ahead = vnorm(vsub(points[k * 5 + 4], p))
				local fishColor = FISH[k % #FISH + 1]
				Kit.egg(body, p, vscale({ 0.6, 0.9, 1.5 }, s), Kit.axesAlong(ahead, { 0, 1, 0 }), fishColor)
				local tail = vsub(p, vscale(ahead, 0.75 * s))
				Kit.triangle(
					body,
					tail,
					vadd(tail, vadd(vscale(ahead, -0.6 * s), { 0, 0.45 * s, 0 })),
					vadd(tail, vadd(vscale(ahead, -0.6 * s), { 0, -0.45 * s, 0 })),
					0.12 * s,
					fishColor
				)
				Kit.egg(
					body,
					vadd(p, vadd(vscale(ahead, 0.45 * s), { 0, 0.12 * s, 0 })),
					vscale({ 0.66, 0.24, 0.24 }, s),
					nil,
					SOCKET
				)
			end
			for _, x in { 1, -1 } do
				seg(
					body,
					W,
					at({ 4.6 * x, 11.4, 0.2 }),
					vadd(centre, vscale(a, 7.4 * s * x)),
					0.2 * s,
					0.2 * s,
					WATER,
					NEON
				)
			end
		end

		-- The reef on its back.
		stone(body, G, { 0, 17.6, -1.2 }, { 8.2, 0.9, 6.4 }, { 0, 0.12, 0 }, SAND)
		local function bed(x: number, z: number): Vec
			return { x, 18.05 + (z + 1.2) * 0.12, z }
		end
		coral(body, bed(-2.9, -3.6), { -0.3, 1, -0.2 }, 4.2, 0.6, ORANGE, YELLOW, 1)
		coral(body, bed(3.0, -3.4), { 0.3, 1, -0.3 }, 3.6, 0.55, CORAL, CORAL_LIGHT, 2)
		coral(body, bed(-3.3, 0.6), { -0.6, 1, 0.1 }, 3.0, 0.5, MAGENTA, CORAL_LIGHT, 3)
		coral(body, bed(3.3, 0.4), { 0.6, 1, 0.2 }, 2.8, 0.5, ORANGE, YELLOW, 4)
		seaFan(body, bed(0.4, -3.9), { 0, 0, 1 }, 2.6)
		seaFan(body, bed(-1.9, 1.7), { 0.5, 0, 1 }, 1.8)
		anemone(body, bed(1.6, -2.2), 1.2, AQUA, 1)
		anemone(body, bed(-1.8, -1.9), 1.0, MAGENTA, 2)
		anemone(body, bed(2.2, 1.6), 0.9, AQUA, 3)
		for k = 0, 2 do
			local x = -0.8 + k * 0.8
			local root = bed(x, -3.4)
			local points = {}
			for j = 0, 4 do
				table.insert(points, at({ x + math.sin(j * 1.3 + k) * 0.35, root[2] + j * 0.9, -3.4 - j * 0.12 }))
			end
			edge(body, points, 0.4 * s, 0.18 * s, if k == 1 then KELP_LIGHT else KELP, nil, { 0, 0, 1 })
		end
		do
			-- A crab scuttling across the sand, claws up.
			local c = bed(1.2, -0.4)
			local crab = at({ c[1], c[2] + 0.35, c[3] })
			Kit.egg(body, crab, vscale({ 1.5, 0.7, 1.1 }, s), nil, CRAB)
			for _, x in { 1, -1 } do
				local claw = vadd(crab, vscale({ 0.75 * x, 0.35, 0.75 }, s))
				seg(body, W, vadd(crab, vscale({ 0.5 * x, 0.1, 0.4 }, s)), claw, 0.22 * s, 0.22 * s, CRAB)
				Kit.egg(body, claw, vscale({ 0.5, 0.55, 0.42 }, s), nil, CRAB)
				for k = 0, 2 do
					local root = vadd(crab, vscale({ 0.55 * x, -0.1, 0.3 - k * 0.3 }, s))
					seg(body, W, root, vadd(root, vscale({ 0.55 * x, -0.25, -0.1 }, s)), 0.14 * s, 0.14 * s, CRAB)
				end
				seg(
					body,
					W,
					vadd(crab, vscale({ 0.25 * x, 0.25, 0.4 }, s)),
					vadd(crab, vscale({ 0.3 * x, 0.6, 0.45 }, s)),
					0.1 * s,
					0.1 * s,
					CRAB
				)
				Kit.egg(body, vadd(crab, vscale({ 0.3 * x, 0.65, 0.45 }, s)), vscale({ 0.2, 0.2, 0.2 }, s), nil, SOCKET)
			end
		end
		do
			local clam = at(bed(-0.6, 2.1))
			Kit.egg(body, clam, vscale({ 1.8, 0.5, 1.3 }, s), nil, CLAM)
			Kit.egg(body, vadd(clam, vscale({ 0, 0.55, -0.45 }, s)), vscale({ 1.8, 1.2, 0.4 }, s), nil, CLAM_DARK)
			Kit.egg(body, vadd(clam, vscale({ 0, 0.3, 0.1 }, s)), vscale({ 0.7, 0.7, 0.7 }, s), nil, PEARL, NEON)
		end

		-- The face: a mask of bleached coral like a skull, eyes of sea light, coral horns.
		local head = pet:limb("Head", at({ 0, 14.2, 3.4 }))
		stone(head, G, { 0, 14.4, 4.6 }, { 3.8, 3.2, 2.4 }, { 0, -0.1, 0 }, BONE)
		for _, x in { 1, -1 } do
			block(head, G, { 0.85 * x, 14.8, 5.75 }, { 1.1, 0.9, 0.3 }, SOCKET)
			block(head, G, { 0.85 * x, 14.8, 5.88 }, { 0.6, 0.45, 0.2 }, AQUA, NEON)
			coral(head, { 1.2 * x, 15.8, 4.4 }, { 0.6 * x, 1, 0.2 }, 2.4, 0.42, ORANGE, YELLOW, 5 + x)
		end
		block(head, G, { 0, 14.0, 5.8 }, { 0.5, 0.6, 0.2 }, SOCKET, nil, 0, 0, math.pi / 4)
		block(head, G, { 0, 13.3, 5.7 }, { 2.8, 0.4, 0.3 }, SOCKET)
		for k = -2, 2 do
			block(head, G, { k * 0.55, 13.05, 5.75 }, { 0.4, 0.6, 0.3 }, BONE[1])
		end

		-- Huge arms it walks on: scallop shells on the shoulders (a crab on the left one), urchins, barnacles and
		-- seaweed, glowing rings on the fists and water dripping from them.
		pet:limbPair("LeftArm", "RightArm", at({ 5.2, 15.2, 0.6 }), function(arm)
			rock(arm, { 5.6, 15.4, 0.6 }, { 4.4, 4.2, 4.6 }, { 0, 0, -0.2 })
			rock(arm, { 6.6, 12.0, 1.4 }, { 3.4, 4.8, 3.6 }, { 0, 0.2, 0.15 })
			scallop(arm, { 5.4, 16.9, 0.4 }, 3.0)
			barnacles(arm, { { 7.4, 13.8, 0.4 }, { 7.6, 12.6, 1.4 } })
			seaweed(arm, { 7.9, 13.0, 0.2 }, 2.4, 7)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 7.0, 9.8, 1.8 }), function(forearm)
			rock(forearm, { 7.4, 6.8, 2.4 }, { 4.2, 5.6, 4.4 }, { 0.1, 0.15, 0.05 })
			rock(forearm, { 7.5, 2.4, 3.0 }, { 5.0, 3.6, 5.2 }, { 0.05, 0, 0 })
			for k = -1, 1 do
				rock(forearm, { 7.5 + k * 1.5, 1.0, 5.0 }, { 1.3, 1.6, 1.6 }, { 0, 0.2, 0 })
			end
			loop(
				forearm,
				ring(at({ 10.05, 2.6, 3.0 }), { 0, 1, 0 }, { 0, 0, 1 }, 1.3 * s, 14),
				0.26 * s,
				0.26 * s,
				AQUA,
				NEON,
				{ 1, 0, 0 }
			)
			block(forearm, G, { 10.05, 2.6, 3.0 }, { 0.2, 0.9, 0.9 }, AQUA, NEON, 0, math.pi / 4, 0)
			coral(forearm, { 7.6, 9.4, 1.8 }, { 0.4, 1, -0.4 }, 2.0, 0.4, CORAL, CORAL_LIGHT, 41)
			urchin(forearm, { 9.3, 7.4, 2.4 }, 0.9)
			urchin(forearm, { 8.9, 5.4, 4.2 }, 0.7)
			barnacles(forearm, { { 9.4, 6.2, 1.6 }, { 6.0, 8.4, 4.4 } })
			for _, d in { { 6.4, 1.6 }, { 8.4, 1.2 } } do
				spike(
					forearm,
					G,
					{ d[1], 0.8, 3.4 },
					{ d[1] + 0.05, 0.8 - d[2] * 0.4, 3.45 },
					0.4,
					0.36,
					{ 0, 0, 1 },
					WATER,
					NEON
				)
			end
		end, "LeftArm")

		pet:limbPair("LeftLeg", "RightLeg", at({ 2.4, 8.4, -0.6 }), function(leg)
			rock(leg, { 2.6, 6.1, -0.4 }, { 3.2, 4.0, 3.4 })
			barnacles(leg, { { 4.2, 6.6, -0.2 } })
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.7, 4.3, -0.3 }), function(shin)
			rock(shin, { 2.8, 2.6, -0.1 }, { 3.0, 3.2, 3.2 })
			rock(shin, { 2.9, 0.7, 0.6 }, { 3.6, 1.4, 4.4 })
		end, "LeftLeg")

		pet:light(AQUA, 2.4, 26)
		pet:particles("Bubbles", rgb(200, 250, 255), 20)
		pet:aura(AQUA, CORAL_LIGHT)
		pet:seat(0, 18.7 * s, -1.4 * s)
	end,
}

----------------------------------------------------------------------------------------------------------------
-- Sand Golem: a hulking golem of sand, heaped in soft lumps and rippled like dunes, sand pouring from its fists and
-- its mouth into piles on the ground and a sandstorm swirling round its middle; a heavy brow over deep-set turquoise
-- eyes; a golden scarab half buried in its chest with a turquoise gem; broad dune feet.

Golems.SandGolem = {
	name = "Sand Titan",
	-- Taken out of the Golem Egg at the owner's request (27 Nov 2026).
	shelved = "Legendary",
	skeleton = "Giant",
	gait = "Stomp",
	scale = 1,
	draw = function(pet)
		local SAND = rgb(230, 194, 126)
		local SAND_LIGHT = rgb(248, 222, 164)
		local SAND_DARK = rgb(198, 156, 92)
		local SHADOW = rgb(164, 122, 70)
		local MOUTH = rgb(70, 46, 28)
		local TURQ = rgb(40, 226, 214)
		local GOLD = rgb(255, 196, 60)
		local GOLD_DARK = rgb(206, 140, 34)
		local LUMPS = { SAND, SAND_LIGHT, SAND_DARK, SAND }

		local F = golemFrame(1.35)
		local s, at = F.s, F.at
		local function lump(limb: Limb, c: Vec, size: Vec, color: Color?)
			Kit.egg(limb, at(c), vscale(size, s), nil, color or SAND)
		end
		-- Lumps of sand heaped over an egg shape centred on `c` with half-sizes `r`.
		local function heap(limb: Limb, c: Vec, r: Vec, count: number, seed: number)
			lump(limb, c, vscale(r, 2), SAND)
			for k = 1, count do
				local n1, n2, n3 =
					Kit.noise({ seed, k, 1.1 }), Kit.noise({ k, seed, 2.3 }), Kit.noise({ seed + k, 3.7, 7 })
				local theta = (n1 - 0.3) * math.pi * 0.7
				local phi = n2 * math.pi * 2
				local p = {
					c[1] + r[1] * math.cos(theta) * math.sin(phi) * 0.85,
					c[2] + r[2] * math.sin(theta) * 0.85,
					c[3] + r[3] * math.cos(theta) * math.cos(phi) * 0.85,
				}
				local size = (r[1] + r[2] + r[3]) / 3 * (0.5 + 0.4 * n3)
				lump(limb, p, { size, size * 0.8, size }, LUMPS[k % #LUMPS + 1])
			end
			-- Grains of lighter and darker sand scattered over it, so it reads as gritty sand.
			for k = 1, count * 2 do
				local n1, n2 = Kit.noise({ seed, k, 9.1 }), Kit.noise({ k, seed, 5.3 })
				local theta = (n1 - 0.4) * math.pi * 0.9
				local phi = n2 * math.pi * 2
				local p = {
					c[1] + r[1] * math.cos(theta) * math.sin(phi) * 0.98,
					c[2] + r[2] * math.sin(theta) * 0.98,
					c[3] + r[3] * math.cos(theta) * math.cos(phi) * 0.98,
				}
				lump(limb, p, { 0.4, 0.3, 0.4 }, if k % 2 == 0 then SHADOW else SAND_LIGHT)
			end
		end
		-- Sand pouring from `top` straight down to the ground, landing in a pile.
		local function pour(limb: Limb, top: Vec, seed: number)
			local steps = 6
			for k = 0, steps do
				local y = top[2] - (top[2] - 0.4) * k / steps
				local sway = (Kit.noise({ seed, k, 4 }) - 0.5) * 0.3
				lump(
					limb,
					{ top[1] + sway, y, top[3] + sway * 0.5 },
					{ 0.6, (top[2] - 0.4) / steps * 1.5, 0.6 },
					if k % 2 == 0 then SAND_LIGHT else SAND
				)
			end
			lump(limb, { top[1], 0.45, top[3] }, { 2.4, 0.9, 2.4 }, SAND_DARK)
		end
		-- Ripples across a heap's surface, like the wind's lines on a dune.
		local function ripples(limb: Limb, c: Vec, r: Vec, rows: { number }, from: number, to: number)
			for _, theta in rows do
				local points = {}
				for k = 0, 8 do
					local phi = from + (to - from) * k / 8
					local wobble = math.sin(k * 1.7 + theta * 5) * 0.06
					table.insert(
						points,
						at({
							c[1] + r[1] * math.cos(theta + wobble) * math.sin(phi) * 1.01,
							c[2] + r[2] * math.sin(theta + wobble) * 1.01,
							c[3] + r[3] * math.cos(theta + wobble) * math.cos(phi) * 1.01,
						})
					)
				end
				edge(limb, points, 0.3 * s, 0.22 * s, SHADOW, nil)
			end
		end

		-- The body: a great heap of sand, rippled, a golden scarab half buried in its chest, a sandstorm round its middle.
		local body = pet:limb("Body", at({ 0, 8, 0 }))
		heap(body, { 0, 13.4, 0 }, { 4.5, 3.7, 3.2 }, 14, 1)
		heap(body, { 0, 10.4, 0.6 }, { 3.1, 2.0, 2.3 }, 6, 2)
		heap(body, { 0, 8.4, 0 }, { 3.3, 1.4, 2.3 }, 5, 3)
		for _, x in { 1, -1 } do
			heap(body, { 3.6 * x, 15.8, -0.4 }, { 2.2, 1.7, 2.1 }, 4, 4 + x)
		end
		ripples(body, { 0, 13.4, 0 }, { 4.5, 3.7, 3.2 }, { -0.25, 0.05, 0.35 }, -1.0, 1.0)
		ripples(body, { 0, 13.4, 0 }, { 4.5, 3.7, 3.2 }, { 0.15, 0.5 }, math.pi - 1.0, math.pi + 1.0)
		do
			local p = at({ 0, 13.2, 3.25 })
			Kit.egg(body, p, vscale({ 1.6, 2.0, 0.8 }, s), nil, GOLD)
			Kit.egg(body, vadd(p, vscale({ 0, 1.2, 0 }, s)), vscale({ 1.0, 0.8, 0.6 }, s), nil, GOLD_DARK)
			for _, x in { 1, -1 } do
				Kit.egg(body, vadd(p, vscale({ 1.05 * x, 0.1, -0.1 }, s)), vscale({ 1.0, 1.8, 0.4 }, s), nil, GOLD_DARK)
			end
			Kit.egg(body, vadd(p, vscale({ 0, -0.1, 0.35 }, s)), vscale({ 0.7, 0.9, 0.3 }, s), nil, TURQ, NEON)
		end
		do
			local centre = at({ 0, 10.6, 0.3 })
			for k, tilt in { 0.2, -0.25 } do
				local a, b = { 1, 0, 0 }, vnorm({ 0, tilt, 1 })
				local points = ring(centre, a, b, (5.4 + k * 0.5) * s, 18, k)
				for j, p in points do
					if j % 2 == 0 then
						Kit.egg(body, p, vscale({ 0.9, 0.35, 0.9 }, s), nil, if j % 4 == 0 then SAND_LIGHT else SAND)
					end
				end
				loop(body, points, 0.2 * s, 0.12 * s, SAND_LIGHT, nil, vcross(a, b))
				for _, x in { 1, -1 } do
					seg(
						body,
						W,
						at({ 3.0 * x, 10.6, 0.3 }),
						vadd(centre, vscale(a, (5.4 + k * 0.5) * s * x)),
						0.2 * s,
						0.2 * s,
						SAND_LIGHT
					)
				end
			end
		end

		-- The head: a heavy brow over deep-set turquoise eyes, a mouth pouring sand.
		local head = pet:limb("Head", at({ 0, 16.6, 1.4 }))
		heap(head, { 0, 17.6, 1.6 }, { 1.7, 1.4, 1.5 }, 5, 9)
		lump(head, { 0, 18.4, 2.6 }, { 3.6, 1.0, 1.2 }, SAND_DARK)
		for _, x in { 1, -1 } do
			lump(head, { 0.7 * x, 17.8, 3.0 }, { 0.9, 0.7, 0.4 }, MOUTH)
			lump(head, { 0.7 * x, 17.8, 3.12 }, { 0.55, 0.4, 0.3 }, TURQ)
			Kit.egg(head, at({ 0.7 * x, 17.8, 3.2 }), vscale({ 0.34, 0.26, 0.2 }, s), nil, TURQ, NEON)
		end
		lump(head, { 0, 16.7, 3.0 }, { 1.4, 0.7, 0.5 }, MOUTH)
		for k = 0, 3 do
			lump(
				head,
				{ 0.1 * (k % 2), 16.2 - k * 0.55, 3.25 + k * 0.08 },
				{ 0.5, 0.8, 0.5 },
				if k % 2 == 0 then SAND_LIGHT else SAND
			)
		end

		-- Arms of heaped sand, sand pouring from the fists.
		pet:limbPair("LeftArm", "RightArm", at({ 4.8, 15.6, 0 }), function(arm)
			heap(arm, { 5.2, 15.6, 0 }, { 1.9, 1.8, 1.9 }, 5, 11)
			heap(arm, { 5.9, 12.6, 0.3 }, { 1.4, 2.0, 1.5 }, 4, 12)
		end)
		pet:limbPair("LeftForearm", "RightForearm", at({ 6.1, 10.8, 0.5 }), function(forearm)
			heap(forearm, { 6.3, 8.6, 0.8 }, { 1.5, 2.2, 1.6 }, 4, 13)
			heap(forearm, { 6.4, 5.6, 1.2 }, { 1.9, 1.6, 1.9 }, 5, 14)
			for k = -1, 1 do
				lump(forearm, { 6.4 + k * 1.0, 5.2, 2.9 }, { 1.0, 1.1, 0.9 }, SAND_LIGHT)
			end
			pour(forearm, { 6.4, 4.0, 1.2 }, 15)
		end, "LeftArm")

		-- Thick legs of heaped sand on broad dune feet.
		pet:limbPair("LeftLeg", "RightLeg", at({ 2.2, 8.0, 0 }), function(leg)
			heap(leg, { 2.4, 6.0, 0.1 }, { 1.6, 2.2, 1.7 }, 4, 16)
		end)
		pet:limbPair("LeftShin", "RightShin", at({ 2.4, 4.0, 0.2 }), function(shin)
			heap(shin, { 2.5, 2.6, 0.3 }, { 1.5, 1.6, 1.6 }, 3, 17)
			lump(shin, { 2.6, 0.8, 0.9 }, { 3.6, 1.6, 4.4 }, SAND_DARK)
			lump(shin, { 2.6, 1.0, 0.9 }, { 3.2, 1.4, 4.0 }, SAND)
		end, "LeftLeg")

		pet:light(GOLD, 2, 22)
		pet:particles("Sparkles", rgb(255, 226, 160), 10)
		pet:aura(rgb(240, 200, 120), TURQ)
		pet:seat(0, 17.6 * s, -1.0 * s)
	end,
}

return Golems
