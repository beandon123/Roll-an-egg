-- The frame of the menus drawn after the owner's 29 Nov 2026 references (the Sell stall, the fuse machine, the Index):
-- a dark outer frame outlined in near-black; across its top a bright title bar in the menu's own colour (green for
-- selling, magenta for fusing, sky blue for the Index) covered in faint raised squares, with the title in big white
-- letters outlined in black and a square red "X" in a pale frame at its right end; under it a dark body of raised
-- squares. Also the flat bright buttons and the dark card skin those menus share.

local Theme = require(script.Parent.Theme)
local TrailCards = require(script.Parent.TrailCards)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local StudPanel = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Outlines: near-black, like the reference's.
StudPanel.EDGE = rgb(18, 18, 22)
StudPanel.FONT = Theme.FONT
StudPanel.BLACK_FONT = Enum.Font.GothamBlack

-- Bright faces for buttons and bars: { light top, deep bottom }.
StudPanel.GREEN = { rgb(150, 242, 60), rgb(64, 196, 24) }
StudPanel.GREY = { rgb(246, 246, 248), rgb(186, 188, 196) }
StudPanel.RED = { rgb(236, 82, 96), rgb(196, 40, 60) }
StudPanel.MAGENTA = { rgb(222, 96, 250), rgb(166, 42, 222) }
StudPanel.SKY = { rgb(126, 210, 250), rgb(58, 156, 230) }
StudPanel.GOLD = { rgb(255, 222, 70), rgb(255, 160, 30) }

-- Each menu's colours: its title bar, and its body and cards.
StudPanel.Looks = {
	Sell = {
		bar = StudPanel.GREEN,
		frame = rgb(46, 46, 50),
		body = rgb(40, 40, 44),
		card = rgb(58, 58, 62),
		cardEdge = rgb(196, 196, 204),
	},
	Fuse = {
		bar = StudPanel.MAGENTA,
		frame = rgb(46, 46, 58),
		body = rgb(60, 63, 92),
		card = rgb(40, 42, 62),
		cardEdge = rgb(20, 20, 30),
	},
	Index = {
		bar = StudPanel.SKY,
		frame = rgb(44, 48, 60),
		body = rgb(50, 54, 70),
		card = rgb(64, 68, 86),
		cardEdge = rgb(20, 22, 30),
	},
}

-- Faint raised squares over a frame up to `size` pixels big (Ui/TrailCards' pattern).
function StudPanel.studs(scope, size: Vector2, strength: number?)
	local amount = strength or 1
	return TrailCards.grid(scope, size, 1 - 0.28 * amount, 1 - 0.07 * amount, 20)
end

-- The square red "X" in a pale frame that closes a menu.
function StudPanel.closeButton(scope, onClose: () -> (), size: number?)
	local side = size or 54
	return scope:New("TextButton")({
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(side, side),
		AutoButtonColor = false,
		BackgroundColor3 = rgb(236, 230, 236),
		Text = "",
		ZIndex = 3,
		[OnEvent("Activated")] = onClose,
		[Children] = {
			Widgets.corner(scope, 4),
			Widgets.border(scope, 3, StudPanel.EDGE),
			scope:New("Frame")({
				Name = "Red",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -10, 1, -10),
				BackgroundColor3 = Theme.WHITE,
				ZIndex = 3,
				[Children] = {
					Widgets.corner(scope, 3),
					Widgets.gradient(scope, StudPanel.RED[1], StudPanel.RED[2]),
					Widgets.border(scope, 2, rgb(110, 16, 30)),
					Widgets.text(scope, {
						Name = "X",
						Font = StudPanel.BLACK_FONT,
						Text = "X",
						TextColor3 = Theme.WHITE,
						TextSize = math.floor(side * 0.6),
						ZIndex = 3,
						Stroke = 3,
						StrokeColor = StudPanel.EDGE,
					}),
				},
			}),
		},
	})
end

-- A flat bright button like the reference's: a face fading from its light colour to its deep one, a lighter band
-- across its top, a near-black outline, and white lettering outlined in black. props: Name, Size, Position,
-- AnchorPoint, LayoutOrder, Visible, ZIndex, Colors ({ light, deep }, or state), Text, TextSize, TextColor3, Stroke,
-- Font, Content (children instead of Text), OnActivated.
function StudPanel.button(scope, props)
	local colors = props.Colors or StudPanel.GREEN
	return scope:New("TextButton")({
		Name = props.Name,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		AutoButtonColor = false,
		BackgroundColor3 = Theme.WHITE,
		Text = "",
		[OnEvent("Activated")] = function()
			if props.OnActivated then
				props.OnActivated()
			end
		end,
		[Children] = {
			Widgets.corner(scope, props.Radius or 6),
			scope:New("UIGradient")({
				Color = scope:Computed(function(use)
					local pair = use(colors)
					return ColorSequence.new(pair[1], pair[2])
				end),
				Rotation = 90,
			}),
			Widgets.border(scope, props.Edge or 3, StudPanel.EDGE),
			scope:New("Frame")({
				Name = "Shine",
				Position = UDim2.fromOffset(4, 3),
				Size = UDim2.new(1, -8, 0.36, 0),
				BackgroundColor3 = Theme.WHITE,
				BackgroundTransparency = 0.7,
				BorderSizePixel = 0,
				ZIndex = props.ZIndex,
				[Children] = { Widgets.corner(scope, 4) },
			}),
			props.Content or Widgets.text(scope, {
				Name = "Label",
				Font = props.Font or StudPanel.FONT,
				Text = props.Text,
				TextColor3 = props.TextColor3 or Theme.WHITE,
				TextSize = props.TextSize or 26,
				TextScaled = props.TextScaled,
				MaxTextSize = props.TextSize,
				ZIndex = props.ZIndex,
				Stroke = if props.Stroke == 0 then nil else props.Stroke or 2.5,
				StrokeColor = StudPanel.EDGE,
			}),
		},
	})
end

-- A dark card with faint squares and a light outline (`Edge`, may be state), for one pet or egg. props: Name, Size,
-- Position, LayoutOrder, Visible, Color, Edge, EdgeThickness, Children.
function StudPanel.card(scope, props)
	return scope:New("Frame")({
		Name = props.Name,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		BackgroundColor3 = props.Color,
		ClipsDescendants = false,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = props.Edge,
				Thickness = props.EdgeThickness or 3,
			}),
			props.Children,
		},
	})
end

-- A menu. props: Name, Title (text or state), Icon (an emoji in front of the title), Look (StudPanel.Looks entry),
-- Width, Height, Visible (state), OnClose, BarExtra (more children for the title bar, such as "CLAIM ALL"),
-- Body (children of the body, which starts under the title bar), BarHeight.
function StudPanel.frame(scope, props)
	local look = props.Look
	local open = props.Visible
	local barHeight = props.BarHeight or 70
	local scale = scope:Spring(
		scope:Computed(function(use)
			return if use(open) then 1 else 0.8
		end),
		32,
		0.7
	)
	local width, height = props.Width, props.Height
	return scope:New("Frame")({
		Name = props.Name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.Position or UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(0.94, 0, 0, height),
		Visible = open,
		BackgroundColor3 = look.frame,
		ZIndex = 20,
		[Children] = {
			scope:New("UIScale")({ Scale = scale }),
			scope:New("UISizeConstraint")({ MaxSize = Vector2.new(width, height) }),
			Widgets.corner(scope, 6),
			Widgets.border(scope, 4, StudPanel.EDGE),

			scope:New("Frame")({
				Name = "TitleBar",
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.new(1, -20, 0, barHeight),
				BackgroundColor3 = Theme.WHITE,
				ClipsDescendants = true,
				ZIndex = 2,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.gradient(scope, look.bar[1], look.bar[2]),
					Widgets.border(scope, 3, StudPanel.EDGE),
					StudPanel.studs(scope, Vector2.new(width, barHeight), 0.7),
					-- Two soft light stripes slanting across its right half, like the reference's shine.
					scope:New("Frame")({
						Name = "Shine",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.66, 0.5),
						Size = UDim2.new(0, 34, 2, 0),
						Rotation = 24,
						BackgroundColor3 = Theme.WHITE,
						BackgroundTransparency = 0.78,
						BorderSizePixel = 0,
						ZIndex = 2,
					}),
					scope:New("Frame")({
						Name = "Shine2",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0.66, 42, 0.5, 0),
						Size = UDim2.new(0, 14, 2, 0),
						Rotation = 24,
						BackgroundColor3 = Theme.WHITE,
						BackgroundTransparency = 0.78,
						BorderSizePixel = 0,
						ZIndex = 2,
					}),
					if props.Icon
						then Widgets.text(scope, {
							Name = "Icon",
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.new(0, 14, 0.5, 0),
							Size = UDim2.fromOffset(barHeight - 6, barHeight - 6),
							Text = props.Icon,
							TextSize = math.floor(barHeight * 0.68),
							ZIndex = 3,
						})
						else nil,
					Widgets.text(scope, {
						Name = "Title",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, if props.Icon then barHeight + 18 else 22, 0.5, 0),
						Size = UDim2.new(0.7, 0, 1, -8),
						Font = StudPanel.FONT,
						Text = props.Title,
						TextColor3 = Theme.WHITE,
						TextSize = math.floor(barHeight * 0.7),
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 3,
						Stroke = 4,
						StrokeColor = StudPanel.EDGE,
					}),
					StudPanel.closeButton(scope, props.OnClose, barHeight - 14),
					props.BarExtra,
				},
			}),

			scope:New("Frame")({
				Name = "Body",
				Position = UDim2.fromOffset(10, barHeight + 20),
				Size = UDim2.new(1, -20, 1, -(barHeight + 30)),
				BackgroundColor3 = look.body,
				ClipsDescendants = true,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.border(scope, 3, StudPanel.EDGE),
					StudPanel.studs(scope, Vector2.new(width, height), 0.8),
					props.Body,
				},
			}),
		},
	})
end

return StudPanel
