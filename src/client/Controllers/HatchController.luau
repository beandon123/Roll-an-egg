-- Keeps the countdown board over every egg growing in the pens at the hub up to date, worked out on this device
-- from the egg's attributes (set by the server's PlotService) and the shared clock, shows the Open prompt on this
-- player's own eggs once they are ready, and switches them off once an egg has hatched (HatchAnimationController
-- hatches it where it lies).
--
-- While one of this player's own eggs grows, it can be skipped at the egg itself (decided 5 Dec 2026): its Skip
-- prompt (built by Map/PlotModels, shown here only to its owner) and a green SKIP button under its board, each with the
-- Robux price for the time left (Config/Shop.skipGrowthPrice). Either asks the shop for Skip Growth on that egg, as the
-- Growing Eggs panel's Skip does; the server works the price out again. Neither shows during the tutorial.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local HatchMath = Load.shared("HatchMath")
local NumberFormat = Load.shared("NumberFormat")
local Shop = Load.shared("Config", "Shop")
local Weight = Load.shared("Weight")

local Panels = require(script.Parent.Parent.Ui.Panels)
local Theme = require(script.Parent.Parent.Ui.Theme)
local UiState = require(script.Parent.Parent.Ui.UiState)

local HatchController = {}

-- Countdowns refresh this many times a second.
local UPDATE_RATE = 5
-- The SKIP button under an egg's board: how far below the board's middle (studs), its size (studs), and how far
-- away it can still be seen and pressed.
local SKIP_OFFSET = -2.7
local SKIP_SIZE = UDim2.fromScale(5.2, 1.7)
local SKIP_DISTANCE = 90
local SKIP_GREEN = { Color3.fromRGB(150, 242, 60), Color3.fromRGB(64, 196, 24) }
local EDGE = Color3.fromRGB(18, 18, 22)

local lastUpdateAt = -math.huge
-- The SKIP buttons on this player's growing eggs, by egg uid, and the Skip prompts already hooked up.
local skipButtons: { [string]: BillboardGui } = {}
local hookedPrompts: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- The green SKIP button under one of this player's growing eggs' boards: built the first time, then kept up to date.
local function skipButton(uid: string, board: BasePart): BillboardGui
	local billboard = skipButtons[uid]
	if billboard and billboard.Parent then
		return billboard
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	billboard = Instance.new("BillboardGui")
	billboard.Name = "SkipButton_" .. uid
	billboard.Adornee = board
	billboard.Size = SKIP_SIZE
	billboard.StudsOffset = Vector3.new(0, SKIP_OFFSET, 0)
	billboard.MaxDistance = SKIP_DISTANCE
	billboard.LightInfluence = 0
	billboard.Active = true
	billboard.ResetOnSpawn = false
	billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local button = Instance.new("TextButton")
	button.Name = "Skip"
	button.Size = UDim2.fromScale(1, 1)
	button.AutoButtonColor = true
	button.BackgroundColor3 = Color3.new(1, 1, 1)
	button.Text = ""
	button.Parent = billboard
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.FONT
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = "SKIP"
	label.Parent = button
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = button
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(SKIP_GREEN[1], SKIP_GREEN[2])
	gradient.Rotation = 90
	gradient.Parent = button
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = EDGE
	edge.Thickness = 3
	edge.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = button
	local outline = Instance.new("UIStroke")
	outline.Color = EDGE
	outline.Thickness = 2
	outline.Parent = label
	button.Activated:Connect(function()
		UiState.actions.skipEgg(uid)
	end)
	billboard.Parent = playerGui
	skipButtons[uid] = billboard
	return billboard
end

local function dropSkipButton(uid: string)
	local billboard = skipButtons[uid]
	if billboard then
		billboard:Destroy()
		skipButtons[uid] = nil
	end
end

-- Shows or hides Skip Growth at one of this player's eggs: the prompt and the button under its board, with the price
-- for the time left. Returns whether it is shown.
local function updateSkip(egg: Model, uid: string, left: number, mine: boolean): boolean
	local bed = egg:FindFirstChild("Bed")
	local prompt = bed and bed:FindFirstChild("Skip")
	local board = egg:FindFirstChild("Board")
	local price = if left > 0 then Shop.skipGrowthPrice(left) else 0
	local shown = mine and left > 0 and price > 0 and UiState.Fusion.peek(UiState.tutorialStep) == ""
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = shown
		if shown then
			prompt.ActionText = `Skip Growth  {Theme.ROBUX}{price}`
			prompt.ObjectText = (egg:GetAttribute("EggName") or "Egg") :: string
			if not hookedPrompts[prompt] then
				hookedPrompts[prompt] = true
				prompt.Triggered:Connect(function()
					UiState.actions.skipEgg(uid)
				end)
			end
		end
	end
	if shown and board and board:IsA("BasePart") then
		local label = (skipButton(uid, board) :: any).Skip.Label :: TextLabel
		label.Text = `⏩ SKIP  {Theme.ROBUX}{price}`
	else
		dropSkipButton(uid)
	end
	return shown
end

local function updateEgg(egg: Model, now: number, mine: boolean)
	local hatchedAt = egg:GetAttribute("HatchedAt")
	local bed = egg:FindFirstChild("Bed")
	local open = bed and bed:FindFirstChild("Open")
	local uid = (egg:GetAttribute("Uid") or egg.Name) :: string
	if typeof(hatchedAt) == "number" then
		if open and open:IsA("ProximityPrompt") then
			open.Enabled = false
		end
		updateSkip(egg, uid, 0, mine)
		return
	end
	local board = egg:FindFirstChild("Board")
	local billboard = board and board:FindFirstChild("Countdown")
	if billboard == nil or not billboard:IsA("BillboardGui") then
		return
	end
	local title = billboard:FindFirstChild("Title") :: TextLabel
	local bar = billboard:FindFirstChild("Bar") :: Frame
	local fill = bar:FindFirstChild("Fill") :: Frame
	local time = bar:FindFirstChild("Time") :: TextLabel
	local rarity = (egg:GetAttribute("Rarity") or "Common") :: string
	local placedAt = (egg:GetAttribute("PlacedAt") or now) :: number
	local bonus = (egg:GetAttribute("Bonus") or 0) :: number
	local name = (egg:GetAttribute("EggName") or "Egg") :: string
	local kg = egg:GetAttribute("Kg")
	title.Text = if typeof(kg) == "number" then `{name} ({Weight.format(kg)})` else name
	title.TextColor3 = Panels.rarityColor(rarity)
	fill.BackgroundColor3 = Panels.rarityColor(rarity)
	local zone = egg:GetAttribute("Zone")
	-- The owner's Hatch boost (a reward), while one runs (PlotService).
	local rate, from, to = egg:GetAttribute("SpeedRate"), egg:GetAttribute("SpeedFrom"), egg:GetAttribute("SpeedTo")
	local nest: HatchMath.Nest = {
		placedAt = placedAt,
		bonus = bonus,
		zone = if typeof(zone) == "number" then zone else nil,
		rarity = rarity,
		kg = if typeof(kg) == "number" then kg else nil,
		speed = if typeof(rate) == "number"
				and typeof(from) == "number"
				and typeof(to) == "number"
			then { rate = rate, from = from, to = to }
			else nil,
	}
	fill.Size = UDim2.fromScale(HatchMath.progress(nest, now), 1)
	local left = HatchMath.timeLeft(nest, now)
	time.Text = if left > 0 then NumberFormat.duration(left) elseif mine then "Ready to open!" else "Ready!"
	-- Only the owner sees the Open prompt, and only once the egg is ready.
	if open and open:IsA("ProximityPrompt") then
		open.Enabled = mine and left <= 0
	end
	updateSkip(egg, uid, left, mine)
end

local function update()
	if os.clock() - lastUpdateAt < 1 / UPDATE_RATE then
		return
	end
	lastUpdateAt = os.clock()
	-- SKIP buttons whose egg has gone (hatched, or out of sight) go too.
	for uid, billboard in skipButtons do
		local adornee = billboard.Adornee
		if adornee == nil or adornee.Parent == nil or not adornee:IsDescendantOf(Workspace) then
			dropSkipButton(uid)
		end
	end
	local map = Workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if plots == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local userId = if Players.LocalPlayer then Players.LocalPlayer.UserId else -1
	for _, plot in plots:GetChildren() do
		local eggs = plot:FindFirstChild("Eggs")
		if eggs then
			local mine = plot:GetAttribute("Owner") == userId
			for _, egg in eggs:GetChildren() do
				if egg:IsA("Model") then
					updateEgg(egg, now, mine)
				end
			end
		end
	end
end

function HatchController.Start()
	RunService.RenderStepped:Connect(update)
end

return HatchController
