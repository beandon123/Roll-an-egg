--!strict
-- The toolkit pet designs are drawn with (see PetModels/Designs and the zone files beside it). Every pet is drawn with
-- PetModels/Segmented and PetModels/Common, which build on the parts here: thin details at any angle (`blade`,
-- `taper`, `triangle`, `egg`, `feather`, or in a design's own units with `inUnits`), so they stay crisp however big a
-- pet is shown, plus vectors, colours, curls for tails and tentacles, steady noise for speckles and patches, and
-- crystals. (The voxel blocks and sculpting the first pets were drawn with were deleted with them, 23 Nov 2026.)
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.

local Kit = {}
export type Color = { number }
export type Vec = { number }
export type Pet = any
export type Limb = any
export type Design = {
	name: string,
	-- One of PetModels.SKELETONS: decides which limbs the pet has and so which animations it uses.
	skeleton: string,
	-- How it moves: "Walk" (default), "Hop", "Waddle", "Stomp", "Swim" or "Crawl".
	gait: string?,
	-- The move it plays running flat out (ridden), when it isn't its skeleton's usual one for its gait: a move of its
	-- skeleton whose name ends in "Run" (see PetAnimations.runFor).
	run: string?,
	-- How high it floats, in voxels, for pets that swim through the air.
	hover: number?,
	-- Studs per voxel; bigger pets are drawn with more voxels, small ones get a bigger scale to be rideable.
	scale: number?,
	-- For winged pets: how far (radians) each wing turns out from how it is drawn to be spread for flight.
	wingSpread: number?,
	-- Set on pets taken out of the game for now: the rarity they last hatched as. No egg hatches a shelved pet, but
	-- players who have one keep it, so it is still drawn.
	shelved: string?,
	-- Set on a new look drawn for another pet (that pet's name), to be compared with it in the admin panel until the
	-- owner picks one. No egg hatches it; it has the rarity of the pet it is a look for.
	alternateOf: string?,
	draw: (Pet) -> (),
}

local function rgb(r: number, g: number, b: number): Color
	return { r, g, b }
end

local NEON = "Neon"

export type Curl = {
	-- The middle of the curl.
	centre: { number },
	-- The two axes (1 to 3 for x, y, z) of the plane it curls in.
	plane: { number },
	-- Where it starts, as an angle round the middle (radians, from the first axis towards the second).
	from: number,
	-- How far round it goes, in whole turns; negative goes the other way.
	turns: number,
	-- How far from the middle it is at the start and at the end.
	radius: { number },
	-- How thick the tube is (its radius) at the start and at the end.
	width: { number },
}

-- Points round a curl, for the tip of a tentacle or tail, to follow the points leading up to it.
local function curl(c: Curl): { { number } }
	local points = {}
	local count = math.max(4, math.ceil(math.abs(c.turns) * 12))
	for i = 0, count do
		local f = i / count
		local angle = c.from + c.turns * 2 * math.pi * f
		local r = c.radius[1] + (c.radius[2] - c.radius[1]) * f
		local point = { c.centre[1], c.centre[2], c.centre[3], c.width[1] + (c.width[2] - c.width[1]) * f }
		point[c.plane[1]] += r * math.cos(angle)
		point[c.plane[2]] += r * math.sin(angle)
		table.insert(points, point)
	end
	return points
end

-- `points` followed by `more`.
local function andThen(points: { { number } }, more: { { number } }): { { number } }
	local all = table.clone(points)
	table.move(more, 1, #more, #all + 1, all)
	return all
end

-- `points` mirrored to the other side of the pet.
local function mirrorPoints(points: { { number } }): { { number } }
	local other = {}
	for _, point in points do
		table.insert(other, { -point[1], point[2], point[3], point[4] })
	end
	return other
end

----------------------------------------------------------------------------------------------------------------
-- Parts at an angle, for the most detailed pets: blades, wedge points and egg shapes pointed any way, in voxels.

local function vadd(a: Vec, b: Vec): Vec
	return { a[1] + b[1], a[2] + b[2], a[3] + b[3] }
end

local function vsub(a: Vec, b: Vec): Vec
	return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
end

local function vscale(a: Vec, s: number): Vec
	return { a[1] * s, a[2] * s, a[3] * s }
end

local function vlerp(a: Vec, b: Vec, t: number): Vec
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local function vdot(a: Vec, b: Vec): number
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function vcross(a: Vec, b: Vec): Vec
	return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
end

local function vlength(a: Vec): number
	return math.sqrt(vdot(a, a))
end

local function vnorm(a: Vec): Vec
	local length = vlength(a)
	return if length > 1e-9 then vscale(a, 1 / length) else { 0, 1, 0 }
end

-- Some direction square to `a`, for when the one wanted lines up with it.
local function squareTo(a: Vec): Vec
	local x = vcross(a, { 1, 0, 0 })
	if vdot(x, x) < 1e-6 then
		x = vcross(a, { 0, 0, 1 })
	end
	return vnorm(x)
end

-- Axes for a part whose own y runs along `along`, with its own z turned as near to `facing` as it can be.
local function axesAlong(along: Vec, facing: Vec): { Vec }
	local y = vnorm(along)
	local x = vcross(y, facing)
	x = if vdot(x, x) < 1e-6 then squareTo(y) else vnorm(x)
	return { x, y, vcross(x, y) }
end

-- A flat blade (a block) from `a` to `b`, `width` across and `thickness` through, its broad face towards `facing`.
local function blade(
	limb: Limb,
	a: Vec,
	b: Vec,
	width: number,
	thickness: number,
	facing: Vec,
	color: Color,
	material: string?
)
	limb:part(
		vlerp(a, b, 0.5),
		{ width, vlength(vsub(b, a)), thickness },
		axesAlong(vsub(b, a), facing),
		color,
		material
	)
end

-- A wedge from its broad end at `a` to an edge at `b`: a feather's tip, a claw, the hook of a beak. Its broad face
-- (`width` across) is towards `facing`, `thickness` through it. One side runs straight on from the part before it,
-- the other slants in to the point.
local function taper(
	limb: Limb,
	a: Vec,
	b: Vec,
	width: number,
	thickness: number,
	facing: Vec,
	color: Color,
	material: string?
)
	-- A Roblox wedge narrows towards its own -z, along its bottom: point that at `b`, its own x through it.
	local z = vnorm(vsub(a, b))
	local x = vsub(facing, vscale(z, vdot(facing, z)))
	x = if vdot(x, x) < 1e-6 then squareTo(z) else vnorm(x)
	local y = vcross(z, x)
	limb:part(vlerp(a, b, 0.5), { thickness, width, vlength(vsub(b, a)) }, { x, y, z }, color, material, nil, "Wedge")
end

-- A flat triangle between three points, `thickness` thick (for wing membranes): two wedges, split along the line
-- from the corner opposite its longest side, square to that side.
local function triangle(limb: Limb, a: Vec, b: Vec, c: Vec, thickness: number, color: Color, material: string?)
	local ab, ac, bc = vsub(b, a), vsub(c, a), vsub(c, b)
	local abd, acd, bcd = vdot(ab, ab), vdot(ac, ac), vdot(bc, bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = vsub(b, a), vsub(c, a), vsub(c, b)
	local right = vnorm(vcross(ac, ab))
	local up = vnorm(vcross(bc, right))
	local back = vnorm(bc)
	local height = math.abs(vdot(ab, up))
	local wedge = "Wedge"
	limb:part(
		vlerp(a, b, 0.5),
		{ thickness, height, math.abs(vdot(ab, back)) },
		{ right, up, back },
		color,
		material,
		nil,
		wedge
	)
	limb:part(
		vlerp(a, c, 0.5),
		{ thickness, height, math.abs(vdot(ac, back)) },
		{ vscale(right, -1), up, vscale(back, -1) },
		color,
		material,
		nil,
		wedge
	)
end

-- An egg shape at `center`, `size` along its axes (default lined up with the pet).
local function egg(limb: Limb, center: Vec, size: Vec, axes: { Vec }?, color: Color, material: string?)
	limb:part(center, size, axes or { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }, color, material, nil, "Ball")
end

export type Band = { color: Color, material: string?, to: number }

-- A feather from `root`, `length` long along `direction`, in bands of colour from the root out (each ending
-- `to` of the way along), narrowing a little band by band and ending in a point.
local function feather(
	limb: Limb,
	root: Vec,
	direction: Vec,
	length: number,
	width: number,
	thickness: number,
	facing: Vec,
	bands: { Band }
)
	local d = vnorm(direction)
	local from = 0
	for index, band in bands do
		local a, b = vadd(root, vscale(d, from * length)), vadd(root, vscale(d, band.to * length))
		local w = width * (1 - 0.08 * (index - 1))
		if index == #bands then
			taper(limb, a, b, w, thickness, facing, band.color, band.material)
		else
			blade(limb, a, b, w, thickness, facing, band.color, band.material)
		end
		from = band.to
	end
end

----------------------------------------------------------------------------------------------------------------
-- Noise, units and crystals

-- A steady pseudo-random number from 0 to 1 for a point: the same every time, for speckles and dapples.
local function noise(p: Vec): number
	local n = math.sin(p[1] * 12.9898 + p[2] * 78.233 + p[3] * 37.719) * 43758.5453
	return n - math.floor(n)
end

-- Soft noise from 0 to 1 that changes smoothly over about `size` design units: for patches (moss, dapples, grizzled
-- fur) rather than the speckle `noise` gives.
local function patches(p: Vec, size: number): number
	local x, y, z = p[1] / size, p[2] / size, p[3] / size
	local x0, y0, z0 = math.floor(x), math.floor(y), math.floor(z)
	local fx, fy, fz = x - x0, y - y0, z - z0
	fx, fy, fz = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy), fz * fz * (3 - 2 * fz)
	local function at(i: number, j: number, k: number): number
		return noise({ x0 + i, y0 + j, z0 + k })
	end
	local function mix(a: number, b: number, t: number): number
		return a + (b - a) * t
	end
	return mix(
		mix(mix(at(0, 0, 0), at(1, 0, 0), fx), mix(at(0, 1, 0), at(1, 1, 0), fx), fy),
		mix(mix(at(0, 0, 1), at(1, 0, 1), fx), mix(at(0, 1, 1), at(1, 1, 1), fx), fy),
		fz
	)
end

-- Angled parts placed in a design's own units (`u` of them to a voxel), so a design can use one set of numbers for
-- all its parts.
local function inUnits(u: number)
	local t = {}
	t.unit = u
	function t.at(p: Vec): Vec
		return { p[1] / u, p[2] / u, p[3] / u }
	end
	function t.blade(
		limb: Limb,
		a: Vec,
		b: Vec,
		width: number,
		thick: number,
		facing: Vec,
		color: Color,
		material: string?
	)
		blade(limb, t.at(a), t.at(b), width / u, thick / u, facing, color, material)
	end
	function t.taper(
		limb: Limb,
		a: Vec,
		b: Vec,
		width: number,
		thick: number,
		facing: Vec,
		color: Color,
		material: string?
	)
		taper(limb, t.at(a), t.at(b), width / u, thick / u, facing, color, material)
	end
	function t.triangle(limb: Limb, a: Vec, b: Vec, c: Vec, thick: number, color: Color, material: string?)
		triangle(limb, t.at(a), t.at(b), t.at(c), thick / u, color, material)
	end
	-- A ball (or egg shape, given three sizes) centred on a point.
	function t.ball(limb: Limb, centre: Vec, size: number | Vec, color: Color, material: string?)
		local s: Vec = if type(size) == "number" then { size, size, size } else size
		egg(limb, t.at(centre), { s[1] / u, s[2] / u, s[3] / u }, nil, color, material)
	end
	-- A chain of blades through points, `width` across, narrowing to a point at the end: a branch, a horn, a vine.
	function t.branch(limb: Limb, points: { Vec }, width: number, facing: Vec, color: Color, material: string?)
		for index = 1, #points - 1 do
			local w = width * (1 - 0.5 * (index - 1) / math.max(1, #points - 1))
			if index == #points - 1 then
				t.taper(limb, points[index], points[index + 1], w, w, facing, color, material)
			else
				t.blade(limb, points[index], points[index + 1], w, w, facing, color, material)
			end
		end
	end
	return t
end

-- A crystal (of ice, or any gem) growing from `base` along `dir`, `length` long and `width` across: a four-sided
-- shaft turned to show an edge, ending in a four-faced point. `tip` colours the point; `material` and `tipMaterial`
-- (such as "Neon") make them glow. `T` is the design's `inUnits`.
local function crystal(
	limb: Limb,
	T: any,
	base: Vec,
	dir: Vec,
	length: number,
	width: number,
	color: Color,
	tip: Color,
	material: string?,
	tipMaterial: string?
)
	local d = vnorm(dir)
	local side = squareTo(d)
	local edge = vnorm(vadd(side, vcross(d, side)))
	local shaftEnd = vadd(base, vscale(d, length * 0.66))
	local point = vadd(base, vscale(d, length))
	T.blade(limb, vadd(base, vscale(d, -width * 0.4)), shaftEnd, width, width, edge, color, material)
	T.taper(limb, shaftEnd, point, width, width, edge, tip, tipMaterial)
	T.taper(limb, shaftEnd, point, width, width, vcross(d, edge), tip, tipMaterial)
end

-- A cluster of crystals bursting from `base` along about `dir`: one big one and `count` smaller ones leaning out
-- round it, `size` the length of the biggest. `seed` varies the cluster, so no two look alike.
local function crystalCluster(
	limb: Limb,
	T: any,
	base: Vec,
	dir: Vec,
	size: number,
	count: number,
	color: Color,
	tip: Color,
	material: string?,
	tipMaterial: string?,
	seed: number?
)
	local d = vnorm(dir)
	local side = squareTo(d)
	local other = vcross(d, side)
	crystal(limb, T, base, d, size, size * 0.3, color, tip, material, tipMaterial)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + (seed or 0)
		local lean = 0.45 + 0.35 * noise({ i, seed or 0, 3 })
		local out = vnorm(vadd(d, vadd(vscale(side, math.cos(a) * lean), vscale(other, math.sin(a) * lean))))
		local length = size * (0.45 + 0.3 * noise({ seed or 0, i, 7 }))
		local from = vadd(base, vadd(vscale(side, math.cos(a) * size * 0.12), vscale(other, math.sin(a) * size * 0.12)))
		crystal(limb, T, from, out, length, length * 0.32, color, tip, material, tipMaterial)
	end
end

----------------------------------------------------------------------------------------------------------------

Kit.rgb = rgb
Kit.NEON = NEON
Kit.curl = curl
Kit.andThen = andThen
Kit.mirrorPoints = mirrorPoints
Kit.vadd = vadd
Kit.vsub = vsub
Kit.vscale = vscale
Kit.vlerp = vlerp
Kit.vdot = vdot
Kit.vcross = vcross
Kit.vlength = vlength
Kit.vnorm = vnorm
Kit.squareTo = squareTo
Kit.axesAlong = axesAlong
Kit.blade = blade
Kit.taper = taper
Kit.triangle = triangle
Kit.egg = egg
Kit.feather = feather
Kit.noise = noise
Kit.patches = patches
Kit.inUnits = inUnits
Kit.crystal = crystal
Kit.crystalCluster = crystalCluster

return Kit
