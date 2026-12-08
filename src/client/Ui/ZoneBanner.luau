-- The zone pop-up (decided 2 Dec 2026, from the owner's reference: "instead of physical signs at each zone, a pop up of
-- information, the recommended stamina, title, emoji"). As the player enters a zone, across the top of the screen:
--
--     a dark band with fine lines along its edges, fading out at both ends, and on it the zone's name in gold-to-orange
--     letters with its emoji after it ("Forest 🌲");
--     under it, "Recommended: ⚡ 500 Stamina", the stamina its easiest eggs need (Zones.recommendedStamina), the
--     amount in sky blue.
--
-- It slides down into place as it fades in, stays a few seconds, and fades away. The client's ZoneController says
-- when; this only draws it. It took the place of the arches with signs over each zone's start (Map/Scenery's gate,
-- shelved: Zones.GATES).

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")
local Zones = Load.shared("Config", "Zones")

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local ZoneBanner = {}

local scope = UiState.scope

-- How tall it stands (the HUD keeps short messages below it while it is up), and how wide its band is.
ZoneBanner.HEIGHT = 104
local WIDTH = 760
local TITLE_HEIGHT = 58
-- Seconds it stays up, fading in over FADE_IN (sliding SLIDE pixels down into place) and out over FADE_OUT.
ZoneBanner.SHOW_TIME = 4.5
local FADE_IN = 0.3
local FADE_OUT = 0.7
local SLIDE = 14

local GOLD_TOP = Color3.fromRGB(255, 236, 120)
local GOLD_BOTTOM = Color3.fromRGB(255, 140, 30)
local TITLE_OUTLINE = Color3.fromRGB(46, 24, 8)
local AMOUNT_COLOR = Color3.fromRGB(96, 200, 255)

-- The pop-up up now ({ zone, shownAt, endsAt }, os.clock() times), or nil; and os.clock(), moved on every frame
-- while it is up (ZoneController), which it fades in and out by.
export type Shown = { zone: number, shownAt: number, endsAt: number }
ZoneBanner.current = scope:Value(nil :: Shown?)
ZoneBanner.clock = scope:Value(0)
-- Whether it is up (the HUD moves short messages below it).
ZoneBanner.up = scope:Computed(function(use)
	return use(ZoneBanner.current) ~= nil
end)

-- What it says for a zone: its name, its emoji, and the stamina it recommends ("500 Stamina"), or, for a zone with no
-- eggs yet, "Eggs coming soon".
function ZoneBanner.texts(zoneId: number): { title: string, emoji: string, amount: string, recommended: boolean }
	local zone = Zones.List[zoneId]
	if zone == nil then
		return { title = "", emoji = "", amount = "", recommended = false }
	end
	local stamina = Zones.recommendedStamina(zoneId)
	return {
		title = zone.name,
		emoji = zone.emoji,
		amount = if stamina then `{NumberFormat.abbreviate(stamina)} Stamina` else "Eggs coming soon",
		recommended = stamina ~= nil,
	}
end

-- Puts a zone's pop-up up (in place of any already up). `now` is os.clock(), by default the time now.
function ZoneBanner.show(zoneId: number, now: number?)
	now = now or os.clock()
	ZoneBanner.clock:set(now)
	ZoneBanner.current:set({ zone = zoneId, shownAt = now, endsAt = now + ZoneBanner.SHOW_TIME })
end

-- Moves its clock on, and takes it down once its time is up. `now` is os.clock().
function ZoneBanner.tick(now: number)
	local current = Fusion.peek(ZoneBanner.current)
	if current == nil then
		return
	end
	if now >= current.endsAt then
		ZoneBanner.current:set(nil)
	else
		ZoneBanner.clock:set(now)
	end
end

-- Text with a thick dark outline, as wide as its words (so the words of a line sit side by side, centred).
local function words(props)
	return scope:New("TextLabel")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.fromOffset(0, props.Height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Theme.FONT,
		Text = props.Text,
		TextColor3 = props.Color or Theme.WHITE,
		TextSize = props.TextSize,
		TextTransparency = props.Fade,
		Visible = props.Visible,
		ZIndex = 21,
		[Children] = {
			if props.Outline ~= false
				then scope:New("UIStroke")({
					Color = props.OutlineColor or Theme.INK,
					Thickness = props.Thickness or 3,
					Transparency = props.Fade,
				})
				else nil,
			props.Gradient,
		},
	})
end

-- A fine line along an edge of the band, fading out at both ends like it.
local function edgeLine(name: string, y: number, fade)
	return scope:New("Frame")({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Color3.fromRGB(26, 20, 36),
		BorderSizePixel = 0,
		BackgroundTransparency = scope:Computed(function(use)
			return 0.15 + 0.85 * use(fade)
		end),
		ZIndex = 20,
		[Children] = {
			scope:New("UIGradient")({
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.15, 0),
					NumberSequenceKeypoint.new(0.85, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		},
	})
end

-- The pop-up, for the HUD (Ui/Hud). `top(use)` says how far down the screen it goes (below any rare-egg alert lines).
function ZoneBanner.build(_scope, top: (any) -> number)
	local texts = scope:Computed(function(use)
		local current = use(ZoneBanner.current)
		return ZoneBanner.texts(if current then current.zone else 1)
	end)
	local age = scope:Computed(function(use)
		local current = use(ZoneBanner.current)
		return if current then use(ZoneBanner.clock) - current.shownAt else 0
	end)
	-- 0 while fully shown, 1 while gone.
	local fade = scope:Computed(function(use)
		local current = use(ZoneBanner.current)
		if current == nil then
			return 1
		end
		local fadingIn = 1 - math.clamp(use(age) / FADE_IN, 0, 1)
		local fadingOut = math.clamp((use(ZoneBanner.clock) - (current.endsAt - FADE_OUT)) / FADE_OUT, 0, 1)
		return math.max(fadingIn, fadingOut)
	end)
	local slide = scope:Computed(function(use)
		local t = math.clamp(use(age) / FADE_IN, 0, 1)
		return -SLIDE * (1 - t) ^ 2
	end)

	return scope:New("Frame")({
		Name = "ZoneBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = scope:Computed(function(use)
			return UDim2.new(0.5, 0, 0, top(use) + use(slide))
		end),
		Size = UDim2.fromOffset(WIDTH, ZoneBanner.HEIGHT),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Visible = ZoneBanner.up,
		[Children] = {
			-- The band behind the name, between its two fine lines.
			scope:New("Frame")({
				Name = "Band",
				Size = UDim2.new(1, 0, 0, TITLE_HEIGHT),
				BackgroundColor3 = Color3.fromRGB(58, 52, 70),
				BorderSizePixel = 0,
				BackgroundTransparency = scope:Computed(function(use)
					return 0.4 + 0.6 * use(fade)
				end),
				ZIndex = 20,
				[Children] = {
					scope:New("UIGradient")({
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.18, 0),
							NumberSequenceKeypoint.new(0.82, 0),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				},
			}),
			edgeLine("TopLine", 0, fade),
			edgeLine("BottomLine", TITLE_HEIGHT, fade),

			-- "Forest 🌲"
			scope:New("Frame")({
				Name = "Title",
				Size = UDim2.new(1, 0, 0, TITLE_HEIGHT),
				BackgroundTransparency = 1,
				ZIndex = 21,
				[Children] = {
					scope:New("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 14),
					}),
					words({
						Name = "ZoneName",
						LayoutOrder = 1,
						Height = TITLE_HEIGHT,
						TextSize = 46,
						Text = scope:Computed(function(use)
							return use(texts).title
						end),
						Fade = fade,
						OutlineColor = TITLE_OUTLINE,
						Thickness = 3.5,
						-- Gold at the top to orange at the bottom.
						Gradient = scope:New("UIGradient")({
							Rotation = 90,
							Color = ColorSequence.new(GOLD_TOP, GOLD_BOTTOM),
						}),
					}),
					words({
						Name = "Emoji",
						LayoutOrder = 2,
						Height = TITLE_HEIGHT,
						TextSize = 40,
						Text = scope:Computed(function(use)
							return use(texts).emoji
						end),
						Fade = fade,
						Outline = false,
					}),
				},
			}),

			-- "Recommended: ⚡ 500 Stamina"
			scope:New("Frame")({
				Name = "Stat",
				Position = UDim2.fromOffset(0, TITLE_HEIGHT + 4),
				Size = UDim2.new(1, 0, 0, ZoneBanner.HEIGHT - TITLE_HEIGHT - 4),
				BackgroundTransparency = 1,
				ZIndex = 21,
				[Children] = {
					scope:New("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 8),
					}),
					words({
						Name = "Label",
						LayoutOrder = 1,
						Height = 40,
						TextSize = 32,
						Text = "Recommended:",
						Visible = scope:Computed(function(use)
							return use(texts).recommended
						end),
						Fade = fade,
					}),
					words({
						Name = "Icon",
						LayoutOrder = 2,
						Height = 40,
						TextSize = 30,
						Text = "⚡",
						Visible = scope:Computed(function(use)
							return use(texts).recommended
						end),
						Fade = fade,
						Outline = false,
					}),
					words({
						Name = "Amount",
						LayoutOrder = 3,
						Height = 40,
						TextSize = 32,
						Text = scope:Computed(function(use)
							return use(texts).amount
						end),
						Color = scope:Computed(function(use)
							return if use(texts).recommended then AMOUNT_COLOR else Theme.WHITE
						end),
						Fade = fade,
					}),
				},
			}),
		},
	})
end

return ZoneBanner
