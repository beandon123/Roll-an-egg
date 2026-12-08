-- The server events on screen (decided 1 Dec 2026: "would have an announcement on screen, perhaps a timer as well
-- showing the next event starting"; Config/Events).
--
--     Timer   bottom right, just above the day and night clock, always up: the next event's picture and name and
--             the time until it ("MAGMA RAIN", "in 12m 34s"), or, while one is on, its name and the time it has left
--             ("TITANIC EGG • Snow", "3m 12s left"), on a band tinted the event's colour (restyled 2 Dec 2026 after the
--             owner's reference).
--     Splash  a big title across the upper middle of the screen when an event begins (TITANIC EGG! / MAGMA RAIN!) or the
--             Titan egg is won, with a line under it saying what is happening. It pops in larger than it settles,
--             with a dark band behind it, and fades away after a few seconds.
-- A minute before an event begins, and when one ends, a line in the shiny announcements across the top says so
-- (UiState.showAnnouncement). The client's EventController fills in everything here; this only draws it.

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local EventBanner = {}

local scope = UiState.scope

-- (The splash keeps to the middle of the screen, clear of the tabs down both sides.)
-- Each event's colours: its name, and the glow and band of its timer while it is on.
-- ("Both": the two on at once, from the admin panel.)
EventBanner.Colors = {
	Titan = { text = Color3.fromRGB(255, 214, 70), glow = Color3.fromRGB(255, 170, 40) },
	MagmaRain = { text = Color3.fromRGB(255, 120, 50), glow = Color3.fromRGB(255, 60, 20) },
	Both = { text = Color3.fromRGB(255, 180, 60), glow = Color3.fromRGB(255, 110, 30) },
}
EventBanner.Icons = { Titan = "🥚", MagmaRain = "☄️", Both = "🥚☄️" }
EventBanner.Titles = { Titan = "TITANIC EGG", MagmaRain = "MAGMA RAIN", Both = "TITANIC EGG + MAGMA RAIN" }

-- What the timer shows (EventController sets these every few frames): the event it is about, whether it is on now,
-- the zone (for the Titan Egg while it is on), and whole seconds until it begins (or, while on, until it ends).
EventBanner.event = scope:Value("Titan")
EventBanner.running = scope:Value(false)
EventBanner.zone = scope:Value("")
EventBanner.seconds = scope:Value(0)

-- The splash up now: { title, line, event, shownAt, endsAt } (os.clock() times), or nil; and os.clock(), updated every
-- frame while it is up, which it pops in and fades out by.
export type Splash = { title: string, line: string, event: string, shownAt: number, endsAt: number }
EventBanner.splash = scope:Value(nil :: Splash?)
EventBanner.clock = scope:Value(0)

-- The splash pops in POP_SCALE times its size, settling over POP_TIME seconds, and fades over its last FADE_TIME.
local POP_SCALE = 1.5
local POP_TIME = 0.35
local FADE_TIME = 0.6
local SPLASH_TIME = 5.5

-- Puts a splash up for SPLASH_TIME seconds (in place of any already up).
function EventBanner.showSplash(event: string, title: string, line: string)
	local now = os.clock()
	EventBanner.clock:set(now)
	EventBanner.splash:set({ title = title, line = line, event = event, shownAt = now, endsAt = now + SPLASH_TIME })
end

local function colorsOf(event: string)
	return EventBanner.Colors[event] or EventBanner.Colors.Titan
end

-- The timer's two lines: the event's name, with where the Titanic eggs are while it is on ("TITANIC EGG • Snow", `zone`
-- being "Snow, Jungle" for two), and the time: "in 6m 16s" until it begins, or "3m 12s left" while it is on.
function EventBanner.timerTitle(event: string, running: boolean, zone: string): string
	local title = EventBanner.Titles[event] or event
	if running and zone ~= "" then
		return `{title} • {zone}`
	end
	return title
end

function EventBanner.timerCountdown(running: boolean, seconds: number): string
	local time = NumberFormat.countdown(math.max(0, seconds))
	return if running then `{time} left` else `in {time}`
end

-- The timer, after the owner's reference (2 Dec 2026): like the day and night clock under it, a band that fades out to
-- the left, here tinted the event's colour (stronger while it is on), the event's picture, its name small in its
-- colour, and the time big ("in 6m 16s"), white shading to the event's colour.
EventBanner.Bands = {
	Titan = Color3.fromRGB(196, 124, 14),
	MagmaRain = Color3.fromRGB(206, 40, 58),
	Both = Color3.fromRGB(204, 70, 32),
}

local function timer()
	local colors = scope:Computed(function(use)
		return colorsOf(use(EventBanner.event))
	end)
	return scope:New("Frame")({
		Name = "EventTimer",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -74),
		Size = UDim2.fromOffset(310, 64),
		BackgroundTransparency = 1,
		[Children] = {
			scope:New("Frame")({
				Name = "Band",
				Size = UDim2.fromScale(1, 1),
				BorderSizePixel = 0,
				ZIndex = 0,
				BackgroundColor3 = scope:Computed(function(use)
					return EventBanner.Bands[use(EventBanner.event)] or EventBanner.Bands.Titan
				end),
				BackgroundTransparency = scope:Computed(function(use)
					return if use(EventBanner.running) then 0 else 0.2
				end),
				[Children] = {
					-- Strongest at the right-hand end, gone by the left.
					scope:New("UIGradient")({
						Rotation = 180,
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 0.2),
							NumberSequenceKeypoint.new(0.55, 0.5),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
					-- A fine light line along its top edge, fading the same way.
					scope:New("Frame")({
						Name = "Line",
						Size = UDim2.new(1, 0, 0, 2),
						BackgroundColor3 = Theme.WHITE,
						BorderSizePixel = 0,
						[Children] = {
							scope:New("UIGradient")({
								Rotation = 180,
								Transparency = NumberSequence.new({
									NumberSequenceKeypoint.new(0, 0.35),
									NumberSequenceKeypoint.new(1, 1),
								}),
							}),
						},
					}),
				},
			}),
			Widgets.text(scope, {
				Name = "Icon",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 34, 0.5, 0),
				Size = UDim2.fromOffset(48, 46),
				Text = scope:Computed(function(use)
					return EventBanner.Icons[use(EventBanner.event)] or "⭐"
				end),
				TextSize = 38,
				-- (Two pictures while both events are on.)
				TextScaled = true,
				MaxTextSize = 38,
			}),
			Widgets.text(scope, {
				Name = "Title",
				Position = UDim2.fromOffset(92, 3),
				Size = UDim2.new(1, -100, 0, 22),
				Font = Theme.FONT,
				Text = scope:Computed(function(use)
					return EventBanner.timerTitle(
						use(EventBanner.event),
						use(EventBanner.running),
						use(EventBanner.zone)
					)
				end),
				TextColor3 = scope:Computed(function(use)
					return use(colors).text
				end),
				TextScaled = true,
				MaxTextSize = 20,
				Stroke = 2,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			scope:New("TextLabel")({
				Name = "Label",
				Position = UDim2.fromOffset(92, 23),
				Size = UDim2.new(1, -100, 0, 38),
				BackgroundTransparency = 1,
				Font = Theme.FONT,
				Text = scope:Computed(function(use)
					return EventBanner.timerCountdown(use(EventBanner.running), use(EventBanner.seconds))
				end),
				TextColor3 = Theme.WHITE,
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				[Children] = {
					scope:New("UITextSizeConstraint")({ MaxTextSize = 34 }),
					scope:New("UIStroke")({ Color = Theme.INK, Thickness = 3 }),
					-- White at the top, shading to a light tint of the event's colour at the bottom.
					scope:New("UIGradient")({
						Rotation = 90,
						Color = scope:Computed(function(use)
							return ColorSequence.new(Theme.WHITE, Theme.WHITE:Lerp(use(colors).text, 0.4))
						end),
					}),
				},
			}),
		},
	})
end

local function splash()
	local age = scope:Computed(function(use)
		local current = use(EventBanner.splash)
		return if current then use(EventBanner.clock) - current.shownAt else 0
	end)
	local fade = scope:Computed(function(use)
		local current = use(EventBanner.splash)
		if current == nil then
			return 1
		end
		return math.clamp((use(EventBanner.clock) - (current.endsAt - FADE_TIME)) / FADE_TIME, 0, 1)
	end)
	local colors = scope:Computed(function(use)
		local current = use(EventBanner.splash)
		return colorsOf(if current then current.event else "Titan")
	end)
	return scope:New("Frame")({
		Name = "EventSplash",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.new(1, 0, 0, 150),
		BackgroundTransparency = 1,
		ZIndex = 26,
		Visible = scope:Computed(function(use)
			return use(EventBanner.splash) ~= nil
		end),
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					local t = math.clamp(use(age) / POP_TIME, 0, 1)
					return 1 + (POP_SCALE - 1) * (1 - t) ^ 3
				end),
			}),
			-- A dark band across the screen behind it, fading out at both ends.
			scope:New("Frame")({
				Name = "Band",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.64, 1),
				BackgroundColor3 = Theme.BACKDROP,
				BackgroundTransparency = scope:Computed(function(use)
					return 0.35 + 0.65 * use(fade)
				end),
				ZIndex = 26,
				[Children] = {
					scope:New("UIGradient")({
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.2, 0),
							NumberSequenceKeypoint.new(0.8, 0),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				},
			}),
			scope:New("TextLabel")({
				Name = "Title",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 10),
				Size = UDim2.new(0.58, 0, 0, 84),
				BackgroundTransparency = 1,
				Font = Theme.TITLE_FONT,
				Text = scope:Computed(function(use)
					local current = use(EventBanner.splash)
					return if current then current.title else ""
				end),
				TextColor3 = Theme.WHITE,
				TextScaled = true,
				TextTransparency = fade,
				ZIndex = 27,
				[Children] = {
					scope:New("UITextSizeConstraint")({ MaxTextSize = 78 }),
					scope:New("UIStroke")({
						Color = Theme.INK,
						Thickness = 4,
						Transparency = fade,
					}),
					-- Bright at the top to the event's colour at the bottom.
					scope:New("UIGradient")({
						Rotation = 90,
						Color = scope:Computed(function(use)
							local event = use(colors)
							return ColorSequence.new(Color3.new(1, 1, 0.92):Lerp(event.text, 0.35), event.glow)
						end),
					}),
				},
			}),
			scope:New("TextLabel")({
				Name = "Line",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 98),
				Size = UDim2.new(0.56, 0, 0, 40),
				BackgroundTransparency = 1,
				Font = Theme.FONT,
				Text = scope:Computed(function(use)
					local current = use(EventBanner.splash)
					return if current then current.line else ""
				end),
				TextColor3 = Theme.WHITE,
				TextScaled = true,
				TextTransparency = fade,
				ZIndex = 27,
				[Children] = {
					scope:New("UITextSizeConstraint")({ MaxTextSize = 30 }),
					scope:New("UIStroke")({ Color = Theme.INK, Thickness = 2.5, Transparency = fade }),
				},
			}),
		},
	})
end

-- The timer and the splash, for the HUD (Ui/Hud).
function EventBanner.build(_scope)
	return { timer(), splash() }
end

-- Whether the splash is up (and still needs EventController to move its clock on).
function EventBanner.splashUp(): boolean
	return Fusion.peek(EventBanner.splash) ~= nil
end

return EventBanner
