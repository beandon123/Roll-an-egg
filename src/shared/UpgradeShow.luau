--!strict
-- The shows put on when a player upgrades their training stick or their pen (decided 5 Dec 2026, the owner: "Create
-- an animation for every time you upgrade your rolling stick and pen space, make it look excellent"). The client's
-- UpgradeController plays them; this module holds their timings and the maths of every movement, with no Roblox
-- objects, so Lune can test them.
--
-- The server marks each upgrade with the server time it happened: "PenUpgradedAt" on the plot (PlotService) and
-- "UpgradedAt" on its training stick's stand (TrainingService). Every device near it plays the show in the world, and
-- the owner's device also puts a splash on the screen.
--
--     The pen    two glowing sparks run from the gate round the fence, one each way, and meet at the back. The new
--                pen springs up out of the ground behind them, piece by piece, as they pass; its sandy floor spreads
--                out to the new size; a golden shockwave, fireworks, confetti and a banner with the pen's new name.
--     The stick  a flash and a geyser in the pool, and the new roller bursts up out of the water spinning, its posts
--                rising with it; a beam of light in the tier's colour, sparkles, and a banner with the tier's name.
--     The splash on the owner's screen: "PEN UPGRADED!" or "STICK UPGRADED!" in rainbow letters over turning rays,
--                the new name, its level, what it gives, and confetti falling down the screen.

local Plots = require(script.Parent.Plots)
local PenLooks = require(script.Parent.Config.PenLooks)
local Sticks = require(script.Parent.Config.Sticks)

local UpgradeShow = {}

-- A mark no older than this (seconds) when a device sees it change is played; an older one (a device that has only
-- just caught up with the plot) is not.
UpgradeShow.FRESH = 3
-- Devices further than this (studs) from the pen or the stick skip the show in the world (the owner still gets the
-- splash).
UpgradeShow.SHOW_DISTANCE = 420

UpgradeShow.PEN = {
	-- Seconds the two sparks take to run from the gate round the fence to the middle of the back.
	sweep = 1.5,
	-- Seconds a piece takes to spring up once the sparks reach it, and how far past its spot it shoots before settling
	-- (the "back" of the easing: 0 for none).
	rise = 0.55,
	overshoot = 1.6,
	-- Every piece starts this far under the ground past the top of the pen's tallest piece, so the whole pen keeps its
	-- shape as it comes up; never deeper than DEEPEST, never shallower than SHALLOWEST.
	extraDepth = 1,
	deepest = 30,
	shallowest = 4,
	-- The sparks: how high over the ground they run.
	sparkHeight = 2.5,
	-- Fireworks: how many (fewer in Performance Mode), the first one's time, and the time between launches.
	fireworks = 6,
	fireworksLite = 3,
	firstFirework = 0.45,
	fireworkGap = 0.3,
	-- The banner over the pen: when it pops up, and how long it stays.
	bannerAt = 0.3,
	bannerFor = 3.4,
	-- How high over the middle of the pen the banner floats.
	bannerHeight = 26,
}

UpgradeShow.STICK = {
	-- The new roller: when it starts up out of the pool, how long it takes, and how far past its axle it shoots (less
	-- with someone standing on it).
	riseAt = 0.12,
	rise = 0.75,
	overshoot = 1.8,
	riddenOvershoot = 0.6,
	-- Its posts come up first.
	postsAt = 0,
	postsRise = 0.5,
	-- Whole turns the roller makes as it comes up, slowing to a stop exactly where it would have been.
	spinTurns = 3,
	spinFor = 1.9,
	-- The beam of light: when it shoots up, how tall it is, and how long it shines.
	beamAt = 0.12,
	beamHeight = 70,
	beamFor = 1.4,
	-- The banner over the stand: when it pops up, how long it stays, and how high over the roller's top.
	bannerAt = 0.3,
	bannerFor = 3,
	bannerHeight = 12,
}

UpgradeShow.SPLASH = {
	-- Seconds the splash is on screen in all, popping in, then going.
	length = 3.4,
	popIn = 0.42,
	fadeOut = 0.45,
	-- Confetti falling down the screen.
	confetti = 40,
	confettiLite = 18,
	-- The splash takes the place of the upgrade's own one-line message ("Bigger pen! ..."), which arrives with it:
	-- the message up is taken down, and none shows for this long.
	hushToasts = 0.6,
	-- How far down the screen the card's middle is (a fraction): high enough to leave the world's show in sight.
	cardY = 0.3,
}

-- The rainbow the titles are lettered in, and the confetti coloured, as RGB 0-255.
UpgradeShow.RAINBOW = {
	{ 255, 90, 110 },
	{ 255, 159, 28 },
	{ 255, 217, 61 },
	{ 91, 227, 125 },
	{ 77, 178, 255 },
	{ 181, 123, 255 },
	{ 255, 122, 217 },
} :: { { number } }

-- The pen's colour in the show: gold.
UpgradeShow.PEN_COLOR = { 255, 204, 60 } :: { number }

----------------------------------------------------------------------------------------------------------------
-- Easing

local function clamp01(t: number): number
	return math.clamp(t, 0, 1)
end

-- Eases out past 1 and back ("back out"): starts fast, overshoots by about `overshoot` tenths, settles on 1.
function UpgradeShow.backOut(t: number, overshoot: number): number
	t = clamp01(t) - 1
	return 1 + (overshoot + 1) * t * t * t + overshoot * t * t
end

-- Eases out: fast, then slowing to a stop on 1.
function UpgradeShow.easeOut(t: number): number
	t = 1 - clamp01(t)
	return 1 - t * t * t
end

-- A pop: from nothing, past full size, back to 1, over `t` from 0 to 1.
function UpgradeShow.pop(t: number): number
	return UpgradeShow.backOut(t, 2.2)
end

-- Whether a mark (the server time an upgrade happened) is recent enough to play.
function UpgradeShow.isFresh(markedAt: unknown, now: number): boolean
	return typeof(markedAt) == "number" and now - markedAt <= UpgradeShow.FRESH and now - markedAt >= -1
end

----------------------------------------------------------------------------------------------------------------
-- The pen

-- How long a pen's show lasts.
function UpgradeShow.penLength(): number
	local pen = UpgradeShow.PEN
	return math.max(pen.sweep + pen.rise, pen.bannerAt + pen.bannerFor)
end

-- The sparks' road: from the middle of the gate along the front fence to a corner, down the side, and along the back
-- to its middle. Its length for a pen `width` deep (Plots.DEPTH across).
function UpgradeShow.roadLength(width: number): number
	return Plots.DEPTH + width
end

-- How far along the sparks' road a point of the pen is, (inward, along) as in Shared/Plots: the nearest point of the
-- fence's front, side or back, measured from the gate. Both sides of the pen are the same.
function UpgradeShow.roadDistance(width: number, inward: number, along: number): number
	local half = Plots.DEPTH / 2
	local across = math.abs(along)
	local toFront = math.abs(inward)
	local toSide = math.abs(across - half)
	local toBack = math.abs(inward - width)
	if toFront <= toSide and toFront <= toBack then
		return math.clamp(across, 0, half)
	elseif toSide <= toBack then
		return half + math.clamp(inward, 0, width)
	end
	return half + width + (half - math.clamp(across, 0, half))
end

-- When (seconds into the show) the sparks reach a point of the pen, and it starts to spring up.
function UpgradeShow.penDelay(width: number, inward: number, along: number): number
	return UpgradeShow.roadDistance(width, inward, along) / UpgradeShow.roadLength(width) * UpgradeShow.PEN.sweep
end

-- Where a spark is (inward, along) `t` seconds into the show: `side` 1 runs down the +along side, -1 the other.
function UpgradeShow.sparkAt(width: number, t: number, side: number): (number, number)
	local half = Plots.DEPTH / 2
	local distance = clamp01(t / UpgradeShow.PEN.sweep) * UpgradeShow.roadLength(width)
	if distance <= half then
		return 0, side * distance
	elseif distance <= half + width then
		return distance - half, side * half
	end
	return width, side * (half - (distance - half - width))
end

-- How deep under the ground the pen's pieces start, for a pen whose tallest piece reaches `top` studs above its floor.
function UpgradeShow.penDepth(top: number): number
	local pen = UpgradeShow.PEN
	return math.clamp(top + pen.extraDepth, pen.shallowest, pen.deepest)
end

-- How far above its own spot a piece of the new pen is `t` seconds into the show (negative: still under the ground),
-- when the sparks reach it at `delay` and it starts `depth` studs down. Exactly 0 once it has settled.
function UpgradeShow.penLift(t: number, delay: number, depth: number): number
	local pen = UpgradeShow.PEN
	local progress = (t - delay) / pen.rise
	if progress <= 0 then
		return -depth
	elseif progress >= 1 then
		return 0
	end
	return -depth * (1 - UpgradeShow.backOut(progress, pen.overshoot))
end

-- How deep (inward) the sandy floor is `t` seconds into the show: spreading from the old pen's size to the new one's
-- as the sparks go round.
function UpgradeShow.floorWidth(t: number, oldWidth: number, newWidth: number): number
	if t >= UpgradeShow.PEN.sweep then
		return newWidth
	end
	return oldWidth + (newWidth - oldWidth) * UpgradeShow.easeOut(t / UpgradeShow.PEN.sweep)
end

-- When each firework goes up, seconds into the show.
function UpgradeShow.fireworkTimes(lite: boolean): { number }
	local pen = UpgradeShow.PEN
	local times = {}
	for index = 1, if lite then pen.fireworksLite else pen.fireworks do
		table.insert(times, pen.firstFirework + (index - 1) * pen.fireworkGap * (if lite then 2 else 1))
	end
	return times
end

----------------------------------------------------------------------------------------------------------------
-- The stick

-- How long a stick's show lasts.
function UpgradeShow.stickLength(): number
	local stick = UpgradeShow.STICK
	return math.max(
		stick.riseAt + stick.rise,
		stick.spinFor,
		stick.beamAt + stick.beamFor,
		stick.bannerAt + stick.bannerFor
	)
end

-- How deep under its axle a tier's roller starts: its top just under the plaza, hidden in the pool's stand.
function UpgradeShow.rollerDepth(level: number): number
	return Sticks.axleHeight(level) + Sticks.tier(level).reach + 0.3
end

-- Where the new roller is `t` seconds into the show: how far above its axle (negative: still under the water), and
-- how far it has turned beyond where it would rest. It ends exactly on its axle, turned a whole number of times, so it
-- carries on from where it would have been.
function UpgradeShow.roller(t: number, level: number, ridden: boolean): (number, number)
	local stick = UpgradeShow.STICK
	local depth = UpgradeShow.rollerDepth(level)
	local progress = (t - stick.riseAt) / stick.rise
	local lift
	if progress <= 0 then
		lift = -depth
	elseif progress >= 1 then
		lift = 0
	else
		lift = -depth * (1 - UpgradeShow.backOut(progress, if ridden then stick.riddenOvershoot else stick.overshoot))
	end
	local turns = stick.spinTurns * 2 * math.pi
	local spin = if t >= stick.spinFor then turns else turns * UpgradeShow.easeOut(t / stick.spinFor)
	return lift, spin
end

-- How deep under its spot a post of the stand starts, and how far above its spot it is `t` seconds into the show.
function UpgradeShow.postsLift(t: number, level: number): number
	local stick = UpgradeShow.STICK
	local depth = Sticks.axleHeight(level) + 1.6
	local progress = (t - stick.postsAt) / stick.postsRise
	if progress <= 0 then
		return -depth
	elseif progress >= 1 then
		return 0
	end
	return -depth * (1 - UpgradeShow.backOut(progress, stick.overshoot))
end

----------------------------------------------------------------------------------------------------------------
-- What the banners and the splash say

export type Lines = {
	title: string,
	name: string,
	level: string,
	detail: string,
	-- The colour of the name, RGB 0-255.
	color: { number },
}

function UpgradeShow.penLines(level: number): Lines
	return {
		title = "PEN UPGRADED!",
		name = PenLooks.get(level).name,
		level = `LEVEL {math.clamp(level, 1, Plots.MAX_LEVEL)}`,
		detail = `Room for {Plots.eggCapacity(level)} eggs and {Plots.petCapacity(level)} pets`,
		color = UpgradeShow.PEN_COLOR,
	}
end

function UpgradeShow.stickLines(level: number): Lines
	local tier = Sticks.tier(level)
	return {
		title = "STICK UPGRADED!",
		name = tier.name,
		level = `LEVEL {tier.level}`,
		detail = `+{tier.perRep} Stamina a roll`,
		color = tier.color,
	}
end

-- A title lettered in the rainbow (RichText), skipping spaces.
function UpgradeShow.rainbowText(text: string): string
	local letters = {}
	local index = 0
	for _, code in utf8.codes(text) do
		local letter = utf8.char(code)
		if letter == " " then
			table.insert(letters, letter)
		else
			local color = UpgradeShow.RAINBOW[index % #UpgradeShow.RAINBOW + 1]
			index += 1
			table.insert(letters, `<font color="rgb({color[1]},{color[2]},{color[3]})">{letter}</font>`)
		end
	end
	return table.concat(letters)
end

return UpgradeShow
