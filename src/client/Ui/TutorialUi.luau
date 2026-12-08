-- What the tutorial for new players puts on screen (decided 3 Dec 2026, changed 4 Dec; Config/Tutorial).
-- TutorialController runs it and sets UiState; this only draws:
--     Skip           top right, for the whole tutorial: the first tap asks "Sure?", the second skips
--     The bubble     small, just under Skip, out of the way of the runway ahead (decided 4 Dec 2026: "keep the text
--                    bubbles but move them somewhere or make it block less of the screen"): one short line at a time.
--                    Tapping it shows the next line sooner; a little arrow shows when there is one
--     Hotbar arrow   bouncing over the bottom of the screen, where the caught egg waits in the hotbar
--     Pet splash     the first pet's name in big letters as it hatches
-- It also tucks the HUD's tabs and wallet away until the tutorial's end (hudShown, hudPop): only the stamina bar shows
-- at first, then they pop back in with a bounce.

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local TutorialUi = {}

local YOLK = Color3.fromRGB(255, 222, 70)
local YOLK_DEEP = Color3.fromRGB(255, 160, 30)
local SHELL = Color3.fromRGB(255, 250, 236)

-- Where the Skip button and the bubble under it sit, from the top right corner, and how wide the bubble is.
local EDGE = 14
local SKIP_HEIGHT = 48
local BUBBLE_GAP = 8
local BUBBLE_WIDTH = 320

-- How far the HUD's tucked-away parts are shrunk before they pop back in, and the spring they pop with (bouncy).
local TUCKED_SCALE = 0.3
local POP_SPEED = 22
local POP_DAMPING = 0.38

-- Whether the HUD's tabs and wallet show (not while the tutorial tucks them away).
function TutorialUi.hudShown(scope)
	return scope:Computed(function(use)
		return not use(UiState.tutorialHidesHud)
	end)
end

-- A UIScale for a tucked-away part of the HUD: small while hidden, so it bounces back to full size when it shows.
function TutorialUi.hudPop(scope)
	return scope:New("UIScale")({
		Scale = scope:Spring(
			scope:Computed(function(use)
				return if use(UiState.tutorialHidesHud) then TUCKED_SCALE else 1
			end),
			POP_SPEED,
			POP_DAMPING
		),
	})
end

-- The bubble: one short line, in a small white card under Skip that grows only as tall as its words.
local function bubble(scope)
	local squash = scope:Value(1)
	scope:Observer(UiState.tutorialLine):onChange(function()
		-- A little pop for every new line.
		squash:set(0.9)
		task.delay(0.06, function()
			squash:set(1)
		end)
	end)

	return scope:New("TextButton")({
		Name = "TutorialBubble",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -EDGE, 0, EDGE + SKIP_HEIGHT + BUBBLE_GAP),
		Size = UDim2.fromOffset(BUBBLE_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 26,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Theme.WHITE,
		Visible = scope:Computed(function(use)
			return use(UiState.tutorialLine) ~= ""
		end),
		[OnEvent("Activated")] = function()
			UiState.actions.nextTutorialLine()
		end,
		[Children] = {
			scope:New("UIScale")({ Scale = scope:Spring(squash, 40, 0.5) }),
			Widgets.corner(scope, 14),
			Widgets.border(scope, 3),
			-- Room on the right for the arrow.
			scope:New("UIPadding")({
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 26),
			}),
			Widgets.text(scope, {
				Name = "Line",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = UiState.tutorialLine,
				TextColor3 = Theme.INK,
				TextSize = 19,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 27,
			}),
			-- There is another line: tap for it.
			Widgets.text(scope, {
				Name = "More",
				AnchorPoint = Vector2.new(1, 1),
				Position = scope:Computed(function(use)
					return UDim2.new(1, 20 + math.sin(use(UiState.hudClock) * 8) * 2, 1, 2)
				end),
				Size = UDim2.fromOffset(18, 18),
				Text = "▶",
				TextColor3 = YOLK_DEEP,
				TextSize = 16,
				Visible = UiState.tutorialMore,
				ZIndex = 27,
			}),
		},
	})
end

-- Skip: tapped once it asks to be sure; tapped again, the tutorial ends.
local function skipButton(scope)
	return Widgets.button(scope, {
		Name = "SkipTutorial",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -EDGE, 0, EDGE),
		Size = UDim2.fromOffset(176, SKIP_HEIGHT),
		ZIndex = 26,
		Visible = scope:Computed(function(use)
			local step = use(UiState.tutorialStep)
			return step ~= "" and step ~= "Pet"
		end),
		Color = scope:Computed(function(use)
			return if use(UiState.tutorialSkipArmed) then Theme.CORAL else Theme.CARD
		end),
		Deep = scope:Computed(function(use)
			return if use(UiState.tutorialSkipArmed) then Theme.CORAL_DEEP else Theme.CARD_DEEP
		end),
		Text = scope:Computed(function(use)
			return if use(UiState.tutorialSkipArmed) then "Sure? Tap again" else "Skip tutorial"
		end),
		TextSize = 22,
		OnActivated = function()
			UiState.actions.skipTutorial()
		end,
	})
end

-- The arrow down to the hotbar, where the caught egg is.
local function hotbarArrow(scope)
	return scope:New("Frame")({
		Name = "HotbarArrow",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = scope:Computed(function(use)
			return UDim2.new(0.5, 0, 1, -112 + math.abs(math.sin(use(UiState.hudClock) * 5)) * -14)
		end),
		Size = UDim2.fromOffset(180, 92),
		BackgroundTransparency = 1,
		ZIndex = 26,
		Visible = UiState.tutorialHotbarArrow,
		[Children] = {
			Widgets.text(scope, {
				Name = "Label",
				Size = UDim2.new(1, 0, 0, 32),
				Font = Theme.TITLE_FONT,
				Text = "YOUR EGG!",
				TextColor3 = YOLK,
				TextSize = 28,
				Stroke = 3,
				ZIndex = 27,
			}),
			Widgets.text(scope, {
				Name = "Arrow",
				Position = UDim2.fromOffset(0, 30),
				Size = UDim2.new(1, 0, 0, 60),
				Font = Theme.TITLE_FONT,
				Text = "▼",
				TextColor3 = YOLK,
				TextSize = 60,
				Stroke = 4,
				ZIndex = 27,
			}),
		},
	})
end

-- "NEW PET!" and its name, big in the middle, as the first egg hatches.
local function petSplash(scope)
	local pop = scope:Spring(
		scope:Computed(function(use)
			return if use(UiState.tutorialSplash) ~= "" then 1 else 0.4
		end),
		26,
		0.45
	)
	return scope:New("Frame")({
		Name = "PetSplash",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(640, 150),
		BackgroundTransparency = 1,
		ZIndex = 26,
		Visible = scope:Computed(function(use)
			return use(UiState.tutorialSplash) ~= ""
		end),
		[Children] = {
			scope:New("UIScale")({ Scale = pop }),
			Widgets.text(scope, {
				Name = "Title",
				Size = UDim2.new(1, 0, 0, 56),
				Font = Theme.TITLE_FONT,
				Text = "NEW PET!",
				TextColor3 = SHELL,
				TextSize = 52,
				Stroke = 4,
				ZIndex = 27,
			}),
			Widgets.text(scope, {
				Name = "PetName",
				Position = UDim2.fromOffset(0, 58),
				Size = UDim2.new(1, 0, 0, 80),
				Font = Theme.TITLE_FONT,
				Text = UiState.tutorialSplash,
				TextColor3 = YOLK,
				TextSize = 72,
				Stroke = 5,
				ZIndex = 27,
			}),
		},
	})
end

function TutorialUi.build(scope)
	return {
		bubble(scope),
		skipButton(scope),
		hotbarArrow(scope),
		petSplash(scope),
	}
end

return TutorialUi
