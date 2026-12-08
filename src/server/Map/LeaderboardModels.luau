-- The leaderboard boards beside the start zone, built from parts (Config/Leaderboards says which boards there are,
-- Shared/HubLayout where they stand; LeaderboardService fills in the names and scores).
--
-- Each board is an arcade-style hall of fame (restyled 2 Dec 2026, when the owner asked for the boards to "look much
-- better"):
--     Plinth       a two-step stone plinth with a gold edge
--     Cabinet      a deep cabinet behind the screen, framed by a bezel in the board's colour with a glowing gem at each
--                  corner and a row of marquee bulbs all round it (Bulb: each device makes them chase,
--                  LeaderboardController)
--     Pillar       a banded pillar each side, white and the board's colour, a glowing lamp on top (Lamp)
--     Crest        a big blocky egg on top, banded in the board's colour, with the board's emblem on its front (Emblem: a
--                  lightning bolt, a paw, or a coin)
--     Screen       the board itself, drawn like the game's panels: a glossy title band in the board's colour, then a
--                  card a player, glossy gold, silver and bronze for the top three with a crown for the first, and dim
--                  empty places where nobody is yet
--     YouStrip     a strip under the screen where each player's device writes their own score and place
--                  (LeaderboardController)
-- The boards face -z, into the hub.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HubLayout = require(Shared.HubLayout)
local Leaderboards = require(Shared.Config.Leaderboards)
local Runway = require(Shared.Runway)

local LeaderboardModels = {}

-- The screen and the strip under it, in studs, and how sharply they are drawn.
LeaderboardModels.PIXELS_PER_STUD = 20
LeaderboardModels.SCREEN_WIDTH = 22
LeaderboardModels.SCREEN_HEIGHT = 33.5
LeaderboardModels.STRIP_HEIGHT = 3.4
-- How high the plinth stands.
local PLINTH_HEIGHT = 3
-- The bezel round the screen and strip: how wide its bars are, and how far it stands out in front of the screen.
local BEZEL = 1.2
-- The marquee bulbs on the bezel: how big, and how far apart along it.
local BULB_SIZE = 0.75
local BULB_STEP = 2.1
-- Where the pillars stand, either side of the middle.
local PILLAR_X = 13.4

local SCREEN_W, SCREEN_H, STRIP_H =
	LeaderboardModels.SCREEN_WIDTH, LeaderboardModels.SCREEN_HEIGHT, LeaderboardModels.STRIP_HEIGHT
-- The strip sits on the plinth, the screen above it with a bar of the bezel between them.
local STRIP_BOTTOM = PLINTH_HEIGHT + BEZEL
local SCREEN_BOTTOM = STRIP_BOTTOM + STRIP_H + 0.6
local SCREEN_TOP = SCREEN_BOTTOM + SCREEN_H
local CABINET_TOP = SCREEN_TOP + BEZEL
-- How far the screen's face is in front of the board's middle.
local FACE_Z = -0.8

local INK = Color3.fromRGB(22, 18, 44)
local WHITE = Color3.fromRGB(255, 255, 255)
local SOFT = Color3.fromRGB(206, 200, 240)
local DIM = Color3.fromRGB(120, 112, 170)
local RIM = Color3.fromRGB(244, 240, 255)
local STONE = Color3.fromRGB(206, 196, 178)
local STONE_TOP = Color3.fromRGB(230, 222, 206)
local GOLD = Color3.fromRGB(255, 200, 58)
local GOLD_DEEP = Color3.fromRGB(226, 142, 24)
local SHELL = Color3.fromRGB(252, 248, 238)
local CABINET = Color3.fromRGB(34, 28, 66)
local BODY_TOP = Color3.fromRGB(46, 36, 104)
local BODY_BOTTOM = Color3.fromRGB(16, 12, 40)
local CARD = Color3.fromRGB(78, 68, 150)
local CARD_DEEP = Color3.fromRGB(50, 42, 104)
-- The top three rows: gold, silver and bronze, light and deep.
local MEDALS = {
	{ Color3.fromRGB(255, 230, 100), Color3.fromRGB(246, 150, 22) },
	{ Color3.fromRGB(240, 246, 255), Color3.fromRGB(148, 160, 200) },
	{ Color3.fromRGB(255, 196, 138), Color3.fromRGB(190, 100, 52) },
}

-- One player's row on the screen.
export type Row = {
	frame: Frame,
	rank: TextLabel,
	badge: Frame,
	face: ImageLabel,
	name: TextLabel,
	handle: TextLabel,
	score: TextLabel,
}

-- A built board: its model, the strip each player's device writes on, the rows and the "nobody yet" line.
export type Built = {
	model: Model,
	screen: BasePart,
	strip: BasePart,
	rows: { Row },
	empty: TextLabel,
}

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

----------------------------------------------------------------------------------------------------------------
-- The board's screen

local function label(parent: Instance, props): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = props.name or "Label"
	text.BackgroundTransparency = 1
	text.Font = props.font or Enum.Font.FredokaOne
	text.TextColor3 = props.color or WHITE
	text.TextSize = props.size or 24
	text.TextXAlignment = props.align or Enum.TextXAlignment.Center
	text.Text = props.text or ""
	text.Position = props.position or UDim2.new()
	text.Size = props.box
	if props.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = props.strokeColor or INK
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

local function gradient(parent: Instance, light: Color3, deep: Color3, rotation: number?)
	local fade = Instance.new("UIGradient")
	fade.Color = ColorSequence.new(light, deep)
	fade.Rotation = rotation or 90
	fade.Parent = parent
end

local function outline(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

local function box(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

-- A soft white shine across the top half of a rounded card, so it looks glossy.
local function gloss(parent: Instance, radius: number, strength: number)
	local shine = box(parent, "Gloss", UDim2.fromOffset(4, 3), UDim2.new(1, -8, 0.45, 0), WHITE)
	shine.BackgroundTransparency = 1 - strength
	shine.ZIndex = 1
	corner(shine, UDim.new(0, radius))
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new(0, 1)
	fade.Parent = shine
end

local ROW_HEIGHT = 56
local ROW_GAP = 4
local ROWS_TOP = 162

local function buildRow(list: Frame, index: number, info: Leaderboards.Board): Row
	local medal = MEDALS[index]
	local light = rgb(info.light)
	local frame = box(list, "Row" .. index, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT), WHITE)
	frame.LayoutOrder = index
	frame.Visible = false
	corner(frame, UDim.new(0, 14))
	gradient(frame, if medal then medal[1] else CARD, if medal then medal[2] else CARD_DEEP)
	outline(frame, if medal then WHITE else light, if medal then 3 else 2)
	gloss(frame, 12, if medal then 0.45 else 0.14)

	local badge = box(frame, "Badge", UDim2.new(0, 8, 0.5, 0), UDim2.fromOffset(40, 40), if medal then WHITE else INK)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.ZIndex = 2
	corner(badge, UDim.new(0.5, 0))
	outline(badge, if medal then medal[2] else light, 2.5)
	local rank = label(badge, {
		name = "Rank",
		text = tostring(index),
		font = Enum.Font.LuckiestGuy,
		color = if medal then medal[2] else WHITE,
		size = 26,
		position = UDim2.fromOffset(0, 2),
		box = UDim2.fromScale(1, 1),
	})
	rank.ZIndex = 3

	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.AnchorPoint = Vector2.new(0, 0.5)
	face.Position = UDim2.new(0, 54, 0.5, 0)
	face.Size = UDim2.fromOffset(44, 44)
	face.BackgroundColor3 = BODY_TOP
	face.ZIndex = 2
	face.Parent = frame
	corner(face, UDim.new(0.5, 0))
	outline(face, WHITE, 2.5)
	if index == 1 then
		-- A crown on the first player's head.
		local crown = label(frame, {
			name = "Crown",
			text = "👑",
			size = 30,
			position = UDim2.fromOffset(42, -22),
			box = UDim2.fromOffset(38, 38),
		})
		crown.Rotation = -20
		crown.ZIndex = 4
	end

	local name = label(frame, {
		name = "PlayerName",
		align = Enum.TextXAlignment.Left,
		size = 25,
		stroke = 2.5,
		position = UDim2.fromOffset(106, 4),
		box = UDim2.new(0.6, -106, 0, 28),
	})
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.ZIndex = 2
	local handle = label(frame, {
		name = "Handle",
		align = Enum.TextXAlignment.Left,
		font = Enum.Font.GothamBold,
		color = if medal then INK else SOFT,
		size = 13,
		position = UDim2.fromOffset(106, 32),
		box = UDim2.new(0.6, -106, 0, 16),
	})
	handle.TextTruncate = Enum.TextTruncate.AtEnd
	handle.ZIndex = 2
	local score = label(frame, {
		name = "Score",
		align = Enum.TextXAlignment.Right,
		font = Enum.Font.LuckiestGuy,
		color = if medal then WHITE else light,
		size = 30,
		stroke = 3,
		position = UDim2.new(0.6, 0, 0, 5),
		box = UDim2.new(0.4, -12, 0, 30),
	})
	score.ZIndex = 2
	local unit = label(frame, {
		name = "Unit",
		align = Enum.TextXAlignment.Right,
		font = Enum.Font.GothamBold,
		color = if medal then INK else SOFT,
		size = 12,
		text = info.unit,
		position = UDim2.new(0.6, 0, 0, 36),
		box = UDim2.new(0.4, -12, 0, 14),
	})
	unit.ZIndex = 2

	return {
		frame = frame,
		rank = rank,
		badge = badge,
		face = face,
		name = name,
		handle = handle,
		score = score,
	}
end

-- A dim empty place, behind each row, showing where the next players will go.
local function buildSlot(list: Frame, index: number)
	local slot = box(list, "Slot" .. index, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT), WHITE)
	slot.LayoutOrder = index
	slot.BackgroundTransparency = 0.94
	corner(slot, UDim.new(0, 14))
	outline(slot, DIM, 1.5)
	local stroke = slot:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 0.4
	end
	label(slot, {
		name = "Rank",
		text = `#{index}`,
		font = Enum.Font.LuckiestGuy,
		color = DIM,
		size = 24,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(16, 2),
		box = UDim2.new(0, 60, 1, 0),
	})
	label(slot, {
		name = "Dash",
		text = "- - -",
		font = Enum.Font.GothamBold,
		color = DIM,
		size = 18,
		box = UDim2.fromScale(1, 1),
	})
end

-- The screen: the title band, the column names, a row a player, and a note at the foot.
local function buildDisplay(screen: BasePart, info: Leaderboards.Board): ({ Row }, TextLabel)
	local light, deep = rgb(info.light), rgb(info.deep)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Display"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = LeaderboardModels.PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 1.15
	gui.Parent = screen

	local body = box(gui, "Body", UDim2.new(), UDim2.fromScale(1, 1), WHITE)
	gradient(body, BODY_TOP, BODY_BOTTOM)
	-- A glow of the board's colour rising from the foot of the screen.
	local glow = box(body, "Glow", UDim2.fromScale(0, 0.55), UDim2.fromScale(1, 0.45), light)
	local glowFade = Instance.new("UIGradient")
	glowFade.Rotation = 90
	glowFade.Transparency = NumberSequence.new(1, 0.82)
	glowFade.Parent = glow

	-- The title band, glossy, in the board's colour.
	local banner = box(gui, "Banner", UDim2.new(), UDim2.new(1, 0, 0, 128), WHITE)
	gradient(banner, light, deep)
	local shine = box(banner, "Shine", UDim2.new(), UDim2.fromScale(1, 0.48), WHITE)
	local shineFade = Instance.new("UIGradient")
	shineFade.Rotation = 90
	shineFade.Transparency = NumberSequence.new(0.55, 0.95)
	shineFade.Parent = shine
	local edge = box(banner, "Edge", UDim2.new(0, 0, 1, -8), UDim2.new(1, 0, 0, 8), INK)
	edge.BackgroundTransparency = 0.25
	local line = box(banner, "Line", UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 3), WHITE)
	line.BackgroundTransparency = 0.2

	local tag = box(banner, "Tag", UDim2.new(0.5, 0, 0, 10), UDim2.fromOffset(168, 24), INK)
	tag.AnchorPoint = Vector2.new(0.5, 0)
	corner(tag, UDim.new(0.5, 0))
	outline(tag, WHITE, 2)
	label(tag, {
		name = "Label",
		text = "★ EVERY SERVER ★",
		font = Enum.Font.GothamBlack,
		color = light,
		size = 13,
		box = UDim2.fromScale(1, 1),
	})
	label(banner, {
		name = "Title",
		text = info.title,
		font = Enum.Font.LuckiestGuy,
		size = 50,
		stroke = 4.5,
		position = UDim2.fromOffset(0, 38),
		box = UDim2.new(1, 0, 0, 52),
	})
	label(banner, {
		name = "Subtitle",
		text = info.subtitle,
		font = Enum.Font.GothamBlack,
		color = WHITE,
		size = 14,
		stroke = 2,
		strokeColor = deep,
		position = UDim2.fromOffset(0, 92),
		box = UDim2.new(1, 0, 0, 18),
	})

	-- The column names over the rows.
	label(gui, {
		name = "RankColumn",
		text = "RANK",
		font = Enum.Font.GothamBlack,
		color = SOFT,
		size = 12,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(20, 138),
		box = UDim2.fromOffset(60, 16),
	})
	label(gui, {
		name = "PlayerColumn",
		text = "PLAYER",
		font = Enum.Font.GothamBlack,
		color = SOFT,
		size = 12,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(120, 138),
		box = UDim2.fromOffset(100, 16),
	})
	label(gui, {
		name = "ScoreColumn",
		text = info.unit,
		font = Enum.Font.GothamBlack,
		color = SOFT,
		size = 12,
		align = Enum.TextXAlignment.Right,
		position = UDim2.new(0.5, 0, 0, 138),
		box = UDim2.new(0.5, -26, 0, 16),
	})

	-- The empty places, and the rows over them.
	local listHeight = Leaderboards.ROWS * (ROW_HEIGHT + ROW_GAP)
	local slots = box(gui, "Slots", UDim2.fromOffset(14, ROWS_TOP), UDim2.new(1, -28, 0, listHeight), WHITE)
	slots.BackgroundTransparency = 1
	local slotLayout = Instance.new("UIListLayout")
	slotLayout.Padding = UDim.new(0, ROW_GAP)
	slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotLayout.Parent = slots
	for index = 1, Leaderboards.ROWS do
		buildSlot(slots, index)
	end

	local list = box(gui, "Rows", UDim2.fromOffset(14, ROWS_TOP), UDim2.new(1, -28, 0, listHeight), WHITE)
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, ROW_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local rows = {}
	for index = 1, Leaderboards.ROWS do
		rows[index] = buildRow(list, index, info)
	end

	local empty = label(gui, {
		name = "Empty",
		text = "Nobody yet. Be the first!",
		color = WHITE,
		size = 24,
		stroke = 2.5,
		position = UDim2.fromOffset(14, ROWS_TOP),
		box = UDim2.new(1, -28, 0, ROW_HEIGHT),
	})
	empty.ZIndex = 3
	label(gui, {
		name = "Note",
		text = "Updates every minute",
		font = Enum.Font.GothamBold,
		color = SOFT,
		size = 13,
		position = UDim2.new(0, 0, 1, -24),
		box = UDim2.new(1, 0, 0, 18),
	})
	return rows, empty
end

----------------------------------------------------------------------------------------------------------------
-- The board's model

local function newPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3, material): Part
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Anchored = true
	piece.Size = size
	piece.CFrame = cframe
	piece.Color = color
	piece.Material = material or Enum.Material.SmoothPlastic
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Parent = model
	return piece
end

-- A glowing part that nobody bumps into or casts a shadow with.
local function glowPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local piece = newPart(model, name, size, cframe, color, Enum.Material.Neon)
	piece.CanCollide = false
	piece.CastShadow = false
	return piece
end

-- The two-step stone plinth with its gold edge.
local function buildPlinth(model: Model, frame: CFrame)
	local width, depth = HubLayout.LEADERBOARD_WIDTH, HubLayout.LEADERBOARD_DEPTH
	newPart(model, "Plinth", Vector3.new(width, 1.6, depth), frame * CFrame.new(0, 0.8, 0), STONE, Enum.Material.Slate)
	newPart(
		model,
		"PlinthTop",
		Vector3.new(width - 1.5, PLINTH_HEIGHT - 1.6, depth - 2),
		frame * CFrame.new(0, 1.6 + (PLINTH_HEIGHT - 1.6) / 2, 0),
		STONE_TOP,
		Enum.Material.Slate
	)
	newPart(
		model,
		"GoldEdge",
		Vector3.new(width - 1.3, 0.35, 0.35),
		frame * CFrame.new(0, PLINTH_HEIGHT - 0.1, -(depth - 2) / 2),
		GOLD,
		Enum.Material.SmoothPlastic
	)
end

-- The cabinet behind the screen, the bezel round it with a gem at each corner, and the marquee bulbs on the bezel.
local function buildCabinet(model: Model, frame: CFrame, info: Leaderboards.Board)
	local light, deep = rgb(info.light), rgb(info.deep)
	local outer = SCREEN_W + BEZEL * 2
	local height = CABINET_TOP - PLINTH_HEIGHT
	newPart(
		model,
		"Cabinet",
		Vector3.new(outer + 1, height + 0.6, 2.4),
		frame * CFrame.new(0, PLINTH_HEIGHT + (height + 0.6) / 2, 0.6),
		CABINET
	)
	-- The bezel: down each side, across the top, between the strip and the screen, and under the strip.
	local bezelZ = FACE_Z - 0.3
	local function bar(name: string, size: Vector3, x: number, y: number)
		newPart(model, name, size, frame * CFrame.new(x, y, bezelZ), light)
	end
	for _, side in { -1, 1 } do
		bar("Bezel", Vector3.new(BEZEL, height, 1.4), side * (SCREEN_W + BEZEL) / 2, PLINTH_HEIGHT + height / 2)
		-- A thin deep line inside it, along the screen's edge.
		newPart(
			model,
			"BezelLine",
			Vector3.new(0.25, height - BEZEL * 2, 1.5),
			frame * CFrame.new(side * (SCREEN_W / 2 + 0.12), PLINTH_HEIGHT + height / 2, bezelZ),
			deep
		)
	end
	bar("Bezel", Vector3.new(outer, BEZEL, 1.4), 0, SCREEN_TOP + BEZEL / 2)
	bar("Bezel", Vector3.new(SCREEN_W, 0.6, 1.2), 0, SCREEN_BOTTOM - 0.3)
	bar("Bezel", Vector3.new(SCREEN_W, BEZEL, 1.4), 0, PLINTH_HEIGHT + BEZEL / 2)

	-- A glowing gem at each corner.
	for _, side in { -1, 1 } do
		for _, y in { PLINTH_HEIGHT + BEZEL / 2, SCREEN_TOP + BEZEL / 2 } do
			glowPart(
				model,
				"Gem",
				Vector3.new(1.5, 1.5, 0.9),
				frame * CFrame.new(side * (SCREEN_W + BEZEL) / 2, y, bezelZ - 0.6) * CFrame.Angles(0, 0, math.rad(45)),
				deep
			)
		end
	end

	-- Marquee bulbs all round the bezel, numbered in order round it so they can chase.
	local bulbZ = bezelZ - 0.75
	local index = 0
	local function bulb(x: number, y: number)
		index += 1
		local piece = glowPart(
			model,
			"Bulb",
			Vector3.one * BULB_SIZE,
			frame * CFrame.new(x, y, bulbZ),
			if index % 2 == 0 then light else Color3.fromRGB(255, 246, 214)
		)
		piece.Shape = Enum.PartType.Ball
		piece:SetAttribute("Bulb", index)
	end
	local sideX = (SCREEN_W + BEZEL) / 2
	local low, high = PLINTH_HEIGHT + BEZEL + 1.2, SCREEN_TOP - 1
	local count = math.floor((high - low) / BULB_STEP)
	-- Up the left side, across the top, down the right side.
	for step = 0, count do
		bulb(-sideX, low + (high - low) * step / count)
	end
	local across = math.floor((SCREEN_W - 2) / BULB_STEP)
	for step = 0, across do
		bulb(-SCREEN_W / 2 + 1 + (SCREEN_W - 2) * step / across, SCREEN_TOP + BEZEL / 2)
	end
	for step = count, 0, -1 do
		bulb(sideX, low + (high - low) * step / count)
	end
	model:SetAttribute("Bulbs", index)

	-- A cornice along the top, deep with a gold edge, that the egg stands on.
	newPart(
		model,
		"Cornice",
		Vector3.new(outer + 2, 1.2, 3.4),
		frame * CFrame.new(0, CABINET_TOP + 0.6 + 0.3, 0.4),
		deep
	)
	newPart(
		model,
		"GoldEdge",
		Vector3.new(outer + 2.2, 0.35, 0.35),
		frame * CFrame.new(0, CABINET_TOP + 0.6 + 0.9, 0.4 - 1.7),
		GOLD
	)
end

-- A pillar beside the cabinet: blocks in bands of white and the board's colour, a glowing lamp on top.
local function buildPillar(model: Model, frame: CFrame, side: number, info: Leaderboards.Board)
	local x = side * PILLAR_X
	local band = 3
	local bands = math.floor((CABINET_TOP - PLINTH_HEIGHT) / band)
	for step = 0, bands - 1 do
		local even = step % 2 == 0
		newPart(
			model,
			"Pillar",
			Vector3.new(if even then 3.2 else 2.8, band, if even then 3.2 else 2.8),
			frame * CFrame.new(x, PLINTH_HEIGHT + band * (step + 0.5), 0.6),
			if even then RIM else rgb(info.deep)
		)
	end
	local top = PLINTH_HEIGHT + band * bands
	newPart(model, "PillarCap", Vector3.new(3.8, 1, 3.8), frame * CFrame.new(x, top + 0.5, 0.6), GOLD)
	local lamp = glowPart(
		model,
		"Lamp",
		Vector3.new(2.3, 2.3, 2.3),
		frame * CFrame.new(x, top + 2.4, 0.6) * CFrame.Angles(math.rad(35), math.rad(45), 0),
		rgb(info.light)
	)
	local light = Instance.new("PointLight")
	light.Color = rgb(info.light)
	light.Range = 16
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = lamp
end

-- The emblem on the egg's front, built from blocks: a lightning bolt, a paw, or a coin.
local function buildEmblem(model: Model, at: CFrame, info: Leaderboards.Board)
	local light, deep = rgb(info.light), rgb(info.deep)
	if info.emblem == "Bolt" then
		for _, piece in
			{
				{ Vector3.new(1.5, 3.8, 0.7), CFrame.new(0.8, 1.45, 0) * CFrame.Angles(0, 0, math.rad(-25)) },
				{ Vector3.new(3.4, 1.2, 0.7), CFrame.new(0, 0, 0) },
				{ Vector3.new(1.5, 3.8, 0.7), CFrame.new(-0.8, -1.45, 0) * CFrame.Angles(0, 0, math.rad(-25)) },
			}
		do
			glowPart(model, "Emblem", piece[1], at * piece[2], light)
		end
	elseif info.emblem == "Paw" then
		newPart(model, "Emblem", Vector3.new(3.1, 2.4, 0.7), at * CFrame.new(0, -0.9, 0), deep)
		for index, toe in { { -1.8, 0.7 }, { -0.65, 1.7 }, { 0.65, 1.7 }, { 1.8, 0.7 } } do
			newPart(model, "Toe" .. index, Vector3.new(1.1, 1.3, 0.7), at * CFrame.new(toe[1], toe[2], 0), deep)
		end
	else
		local coin = newPart(model, "Emblem", Vector3.new(0.7, 4.4, 4.4), at * CFrame.Angles(0, math.rad(90), 0), GOLD)
		coin.Shape = Enum.PartType.Cylinder
		local inner =
			newPart(model, "EmblemInner", Vector3.new(0.8, 3.3, 3.3), at * CFrame.Angles(0, math.rad(90), 0), GOLD_DEEP)
		inner.Shape = Enum.PartType.Cylinder
		local sign = newPart(model, "Sign", Vector3.new(2.6, 2.6, 0.1), at * CFrame.new(0, 0, -0.45), WHITE)
		sign.Transparency = 1
		sign.CanCollide = false
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = sign
		label(gui, {
			name = "Dollar",
			text = "$",
			font = Enum.Font.LuckiestGuy,
			size = 84,
			color = Color3.fromRGB(255, 250, 220),
			stroke = 4,
			box = UDim2.fromScale(1, 1),
		})
	end
end

-- The egg on top of the board: a blocky egg of stacked slabs, a band of the board's colour round its middle, and the
-- emblem on its front.
local function buildCrest(model: Model, frame: CFrame, info: Leaderboards.Board)
	local base = CABINET_TOP + 1.5
	local widths = { 5.4, 7.6, 9, 9.6, 9.6, 9.2, 8.4, 7, 5.2, 3.2 }
	local slab = 1.3
	for index, width in widths do
		local banded = index == 4 or index == 5
		newPart(
			model,
			"Crest",
			Vector3.new(width, slab, math.min(width, 4.8)),
			frame * CFrame.new(0, base + slab * (index - 0.5), 0.4),
			if banded then rgb(info.light) else SHELL
		)
	end
	buildEmblem(model, frame * CFrame.new(0, base + slab * 5, -2.1), info)
end

-- Builds board `index` (1 = the first, Config/Leaderboards.active) in `parent`.
function LeaderboardModels.build(parent: Instance, index: number, info: Leaderboards.Board): Built
	local model = Instance.new("Model")
	model.Name = info.id
	model:SetAttribute("Leaderboard", info.id)

	local spot = HubLayout.leaderboardSpot(index)
	local ground = Vector3.new(spot.x, Runway.groundY(spot.x, spot.z), spot.z)
	-- Facing -z, into the hub: the front of every part is towards the plaza.
	local frame = CFrame.lookAt(ground, ground + Vector3.new(0, 0, -1))

	buildPlinth(model, frame)
	buildCabinet(model, frame, info)
	local screen = newPart(
		model,
		"Screen",
		Vector3.new(SCREEN_W, SCREEN_H, 0.4),
		frame * CFrame.new(0, SCREEN_BOTTOM + SCREEN_H / 2, FACE_Z + 0.2),
		BODY_BOTTOM
	)
	model.PrimaryPart = screen
	local strip = newPart(
		model,
		"YouStrip",
		Vector3.new(SCREEN_W, STRIP_H, 0.4),
		frame * CFrame.new(0, STRIP_BOTTOM + STRIP_H / 2, FACE_Z + 0.2),
		INK
	)
	strip:SetAttribute("Leaderboard", info.id)
	for _, side in { -1, 1 } do
		buildPillar(model, frame, side, info)
	end
	buildCrest(model, frame, info)
	local rows, empty = buildDisplay(screen, info)

	pcall(function()
		-- Always loaded on every device, like the rest of the hub.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	model.Parent = parent
	return { model = model, screen = screen, strip = strip, rows = rows, empty = empty }
end

return LeaderboardModels
