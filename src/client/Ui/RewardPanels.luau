-- The reward systems on screen (Config/Rewards), built with Fusion in the frame of the game's menus (Ui/StudPanel),
-- redrawn on 5 Dec 2026 when the owner asked to make them "much better and way cooler":
--
-- * Three coloured tiles in a row in the top right corner (Ui/IconButton, pictures from Ui/HudIcons): Daily (gold
--   calendar), Gifts (pink present) and Spin (violet wheel), each with a red count while something is waiting and a
--   line under it ("CLAIM!", "2:31", "FREE!"). Moved up into the corner, away from the middle, the same day (the owner:
--   "move the buttons already high up on the screen higher up and less near the middle").
-- * Daily Rewards: days 1 to 6 as bright blue cards in two rows, day 7's Treasure Chest (a drawn chest over turning
--   gold rays) beside them. Today's card turns gold, pulses and shines; claimed ones turn green under a big tick.
--   A big CLAIM button (or the time until the next day) under them.
-- * Playtime Gifts: a bar across the top filling up over the hour of play, with a notch for each gift, then twelve
--   presents in bright colours, the next one counting down, ready ones bobbing on gold cards; Robux buttons that
--   unlock the next gift or all of them now.
-- * The Lucky Wheel: a big wheel of eight bright slices shaded from rim to middle, gold dividers and studs, a gold rim
--   of bulbs that blink (and chase while it spins), a pointer that clicks over each divider, a SPIN hub in the middle
--   and gold rays turning behind it. The Obsidian Drake's egg stands in its own slice, drawn in 3D and glowing purple,
--   upright as the wheel turns (the owner: "show the obsidian drake egg visual in the wheel"). Beside it the jackpot
--   card (the egg turning over purple rays, its 0.5%), every other prize with its chance (Roblox asks that random
--   prizes bought with Robux show their odds), the SPIN button with the spins held, and Robux spins.
-- * The boosts running, as timers under the luck timer at the top left ("💰 x2 MONEY 4:59").
-- * A "YOU GOT!" pop-up after a claim or spin, over a burst of gold rays, each prize on a tile of its own colour (the
--   drake's egg drawn in 3D, turning).
--
-- Everything reads Ui/RewardsState. Its clock ticks once a second; its animation clock (`time`) moves every frame only
-- while a reward panel or the pop-up is open (RewardController). Each builder makes an inner scope so the reads stay
-- cheap (see Ui/GolemEggCard), and what moves reads the animation clock only while its panel is open.

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")
local Rewards = Load.shared("Config", "Rewards")

local CardBits = require(script.Parent.CardBits)
local HudIcons = require(script.Parent.HudIcons)
local IconButton = require(script.Parent.IconButton)
local PetPictures = require(script.Parent.PetPictures)
local RewardPictures = require(script.Parent.RewardPictures)
local RewardsState = require(script.Parent.RewardsState)
local StudPanel = require(script.Parent.StudPanel)
local Theme = require(script.Parent.Theme)
local TutorialUi = require(script.Parent.TutorialUi)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local WHITE = Theme.WHITE
local BLACK = Color3.new(0, 0, 0)
local EDGE = StudPanel.EDGE

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local RewardPanels = {}

-- The panels' names in UiState.openPanel.
RewardPanels.DAILY = "Daily"
RewardPanels.GIFTS = "Gifts"
RewardPanels.WHEEL = "Wheel"

-- Each panel's colours, like StudPanel.Looks: its title bar, frame and body, and its cards' face ({ light, deep }).
local LOOKS = {
	Daily = {
		bar = StudPanel.GOLD,
		frame = rgb(28, 30, 66),
		body = rgb(40, 44, 98),
		card = { rgb(100, 164, 255), rgb(46, 86, 214) },
	},
	Gifts = {
		bar = { rgb(255, 140, 200), rgb(230, 50, 138) },
		frame = rgb(50, 22, 62),
		body = rgb(72, 34, 90),
		card = { rgb(210, 126, 255), rgb(124, 50, 206) },
	},
	Wheel = {
		bar = { rgb(196, 136, 255), rgb(118, 52, 236) },
		frame = rgb(28, 18, 56),
		body = rgb(42, 28, 84),
	},
}
-- Every panel is this big (the body: 800 x 436).
local PANEL_WIDTH = 820
local PANEL_HEIGHT = 530
local BAR_HEIGHT = 64

-- A card's face while waiting to be claimed (gold), once claimed (green), and the chest's the rest of the time.
local READY_FACE = { rgb(255, 236, 104), rgb(255, 146, 22) }
local CLAIMED_FACE = { rgb(126, 224, 92), rgb(44, 150, 56) }
local CHEST_FACE = { rgb(206, 110, 255), rgb(104, 34, 196) }
-- The band along a card's bottom: green to claim, dark otherwise.
local DARK_BAND = { rgb(64, 60, 104), rgb(28, 26, 54) }

local GOLD_TEXT = rgb(255, 222, 70)
local GOLD_EDGE = rgb(255, 214, 70)
local GREEN_TEXT = rgb(140, 255, 110)
local SOFT = rgb(226, 222, 255)
local DRAKE_GLOW = rgb(176, 90, 255)
-- The pale halo that makes the drake's black egg stand out.
local DRAKE_HALO = rgb(240, 206, 255)

-- The boost timers' colours, { light, deep }, and their words.
local BOOST_COLORS = {
	Money = { rgb(255, 214, 70), rgb(236, 140, 20) },
	Training = { rgb(255, 140, 100), rgb(222, 60, 60) },
	Hatch = { rgb(120, 214, 255), rgb(46, 134, 232) },
}
local BOOST_SHORT = { Money = "MONEY", Training = "TRAINING", Hatch = "HATCH SPEED" }

-- Each kind of prize's tile in the pop-up, { light, deep } (boosts take BOOST_COLORS).
local PRIZE_COLORS = {
	Income = { rgb(136, 236, 100), rgb(44, 156, 56) },
	Luck = { rgb(96, 232, 180), rgb(20, 148, 108) },
	Revives = { rgb(255, 140, 204), rgb(212, 46, 140) },
	Spins = { rgb(255, 186, 84), rgb(236, 110, 20) },
	Egg = { rgb(112, 58, 196), rgb(30, 14, 60) },
}

-- The reward tiles in the top right corner: each this many pixels across, with a line of text under it, this far in
-- from the corner. (The admin button, which only admins see, sits under them: Ui/AdminPanel.)
local TILE = 70
local TILE_GAP = 6
local TILE_LABEL = 18
local TILES_TOP = 4
local TILES_SIDE = 6
RewardPanels.TILES_BOTTOM = TILES_TOP + TILE + TILE_LABEL

local function isOpen(scope, name: string)
	return scope:Computed(function(use)
		return use(UiState.openPanel) == name
	end)
end

-- The animation clock (seconds) while `active` is true, otherwise 0: what moves reads this, so it stays still, and
-- costs nothing, while its panel is shut.
local function clockWhile(scope, active)
	return scope:Computed(function(use)
		return if use(active) then use(RewardsState.time) else 0
	end)
end

-- A wave from -1 to 1 and back every `period` seconds, `offset` of a period along.
local function wave(time: number, period: number, offset: number?): number
	return math.sin((time / period + (offset or 0)) * 2 * math.pi)
end

local function close()
	UiState.openPanel:set(nil)
end

local function sequence(pair: { Color3 }): ColorSequence
	return ColorSequence.new(pair[1], pair[2])
end

-- "<Robux icon> 29": Roblox's price once loaded (ShopController), Config/Rewards' until then.
local function robuxText(scope, product: Rewards.Product)
	return scope:Computed(function(use)
		local price = use(UiState.prices)[product.id]
		return `{Theme.ROBUX} {price or product.robux}`
	end)
end

-- A list of prizes in short: their icons together, their names joined with "&", and how long they last.
local function summary(prizes: { Rewards.Prize }): (string, string, string)
	local icons, titles, details = {}, {}, {}
	for _, prize in prizes do
		local about = Rewards.describe(prize)
		table.insert(icons, about.icon)
		table.insert(titles, about.title)
		if about.detail ~= "" and not table.find(details, about.detail) then
			table.insert(details, about.detail)
		end
	end
	return table.concat(icons, ""), table.concat(titles, " & "), table.concat(details, ", ")
end

-- A prize's name, with the minutes of cash said ("10 min Cash", "x2 Money").
local function prizeName(prize: Rewards.Prize): string
	if prize.kind == "Income" then
		return `{prize.minutes} min Cash`
	end
	return Rewards.describe(prize).title
end

local function label(scope, props)
	return Widgets.text(scope, {
		Name = props.Name,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		Rotation = props.Rotation,
		Font = props.Font or StudPanel.FONT,
		Text = props.Text,
		TextColor3 = props.TextColor3 or WHITE,
		TextSize = props.TextSize or 18,
		TextScaled = props.TextScaled,
		MaxTextSize = props.MaxTextSize,
		TextWrapped = props.TextWrapped,
		TextXAlignment = props.TextXAlignment,
		TextYAlignment = props.TextYAlignment,
		ZIndex = props.ZIndex,
		Stroke = if props.Stroke == 0 then nil else props.Stroke or 2,
		StrokeColor = EDGE,
	})
end

----------------------------------------------------------------------------------------------------------------
-- Pieces

-- Light rays fanning out from a point, turning: bars through the middle, bright there and fading to their ends.
-- props: Name, Position, AnchorPoint, Length, Count, Thick, Thin, Color, Transparency, Speed (degrees a second), Clock
-- (the animation clock to turn by, or nil to stand still), Visible, ZIndex.
local RAY_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.62),
	NumberSequenceKeypoint.new(0.5, 0.05),
	NumberSequenceKeypoint.new(0.7, 0.62),
	NumberSequenceKeypoint.new(1, 1),
})
local function rays(scope, props)
	scope = Fusion.innerScope(scope)
	local count = props.Count or 10
	local length = props.Length
	local list = {}
	for index = 1, count do
		table.insert(
			list,
			scope:New("Frame")({
				Name = "Ray",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(length, if index % 2 == 0 then props.Thin or 14 else props.Thick or 28),
				Rotation = index * 180 / count,
				BackgroundColor3 = props.Color or WHITE,
				BackgroundTransparency = props.Transparency or 0.4,
				BorderSizePixel = 0,
				ZIndex = props.ZIndex,
				[Children] = { scope:New("UIGradient")({ Transparency = RAY_FADE }) },
			})
		)
	end
	local clock = props.Clock
	local speed = props.Speed or 12
	return scope:New("Frame")({
		Name = props.Name or "Rays",
		AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		Position = props.Position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(length, length),
		BackgroundTransparency = 1,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		Rotation = if clock
			then scope:Computed(function(use)
				return (use(clock) * speed) % 360
			end)
			else 0,
		[Children] = list,
	})
end

-- A soft round light: three circles, each smaller and so the middle brighter. props: Name, Position, AnchorPoint,
-- Size (pixels across), Color, Transparency (of each circle), Visible, ZIndex.
local function glow(scope, props)
	local circles = {}
	for _, share in { 1, 0.72, 0.46 } do
		table.insert(
			circles,
			scope:New("Frame")({
				Name = "Circle",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(share, share),
				BackgroundColor3 = props.Color or WHITE,
				BackgroundTransparency = props.Transparency or 0.8,
				BorderSizePixel = 0,
				ZIndex = props.ZIndex,
				[Children] = { Widgets.round(scope) },
			})
		)
	end
	return scope:New("Frame")({
		Name = props.Name or "Glow",
		AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		Position = props.Position,
		Size = UDim2.fromOffset(props.Size, props.Size),
		BackgroundTransparency = 1,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		[Children] = circles,
	})
end

-- A small pill with a word on it ("JACKPOT!", "0.5%"). props: Name, Position, AnchorPoint, Size, Colors ({ light,
-- deep }), Text, TextSize, TextColor3, Rotation, ZIndex, Visible.
local function pill(scope, props)
	return scope:New("Frame")({
		Name = props.Name,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		Rotation = props.Rotation,
		BackgroundColor3 = WHITE,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		[Children] = {
			Widgets.round(scope),
			Widgets.gradient(scope, props.Colors[1], props.Colors[2]),
			Widgets.border(scope, 2.5, EDGE),
			label(scope, {
				Name = "Label",
				Size = UDim2.new(1, -8, 1, 0),
				Position = UDim2.fromOffset(4, 0),
				Text = props.Text,
				TextColor3 = props.TextColor3,
				TextScaled = true,
				MaxTextSize = props.TextSize or 18,
				Stroke = 2,
				ZIndex = props.ZIndex,
			}),
		},
	})
end

-- A big green round tick, over a claimed card.
local function tickBadge(scope, size: number, y: number)
	return scope:New("Frame")({
		Name = "Tick",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = WHITE,
		ZIndex = 6,
		[Children] = {
			Widgets.round(scope),
			Widgets.gradient(scope, rgb(150, 250, 110), rgb(40, 170, 60)),
			Widgets.border(scope, 3, EDGE),
			label(scope, {
				Name = "Mark",
				Size = UDim2.fromScale(1, 1),
				Font = StudPanel.BLACK_FONT,
				Text = "✓",
				TextSize = math.floor(size * 0.72),
				Stroke = 3,
				ZIndex = 6,
			}),
		},
	})
end

-- The band along a card's bottom: what it waits for ("CLAIM!", a countdown, "CLAIMED"). props: Text (state), Ready
-- (state: green while true), Height, TextSize.
local function band(scope, props)
	local ready = props.Ready
	return scope:New("Frame")({
		Name = "Under",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -5),
		Size = UDim2.new(1, -10, 0, props.Height or 26),
		BackgroundColor3 = WHITE,
		ZIndex = 3,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIGradient")({
				Color = scope:Computed(function(use)
					return sequence(if use(ready) then StudPanel.GREEN else DARK_BAND)
				end),
				Rotation = 90,
			}),
			Widgets.border(scope, 2.5, EDGE),
			label(scope, {
				Name = "Label",
				Size = UDim2.new(1, -6, 1, 0),
				Position = UDim2.fromOffset(3, 0),
				Text = props.Text,
				TextScaled = true,
				MaxTextSize = props.TextSize or 18,
				Stroke = 2,
				ZIndex = 3,
			}),
		},
	})
end

-- A light band across a card's top half, like the shine on the game's buttons.
local function shine(scope)
	return scope:New("Frame")({
		Name = "Shine",
		Position = UDim2.fromOffset(5, 4),
		Size = UDim2.new(1, -10, 0.34, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		[Children] = { Widgets.corner(scope, 8) },
	})
end

-- A big button with a pulse while it can be pressed. props: Name, Position, Size, Ready (state), Colors (state),
-- Text (state), TextSize, Clock (the panel's animation clock), OnActivated, Children (more, over the button).
local function bigButton(scope, props)
	local ready, clock = props.Ready, props.Clock
	return scope:New("Frame")({
		Name = props.Name,
		Position = props.Position,
		Size = props.Size,
		BackgroundTransparency = 1,
		Visible = props.Visible,
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					if not use(ready) then
						return 1
					end
					return 1 + 0.025 * wave(use(clock), 1.1)
				end),
			}),
			StudPanel.button(scope, {
				Name = "Button",
				Size = UDim2.fromScale(1, 1),
				Radius = 10,
				Colors = props.Colors,
				Text = props.Text,
				TextSize = props.TextSize or 30,
				TextScaled = true,
				Stroke = 3,
				OnActivated = props.OnActivated,
			}),
			props.Children,
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Cards

-- One reward on a card: which day or gift it is in a pill across its top, its picture (the prizes' icons big, or a
-- present) over a soft light, the prizes' names and how long they last, and a band along the bottom. Its state:
-- "Ready" or "Today" (gold, pulsing, turning rays behind the picture, a green CLAIM! band), "Claimed" (green, dimmed,
-- under a big tick), or anything else (the panel's colour). props: Name, LayoutOrder, Look, Top, Prizes, State
-- (state), Under (state: the band's words), Clock (the panel's animation clock), Picture (a present instead of the
-- icons), PictureY and PictureSize (where the picture's middle is, and its size, in pixels), NamesWithIcons (put the
-- icons in front of the names, when the picture is not them), OnClick.
local function rewardCard(scope, props)
	scope = Fusion.innerScope(scope)
	local icons, titles, details = summary(props.Prizes)
	local state = props.State
	local clock = props.Clock
	local ready = scope:Computed(function(use)
		local value = use(state)
		return value == "Ready" or value == "Today"
	end)
	local claimed = scope:Computed(function(use)
		return use(state) == "Claimed"
	end)
	local phase = (props.LayoutOrder or 0) * 0.23
	local pictureY = props.PictureY or 56
	local pictureSize = props.PictureSize or 50
	local picture = props.Picture
		or label(scope, {
			Name = "Icons",
			Size = UDim2.fromScale(1, 1),
			Text = icons,
			TextScaled = true,
			MaxTextSize = 44,
			Stroke = 0,
		})
	return scope:New("TextButton")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = WHITE,
		ClipsDescendants = true,
		[OnEvent("Activated")] = props.OnClick,
		[Children] = {
			Widgets.corner(scope, 10),
			scope:New("UIGradient")({
				Color = scope:Computed(function(use)
					if use(ready) then
						return sequence(READY_FACE)
					elseif use(claimed) then
						return sequence(CLAIMED_FACE)
					end
					return sequence(props.Look.card)
				end),
				Rotation = 90,
			}),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					if not use(ready) then
						return EDGE
					end
					-- Flashes from white to gold.
					return WHITE:Lerp(GOLD_EDGE, 0.5 + 0.5 * wave(use(clock), 0.8, phase))
				end),
				Thickness = scope:Computed(function(use)
					return if use(ready) then 4 else 3
				end),
			}),
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					if not use(ready) then
						return 1
					end
					return 0.98 + 0.025 * wave(use(clock), 1.1, phase)
				end),
			}),
			shine(scope),
			rays(scope, {
				Position = UDim2.new(0.5, 0, 0, pictureY),
				Length = 200,
				Count = 8,
				Thick = 22,
				Thin = 10,
				Transparency = 0.3,
				Speed = 22,
				Clock = clock,
				Visible = ready,
			}),
			glow(scope, {
				Position = UDim2.new(0.5, 0, 0, pictureY),
				Size = math.floor(pictureSize * 1.7),
				Color = WHITE,
				Transparency = 0.84,
			}),
			pill(scope, {
				Name = "Top",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.new(1, -24, 0, 24),
				Colors = { rgb(70, 64, 110), rgb(30, 28, 58) },
				Text = props.Top,
				TextSize = 18,
			}),
			-- The picture, bobbing while it waits to be claimed.
			scope:New("Frame")({
				Name = "Picture",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = scope:Computed(function(use)
					local bob = if use(ready) then 3 * wave(use(clock), 1.3, phase) else 0
					return UDim2.new(0.5, 0, 0, pictureY + bob)
				end),
				Size = UDim2.fromOffset(pictureSize * 1.2, pictureSize),
				BackgroundTransparency = 1,
				ZIndex = 2,
				[Children] = { picture },
			}),
			label(scope, {
				Name = "Title",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -48),
				Size = UDim2.new(1, -10, 0, 20),
				Text = if props.NamesWithIcons then `{icons} {titles}` else titles,
				TextScaled = true,
				MaxTextSize = 18,
				Stroke = 2,
				ZIndex = 2,
			}),
			label(scope, {
				Name = "Detail",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -33),
				Size = UDim2.new(1, -10, 0, 14),
				Text = details,
				TextColor3 = SOFT,
				TextScaled = true,
				MaxTextSize = 13,
				Stroke = 1.5,
				ZIndex = 2,
			}),
			band(scope, { Text = props.Under, Ready = ready }),
			scope:New("Frame")({
				Name = "Claimed",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = rgb(6, 24, 10),
				BackgroundTransparency = 0.5,
				Visible = claimed,
				ZIndex = 5,
				[Children] = {
					Widgets.corner(scope, 10),
					tickBadge(scope, 54, pictureY),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Daily rewards

-- What a day's card shows: "Claimed", "Today" (waiting to be claimed), "Next" (tomorrow's) or "Later".
local function dayState(state, day: number): string
	if state == nil then
		return "Later"
	end
	local done = state.daily.claims % #Rewards.DAILY
	if not state.daily.ready and done == 0 and state.daily.claims > 0 then
		-- Day 7 was claimed today: the whole loop is done until tomorrow starts it again.
		return "Claimed"
	end
	if day <= done then
		return "Claimed"
	elseif day == done + 1 then
		return if state.daily.ready then "Today" else "Next"
	end
	return "Later"
end

-- Day 7: the Treasure Chest, a tall card of its own: the chest over turning gold rays and everything in it.
local function chestCard(scope, props)
	scope = Fusion.innerScope(scope)
	local last = #Rewards.DAILY
	local chest = Rewards.DAILY[last]
	local state, clock = props.State, props.Clock
	local today = scope:Computed(function(use)
		return use(state) == "Today"
	end)
	local claimed = scope:Computed(function(use)
		return use(state) == "Claimed"
	end)

	-- Its prizes in a list: one a row when there are three or fewer, otherwise two a row.
	local oneColumn = #chest.prizes <= 3
	local lines = {
		scope:New("UIGridLayout")({
			CellSize = if oneColumn then UDim2.new(1, 0, 0, 20) else UDim2.fromOffset(131, 20),
			CellPadding = UDim2.fromOffset(4, 3),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	-- How long its boosts and luck last ("5 min").
	local lasts = {}
	for index, prize in chest.prizes do
		local about = Rewards.describe(prize)
		if prize.kind == "Boost" or prize.kind == "Luck" then
			local minutes = `{math.floor((prize :: any).duration / 60 + 0.5)} min`
			if not table.find(lasts, minutes) then
				table.insert(lasts, minutes)
			end
		end
		table.insert(
			lines,
			label(scope, {
				Name = `Prize{index}`,
				LayoutOrder = index,
				Text = `{about.icon} {prizeName(prize)}`,
				TextScaled = true,
				MaxTextSize = if oneColumn then 18 else 16,
				TextXAlignment = if oneColumn then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
				Stroke = 1.5,
				ZIndex = 2,
			})
		)
	end

	return scope:New("TextButton")({
		Name = `Day{last}`,
		Position = props.Position,
		Size = props.Size,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = WHITE,
		ClipsDescendants = true,
		[OnEvent("Activated")] = props.OnClick,
		[Children] = {
			Widgets.corner(scope, 12),
			scope:New("UIGradient")({
				Color = scope:Computed(function(use)
					if use(today) then
						return sequence(READY_FACE)
					elseif use(claimed) then
						return sequence(CLAIMED_FACE)
					end
					return sequence(CHEST_FACE)
				end),
				Rotation = 90,
			}),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					if use(today) then
						return WHITE:Lerp(GOLD_EDGE, 0.5 + 0.5 * wave(use(clock), 0.8))
					end
					return EDGE
				end),
				Thickness = 4,
			}),
			shine(scope),
			rays(scope, {
				Position = UDim2.new(0.5, 0, 0, 102),
				Length = 360,
				Count = 12,
				Thick = 30,
				Thin = 14,
				Color = rgb(255, 238, 150),
				Transparency = 0.35,
				Speed = 10,
				Clock = clock,
			}),
			glow(scope, {
				Position = UDim2.new(0.5, 0, 0, 102),
				Size = 190,
				Color = rgb(255, 240, 170),
				Transparency = 0.78,
			}),
			pill(scope, {
				Name = "Top",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(150, 26),
				Colors = { rgb(255, 104, 110), rgb(206, 30, 64) },
				Text = `DAY {last}  ⭐`,
				TextSize = 20,
				ZIndex = 2,
			}),
			scope:New("Frame")({
				Name = "Chest",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = scope:Computed(function(use)
					local bob = if use(today) then 4 * wave(use(clock), 1.4) else 0
					return UDim2.new(0.5, 0, 0, 104 + bob)
				end),
				Size = UDim2.fromOffset(150, 124),
				BackgroundTransparency = 1,
				ZIndex = 2,
				[Children] = { RewardPictures.chest(scope) },
			}),
			label(scope, {
				Name = "Title",
				Position = UDim2.fromOffset(8, 164),
				Size = UDim2.new(1, -16, 0, 30),
				Text = string.upper(chest.title),
				TextColor3 = GOLD_TEXT,
				TextScaled = true,
				MaxTextSize = 30,
				Stroke = 3,
				ZIndex = 2,
			}),
			label(scope, {
				Name = "Lasts",
				Position = UDim2.fromOffset(8, 193),
				Size = UDim2.new(1, -16, 0, 15),
				Text = if #lasts > 0 then `Boosts last {table.concat(lasts, ", ")}!` else "",
				TextColor3 = SOFT,
				TextScaled = true,
				MaxTextSize = 14,
				Stroke = 1.5,
				ZIndex = 2,
			}),
			scope:New("Frame")({
				Name = "Prizes",
				Position = UDim2.fromOffset(12, 211),
				Size = UDim2.new(1, -20, 0, 66),
				BackgroundTransparency = 1,
				ZIndex = 2,
				[Children] = lines,
			}),
			band(scope, { Text = props.Under, Ready = today, Height = 28, TextSize = 20 }),
			scope:New("Frame")({
				Name = "Claimed",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = rgb(6, 24, 10),
				BackgroundTransparency = 0.5,
				Visible = claimed,
				ZIndex = 5,
				[Children] = {
					Widgets.corner(scope, 12),
					tickBadge(scope, 84, 104),
				},
			}),
		},
	})
end

local function dailyPanel(scope)
	scope = Fusion.innerScope(scope)
	local look = LOOKS.Daily
	local open = isOpen(scope, RewardPanels.DAILY)
	local clock = clockWhile(scope, open)
	local function stateOf(day: number)
		return scope:Computed(function(use)
			return dayState(use(RewardsState.state), day)
		end)
	end
	local function under(day: number)
		return scope:Computed(function(use)
			local value = dayState(use(RewardsState.state), day)
			if value == "Today" then
				return "CLAIM!"
			elseif value == "Next" then
				return `⏰ {NumberFormat.duration(use(RewardsState.newDayIn))}`
			elseif value == "Claimed" then
				return "CLAIMED"
			end
			return "🔒"
		end)
	end
	local function claimDay(day: number)
		return function()
			if dayState(peek(RewardsState.state), day) == "Today" then
				RewardsState.actions.claimDaily()
			end
		end
	end

	local cards = {
		scope:New("UIGridLayout")({
			CellSize = UDim2.fromOffset(150, 150),
			CellPadding = UDim2.fromOffset(12, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for day = 1, #Rewards.DAILY - 1 do
		table.insert(
			cards,
			rewardCard(scope, {
				Name = `Day{day}`,
				LayoutOrder = day,
				Look = look,
				Top = `DAY {day}`,
				Prizes = Rewards.DAILY[day].prizes,
				State = stateOf(day),
				Under = under(day),
				Clock = clock,
				PictureY = 56,
				PictureSize = 48,
				OnClick = claimDay(day),
			})
		)
	end

	local ready = RewardsState.dailyReady
	return StudPanel.frame(scope, {
		Name = "DailyPanel",
		Title = "DAILY REWARDS",
		Icon = "📅",
		Look = look,
		Width = PANEL_WIDTH,
		Height = PANEL_HEIGHT,
		BarHeight = BAR_HEIGHT,
		Visible = open,
		OnClose = close,
		Body = {
			label(scope, {
				Name = "Subtitle",
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.new(1, -24, 0, 26),
				Text = scope:Computed(function(use)
					local state = use(RewardsState.state)
					if state == nil then
						return ""
					end
					if state.daily.ready then
						return `Come back every day for bigger rewards! Day {state.daily.next} of 7 is waiting!`
					end
					return `Day {state.daily.next} unlocks in {NumberFormat.duration(use(RewardsState.newDayIn))}. Miss a day? You keep your place!`
				end),
				TextScaled = true,
				MaxTextSize = 21,
				Stroke = 2.5,
			}),
			scope:New("Frame")({
				Name = "Days",
				Position = UDim2.fromOffset(12, 42),
				Size = UDim2.fromOffset(474, 312),
				BackgroundTransparency = 1,
				[Children] = cards,
			}),
			chestCard(scope, {
				Position = UDim2.fromOffset(498, 42),
				Size = UDim2.fromOffset(290, 312),
				State = stateOf(#Rewards.DAILY),
				Under = under(#Rewards.DAILY),
				Clock = clock,
				OnClick = claimDay(#Rewards.DAILY),
			}),
			bigButton(scope, {
				Name = "Claim",
				Position = UDim2.fromOffset(12, 366),
				Size = UDim2.fromOffset(776, 60),
				Ready = ready,
				Clock = clock,
				Colors = scope:Computed(function(use)
					return if use(ready) then StudPanel.GREEN else StudPanel.GREY
				end),
				Text = scope:Computed(function(use)
					local state = use(RewardsState.state)
					if state and state.daily.ready then
						return `🎁 CLAIM DAY {state.daily.next}!`
					end
					return `NEXT REWARD IN {NumberFormat.duration(use(RewardsState.newDayIn))}`
				end),
				TextSize = 32,
				OnActivated = function()
					if peek(ready) then
						RewardsState.actions.claimDaily()
					end
				end,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- Playtime gifts

-- The presents' colours, gift by gift ({ box, ribbon }), and the hour's last, big gift in gold.
local GIFT_LOOKS = {
	{ { rgb(255, 136, 196), rgb(222, 46, 132) }, RewardPictures.GOLD },
	{ { rgb(120, 206, 255), rgb(36, 128, 232) }, RewardPictures.GOLD },
	{ { rgb(156, 240, 90), rgb(56, 168, 40) }, { rgb(255, 120, 120), rgb(214, 40, 60) } },
	{ { rgb(255, 176, 80), rgb(238, 100, 26) }, { rgb(120, 206, 255), rgb(36, 128, 232) } },
	{ { rgb(206, 146, 255), rgb(128, 56, 232) }, RewardPictures.GOLD },
	{ { rgb(255, 118, 118), rgb(212, 36, 58) }, RewardPictures.GOLD },
}
local BIG_GIFT_LOOK = { RewardPictures.GOLD, { rgb(255, 104, 110), rgb(206, 30, 64) } }

-- The bar across the top: the hour of play filling up, with a notch at each gift.
local function playBar(scope)
	scope = Fusion.innerScope(scope)
	local hour = Rewards.GIFT_EVERY * #Rewards.GIFTS
	local notches = {}
	for index = 1, #Rewards.GIFTS - 1 do
		table.insert(
			notches,
			scope:New("Frame")({
				Name = "Notch",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(index / #Rewards.GIFTS, 0.5),
				Size = UDim2.new(0, 3, 1, -10),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.55,
				BorderSizePixel = 0,
				ZIndex = 3,
			})
		)
	end
	return scope:New("Frame")({
		Name = "PlayBar",
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(776, 44),
		BackgroundColor3 = rgb(26, 12, 36),
		[Children] = {
			Widgets.corner(scope, 12),
			Widgets.border(scope, 3, EDGE),
			scope:New("Frame")({
				Name = "Fill",
				Size = scope:Computed(function(use)
					return UDim2.fromScale(math.clamp(use(RewardsState.played) / hour, 0, 1), 1)
				end),
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				ZIndex = 2,
				[Children] = {
					Widgets.corner(scope, 12),
					Widgets.gradient(scope, rgb(255, 120, 200), rgb(255, 200, 60), 0),
				},
			}),
			notches,
			label(scope, {
				Name = "Played",
				Position = UDim2.fromOffset(14, 0),
				Size = UDim2.new(0.5, -14, 1, 0),
				Text = scope:Computed(function(use)
					return `⏱ PLAYED TODAY: {NumberFormat.duration(use(RewardsState.played))}`
				end),
				TextScaled = true,
				MaxTextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 2.5,
				ZIndex = 4,
			}),
			label(scope, {
				Name = "Next",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 0),
				Size = UDim2.new(0.5, -14, 1, 0),
				Text = scope:Computed(function(use)
					local left = use(RewardsState.nextGiftIn)
					return if left then `NEXT GIFT IN {NumberFormat.clock(left)}` else "ALL GIFTS UNLOCKED! 🎉"
				end),
				TextColor3 = GOLD_TEXT,
				TextScaled = true,
				MaxTextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Right,
				Stroke = 2.5,
				ZIndex = 4,
			}),
		},
	})
end

local function giftsPanel(scope)
	scope = Fusion.innerScope(scope)
	local look = LOOKS.Gifts
	local open = isOpen(scope, RewardPanels.GIFTS)
	local clock = clockWhile(scope, open)
	local cards = {
		scope:New("UIGridLayout")({
			CellSize = UDim2.fromOffset(122, 146),
			CellPadding = UDim2.fromOffset(8, 9),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for index, gift in Rewards.GIFTS do
		local minutes = index * Rewards.GIFT_EVERY // 60
		local big = index == #Rewards.GIFTS
		local colors = if big then BIG_GIFT_LOOK else GIFT_LOOKS[(index - 1) % #GIFT_LOOKS + 1]
		local state = scope:Computed(function(use)
			return use(RewardsState.gifts)[index]
		end)
		table.insert(
			cards,
			rewardCard(scope, {
				Name = `Gift{index}`,
				LayoutOrder = index,
				Look = look,
				Top = if big then `⭐ {minutes} MIN` else `{minutes} MIN`,
				Prizes = gift.prizes,
				State = state,
				Clock = clock,
				Picture = RewardPictures.present(scope, colors[1], colors[2]),
				PictureY = 58,
				PictureSize = 52,
				NamesWithIcons = true,
				Under = scope:Computed(function(use)
					local gifts = use(RewardsState.gifts)
					local value = gifts[index]
					if value == "Ready" then
						return "CLAIM!"
					elseif value == "Claimed" then
						return "CLAIMED"
					end
					-- The first locked gift counts down; the rest wait.
					if table.find(gifts, "Locked") == index then
						return `⏰ {NumberFormat.clock(use(RewardsState.nextGiftIn) or 0)}`
					end
					return "🔒"
				end),
				OnClick = function()
					if peek(state) == "Ready" then
						RewardsState.actions.claimGift(index)
					end
				end,
			})
		)
	end

	local locked = scope:Computed(function(use)
		return use(RewardsState.giftsLocked) > 0
	end)
	local function buyButton(product: Rewards.Product, words: string, colors, x: number)
		return StudPanel.button(scope, {
			Name = product.id,
			Position = UDim2.fromOffset(x, 374),
			Size = UDim2.fromOffset(382, 54),
			Radius = 10,
			Visible = locked,
			Colors = colors,
			Text = scope:Computed(function(use)
				return `⚡ {words}   {use(robuxText(scope, product))}`
			end),
			TextSize = 26,
			Stroke = 3,
			OnActivated = function()
				RewardsState.actions.buy(product.id)
			end,
		})
	end

	return StudPanel.frame(scope, {
		Name = "GiftsPanel",
		Title = "PLAYTIME GIFTS",
		Icon = "🎁",
		Look = look,
		Width = PANEL_WIDTH,
		Height = PANEL_HEIGHT,
		BarHeight = BAR_HEIGHT,
		Visible = open,
		OnClose = close,
		Body = {
			playBar(scope),
			scope:New("Frame")({
				Name = "Gifts",
				Position = UDim2.fromOffset(14, 64),
				Size = UDim2.fromOffset(772, 301),
				BackgroundTransparency = 1,
				[Children] = cards,
			}),
			buyButton(Rewards.ProductsById.GiftNext, "NEXT GIFT NOW", StudPanel.GOLD, 12),
			buyButton(Rewards.ProductsById.GiftAll, "ALL GIFTS NOW", StudPanel.MAGENTA, 406),
			label(scope, {
				Name = "AllUnlocked",
				Position = UDim2.fromOffset(12, 378),
				Size = UDim2.new(1, -24, 0, 46),
				Visible = scope:Computed(function(use)
					return not use(locked)
				end),
				Text = "Every gift is unlocked today! New gifts tomorrow. 🎉",
				TextColor3 = GREEN_TEXT,
				TextScaled = true,
				MaxTextSize = 28,
				Stroke = 2.5,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The Lucky Wheel

local WHEEL_SIZE = 400
-- The gold rim round the slices, in pixels, and the bulbs on it.
local RIM = 26
local BULBS = 24
-- Each slice is drawn as this many thin spokes side by side, each shaded from the rim in to the middle (UI frames
-- can't be wedges), under a gold divider at each edge and the SPIN hub over the middle, where the spokes crowd
-- together.
local SPOKES = 12
local HUB = 104
local FACE_RADIUS = WHEEL_SIZE / 2 - RIM
-- The drake's egg on its slice: how far from the middle, and its size.
local EGG_RADIUS = FACE_RADIUS - 60
local EGG_SIZE = Vector2.new(64, 76)
local BULB_ON = rgb(255, 255, 214)
local BULB_OFF = rgb(214, 74, 34)
-- Prizes this unlikely or less (besides the drake's egg) are the wheel's rare ones: gold words on the wheel and a gold
-- border in the list beside it.
local RARE_CHANCE = 0.03
-- A slice's words read along it, from by the hub out to its icon at the rim (slices are too narrow for words across
-- them): where their middle is, from the rim in, and how long they may be.
local WORDS_MIDDLE = 82
local WORDS_LENGTH = 74

-- The drake's egg's slice.
local EGG_SLICE = 1
for index, slice in Rewards.WHEEL do
	if slice.prize.kind == "Egg" then
		EGG_SLICE = index
	end
end

local function sliceColor(slice: Rewards.Slice): Color3
	return Color3.fromRGB(slice.color[1], slice.color[2], slice.color[3])
end

-- A frame as tall as the wheel's face, turned `angle` degrees clockwise round the wheel's middle, holding `top` in its
-- upper half (from the rim to the middle), drawn at `layer` among the face's parts.
local function turned(scope, name: string, width: number, angle: number, layer: number, top: { any })
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, FACE_RADIUS * 2),
		Rotation = angle,
		BackgroundTransparency = 1,
		ZIndex = layer,
		[Children] = top,
	})
end

-- A circle `size` across in the middle of its parent.
local function disc(scope, name: string, size: number, color: Color3?, children: { any }?)
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color or WHITE,
		BorderSizePixel = 0,
		[Children] = { Widgets.round(scope), children },
	})
end

local function wheel(scope, clock, canSpin)
	scope = Fusion.innerScope(scope)
	local count = #Rewards.WHEEL
	local sliceAngle = 360 / count
	local step = sliceAngle / SPOKES
	local spokeWidth = math.ceil(2 * FACE_RADIUS * math.sin(math.rad(step / 2)) * 1.25)

	-- The face's many still parts are made in a small scope of their own, so that what moves every frame, made in
	-- the wheel's, has few things to look through on each read (see Ui/GolemEggCard).
	local wheelScope = scope
	scope = Fusion.innerScope(scope)
	local face = {}
	for index, slice in Rewards.WHEEL do
		local color = sliceColor(slice)
		local light, deep = color:Lerp(WHITE, 0.3), color:Lerp(BLACK, 0.28)
		for k = 0, SPOKES - 1 do
			table.insert(
				face,
				turned(scope, "Spoke", spokeWidth, (index - 1) * sliceAngle + (k + 0.5) * step, 1, {
					scope:New("Frame")({
						Name = "Shade",
						Size = UDim2.fromScale(1, 0.5),
						BackgroundColor3 = WHITE,
						BorderSizePixel = 0,
						[Children] = { Widgets.gradient(scope, light, deep) },
					}),
				})
			)
		end
	end
	-- Gold dividers between the slices, each with a gold stud at the rim.
	for index = 1, count do
		table.insert(
			face,
			turned(scope, "Divider", 7, (index - 1) * sliceAngle, 2, {
				scope:New("Frame")({
					Name = "Bar",
					Size = UDim2.fromScale(1, 0.5),
					BackgroundColor3 = WHITE,
					BorderSizePixel = 0,
					ZIndex = 2,
					[Children] = {
						Widgets.gradient(scope, rgb(255, 240, 150), rgb(230, 150, 30), 0),
						Widgets.border(scope, 1.5, EDGE),
					},
				}),
				scope:New("Frame")({
					Name = "Stud",
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 3),
					Size = UDim2.fromOffset(14, 14),
					BackgroundColor3 = WHITE,
					ZIndex = 2,
					[Children] = {
						Widgets.round(scope),
						Widgets.gradient(scope, rgb(255, 244, 170), rgb(236, 150, 24)),
						Widgets.border(scope, 2, EDGE),
					},
				}),
			})
		)
	end
	-- Each slice's prize, reading in from the rim: its icon and a word or two. The drake's slice has its egg instead
	-- (drawn upright over the face, below), on a purple glow.
	for index, slice in Rewards.WHEEL do
		local about = Rewards.describe(slice.prize)
		local isEgg = index == EGG_SLICE
		local rare = not isEgg and Rewards.wheelChance(index) <= RARE_CHANCE
		table.insert(
			face,
			turned(scope, `Label{index}`, 100, (index - 0.5) * sliceAngle, 3, {
				if isEgg
					then glow(scope, {
						Position = UDim2.new(0.5, 0, 0, FACE_RADIUS - EGG_RADIUS),
						Size = 104,
						Color = DRAKE_HALO,
						Transparency = 0.62,
						ZIndex = 3,
					})
					else label(scope, {
						Name = "Icon",
						Position = UDim2.fromOffset(0, 10),
						Size = UDim2.new(1, 0, 0, 34),
						Text = about.icon,
						TextSize = 30,
						Stroke = 0,
						ZIndex = 3,
					}),
				-- (The drake's slice is named on a tag at its egg's foot, below.)
				if isEgg
					then nil
					else label(scope, {
						Name = "Words",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0.5, 0, 0, WORDS_MIDDLE),
						Size = UDim2.fromOffset(WORDS_LENGTH, 22),
						Rotation = -90,
						Text = Rewards.shortLabel(slice.prize),
						TextColor3 = if rare then GOLD_TEXT else WHITE,
						TextScaled = true,
						MaxTextSize = 17,
						Stroke = 2.5,
						ZIndex = 3,
					}),
			})
		)
	end

	scope = wheelScope

	-- Bulbs round the rim: every other one lit, swapping twice a second; while it spins, one in three, chasing round.
	local blink = scope:Computed(function(use)
		local time = use(clock)
		return if use(RewardsState.spinning) then math.floor(time * 14) else math.floor(time * 2)
	end)
	local bulbs = {}
	for k = 0, BULBS - 1 do
		local angle = math.rad(k * 360 / BULBS + 180 / BULBS)
		local r = WHEEL_SIZE / 2 - RIM / 2
		local lit = scope:Computed(function(use)
			local at = use(blink)
			if use(RewardsState.spinning) then
				return (k + at) % 3 == 0
			end
			return (k + at) % 2 == 0
		end)
		table.insert(
			bulbs,
			scope:New("Frame")({
				Name = "Bulb",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, math.sin(angle) * r, 0.5, -math.cos(angle) * r),
				Size = UDim2.fromOffset(13, 13),
				BackgroundColor3 = scope:Computed(function(use)
					return if use(lit) then BULB_ON else BULB_OFF
				end),
				ZIndex = 2,
				[Children] = { Widgets.round(scope), Widgets.border(scope, 2, EDGE) },
			})
		)
	end

	-- The drake's egg, upright wherever its slice has turned to.
	local egg = scope:New("Frame")({
		Name = "DrakeEgg",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = scope:Computed(function(use)
			local angle = math.rad(use(RewardsState.wheelAngle) + (EGG_SLICE - 0.5) * sliceAngle)
			return UDim2.new(0.5, math.sin(angle) * EGG_RADIUS, 0.5, -math.cos(angle) * EGG_RADIUS)
		end),
		Size = UDim2.fromOffset(EGG_SIZE.X, EGG_SIZE.Y),
		BackgroundTransparency = 1,
		ZIndex = 5,
		[Children] = {
			PetPictures.view(scope, {
				Name = "Picture",
				Size = UDim2.fromOffset(EGG_SIZE.X, EGG_SIZE.Y),
				Kind = Rewards.WHEEL_PET.egg,
				Egg = true,
				Zoom = 1.15,
				ZIndex = 5,
			}),
			RewardPictures.sparkle(scope, 0.9, 0.16, 0.3),
			-- Its name on a dark tag with a gold edge at its foot, upright with it.
			scope:New("Frame")({
				Name = "Tag",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.fromOffset(76, 18),
				BackgroundColor3 = rgb(46, 18, 70),
				BackgroundTransparency = 0.1,
				ZIndex = 6,
				[Children] = {
					Widgets.round(scope),
					Widgets.border(scope, 2, GOLD_TEXT),
					label(scope, {
						Name = "Label",
						Size = UDim2.fromScale(1, 1),
						Text = "DRAKE EGG",
						TextColor3 = GOLD_TEXT,
						TextScaled = true,
						MaxTextSize = 14,
						Stroke = 1.5,
						ZIndex = 6,
					}),
				},
			}),
		},
	})

	-- The pointer at the top, a red pin on a gold cap, pivoting from the cap: it clicks over each divider as the
	-- wheel spins under it.
	local pointer = scope:New("Frame")({
		Name = "Pointer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ZIndex = 7,
		Rotation = scope:Computed(function(use)
			if not use(RewardsState.spinning) then
				return 0
			end
			local phase = (use(RewardsState.wheelAngle) % sliceAngle) / sliceAngle
			return -26 * math.clamp((phase - 0.72) / 0.28, 0, 1)
		end),
		[Children] = {
			scope:New("Frame")({
				Name = "Pin",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(0, 22),
				Size = UDim2.fromOffset(38, 38),
				Rotation = 45,
				BackgroundColor3 = WHITE,
				ZIndex = 7,
				[Children] = {
					Widgets.corner(scope, 6),
					Widgets.gradient(scope, rgb(255, 100, 112), rgb(196, 22, 54), 45),
					Widgets.border(scope, 3.5, EDGE),
				},
			}),
			scope:New("Frame")({
				Name = "Cap",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(0, 4),
				Size = UDim2.fromOffset(40, 40),
				BackgroundColor3 = WHITE,
				ZIndex = 8,
				[Children] = {
					Widgets.round(scope),
					Widgets.gradient(scope, rgb(255, 240, 140), rgb(234, 140, 20)),
					Widgets.border(scope, 3.5, EDGE),
					disc(scope, "Gem", 18, WHITE, {
						Widgets.gradient(scope, rgb(255, 150, 160), rgb(200, 30, 60)),
						Widgets.border(scope, 2, EDGE),
					}),
				},
			}),
		},
	})

	-- The hub: a gold ring round a red button that says SPIN, pulsing while there is a spin to use.
	local hub = scope:New("TextButton")({
		Name = "Hub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(HUB, HUB),
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = WHITE,
		ZIndex = 6,
		[OnEvent("Activated")] = function()
			if peek(canSpin) then
				RewardsState.actions.spin()
			end
		end,
		[Children] = {
			Widgets.round(scope),
			Widgets.gradient(scope, rgb(255, 240, 140), rgb(230, 138, 18)),
			Widgets.border(scope, 4, EDGE),
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					return if use(canSpin) then 1 + 0.05 * wave(use(clock), 1.1) else 1
				end),
			}),
			disc(scope, "Button", HUB - 24, WHITE, {
				Widgets.gradient(scope, rgb(255, 104, 114), rgb(198, 24, 58)),
				Widgets.border(scope, 3, EDGE),
				label(scope, {
					Name = "Spin",
					Size = UDim2.fromScale(1, 1),
					Text = "SPIN",
					TextSize = 26,
					Stroke = 3,
					ZIndex = 6,
				}),
			}),
		},
	})

	return scope:New("Frame")({
		Name = "LuckyWheel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(210, 218),
		Size = UDim2.fromOffset(WHEEL_SIZE, WHEEL_SIZE),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
		[Children] = {
			Widgets.round(scope),
			Widgets.gradient(scope, rgb(255, 230, 110), rgb(222, 126, 16)),
			Widgets.border(scope, 4, EDGE),
			scope:New("Frame")({
				Name = "Bulbs",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 2,
				[Children] = bulbs,
			}),
			-- A dark ring between the rim and the slices.
			disc(scope, "Ring", FACE_RADIUS * 2 + 10, EDGE),
			-- The face turns; the rim, bulbs, egg, hub and pointer stay put.
			scope:New("Frame")({
				Name = "Face",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(FACE_RADIUS * 2, FACE_RADIUS * 2),
				BackgroundColor3 = EDGE,
				-- Turned frame by frame by RewardController while it spins.
				Rotation = RewardsState.wheelAngle,
				ZIndex = 3,
				[Children] = {
					Widgets.round(scope),
					face,
				},
			}),
			-- Over the spokes' ends, so the slices meet the rim in a clean circle.
			scope:New("Frame")({
				Name = "Edge",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(FACE_RADIUS * 2, FACE_RADIUS * 2),
				BackgroundTransparency = 1,
				ZIndex = 4,
				[Children] = { Widgets.round(scope), Widgets.border(scope, 4, EDGE) },
			}),
			egg,
			hub,
			pointer,
		},
	})
end

-- A chance as a percentage: "25%", "4.5%", "0.5%".
local function percent(chance: number): string
	local value = math.floor(chance * 1000 + 0.5) / 10
	return if value == math.floor(value) then `{value}%` else string.format("%.1f%%", value)
end

-- The jackpot: the drake's egg turning over purple rays, what it is and its chance.
local function jackpotCard(scope, clock)
	scope = Fusion.innerScope(scope)
	local pet = Rewards.WHEEL_PET
	return scope:New("Frame")({
		Name = "Jackpot",
		Position = UDim2.fromOffset(432, 10),
		Size = UDim2.fromOffset(356, 130),
		BackgroundColor3 = WHITE,
		ClipsDescendants = true,
		[Children] = {
			Widgets.corner(scope, 12),
			Widgets.gradient(scope, rgb(100, 48, 176), rgb(26, 12, 52)),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return DRAKE_GLOW:Lerp(GOLD_EDGE, 0.5 + 0.5 * wave(use(clock), 1.6))
				end),
				Thickness = 4,
			}),
			rays(scope, {
				Position = UDim2.new(0, 68, 0.5, 0),
				Length = 260,
				Count = 10,
				Thick = 22,
				Thin = 10,
				Color = rgb(214, 160, 255),
				Transparency = 0.4,
				Speed = 16,
				Clock = clock,
			}),
			glow(scope, {
				Position = UDim2.new(0, 68, 0.5, 0),
				Size = 124,
				Color = DRAKE_HALO,
				Transparency = 0.7,
			}),
			PetPictures.view(scope, {
				Name = "Egg",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 68, 0.5, 0),
				Size = UDim2.fromOffset(104, 120),
				Kind = pet.egg,
				Egg = true,
				Spin = 0.9,
			}),
			RewardPictures.sparkle(scope, 0.3, 0.2, 0.08),
			pill(scope, {
				Name = "Tag",
				Position = UDim2.fromOffset(140, 10),
				Size = UDim2.fromOffset(118, 26),
				Colors = StudPanel.GOLD,
				Text = "JACKPOT!",
				TextSize = 19,
			}),
			pill(scope, {
				Name = "Chance",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 10),
				Size = UDim2.fromOffset(72, 26),
				Colors = { rgb(255, 104, 112), rgb(200, 26, 58) },
				Text = percent(Rewards.wheelChance(EGG_SLICE)),
				TextSize = 19,
			}),
			label(scope, {
				Name = "Title",
				Position = UDim2.fromOffset(140, 40),
				Size = UDim2.fromOffset(206, 30),
				Text = string.upper(`{pet.name} Egg`),
				TextScaled = true,
				MaxTextSize = 26,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 3,
			}),
			label(scope, {
				Name = "Rarity",
				Position = UDim2.fromOffset(140, 70),
				Size = UDim2.fromOffset(206, 22),
				Text = `✨ {string.upper(pet.rarity)} ✨`,
				TextColor3 = CardBits.rarityColor(pet.rarity),
				TextScaled = true,
				MaxTextSize = 21,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 2.5,
			}),
			label(scope, {
				Name = "Note",
				Position = UDim2.fromOffset(140, 94),
				Size = UDim2.fromOffset(206, 30),
				Text = `🌋 In Magma Rain, {percent(pet.magmaChance)} are magma eggs!`,
				TextColor3 = SOFT,
				TextScaled = true,
				TextWrapped = true,
				MaxTextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Stroke = 1.5,
			}),
		},
	})
end

-- Every other prize as a chip in its slice's colour, with its chance.
local function prizeChips(scope)
	local chips = {
		scope:New("UIGridLayout")({
			CellSize = UDim2.fromOffset(174, 28),
			CellPadding = UDim2.fromOffset(8, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for index, slice in Rewards.WHEEL do
		if index == EGG_SLICE then
			continue
		end
		local about = Rewards.describe(slice.prize)
		local color = sliceColor(slice)
		local chance = Rewards.wheelChance(index)
		local rare = chance <= RARE_CHANCE
		table.insert(
			chips,
			scope:New("Frame")({
				Name = `Prize{index}`,
				-- The most likely first, the rare ones last.
				LayoutOrder = (1000 - slice.weight) * 100 + index,
				BackgroundColor3 = WHITE,
				[Children] = {
					Widgets.corner(scope, 8),
					Widgets.gradient(scope, color:Lerp(WHITE, 0.22), color:Lerp(BLACK, 0.22)),
					if rare then Widgets.border(scope, 3, GOLD_TEXT) else Widgets.border(scope, 2.5, EDGE),
					label(scope, {
						Name = "Icon",
						Position = UDim2.fromOffset(3, 0),
						Size = UDim2.fromOffset(28, 28),
						Text = about.icon,
						TextSize = 19,
						Stroke = 0,
					}),
					label(scope, {
						Name = "Prize",
						Position = UDim2.fromOffset(32, 0),
						Size = UDim2.new(1, -84, 1, 0),
						Text = prizeName(slice.prize),
						TextColor3 = if rare then GOLD_TEXT else WHITE,
						TextScaled = true,
						MaxTextSize = 15,
						TextXAlignment = Enum.TextXAlignment.Left,
						Stroke = 2,
					}),
					-- A twinkle on a rare one's corner.
					if rare
						then scope:New("Frame")({
							Name = "Twinkle",
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromOffset(4, 3),
							Size = UDim2.fromOffset(18, 18),
							BackgroundTransparency = 1,
							ZIndex = 2,
							[Children] = RewardPictures.sparkle(scope, 0.5, 0.5, 1),
						})
						else nil,
					scope:New("Frame")({
						Name = "Chance",
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -4, 0.5, 0),
						Size = UDim2.fromOffset(48, 21),
						BackgroundColor3 = BLACK,
						BackgroundTransparency = 0.5,
						[Children] = {
							Widgets.round(scope),
							label(scope, {
								Name = "Label",
								Size = UDim2.fromScale(1, 1),
								Text = percent(chance),
								TextSize = 14,
								Stroke = 1.5,
							}),
						},
					}),
				},
			})
		)
	end
	return scope:New("Frame")({
		Name = "Prizes",
		Position = UDim2.fromOffset(432, 146),
		Size = UDim2.fromOffset(356, 160),
		BackgroundTransparency = 1,
		[Children] = chips,
	})
end

local function wheelPanel(scope)
	scope = Fusion.innerScope(scope)
	local look = LOOKS.Wheel
	local open = isOpen(scope, RewardPanels.WHEEL)
	local clock = clockWhile(scope, open)
	local canSpin = scope:Computed(function(use)
		return use(RewardsState.spins) > 0 and not use(RewardsState.spinning)
	end)
	local buys = {}
	for index, id in { "WheelSpin1", "WheelSpin5", "WheelSpin15" } do
		local product = Rewards.ProductsById[id]
		table.insert(
			buys,
			StudPanel.button(scope, {
				Name = id,
				Position = UDim2.fromOffset((index - 1) * 121, 0),
				Size = UDim2.fromOffset(114, 48),
				Radius = 10,
				Colors = StudPanel.MAGENTA,
				Text = scope:Computed(function(use)
					return `+{product.spins}  {use(robuxText(scope, product))}`
				end),
				TextSize = 21,
				Stroke = 2.5,
				OnActivated = function()
					RewardsState.actions.buy(id)
				end,
			})
		)
	end
	-- The most spins for the Robux.
	table.insert(
		buys,
		pill(scope, {
			Name = "Best",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(2 * 121 + 100, 2),
			Size = UDim2.fromOffset(56, 22),
			Rotation = 12,
			Colors = StudPanel.GOLD,
			Text = "BEST!",
			TextSize = 15,
			ZIndex = 3,
		})
	)

	return StudPanel.frame(scope, {
		Name = "WheelPanel",
		Title = "LUCKY WHEEL",
		Icon = "🎡",
		Look = look,
		Width = PANEL_WIDTH,
		Height = PANEL_HEIGHT,
		BarHeight = BAR_HEIGHT,
		Visible = open,
		OnClose = close,
		Body = {
			rays(scope, {
				Position = UDim2.fromOffset(210, 218),
				Length = 700,
				Count = 14,
				Thick = 40,
				Thin = 18,
				Color = rgb(255, 214, 120),
				Transparency = 0.6,
				Speed = 7,
				Clock = clock,
			}),
			-- A shadow under the wheel.
			scope:New("Frame")({
				Name = "Shadow",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(216, 226),
				Size = UDim2.fromOffset(WHEEL_SIZE, WHEEL_SIZE),
				BackgroundColor3 = BLACK,
				BackgroundTransparency = 0.55,
				[Children] = { Widgets.round(scope) },
			}),
			wheel(scope, clock, canSpin),
			jackpotCard(scope, clock),
			prizeChips(scope),
			bigButton(scope, {
				Name = "Spin",
				Position = UDim2.fromOffset(432, 310),
				Size = UDim2.fromOffset(356, 62),
				Ready = canSpin,
				Clock = clock,
				Colors = scope:Computed(function(use)
					return if use(canSpin) then StudPanel.GREEN else StudPanel.GREY
				end),
				Text = scope:Computed(function(use)
					if use(RewardsState.spinning) then
						return "SPINNING..."
					elseif use(RewardsState.freeSpins) > 0 then
						return "🎡 FREE SPIN!"
					elseif use(RewardsState.spins) > 0 then
						return "🎡 SPIN!"
					end
					return `FREE SPIN IN {NumberFormat.duration(use(RewardsState.newDayIn))}`
				end),
				TextSize = 34,
				OnActivated = function()
					if peek(canSpin) then
						RewardsState.actions.spin()
					end
				end,
				-- How many spins are held, in a red badge on its corner.
				Children = scope:New("Frame")({
					Name = "Count",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -10, 0, 6),
					Size = UDim2.fromOffset(38, 38),
					BackgroundColor3 = WHITE,
					Visible = scope:Computed(function(use)
						return use(RewardsState.spins) > 0
					end),
					ZIndex = 3,
					[Children] = {
						Widgets.round(scope),
						Widgets.gradient(scope, rgb(255, 96, 106), rgb(206, 24, 56)),
						Widgets.border(scope, 3, EDGE),
						label(scope, {
							Name = "Label",
							Size = UDim2.fromScale(1, 1),
							Text = scope:Computed(function(use)
								return tostring(use(RewardsState.spins))
							end),
							TextSize = 22,
							Stroke = 2.5,
							ZIndex = 3,
						}),
					},
				}),
			}),
			scope:New("Frame")({
				Name = "Buy",
				Position = UDim2.fromOffset(432, 382),
				Size = UDim2.fromOffset(356, 48),
				BackgroundTransparency = 1,
				[Children] = buys,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The "YOU GOT!" pop-up

-- A tile for one prize won: its icon big (or the drake's egg in 3D, turning), its name and how long it lasts.
local function wonTile(scope, prize: Rewards.Prize)
	local about = Rewards.describe(prize)
	local colors = if prize.kind == "Boost" then BOOST_COLORS[prize.boost] else PRIZE_COLORS[prize.kind]
	local egg = prize.kind == "Egg"
	return scope:New("Frame")({
		Name = "Prize",
		BackgroundColor3 = WHITE,
		ZIndex = 42,
		[Children] = {
			Widgets.corner(scope, 12),
			Widgets.gradient(scope, colors[1], colors[2]),
			Widgets.border(scope, 3, EDGE),
			shine(scope),
			glow(scope, {
				Position = UDim2.fromScale(0.5, if egg then 0.4 else 0.36),
				Size = if egg then 180 else 90,
				Color = if egg then DRAKE_HALO else WHITE,
				Transparency = if egg then 0.66 else 0.8,
				ZIndex = 42,
			}),
			if egg
				then PetPictures.view(scope, {
					Name = "Egg",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.4),
					Size = UDim2.fromOffset(130, 150),
					Kind = Rewards.WHEEL_PET.egg,
					Egg = true,
					Spin = 1.2,
					ZIndex = 42,
				})
				else label(scope, {
					Name = "Icon",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.36),
					Size = UDim2.new(1, 0, 0, 60),
					Text = about.icon,
					TextSize = 52,
					Stroke = 0,
					ZIndex = 42,
				}),
			if egg
				then pill(scope, {
					Name = "Rarity",
					Position = UDim2.fromOffset(10, 10),
					Size = UDim2.fromOffset(110, 26),
					Colors = if prize.magma
						then { rgb(255, 170, 60), rgb(220, 60, 20) }
						else { rgb(206, 140, 255), rgb(120, 50, 220) },
					Text = if prize.magma then "🌋 MAGMA" else string.upper(Rewards.WHEEL_PET.rarity),
					TextSize = 18,
					ZIndex = 43,
				})
				else nil,
			label(scope, {
				Name = "Title",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, if egg then -30 else -26),
				Size = UDim2.new(1, -12, 0, if egg then 30 else 26),
				Text = prizeName(prize),
				TextScaled = true,
				MaxTextSize = if egg then 26 else 22,
				Stroke = 2.5,
				ZIndex = 42,
			}),
			label(scope, {
				Name = "Detail",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -8),
				Size = UDim2.new(1, -12, 0, 18),
				Text = if prize.kind == "Income" then "" else about.detail,
				TextColor3 = SOFT,
				TextScaled = true,
				MaxTextSize = 16,
				Stroke = 1.5,
				ZIndex = 42,
			}),
		},
	})
end

function RewardPanels.wonPopup(scope)
	scope = Fusion.innerScope(scope)
	local won = RewardsState.won
	local shown = scope:Computed(function(use)
		return use(won) ~= nil
	end)
	local clock = clockWhile(scope, shown)
	local prizes = scope:Computed(function(use)
		local value = use(won)
		return if value then value.prizes else {}
	end)
	-- One row of up to three tiles a row; the drake's egg gets a big one.
	local layout = scope:Computed(function(use)
		local list = use(prizes)
		local egg = false
		for _, prize in list do
			if prize.kind == "Egg" then
				egg = true
			end
		end
		local cell = if egg then Vector2.new(250, 230) else Vector2.new(164, 132)
		local columns = math.max(1, math.min(#list, 3))
		local rows = math.max(1, math.ceil(#list / 3))
		return {
			cell = cell,
			width = math.max(500, columns * cell.X + (columns - 1) * 12 + 60),
			tiles = rows * cell.Y + (rows - 1) * 12,
		}
	end)
	local TOP, BOTTOM = 124, 92
	local popup = scope:New("Frame")({
		Name = "Popup",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = scope:Computed(function(use)
			local now = use(layout)
			return UDim2.fromOffset(now.width, TOP + now.tiles + BOTTOM)
		end),
		BackgroundColor3 = WHITE,
		Visible = shown,
		ZIndex = 40,
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Spring(
					scope:Computed(function(use)
						return if use(shown) then 1 else 0.6
					end),
					30,
					0.6
				),
			}),
			Widgets.corner(scope, 14),
			Widgets.gradient(scope, rgb(96, 60, 170), rgb(38, 22, 80)),
			Widgets.border(scope, 4, EDGE),
			-- A burst of gold light behind it all, reaching out past its edges.
			rays(scope, {
				Position = UDim2.new(0.5, 0, 0, 70),
				Length = 900,
				Count = 16,
				Thick = 46,
				Thin = 20,
				Color = rgb(255, 226, 120),
				Transparency = 0.55,
				Speed = 9,
				Clock = clock,
				ZIndex = 40,
			}),
			-- A gold line just inside its edge.
			scope:New("Frame")({
				Name = "Trim",
				Position = UDim2.fromOffset(6, 6),
				Size = UDim2.new(1, -12, 1, -12),
				BackgroundTransparency = 1,
				ZIndex = 41,
				[Children] = { Widgets.corner(scope, 10), Widgets.border(scope, 3, GOLD_EDGE) },
			}),
			label(scope, {
				Name = "Heading",
				Position = UDim2.fromOffset(16, 14),
				Size = UDim2.new(1, -32, 0, 26),
				Text = scope:Computed(function(use)
					local value = use(won)
					return if value then value.heading else ""
				end),
				TextColor3 = SOFT,
				TextScaled = true,
				MaxTextSize = 22,
				Stroke = 2.5,
				ZIndex = 42,
			}),
			label(scope, {
				Name = "YouGot",
				Position = UDim2.fromOffset(16, 40),
				Size = UDim2.new(1, -32, 0, 64),
				Text = "YOU GOT!",
				TextColor3 = GOLD_TEXT,
				TextSize = 60,
				Stroke = 4,
				ZIndex = 42,
			}),
			RewardPictures.sparkle(scope, 0.14, 0.12, 0.07),
			RewardPictures.sparkle(scope, 0.88, 0.16, 0.05),
			scope:New("Frame")({
				Name = "Prizes",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, TOP),
				Size = scope:Computed(function(use)
					return UDim2.new(1, -40, 0, use(layout).tiles)
				end),
				BackgroundTransparency = 1,
				ZIndex = 42,
				[Children] = {
					scope:New("UIGridLayout")({
						CellSize = scope:Computed(function(use)
							local cell = use(layout).cell
							return UDim2.fromOffset(cell.X, cell.Y)
						end),
						CellPadding = UDim2.fromOffset(12, 12),
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					scope:ForValues(prizes, function(_use, tileScope, prize)
						return wonTile(tileScope, prize)
					end),
				},
			}),
			StudPanel.button(scope, {
				Name = "Ok",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -18),
				Size = UDim2.fromOffset(250, 58),
				Radius = 10,
				ZIndex = 42,
				Colors = StudPanel.GREEN,
				Text = "AWESOME!",
				TextSize = 32,
				Stroke = 3,
				OnActivated = function()
					won:set(nil)
				end,
			}),
		},
	})
	-- The world dimmed behind it (a tap there does nothing: AWESOME! closes it).
	return scope:New("Frame")({
		Name = "RewardWon",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = shown,
		ZIndex = 39,
		[Children] = {
			scope:New("TextButton")({
				Name = "Dim",
				Size = UDim2.fromScale(1, 1),
				AutoButtonColor = false,
				Text = "",
				BackgroundColor3 = Theme.BACKDROP,
				BackgroundTransparency = 0.4,
				ZIndex = 39,
			}),
			popup,
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The HUD: tiles and boost timers

-- The three tiles in a row in the top right corner.
function RewardPanels.tiles(scope)
	scope = Fusion.innerScope(scope)
	local function slot(props)
		return scope:New("Frame")({
			Name = props.Name,
			LayoutOrder = props.LayoutOrder,
			Size = UDim2.fromOffset(TILE, TILE + TILE_LABEL),
			BackgroundTransparency = 1,
			[Children] = {
				scope:New("Frame")({
					Name = "Holder",
					Size = UDim2.fromOffset(IconButton.TILE, IconButton.TILE),
					BackgroundTransparency = 1,
					[Children] = {
						scope:New("UIScale")({ Scale = TILE / IconButton.TILE }),
						IconButton.tile(scope, {
							Name = props.Name,
							LayoutOrder = props.LayoutOrder,
							Colors = props.Colors,
							Picture = props.Picture,
							Badge = props.Badge,
							Phase = props.LayoutOrder * 0.9 + 2,
							Activated = function()
								UiState.togglePanel(props.Panel)
							end,
						}),
					},
				}),
				label(scope, {
					Name = "Under",
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, TILE - 4),
					Size = UDim2.fromOffset(TILE + 10, TILE_LABEL + 2),
					Text = props.Under,
					TextColor3 = props.UnderColor,
					TextScaled = true,
					MaxTextSize = 17,
					Stroke = 2.5,
					ZIndex = 3,
				}),
			},
		})
	end
	local function readyColor(ready)
		return scope:Computed(function(use)
			return if use(ready) then GREEN_TEXT else WHITE
		end)
	end
	local dailyReady = RewardsState.dailyReady
	local giftReady = scope:Computed(function(use)
		return use(RewardsState.giftsReady) > 0
	end)
	local spinReady = scope:Computed(function(use)
		return use(RewardsState.spins) > 0
	end)
	return scope:New("Frame")({
		Name = "RewardTiles",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -TILES_SIDE, 0, TILES_TOP),
		Size = UDim2.fromOffset(TILE * 3 + TILE_GAP * 2, TILE + TILE_LABEL),
		BackgroundTransparency = 1,
		Visible = TutorialUi.hudShown(scope),
		[Children] = {
			TutorialUi.hudPop(scope),
			Widgets.list(scope, { FillDirection = Enum.FillDirection.Horizontal, Padding = TILE_GAP }),
			slot({
				Name = "Daily",
				LayoutOrder = 1,
				Colors = IconButton.Colors.Gold,
				Picture = HudIcons.calendar(scope),
				Panel = RewardPanels.DAILY,
				Badge = scope:Computed(function(use)
					return if use(dailyReady) then 1 else 0
				end),
				Under = scope:Computed(function(use)
					return if use(dailyReady) then "CLAIM!" else NumberFormat.duration(use(RewardsState.newDayIn))
				end),
				UnderColor = readyColor(dailyReady),
			}),
			slot({
				Name = "Gifts",
				LayoutOrder = 2,
				Colors = IconButton.Colors.Pink,
				Picture = HudIcons.gift(scope),
				Panel = RewardPanels.GIFTS,
				Badge = RewardsState.giftsReady,
				Under = scope:Computed(function(use)
					if use(giftReady) then
						return "CLAIM!"
					end
					local left = use(RewardsState.nextGiftIn)
					return if left then NumberFormat.clock(left) else "DONE!"
				end),
				UnderColor = readyColor(giftReady),
			}),
			slot({
				Name = "Spin",
				LayoutOrder = 3,
				Colors = IconButton.Colors.Violet,
				Picture = HudIcons.wheel(scope),
				Panel = RewardPanels.WHEEL,
				Badge = RewardsState.spins,
				Under = scope:Computed(function(use)
					if use(RewardsState.freeSpins) > 0 then
						return "FREE!"
					end
					local spins = use(RewardsState.spins)
					return if spins > 0 then `{spins} SPINS` else "SPIN"
				end),
				UnderColor = readyColor(spinReady),
			}),
		},
	})
end

-- The personal boosts running, as timers at the top left: under the server luck timer while one is up, otherwise in
-- its place.
function RewardPanels.boosts(scope)
	scope = Fusion.innerScope(scope)
	local pills = { Widgets.list(scope, { Padding = 6 }) }
	for order, kind in Rewards.BOOST_KINDS do
		local boost = scope:Computed(function(use)
			for _, entry in use(RewardsState.boosts) do
				if entry.kind == kind then
					return entry
				end
			end
			return nil
		end)
		local colors = BOOST_COLORS[kind]
		table.insert(
			pills,
			scope:New("Frame")({
				Name = kind,
				LayoutOrder = order,
				Size = UDim2.fromOffset(236, 34),
				BackgroundColor3 = WHITE,
				Visible = scope:Computed(function(use)
					return use(boost) ~= nil
				end),
				[Children] = {
					Widgets.round(scope),
					Widgets.gradient(scope, colors[1], colors[2]),
					Widgets.stroke(scope, 3),
					Widgets.text(scope, {
						Name = "Label",
						Text = scope:Computed(function(use)
							local entry = use(boost)
							if entry == nil then
								return ""
							end
							return `{Rewards.BOOST_ICONS[kind]} x{entry.multiplier} {BOOST_SHORT[kind]}  {NumberFormat.clock(
								entry.left
							)}`
						end),
						TextColor3 = WHITE,
						TextSize = 19,
						Stroke = 2.5,
					}),
				},
			})
		)
	end
	return scope:New("Frame")({
		Name = "Boosts",
		Position = scope:Computed(function(use)
			local luck = use(UiState.luck) > 1 and use(UiState.luckSeconds) > 0
			return UDim2.fromOffset(12, if luck then 60 else 10)
		end),
		Size = UDim2.fromOffset(236, 34 * 3 + 12),
		BackgroundTransparency = 1,
		[Children] = pills,
	})
end

-- The three panels, for the HUD to put over its backdrop.
function RewardPanels.build(scope)
	return {
		dailyPanel(scope),
		giftsPanel(scope),
		wheelPanel(scope),
	}
end

return RewardPanels
