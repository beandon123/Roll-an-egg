--!strict
-- How heavy eggs and pets are, and what their weight does (decided 26 Nov 2026; the numbers are proposed, tune them in
-- playtests). Shared/Weight works it all out from here.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- Every egg is rolled a weight in kg when it drops (the owner: "pets can range from 100 kg to 99 million kg"), and the
-- pet that hatches from it keeps that weight. The weight is a slide on a scale:
--     the egg's size   about half a player at 100 kg, many times a player at the top
--     its stamina      heavier eggs need more stamina to ride and claim, within the zone's range (see EggSpec)
--     its grow time    heavier eggs take longer to grow in the pen, lighter ones less (Shared/HatchMath)
--     trampling        eggs of TRAMPLE_KG and up roll straight through obstacles and knock them flat, without
--                      swerving round them or being slowed (a pet tramples the obstacles around its size or smaller,
--                      so its weight counts through its size: Config/Obstacles PET_TRAMPLE_MARGIN)
--     the pet's size   the Lunar Dragon is about the size of a player at 100 kg, and as big as a fully upgraded pen
--                      or bigger at the top
--     its income       heavier pets earn more dollars a second
--     its ride cost    heavier pets cost more stamina a second to ride
--
-- The slides below give a value at a few weights; between two of them the value changes evenly along the scale of
-- powers of ten (100 kg -> 1,000 kg is as far along it as 1M kg -> 10M kg). Below the first or above the last, it
-- stays at that end's value. Every slide is 1 (no change) at TYPICAL_KG, so a typical egg or pet is as it was before
-- weights.

export type Point = { kg: number, value: number }
export type Piece = { from: number, to: number, chance: number }
export type Size = { name: string, from: number }

local Weights = {}

-- The lightest and the heaviest anything can be. The heaviest are the Titanic eggs of the Titanic egg event (the
-- owner, 27 Nov 2026: "Keep max weight 99 million").
Weights.MIN_KG = 100
Weights.MAX_KG = 99_000_000

-- A typical weight: the middle of the runway's rolls (half the eggs are lighter, half heavier). Every slide is 1 here,
-- and eggs and pets saved before weights that could not be given one count as this.
Weights.TYPICAL_KG = 50_000

-- The weight's name, from the lightest: a weight of `from` kg or more (up to the next one's `from`) is that size.
-- The same names as the size ladder in Config/PetTraits, which the fuse machine uses.
Weights.SIZES = {
	{ name = "Tiny", from = 100 },
	{ name = "Small", from = 1_000 },
	{ name = "Normal", from = 10_000 },
	{ name = "Big", from = 100_000 },
	{ name = "Huge", from = 1_000_000 },
	{ name = "Giant", from = 5_000_000 },
	{ name = "Colossal", from = 20_000_000 },
	{ name = "Titanic", from = 50_000_000 },
} :: { Size }

-- How a runway egg's weight is rolled: first a piece by its chance (out of 100), then a weight within it, any weight as
-- likely as any other along the scale. The owner: eggs that are not Titanic weigh 100 kg to 49,999,999 kg, the average
-- egg 10,000 kg to 1 million kg (and 1 million rarer than 10,000), very small and very large eggs much rarer.
Weights.RUNWAY_ROLL = {
	{ from = 100, to = 1_000, chance = 3 },
	{ from = 1_000, to = 10_000, chance = 17 },
	{ from = 10_000, to = 100_000, chance = 45 },
	{ from = 100_000, to = 1_000_000, chance = 28 },
	{ from = 1_000_000, to = 5_000_000, chance = 5.5 },
	{ from = 5_000_000, to = 20_000_000, chance = 1.2 },
	{ from = 20_000_000, to = 49_999_999, chance = 0.3 },
} :: { Piece }

-- The eggs of the Titan Egg event (Config/Events), the only Titanic ones: 50 million kg up to 99 million kg, the
-- heaviest the rarest. An egg this heavy is a Titan egg (Shared/EggSpec): much bigger, harder to ride, and it tramples
-- whoever is in its way.
Weights.TITANIC_KG = 50_000_000
Weights.TITANIC_ROLL = {
	{ from = 50_000_000, to = 70_000_000, chance = 70 },
	{ from = 70_000_000, to = 90_000_000, chance = 25 },
	{ from = 90_000_000, to = 99_000_000, chance = 5 },
} :: { Piece }

-- An egg's rolling radius, in studs (a player is about 5 studs tall): 1.3 at 100 kg (half a player across), 3.5 for a
-- typical egg, 17 at 50 million kg (about 7 players tall) and 24 for the heaviest Titanic egg (about 10).
Weights.EGG_RADIUS = {
	{ kg = 100, value = 1.3 },
	{ kg = 1_000, value = 1.9 },
	{ kg = 10_000, value = 2.8 },
	{ kg = 50_000, value = 3.5 },
	{ kg = 1_000_000, value = 5.5 },
	{ kg = 10_000_000, value = 10 },
	{ kg = 50_000_000, value = 17 },
	{ kg = 99_000_000, value = 24 },
} :: { Point }

-- How many times its zone's stamina requirement for its rarity (Config/Zones) an egg needs. It never needs less than
-- the zone's easiest egg, nor more than the next zone's easiest egg (in the last zone, LAST_ZONE_CEILING times its
-- hardest), so it stays within its zone's range (the owner: "this would still scale within the zone's stamina range").
Weights.EGG_STAMINA = {
	{ kg = 100, value = 0.5 },
	{ kg = 1_000, value = 0.65 },
	{ kg = 10_000, value = 0.85 },
	{ kg = 50_000, value = 1 },
	{ kg = 1_000_000, value = 1.4 },
	{ kg = 10_000_000, value = 1.8 },
	{ kg = 50_000_000, value = 2.2 },
	{ kg = 99_000_000, value = 2.5 },
} :: { Point }
Weights.LAST_ZONE_CEILING = 1.5

-- How many times its zone and rarity's grow time (Config/Rarities.hatchTime) an egg takes to grow in the pen (decided
-- 4 Dec 2026: lighter eggs grow quicker, heavier ones slower). The heaviest runway eggs (just under 50 million kg) take
-- about 4.3 times as long, and the Titanic eggs of the event go on from there up to 7 times for the heaviest, 99 million
-- kg (both decided 4 Dec 2026: a typical T-Rex egg takes 2 hours, the heaviest runway one about 8.6, the heaviest
-- Titanic one 14). Proposed below the typical weight: the same shares as stamina, income and riding cost, so a 100 kg
-- egg grows in half the time.
Weights.HATCH_TIME = {
	{ kg = 100, value = 0.5 },
	{ kg = 1_000, value = 0.65 },
	{ kg = 10_000, value = 0.85 },
	{ kg = 50_000, value = 1 },
	{ kg = 1_000_000, value = 1.9 },
	{ kg = 10_000_000, value = 3 },
	{ kg = 50_000_000, value = 4.3 },
	{ kg = 99_000_000, value = 7 },
} :: { Point }

-- Eggs this heavy or heavier trample obstacles: they roll straight through, knocking them flat, and are neither slowed
-- nor cost their rider stamina. Giant and bigger. (Pets trample by size instead, decided 27 Nov 2026.)
Weights.TRAMPLE_KG = 5_000_000

-- How many times a pet's usual dollars a second (Shared/PetWorth) it earns.
Weights.PET_INCOME = {
	{ kg = 100, value = 0.5 },
	{ kg = 1_000, value = 0.65 },
	{ kg = 10_000, value = 0.85 },
	{ kg = 50_000, value = 1 },
	{ kg = 1_000_000, value = 2 },
	{ kg = 10_000_000, value = 3.5 },
	{ kg = 50_000_000, value = 6 },
	{ kg = 99_000_000, value = 10 },
} :: { Point }

-- How many times a pet's usual stamina a second to ride (Tuning.PET_RIDE_*) it costs.
Weights.PET_RIDE_COST = {
	{ kg = 100, value = 0.5 },
	{ kg = 1_000, value = 0.65 },
	{ kg = 10_000, value = 0.85 },
	{ kg = 50_000, value = 1 },
	{ kg = 1_000_000, value = 1.5 },
	{ kg = 10_000_000, value = 2.5 },
	{ kg = 50_000_000, value = 4 },
	{ kg = 99_000_000, value = 5 },
} :: { Point }

-- How big a pet is drawn. A pet's bulk is the cube root of its box (length x width x height), in studs. A pet of
-- average build (PET_BUILD_STUDS, drawn as big as a Reindeer) is drawn this bulky at each weight. Other pets keep
-- PET_OWN_BUILD of their own build (along the scale): a Lunar Dragon is drawn about 1.45 times as bulky as an average
-- pet of its weight, a Bunny about 0.73 times. So at 100 kg the Lunar Dragon is about 5 studs tall (a player), and
-- at 99 million kg 217 studs long, half as long again as a fully upgraded pen (140 by 84). (The owner, 27 Nov 2026:
-- the biggest pets "should be at least 50% larger at max": the top was 44, drawing it 144 studs long.) In between, a
-- pet grows by the same share each time its weight is multiplied by ten (about 58% bigger), one even curve from the
-- lightest to the heaviest (the owner, 28 Nov 2026: the sizes below the top were "too small now, scale them up to
-- match the size progression up to their max sizes"; they were 5.5, 7.5, 9, 14, 22 and 34).
Weights.PET_BULK = {
	{ kg = 100, value = 4.2 },
	{ kg = 1_000, value = 6.65 },
	{ kg = 10_000, value = 10.5 },
	{ kg = 50_000, value = 14.5 },
	{ kg = 100_000, value = 16.7 },
	{ kg = 1_000_000, value = 26.4 },
	{ kg = 10_000_000, value = 41.8 },
	{ kg = 50_000_000, value = 57.6 },
	{ kg = 99_000_000, value = 66 },
} :: { Point }
Weights.PET_BUILD_STUDS = 12
Weights.PET_OWN_BUILD = 0.3

-- Eggs hatching in a pen are drawn smaller than on the runway (Map/PlotModels.PEN_EGG for a typical egg), lighter and
-- heavier ones in step with their size on the runway, but never with a bigger radius than this, so they fit on their
-- straw bed (7 studs across) and their neighbours' (8 studs apart).
Weights.PEN_EGG_MAX_RADIUS = 3.5

-- What the shop's packs' pets weigh (proposed): Huge, a little reward for buying one.
Weights.PACK_KG = 1_000_000

return Weights
