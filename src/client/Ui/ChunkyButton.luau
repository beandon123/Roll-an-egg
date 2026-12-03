-- The game's chunky buttons, drawn after the owner's reference screenshots (29 Nov 2026; the colours, edges and shapes
-- were measured off them): an edge (black, or dark green for Open), a thin line just inside it, a face fading from
-- top to bottom with a faint grid of little squares on it, a band along its foot, and big white lettering outlined in
-- black over a soft dark halo. The Pets and Growing Eggs panels use them, and so do the HUD's tabs (Shop, Index and
-- Settings on the left; Eggs, Pets and Ride on the right).

local UiState = require(script.Parent.UiState)
local Theme = require(script.Parent.Theme)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local ChunkyButton = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- A button's look: its outer `edge`, a thin `line` just inside it, a `face` fading from top to bottom ({ place,
-- colour } pairs), and a `foot` band along the bottom, under the line.
export type Style = { edge: Color3, line: Color3, foot: Color3, face: { { number | Color3 } } }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

ChunkyButton.STYLES = {
	-- Unequip: rose red with a pale pink line and a deep magenta foot.
	Red = {
		edge = BLACK,
		line = rgb(250, 208, 218),
		foot = rgb(149, 33, 78),
		face = { { 0, rgb(222, 70, 85) }, { 1, rgb(207, 62, 95) } },
	},
	-- Equip and Equip Best: yellow-green to green with a pale green line.
	Green = {
		edge = BLACK,
		line = rgb(211, 255, 198),
		foot = rgb(211, 255, 198),
		face = { { 0, rgb(172, 254, 0) }, { 1, rgb(36, 216, 0) } },
	},
	-- Open: bright lime with a pale green line, edged in dark green.
	Lime = {
		edge = rgb(11, 72, 0),
		line = rgb(189, 254, 179),
		foot = rgb(189, 254, 179),
		face = { { 0, rgb(88, 255, 0) }, { 1, rgb(41, 255, 0) } },
	},
	-- Grow All and Skip: lemon yellow to orange, with a dark gold line.
	Gold = {
		edge = BLACK,
		line = rgb(131, 111, 0),
		foot = rgb(131, 111, 0),
		face = {
			{ 0, rgb(254, 245, 1) },
			{ 0.3, rgb(253, 224, 6) },
			{ 0.7, rgb(251, 166, 5) },
			{ 1, rgb(255, 139, 1) },
		},
	},
	-- Equip Best with no pets to equip.
	Grey = {
		edge = BLACK,
		line = rgb(214, 214, 222),
		foot = rgb(214, 214, 222),
		face = { { 0, rgb(170, 170, 182) }, { 1, rgb(112, 112, 126) } },
	},
	-- "Put one down" (picks an egg up from the Roblox inventory).
	Sky = {
		edge = BLACK,
		line = rgb(206, 236, 255),
		foot = rgb(206, 236, 255),
		face = { { 0, rgb(96, 196, 255) }, { 1, rgb(36, 120, 240) } },
	},
}

-- A style in any colours, made the way the reference's are: the face fading from `light` to `deep`, a pale line of
-- `light` just inside the black edge, and a darker band of `deep` along the foot.
function ChunkyButton.styleFor(light: Color3, deep: Color3): Style
	return {
		edge = BLACK,
		line = light:Lerp(WHITE, 0.6),
		foot = deep:Lerp(BLACK, 0.35),
		face = { { 0, light }, { 1, deep } },
	}
end

-- Lettering outlined in black: `Stroke` is the outline's thickness. `Colors` paints the letters with a gradient.
-- `MaxTextSize` shrinks the lettering to fit, up to that size.
function ChunkyButton.text(scope, props)
	return scope:New("TextLabel")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		AutomaticSize = props.AutomaticSize,
		BackgroundTransparency = 1,
		Font = props.Font or Theme.FONT,
		Text = props.Text,
		RichText = props.RichText,
		TextColor3 = if props.Colors then WHITE else (props.Color or WHITE),
		TextSize = props.TextSize or 14,
		TextScaled = props.MaxTextSize ~= nil,
		TextXAlignment = props.XAlignment or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = props.ZIndex,
		Visible = props.Visible,
		[Children] = {
			scope:New("UIStroke")({ Color = BLACK, Thickness = props.Stroke or 1.5 }),
			if props.Colors then scope:New("UIGradient")({ Color = props.Colors }) else nil,
			if props.MaxTextSize then scope:New("UITextSizeConstraint")({ MaxTextSize = props.MaxTextSize }) else nil,
		},
	})
end
local text = ChunkyButton.text

-- The faint grid of little raised squares on the reference's buttons and bars: thin dark lines `step` pixels apart
-- over a frame `size` pixels big.
function ChunkyButton.studs(scope, size: Vector2, step: number, transparency: number)
	local lines = {}
	for x = step, size.X - 2, step do
		table.insert(
			lines,
			scope:New("Frame")({
				Name = "Stud",
				Position = UDim2.fromOffset(x, 0),
				Size = UDim2.new(0, 1, 1, 0),
				BackgroundColor3 = BLACK,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
			})
		)
	end
	for y = step, size.Y - 2, step do
		table.insert(
			lines,
			scope:New("Frame")({
				Name = "Stud",
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = BLACK,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
			})
		)
	end
	return scope:New("Frame")({
		Name = "Studs",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = lines,
	})
end

-- A gradient from a style's `face` pairs.
local function faceColors(style: Style): ColorSequence
	local keys = {}
	for _, pair in style.face do
		table.insert(keys, ColorSequenceKeypoint.new(pair[1] :: number, pair[2] :: Color3))
	end
	return ColorSequence.new(keys)
end

-- Big white lettering outlined in black, over a soft dark halo, like the reference's button lettering: the halo is a
-- see-through copy behind it with a wider outline (its `Shadow`). `MaxTextSize` shrinks it to fit, up to that size.
function ChunkyButton.boldText(scope, props)
	local layer = props.ZIndex or 1
	local stroke = props.Stroke or 3
	return {
		scope:New("TextLabel")({
			Name = "Shadow",
			AnchorPoint = props.AnchorPoint,
			Position = props.Position or UDim2.fromScale(0, 0),
			Size = props.Size or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Theme.FONT,
			Text = props.Text,
			RichText = props.RichText,
			TextColor3 = BLACK,
			TextTransparency = 0.6,
			TextSize = props.TextSize,
			TextScaled = props.MaxTextSize ~= nil,
			TextXAlignment = props.XAlignment or Enum.TextXAlignment.Center,
			ZIndex = layer,
			Visible = props.Visible,
			[Children] = {
				scope:New("UIStroke")({ Color = BLACK, Thickness = stroke + 3, Transparency = 0.6 }),
				if props.MaxTextSize
					then scope:New("UITextSizeConstraint")({ MaxTextSize = props.MaxTextSize })
					else nil,
			},
		}),
		text(scope, {
			Name = props.Name or "Label",
			AnchorPoint = props.AnchorPoint,
			Position = props.Position,
			Size = props.Size or UDim2.fromScale(1, 1),
			Text = props.Text,
			RichText = props.RichText,
			TextSize = props.TextSize,
			MaxTextSize = props.MaxTextSize,
			Stroke = stroke,
			XAlignment = props.XAlignment or Enum.TextXAlignment.Center,
			ZIndex = layer + 1,
			Visible = props.Visible,
		}),
	}
end

-- A chunky button. Its face is a frame of its own (`Face`), because a gradient on the button itself would tint its
-- lettering too; its lettering is its `Label` (with a `Shadow` behind it). Props:
--     Style        a STYLES entry or ChunkyButton.styleFor(...), or state holding one
--     Text         the lettering (or state), RichText, TextSize, MaxTextSize (shrink to fit), Stroke
--     LabelPosition, LabelSize, LabelAnchor, XAlignment
--                  where the lettering goes (all of the button, centred, if left out)
--     Content      more things drawn on the face (a picture, a badge): they go in `Face`, so give them a ZIndex above
--                  the button's
--     Radius       how round its corners are, in pixels (3 if left out)
--     Size         in pixels; Name, LayoutOrder, AnchorPoint, Position, Visible, ZIndex and Activated as usual
function ChunkyButton.button(scope, props)
	local layer = props.ZIndex or 1
	local style = scope:Computed(function(use)
		return use(props.Style) :: Style
	end)
	local pixels = Vector2.new(props.Size.X.Offset, props.Size.Y.Offset)
	-- A little squash when pressed.
	local squash = scope:Value(1)
	return scope:New("TextButton")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = layer,
		Visible = props.Visible,
		[OnEvent("Activated")] = function()
			squash:set(0.92)
			task.delay(0.08, function()
				squash:set(1)
			end)
			if props.Activated then
				props.Activated()
			end
		end,
		[Children] = {
			scope:New("UIScale")({ Scale = scope:Spring(squash, 45, 0.55) }),
			scope:New("Frame")({
				Name = "Face",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = scope:Computed(function(use)
					return use(style).line
				end),
				ZIndex = layer,
				[Children] = {
					scope:New("UICorner")({ CornerRadius = UDim.new(0, props.Radius or 3) }),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = scope:Computed(function(use)
							return use(style).edge
						end),
						Thickness = 3,
					}),
					scope:New("Frame")({
						Name = "Fill",
						Position = UDim2.fromOffset(2, 2),
						Size = UDim2.new(1, -4, 1, -4),
						BackgroundColor3 = WHITE,
						BorderSizePixel = 0,
						ZIndex = layer,
						[Children] = {
							scope:New("UICorner")({ CornerRadius = UDim.new(0, math.max(0, (props.Radius or 3) - 2)) }),
							scope:New("UIGradient")({
								Color = scope:Computed(function(use)
									return faceColors(use(style))
								end),
								Rotation = 90,
							}),
							ChunkyButton.studs(scope, pixels - Vector2.new(4, 4), 9, 0.93),
						},
					}),
					scope:New("Frame")({
						Name = "Foot",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, math.max(2, (props.Radius or 3) - 1), 1, 0),
						Size = UDim2.new(1, -2 * math.max(2, (props.Radius or 3) - 1), 0, 2),
						BackgroundColor3 = scope:Computed(function(use)
							return use(style).foot
						end),
						BorderSizePixel = 0,
						ZIndex = layer,
					}),
					props.Content,
				},
			}),
			ChunkyButton.boldText(scope, {
				AnchorPoint = props.LabelAnchor,
				Position = props.LabelPosition,
				Size = props.LabelSize,
				Text = props.Text,
				RichText = props.RichText,
				TextSize = props.TextSize or 24,
				MaxTextSize = props.MaxTextSize,
				Stroke = props.Stroke,
				XAlignment = props.XAlignment,
				ZIndex = layer + 1,
			}),
		},
	})
end

return ChunkyButton
