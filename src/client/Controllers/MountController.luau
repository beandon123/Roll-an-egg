-- Riding pets, on this device: every ridden pet (the server welds them under their riders, in Workspace.Mounts)
-- runs flat out (or flies low) while its rider is moving and stands still when they stop (decided 27 Nov 2026: the
-- owner asked for every pet to look like it is "flying or running fast" out of its pen; PetAnimations.runFor), and
-- the local player sits on theirs, using the sitting pose from Roblox's own character animations, in the pet's saddle
-- (Shared/PetRig). PetAnimationController plays the pets' moves, and moves each rider with the limb they sit on.
--
-- Riding costs stamina; when it runs out the server takes the pet away (MountService.Buck) and this device tosses
-- the player off it, staggering, and says why.
--
-- A pet its rider has left (the server marks it with LeftAt, and holds it where it was left) goes on by itself, then
-- fades away (Shared/LeftPet), and the server then removes it: left on the runway (LeftSpeed and LeftDirection), it
-- keeps running the way it was going for a couple of seconds, then slows to a stop as it fades; left at the hub
-- (LeftPlot), it walks back to its owner's pen, in through the gate, and fades there. This device moves it on from
-- where it was left. The local player's own pet goes on from where this device last drew it, so it never jumps back
-- to where the server saw it; when they jump off it, it lets go of them here at once (LeaveLocally), rather than
-- jumping with them until the server answers.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local LeftPet = Load.shared("LeftPet")
local Net = Load.shared("Net")
local PetAnimations = Load.shared("PetAnimations")
local PetModels = Load.shared("PetModels")
local Tuning = Load.shared("Config", "Tuning")

local UiState = require(script.Parent.Parent.Ui.UiState)

local localPlayer = Players.LocalPlayer

local MountController = {}

-- Faster than this (studs per second, across the ground) counts as moving.
local MOVING_SPEED = 2

-- Each ridden pet's walking, running and standing moves.
local moves: { [Model]: { walk: string, run: string, idle: string } } = {}
local sitTrack: AnimationTrack? = nil

-- Pets their riders have left: its root part, where and how it was left (`start`, at `startTime`, server time) and
-- which way round it stood then (`rotation`), the plot it is walking home to (nil if it runs on), every part and how
-- see-through its design makes it (read before any fading), and whether its effects (fire, glows, sparkles) are off
-- yet.
type Left = {
	root: BasePart,
	-- As Shared/LeftPet's Start.
	start: { x: number, y: number, z: number, dirX: number, dirZ: number, speed: number },
	startTime: number,
	rotation: CFrame,
	plot: number?,
	parts: { BasePart },
	shown: { number },
	effectsOff: boolean,
}
local leftPets: { [Model]: Left } = {}

-- The local player's pet as this device last drew it under them: where its root part was, and when.
local lastMine: { model: Model, cframe: CFrame, time: number }? = nil

local EFFECT_CLASSES = { "ParticleEmitter", "Fire", "Smoke", "Sparkles", "Light", "Trail", "Beam" }

local function isEffect(instance: Instance): boolean
	for _, class in EFFECT_CLASSES do
		if instance:IsA(class) then
			return true
		end
	end
	return false
end

local function movesOf(model: Model)
	local cached = moves[model]
	if cached == nil then
		local design = PetModels.get(model.Name)
		if design == nil then
			return nil
		end
		local walk = PetAnimations.defaultMove(design.skeleton, design.gait)
		local available = PetAnimations.movesOf(design.skeleton)
		cached = {
			walk = walk,
			run = PetAnimations.runFor(design.skeleton, design.gait, design.run),
			idle = if table.find(available, "Idle") then "Idle" else walk,
		}
		moves[model] = cached
	end
	return cached
end

local function setMove(model: Model, move: string)
	if model:GetAttribute("Move") ~= move then
		model:SetAttribute("Move", move)
	end
end

-- Starts a pet left with its root part at `cframe` at `startTime` (server time) going on by itself: walking home to
-- `plot`, or (with no plot) running on `direction` (across the ground) at `speed`.
local function beginLeft(
	model: Model,
	root: BasePart,
	cframe: CFrame,
	startTime: number,
	direction: Vector3,
	speed: number,
	plot: number?
)
	local across = Vector3.new(direction.X, 0, direction.Z)
	local moving = speed > 0 and across.Magnitude > 1e-3
	local unit = if moving then across.Unit else Vector3.zero
	local position = cframe.Position
	local left: Left = {
		root = root,
		start = {
			x = position.X,
			y = position.Y,
			z = position.Z,
			dirX = unit.X,
			dirZ = unit.Z,
			speed = if moving then speed else 0,
		},
		startTime = startTime,
		rotation = cframe.Rotation,
		plot = plot,
		parts = {},
		shown = {},
		effectsOff = false,
	}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(left.parts, part)
			table.insert(left.shown, part.Transparency)
		end
	end
	leftPets[model] = left
end

-- Moves a left pet on to where it is now (walking while it goes), and fades it once it slows to a stop or gets home:
-- every part from how see-through its design makes it to invisible.
local function stepLeft(model: Model, left: Left, now: number)
	local t = now - left.startTime
	local start = left.start
	local walking, fade
	if left.plot then
		local x, z, dirX, dirZ
		x, z, dirX, dirZ, walking, fade = LeftPet.walkHome(left.plot, start.x, start.z, t)
		local position = Vector3.new(x, start.y, z)
		-- Facing the way it walks (as pets in the pens do).
		left.root.CFrame = if dirX and dirZ
			then CFrame.lookAt(position, position + Vector3.new(dirX, 0, dirZ))
			else CFrame.new(position) * left.rotation
	else
		local x, y, z, turn = LeftPet.position(start, t)
		left.root.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, turn, 0) * left.rotation
		walking, fade = LeftPet.running(start.speed, t), LeftPet.fade(t)
	end
	local pair = movesOf(model)
	if pair then
		-- Walking home to its pen, or running on down the runway.
		local going = if left.plot then pair.walk else pair.run
		setMove(model, if walking then going else pair.idle)
	end

	if fade <= 0 then
		return
	end
	if not left.effectsOff then
		left.effectsOff = true
		for _, instance in model:GetDescendants() do
			if isEffect(instance) then
				(instance :: any).Enabled = false
			end
		end
	end
	for index, part in left.parts do
		local shown = left.shown[index]
		part.Transparency = shown + (1 - shown) * fade
	end
end

-- A pet the server says its rider has left: it goes on from where it was left. The local player's own goes on from
-- where this device last drew it.
local function startLeft(model: Model, leftAt: number)
	local root = model.PrimaryPart
	if root == nil then
		return
	end
	local direction = model:GetAttribute("LeftDirection")
	local speed = model:GetAttribute("LeftSpeed")
	local plot = model:GetAttribute("LeftPlot")
	direction = if typeof(direction) == "Vector3" then direction else Vector3.zero
	speed = if typeof(speed) == "number" then speed else 0
	plot = if typeof(plot) == "number" then plot else nil
	local mine = lastMine
	if mine and mine.model == model then
		beginLeft(model, root, mine.cframe, mine.time, direction, speed, plot)
	else
		beginLeft(model, root, root.CFrame, leftAt, direction, speed, plot)
	end
end

-- Seats the local player on their pet, or stands them back up.
local function seat(riding: boolean)
	if riding and sitTrack == nil then
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		local animate = character and character:FindFirstChild("Animate")
		local sit = animate and animate:FindFirstChild("sit")
		local animation = sit and sit:FindFirstChildOfClass("Animation")
		if animator and animation then
			local track = animator:LoadAnimation(animation)
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = true
			track:Play()
			sitTrack = track
		end
	elseif not riding and sitTrack then
		sitTrack:Stop()
		sitTrack = nil
	end
end

local function update()
	local folder = Workspace:FindFirstChild("Mounts")
	local mine = false
	for model in moves do
		if model.Parent == nil then
			moves[model] = nil
		end
	end
	for model in leftPets do
		if model.Parent == nil then
			leftPets[model] = nil
		end
	end
	local now = Workspace:GetServerTimeNow()
	if folder then
		for _, model in folder:GetChildren() do
			if not model:IsA("Model") then
				continue
			end
			local leftAt = model:GetAttribute("LeftAt")
			if leftPets[model] == nil and typeof(leftAt) == "number" then
				startLeft(model, leftAt)
			end
			local left = leftPets[model]
			if left then
				stepLeft(model, left, now)
				continue
			end

			local riderId = model:GetAttribute("Rider")
			local rider = if typeof(riderId) == "number" then Players:GetPlayerByUserId(riderId) else nil
			local character = rider and rider.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local pair = movesOf(model)
			if pair and root and root:IsA("BasePart") then
				local velocity = root.AssemblyLinearVelocity
				local moving = Vector3.new(velocity.X, 0, velocity.Z).Magnitude > MOVING_SPEED
				setMove(model, if moving then pair.run else pair.idle)
			end
			if riderId == localPlayer.UserId then
				mine = true
				local petRoot = model.PrimaryPart
				if petRoot then
					lastMine = { model = model, cframe = petRoot.CFrame, time = now }
				end
			end
		end
	end
	seat(mine)
end

local BUCKED_COLOR = Color3.fromRGB(255, 150, 90)

-- The player's pet has bucked them off (their stamina ran out), or a Titan egg or a meteor knocked them off it (`by`,
-- decided 1 Dec 2026): up and backwards, staggering for a moment.
local function bucked(kind: string, by: string?)
	seat(false)
	local about = PetModels.describe(kind)
	local pet = if about then about.name else "pet"
	local text = if by == "Titan"
		then `The Titanic Egg knocked you off your {pet}!`
		elseif by == "Meteor" then `A meteor knocked you off your {pet}!`
		else `{if about then "Your " .. about.name else "Your pet"} bucked you off! Out of stamina.`
	UiState.showToast(text, BUCKED_COLOR, 3)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or root == nil or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return
	end
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = root.CFrame.LookVector * -18 + Vector3.new(0, 38, 0)
	task.delay(Tuning.BUCKED_STAGGER_TIME, function()
		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

----------------------------------------------------------------------------------------------------------------
-- For other controllers

-- The root part of the pet the local player is riding (the size of the whole pet, facing the way it runs), if the
-- server has put one under them (RideController checks it against the obstacles).
function MountController.MyPetRoot(): BasePart?
	local folder = Workspace:FindFirstChild("Mounts")
	if folder == nil then
		return nil
	end
	for _, model in folder:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("Rider") == localPlayer.UserId and leftPets[model] == nil then
			return model.PrimaryPart
		end
	end
	return nil
end

-- The local player has just jumped off their pet, going at `velocity` (before the jump): it lets go of them here at
-- once, rather than jumping with them until the server's word arrives (RideController). Over the runway it runs on
-- straight away; at the hub it waits where it is for the server to say where its pen is, then walks home from here.
function MountController.LeaveLocally(velocity: Vector3, overRunway: boolean)
	local folder = Workspace:FindFirstChild("Mounts")
	if folder == nil then
		return
	end
	for _, model in folder:GetChildren() do
		local root = if model:IsA("Model") then model.PrimaryPart else nil
		if root and model:GetAttribute("Rider") == localPlayer.UserId and leftPets[model] == nil then
			local weld = root:FindFirstChild("MountWeld")
			if weld then
				weld:Destroy()
			end
			root.Anchored = true
			model:SetAttribute("Rider", nil)
			local now = Workspace:GetServerTimeNow()
			if overRunway then
				local character = localPlayer.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local across = Vector3.new(velocity.X, 0, velocity.Z)
				local speed = math.min(across.Magnitude, if humanoid then humanoid.WalkSpeed else across.Magnitude)
				beginLeft(model, root, root.CFrame, now, across, if speed >= MOVING_SPEED then speed else 0, nil)
			else
				-- Walks home from here once the server says it was left (startLeft).
				lastMine = { model = model, cframe = root.CFrame, time = now }
				local pair = movesOf(model)
				if pair then
					setMove(model, pair.idle)
				end
			end
			seat(false)
			return
		end
	end
end

function MountController.Init()
	localPlayer.CharacterAdded:Connect(function()
		-- A new character has no seat to stand up from.
		sitTrack = nil
	end)
	Net.PetBucked.OnClientEvent:Connect(bucked)
end

function MountController.Start()
	RunService.RenderStepped:Connect(update)
end

return MountController
