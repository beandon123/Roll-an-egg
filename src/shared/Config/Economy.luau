--!strict
-- Money, pets' worth and the pen: first-pass numbers, to adjust in playtests.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- The currency is dollars. Pets in a player's pen earn dollars every second; a pet can also be sold for a lump
-- sum. Dollars buy a bigger pen (the green button at its front). Unwanted eggs sell at the Sell stall in the hub.

local Rarities = require(script.Parent.Rarities)
local Zones = require(script.Parent.Zones)

local Economy = {}

-- Dollars a second a Forest pet earns, by rarity. Each zone's pets earn ZONE_SCALE times the zone before's, so a
-- new zone's Common pets earn about what the zone before's best do.
Economy.RARITY_INCOME = {
	Common = 1,
	Uncommon = 1.6,
	Rare = 2.5,
	Epic = 4,
	Legendary = 6.5,
	Mythic = 10,
	Secret = 16,
	Eternal = 25,
	-- Divine (29 Nov 2026; proposed): the step up from Eternal is about the one from Secret to Eternal.
	Divine = 40,
}
Economy.ZONE_SCALE = 10

-- What selling a pet pays, in seconds of its income.
Economy.SELL_SECONDS = 150

-- Variants (shown to players as mutations): when an egg hatches, its pet may come out Gold (8%), Diamond (4%) or
-- Rainbow (1%) instead of Normal (decided, odds and worth too). Each is rarer and worth more (income and sale price are
-- multiplied) and rides a little faster. Silver was removed (decided 21 Nov 2026): saved Silver pets become Gold
-- (Logic/Hatchery.migrate). Molten never hatches (chance 0): it is only the pets that come in the shop's packs
-- (Config/Shop). Crystal, the Super Pack's old mutation, is shelved (decided 27 Nov 2026: the owner asked to focus on
-- Molten): nothing gives it any more, but a pet that has it keeps it, and it can come back.
-- Rarest hatchable mutation last among the hatchable ones; PetWorth.rollVariant checks the rarest first.
export type Variant = { name: string, chance: number, worth: number, speedBonus: number, shelved: boolean? }
Economy.VARIANTS = {
	{ name = "Normal", chance = 0, worth = 1, speedBonus = 0 },
	{ name = "Gold", chance = 0.08, worth = 1.5, speedBonus = 4 },
	{ name = "Diamond", chance = 0.04, worth = 3, speedBonus = 5 },
	{ name = "Rainbow", chance = 0.01, worth = 10, speedBonus = 6 },
	{ name = "Molten", chance = 0, worth = 10, speedBonus = 8 },
	{ name = "Crystal", chance = 0, worth = 10, speedBonus = 8, shelved = true },
} :: { Variant }

-- How fast a pet carries its rider, round the hub and down the runway (studs per second; walking is 16), by rarity:
-- PET_SPEED_OVER_EGG times as fast as an egg of its rarity rolled before the eggs were made 25% faster on 24 Nov 2026
-- (decided 22 Nov 2026: 20% faster than an egg of its rarity; decided 24 Nov 2026: that egg speed-up is for eggs
-- only, so pets are measured against PET_EGG_BASE_SPEED, the old Common egg speed), and the rarest pets are faster
-- again, PET_SPEED_BOOST times that (decided 23 Nov 2026: Mythic 50% faster, Secret 75%, Eternal 100%). Every pet
-- outruns eggs of its rarity as they roll now (decided 24 Nov 2026): it is at least PET_MIN_OVER_EGG times as fast
-- (proposed: 10% faster), which lifts the Forest's pets up to Legendary. That is MOUNT_SPEED, a Forest pet's speed:
-- 48 for a Common, 76 for a Legendary, 108 for a Mythic, 137 for a Secret and 168 for an Eternal. Mutations add their
-- speedBonus, and each zone's pets are PET_ZONE_SPEEDUP times as fast as the zone before's of the same rarity (decided
-- 24 Nov 2026: 10% faster), up to 298 for a Prehistoric Eternal (PetWorth.mountSpeed).
Economy.PET_EGG_BASE_SPEED = 27 * 1.3
Economy.PET_SPEED_OVER_EGG = 1.2
Economy.PET_SPEED_BOOST = { Mythic = 1.5, Secret = 1.75, Eternal = 2, Divine = 2.25 } :: { [string]: number }
Economy.PET_MIN_OVER_EGG = 1.1
Economy.PET_ZONE_SPEEDUP = 1.1
Economy.MOUNT_SPEED = {} :: { [string]: number }
for _, rarity in Rarities.Order do
	local boost = Economy.PET_SPEED_BOOST[rarity] or 1
	local oldEgg = Rarities.rollSpeedOf(Rarities.Info[rarity].order, Economy.PET_EGG_BASE_SPEED)
	local floor = math.round(Rarities.Info[rarity].rollSpeed * Economy.PET_MIN_OVER_EGG)
	Economy.MOUNT_SPEED[rarity] = math.max(math.round(oldEgg * Economy.PET_SPEED_OVER_EGG * boost), floor)
end

-- The pen. It starts at level 1; each level makes it wider and holds one more egg and one more pet.
Economy.MAX_PEN_LEVEL = 9
-- Dollars to go up to each level (index = the level bought).
Economy.PEN_UPGRADE_COST = {
	[2] = 750,
	[3] = 5_000,
	[4] = 30_000,
	[5] = 200_000,
	[6] = 1_500_000,
	[7] = 10_000_000,
	[8] = 75_000_000,
	[9] = 500_000_000,
}

-- An egg sells at the Sell stall for this fraction of its stamina requirement, so eggs that are harder to hold on
-- to are worth more: a Forest Common sells for $25, a Volcano Eternal for $187.5K. Far less than the egg's pet earns,
-- so selling is for eggs a player has no room or use for.
Economy.EGG_SELL_FRACTION = 0.5

-- Dollars for selling one egg, or nil if that rarity cannot drop in that zone.
function Economy.eggSellValue(zoneId: number, rarity: string): number?
	local zone = Zones.List[zoneId]
	if zone == nil then
		return nil
	end
	local requirement = zone.stamina[rarity]
	if requirement == nil then
		return nil
	end
	return math.floor(requirement * Economy.EGG_SELL_FRACTION)
end

return Economy
