--!strict
-- The zone saddles: a reward for completing a zone's page in the Index (decided 2 Dec 2026: "there should be a reward
-- for a unique saddle pertaining to that zone, that gives bonus total stamina and scales with zones"). Each zone has
-- one, in its own colours with a gem of its own, and a rarity that rises zone by zone (proposed). The player picks the
-- one they ride with (decided 2 Dec 2026: "make saddles choosable, but the percent stamina boost given per saddle
-- depends on the rarity of it"): it is on every pet they ride and multiplies their Max Stamina by its rarity's boost
-- (BOOST, proposed). Saddles do not add up: only the equipped one counts. Owned saddles are saved in `Saddles` (zone
-- key -> true), the one picked in `SaddleEquipped` ("" for none); a newly won saddle is put on if it beats the one on.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- id:       the zone's key, which is also its Index page's id.
-- rarity:   its rarity (Config/Rarities), which sets its boost; `stamina` is filled in from BOOST.
-- blanket, trim, leather, gem: its colours (RGB 0-255). The gem glows on the horn and on each side.
-- glowTrim: whether the trim glows too (the Volcano's lava edging).

export type Saddle = {
	id: string,
	zone: number,
	name: string,
	rarity: string,
	stamina: number?,
	blanket: { number },
	trim: { number },
	leather: { number },
	gem: { number },
	glowTrim: boolean?,
}

local Saddles = {}

-- A saddle's Max Stamina multiplier, by its rarity (proposed 2 Dec 2026).
Saddles.BOOST = {
	Common = 1.05,
	Uncommon = 1.1,
	Rare = 1.15,
	Epic = 1.2,
	Legendary = 1.25,
	Mythic = 1.3,
	Secret = 1.4,
	Eternal = 1.5,
	Divine = 1.6,
} :: { [string]: number }

Saddles.List = {
	{
		id = "Forest",
		zone = 1,
		name = "Forest Saddle",
		rarity = "Common",
		blanket = { 70, 140, 58 },
		trim = { 236, 206, 120 },
		leather = { 104, 70, 40 },
		gem = { 120, 255, 110 },
	},
	{
		id = "Desert",
		zone = 2,
		name = "Desert Saddle",
		rarity = "Uncommon",
		blanket = { 226, 186, 112 },
		trim = { 186, 70, 44 },
		leather = { 128, 84, 48 },
		gem = { 64, 224, 208 },
	},
	{
		id = "Snow",
		zone = 3,
		name = "Snow Saddle",
		rarity = "Rare",
		blanket = { 120, 176, 232 },
		trim = { 240, 248, 255 },
		leather = { 84, 96, 120 },
		gem = { 150, 230, 255 },
	},
	{
		id = "Jungle",
		zone = 4,
		name = "Jungle Saddle",
		rarity = "Epic",
		blanket = { 230, 130, 40 },
		trim = { 40, 40, 36 },
		leather = { 76, 58, 34 },
		gem = { 60, 230, 120 },
	},
	{
		id = "Ocean",
		zone = 5,
		name = "Ocean Saddle",
		rarity = "Legendary",
		blanket = { 30, 140, 170 },
		trim = { 250, 236, 214 },
		leather = { 44, 70, 96 },
		gem = { 255, 250, 240 },
	},
	{
		id = "Volcano",
		zone = 6,
		name = "Volcano Saddle",
		rarity = "Mythic",
		blanket = { 38, 30, 32 },
		trim = { 255, 110, 20 },
		leather = { 24, 20, 22 },
		gem = { 255, 70, 20 },
		glowTrim = true,
	},
	{
		id = "Prehistoric",
		zone = 7,
		name = "Prehistoric Saddle",
		rarity = "Secret",
		blanket = { 176, 124, 74 },
		trim = { 120, 84, 48 },
		leather = { 92, 62, 36 },
		gem = { 255, 176, 40 },
	},
} :: { Saddle }

local byId: { [string]: Saddle } = {}
for _, saddle in Saddles.List do
	saddle.stamina = Saddles.BOOST[saddle.rarity] or 1
	byId[saddle.id] = saddle
end
Saddles.ById = byId

-- A saddle's Max Stamina multiplier (its rarity's boost).
function Saddles.boost(saddle: Saddle): number
	return saddle.stamina or 1
end

-- The best saddle among those owned (the biggest boost, then the deepest zone's), or nil with none.
function Saddles.best(owned: { [string]: boolean }?): Saddle?
	local best: Saddle? = nil
	for id, has in owned or {} do
		local saddle = byId[id]
		if
			has
			and saddle
			and (
				best == nil
				or Saddles.boost(saddle) > Saddles.boost(best)
				or (Saddles.boost(saddle) == Saddles.boost(best) and saddle.zone > best.zone)
			)
		then
			best = saddle
		end
	end
	return best
end

-- The saddle a player rides with: the one in their saved `SaddleEquipped`, if they own it; nil with none.
function Saddles.equippedOf(data): Saddle?
	local id = data.SaddleEquipped
	local saddle = if typeof(id) == "string" then byId[id] else nil
	if saddle and data.Saddles and data.Saddles[saddle.id] then
		return saddle
	end
	return nil
end

-- The Max Stamina multiplier from the saddle a player rides with (1 with none).
function Saddles.multiplierOf(data): number
	local saddle = Saddles.equippedOf(data)
	return if saddle then Saddles.boost(saddle) else 1
end

-- A list of saddle ids as an owned set ({ "Forest" } -> { Forest = true }), ignoring anything that is no saddle.
function Saddles.ownedFrom(list: { any }): { [string]: boolean }
	local owned = {}
	for _, id in list do
		if typeof(id) == "string" and byId[id] then
			owned[id] = true
		end
	end
	return owned
end

-- "+5%" for a multiplier of 1.05.
function Saddles.percent(saddle: Saddle): string
	return `+{math.floor((Saddles.boost(saddle) - 1) * 100 + 0.5)}%`
end

return Saddles
