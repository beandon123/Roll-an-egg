-- Shows the player's stamina as a green ring floating beside them while they are out on the runway (decided 4 Dec
-- 2026, from the owner's reference: "add a sort of stamina tracker in the form of this green circle when on the
-- runway"): leaping, riding an egg, or riding their pet down it. At the hub it is hidden (the HUD's meter still shows
-- stamina there). It fills clockwise from the top, with the stamina left in the green disk in its middle, and turns
-- yellow, then red, as stamina runs low (Shared/StaminaRing); it throbs while the egg being ridden will tire them out
-- before it is caught.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")
local Runway = Load.shared("Runway")
local StaminaMath = Load.shared("StaminaMath")
local StaminaRing = Load.shared("StaminaRing")

local Theme = require(script.Parent.Parent.Ui.Theme)
local UiState = require(script.Parent.Parent.Ui.UiState)

local localPlayer = Players.LocalPlayer

local StaminaRingController = {}

-- The ring's size on screen (pixels, the same however far away the camera is) and how thick it is.
local SIZE = 72
local THICKNESS = 9
-- Where it floats beside the player, in studs: to their right and a little above them, as the camera sees them.
local OFFSET = Vector3.new(3.4, 1.6, 0)
-- How far past the runway's sides it still shows (a leap may carry a player just off it).
local RUNWAY_SLACK = 6
-- Throbs a second, and by how much, while the egg being ridden will tire them out first.
local THROB_RATE = 2.5
local THROB_SIZE = 0.1

local billboard: BillboardGui? = nil
local rightGradient: UIGradient? = nil
local leftGradient: UIGradient? = nil
local fills: { UIStroke } = {}
local amount: TextLabel? = nil
local throb: UIScale? = nil

local function makeRound(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = parent
end

-- A whole ring the size of the wheel, `x` pixels from the left of `parent` (its stroke is the ring).
local function makeRing(parent: Instance, x: number, color: Color3, transparency: number): UIStroke
	local frame = Instance.new("Frame")
	frame.Name = "Ring"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(SIZE - THICKNESS * 2, SIZE - THICKNESS * 2)
	frame.Position = UDim2.fromOffset(x + THICKNESS, THICKNESS)
	makeRound(frame)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = THICKNESS
	stroke.Color = color
	stroke.Transparency = transparency
	stroke.Parent = frame
	frame.Parent = parent
	return stroke
end

-- One half of the filling ring: the whole ring, cut down to the half of the wheel `x` pixels from its left, with a
-- gradient that shows as much of it as StaminaRing.rotations says.
local function makeHalf(parent: Instance, name: string, x: number): UIGradient
	local clip = Instance.new("Frame")
	clip.Name = name
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Size = UDim2.fromOffset(SIZE / 2, SIZE)
	clip.Position = UDim2.fromOffset(x, 0)
	clip.Parent = parent
	local stroke = makeRing(clip, -x, Theme.GREEN, 0)
	table.insert(fills, stroke)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = stroke
	return gradient
end

local function build(parent: Instance): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "StaminaRing"
	gui.Size = UDim2.fromOffset(SIZE, SIZE)
	gui.StudsOffset = OFFSET
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local wheel = Instance.new("Frame")
	wheel.Name = "Wheel"
	wheel.BackgroundTransparency = 1
	wheel.Size = UDim2.fromOffset(SIZE, SIZE)
	wheel.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = wheel
	throb = scale

	-- The empty track under the ring: dark, a little see-through.
	makeRing(wheel, 0, Theme.MINT_DEEP, 0.35)
	rightGradient = makeHalf(wheel, "RightHalf", SIZE / 2)
	leftGradient = makeHalf(wheel, "LeftHalf", 0)

	-- The green disk in the middle, with the stamina left on it.
	local inner = SIZE - THICKNESS * 2 - 10
	local disk = Instance.new("Frame")
	disk.Name = "Disk"
	disk.AnchorPoint = Vector2.new(0.5, 0.5)
	disk.Position = UDim2.fromScale(0.5, 0.5)
	disk.Size = UDim2.fromOffset(inner, inner)
	disk.BackgroundColor3 = Theme.GREEN_DEEP
	disk.BorderSizePixel = 0
	makeRound(disk)
	disk.Parent = wheel
	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.8, 0.6)
	label.Font = Theme.TITLE_FONT
	label.TextScaled = true
	label.TextColor3 = Theme.WHITE
	label.Text = ""
	label.Parent = disk
	local outline = Instance.new("UIStroke")
	outline.Color = Theme.INK
	outline.Thickness = 1.5
	outline.Parent = label
	amount = label

	gui.Parent = parent
	return gui
end

-- Whether the player is out on the runway: past its start (the foot of the ramp) and between its sides, or riding
-- an egg.
local function outOnRunway(root: BasePart): boolean
	if UiState.ride ~= nil then
		return true
	end
	local position = root.Position
	return position.Z >= 0
		and math.abs(Runway.lateralOf(position.X, position.Z)) <= Runway.halfWidthAt(position.Z) + RUNWAY_SLACK
end

local function update()
	local gui = billboard
	if gui == nil then
		return
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil or humanoid.Health <= 0 or not outOnRunway(root) then
		gui.Enabled = false
		return
	end
	if gui.Adornee ~= root then
		gui.Adornee = root
	end
	gui.Enabled = true

	local state = UiState.staminaState
	local stamina = StaminaMath.current(state.value, state.time, state.rate, state.max, Workspace:GetServerTimeNow())
	local fraction = if state.max > 0 then stamina / state.max else 0
	local right, left = StaminaRing.rotations(fraction)
	if rightGradient then
		rightGradient.Rotation = right
	end
	if leftGradient then
		leftGradient.Rotation = left
	end
	local color = Color3.fromRGB(StaminaRing.color(fraction))
	for _, fill in fills do
		fill.Color = color
	end
	if amount then
		amount.Text = NumberFormat.abbreviate(math.max(0, math.floor(stamina)))
	end
	if throb then
		local doomed = UiState.ride ~= nil and UiState.Fusion.peek(UiState.rideDoomed)
		throb.Scale = if doomed then 1 + THROB_SIZE * math.abs(math.sin(os.clock() * THROB_RATE * math.pi)) else 1
	end
end

function StaminaRingController.Start()
	billboard = build(localPlayer:WaitForChild("PlayerGui"))
	RunService.RenderStepped:Connect(update)
end

return StaminaRingController
