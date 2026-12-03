--!strict
-- What the pen looks like at each level (decided 23 Nov 2026: a different kind of pen at every level, each one
-- grander and more detailed than the last; the looks and names are proposed). The server builds each look
-- (Map/PenModels), and the green button by the pen names the next one.

local Economy = require(script.Parent.Economy)

export type Look = {
	name: string,
	-- What makes it different, for the docs and the admin panel.
	about: string,
}

local PenLooks = {}

PenLooks.List = {
	{ name = "Starter Pen", about = "a sandy yard with a plain wooden fence" },
	{ name = "Farm Pen", about = "a sturdy ranch fence with capped posts, hay bales, water troughs and cart wheels" },
	{ name = "Picket Pen", about = "a white picket fence round a border of grass and flowers" },
	{
		name = "Garden Pen",
		about = "a picket fence inside a hedge, lamp posts, flower boxes and a stepping-stone path",
	},
	{ name = "Stone Paddock", about = "a low stone wall with lantern pillars, a rail, moss and a cobbled edge" },
	{ name = "Castle Yard", about = "battlements, banners, torches and a tower with a flag at every corner" },
	{
		name = "Royal Garden",
		about = "a marble balustrade with gold-capped pillars, red banners, golden urns and a red carpet",
	},
	{
		name = "Crystal Sanctuary",
		about = "marble walls grown over with crystals, glowing clusters on every pillar and a shining trim",
	},
	{
		name = "Golden Palace",
		about = "golden railings, gem-topped pillars, palace towers, a crowned golden arch and a rainbow trim",
	},
} :: { Look }

assert(#PenLooks.List == Economy.MAX_PEN_LEVEL, "one pen look per pen level")

-- The look of a pen level.
function PenLooks.get(level: number): Look
	return PenLooks.List[math.clamp(level, 1, #PenLooks.List)]
end

return PenLooks
