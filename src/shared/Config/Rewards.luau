--!strict
-- The three reward systems (asked for by the owner, 5 Dec 2026), and every number in them:
--
-- * Daily rewards: a 7-day loop, one reward a day (the day turns over at midnight UTC). Missing a day loses
--   nothing: the next login gives the next day's reward (proposed). After day 7 it starts again at day 1.
-- * Playtime gifts: a gift every 5 minutes of play, 12 of them up to an hour. They count play since the first login
--   of the day (UTC) and start again at the first login of a new day, never in the middle of a session (proposed).
--   Robux unlocks the next gift at once, or all of them.
-- * The Lucky Wheel: one free spin a day, more bought with Robux or won (a playtime gift, the day 7 chest, a spin
--   that lands on +1 Spin). Its prizes are boosts, money, revives and, very rarely, the egg of the Obsidian Drake, a
--   pet only the wheel gives.
--
-- Every number here is proposed unless it says decided. Pure data (no Roblox APIs) so the test runner can load it
-- outside Studio. The rules are in Logic/Rewards; RewardService runs them.

local Rewards = {}

----------------------------------------------------------------------------------------------------------------
-- Prizes

-- A personal boost (Logic/Rewards): it multiplies what the player's pen earns (Money), the Max Stamina each roll on
-- the training stick adds (Training) or how fast the eggs in their pen grow (Hatch). Each multiplier keeps its own
-- timer: winning one that is running adds its time on top, and the strongest running one counts (like server luck).
-- Boosts stop while the player is offline and carry on when they come back.
export type BoostKind = "Money" | "Training" | "Hatch"
Rewards.BOOST_KINDS = { "Money", "Training", "Hatch" } :: { BoostKind }

-- One thing a reward gives:
--     Income   dollars: `minutes` of what the player's pen earns a second right now (at least MIN_INCOME a second)
--     Boost    a personal boost, `multiplier` times for `duration` seconds
--     Luck     server luck for everyone (Shared/LuckBoost, like the shop's), `multiplier` times for `duration` seconds
--     Revives  revives (Logic/Revives)
--     Spins    spins of the Lucky Wheel
--     Egg      the egg of the wheel's own pet (WHEEL_PET), to put down in the pen and hatch like any other; `magma`
--              only on one already won, to show that it came out a magma egg
export type Prize =
	{ kind: "Income", minutes: number }
	| { kind: "Boost", boost: BoostKind, multiplier: number, duration: number }
	| { kind: "Luck", multiplier: number, duration: number }
	| { kind: "Revives", amount: number }
	| { kind: "Spins", amount: number }
	| { kind: "Egg", magma: boolean? }

-- The least dollars a second an Income prize counts, so a player with an empty pen still gets something.
Rewards.MIN_INCOME = 2

local MINUTE = 60

local function income(minutes: number): Prize
	return { kind = "Income", minutes = minutes }
end
local function boost(kind: BoostKind, multiplier: number, minutes: number): Prize
	return { kind = "Boost", boost = kind, multiplier = multiplier, duration = minutes * MINUTE }
end
local function luck(multiplier: number, minutes: number): Prize
	return { kind = "Luck", multiplier = multiplier, duration = minutes * MINUTE }
end

----------------------------------------------------------------------------------------------------------------
-- Daily rewards

-- What each day of the loop gives, day 1 first (decided 7 Dec 2026, the owner: "change daily rewards to 5 min of 2x
-- training, 10 min of income, 2x luck for 5 min +1 revive, 2x training and money for 10 min, 2x hatch speed for 15
-- min, and lastly 7th day reward should be 15min of income, 5min of 4x luck, 2 wheel spins"), as seven days, the x2
-- luck (day 3) and the revive (day 4) each a day of their own; and then "make day 4 be +1 revive and +1 wheelspin".
-- The days' names are proposed.
export type Day = { title: string, prizes: { Prize } }
Rewards.DAILY = {
	{ title = "Warm Up", prizes = { boost("Training", 2, 5) } },
	{ title = "Pocket Money", prizes = { income(10) } },
	{ title = "Lucky Day", prizes = { luck(2, 5) } },
	{ title = "Extra Life", prizes = { { kind = "Revives", amount = 1 }, { kind = "Spins", amount = 1 } } },
	{ title = "Power Up", prizes = { boost("Training", 2, 10), boost("Money", 2, 10) } },
	{ title = "Quick Hatch", prizes = { boost("Hatch", 2, 15) } },
	{
		title = "Treasure Chest",
		prizes = { income(15), luck(4, 5), { kind = "Spins", amount = 2 } },
	},
} :: { Day }

-- Seconds in a day: the daily reward, the free spin and the playtime gifts all go by days counted from 1 Jan 1970
-- UTC, so every server agrees when a new day starts (midnight UTC).
Rewards.DAY_LENGTH = 24 * 60 * 60

----------------------------------------------------------------------------------------------------------------
-- Playtime gifts

-- A gift every GIFT_EVERY seconds of play: gift n is ready after n x GIFT_EVERY seconds (decided 5 Dec 2026: every 5
-- minutes, up to an hour).
Rewards.GIFT_EVERY = 5 * MINUTE
export type Gift = { prizes: { Prize } }
Rewards.GIFTS = {
	{ prizes = { income(2) } }, -- 5 minutes
	{ prizes = { boost("Training", 2, 5) } }, -- 10
	{ prizes = { { kind = "Revives", amount = 1 } } }, -- 15
	{ prizes = { income(5) } }, -- 20
	{ prizes = { boost("Money", 2, 5) } }, -- 25
	{ prizes = { { kind = "Spins", amount = 1 } } }, -- 30
	{ prizes = { boost("Hatch", 2, 10) } }, -- 35
	{ prizes = { income(10) } }, -- 40
	{ prizes = { luck(2, 5) } }, -- 45
	{ prizes = { boost("Money", 2, 10) } }, -- 50
	{ prizes = { boost("Training", 2, 10) } }, -- 55
	{ prizes = { income(15), { kind = "Spins", amount = 1 } } }, -- 60: the big one
} :: { Gift }

----------------------------------------------------------------------------------------------------------------
-- The Lucky Wheel

-- Free spins a day.
Rewards.FREE_SPINS = 1

-- How long the wheel spins on the player's screen, in seconds. Messages to the whole server about what it landed on
-- (luck, the drake's egg) wait this long, so they don't give it away.
Rewards.SPIN_SECONDS = 5

-- The wheel's prizes, clockwise from the top, and how likely each is: `weight` out of all the weights added up
-- (1,000, so 5 is 0.5%). The wheel shows every slice the same size and lists the chances beside it, as Roblox asks of
-- anything random that can be bought. Ten prizes (decided 7 Dec 2026, the owner: "change 10 min cash to 5 min cash,
-- add 4x luck and 30 min cash, they should be amongst the rarer rewards"; two days before, they had cut the wheel
-- to eight, "reduce the amount of rewards in the wheel to 8", which took those two off): the 30 minutes of cash
-- (2.5%) and the x4 luck (1.5%) are the rarest after the drake's egg, and the most common prize, 5 minutes of cash,
-- gave up what they needed with the others. The drake's egg first, so the wheel shows it at the top under the
-- pointer until it spins. Each slice's colour, bright, side by side with colours unlike it.
export type Slice = { prize: Prize, weight: number, color: { number } }
Rewards.WHEEL = {
	{ prize = { kind = "Egg" }, weight = 5, color = { 140, 64, 230 } },
	{ prize = income(5), weight = 250, color = { 92, 214, 72 } },
	{ prize = boost("Training", 2, 10), weight = 165, color = { 244, 76, 76 } },
	{ prize = boost("Hatch", 2, 15), weight = 135, color = { 60, 168, 255 } },
	{ prize = income(30), weight = 25, color = { 22, 166, 86 } },
	{ prize = boost("Money", 2, 10), weight = 165, color = { 255, 200, 40 } },
	{ prize = { kind = "Revives", amount = 2 }, weight = 90, color = { 255, 104, 186 } },
	{ prize = luck(2, 10), weight = 105, color = { 30, 196, 150 } },
	{ prize = luck(4, 10), weight = 15, color = { 56, 90, 222 } },
	{ prize = { kind = "Spins", amount = 1 }, weight = 45, color = { 255, 140, 36 } },
} :: { Slice }

-- The pet only the wheel gives (decided 5 Dec 2026, the owner: "make the pet obtainable from the wheel an obsidian
-- drake ... will be an eternal ... It should be a .5% chance to pull from the wheel"; it was the Jackpot Jackalope,
-- now shelved): the Obsidian Drake, an Eternal, drawn in PetModels/Prizes. The wheel gives its egg (`egg`, drawn in
-- EggModels/Designs), which goes into the player's eggs to be put down in the pen and hatched like any other (decided:
-- "It would have its own egg, and it would have to be hatched as usual"), weighing what a runway egg might (decided:
-- "the size, would be random"). Its egg always counts as one of the last zone, `zone` (decided 5 Dec 2026, asked
-- whether it should count as the furthest zone the player has reached or always the last: "Always Prehistoric"), so it
-- grows, earns and rides like a Prehistoric Eternal whatever stage the player is at. It hatches Normal or in a mutation like any egg, unless it is a magma egg: during Magma Rain (Config/Events),
-- `magmaChance` of the eggs the wheel gives are magma eggs, which hatch Molten (decided: "when the magma event is going
-- on, it should have a 5% chance to come out as magma if pulled"; never at other times).
Rewards.WHEEL_PET = {
	kind = "ObsidianDrake",
	name = "Obsidian Drake",
	egg = "ObsidianDrake",
	rarity = "Eternal",
	zone = "Prehistoric",
	magmaChance = 0.05,
}

-- The chance (0 to 1) of slice `index`.
function Rewards.wheelChance(index: number): number
	local total = 0
	for _, slice in Rewards.WHEEL do
		total += slice.weight
	end
	local slice = Rewards.WHEEL[index]
	return if slice and total > 0 then slice.weight / total else 0
end

-- The slice a random number in [0, 1) lands on.
function Rewards.wheelSlice(random01: number): number
	local total = 0
	for _, slice in Rewards.WHEEL do
		total += slice.weight
	end
	local at = math.clamp(random01, 0, 0.999999) * total
	for index, slice in Rewards.WHEEL do
		at -= slice.weight
		if at < 0 then
			return index
		end
	end
	return #Rewards.WHEEL
end

----------------------------------------------------------------------------------------------------------------
-- Robux

-- Developer products (Creator Dashboard; 0 until the owner creates them, which Studio grants free): spins of the
-- wheel, and the playtime gifts sooner. Spins are random prizes, so ShopService refuses them where Roblox's rules
-- forbid buying random items, like the Titan Egg.
export type Product = {
	id: string,
	productId: number,
	robux: number,
	-- Spins: how many. Gifts: "Next" (the next locked gift now) or "All" (every gift now).
	spins: number?,
	gifts: ("Next" | "All")?,
}
Rewards.Products = {
	{ id = "WheelSpin1", productId = 0, robux = 29, spins = 1 },
	{ id = "WheelSpin5", productId = 0, robux = 119, spins = 5 },
	{ id = "WheelSpin15", productId = 0, robux = 299, spins = 15 },
	{ id = "GiftNext", productId = 0, robux = 19, gifts = "Next" },
	{ id = "GiftAll", productId = 0, robux = 99, gifts = "All" },
} :: { Product }

Rewards.ProductsById = {} :: { [string]: Product }
for _, product in Rewards.Products do
	Rewards.ProductsById[product.id] = product
end

----------------------------------------------------------------------------------------------------------------
-- Words and pictures, the same on the server's messages and the panels

local BOOST_WORDS = { Money = "Money", Training = "Training", Hatch = "Hatch Speed" }
local BOOST_ICONS = { Money = "💰", Training = "💪", Hatch = "🥚" }
Rewards.BOOST_ICONS = BOOST_ICONS
Rewards.BOOST_WORDS = BOOST_WORDS

local function minutesText(seconds: number): string
	return `{math.floor(seconds / MINUTE + 0.5)} min`
end

-- How a prize is shown: an emoji, its big words ("x2 Money") and a small line under them ("10 min").
function Rewards.describe(prize: Prize): { icon: string, title: string, detail: string }
	if prize.kind == "Income" then
		return { icon = "💵", title = "Cash", detail = `{prize.minutes} min of income` }
	elseif prize.kind == "Boost" then
		return {
			icon = BOOST_ICONS[prize.boost],
			title = `x{prize.multiplier} {BOOST_WORDS[prize.boost]}`,
			detail = minutesText(prize.duration),
		}
	elseif prize.kind == "Luck" then
		return {
			icon = "🍀",
			title = `x{prize.multiplier} Luck`,
			detail = `{minutesText(prize.duration)}, whole server`,
		}
	elseif prize.kind == "Revives" then
		return {
			icon = "💖",
			title = if prize.amount == 1 then "+1 Revive" else `+{prize.amount} Revives`,
			detail = "",
		}
	elseif prize.kind == "Spins" then
		return { icon = "🎡", title = if prize.amount == 1 then "+1 Spin" else `+{prize.amount} Spins`, detail = "" }
	end
	if prize.magma then
		return { icon = "🌋", title = `Magma {Rewards.WHEEL_PET.name} Egg`, detail = "hatches Molten!" }
	end
	return { icon = "🥚", title = `{Rewards.WHEEL_PET.name} Egg`, detail = `{Rewards.WHEEL_PET.rarity} egg!` }
end

local SHORT_BOOSTS = { Money = "MONEY", Training = "TRAIN", Hatch = "HATCH" }

-- A prize in a word or two, for the wheel's slices ("x2 MONEY", "10m CASH", "DRAKE!").
function Rewards.shortLabel(prize: Prize): string
	if prize.kind == "Income" then
		return `{prize.minutes}m CASH`
	elseif prize.kind == "Boost" then
		return `x{prize.multiplier} {SHORT_BOOSTS[prize.boost]}`
	elseif prize.kind == "Luck" then
		return `x{prize.multiplier} LUCK`
	elseif prize.kind == "Revives" then
		return `+{prize.amount} REVIVE`
	elseif prize.kind == "Spins" then
		return `+{prize.amount} SPIN`
	end
	return "DRAKE!"
end

return Rewards
