-- Shows the tutorial for new players on this device (decided 3 Dec 2026, changed 4 Dec; Config/Tutorial). The server's
-- TutorialService decides which step the player is on and says so (Net.TutorialStep); this shows it. Each step has a
-- few short lines in a small bubble at the top right (Ui/TutorialUi): tap it for the next one.
--
--   Jump        they start on the START ZONE: how to jump, and a ring and a "YOURS!" sign over the starter egg waiting
--               on the runway. Until it is caught, every other egg and player is hidden here (EggController.HideOthers
--               and HideOthers)
--   Ride        on it: the claim meter and stamina explained
--   Home        caught: confetti, everything else comes back into sight, and once they jump off, a puff puts them back
--               at their gate
--   Plant       an arrow down to the egg in the hotbar, and a glowing spot in the pen
--   Grow, Open  then a sign over the egg once it is ready to open
--   Pet         the first pet's name in big letters, and the HUD's tabs and wallet pop back in
--
-- Before the catch, a missed leap costs nothing: RideController asks (UiState.tutorialRetry), and the player is put back
-- on the START ZONE in a puff instead of a splat. Everything here is for show; the server decides.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local PetModels = Load.shared("PetModels")
local Plots = Load.shared("Plots")
local Runway = Load.shared("Runway")
local Tutorial = Load.shared("Config", "Tutorial")

local Device = require(script.Parent.Parent.Device)
local HideOthers = require(script.Parent.Parent.HideOthers)
local UiState = require(script.Parent.Parent.Ui.UiState)
local EggController = require(script.Parent.EggController)

local localPlayer = Players.LocalPlayer
local peek = UiState.Fusion.peek

local TutorialController = {}

local GLOW = Color3.fromRGB(255, 222, 70)
local PUFF = Color3.fromRGB(255, 255, 255)
local CONFETTI = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 210, 60),
	Color3.fromRGB(90, 220, 120),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(190, 120, 255),
}

-- How long after they jump off their caught egg they are puffed home (seconds).
local HOME_DELAY = 0.35
-- How long the first pet's name stays up, and the Pet step's last line before the tutorial ends.
local SPLASH_TIME = 3.5
local GOODBYE_TIME = 1.2
-- How long Skip waits for its second tap.
local SKIP_CONFIRM_TIME = 3
-- How long "Whoops!" stays up after a missed leap before the step that follows may talk over it.
local RETRY_LINE_TIME = 3

----------------------------------------------------------------------------------------------------------------
-- State

-- The step the server last sent ("" when not in the tutorial) and what came with it.
local step = ""
local info: { [string]: any } = {}
-- The lines in the bubble, the one up now, and when it moves on by itself (os.clock(); math.huge: it stays).
local lines: { string } = {}
local lineIndex = 0
local lineEndsAt = math.huge
-- Steps whose lines have been said, so coming back to one only repeats its last line.
local said: { [string]: boolean } = {}
-- Whether the bubble says the runway is closed (its lines go back to the step's once it opens).
local saidClosed = false
-- Whether the tutorial ends once the last line of the Pet step has been up long enough.
local finishAfterLines = false
-- When a missed leap last put the player back on the START ZONE (os.clock()).
local retriedAt = -math.huge

local folder: Folder? = nil
local marker: { ring: BasePart, anchor: BasePart }? = nil
local penSpot: BasePart? = nil
local openSign: BasePart? = nil
local skipToken = 0

----------------------------------------------------------------------------------------------------------------
-- Little helpers

local function getRoot(): BasePart?
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function getFolder(): Folder
	if folder == nil or folder.Parent == nil then
		local made = Instance.new("Folder")
		made.Name = "Tutorial"
		made.Parent = Workspace
		folder = made
	end
	return folder :: Folder
end

local function newPart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- A flat glowing disc lying on the ground.
local function newDisc(name: string, diameter: number): Part
	local disc = newPart(name, Vector3.new(0.2, diameter, diameter), GLOW)
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.45
	disc.Parent = getFolder()
	return disc
end

-- A sign floating over something, always on top: big yellow words over a bouncing arrow.
local function newSign(name: string, text: string): Part
	local anchor = newPart(name, Vector3.new(0.2, 0.2, 0.2), GLOW)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(200, 100)
	gui.LightInfluence = 0
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.5)
	label.Font = Enum.Font.LuckiestGuy
	label.Text = text
	label.TextColor3 = GLOW
	label.TextScaled = true
	label.Parent = gui
	local arrow = label:Clone()
	arrow.Name = "Arrow"
	arrow.Position = UDim2.fromScale(0, 0.5)
	arrow.Text = "▼"
	arrow.Parent = gui
	for _, child in { label, arrow } do
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(40, 28, 20)
		stroke.Thickness = 3
		stroke.Parent = child
	end
	anchor.Parent = getFolder()
	return anchor
end

-- The ground under a point at the hub (the plaza, a pen or the START ZONE), or the hub's height if nothing is there.
local function groundAt(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { getFolder() }
	if localPlayer.Character then
		table.insert(ignore, localPlayer.Character)
	end
	params.FilterDescendantsInstances = ignore
	local ground = Runway.groundY(x, z)
	local hit = Workspace:Raycast(Vector3.new(x, ground + 6, z), Vector3.new(0, -12, 0), params)
	if hit and hit.Position.Y < ground + 2 then
		return hit.Position.Y
	end
	return ground
end

-- A puff of white smoke, for the player popping from one place to another (or confetti, with `colors`).
local function puff(position: Vector3, colors: { Color3 }?, count: number?)
	local holder = newPart("Puff", Vector3.new(1, 1, 1), PUFF)
	holder.Transparency = 1
	holder.Position = position
	holder.Parent = getFolder()
	local emitter = Instance.new("ParticleEmitter")
	if colors then
		-- Confetti: bright bits that fall.
		local keys = {}
		for index, color in colors do
			table.insert(keys, ColorSequenceKeypoint.new((index - 1) / math.max(1, #colors - 1), color))
		end
		emitter.Color = ColorSequence.new(keys)
		emitter.Size = NumberSequence.new(0.5)
		emitter.Speed = NumberRange.new(16, 30)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Acceleration = Vector3.new(0, -40, 0)
		emitter.Lifetime = NumberRange.new(1, 1.6)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-300, 300)
		emitter.EmissionDirection = Enum.NormalId.Top
	else
		emitter.Color = ColorSequence.new(PUFF)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		emitter.Speed = NumberRange.new(5, 10)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Drag = 4
		emitter.Lifetime = NumberRange.new(0.5, 0.8)
	end
	emitter.Enabled = false
	emitter.Parent = holder
	emitter:Emit(count or 22)
	task.delay(2, function()
		holder:Destroy()
	end)
end

-- How to steer on this device, for the lines.
local function controlsText(): string
	local lastInput = UserInputService:GetLastInputType()
	if lastInput.Name:find("Gamepad") then
		return Tutorial.CONTROLS.Gamepad
	end
	return if Device.kind() == "Touch" then Tutorial.CONTROLS.Touch else Tutorial.CONTROLS.Computer
end

local function petName(): string
	local kind = info.pet
	local about = if typeof(kind) == "string" then PetModels.describe(kind) else nil
	return if about then about.name else "your pet"
end

local function fill(line: string): string
	return (
		line:gsub("{controls}", controlsText())
			:gsub("{click}", if Device.kind() == "Touch" then "tap" else "click")
			:gsub("{pet}", petName())
	)
end

----------------------------------------------------------------------------------------------------------------
-- The lines in the bubble

local function lineTime(line: string): number
	local _, words = line:gsub("%S+", "")
	return Tutorial.LINE_TIME + words * Tutorial.LINE_TIME_PER_WORD
end

local function showLine()
	local line = lines[lineIndex]
	UiState.tutorialLine:set(line or "")
	UiState.tutorialMore:set(lineIndex < #lines)
	-- Each line moves on by itself after a while, except a step's last one, which stays up (the Pet step's last one
	-- stays a little longer, then the tutorial ends).
	lineEndsAt = math.huge
	if line and lineIndex < #lines then
		lineEndsAt = os.clock() + lineTime(line)
	elseif line and finishAfterLines then
		lineEndsAt = os.clock() + lineTime(line) + GOODBYE_TIME
	end
	if step == "Pet" and lineIndex >= 2 then
		-- "...earns you dollars every second!": the tabs and wallet pop back in.
		UiState.tutorialHidesHud:set(false)
	end
end

-- Says `list` from the start (or only its last line).
local function say(list: { string }, onlyLast: boolean?)
	lines = {}
	for _, line in list do
		table.insert(lines, fill(line))
	end
	lineIndex = if onlyLast then #lines else 1
	showLine()
end

local stop: () -> ()

local function nextLine()
	if lineIndex < #lines then
		lineIndex += 1
		showLine()
	elseif finishAfterLines then
		stop()
	end
end

-- The lines for a step, said in full the first time and only the last one after that.
local function sayStep(name: string)
	local list = Tutorial.LINES[name]
	if list == nil then
		return
	end
	local again = said[name] == true
	said[name] = true
	say(list, again)
end

----------------------------------------------------------------------------------------------------------------
-- Nothing else in sight before the catch

-- Until the starter egg is caught (the Jump and Ride steps), every other egg and every other player is hidden on this
-- device; after, they all come back.
local function updateHiding()
	local beforeCatch = step == "Jump" or step == "Ride"
	local eggId = info.eggId
	EggController.HideOthers(beforeCatch, if typeof(eggId) == "number" then eggId else nil)
	HideOthers.set(beforeCatch)
end

----------------------------------------------------------------------------------------------------------------
-- Markers: the starter egg's ring and sign, the spot in the pen, and the sign over the egg to open

local function clearMarkers()
	if marker then
		marker.ring:Destroy()
		marker.anchor:Destroy()
		marker = nil
	end
	if penSpot then
		penSpot:Destroy()
		penSpot = nil
	end
	if openSign then
		openSign:Destroy()
		openSign = nil
	end
	UiState.tutorialHotbarArrow:set(false)
end

local function updateMarkers(clock: number)
	local eggId = info.eggId
	local where, radius = nil, nil
	if step == "Jump" and typeof(eggId) == "number" and UiState.ride == nil then
		where, radius = EggController.Where(eggId)
	end
	if where and radius then
		if marker == nil then
			marker = { ring = newDisc("StarterRing", radius * 2 + 4), anchor = newSign("StarterSign", "YOURS!") }
		end
		local current = marker :: { ring: BasePart, anchor: BasePart }
		local pulse = 1 + math.sin(clock * 5) * 0.08
		local size = (radius * 2 + 4) * pulse
		current.ring.Size = Vector3.new(0.2, size, size)
		current.ring.CFrame = CFrame.new(where.X, Runway.surfaceY(where.Z) + 0.15, where.Z)
			* CFrame.Angles(0, 0, math.pi / 2)
		current.anchor.Position = where + Vector3.new(0, radius * 1.6 + 3 + math.abs(math.sin(clock * 4)) * 1.2, 0)
	elseif marker then
		marker.ring:Destroy()
		marker.anchor:Destroy()
		marker = nil
	end

	-- Plant: the arrow to the hotbar until they hold the egg, and a glowing spot in the middle of their pen.
	local plot = info.plot
	local character = localPlayer.Character
	local holding = character ~= nil and character:FindFirstChildOfClass("Tool") ~= nil
	UiState.tutorialHotbarArrow:set(step == "Plant" and not holding)
	if step == "Plant" and typeof(plot) == "number" then
		if penSpot == nil then
			penSpot = newDisc("PenSpot", 9)
		end
		local inward, along = Plots.penMiddle(if typeof(info.penLevel) == "number" then info.penLevel else 1)
		local x, z = Plots.point(plot, inward, along)
		local spot = penSpot :: BasePart
		spot.Transparency = 0.35 + math.sin(clock * 4) * 0.15
		spot.CFrame = CFrame.new(x, groundAt(x, z) + 0.12, z) * CFrame.Angles(0, 0, math.pi / 2)
	elseif penSpot then
		penSpot:Destroy()
		penSpot = nil
	end

	-- Open: a sign over the egg.
	if step == "Open" and typeof(info.x) == "number" and typeof(info.z) == "number" then
		if openSign == nil then
			openSign = newSign("OpenSign", "OPEN ME!")
		end
		local sign = openSign :: BasePart
		local bounce = math.abs(math.sin(clock * 4)) * 1.2
		sign.Position = Vector3.new(info.x, groundAt(info.x, info.z) + 10 + bounce, info.z)
	elseif openSign then
		openSign:Destroy()
		openSign = nil
	end
end

----------------------------------------------------------------------------------------------------------------
-- Steps

-- Ends the tutorial on this device: the bubble goes, everything hidden comes back, and the HUD's tabs and wallet pop
-- back in.
stop = function()
	step = ""
	info = {}
	lines = {}
	lineIndex = 0
	lineEndsAt = math.huge
	finishAfterLines = false
	saidClosed = false
	clearMarkers()
	updateHiding()
	UiState.tutorialLine:set("")
	UiState.tutorialMore:set(false)
	UiState.tutorialStep:set("")
	UiState.tutorialHidesHud:set(false)
	UiState.tutorialSkipArmed:set(false)
end

local function enterStep(name: string)
	if name == "Home" then
		-- CAUGHT IT!
		local root = getRoot()
		if root then
			puff(root.Position + Vector3.new(0, 3, 0), CONFETTI, 60)
		end
	end
	if name == "Pet" then
		UiState.tutorialSplash:set(petName())
		task.delay(SPLASH_TIME, function()
			UiState.tutorialSplash:set("")
		end)
		finishAfterLines = true
	end
	saidClosed = false
	if name == "Jump" and said.Jump and os.clock() - retriedAt < RETRY_LINE_TIME then
		-- Just put back after a miss off another egg (Ride, then Jump): "Whoops!" and its follow-up are up already.
		return
	end
	sayStep(name)
end

local function onStep(name: unknown, data: unknown)
	if typeof(name) ~= "string" then
		return
	end
	if name == "Done" then
		if step ~= "" then
			stop()
		end
		return
	end
	if step == "" then
		-- Starting (or starting again, from the admin panel).
		said = {}
	end
	local previous = step
	step = name
	info = if typeof(data) == "table" then data :: any else {}
	UiState.tutorialStep:set(name)
	if name ~= "Pet" then
		UiState.tutorialHidesHud:set(true)
	end
	updateHiding()
	if name ~= previous then
		enterStep(name)
	end
end

-- A missed leap before the catch: back on the START ZONE in a puff, to try again (RideController asks).
local function retry(): boolean
	if step ~= "Jump" and step ~= "Ride" then
		return false
	end
	local root = getRoot()
	if root == nil then
		return false
	end
	puff(root.Position)
	local startX, startZ = Tutorial.START_SPOT.x, Tutorial.START_SPOT.z
	local spot = Vector3.new(startX, Runway.groundY(startX, startZ) + 3, startZ)
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(spot, spot + Vector3.new(0, 0, 1))
	puff(spot)
	local jump = Tutorial.LINES.Jump
	say({ Tutorial.LINES.Retry[1], jump[#jump] })
	retriedAt = os.clock()
	return true
end

-- Off the caught egg (the Home step): back at their gate in a puff.
local function goHome()
	if UiState.ride ~= nil or typeof(info.plot) ~= "number" then
		return
	end
	local root = getRoot()
	if root == nil then
		return
	end
	local x, z = Plots.spawnPoint(info.plot)
	local spot = Vector3.new(x, Runway.HUB_Y + 3, z)
	puff(root.Position)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(spot, spot + Vector3.new(0, 0, 1))
	puff(spot)
end

local function onRidingChanged()
	if peek(UiState.riding) or step ~= "Home" then
		return
	end
	task.delay(HOME_DELAY, function()
		goHome()
	end)
end

local function onSkip()
	if step == "" then
		return
	end
	if not peek(UiState.tutorialSkipArmed) then
		UiState.tutorialSkipArmed:set(true)
		skipToken += 1
		local token = skipToken
		task.delay(SKIP_CONFIRM_TIME, function()
			if token == skipToken then
				UiState.tutorialSkipArmed:set(false)
			end
		end)
		return
	end
	Net.SkipTutorial:FireServer()
	stop()
end

-- While the runway is closed before the catch, the bubble says so (the starter egg comes back when it opens).
local function watchClosure()
	if step ~= "Jump" then
		return
	end
	local closed = peek(UiState.cyclePhase) == "Closed"
	if closed and not saidClosed then
		saidClosed = true
		say(Tutorial.LINES.Closed)
	elseif not closed and saidClosed then
		saidClosed = false
		say(Tutorial.LINES.Jump, true)
	end
end

local function update()
	if step == "" then
		return
	end
	local clock = os.clock()
	if clock >= lineEndsAt then
		nextLine()
		if step == "" then
			return
		end
	end
	watchClosure()
	updateMarkers(clock)
end

function TutorialController.Init()
	Net.TutorialStep.OnClientEvent:Connect(onStep)
	UiState.tutorialRetry = retry
	UiState.actions.nextTutorialLine = nextLine
	UiState.actions.skipTutorial = onSkip
	UiState.scope:Observer(UiState.riding):onChange(onRidingChanged)
	RunService.RenderStepped:Connect(update)
end

return TutorialController
