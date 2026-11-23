--!strict
-- What the new looks (PetModels/NewLooks) draw with besides the Segmented toolkit: bands, toes, flames, eyes, fur,
-- leaves and flowers, and patterns laid along the blocks of a chain (stripes, cracks, crystals, knobs, manes and
-- hanging fur). Everything is in the pet's own space, in studs (the new looks are drawn at scale 1).
-- Pure data (no Roblox APIs), like the rest of PetModels.

local Kit = require(script.Parent.Parent.Kit)
local Segmented = require(script.Parent.Parent.Segmented)

type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb
type Frame = Segmented.Frame
-- A block of a chain, as Segmented.chain returns it: { centre, axes ({ across, up, along towards the back }), size }.
export type ChainBlock = { any }

local NEON = Kit.NEON
local vadd = Kit.vadd
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vnorm = Kit.vnorm
local vcross = Kit.vcross
local vlength = Kit.vlength

local W = Segmented.WORLD
local block = Segmented.block
local seg = Segmented.seg
local spike = Segmented.spike

local Common = {}

Common.T1 = Kit.inUnits(1)

-- A point on a chain block: `dx` across it, `dy` up it and `dz` along it towards the back.
function Common.on(b: ChainBlock, dx: number, dy: number, dz: number): Vec
	local centre, axes = b[1], b[2]
	return vadd(centre, vadd(vscale(axes[1], dx), vadd(vscale(axes[2], dy), vscale(axes[3], dz))))
end
local on = Common.on

-- A band round a limb from `a` to `b`, `t` of the way along it: glowing, unless `material` says otherwise (a cuff of
-- gold is "SmoothPlastic").
function Common.band(
	limb: Limb,
	a: Vec,
	b: Vec,
	t: number,
	w: number,
	h: number,
	color: Color,
	up: Vec?,
	material: string?
)
	seg(limb, W, vlerp(a, b, t - 0.025), vlerp(a, b, t + 0.025), w + 0.24, h + 0.24, color, material or NEON, up)
end

-- What a cuff of metal or stone is made of, for `band`.
Common.SOLID = "SmoothPlastic"

-- Toes reaching forward from a foot at `heel` (its middle, on the ground), each with a claw: `spread` apart,
-- `length` long.
function Common.toes(
	limb: Limb,
	heel: Vec,
	count: number,
	spread: number,
	length: number,
	size: number,
	skin: Color,
	claw: Color,
	clawMaterial: string?
)
	for k = 1, count do
		local dx = (k - (count + 1) / 2) * spread
		local root = { heel[1] + dx, heel[2] + size * 0.5, heel[3] }
		local tip = { heel[1] + dx * 1.3, heel[2] + size * 0.45, heel[3] + length }
		seg(limb, W, root, tip, size * 0.85, size, skin, nil, nil, size * 0.3)
		spike(
			limb,
			W,
			{ tip[1], tip[2] + 0.1, tip[3] - size * 0.2 },
			{ tip[1] + dx * 0.05, 0.05, tip[3] + size * 1.2 },
			size * 0.8,
			size * 0.7,
			{ 0, 1, 0 },
			claw,
			clawMaterial
		)
	end
end

-- A flame standing on `base`: layers of glowing fire, the outer one `long` along `back` at its foot and `tall` up
-- `up`, each layer inside it smaller, thicker and hotter so it shows through the last, all with their tips leaning
-- back.
function Common.flame(
	limb: Limb,
	base: Vec,
	back: Vec,
	up: Vec,
	long: number,
	tall: number,
	thick: number,
	colors: { Color }
)
	for k, color in colors do
		local size = 1 - (k - 1) * 0.3
		Kit.triangle(
			limb,
			vadd(base, vscale(back, -long * 0.5 * size)),
			vadd(base, vscale(back, long * 0.5 * size)),
			vadd(base, vadd(vscale(back, long * 0.75 * size), vscale(up, tall * size))),
			thick * (1 + (k - 1) * 0.6),
			color,
			NEON
		)
	end
end

-- A big eye on the side of a head, in a frame `e` whose middle is the eye's and whose x points out of the head on the
-- `s` side: a dark socket, a glowing eye, a slit pupil and a white glint.
function Common.eye(limb: Limb, e: Frame, s: number, socket: Color, iris: Color, pupil: Color)
	block(limb, e, { 0, 0, 0 }, { 0.36, 1.6, 2.2 }, socket)
	block(limb, e, { 0.12 * s, 0, 0.1 }, { 0.3, 1.2, 1.7 }, iris, NEON)
	block(limb, e, { 0.26 * s, -0.05, 0.32 }, { 0.14, 1.05, 0.36 }, pupil)
	block(limb, e, { 0.26 * s, 0.3, -0.32 }, { 0.14, 0.36, 0.36 }, Kit.rgb(255, 255, 255), NEON)
end

-- A narrow glowing eye deep in a dark socket, glaring (no glint), `long` from back to front and `tall`, in a frame
-- `e` like `eye`'s; the socket slopes down to the front, under the brow.
function Common.glare(limb: Limb, e: Frame, s: number, socket: Color, iris: Color, long: number, tall: number)
	block(limb, e, { 0, 0, 0 }, { 0.4, tall + 0.5, long + 0.5 }, socket, nil, 0, -0.18)
	block(limb, e, { 0.14 * s, -0.04, 0.05 }, { 0.3, tall, long }, iris, NEON, 0, -0.18)
end

-- A fan of `count` tapering strands (fur, a mane, a beard, moss, spines) from about `root` along `dir`, spread
-- `spread` apart along `across`, each about `length` long (varied by `seed`) and `width` wide at the root, flat
-- with their faces towards `facing`, coloured in turn from `colors`.
function Common.tuft(
	limb: Limb,
	root: Vec,
	dir: Vec,
	across: Vec,
	count: number,
	spread: number,
	length: number,
	width: number,
	facing: Vec,
	colors: { Color },
	seed: number,
	material: string?
)
	local d = vnorm(dir)
	for k = 1, count do
		local off = (k - (count + 1) / 2) * spread
		local n = Kit.noise({ seed, k, 4.7 })
		local base = vadd(root, vscale(across, off))
		local tip = vadd(base, vadd(vscale(d, length * (0.75 + 0.5 * n)), vscale(across, off * 0.35)))
		Kit.taper(limb, base, tip, width, width * 0.45, facing, colors[(k - 1) % #colors + 1], material)
	end
end
local tuft = Common.tuft

-- Shaggy fur hanging down both sides of each block of a chain that `keep` says (all if left out): `count` strands a
-- side to a block, each about `long` times the block's height, `width` wide.
function Common.fringe(
	limb: Limb,
	blocks: { ChainBlock },
	count: number,
	long: number,
	width: number,
	colors: { Color },
	seed: number,
	keep: ((number) -> boolean)?
)
	for i, b in blocks do
		if keep == nil or keep(i) then
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				for k = 1, count do
					local n = Kit.noise({ seed, i, k * s })
					local root =
						on(b, s * size[1] * 0.46, size[2] * (0.2 - 0.1 * n), ((k - 0.5) / count - 0.5) * size[3])
					local tip = vadd(
						root,
						vadd(
							vscale(axes[2], -size[2] * long * (0.8 + 0.45 * n)),
							vadd(vscale(axes[1], s * size[1] * 0.14), vscale(axes[3], size[3] * 0.15))
						)
					)
					Kit.taper(limb, root, tip, width, width * 0.45, axes[1], colors[(i + k) % #colors + 1])
				end
			end
		end
	end
end

-- A mane along the top of each block of a chain that `keep` says (all if left out): `count` strands a block, in a
-- row across its back, standing up and lying back, each about `long` times the block's height and at least `width`
-- wide.
function Common.mane(
	limb: Limb,
	blocks: { ChainBlock },
	count: number,
	long: number,
	width: number,
	colors: { Color },
	seed: number,
	keep: ((number) -> boolean)?,
	material: string?
)
	for i, b in blocks do
		if keep == nil or keep(i) then
			local axes, size = b[2], b[3]
			tuft(
				limb,
				on(b, 0, size[2] * 0.42, -size[3] * 0.2),
				vadd(axes[2], vscale(axes[3], 0.9)),
				axes[1],
				count,
				size[1] * 0.7 / math.max(1, count - 1),
				size[2] * long,
				math.max(width, size[3] * 0.4),
				axes[1],
				colors,
				seed + i,
				material
			)
		end
	end
end

-- Stripes like a tiger's: down each side of each block of a chain, two stripes from the spine tapering to a point,
-- one long and one short, slanting back.
function Common.stripes(
	limb: Limb,
	blocks: { ChainBlock },
	color: Color,
	material: string?,
	keep: ((number) -> boolean)?
)
	for i, b in blocks do
		if keep == nil or keep(i) then
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				for t = 1, 2 do
					local long = size[2] * (if (i + t) % 2 == 0 then 0.74 else 0.46)
					local root = on(b, s * size[1] * 0.5, size[2] * 0.47, (t / 3 - 0.5) * size[3])
					local tip = vadd(root, vadd(vscale(axes[2], -long), vscale(axes[3], long * 0.35)))
					Kit.taper(limb, root, tip, math.max(0.45, size[3] * 0.2), 0.3, axes[1], color, material)
				end
			end
		end
	end
end

-- Cracks of light zigzagging down both flanks of each block of a chain that `keep` says, with a branch off each.
function Common.cracks(
	limb: Limb,
	blocks: { ChainBlock },
	color: Color,
	width: number,
	seed: number,
	keep: ((number) -> boolean)?
)
	for i, b in blocks do
		if keep == nil or keep(i) then
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				local side = vscale(axes[1], s)
				local points = {}
				for k = 0, 3 do
					local sway = (Kit.noise({ seed + i, k, s + 3 }) - 0.5) * size[3] * 0.55
					table.insert(points, on(b, s * size[1] * 0.5, size[2] * (0.4 - k * 0.24), sway))
				end
				for k = 1, #points - 1 do
					seg(limb, W, points[k], points[k + 1], width, 0.26, color, NEON, side, width * 0.8)
				end
				local fork = vadd(
					points[2],
					vadd(
						vscale(axes[2], -size[2] * 0.16),
						vscale(axes[3], (if (i + s) % 2 == 0 then 1 else -1) * size[3] * 0.32)
					)
				)
				seg(limb, W, points[2], fork, width * 0.8, 0.24, color, NEON, side, width * 0.6)
			end
		end
	end
end

-- Clusters of crystal bursting from the top of each block of a chain that `keep` says, leaning back, `size` times
-- the block's height, glowing at their points.
function Common.crystals(
	limb: Limb,
	blocks: { ChainBlock },
	size: number,
	color: Color,
	tip: Color,
	seed: number,
	keep: ((number) -> boolean)?,
	material: string?
)
	for i, b in blocks do
		local axes, dims = b[2], b[3]
		if (keep == nil or keep(i)) and dims[2] > 2 then
			Kit.crystalCluster(
				limb,
				Common.T1,
				on(b, 0, dims[2] * 0.5, 0),
				vadd(axes[2], vscale(axes[3], 0.5)),
				dims[2] * size,
				if dims[2] > 5 then 3 else 2,
				color,
				tip,
				material,
				NEON,
				seed + i * 1.7
			)
		end
	end
end

-- Spikes along the top of each block of a chain that `keep` says, raking back, `long` times the block's height.
function Common.spines(
	limb: Limb,
	blocks: { ChainBlock },
	long: number,
	color: Color,
	material: string?,
	keep: ((number) -> boolean)?
)
	for i, b in blocks do
		if keep == nil or keep(i) then
			local axes, size = b[2], b[3]
			local root = on(b, 0, size[2] * 0.45, size[3] * 0.1)
			local tip = vadd(root, vadd(vscale(axes[2], size[2] * long), vscale(axes[3], size[2] * long * 0.6)))
			Kit.taper(
				limb,
				root,
				tip,
				math.max(0.5, size[3] * 0.5),
				math.max(0.4, size[1] * 0.16),
				axes[1],
				color,
				material
			)
		end
	end
end

-- Rows of dark knobs along each side of the spine of each block of a chain that `keep` says.
function Common.scutes(limb: Limb, blocks: { ChainBlock }, color: Color, keep: ((number) -> boolean)?)
	for i, b in blocks do
		if keep == nil or keep(i) then
			local axes, size = b[2], b[3]
			for _, s in { 1, -1 } do
				for _, t in { -0.22, 0.22 } do
					limb:part(
						on(b, s * size[1] * 0.42, size[2] * 0.5 + 0.15, t * size[3]),
						{ size[1] * 0.1, 0.6, size[3] * 0.26 },
						axes,
						color
					)
				end
			end
		end
	end
end

-- A leaf from `root` to `tip`, `width` across at its widest, its face towards `up`: two flat halves and, with
-- `vein`, a glowing vein down the middle.
function Common.leaf(limb: Limb, root: Vec, tip: Vec, width: number, up: Vec, color: Color, vein: Color?)
	local along = vsub(tip, root)
	local side = vscale(vnorm(vcross(along, up)), width / 2)
	local mid = vlerp(root, tip, 0.42)
	local thick = math.max(0.16, width * 0.06)
	Kit.triangle(limb, root, tip, vadd(mid, side), thick, color)
	Kit.triangle(limb, root, tip, vsub(mid, side), thick, color)
	if vein then
		seg(
			limb,
			W,
			vlerp(root, tip, 0.04),
			vlerp(root, tip, 0.86),
			math.max(0.12, width * 0.07),
			thick * 2.2,
			vein,
			NEON,
			up
		)
	end
end

-- A flower facing `normal` at `centre`: `count` petals `length` long round a glowing middle.
function Common.flower(
	limb: Limb,
	centre: Vec,
	normal: Vec,
	count: number,
	length: number,
	width: number,
	color: Color,
	middle: Color,
	seed: number
)
	local n = vnorm(normal)
	local a = Kit.squareTo(n)
	local b = vcross(n, a)
	for k = 1, count do
		local angle = (k / count + Kit.noise({ seed, 2.2, 1 }) * 0.1) * math.pi * 2
		local out = vadd(vscale(a, math.cos(angle)), vscale(b, math.sin(angle)))
		local tip = vadd(centre, vadd(vscale(out, length), vscale(n, length * 0.3)))
		Common.leaf(limb, vadd(centre, vscale(n, 0.05)), tip, width, n, color)
	end
	Kit.egg(
		limb,
		vadd(centre, vscale(n, length * 0.12)),
		{ length * 0.5, length * 0.5, length * 0.5 },
		nil,
		middle,
		NEON
	)
end

-- A mass of leaves (or any clump) round `centre`: a dark heart filling an egg shape with half-sizes `r`, and
-- `count` chunky blocks turned every which way crowding over it, in the colours given.
function Common.foliage(limb: Limb, centre: Vec, r: Vec, count: number, colors: { Color }, seed: number)
	Kit.egg(limb, centre, vscale(r, 1.7), nil, colors[1])
	local mean = (r[1] + r[2] + r[3]) / 3
	for k = 1, count do
		local n1, n2, n3 = Kit.noise({ seed, k, 1.1 }), Kit.noise({ k, seed, 2.3 }), Kit.noise({ seed + k, 3.7, 7 })
		local theta = (n1 * 1.1 - 0.35) * math.pi * 0.5
		local phi = n2 * math.pi * 2
		local d = 0.6 + 0.35 * n3
		local p = vadd(centre, {
			r[1] * math.cos(theta) * math.sin(phi) * d,
			r[2] * math.sin(theta) * d,
			r[3] * math.cos(theta) * math.cos(phi) * d,
		})
		local size = mean * (0.42 + 0.3 * Kit.noise({ k, k + 0.5, seed }))
		block(
			limb,
			W,
			p,
			{ size, size * 0.8, size },
			colors[(k - 1) % #colors + 1],
			nil,
			n1 * 3,
			(n2 - 0.5) * 1.2,
			(n3 - 0.5) * 1.2
		)
	end
end

-- A pair of legs: the left drawn from `hip` to `knee` to `foot` (on the ground), `w` thick above the knee and `w2`
-- below, its top facing forward, and mirrored for the right. `paw(limb)` adds the foot. With `shin` (a skeleton whose
-- legs bend, such as "FrontLeftShin"), the part below the knee is a limb of its own, hanging from the leg.
function Common.legPair(
	pet: any,
	name: string,
	hip: Vec,
	knee: Vec,
	foot: Vec,
	w: number,
	w2: number,
	color: Color,
	paw: ((Limb) -> ())?,
	shin: string?
)
	local right = (string.gsub(name, "Left", "Right"))
	local function lower(limb: Limb)
		seg(limb, W, knee, foot, w2, w2, color, nil, { 0, 0, 1 }, w2 * 0.4)
		if paw then
			paw(limb)
		end
	end
	pet:limbPair(name, right, hip, function(limb)
		seg(limb, W, hip, knee, w, w, color, nil, { 0, 0, 1 }, w * 0.4)
		if not shin then
			lower(limb)
		end
	end)
	if shin then
		pet:limbPair(shin, (string.gsub(shin, "Left", "Right")), knee, lower, name)
	end
end

-- A jointed leg of an insect or spider through `points` (from the body out), `width` thick at the body and thinner
-- along it, a knob at each joint and a claw past the last point.
function Common.insectLeg(
	limb: Limb,
	points: { Vec },
	width: number,
	color: Color,
	joint: Color,
	tip: Color,
	tipMaterial: string?
)
	for k = 1, #points - 1 do
		local w = width * (1 - 0.18 * (k - 1))
		seg(limb, W, points[k], points[k + 1], w, w, color, nil, nil, w * 0.4)
		if k > 1 then
			block(limb, W, points[k], { w * 1.25, w * 1.25, w * 1.25 }, joint, nil, 0.4, 0.3, 0.2)
		end
	end
	local n = #points
	local along = vnorm(vsub(points[n], points[n - 1]))
	local w = width * (1 - 0.18 * (n - 2))
	Kit.taper(
		limb,
		vsub(points[n], vscale(along, w * 0.3)),
		vadd(points[n], vscale(along, w * 2.2)),
		w * 0.9,
		w * 0.8,
		{ 0, 1, 0 },
		tip,
		tipMaterial
	)
end

-- A vine dangling from `root`, `long` long, curling at its end, a leaf on it.
function Common.tendril(
	limb: Limb,
	root: Vec,
	out: Vec,
	long: number,
	width: number,
	color: Color,
	leaf: Color,
	seed: number
)
	local o = vnorm(out)
	local n = Kit.noise({ seed, 1.7, 3 })
	local mid = vadd(root, vadd(vscale(o, long * 0.25), { 0, -long * 0.55, 0 }))
	local tip = vadd(mid, vadd(vscale(o, long * (0.3 + 0.2 * n)), { 0, -long * 0.3, 0 }))
	local curl = vadd(tip, vadd(vscale(o, -long * 0.12), { 0, long * 0.1, 0 }))
	seg(limb, W, root, mid, width, width, color, nil, nil, width * 0.5)
	seg(limb, W, mid, tip, width * 0.8, width * 0.8, color, nil, nil, width * 0.4)
	seg(limb, W, tip, curl, width * 0.6, width * 0.6, color, nil, nil, width * 0.3)
	Common.leaf(
		limb,
		mid,
		vadd(mid, vadd(vscale(o, long * 0.35), { 0, long * 0.08, 0 })),
		long * 0.22,
		{ 0, 1, 0 },
		leaf
	)
end

-- A glowing ankh standing on a surface at `centre` facing `normal`, its top towards `up`, `size` tall: a loop over a
-- crossbar over a stem.
function Common.ankh(limb: Limb, centre: Vec, up: Vec, normal: Vec, size: number, color: Color)
	local u, n = vnorm(up), vnorm(normal)
	local r = vcross(u, n)
	local w = size * 0.12
	local function p(x: number, y: number): Vec
		return vadd(centre, vadd(vscale(r, x * size), vscale(u, y * size)))
	end
	seg(limb, W, p(0, -0.5), p(0, 0.08), w, w, color, NEON, n, w)
	seg(limb, W, p(-0.28, 0.08), p(0.28, 0.08), w, w, color, NEON, n, w)
	local loop = { p(0, 0.1), p(-0.16, 0.22), p(-0.13, 0.42), p(0, 0.5), p(0.13, 0.42), p(0.16, 0.22), p(0, 0.1) }
	for k = 1, #loop - 1 do
		seg(limb, W, loop[k], loop[k + 1], w * 0.85, w, color, NEON, n, w * 0.8)
	end
end

-- A branch or horn through `points`, `width` across at its root and narrowing to a point: a block between each
-- pair of points and a point at the end (glowing, with `tip`).
function Common.branch(limb: Limb, points: { Vec }, width: number, color: Color, tip: Color?, material: string?)
	Segmented.horn(limb, W, points, width, color, nil, tip, material)
end

-- Points round a spiral, for a ram's horn or a curling tusk: from `base`, winding `turns` times round `axis`
-- (through `centre`) while moving `rise` along it, the distance from the axis going from `r0` to `r1`.
function Common.spiral(
	centre: Vec,
	axis: Vec,
	start: Vec,
	turns: number,
	rise: number,
	r0: number,
	r1: number,
	steps: number
): { Vec }
	local ax = vnorm(axis)
	local u = vnorm(vsub(start, vscale(ax, Kit.vdot(start, ax))))
	local v = vcross(ax, u)
	local points = {}
	for k = 0, steps do
		local t = k / steps
		local angle = turns * 2 * math.pi * t
		local r = r0 + (r1 - r0) * t
		local p = vadd(centre, vadd(vscale(u, r * math.cos(angle)), vscale(v, r * math.sin(angle))))
		table.insert(points, vadd(p, vscale(ax, rise * t)))
	end
	return points
end

-- How long a line is.
Common.length = function(a: Vec, b: Vec): number
	return vlength(vsub(b, a))
end

return Common
