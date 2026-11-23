--!strict
-- The toolkit every pet in the game is drawn with (the zone files beside it): pets built the way the big glowing
-- showpieces of other Roblox games are, from chunky blocks turned to any angle rather than sculpted from voxels. Necks, bodies and
-- tails are chains of blocks following a curve, each block with a lighter cap along its top, a pale belly plate
-- under it, glowing bands across it and a glowing fin on top; heads, legs and wings are blocks, wedges and plates at
-- any angle. Rock is boulders and pillars tiled with slabs round a glowing core that shines through every gap.
-- Everything is drawn in a design's own units, in a frame that can be moved and turned, so a head can be modelled
-- straight and then tilted into place.
-- Pure data (no Roblox APIs), like the rest of PetModels.

local Kit = require(script.Parent.Kit)

type Vec = Kit.Vec
type Color = Kit.Color
type Limb = Kit.Limb

local vadd = Kit.vadd
local vsub = Kit.vsub
local vscale = Kit.vscale
local vlerp = Kit.vlerp
local vdot = Kit.vdot
local vcross = Kit.vcross
local vlength = Kit.vlength
local vnorm = Kit.vnorm

local Segmented = {}

-- Where a drawing sits: its origin, the directions of its own x (the pet's left), y (up) and z (forward), and how
-- big it is drawn (`s`, 1 if left out: a design can grow a head without redrawing it).
export type Frame = { o: Vec, x: Vec, y: Vec, z: Vec, s: number? }

local function sizeOf(f: Frame): number
	return f.s or 1
end

-- Turns: pitch (about x) lifts +z towards +y, yaw (about y) swings +z towards +x, roll (about z) tips +x towards +y.
local function pitchBy(v: Vec, a: number): Vec
	local c, s = math.cos(a), math.sin(a)
	return { v[1], v[2] * c + v[3] * s, -v[2] * s + v[3] * c }
end

local function yawBy(v: Vec, a: number): Vec
	local c, s = math.cos(a), math.sin(a)
	return { v[1] * c + v[3] * s, v[2], -v[1] * s + v[3] * c }
end

local function rollBy(v: Vec, a: number): Vec
	local c, s = math.cos(a), math.sin(a)
	return { v[1] * c - v[2] * s, v[1] * s + v[2] * c, v[3] }
end

local function turned(v: Vec, yaw: number?, pitch: number?, roll: number?): Vec
	return yawBy(pitchBy(rollBy(v, roll or 0), pitch or 0), yaw or 0)
end

-- The pet's own space: no move, no turn.
Segmented.WORLD = { o = { 0, 0, 0 }, x = { 1, 0, 0 }, y = { 0, 1, 0 }, z = { 0, 0, 1 } } :: Frame

-- A point given in a frame, in the pet's space.
local function place(f: Frame, p: Vec): Vec
	local k = sizeOf(f)
	return vadd(f.o, vadd(vscale(f.x, p[1] * k), vadd(vscale(f.y, p[2] * k), vscale(f.z, p[3] * k))))
end

-- A direction given in a frame, in the pet's space.
local function turn(f: Frame, v: Vec): Vec
	return vadd(vscale(f.x, v[1]), vadd(vscale(f.y, v[2]), vscale(f.z, v[3])))
end

Segmented.place = place
Segmented.turn = turn

-- A frame inside `parent` (the pet's space if left out): at `origin` in it, rolled, then pitched (nose up for a
-- positive pitch), then yawed (nose to the pet's left for a positive yaw), and drawn `size` times as big.
function Segmented.frame(origin: Vec, yaw: number?, pitch: number?, roll: number?, parent: Frame?, size: number?): Frame
	local p = parent or Segmented.WORLD
	return {
		o = place(p, origin),
		x = turn(p, turned({ 1, 0, 0 }, yaw, pitch, roll)),
		y = turn(p, turned({ 0, 1, 0 }, yaw, pitch, roll)),
		z = turn(p, turned({ 0, 0, 1 }, yaw, pitch, roll)),
		s = sizeOf(p) * (size or 1),
	}
end

-- Axes for a part whose own z runs along `along`, with its own y turned as near to `up` as it can be.
local function axesAlong(along: Vec, up: Vec): { Vec }
	local z = vnorm(along)
	local y = vsub(up, vscale(z, vdot(up, z)))
	if vdot(y, y) < 1e-6 then
		y = Kit.squareTo(z)
	end
	y = vnorm(y)
	return { vcross(y, z), y, z }
end
Segmented.axesAlong = axesAlong

-- A block centred on `c`, `size` along the frame's axes, turned within the frame by `yaw`, `pitch` and `roll`.
function Segmented.block(
	limb: Limb,
	f: Frame,
	c: Vec,
	size: Vec,
	color: Color,
	material: string?,
	yaw: number?,
	pitch: number?,
	roll: number?,
	shape: string?
)
	local axes = {
		turn(f, turned({ 1, 0, 0 }, yaw, pitch, roll)),
		turn(f, turned({ 0, 1, 0 }, yaw, pitch, roll)),
		turn(f, turned({ 0, 0, 1 }, yaw, pitch, roll)),
	}
	limb:part(place(f, c), vscale(size, sizeOf(f)), axes, color, material, nil, shape)
end

-- A wedge, set like `block`: full height at its own back (+z), sloping down to an edge along its bottom front (-z).
function Segmented.wedge(
	limb: Limb,
	f: Frame,
	c: Vec,
	size: Vec,
	color: Color,
	material: string?,
	yaw: number?,
	pitch: number?,
	roll: number?
)
	Segmented.block(limb, f, c, size, color, material, yaw, pitch, roll, "Wedge")
end

-- A block from `a` to `b` (in the frame), `w` across and `h` tall, its top turned towards `up` (the frame's up if
-- left out), `extra` longer than the gap (half at each end), so a chain of them closes round a bend.
function Segmented.seg(
	limb: Limb,
	f: Frame,
	a: Vec,
	b: Vec,
	w: number,
	h: number,
	color: Color,
	material: string?,
	up: Vec?,
	extra: number?
)
	local pa, pb = place(f, a), place(f, b)
	local along = vsub(pb, pa)
	local axes = axesAlong(along, if up then turn(f, up) else f.y)
	local k = sizeOf(f)
	limb:part(vlerp(pa, pb, 0.5), { w * k, h * k, vlength(along) + (extra or 0) * k }, axes, color, material)
end

-- A wedge point from its broad end at `a` to an edge at `b` (a claw, a tooth, a horn's tip), its broad face
-- `width` across, square to `facing`, `thick` through.
function Segmented.spike(
	limb: Limb,
	f: Frame,
	a: Vec,
	b: Vec,
	width: number,
	thick: number,
	facing: Vec,
	color: Color,
	material: string?
)
	local k = sizeOf(f)
	Kit.taper(limb, place(f, a), place(f, b), width * k, thick * k, turn(f, facing), color, material)
end

-- A flat triangle between three points, `thick` through (fins, frills, wing membranes).
function Segmented.plate(limb: Limb, f: Frame, a: Vec, b: Vec, c: Vec, thick: number, color: Color, material: string?)
	Kit.triangle(limb, place(f, a), place(f, b), place(f, c), thick * sizeOf(f), color, material)
end

-- An egg shape centred on `c`, `size` along the frame's axes.
function Segmented.ball(limb: Limb, f: Frame, c: Vec, size: Vec, color: Color, material: string?)
	Kit.egg(limb, place(f, c), vscale(size, sizeOf(f)), { f.x, f.y, f.z }, color, material)
end

-- A tapering horn through `points` (in the frame), `width` across at its root, in blocks that narrow along it and a
-- point at the end; with `ring`, a glowing band at each joint, and with `tip`, a glowing point.
function Segmented.horn(
	limb: Limb,
	f: Frame,
	points: { Vec },
	width: number,
	color: Color,
	ring: Color?,
	tip: Color?,
	material: string?
)
	local n = #points
	for i = 1, n - 1 do
		local w0 = width * (1 - 0.62 * (i - 1) / (n - 1))
		local a, b = points[i], points[i + 1]
		local side = Kit.squareTo(vsub(b, a))
		if i == n - 1 then
			Segmented.spike(limb, f, a, b, w0, w0, side, tip or color, if tip then material else nil)
		else
			Segmented.seg(limb, f, a, b, w0, w0, color, nil, side, w0 * 0.3)
			if ring and i > 1 then
				Segmented.seg(
					limb,
					f,
					vlerp(a, b, -0.06),
					vlerp(a, b, 0.06),
					w0 * 1.12,
					w0 * 1.12,
					ring,
					material,
					side
				)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Chains: necks, bodies and tails

-- A point on a chain: where it runs through, and how wide and tall it is there.
export type Link = { number } -- { x, y, z, width, height }

export type ChainStyle = {
	color: Color,
	-- A lighter cap along the top of each block.
	top: Color?,
	-- The plate under each block, and whether it glows.
	belly: Color?,
	bellyMaterial: string?,
	-- Glowing bands across the top and sides of each block: their colour, how many to a block, and how far (radians)
	-- each leans with its top towards the front, so the bands run down the flanks like ribs.
	stripe: Color?,
	stripes: number?,
	stripeLean: number?,
	-- A glowing fin on top of each block (`fin`), `finSize` times the block's height tall; `skip(i)` leaves block i
	-- without one (where a rider sits).
	fin: Color?,
	finSize: number?,
	skip: ((number) -> boolean)?,
	-- A spike out of each side of each block, pointing back (`spikes`), `spikeSize` times the block's height long.
	spikes: Color?,
	spikeSize: number?,
	-- Which way the chain's top faces before it is squared to the chain (up if left out).
	dorsal: Vec?,
	-- The material of the glowing parts.
	glow: string?,
}

-- A chain of blocks through `links`, which run from the front of the pet to the back (head to tail), in the frame.
-- Returns, for each block, its centre, its axes ({ across, up, along towards the back }) and its size, so a design
-- can add more to it.
function Segmented.chain(limb: Limb, f: Frame, links: { Link }, style: ChainStyle): { { any } }
	local out = {}
	local glow = style.glow or Kit.NEON
	local dorsal = turn(f, style.dorsal or { 0, 1, 0 })
	local scale = sizeOf(f)
	for i = 1, #links - 1 do
		local a, b = links[i], links[i + 1]
		local pa, pb = place(f, { a[1], a[2], a[3] }), place(f, { b[1], b[2], b[3] })
		local w, h = (a[4] + b[4]) / 2 * scale, (a[5] + b[5]) / 2 * scale
		local along = vsub(pb, pa)
		local length = vlength(along)
		local axes = axesAlong(along, dorsal)
		local centre = vlerp(pa, pb, 0.5)
		local x, y, z = axes[1], axes[2], axes[3]
		local function at(dx: number, dy: number, dz: number): Vec
			return vadd(centre, vadd(vscale(x, dx), vadd(vscale(y, dy), vscale(z, dz))))
		end
		local extra = math.min(w, h) * 0.22
		limb:part(centre, { w, h, length + extra }, axes, style.color)
		if style.top then
			limb:part(at(0, h * 0.5, 0), { w * 0.74, h * 0.14, length + extra * 0.4 }, axes, style.top)
		end
		if style.belly then
			limb:part(
				at(0, -h * 0.42, -length * 0.04),
				{ w * 0.84, h * 0.36, length * 0.84 },
				axes,
				style.belly,
				style.bellyMaterial
			)
		end
		if style.stripe then
			local count = style.stripes or 1
			local lean = style.stripeLean or 0
			local thick = math.max(0.25, length * 0.12)
			local rim = math.max(0.1, math.min(w, h) * 0.035)
			-- Leaning the band forward: its own up tips towards the front (-z along the chain).
			local up = vnorm(vsub(vscale(y, math.cos(lean)), vscale(z, math.sin(lean))))
			local bandAxes = { x, up, vcross(x, up) }
			for k = 1, count do
				local offset = (k / (count + 1) - 0.5) * length
				local high, low = h * 0.5 + rim, -h * 0.18
				local tall = (high - low) / math.cos(lean)
				limb:part(
					vadd(at(0, 0, offset), vscale(up, (high + low) / 2 / math.cos(lean))),
					{ w + rim * 2, tall, thick },
					bandAxes,
					style.stripe,
					glow
				)
			end
		end
		if style.fin and not (style.skip and style.skip(i)) then
			local tall = h * (style.finSize or 0.5)
			local top = h * 0.5 + h * 0.07 - 0.1
			Kit.triangle(
				limb,
				at(0, top, -length * 0.36),
				at(0, top, length * 0.3),
				at(0, top + tall, length * 0.62),
				math.max(0.35, w * 0.14),
				style.fin,
				glow
			)
		end
		if style.spikes then
			local long = h * (style.spikeSize or 0.3)
			for _, s in { 1, -1 } do
				local root = at(s * w * 0.42, h * 0.05, -length * 0.1)
				local tip = vadd(at(s * (w * 0.5 + long * 0.7), h * 0.12, length * 0.15), vscale(z, long * 0.6))
				Kit.taper(limb, root, tip, math.max(0.3, h * 0.16), math.max(0.25, h * 0.12), y, style.spikes)
			end
		end
		table.insert(out, { centre, axes, { w, h, length } })
	end
	return out
end

-- A limb of rock (or anything hewn): a glowing core from `a` to `b`, `w` across and `h` tall, and over it `count`
-- blocks with a thin gap between each, so the core shines through the cracks. Each block is turned a little, by
-- `seed`, so they look hewn rather than stacked.
function Segmented.plated(
	limb: Limb,
	f: Frame,
	a: Vec,
	b: Vec,
	w: number,
	h: number,
	count: number,
	color: Color,
	dark: Color,
	core: Color,
	seed: number,
	up: Vec?
)
	local pa, pb = place(f, a), place(f, b)
	local along = vsub(pb, pa)
	local length = vlength(along)
	local axes = axesAlong(along, if up then turn(f, up) else f.y)
	w *= sizeOf(f)
	h *= sizeOf(f)
	limb:part(vlerp(pa, pb, 0.5), { w * 0.8, h * 0.8, length }, axes, core, Kit.NEON)
	local gap = math.max(0.16, length * 0.025)
	local piece = (length - gap * (count - 1)) / count
	for k = 1, count do
		local t = ((k - 0.5) * (piece + gap)) / length
		local n1, n2 = Kit.noise({ seed, k, 1 }), Kit.noise({ k, seed, 5 })
		local tilt = (n1 - 0.5) * 0.12
		local c = vlerp(pa, pb, t)
		local ax = {
			vnorm(vadd(axes[1], vscale(axes[3], tilt))),
			axes[2],
			vnorm(vsub(axes[3], vscale(axes[1], tilt))),
		}
		ax[2] = vnorm(vcross(ax[3], ax[1]))
		local grow = 1 + (n2 - 0.5) * 0.1
		limb:part(c, { w * grow, h * (2 - grow), piece }, ax, if n2 < 0.3 then dark else color)
	end
end

----------------------------------------------------------------------------------------------------------------
-- Hewn rock: boulders and pillars of slabs over a glowing core, which shines through every gap between them

-- A slab of a boulder or pillar, for a design to colour: where the middle of its face is and which way it faces (in
-- the pet's space), its row (from the top of a boulder, or from the start of a pillar), and how far round the row
-- it is (radians from the front, from -pi to pi).
export type Tile = { at: Vec, normal: Vec, row: number, angle: number }

export type RockStyle = {
	-- How deep the slabs are, and the gap between them (0.3 if left out), in the frame's units.
	thick: number,
	gap: number?,
	-- The glowing core, and how big it is beside the rock (0.9 if left out).
	core: Color,
	coreSize: number?,
	-- A slab's colour and material, or nil to leave it out (to open a hollow).
	pick: (Tile) -> (Color?, string?),
	-- Glowing cracks zigzagging across about `crackShare` of the slabs (0.3 if left out).
	crack: Color?,
	crackShare: number?,
	-- Varies the slabs, so no two boulders look alike.
	seed: number,
}

-- One slab, its face's middle at `at`, facing about `normal`, its own up along `up`; tipped and raised a little
-- (by `seed`) so no two lie quite flush. Returns whether it was drawn.
local function slab(
	limb: Limb,
	at: Vec,
	normal: Vec,
	up: Vec,
	w: number,
	h: number,
	style: RockStyle,
	k: number,
	tile: Tile,
	seed: number
): boolean
	local color, material = style.pick(tile)
	if color == nil then
		return false
	end
	local thick = style.thick * k
	local n1, n2, n3 = Kit.noise({ seed, 1.3, 7 }), Kit.noise({ 3.1, seed, 2 }), Kit.noise({ 5, 9.7, seed })
	local n4, n5 = Kit.noise({ seed, 6.1, 2.7 }), Kit.noise({ 8.3, seed, 4.1 })
	local square = axesAlong(normal, up)
	local out = vnorm(vadd(normal, vadd(vscale(square[1], (n1 - 0.5) * 0.22), vscale(square[2], (n2 - 0.5) * 0.22))))
	local axes = axesAlong(out, up)
	-- Slabs a little bigger or smaller than their place and pushed off it, so the cracks between them wander
	-- rather than running in straight rows.
	w *= 1 + (n4 - 0.5) * 0.22
	h *= 1 + (n5 - 0.5) * 0.3
	local nudge = vadd(vscale(square[1], (n5 - 0.5) * w * 0.12), vscale(square[2], (n4 - 0.5) * h * 0.2))
	local face = vadd(vadd(at, nudge), vscale(normal, (n3 - 0.5) * thick * 0.35))
	limb:part(vadd(face, vscale(out, -thick / 2)), { w, h, thick }, axes, color, material)
	if style.crack and Kit.noise({ seed, 4.4, 1.9 }) < (style.crackShare or 0.3) then
		-- A crack of light from the slab's top edge to its bottom edge, kinked in the middle.
		local points = {}
		for j = 0, 2 do
			local sway = (Kit.noise({ seed, j, 8.2 }) - 0.5) * w * 0.5
			table.insert(points, vadd(face, vadd(vscale(axes[1], sway), vscale(axes[2], h * (0.48 - j * 0.48)))))
		end
		for j = 1, 2 do
			Segmented.seg(
				limb,
				Segmented.WORLD,
				points[j],
				points[j + 1],
				0.24 * k,
				0.16 * k,
				style.crack,
				Kit.NEON,
				out
			)
		end
	end
	return true
end

-- A boulder: an egg shape centred on `c` (in the frame) with half-sizes `r`, tiled in `rows` rows of slabs from top
-- to bottom, `around` to the row at its widest and fewer towards the top and bottom, each row set half a slab round
-- from the last like courses of stone. Inside it a glowing core shows through the gaps. Returns how many slabs it
-- drew.
function Segmented.boulder(limb: Limb, f: Frame, c: Vec, r: Vec, rows: number, around: number, style: RockStyle): number
	local k = sizeOf(f)
	Kit.egg(limb, place(f, c), vscale(r, 2 * (style.coreSize or 0.9) * k), { f.x, f.y, f.z }, style.core, Kit.NEON)
	local gap = (style.gap or 0.3) * k
	local function surface(theta: number, phi: number): Vec
		local cos = math.cos(theta)
		return place(f, vadd(c, { r[1] * cos * math.sin(phi), r[2] * math.sin(theta), r[3] * cos * math.cos(phi) }))
	end
	local step = math.pi / rows
	local drawn = 0
	for row = 1, rows do
		local theta = math.pi / 2 - (row - 0.5) * step
		local count = math.max(4, math.floor(around * math.cos(theta) + 0.5))
		local turnStep = 2 * math.pi / count
		local shift = ((row % 2) * 0.5 + (Kit.noise({ style.seed, row, 11 }) - 0.5) * 0.4) * turnStep
		for j = 1, count do
			local phi = (j - 1) * turnStep + shift
			local cos = math.cos(theta)
			local normal =
				vnorm(turn(f, { cos * math.sin(phi) / r[1], math.sin(theta) / r[2], cos * math.cos(phi) / r[3] }))
			local at = surface(theta, phi)
			local w = vlength(vsub(surface(theta, phi + turnStep / 2), surface(theta, phi - turnStep / 2))) - gap
			local h = vlength(vsub(surface(theta + step / 2, phi), surface(theta - step / 2, phi))) - gap
			local up = vsub(surface(theta + 0.01, phi), surface(theta - 0.01, phi))
			local tile = { at = at, normal = normal, row = row, angle = (phi + math.pi) % (2 * math.pi) - math.pi }
			if slab(limb, at, normal, up, w, h, style, k, tile, style.seed * 131 + row * 17 + j) then
				drawn += 1
			end
		end
	end
	return drawn
end

-- A pillar (an arm, a leg): from `a` to `b` (in the frame), `ra` round at `a` and `rb` at `b`, tiled in `rows`
-- rings of `around` slabs each round a glowing core. Returns how many slabs it drew.
function Segmented.pillar(
	limb: Limb,
	f: Frame,
	a: Vec,
	b: Vec,
	ra: number,
	rb: number,
	rows: number,
	around: number,
	style: RockStyle
): number
	local k = sizeOf(f)
	local pa, pb = place(f, a), place(f, b)
	local along = vsub(pb, pa)
	local length = vlength(along)
	local axis = vnorm(along)
	local front = vsub(f.z, vscale(axis, vdot(f.z, axis)))
	if vdot(front, front) < 1e-6 then
		front = Kit.squareTo(axis)
	end
	front = vnorm(front)
	local side = vcross(axis, front)
	local thin = math.min(ra, rb) * k
	limb:part(vlerp(pa, pb, 0.5), { thin * 1.3, thin * 1.3, length }, axesAlong(along, front), style.core, Kit.NEON)
	local gap = (style.gap or 0.3) * k
	local turnStep = 2 * math.pi / around
	local drawn = 0
	for row = 1, rows do
		local t = (row - 0.5) / rows
		local centre = vlerp(pa, pb, t)
		local radius = (ra + (rb - ra) * t) * k
		local shift = ((row % 2) * 0.5 + (Kit.noise({ style.seed, row, 23 }) - 0.5) * 0.4) * turnStep
		for j = 1, around do
			local phi = (j - 1) * turnStep + shift
			local normal = vadd(vscale(front, math.cos(phi)), vscale(side, math.sin(phi)))
			local at = vadd(centre, vscale(normal, radius))
			local w = 2 * radius * math.sin(turnStep / 2) - gap
			local tile = { at = at, normal = normal, row = row, angle = (phi + math.pi) % (2 * math.pi) - math.pi }
			if
				slab(limb, at, normal, axis, w, length / rows - gap, style, k, tile, style.seed * 137 + row * 19 + j)
			then
				drawn += 1
			end
		end
	end
	return drawn
end

return Segmented
