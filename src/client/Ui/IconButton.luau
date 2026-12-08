-- The HUD's tab buttons, after the owner's references (30 Nov 2026), drawn with frames in code:
--
-- * `bar` (Shop, Index and Settings, down the left edge): a wide, brightly coloured bar with rounded corners and a
--   thick near-black outline, a thin light line just inside the outline, and a lattice of fine light lines making
--   diamonds across it; its cartoon picture (Ui/HudIcons) on its left and its name in big white letters outlined in
--   black, with a dark copy a little lower.
-- * `tile` (Eggs, Pets and Ride, down the right edge): a square tile of the same make in warm wood brown, with
--   darker lines crossing it like the braces on a crate, and its picture in the middle. Only the Ride tile has its
--   name on it, across its bottom edge.
--
-- * `smallBar` (Plot, at the top of the screen, 4 Dec 2026): a bar like those, smaller.
--
-- Both show a red round with a white count on their top right corner while there is something new, grow a little
-- under the mouse and squash when pressed, and their picture sways gently, each a little out of step with the others.
--
-- A button's parts: `Edge` (the outline), `Fill` (the colour), `Pattern` (the lines, clipped to the fill), `Rim` (the
-- light line inside the outline), `Face` (the picture), `Label` and `Shadow` (its name, and the dark copy behind it;
-- a tile has them only if it is given a name) and `Badge` (whose number is its `Count`).

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local IconButton = {}

-- A bar's size in pixels, and a tile's (it is square).
IconButton.BAR_WIDTH = 216
IconButton.BAR_HEIGHT = 66
IconButton.TILE = 84
-- A small bar's size in pixels.
IconButton.SMALL_BAR_WIDTH = 132
IconButton.SMALL_BAR_HEIGHT = 46
-- The gap between buttons, one above the next.
IconButton.GAP = 10

local WHITE = Color3.new(1, 1, 1)
-- The outlines and the lettering's outline and shadow: near-black with a little blue in it.
local EDGE = Color3.fromRGB(24, 22, 36)
local EDGE_WIDTH = 4
local CORNER = 12
local BADGE = Color3.fromRGB(236, 40, 56)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- A bar's or tile's colours: its top and bottom (`light`, `deep`), the line inside its outline, and its pattern's
-- lines (how see-through they are, and how thick in pixels).
export type Colors = {
	light: Color3,
	deep: Color3,
	rim: Color3,
	lines: Color3,
	linesTransparency: number,
}

local function barColors(light: Color3, deep: Color3): Colors
	return {
		light = light,
		deep = deep,
		rim = light:Lerp(WHITE, 0.55),
		lines = WHITE,
		linesTransparency = 0.72,
	}
end

IconButton.Colors = {
	Lime = barColors(rgb(178, 238, 46), rgb(104, 194, 20)),
	Sky = barColors(rgb(72, 222, 255), rgb(16, 166, 236)),
	Purple = barColors(rgb(198, 136, 255), rgb(138, 76, 236)),
	Orange = barColors(rgb(255, 190, 70), rgb(240, 116, 24)),
	-- The reward tiles at the top right (Ui/RewardPanels): gold (Daily), pink (Gifts) and violet (Spin).
	Gold = barColors(rgb(255, 226, 80), rgb(246, 160, 20)),
	Pink = barColors(rgb(255, 140, 190), rgb(232, 60, 130)),
	Violet = barColors(rgb(186, 130, 255), rgb(120, 60, 236)),
	-- The tiles' wood: tan, with darker brown braces.
	Wood = {
		light = rgb(216, 150, 100),
		deep = rgb(176, 106, 66),
		rim = rgb(240, 194, 140),
		lines = rgb(120, 66, 36),
		linesTransparency = 0.45,
	},
}

-- How far the picture sways (degrees), and how fast (radians a second).
local SWAY = 3
local SWAY_SPEED = 1.4

-- A rounded frame `inset` pixels inside the button, in `color` (or see-through when nil).
local function layer(scope, name: string, inset: number, color: Color3?, zIndex: number, children: { any }?)
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
		BackgroundColor3 = color or WHITE,
		BackgroundTransparency = if color then 0 else 1,
		BorderSizePixel = 0,
		ZIndex = zIndex,
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, math.max(CORNER - inset, 2)) }),
			children,
		},
	})
end

-- Lines crossing a `width` by `height` pixel area both ways at `angle` degrees from flat, `gap` pixels apart along
-- its middle, so they make diamonds. `offset` slides them sideways. The area clips them (it is never turned, so its
-- clipping works).
local function lattice(scope, colors: Colors, width: number, height: number, angle: number, gap: number, offset: number)
	local lines = {}
	local slope = math.tan(math.rad(angle))
	-- How far a line runs sideways while crossing the area from top to bottom.
	local across = height / slope
	local length = height / math.sin(math.rad(angle)) + 4
	local x = offset - math.ceil((across / 2 + offset) / gap) * gap
	while x <= width + across / 2 do
		for _, direction in { 1, -1 } do
			table.insert(
				lines,
				scope:New("Frame")({
					Name = "Line",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(x, height / 2),
					Size = UDim2.fromOffset(length, 2),
					Rotation = direction * angle,
					BackgroundColor3 = colors.lines,
					BackgroundTransparency = colors.linesTransparency,
					BorderSizePixel = 0,
				})
			)
		end
		x += gap
	end
	return lines
end

-- The button's body, back to front: outline, colour, pattern, the light line inside the outline.
local function body(scope, colors: Colors, width: number, height: number, angle: number, gap: number, offset: number)
	local patternInset = EDGE_WIDTH + 2
	return {
		layer(scope, "Edge", 0, EDGE, 1),
		layer(scope, "Fill", EDGE_WIDTH, WHITE, 2, {
			scope:New("UIGradient")({
				Color = ColorSequence.new(colors.light, colors.deep),
				Rotation = 90,
			}),
		}),
		scope:New("Frame")({
			Name = "Pattern",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -patternInset * 2, 1, -patternInset * 2),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 3,
			[Children] = lattice(
				scope,
				colors,
				width - patternInset * 2,
				height - patternInset * 2,
				angle,
				gap,
				offset
			),
		}),
		layer(scope, "Rim", EDGE_WIDTH + 2, nil, 4, {
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = colors.rim,
				Thickness = 2,
				Transparency = 0.15,
			}),
		}),
	}
end

-- Its name in white outlined in near-black, over a near-black copy a little lower (`Shadow`). Props: Text and TextSize
-- (either may be state), MaxTextSize (shrinks the text to fit, no bigger than that), Position, Size, AnchorPoint,
-- XAlignment.
local function lettering(scope, props)
	local function copy(name: string, color: Color3, drop: number, zIndex: number)
		local position: UDim2 = props.Position
		return scope:New("TextLabel")({
			Name = name,
			AnchorPoint = props.AnchorPoint,
			Position = position + UDim2.fromOffset(0, drop),
			Size = props.Size,
			BackgroundTransparency = 1,
			Font = Theme.FONT,
			Text = props.Text,
			TextColor3 = color,
			TextSize = props.TextSize or 28,
			TextScaled = props.MaxTextSize ~= nil,
			TextXAlignment = props.XAlignment or Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = zIndex,
			[Children] = {
				scope:New("UIStroke")({ Color = EDGE, Thickness = 3 }),
				if props.MaxTextSize
					then scope:New("UITextSizeConstraint")({ MaxTextSize = props.MaxTextSize })
					else nil,
			},
		})
	end
	return {
		copy("Shadow", EDGE, 3, 6),
		copy("Label", WHITE, 0, 7),
	}
end

-- A red round on the button's top right corner with a white number, while `count` is above 0: a white ring round it
-- and a near-black edge round that.
local function badge(scope, count)
	local function round(name: string, size: number, color: Color3, children: { any }?)
		return scope:New("Frame")({
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			[Children] = {
				scope:New("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
				children,
			},
		})
	end
	return scope:New("Frame")({
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = EDGE,
		BorderSizePixel = 0,
		ZIndex = 8,
		Visible = scope:Computed(function(use)
			return use(count) > 0
		end),
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			round("Ring", 29, WHITE, {
				round("Dot", 22, BADGE, {
					scope:New("UIGradient")({
						Color = ColorSequence.new(WHITE, rgb(200, 200, 200)),
						Rotation = 90,
					}),
				}),
			}),
			scope:New("TextLabel")({
				Name = "Count",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Font = Theme.FONT,
				Text = scope:Computed(function(use)
					local value = use(count)
					return if value > 99 then "99+" else tostring(value)
				end),
				TextColor3 = WHITE,
				TextScaled = true,
				[Children] = {
					scope:New("UIStroke")({ Color = EDGE, Thickness = 2 }),
					scope:New("UITextSizeConstraint")({ MaxTextSize = 18 }),
					scope:New("UIPadding")({
						PaddingLeft = UDim.new(0, 6),
						PaddingRight = UDim.new(0, 6),
						PaddingTop = UDim.new(0, 6),
						PaddingBottom = UDim.new(0, 6),
					}),
				},
			}),
		},
	})
end

-- The picture, swaying gently. `phase` is where in its sway it starts, so buttons do not move together.
local function face(scope, picture, position: UDim2, size: number, phase: number)
	return scope:New("Frame")({
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		Rotation = scope:Computed(function(use)
			return math.sin(use(UiState.hudClock) * SWAY_SPEED + phase) * SWAY
		end),
		BackgroundTransparency = 1,
		ZIndex = 5,
		[Children] = { picture },
	})
end

-- The clickable button round the parts, which grows under the mouse and squashes when pressed.
local function button(scope, props, size: UDim2, parts: { any })
	local hovering = scope:Value(false)
	local squash = scope:Value(1)
	return scope:New("TextButton")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = size,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Visible = props.Visible,
		[OnEvent("MouseEnter")] = function()
			hovering:set(true)
		end,
		[OnEvent("MouseLeave")] = function()
			hovering:set(false)
		end,
		[OnEvent("Activated")] = function()
			squash:set(0.88)
			task.delay(0.09, function()
				squash:set(1)
			end)
			if props.Activated then
				props.Activated()
			end
		end,
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Spring(
					scope:Computed(function(use)
						return use(squash) * (if use(hovering) then 1.06 else 1)
					end),
					40,
					0.5
				),
			}),
			parts,
			if props.Badge then badge(scope, props.Badge) else nil,
		},
	})
end

-- A bar. Props: Name, LayoutOrder, Visible, Colors (from IconButton.Colors), Picture (from Ui/HudIcons), Text (may be
-- state), Badge (state: the count on its corner; none if left out), Phase, Activated.
function IconButton.bar(scope, props)
	local width, height = IconButton.BAR_WIDTH, IconButton.BAR_HEIGHT
	local pictureSize = height - 2
	return button(scope, props, UDim2.fromOffset(width, height), {
		body(scope, props.Colors, width, height, 32, 26, (props.LayoutOrder or 0) * 9),
		face(scope, props.Picture, UDim2.new(0, 10 + pictureSize / 2, 0.5, 0), pictureSize, props.Phase or 0),
		lettering(scope, {
			Text = props.Text,
			MaxTextSize = 38,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, pictureSize + 14, 0.5, -2),
			Size = UDim2.new(1, -(pictureSize + 26), 0, 40),
			XAlignment = Enum.TextXAlignment.Left,
		}),
	})
end

-- A small bar (the Plot button at the top of the screen): the same props as a bar.
function IconButton.smallBar(scope, props)
	local width, height = IconButton.SMALL_BAR_WIDTH, IconButton.SMALL_BAR_HEIGHT
	local pictureSize = height + 4
	return button(scope, props, UDim2.fromOffset(width, height), {
		body(scope, props.Colors, width, height, 32, 20, (props.LayoutOrder or 0) * 9),
		face(scope, props.Picture, UDim2.new(0, 4 + pictureSize / 2, 0.5, -2), pictureSize, props.Phase or 0),
		lettering(scope, {
			Text = props.Text,
			MaxTextSize = 28,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, pictureSize + 4, 0.5, -2),
			Size = UDim2.new(1, -(pictureSize + 12), 0, 30),
			XAlignment = Enum.TextXAlignment.Left,
		}),
	})
end

-- A tile. Props: Name, LayoutOrder, Visible, Picture, Text and TextSize (its name across its bottom edge, either may
-- be state; none if left out), Badge, Phase, Activated, and Colors (wood if left out; the reward tiles at the top
-- right are coloured).
function IconButton.tile(scope, props)
	local size = IconButton.TILE
	-- With a name across its bottom, the picture is a little smaller and higher, so the name does not hide it.
	local named = props.Text ~= nil
	local pictureSize = if named then size - 24 else size - 12
	return button(scope, props, UDim2.fromOffset(size, size), {
		body(scope, props.Colors or IconButton.Colors.Wood, size, size, 45, (size - (EDGE_WIDTH + 2) * 2) / 2, 0),
		face(scope, props.Picture, UDim2.new(0.5, 0, 0.5, if named then -8 else 0), pictureSize, props.Phase or 0),
		if props.Text
			then lettering(scope, {
				Text = props.Text,
				TextSize = props.TextSize,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 1, -6),
				Size = UDim2.new(1, 30, 0, 34),
			})
			else nil,
	})
end

return IconButton
