-- The Welcome Back popup (decided, from the owner's reference): when a player comes back, the screen dims and a card
-- shows what their pets earned while they were away (their first hour away counts; see the server's Logic/Offline).
-- A treasure chest heaped with cash and the amount in big gold letters; "Claim x3" (Robux, its price on a tag) and
-- "Claim!" below. The red close button takes the dollars too, at x1, so nothing is ever lost. OfflineController
-- shows it and does what the buttons ask (UiState.actions).

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")
local Shop = Load.shared("Config", "Shop")
local Tuning = Load.shared("Config", "Tuning")

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local WelcomeBack = {}

local CHEST_BLUE = Color3.fromRGB(70, 120, 235)
local CHEST_BLUE_DEEP = Color3.fromRGB(34, 62, 170)
local GOLD = Color3.fromRGB(255, 214, 72)
local GOLD_DEEP = Color3.fromRGB(226, 140, 24)
local CASH = Color3.fromRGB(112, 214, 96)
local CASH_DEEP = Color3.fromRGB(40, 138, 64)
local Z = 40

-- "25m", "3h 10m", "2d 5h".
local function awayText(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	if whole >= 86400 then
		return `{whole // 86400}d {(whole % 86400) // 3600}h`
	elseif whole >= 3600 then
		return `{whole // 3600}h {(whole % 3600) // 60}m`
	elseif whole >= 60 then
		return `{whole // 60}m`
	end
	return `{math.max(1, whole)}s`
end

-- A piece of a drawing: a frame by its middle, optionally turned, rounded and outlined.
local function piece(scope, props)
	return scope:New("Frame")({
		Name = props.Name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.Position,
		Size = props.Size,
		Rotation = props.Rotation or 0,
		ZIndex = props.ZIndex or Z + 2,
		BackgroundColor3 = if props.Deep then Theme.WHITE else props.Color,
		[Children] = {
			Widgets.corner(scope, props.Radius or 4),
			if props.Deep then Widgets.gradient(scope, props.Color, props.Deep) else nil,
			if props.Outline ~= 0 then Widgets.stroke(scope, props.Outline or 2.5) else nil,
			props.Children,
		},
	})
end

-- A bundle of cash: a green bill with a paler band round its middle.
local function bill(scope, name: string, x: number, y: number, rotation: number, zIndex: number)
	return piece(scope, {
		Name = name,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(36, 20),
		Rotation = rotation,
		Color = CASH,
		Deep = CASH_DEEP,
		Radius = 3,
		Outline = 2,
		ZIndex = zIndex,
		Children = scope:New("Frame")({
			Name = "Band",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, 8, 1, 0),
			BorderSizePixel = 0,
			ZIndex = zIndex,
			BackgroundColor3 = Color3.fromRGB(214, 255, 190),
		}),
	})
end

-- A treasure chest heaped with cash, drawn from frames in a box 180 x 150: the lid thrown back, bills and coins
-- piled in the opening, and the blue chest with gold bands and a lock in front.
local function chest(scope, props)
	local scale = props.Scale or 1
	local z = props.ZIndex or Z + 2
	local children = {
		scope:New("UIScale")({ Scale = scale }),
		-- The lid, thrown back.
		piece(scope, {
			Name = "Lid",
			Position = UDim2.fromOffset(92, 46),
			Size = UDim2.fromOffset(150, 44),
			Rotation = -10,
			Color = CHEST_BLUE,
			Deep = CHEST_BLUE_DEEP,
			Radius = 10,
			Outline = 3,
			ZIndex = z,
			Children = {
				scope:New("Frame")({
					Name = "Trim",
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Size = UDim2.new(1, 0, 0, 9),
					BorderSizePixel = 0,
					ZIndex = z,
					BackgroundColor3 = GOLD,
				}),
			},
		}),
	}
	-- Bills and coins heaped in the opening.
	local bills = {
		{ 50, 80, -18 },
		{ 84, 70, 8 },
		{ 118, 76, -6 },
		{ 146, 84, 16 },
		{ 66, 62, 24 },
		{ 104, 56, -14 },
		{ 132, 64, 30 },
		{ 86, 46, 4 },
	}
	for index, spot in bills do
		table.insert(children, bill(scope, "Bill" .. index, spot[1], spot[2], spot[3], z + 1))
	end
	for index, spot in { { 40, 92 }, { 154, 96 }, { 120, 50 }, { 72, 88 } } do
		table.insert(
			children,
			piece(scope, {
				Name = "Coin" .. index,
				Position = UDim2.fromOffset(spot[1], spot[2]),
				Size = UDim2.fromOffset(18, 18),
				Color = GOLD,
				Deep = GOLD_DEEP,
				Radius = 9,
				Outline = 2,
				ZIndex = z + 2,
			})
		)
	end
	-- The chest itself, in front: blue, with a gold rim, gold corner bands and a gold lock.
	table.insert(
		children,
		piece(scope, {
			Name = "Body",
			Position = UDim2.fromOffset(92, 116),
			Size = UDim2.fromOffset(158, 62),
			Color = CHEST_BLUE,
			Deep = CHEST_BLUE_DEEP,
			Radius = 10,
			Outline = 3,
			ZIndex = z + 3,
		})
	)
	table.insert(
		children,
		piece(scope, {
			Name = "Rim",
			Position = UDim2.fromOffset(92, 90),
			Size = UDim2.fromOffset(166, 14),
			Color = GOLD,
			Deep = GOLD_DEEP,
			Radius = 5,
			ZIndex = z + 4,
		})
	)
	for index, x in { 30, 154 } do
		table.insert(
			children,
			piece(scope, {
				Name = "Band" .. index,
				Position = UDim2.fromOffset(x, 118),
				Size = UDim2.fromOffset(14, 58),
				Color = GOLD,
				Deep = GOLD_DEEP,
				Radius = 3,
				Outline = 2,
				ZIndex = z + 4,
			})
		)
	end
	table.insert(
		children,
		piece(scope, {
			Name = "Lock",
			Position = UDim2.fromOffset(92, 106),
			Size = UDim2.fromOffset(26, 30),
			Color = GOLD,
			Deep = GOLD_DEEP,
			Radius = 6,
			ZIndex = z + 5,
			Children = scope:New("Frame")({
				Name = "Keyhole",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.55),
				Size = UDim2.fromOffset(6, 10),
				ZIndex = z + 5,
				BackgroundColor3 = Theme.INK,
				[Children] = { Widgets.round(scope) },
			}),
		})
	)
	return scope:New("Frame")({
		Name = props.Name or "Chest",
		AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		Position = props.Position,
		Size = UDim2.fromOffset(180, 150),
		Rotation = props.Rotation or 0,
		ZIndex = z,
		BackgroundTransparency = 1,
		[Children] = children,
	})
end

function WelcomeBack.build(scope)
	local shown = scope:Computed(function(use)
		return use(UiState.offlineEarnings) ~= nil
	end)
	local pop = scope:Spring(
		scope:Computed(function(use)
			return if use(shown) then 1 else 0.7
		end),
		30,
		0.6
	)
	local amount = scope:Computed(function(use)
		local earnings = use(UiState.offlineEarnings)
		return if earnings then earnings.amount else 0
	end)
	local price = scope:Computed(function(use)
		return use(UiState.prices)[Shop.OfflineTriple.id] or Shop.OfflineTriple.robux
	end)

	return scope:New("Frame")({
		Name = "WelcomeBack",
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z,
		Visible = shown,
		BackgroundColor3 = Theme.BACKDROP,
		BackgroundTransparency = 0.5,
		Active = true,
		[Children] = {
			scope:New("Frame")({
				Name = "Card",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(560, 410),
				ZIndex = Z + 1,
				BackgroundColor3 = Theme.WHITE,
				[Children] = {
					scope:New("UIScale")({ Scale = pop }),
					Widgets.panelSkin(scope),
					Widgets.titleBand(scope, {
						Text = "WELCOME BACK!",
						TextSize = 40,
						Centered = true,
						ZIndex = Z + 2,
						Extra = {
							chest(scope, {
								Name = "Badge",
								Position = UDim2.fromOffset(40, 30),
								Scale = 0.42,
								Rotation = -8,
								ZIndex = Z + 3,
							}),
							Widgets.closeButton(scope, function()
								UiState.actions.claimOffline()
							end),
						},
					}),
					Widgets.text(scope, {
						Name = "Heading",
						Position = UDim2.fromOffset(20, 80),
						Size = UDim2.new(1, -40, 0, 36),
						Font = Theme.TITLE_FONT,
						Text = "OFFLINE EARNINGS:",
						TextSize = 32,
						Stroke = 3,
						ZIndex = Z + 2,
					}),
					-- The chest on the left, the amount in big gold letters beside it, overlapping a little.
					chest(scope, {
						Position = UDim2.new(0.3, 0, 0, 200),
						ZIndex = Z + 2,
					}),
					scope:New("TextLabel")({
						Name = "Amount",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0.42, 0, 0, 226),
						Size = UDim2.new(0.56, 0, 0, 84),
						ZIndex = Z + 10,
						BackgroundTransparency = 1,
						Font = Theme.TITLE_FONT,
						Text = scope:Computed(function(use)
							return "$" .. NumberFormat.abbreviate(use(amount))
						end),
						TextColor3 = Theme.WHITE,
						TextScaled = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						[Children] = {
							Widgets.gradient(scope, Color3.fromRGB(255, 236, 120), GOLD_DEEP),
							Widgets.stroke(scope, 4.5),
							scope:New("UITextSizeConstraint")({ MaxTextSize = 76 }),
						},
					}),
					Widgets.text(scope, {
						Name = "Away",
						Position = UDim2.fromOffset(20, 278),
						Size = UDim2.new(1, -40, 0, 24),
						Text = scope:Computed(function(use)
							local earnings = use(UiState.offlineEarnings)
							local away = if earnings then earnings.away else 0
							if away > Tuning.OFFLINE_CAP then
								return `You were away {awayText(away)} (your first hour counts)`
							end
							return `Your pets earned this in the {awayText(away)} you were away`
						end),
						TextColor3 = Theme.TEXT_SOFT,
						TextSize = 18,
						Stroke = 1.5,
						ZIndex = Z + 2,
					}),
					-- "Claim x3" (Robux, its price on a tag over its corner) and "Claim!".
					Widgets.button(scope, {
						Name = "ClaimTriple",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 24, 1, -22),
						Size = UDim2.new(0.5, -36, 0, 66),
						ZIndex = Z + 2,
						Color = Theme.VIOLET,
						Deep = Theme.VIOLET_DEEP,
						Text = `Claim x{Tuning.OFFLINE_CLAIM_MULTIPLIER}`,
						TextSize = 32,
						OnActivated = function()
							UiState.actions.claimOfflineTriple()
						end,
					}),
					-- The price on a tilted green tag (in the rounded font, which draws the Robux symbol).
					scope:New("Frame")({
						Name = "Price",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 12, 1, -74),
						Size = UDim2.fromOffset(86, 34),
						Rotation = -6,
						ZIndex = Z + 4,
						BackgroundColor3 = Theme.WHITE,
						[Children] = {
							Widgets.corner(scope, 9),
							Widgets.gradient(scope, Theme.GREEN, Theme.GREEN_DEEP),
							scope:New("UIStroke")({
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
								Color = Theme.WHITE,
								Thickness = 2.5,
							}),
							Widgets.text(scope, {
								Name = "Label",
								Text = scope:Computed(function(use)
									return `{Theme.ROBUX} {use(price)}`
								end),
								TextSize = 22,
								Stroke = 2,
								ZIndex = Z + 4,
							}),
						},
					}),
					Widgets.button(scope, {
						Name = "Claim",
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.new(1, -24, 1, -22),
						Size = UDim2.new(0.5, -36, 0, 66),
						ZIndex = Z + 2,
						Color = Theme.GREEN,
						Deep = Theme.GREEN_DEEP,
						Text = "Claim!",
						TextSize = 32,
						OnActivated = function()
							UiState.actions.claimOffline()
						end,
					}),
				},
			}),
		},
	})
end

return WelcomeBack
