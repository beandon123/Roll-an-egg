-- Animates rigged pets (built by Shared/PetRig): every rendered frame, each pet's joints are turned to where its
-- current move puts them (Shared/PetAnimations), by setting each Motor6D's Transform.
--
-- A pet plays the move named by its "Move" attribute, or, without one, its default: winged pets hover, the rest
-- walk (or swim, or crawl) on the spot. That means the pets roaming the pens at the hub (Workspace.PenPets, from
-- PenController, which sets "Move" as they walk and rest), pets being ridden (Workspace.Mounts, from
-- MountController), pets spawned from the admin panel (Workspace.AdminPets) and those in the Model Showroom
-- (Workspace.Showroom); set "Move" on one in Studio's Properties window to see its other moves (its moves are
-- listed in PetAnimations). Pets far from the camera are left still, since nobody can see them move. Each pet starts
-- at its own point in its moves, so pets side by side never move in lockstep, and when its move changes it eases from
-- where it was into the new one (PetAnimations.blend) rather than snapping. A ridden pet's rider is moved with the limb
-- they sit on (see "Riders move with their pets" below).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local PetAnimations = Load.shared("PetAnimations")
local PetModels = Load.shared("PetModels")

local PetAnimationController = {}

-- Where each limb is (see PetAnimations.pose).
type Pose = { [string]: { number } }

-- `design` is worked out the first time the pet is close enough to animate (see step). Each pet starts at its own
-- point in its moves (`offset`, seconds), so pets side by side never move in lockstep. When its move changes, it
-- eases from where it was (`from`, the pose it had then) into the new one over PetAnimations.blendTime.
type Tracked = {
	model: Model,
	motors: { [string]: Motor6D },
	design: any?,
	offset: number,
	move: string?,
	from: Pose?,
	since: number,
	last: Pose?,
}

-- Folders in Workspace whose pets are animated, however deep in them a pet is.
local WATCHED_FOLDERS = { "PenPets", "Mounts", "AdminPets", "Showroom", "HatchShow" }
-- Pets further than this from the camera (in studs) stand still.
local ANIMATE_DISTANCE = 250
-- Working out a pet's design takes a while, so a frame works out at most this many (arriving at the showroom
-- brings dozens of pets into view at once).
local DESIGNS_PER_FRAME = 2

local tracked: { [Model]: Tracked } = {}
local clock = 0
local random = Random.new()

-- Starts animating a rigged pet. Pets of a kind with no model are left alone.
function PetAnimationController.track(model: Model)
	if tracked[model] or PetModels.describe(model.Name) == nil then
		return
	end
	local motors = {}
	for _, motor in model:GetDescendants() do
		if motor:IsA("Motor6D") then
			motors[motor.Name] = motor
		end
	end
	tracked[model] = {
		model = model,
		motors = motors,
		design = nil,
		offset = random:NextNumber(0, 30),
		move = nil,
		from = nil,
		since = 0,
		last = nil,
	}
end

-- Turns each joint of a pet to where its move puts it `time` seconds in. The designs are drawn facing +z and the rig
-- turns them round to face -Z, so turns about x and z, and shifts along x and z, change sign.
local function apply(entry: Tracked, time: number)
	local design = entry.design
	-- Its joints may still be arriving from the server: look again until every limb's is there.
	local count = 0
	for _ in entry.motors do
		count += 1
	end
	if count < #design.limbs then
		for _, motor in entry.model:GetDescendants() do
			if motor:IsA("Motor6D") then
				entry.motors[motor.Name] = motor
			end
		end
	end
	local move = entry.model:GetAttribute("Move")
	if typeof(move) ~= "string" then
		move = PetAnimations.defaultMove(design.skeleton, design.gait)
	end
	if move ~= entry.move then
		-- Ease into the new move from wherever the pet was (if it was moving at all).
		entry.from = if entry.move then entry.last else nil
		entry.move = move
		entry.since = time
	end
	local t = time + entry.offset
	local pose = PetAnimations.pose(design.skeleton, move, t, design.wingSpread, design.size[2])
	local from = entry.from
	if from then
		local progress = (time - entry.since) / PetAnimations.blendTime(design.skeleton)
		if progress >= 1 then
			entry.from = nil
		else
			pose = PetAnimations.blend(from, pose, progress)
		end
	end
	entry.last = pose
	-- Studs per voxel as this pet was built: its weight draws it bigger or smaller than its design (Shared/PetRig).
	local built = entry.model:GetAttribute("Scale")
	local scale = if typeof(built) == "number" then built else design.scale
	for name, motor in entry.motors do
		local p = pose[name]
		if p then
			motor.Transform = CFrame.new(-p[4] * scale, p[5] * scale, -p[6] * scale)
				* CFrame.fromEulerAnglesXYZ(-p[1], p[2], -p[3])
		else
			motor.Transform = CFrame.identity
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Riders move with their pets (decided 27 Nov 2026: the owner found riders clipping into a big Leviathan or Kraken,
-- and not moving with the Kraken's head). A ridden pet is welded under its rider's root part (MountService), so as
-- its limbs move, the rider would stay put while the back they sit on (with its saddle: Shared/PetRig) bobs, rears or
-- sways under them. So every frame, the rider's body (everything hanging from their root part) is moved and turned
-- just as the limb they sit on is (its SeatLimb), through the joint that holds it to their root part, on top of
-- whatever their own animation does with that joint, as RiderAnimationController poses egg riders:
--     Motor6D              (R15's Root, R6's RootJoint) places the body at root * C0 * Transform * C1:Inverse(), and
--                          Roblox's animations set its Transform every frame, so the move goes into its C0, just
--                          before the frame is drawn: C0 = move * its own C0, put back when the rider gets off.
--     AnimationConstraint  (Roblox's avatar joint upgrade) places it at root * Attachment0 * Transform: its move waits
--                          for PreSimulation, after Roblox's animations have set the Transform, and goes on top.

-- A rider being moved: the joint holding their body to their root part; for a Motor6D, its own C0 and the C0 last
-- written here; for an AnimationConstraint, this frame's move waiting for PreSimulation, the Transform last written
-- and what Roblox's animation had it at (so a joint their animation leaves alone is not moved twice).
type Carried = {
	joint: Instance,
	constraint: boolean,
	rest: CFrame,
	written: CFrame?,
	pending: CFrame?,
	base: CFrame?,
	wrote: CFrame?,
	seen: number,
}
local carried: { [Model]: Carried } = {}
local frame = 0

-- The joint holding a character's body to its root part.
local function bodyJoint(character: Model, root: BasePart): Instance?
	for _, joint in character:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 == root then
			return joint
		elseif joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment0.Parent == root then
			return joint
		end
	end
	return nil
end

-- How far the limb a pet's rider sits on has moved from where it was built (its joints from its Body down to it:
-- each joint's place times its turn), as a move in the pet's root part's space; nil if a joint is missing.
local function seatMove(entry: Tracked): CFrame?
	local design = entry.design
	local limbName = entry.model:GetAttribute("SeatLimb")
	if typeof(limbName) ~= "string" then
		limbName = design.seatLimb
	end
	-- As Shared/PetRig joins them: a limb with no parent hangs from the root part.
	local parents = {}
	for _, limb in design.limbs do
		parents[limb.name] = limb.parent
	end
	local now, rest = CFrame.identity, CFrame.identity
	local name = limbName
	while name do
		local motor = entry.motors[name]
		if motor == nil then
			return nil
		end
		now = motor.C0 * motor.Transform * now
		rest = motor.C0 * rest
		name = parents[name]
	end
	return now * rest:Inverse()
end

-- Moves a pet's rider's body with the limb they sit on.
local function carry(entry: Tracked)
	local riderId = entry.model:GetAttribute("Rider")
	local rider = if typeof(riderId) == "number" then Players:GetPlayerByUserId(riderId) else nil
	local character = rider and rider.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local petRoot = entry.model.PrimaryPart
	if character == nil or root == nil or not root:IsA("BasePart") or petRoot == nil then
		return
	end
	local state = carried[character]
	if state == nil or state.joint.Parent == nil then
		local joint = bodyJoint(character, root)
		if joint == nil then
			return
		end
		local constraint = joint:IsA("AnimationConstraint")
		state = {
			joint = joint,
			constraint = constraint,
			rest = if constraint
				then ((joint :: AnimationConstraint).Attachment0 :: Attachment).CFrame
				else (joint :: Motor6D).C0,
			written = nil,
			pending = nil,
			base = nil,
			wrote = nil,
			seen = frame,
		}
		carried[character] = state
	end
	local move = seatMove(entry)
	if move == nil then
		return
	end
	local found = state :: Carried
	found.seen = frame
	-- The move, from the pet's root part's space into the rider's root part's (welded together, so fixed).
	local between = petRoot.CFrame:ToObjectSpace(root.CFrame)
	local moved = between:Inverse() * move * between
	if found.constraint then
		found.pending = found.rest:Inverse() * moved * found.rest
		return
	end
	local motor = found.joint :: Motor6D
	if found.written and motor.C0 ~= found.written then
		-- Something else moved the joint (the character was rescaled): that is where it rests now.
		found.rest = motor.C0
	end
	motor.C0 = moved * found.rest
	-- Read back, as Roblox rounds what it stores.
	found.written = motor.C0
end

-- After Roblox's animations have set this frame's joints: the AnimationConstraints' moves, on top of theirs.
local function carryConstraints()
	for _, state in carried do
		local move = state.pending
		if state.constraint and move then
			local constraint = state.joint :: AnimationConstraint
			if constraint.Parent then
				local current = constraint.Transform
				local base = if state.wrote and current == state.wrote then state.base or current else current
				constraint.Transform = move * base
				state.base, state.wrote = base, constraint.Transform
			end
			state.pending = nil
		end
	end
end

-- Puts back a rider who got off (or whose pet went) where their own animation has them.
local function letGo()
	for character, state in carried do
		if state.seen ~= frame then
			if state.constraint then
				local constraint = state.joint :: AnimationConstraint
				if constraint.Parent and state.wrote and constraint.Transform == state.wrote then
					constraint.Transform = state.base or CFrame.identity
				end
			else
				local motor = state.joint :: Motor6D
				if motor.Parent and state.written and motor.C0 == state.written then
					motor.C0 = state.rest
				end
			end
			carried[character] = nil
		end
	end
end

local function step(deltaTime: number)
	clock += deltaTime
	frame += 1
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local designsLeft = DESIGNS_PER_FRAME
	for model, entry in tracked do
		if model.Parent == nil then
			tracked[model] = nil
		else
			-- The root streams out when the player is far away; then there is nothing to see.
			local root = model.PrimaryPart
			if root and (eye == nil or (root.CFrame.Position - eye).Magnitude <= ANIMATE_DISTANCE) then
				if entry.design == nil and designsLeft > 0 then
					designsLeft -= 1
					entry.design = PetModels.get(model.Name)
				end
				if entry.design then
					apply(entry, clock)
					if model:GetAttribute("Rider") ~= nil then
						carry(entry)
					end
				end
			end
		end
	end
	letGo()
end

-- Tracks a model if it is a pet, and otherwise the pets inside it (a folder of a zone's pets, say).
local function trackAll(instance: Instance)
	if instance:IsA("Model") and PetModels.describe(instance.Name) ~= nil then
		PetAnimationController.track(instance)
		return
	end
	for _, child in instance:GetChildren() do
		trackAll(child)
	end
end

-- Tracks the pets in a folder, now and as they arrive (the showroom's arrive as the player gets near).
local function watchFolder(folder: Instance)
	trackAll(folder)
	folder.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Model") and PetModels.describe(descendant.Name) ~= nil then
			PetAnimationController.track(descendant)
		end
	end)
end

function PetAnimationController.Init()
	for _, name in WATCHED_FOLDERS do
		local existing = Workspace:FindFirstChild(name)
		if existing then
			watchFolder(existing)
		end
	end
	Workspace.ChildAdded:Connect(function(child)
		if table.find(WATCHED_FOLDERS, child.Name) then
			watchFolder(child)
		end
	end)
	RunService.RenderStepped:Connect(step)
	RunService.PreSimulation:Connect(carryConstraints)
end

return PetAnimationController
