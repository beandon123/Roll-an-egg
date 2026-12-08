-- The on-screen HUD, built with Fusion. It only reads UiState; controllers change UiState and the HUD follows.
--
-- Layout (phones first): luck boost top left, and under it the player's own boosts from the reward systems
-- (Ui/RewardPanels); the Daily, Gifts and Spin tiles in a row in the top right corner; Shop, Index and Settings tabs on the left edge; the wallet bottom left
-- (the "x2 Stamina" quick-buy on top, then Max Stamina, dollars, and the Friend Boost at the bottom); the Eggs, Pets and Ride
-- tabs on the right edge (Ui/Panels; the left tabs are wide coloured bars with a picture and a name, the right ones
-- square wooden tiles, Ui/IconButton); stamina and claim meters bottom centre (and, while rolling on the training
-- stick, its card and 2x bubbles: Ui/TrainingUi); the day and night clock bottom right, the server events' timer above
-- it (Ui/EventBanner). At the top in the middle, a small Plot button that takes the player to their own plot; under
-- it, shiny white lines when a Secret or rarer egg spawns ("Secret spawned in Volcano!"), one beneath another; under them, as the player enters a zone, its name and recommended stamina
-- (Ui/ZoneBanner); short messages (toasts) below those. The Shop and Settings panels (and the reward panels) open in
-- the middle over a dimmed backdrop.

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local NumberFormat = Load.shared("NumberFormat")
local Shop = Load.shared("Config", "Shop")

local EventBanner = require(script.Parent.EventBanner)
local HudIcons = require(script.Parent.HudIcons)
local IconButton = require(script.Parent.IconButton)
local IndexPanel = require(script.Parent.IndexPanel)
local Panels = require(script.Parent.Panels)
local ReviveUi = require(script.Parent.ReviveUi)
local RewardPanels = require(script.Parent.RewardPanels)
local SettingsPanel = require(script.Parent.SettingsPanel)
local ShopPanel = require(script.Parent.ShopPanel)
local StationPanels = require(script.Parent.StationPanels)
local Theme = require(script.Parent.Theme)
local TrainingUi = require(script.Parent.TrainingUi)
local TutorialUi = require(script.Parent.TutorialUi)
local UiState = require(script.Parent.UiState)
local WelcomeBack = require(script.Parent.WelcomeBack)
local Widgets = require(script.Parent.Widgets)
local ZoneBanner = require(script.Parent.ZoneBanner)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local WHITE = Color3.new(1, 1, 1)
local PANEL = Theme.WELL
local STAMINA_COLOR = Color3.fromRGB(90, 200, 255)
local CLAIM_COLOR = Color3.fromRGB(120, 230, 120)
local DANGER_COLOR = Color3.fromRGB(255, 95, 95)
local WARNING_COLOR = Color3.fromRGB(255, 160, 50)

-- The design is laid out for a 720-pixel-tall screen and scaled to fit others.
local REFERENCE_HEIGHT = 720

-- Short messages (toasts) sit this far down the screen, or just below the rare-egg alert when it reaches further.
local TOAST_TOP = 96

-- The Plot button at the top in the middle (4 Dec 2026), PLOT_TOP pixels down.
local PLOT_TOP = 6

-- The rare-egg alert: lines of shiny white text across the top of the screen, starting ANNOUNCE_TOP pixels down (just
-- under the Plot button),
-- each LINE_HEIGHT tall with LINE_GAP between them, and clear of the luck boost timer at the top left
-- (ANNOUNCE_SIDE_ROOM pixels kept free at each side). Text shrinks to fit a narrow screen.
local ANNOUNCE_TOP = PLOT_TOP + IconButton.SMALL_BAR_HEIGHT + 6
local LINE_HEIGHT = 40
local LINE_GAP = 2
local LINE_TEXT_SIZE = 34
local ANNOUNCE_SIDE_ROOM = 260
-- Pearly white letters with a dark outline (so they read against the bright fog), and a white glint, tinged warm
-- at its edges, that sweeps across them every SHINE_PERIOD seconds, taking SHINE_SWEEP seconds to cross.
local PEARL = Color3.fromRGB(214, 222, 242)
local GLINT_EDGE = Color3.fromRGB(255, 248, 226)
local LINE_OUTLINE = Color3.fromRGB(24, 18, 48)
local LINE_OUTLINE_TRANSPARENCY = 0.05
local SHINE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, PEARL),
	ColorSequenceKeypoint.new(0.38, PEARL),
	ColorSequenceKeypoint.new(0.46, GLINT_EDGE),
	ColorSequenceKeypoint.new(0.5, WHITE),
	ColorSequenceKeypoint.new(0.54, GLINT_EDGE),
	ColorSequenceKeypoint.new(0.62, PEARL),
	ColorSequenceKeypoint.new(1, PEARL),
})
local SHINE_TILT = 20
local SHINE_PERIOD = 1.4
local SHINE_SWEEP = 0.7
-- A new line pops in POP_SCALE times its size and settles over POP_TIME seconds; each fades out over its last
-- FADE_TIME seconds.
local POP_SCALE = 1.3
local POP_TIME = 0.3
local FADE_TIME = 0.5

local Hud = {}

local function corner(scope, radius: number)
	return scope:New("UICorner")({ CornerRadius = UDim.new(0, radius) })
end

local function outline(scope)
	return scope:New("UIStroke")({ Color = Theme.INK, Thickness = 2.5 })
end

-- A progress bar with text over it. `Fill` is a state object from 0 to 1.
local function bar(scope, props)
	return scope:New("Frame")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = props.Size,
		Visible = props.Visible,
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.1,
		[Children] = {
			corner(scope, 10),
			outline(scope),
			scope:New("Frame")({
				Name = "Fill",
				BackgroundColor3 = props.FillColor,
				Size = scope:Computed(function(use)
					return UDim2.fromScale(math.clamp(use(props.Fill), 0, 1), 1)
				end),
				[Children] = { corner(scope, 10) },
			}),
			scope:New("TextLabel")({
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
				Font = Theme.FONT,
				Text = props.Text,
				TextColor3 = WHITE,
				TextSize = 16,
				[Children] = { scope:New("UIStroke")({ Color = Theme.INK, Thickness = 1.5 }) },
			}),
		},
	})
end

-- A tab on the left edge of the screen: a wide coloured bar with its picture and its name (Ui/IconButton, after the
-- owner's reference of 30 Nov 2026). It opens its panel, or closes it if it is open.
local function tab(scope, props)
	return IconButton.bar(scope, {
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Colors = props.Colors,
		Picture = props.Picture,
		Text = props.Name,
		Badge = props.Badge,
		Phase = props.LayoutOrder * 1.3,
		Activated = function()
			UiState.togglePanel(props.Name)
		end,
	})
end

-- Whether `position` (in screen pixels) is on something drawn over the backdrop: an open panel, or a popup over it.
local function overBackdrop(backdrop: GuiObject, position: Vector2): boolean
	local parent = backdrop.Parent
	if parent == nil then
		return false
	end
	for _, child in parent:GetChildren() do
		if child ~= backdrop and child:IsA("GuiObject") and child.Visible and child.ZIndex > backdrop.ZIndex then
			local topLeft, size = child.AbsolutePosition, child.AbsoluteSize
			local inside = position.X >= topLeft.X
				and position.X <= topLeft.X + size.X
				and position.Y >= topLeft.Y
				and position.Y <= topLeft.Y + size.Y
			if inside then
				return true
			end
		end
	end
	return false
end

-- A dark band that fades out across the screen, behind the wallet's rows and the day and night timer. `fromRight`
-- makes it darkest at its right-hand end.
local function fadeBand(scope, props)
	return scope:New("Frame")({
		Name = props.Name or "Band",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		BackgroundColor3 = Theme.BACKDROP,
		BorderSizePixel = 0,
		ZIndex = 0,
		[Children] = {
			scope:New("UIGradient")({
				Rotation = if props.fromRight then 180 else 0,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(0.55, 0.55),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
			-- A fine light line along its top edge, fading the same way.
			scope:New("Frame")({
				Name = "Line",
				Size = UDim2.new(1, 0, 0, 2),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				[Children] = {
					scope:New("UIGradient")({
						Rotation = if props.fromRight then 180 else 0,
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 0.35),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				},
			}),
		},
	})
end

-- The wallet at the bottom left: its width, and the height of its Max Stamina and dollars rows (made slimmer, and the
-- eggs row taken out, on 2 Dec 2026: the owner found it took up too much space).
local WALLET_WIDTH = 300
local ROW_HEIGHT = 44
local ROW_GAP = 6
local FRIEND_ROW_HEIGHT = 34

-- One row of the wallet at the bottom left: a big outlined number on a dark band, with an icon before it and (for
-- stamina and dollars) a green "+" after it that opens the shop at `ShopSection` (or, with `OnAdd`, does that
-- instead). `Under` is a small line of text below the number.
local function walletRow(scope, props)
	local height = props.Height or ROW_HEIGHT
	return scope:New("Frame")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.fromOffset(WALLET_WIDTH, height + (if props.Under then 16 else 0)),
		BackgroundTransparency = 1,
		[Children] = {
			fadeBand(scope, { Size = UDim2.new(1, 0, 0, height) }),
			scope:New("Frame")({
				Name = "Content",
				Size = UDim2.new(1, 0, 0, height),
				BackgroundTransparency = 1,
				[Children] = {
					Widgets.padding(scope, 0, 14),
					Widgets.list(scope, {
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = 8,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					}),
					props.Icon,
					Widgets.text(scope, {
						Name = "Value",
						LayoutOrder = 2,
						Size = UDim2.fromOffset(0, height),
						AutomaticSize = Enum.AutomaticSize.X,
						Font = Theme.FONT,
						Text = props.Value,
						TextColor3 = Theme.WHITE,
						TextSize = props.TextSize or 34,
						Stroke = 3,
						TextXAlignment = Enum.TextXAlignment.Left,
					}),
					if props.ShopSection or props.OnAdd
						then Widgets.button(scope, {
							Name = "Add",
							LayoutOrder = 3,
							Size = UDim2.fromOffset(props.AddSize or 38, props.AddSize or 38),
							Color = Theme.GREEN,
							Deep = Theme.GREEN_DEEP,
							Radius = UDim.new(0, 9),
							Text = "+",
							TextColor3 = Theme.WHITE,
							TextSize = (props.AddSize or 38) - 8,
							Stroke = 2.5,
							OnActivated = function()
								if props.OnAdd then
									props.OnAdd()
								else
									UiState.openShop(props.ShopSection)
								end
							end,
						})
						else nil,
				},
			}),
			if props.Under
				then Widgets.text(scope, {
					Name = "Under",
					Position = UDim2.fromOffset(20, height - 4),
					Size = UDim2.new(1, -20, 0, 20),
					Font = Theme.FONT,
					Text = props.Under,
					TextColor3 = props.UnderColor or Theme.WHITE,
					TextSize = 18,
					Stroke = 2,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
				else nil,
		},
	})
end

-- An emoji for the left end of a wallet row.
local function emojiIcon(scope, emoji: string, size: number?)
	return Widgets.text(scope, {
		Name = "Icon",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(size or 38, size or 38),
		Text = emoji,
		TextSize = (size or 38) - 6,
	})
end

-- How far down the screen the toast goes: below the rare-egg alert's lines, when they reach past TOAST_TOP, and below
-- the zone's name while it is up (Ui/ZoneBanner).
function Hud.toastTop(lineCount: number, zoneBannerUp: boolean?): number
	local top = math.max(TOAST_TOP, Hud.announceBottom(lineCount) + 6)
	if zoneBannerUp then
		top = math.max(top, Hud.announceBottom(lineCount) + ZoneBanner.HEIGHT + 10)
	end
	return top
end

-- Where the rare-egg alert's lines end, down the screen; the zone's name goes just below them.
function Hud.announceBottom(lineCount: number): number
	return ANNOUNCE_TOP + lineCount * (LINE_HEIGHT + LINE_GAP)
end

-- Opens Roblox's own invite window, where the player picks friends to ask to join them (the Friend Boost's "+").
-- Where Roblox does not allow invites (in Studio, or for this account), a short message says so instead.
local function inviteFriends()
	task.spawn(function()
		local player = Players.LocalPlayer
		local ok, canInvite = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if ok and canInvite then
			pcall(function()
				SocialService:PromptGameInvite(player)
			end)
		else
			UiState.showToast("Invites can't be sent from here right now", Color3.fromRGB(255, 190, 90), 3)
		end
	end)
end

-- The quick-buy for "Double your Max Stamina" (decided 2 Dec 2026, from the owner's reference "x2 Lasso Power  ONLY
-- 9"): always on screen, on top of the wallet at the bottom left (moved there from the top left the same day, at the
-- owner's request), until Max Stamina has been doubled all the way. A rainbow banner naming the multiplier the next
-- purchase reaches ("x2 Stamina", then "x4 Stamina" once x2 is bought, up to "x1024 Stamina") with a lightning bolt
-- poking out of its corner, and "ONLY <Robux> 9" under it: one tap asks the server for the next doubling, the same as
-- the shop's Buy button (the server shows Roblox's purchase prompt).
local DEAL_WIDTH = 220
local DEAL_BANNER = 44
local DEAL_PRICE = 26
local DEAL_GREEN = Color3.fromRGB(122, 255, 64)
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
	ColorSequenceKeypoint.new(0.18, Color3.fromRGB(255, 160, 40)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 232, 50)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 90)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(60, 200, 255)),
	ColorSequenceKeypoint.new(0.82, Color3.fromRGB(110, 110, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 90, 220)),
})

local function staminaDeal(scope)
	local multiplier = UiState.staminaMultiplier
	local nextStep = scope:Computed(function(use)
		return Shop.StaminaDoublings[math.min(use(multiplier) * 2, Shop.MAX_STAMINA_MULTIPLIER)]
	end)
	local squash = scope:Value(1)
	local press = scope:Spring(squash, 45, 0.55)
	local button = scope:New("TextButton")({
		Name = "Button",
		-- Lined up with the numbers in the rows under it.
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.fromOffset(DEAL_WIDTH, DEAL_BANNER + DEAL_PRICE),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		[OnEvent("Activated")] = function()
			squash:set(0.9)
			task.delay(0.08, function()
				squash:set(1)
			end)
			Net.RequestPurchase:FireServer(Shop.STAMINA_DOUBLING_ID)
		end,
		[Children] = {
			-- A gentle throb, so it catches the eye, and a squash when pressed.
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					return use(press) * (1 + 0.025 * math.sin(use(UiState.hudClock) * 3.2))
				end),
			}),
			scope:New("Frame")({
				Name = "Banner",
				Size = UDim2.new(1, 0, 0, DEAL_BANNER),
				BackgroundColor3 = Theme.WHITE,
				[Children] = {
					corner(scope, 12),
					scope:New("UIStroke")({ Color = Theme.INK, Thickness = 3 }),
					scope:New("UIGradient")({ Color = RAINBOW }),
					-- A soft shine across its top half.
					scope:New("Frame")({
						Name = "Shine",
						Position = UDim2.fromOffset(4, 3),
						Size = UDim2.new(1, -8, 0.42, 0),
						BackgroundColor3 = Theme.WHITE,
						BackgroundTransparency = 0.7,
						[Children] = { corner(scope, 9) },
					}),
					Widgets.text(scope, {
						Name = "Title",
						Position = UDim2.fromOffset(42, 0),
						Size = UDim2.new(1, -48, 1, 0),
						Font = Theme.FONT,
						Text = scope:Computed(function(use)
							return `x{use(nextStep).to} Stamina`
						end),
						TextColor3 = Theme.WHITE,
						TextScaled = true,
						MaxTextSize = 28,
						Stroke = 3,
					}),
				},
			}),
			Widgets.text(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(-8, -12),
				Size = UDim2.fromOffset(54, 54),
				Rotation = -14,
				ZIndex = 3,
				Text = "⚡",
				TextSize = 46,
			}),
			Widgets.text(scope, {
				Name = "Price",
				Position = UDim2.fromOffset(0, DEAL_BANNER),
				Size = UDim2.new(1, 0, 0, DEAL_PRICE),
				Font = Theme.FONT,
				Text = scope:Computed(function(use)
					local step = use(nextStep)
					local price = use(UiState.prices)["StaminaDoubling" .. step.to] or step.robux
					return `ONLY {Theme.ROBUX}{price}`
				end),
				TextColor3 = DEAL_GREEN,
				TextSize = 24,
				Stroke = 3,
			}),
		},
	})
	return scope:New("Frame")({
		Name = "StaminaDeal",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(WALLET_WIDTH, DEAL_BANNER + DEAL_PRICE),
		BackgroundTransparency = 1,
		Visible = scope:Computed(function(use)
			return use(multiplier) < Shop.MAX_STAMINA_MULTIPLIER
		end),
		[Children] = { button },
	})
end

-- One line of the rare-egg alert: shiny white letters with a dark outline and a glint sweeping across them. It pops
-- in a little larger than it settles, and fades out at the end of its time.
local function announcementLine(scope, line: UiState.Announcement)
	local age = scope:Computed(function(use)
		return use(UiState.announceClock) - line.shownAt
	end)
	local fade = scope:Computed(function(use)
		return math.clamp((use(UiState.announceClock) - (line.endsAt - FADE_TIME)) / FADE_TIME, 0, 1)
	end)
	return scope:New("TextLabel")({
		Name = "Line",
		LayoutOrder = line.id,
		Size = UDim2.new(1, 0, 0, LINE_HEIGHT),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = line.text,
		TextColor3 = WHITE,
		TextScaled = true,
		TextTransparency = fade,
		ZIndex = 25,
		[Children] = {
			scope:New("UITextSizeConstraint")({ MaxTextSize = LINE_TEXT_SIZE }),
			scope:New("UIStroke")({
				Color = LINE_OUTLINE,
				Thickness = 3,
				Transparency = scope:Computed(function(use)
					return LINE_OUTLINE_TRANSPARENCY + (1 - LINE_OUTLINE_TRANSPARENCY) * use(fade)
				end),
			}),
			-- The glint: the gradient slides from off the left end to off the right, then waits for the next one.
			scope:New("UIGradient")({
				Color = SHINE,
				Rotation = SHINE_TILT,
				Offset = scope:Computed(function(use)
					local sweep = math.clamp((math.max(0, use(age)) % SHINE_PERIOD) / SHINE_SWEEP, 0, 1)
					return Vector2.new(-1 + 2 * sweep, 0)
				end),
			}),
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					local t = math.clamp(use(age) / POP_TIME, 0, 1)
					return 1 + (POP_SCALE - 1) * (1 - t) ^ 3
				end),
			}),
		},
	})
end

function Hud.mount(playerGui: Instance)
	local scope = UiState.scope

	local uiScale = scope:Value(1)
	local function updateScale()
		local camera = Workspace.CurrentCamera
		if camera then
			uiScale:set(math.clamp(camera.ViewportSize.Y / REFERENCE_HEIGHT, 0.6, 1.4))
		end
	end
	updateScale()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	local staminaFill = scope:Computed(function(use)
		local max = use(UiState.maxStamina)
		return if max > 0 then use(UiState.stamina) / max else 0
	end)

	local staminaText = scope:Computed(function(use)
		return `Stamina  {NumberFormat.abbreviate(use(UiState.stamina))} / {NumberFormat.abbreviate(
			use(UiState.maxStamina)
		)}`
	end)

	local claimText = scope:Computed(function(use)
		if use(UiState.rideClaimed) then
			return `{use(UiState.rideTitle)} claimed!`
		end
		local percent = math.floor(use(UiState.claimProgress) * 100)
		if use(UiState.rideDoomed) then
			return `{use(UiState.rideTitle)}  {percent}%  - not enough stamina!`
		end
		return `Claiming {use(UiState.rideTitle)}  {percent}%`
	end)

	local claimColor = scope:Computed(function(use)
		return if use(UiState.rideDoomed) then DANGER_COLOR else CLAIM_COLOR
	end)

	-- Behind the open panel: dims the world, and closes the panel when clicked outside it. Clicks on the panel
	-- itself (its title, its background, the gaps between its cards) reach this too, since panels are frames and
	-- Roblox hands a click to the top button under it, so they are let through here (fixed 30 Nov 2026: clicking
	-- anywhere in the Shop used to close it).
	local backdrop: GuiObject
	backdrop = scope:New("TextButton")({
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 15,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Theme.BACKDROP,
		BackgroundTransparency = 0.45,
		Visible = scope:Computed(function(use)
			return use(UiState.openPanel) ~= nil
		end),
		[OnEvent("Activated")] = function(input: InputObject?)
			if input and overBackdrop(backdrop, Vector2.new(input.Position.X, input.Position.Y)) then
				return
			end
			UiState.openPanel:set(nil)
		end,
	})

	return scope:New("ScreenGui")({
		Name = "Hud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
		[Children] = {
			scope:New("Frame")({
				Name = "Root",
				BackgroundTransparency = 1,
				-- UIScale shrinks or grows everything; dividing the size keeps the frame filling the screen.
				Size = scope:Computed(function(use)
					return UDim2.fromScale(1 / use(uiScale), 1 / use(uiScale))
				end),
				[Children] = {
					scope:New("UIScale")({ Scale = uiScale }),

					-- Top left: the server luck boost, while one is running.
					scope:New("Frame")({
						Name = "Luck",
						Position = UDim2.fromOffset(12, 10),
						Size = UDim2.fromOffset(236, 42),
						Visible = scope:Computed(function(use)
							return use(UiState.luck) > 1 and use(UiState.luckSeconds) > 0
						end),
						BackgroundColor3 = Theme.WHITE,
						[Children] = {
							Widgets.round(scope),
							Widgets.gradient(scope, Theme.Sections.Luck.light, Theme.Sections.Luck.deep),
							Widgets.stroke(scope, 3),
							Widgets.text(scope, {
								Name = "Label",
								Text = scope:Computed(function(use)
									local clock = NumberFormat.clock(use(UiState.luckSeconds))
									return `🍀 x{use(UiState.luck)} LUCK  {clock}`
								end),
								TextColor3 = Theme.WHITE,
								TextSize = 22,
								Stroke = 2.5,
							}),
						},
					}),

					-- Top left, under the luck: the player's own boosts (money, training, hatching), while any run.
					RewardPanels.boosts(scope),

					-- Top right corner: the Daily, Gifts and Spin tiles (Ui/RewardPanels), the admin button under them.
					RewardPanels.tiles(scope),

					-- Top middle: the Plot button, which takes the player to their own plot (TeleportService). Tucked
					-- away during the tutorial, like the tabs.
					scope:New("Frame")({
						Name = "PlotButton",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, PLOT_TOP),
						Size = UDim2.fromOffset(IconButton.SMALL_BAR_WIDTH, IconButton.SMALL_BAR_HEIGHT),
						BackgroundTransparency = 1,
						Visible = TutorialUi.hudShown(scope),
						[Children] = {
							TutorialUi.hudPop(scope),
							IconButton.smallBar(scope, {
								Name = "Plot",
								Colors = IconButton.Colors.Orange,
								Picture = HudIcons.house(scope),
								Text = "Plot",
								Phase = 0.6,
								Activated = function()
									Net.GoToPlot:FireServer()
								end,
							}),
						},
					}),

					-- Left edge: the tabs that open the panels, one above another (tucked away during the tutorial:
					-- Ui/TutorialUi).
					scope:New("Frame")({
						Name = "Tabs",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 10, 0.42, 0),
						Size = UDim2.fromOffset(IconButton.BAR_WIDTH, IconButton.BAR_HEIGHT * 3 + IconButton.GAP * 2),
						BackgroundTransparency = 1,
						Visible = TutorialUi.hudShown(scope),
						[Children] = {
							TutorialUi.hudPop(scope),
							Widgets.list(scope, { Padding = IconButton.GAP }),
							tab(scope, {
								Name = "Shop",
								LayoutOrder = 1,
								Colors = IconButton.Colors.Lime,
								Picture = HudIcons.bag(scope),
							}),
							-- The Index (Ui/IndexPanel), with a count of the rewards waiting to be claimed.
							tab(scope, {
								Name = "Index",
								LayoutOrder = 2,
								Colors = IconButton.Colors.Sky,
								Picture = HudIcons.book(scope),
								Badge = IndexPanel.claimableCount,
							}),
							tab(scope, {
								Name = "Settings",
								LayoutOrder = 3,
								Colors = IconButton.Colors.Purple,
								Picture = HudIcons.gear(scope),
							}),
						},
					}),

					-- Bottom left: the "x2 Stamina" quick-buy on top, then Max Stamina, dollars (with what the pen
					-- earns a second under them) and the Friend Boost at the bottom, each on a dark band. "+" opens the
					-- shop at that section; the Friend Boost's opens Roblox's invite window. (The count of eggs held
					-- was taken out on 2 Dec 2026, at the owner's request.)
					scope:New("Frame")({
						Name = "Wallet",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 0, 1, -12),
						Size = UDim2.fromOffset(WALLET_WIDTH, 240),
						BackgroundTransparency = 1,
						Visible = TutorialUi.hudShown(scope),
						[Children] = {
							TutorialUi.hudPop(scope),
							Widgets.list(scope, {
								Padding = ROW_GAP,
								VerticalAlignment = Enum.VerticalAlignment.Bottom,
							}),
							-- One tap doubles Max Stamina again.
							staminaDeal(scope),
							walletRow(scope, {
								Name = "Stamina",
								LayoutOrder = 1,
								Icon = emojiIcon(scope, "⚡"),
								Value = scope:Computed(function(use)
									return NumberFormat.abbreviate(use(UiState.maxStamina))
								end),
								ShopSection = "Stamina",
							}),
							walletRow(scope, {
								Name = "Dollars",
								LayoutOrder = 2,
								Value = scope:Computed(function(use)
									return "$" .. NumberFormat.abbreviate(math.floor(use(UiState.dollars)))
								end),
								ShopSection = "Dollars",
								Under = scope:Computed(function(use)
									local income = use(UiState.income)
									return if income > 0 then `+${NumberFormat.abbreviate(income)}/s` else ""
								end),
								UnderColor = Color3.fromRGB(140, 255, 120),
							}),
							-- "Friend Boost: 20%" (decided 2 Dec 2026, from the owner's reference): what friends in the
							-- server add to the pen's earnings (the server's FriendService), with a "+" to invite more.
							walletRow(scope, {
								Name = "FriendBoost",
								LayoutOrder = 3,
								Height = FRIEND_ROW_HEIGHT,
								TextSize = 22,
								Value = scope:Computed(function(use)
									return `Friend Boost: {use(UiState.friendBoost)}%`
								end),
								AddSize = 28,
								OnAdd = inviteFriends,
							}),
						},
					}),

					-- Bottom right: the day and night clock. By day a moon and the time until night; by night a sun
					-- and the time until sunrise.
					scope:New("Frame")({
						Name = "DayNight",
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.new(1, 0, 1, -12),
						Size = UDim2.fromOffset(260, 56),
						BackgroundTransparency = 1,
						[Children] = {
							fadeBand(scope, { Size = UDim2.fromScale(1, 1), fromRight = true }),
							Widgets.text(scope, {
								Name = "Icon",
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.new(0, 34, 0.5, 0),
								Size = UDim2.fromOffset(46, 46),
								Text = scope:Computed(function(use)
									return if use(UiState.isDay) then "🌙" else "☀️"
								end),
								TextSize = 38,
							}),
							Widgets.text(scope, {
								Name = "Label",
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -16, 0.5, 0),
								Size = UDim2.new(1, -110, 1, 0),
								Font = Theme.FONT,
								Text = scope:Computed(function(use)
									return `in {NumberFormat.countdown(use(UiState.dayNightSeconds))}`
								end),
								TextColor3 = Theme.WHITE,
								TextSize = 34,
								Stroke = 3,
								TextXAlignment = Enum.TextXAlignment.Left,
							}),
						},
					}),

					-- The server events: the timer just above the day and night clock, and the big splash as one
					-- begins (Ui/EventBanner).
					EventBanner.build(scope),

					-- Entering a zone: its name and the stamina it calls for, across the top (Ui/ZoneBanner), just
					-- below any rare-egg alert lines.
					ZoneBanner.build(scope, function(use)
						return Hud.announceBottom(#use(UiState.announcements)) + 4
					end),

					-- Messages such as "CLAIMED!".
					scope:New("TextLabel")({
						Name = "Toast",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scope:Computed(function(use)
							return UDim2.new(0.5, 0, 0, Hud.toastTop(#use(UiState.announcements), use(ZoneBanner.up)))
						end),
						Size = UDim2.new(0.9, 0, 0, 40),
						BackgroundTransparency = 1,
						Font = Enum.Font.FredokaOne,
						Text = UiState.toastText,
						TextColor3 = UiState.toastColor,
						TextSize = 32,
						TextStrokeTransparency = 0,
						Visible = UiState.toastVisible,
						-- Above the panels, so purchase messages show while the shop is open.
						ZIndex = 30,
					}),

					-- Secret and rarer eggs: "Secret spawned in Volcano!" in shiny white letters across the top,
					-- each new one beneath the others, while a sparkle sounds (see the client's EggController).
					scope:New("Frame")({
						Name = "Announcements",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, ANNOUNCE_TOP),
						Size = UDim2.new(
							1,
							-2 * ANNOUNCE_SIDE_ROOM,
							0,
							UiState.MAX_ANNOUNCEMENTS * (LINE_HEIGHT + LINE_GAP)
						),
						BackgroundTransparency = 1,
						Visible = scope:Computed(function(use)
							return #use(UiState.announcements) > 0
						end),
						ZIndex = 25,
						[Children] = {
							scope:New("UIListLayout")({
								Padding = UDim.new(0, LINE_GAP),
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								SortOrder = Enum.SortOrder.LayoutOrder,
							}),
							scope:ForValues(UiState.announcements, function(_, lineScope, line)
								return announcementLine(lineScope, line)
							end),
						},
					}),

					-- While leaping: land on an egg before the time runs out.
					scope:New("TextLabel")({
						Name = "Leap",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -120),
						Size = UDim2.fromOffset(380, 40),
						BackgroundTransparency = 1,
						Font = Enum.Font.FredokaOne,
						Text = scope:Computed(function(use)
							return string.format("Land on an egg!  %.1f", use(UiState.leapSecondsLeft))
						end),
						TextColor3 = WARNING_COLOR,
						TextSize = 30,
						TextStrokeTransparency = 0,
						Visible = UiState.leaping,
					}),

					-- Bottom centre: claim meter (while riding) above the stamina bar.
					scope:New("Frame")({
						Name = "Meters",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -14),
						Size = UDim2.fromOffset(380, 96),
						BackgroundTransparency = 1,
						[Children] = {
							scope:New("UIListLayout")({
								Padding = UDim.new(0, 6),
								SortOrder = Enum.SortOrder.LayoutOrder,
								VerticalAlignment = Enum.VerticalAlignment.Bottom,
							}),
							scope:New("TextLabel")({
								Name = "RideHint",
								LayoutOrder = 1,
								Size = UDim2.new(1, 0, 0, 18),
								BackgroundTransparency = 1,
								Font = Theme.FONT,
								Text = scope:Computed(function(use)
									if use(UiState.rideClaimed) then
										return "In your inventory  -  keep rolling, or jump to leap off"
									end
									return "Steer left / right  -  Jump to leap off"
								end),
								TextColor3 = WHITE,
								TextSize = 14,
								TextStrokeTransparency = 0.3,
								Visible = UiState.riding,
							}),
							bar(scope, {
								Name = "Claim",
								LayoutOrder = 2,
								Size = UDim2.new(1, 0, 0, 30),
								Visible = UiState.riding,
								Fill = UiState.claimProgress,
								FillColor = claimColor,
								Text = claimText,
							}),
							bar(scope, {
								Name = "Stamina",
								LayoutOrder = 3,
								Size = UDim2.new(1, 0, 0, 26),
								Fill = staminaFill,
								FillColor = STAMINA_COLOR,
								Text = staminaText,
							}),
						},
					}),

					-- While rolling on the training stick: its card above the stamina bar, and the 2x bubbles.
					TrainingUi.hud(scope),

					-- Panels, over a backdrop that closes them when tapped outside them.
					backdrop,
					ShopPanel.build(scope),
					SettingsPanel.build(scope),
					IndexPanel.build(scope),
					-- Daily Rewards, Playtime Gifts and the Lucky Wheel.
					RewardPanels.build(scope),
					-- The Trails stall, Sell stall and fuse machine panels (hidden until a station is used).
					StationPanels.build(scope),
					-- The training stick's upgrade panel (from the sign beside the stick).
					TrainingUi.panel(scope),

					-- Right edge: the Bag, Eggs, Pets and Ride tabs, and the panels they open.
					Panels.build(scope),

					-- The tutorial: its Skip button with the bubble under it, the arrow to the hotbar, and the first
					-- pet's name as it hatches (Ui/TutorialUi).
					TutorialUi.build(scope),

					-- Over everything: the revive offer after a missed leap, and the Welcome Back popup with the
					-- offline earnings.
					ReviveUi.build(scope),
					WelcomeBack.build(scope),
					-- What a daily reward, gift or spin just gave.
					RewardPanels.wonPopup(scope),
					-- What the Golem Eggs just bought opened into.
					ShopPanel.buildOpened(scope),
				},
			}),
		},
	})
end

return Hud
