-- The player's own line under each leaderboard board beside the start zone ("YOU  YOUR STAMINA 1.2K  #12"): the boards
-- themselves are the same for everyone (LeaderboardService, built by Map/LeaderboardModels), but each device draws this
-- strip for its own player, with their face, from the score and rank the server keeps on their Player
-- (Config/Leaderboards' attributes).
--
-- It also makes each board's marquee bulbs (the parts named Bulb, numbered in order round the bezel) chase round it,
-- two lit and one dim, like an arcade sign.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Leaderboards = Load.shared("Config", "Leaderboards")

local localPlayer = Players.LocalPlayer

local LeaderboardController = {}

-- Seconds between looks for boards that have streamed in, and between refreshes of the numbers.
local REFRESH_INTERVAL = 1
-- The strip's size is the board's (Map/LeaderboardModels: 22 x 3.4 studs), drawn at this many pixels a stud.
local PIXELS_PER_STUD = 20
-- Seconds between steps of the bulbs' chase, and how dim an unlit bulb is.
local CHASE_STEP = 0.14
local DIM_BULB = 0.7

local INK = Color3.fromRGB(22, 18, 44)
local DEEP_INK = Color3.fromRGB(40, 32, 84)
local SOFT = Color3.fromRGB(206, 200, 240)
local WHITE = Color3.new(1, 1, 1)

type Strip = { gui: SurfaceGui, value: TextLabel, rank: TextLabel }
type Bulb = { part: BasePart, index: number, lit: Color3, dim: Color3 }

-- boardId -> the strip drawn for it, and the board's bulbs.
local strips: { [string]: Strip } = {}
local bulbs: { [string]: { Bulb } } = {}
local sinceRefresh = math.huge
local sinceChase = 0
local chase = 0

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function label(parent: Instance, props): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = props.name
	text.BackgroundTransparency = 1
	text.Font = props.font
	text.Text = props.text or ""
	text.TextColor3 = props.color
	text.TextSize = props.size
	text.TextXAlignment = props.align or Enum.TextXAlignment.Center
	text.Position = props.position
	text.Size = props.box
	if props.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = props.stroke
		stroke.Parent = text
	end
	text.Parent = parent
	return text
end

local function corner(parent: Instance, radius: UDim)
	local round = Instance.new("UICorner")
	round.CornerRadius = radius
	round.Parent = parent
end

local function border(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

local function gradient(parent: Instance, from: Color3, to: Color3, rotation: number)
	local fade = Instance.new("UIGradient")
	fade.Color = ColorSequence.new(from, to)
	fade.Rotation = rotation
	fade.Parent = parent
end

-- Draws the player's line on a board's strip (the part under its screen): a YOU badge, their face, what is counted and
-- their score, and their place in a pill on the right.
local function buildStrip(board: Leaderboards.Board, part: BasePart, playerGui: Instance): Strip
	local light, deep = rgb(board.light), rgb(board.deep)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Leaderboard" .. board.id
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 1.15
	gui.Adornee = part
	gui.ResetOnSpawn = false

	local frame = Instance.new("Frame")
	frame.Name = "Line"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = WHITE
	frame.BorderSizePixel = 0
	frame.Parent = gui
	gradient(frame, DEEP_INK, INK, 90)
	border(frame, light, 3)

	local badge = Instance.new("Frame")
	badge.Name = "You"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, 0)
	badge.Size = UDim2.fromOffset(58, 30)
	badge.BackgroundColor3 = WHITE
	badge.Parent = frame
	corner(badge, UDim.new(0.5, 0))
	gradient(badge, light, deep, 90)
	border(badge, WHITE, 2)
	label(badge, {
		name = "Label",
		text = "YOU",
		font = Enum.Font.LuckiestGuy,
		color = WHITE,
		size = 20,
		stroke = 2,
		position = UDim2.fromOffset(0, 2),
		box = UDim2.fromScale(1, 1),
	})

	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.AnchorPoint = Vector2.new(0, 0.5)
	face.Position = UDim2.new(0, 76, 0.5, 0)
	face.Size = UDim2.fromOffset(50, 50)
	face.BackgroundColor3 = DEEP_INK
	face.Image = `rbxthumb://type=AvatarHeadShot&id={localPlayer.UserId}&w=150&h=150`
	face.Parent = frame
	corner(face, UDim.new(0.5, 0))
	border(face, light, 2.5)

	label(frame, {
		name = "Yours",
		text = board.yours,
		font = Enum.Font.GothamBlack,
		color = SOFT,
		size = 13,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(136, 8),
		box = UDim2.new(1, -250, 0, 16),
	})
	local value = label(frame, {
		name = "Value",
		font = Enum.Font.LuckiestGuy,
		color = light,
		size = 32,
		stroke = 2.5,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(136, 26),
		box = UDim2.new(1, -250, 0, 34),
	})
	local rank = label(frame, {
		name = "Rank",
		font = Enum.Font.LuckiestGuy,
		color = WHITE,
		size = 28,
		stroke = 2.5,
		position = UDim2.new(1, -104, 0.5, -20),
		box = UDim2.fromOffset(92, 42),
	})
	rank.BackgroundTransparency = 0
	rank.BackgroundColor3 = DEEP_INK
	corner(rank, UDim.new(0.5, 0))
	border(rank, light, 2.5)

	gui.Parent = playerGui
	return { gui = gui, value = value, rank = rank }
end

-- The board's bulbs, in order round it.
local function findBulbs(model: Instance): { Bulb }
	local list = {}
	for _, part in model:GetChildren() do
		local index = part:GetAttribute("Bulb")
		if part:IsA("BasePart") and typeof(index) == "number" then
			table.insert(list, {
				part = part,
				index = index,
				lit = part.Color,
				dim = part.Color:Lerp(Color3.new(0, 0, 0), DIM_BULB),
			})
		end
	end
	return list
end

-- Draws strips for boards that have arrived, and writes the player's numbers on them.
local function refresh()
	local playerGui = localPlayer:FindFirstChild("PlayerGui")
	local map = Workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("Leaderboards")
	if playerGui == nil or folder == nil then
		return
	end
	for _, board in Leaderboards.active() do
		local strip = strips[board.id]
		if strip == nil or strip.gui.Parent == nil or strip.gui.Adornee == nil or strip.gui.Adornee.Parent == nil then
			local model = folder:FindFirstChild(board.id)
			local part = model and model:FindFirstChild("YouStrip")
			if model and part and part:IsA("BasePart") then
				if strip then
					strip.gui:Destroy()
				end
				strip = buildStrip(board, part, playerGui)
				strips[board.id] = strip
				bulbs[board.id] = findBulbs(model)
			else
				continue
			end
		end
		local score = localPlayer:GetAttribute(Leaderboards.scoreAttribute(board))
		local rank = localPlayer:GetAttribute(Leaderboards.rankAttribute(board))
		local current = strip :: Strip
		current.value.Text = Leaderboards.formatScore(board, if typeof(score) == "number" then score else 0)
		current.rank.Text = Leaderboards.formatRank(if typeof(rank) == "number" then rank else 0)
	end
end

-- One step of the chase: two bulbs lit, one dim, moving round the board.
local function stepChase()
	chase += 1
	for _, list in bulbs do
		for _, bulb in list do
			bulb.part.Color = if (bulb.index + chase) % 3 == 0 then bulb.dim else bulb.lit
		end
	end
end

function LeaderboardController.Init()
	RunService.Heartbeat:Connect(function(deltaTime: number)
		sinceRefresh += deltaTime
		if sinceRefresh >= REFRESH_INTERVAL then
			sinceRefresh = 0
			refresh()
		end
		sinceChase += deltaTime
		if sinceChase >= CHASE_STEP then
			sinceChase = 0
			stepChase()
		end
	end)
end

return LeaderboardController
