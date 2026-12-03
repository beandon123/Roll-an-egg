-- Turns a pet model (Shared/PetModels) into a rigged Roblox Model that can be placed, animated and ridden.
--
-- How the Model is put together:
--     Root     Its PrimaryPart: invisible, anchored, the size of the whole pet, centred on it.
--     Body, Head, FrontLeftLeg, ...
--              One invisible part per limb, at the limb's joint. Each is joined to the limb it hangs from (Body to
--              Root) by a Motor6D with the limb's name, kept in the parent part. Turning a Motor6D (an animation,
--              or a script setting Motor6D.Transform) turns that limb, and every limb hanging from it.
--     Blocks   The visible parts, welded to their limb's part: plain blocks, wedges (WedgePart), and egg shapes (a
--              Part with a sphere SpecialMesh, which stretches to fill it), some turned at an angle.
--     Fires    Small invisible parts holding a Fire, welded to their limb where a design puts a flame.
--     Aura     For pets with an aura: a flat invisible disc round their feet, welded to Root, giving off the swirl.
-- The pet faces -Z, the way Roblox models face. Attributes on the Model:
--     GroundOffset  how far Root's centre is above the ground, in studs (including any hover for floating pets)
--     SeatOffset    where a rider sits, relative to Root
--     SeatLimb      the limb they sit on, which carries them and their saddle (PetRig.addSaddle)
--     Kg            its weight, which sets how big it is drawn (Shared/Weight)
--     Scale         studs per voxel of its design as built (its design's scale times its weight's), for animating it
-- Build a pet once and clone it for every copy of the same weight.

local PetModels = require(script.Parent.PetModels)
local ModelEffects = require(script.Parent.ModelEffects)
local PetVariants = require(script.Parent.PetVariants)
local Rarities = require(script.Parent.Config.Rarities)
local SaddleDesigns = require(script.Parent.SaddleDesigns)
local Saddles = require(script.Parent.Config.Saddles)
local Weight = require(script.Parent.Weight)

local PetRig = {}

local function newPart(name: string, parent: Instance, className: string?): BasePart
	local part = Instance.new(className or "Part") :: BasePart
	part.Name = name
	part.Anchored = false
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	if part:IsA("Part") then
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	part.Parent = parent
	return part
end

-- How many times bigger than its design (Shared/PetModels) a pet of this kind is drawn at a weight in kg (a typical
-- weight if left out; Weight.petScale), or 1 if there is no such pet.
function PetRig.sizeScale(kind: string, kg: number?): number
	local design = PetModels.get(kind)
	if design == nil then
		return 1
	end
	local build = (design.size[1] * design.size[2] * design.size[3]) ^ (1 / 3) * design.scale
	return Weight.petScale(build, Weight.clean(kg))
end

-- The rigged Model for a pet (a design name such as "MossStag"), or nil if that pet has no model yet. `variant`
-- ("Gold", "Diamond", "Rainbow", the packs' "Molten", or the shelved "Crystal"; Normal if left out) recolours it
-- (Shared/PetVariants). `kg` is its weight, which sets how big it is drawn (a typical weight if left out).
-- It is built at the origin; move it with Model:PivotTo.
function PetRig.build(kind: string, variant: string?, kg: number?): Model?
	local design = PetModels.get(kind)
	if design == nil then
		return nil
	end
	local weight = Weight.clean(kg)
	local scale = design.scale * PetRig.sizeScale(kind, weight)

	-- Designs face +z in voxels; Roblox models face -Z in studs. Turning round flips x and z.
	local function toStuds(point: { number }): Vector3
		return Vector3.new(-point[1] * scale, point[2] * scale, -point[3] * scale)
	end

	local model = Instance.new("Model")
	model.Name = kind

	local root = newPart("Root", model)
	root.Anchored = true
	root.Transparency = 1
	root.Size = Vector3.new(design.size[1], design.size[2], design.size[3]) * scale
	root.CFrame = CFrame.new(toStuds(design.center))
	model.PrimaryPart = root

	-- A design's turned part: its angle, the same way round as its position (x and z flipped), so it is placed
	-- exactly as drawn.
	local function turned(position: Vector3, r: { number }?): CFrame
		if r == nil then
			return CFrame.new(position)
		end
		return CFrame.new(
			position.X,
			position.Y,
			position.Z,
			-r[1],
			-r[2],
			-r[3],
			r[4],
			r[5],
			r[6],
			-r[7],
			-r[8],
			-r[9]
		)
	end

	-- How far along the pet (tail to nose) a design point is, for a Rainbow pet's stripes. Designs face +z.
	local backZ = design.center[3] - design.size[3] / 2
	local function along(z: number): number
		return math.clamp((z - backZ) / math.max(1, design.size[3]), 0, 1)
	end

	-- Some variants (Molten) look at every block before painting any, to tell the pet's hide from its markings.
	local survey: { PetVariants.Block } = {}
	for _, limb in design.limbs do
		for _, box in limb.boxes do
			table.insert(survey, {
				color = Color3.fromRGB(box.color[1], box.color[2], box.color[3]),
				material = box.material,
				volume = box.sx * box.sy * box.sz,
			})
		end
	end
	local plan = PetVariants.plan(variant, survey)

	local joints: { [string]: BasePart } = {}
	for _, limb in design.limbs do
		local joint = newPart(limb.name, model)
		joint.Transparency = 1
		joint.Size = Vector3.one * 0.2
		joint.CFrame = CFrame.new(toStuds(limb.pivot))
		joints[limb.name] = joint

		for index, box in limb.boxes do
			local block =
				newPart(limb.name .. "Block" .. index, model, if box.shape == "Wedge" then "WedgePart" else nil)
			block.Size = Vector3.new(box.sx, box.sy, box.sz) * scale
			block.CFrame = turned(toStuds({ box.x, box.y, box.z }), box.rotation)
			if box.shape == "Ball" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = block
			end
			local color, material, transparency = PetVariants.paint(
				Color3.fromRGB(box.color[1], box.color[2], box.color[3]),
				box.material,
				box.transparency,
				variant,
				along(box.z),
				plan
			)
			block.Color = color
			block.Material = (Enum.Material :: any)[material]
			block.Transparency = transparency
			block.Reflectance = PetVariants.reflectance(variant)

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = joint
			weld.Part1 = block
			weld.Parent = block
		end
	end

	for _, limb in design.limbs do
		local joint = joints[limb.name]
		local parent = if limb.parent then joints[limb.parent] else root
		local motor = Instance.new("Motor6D")
		motor.Name = limb.name
		motor.Part0 = parent
		motor.Part1 = joint
		motor.C0 = parent.CFrame:Inverse() * joint.CFrame
		motor.C1 = CFrame.identity
		motor.Parent = parent
	end

	for index, fire in design.fires do
		local holder = newPart("Fire" .. index, model)
		holder.Transparency = 1
		holder.Size = Vector3.one * 0.2
		holder.CFrame = CFrame.new(toStuds(fire.position))
		local flame = Instance.new("Fire")
		flame.Size = math.clamp(fire.size * scale, 2, 30)
		flame.Heat = math.clamp(fire.size * scale * 1.5, 1, 25)
		flame.Color = Color3.fromRGB(fire.color[1], fire.color[2], fire.color[3])
		flame.SecondaryColor = Color3.fromRGB(fire.secondary[1], fire.secondary[2], fire.secondary[3])
		flame.Parent = holder
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = joints[fire.limb]
		weld.Part1 = holder
		weld.Parent = holder
	end

	local light, particles, aura = PetVariants.effects(variant, design.light, design.particles, design.aura)
	ModelEffects.add(root, light, particles, scale)
	if aura then
		ModelEffects.addAura(model, root, aura, design.center[2] * scale)
	end
	PetVariants.addGlint(root, variant)
	model:SetAttribute("Variant", variant or "Normal")
	model:SetAttribute("Kg", weight)
	model:SetAttribute("Scale", scale)

	model:SetAttribute("GroundOffset", (design.center[2] + design.hover) * scale)
	model:SetAttribute("SeatOffset", toStuds(design.seat) - root.CFrame.Position)
	model:SetAttribute("SeatLimb", design.seatLimb)
	return model
end

-- How far above the seat point a rider in the saddle sits (studs): MountService lifts them by this much more.
PetRig.SADDLE_HEIGHT = 0.5

local SADDLE_LEATHER = Color3.fromRGB(96, 58, 34)
local SADDLE_CUSHION = Color3.fromRGB(128, 80, 46)
local SADDLE_GOLD = Color3.fromRGB(255, 200, 70)
local SADDLE_CREAM = Color3.fromRGB(255, 244, 214)

local function fromList(list: { number }): Color3
	return Color3.fromRGB(list[1], list[2], list[3])
end

-- Draws a saddle into `folder`, its seat at `seat`, welded to `joint` if given. `blanket` and `trim` are the plain
-- saddle's colours (a zone saddle has its own); with `style`, a zone saddle and its own design (Shared/SaddleDesigns).
local function drawSaddle(
	folder: Instance,
	seat: CFrame,
	joint: BasePart?,
	blanket: Color3,
	trim: Color3,
	style: Saddles.Saddle?
)
	local leather = SADDLE_LEATHER
	local cushion = SADDLE_CUSHION
	if style then
		blanket = fromList(style.blanket)
		trim = fromList(style.trim)
		leather = fromList(style.leather)
		cushion = leather:Lerp(blanket, 0.35)
	end
	local function piece(
		name: string,
		size: Vector3,
		at: CFrame,
		color: Color3,
		round: boolean?,
		material: Enum.Material?
	)
		local part = newPart(name, folder)
		part.Size = size
		part.CFrame = seat * at
		part.Color = color
		part.Material = if material
			then material
			elseif style and (name == "Blanket" or name == "Drape") then Enum.Material.Fabric
			elseif
				style
				and (
					name == "Gem"
					or name == "SideGem"
					or (style.glowTrim and (name == "Trim" or name == "DrapeTrim" or name == "BackRim"))
				)
			then Enum.Material.Neon
			else Enum.Material.SmoothPlastic
		if round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		if joint then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = joint
			weld.Part1 = part
			weld.Parent = part
		end
	end
	local design = if style then SaddleDesigns.get(style.id) else nil
	-- The blanket over its back, edged in gold, hanging down each side.
	piece("Trim", Vector3.new(3.1, 0.12, 3.5), CFrame.new(0, -0.02, 0), trim)
	piece("Blanket", Vector3.new(2.9, 0.2, 3.3), CFrame.new(0, 0.06, 0), blanket)
	for _, side in { 1, -1 } do
		local hang = CFrame.new(1.45 * side, -0.32, 0) * CFrame.Angles(0, 0, -0.45 * side)
		piece("Drape", Vector3.new(0.18, 0.85, 3.1), hang, blanket)
		piece("DrapeTrim", Vector3.new(0.2, 0.14, 3.2), hang * CFrame.new(0, -0.45, 0), trim)
	end
	-- The leather seat, a high back behind the rider and a horn in front of them.
	piece("Seat", Vector3.new(2.0, 0.34, 2.3), CFrame.new(0, 0.3, 0), leather)
	piece("Cushion", Vector3.new(1.7, 0.1, 1.8), CFrame.new(0, 0.5, 0.05), cushion)
	if not (design and design.ownBack) then
		piece("Back", Vector3.new(2.0, 0.8, 0.42), CFrame.new(0, 0.68, 1.05) * CFrame.Angles(0.25, 0, 0), leather)
		piece("BackRim", Vector3.new(2.06, 0.14, 0.48), CFrame.new(0, 1.07, 1.15) * CFrame.Angles(0.25, 0, 0), trim)
	end
	piece("Horn", Vector3.new(0.9, 0.6, 0.5), CFrame.new(0, 0.6, -1.1), leather)
	if not (design and design.ownKnob) then
		piece("Knob", Vector3.new(0.55, 0.45, 0.55), CFrame.new(0, 0.98, -1.12), trim, true)
	end
	if style then
		-- The zone's gem: on the horn's front, and on each side of the blanket.
		local gem = fromList(style.gem)
		piece("Gem", Vector3.new(0.42, 0.42, 0.2), CFrame.new(0, 0.62, -1.38) * CFrame.Angles(0, 0, math.rad(45)), gem)
		for _, side in { 1, -1 } do
			local hang = CFrame.new(1.45 * side, -0.32, 0) * CFrame.Angles(0, 0, -0.45 * side)
			piece("SideGem", Vector3.new(0.5, 0.5, 0.5), hang * CFrame.new(0.12 * side, 0, 0), gem, true)
		end
	end
	-- Its zone's own design on top (decided 2 Dec 2026).
	if design then
		design.draw(piece)
	end
end

-- The saddle a ridden pet wears (decided 27 Nov 2026: the owner asked for riders to sit "with a sort of saddle" that
-- they move with): a blanket in the colour of the pet's rarity, trimmed in gold (cream on a Legendary's gold), draped
-- over its back, and a dark leather seat on it with a high back and a horn in front topped with a gold knob. It is
-- sized for the rider, whatever the size of the pet, sits where they sit, and is welded to the limb they sit on, so it
-- moves with it, and they with it (PetAnimationController). Add it to a newly built pet, before it is moved.
-- With a zone saddle won in the Index (Config/Saddles; decided 2 Dec 2026), it is drawn in that zone's colours instead,
-- in cloth, with a glowing gem of the zone's own on the horn and on each side (and the Volcano's trim glowing), and
-- that zone's own design (Shared/SaddleDesigns: leaves for the Forest, fur and ice for the Snow ...).
function PetRig.addSaddle(model: Model, style: Saddles.Saddle?)
	local root = model.PrimaryPart
	local design = PetModels.get(model.Name)
	local limbName = model:GetAttribute("SeatLimb")
	local offset = model:GetAttribute("SeatOffset")
	local joint = if typeof(limbName) == "string" then model:FindFirstChild(limbName) else nil
	if root == nil or design == nil or joint == nil or not joint:IsA("BasePart") or typeof(offset) ~= "Vector3" then
		return
	end
	local rgb = Rarities.Info[design.rarity].color
	local blanket = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	local trim = if rgb[1] > 200 and rgb[2] > 150 and rgb[3] < 100 then SADDLE_CREAM else SADDLE_GOLD
	-- The pet faces -Z, so forward is -z and its left is -x.
	local seat = root.CFrame * CFrame.new(offset)
	local folder = Instance.new("Model")
	folder.Name = "Saddle"
	folder:SetAttribute("Zone", if style then style.id else "")
	folder.Parent = model
	drawSaddle(folder, seat, joint, blanket, trim, style)
end

-- A zone saddle on its own, its seat at the origin and facing -Z, for pictures of it (the Index's zone cards). Nil for
-- an id that is no saddle.
function PetRig.buildSaddle(id: string): Model?
	local style = Saddles.ById[id]
	if style == nil then
		return nil
	end
	local folder = Instance.new("Model")
	folder.Name = "Saddle"
	folder:SetAttribute("Zone", id)
	drawSaddle(folder, CFrame.new(), nil, SADDLE_GOLD, SADDLE_GOLD, style)
	return folder
end

return PetRig
