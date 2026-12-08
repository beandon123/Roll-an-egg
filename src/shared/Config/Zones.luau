--!strict
-- The runway's zones, in order from the hub to the end cliff.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.
--
-- eggs:    the zone's 8 eggs, from the most common to the rarest. `egg` names a design in Shared/EggModels/Designs;
--          `pet` is the pet that hatches from it (a design in Shared/PetModels/Designs, once it has a model).
--          A zone can have two eggs of the same rarity. A new zone can stand on the runway before its creatures are
--          chosen: with no eggs (and so no stamina or weights) it drops none yet.
-- stamina: the stamina requirement of each egg rarity that can drop in the zone.
--          A rarity missing from this table cannot drop there.
-- weights: relative drop odds for each ordinary rarity in the zone. A drop first picks a rarity with these odds,
--          then one of the zone's eggs of that rarity, each equally likely. Secret and rarer eggs have no weight here:
--          they come from rolls of their own, with the chances in Config/Tuning (RARE_EGGS).

export type ZoneEgg = { egg: string, rarity: string, pet: string }

export type ZoneInfo = {
	id: number,
	key: string,
	name: string,
	-- Shown beside its name as the player enters it (Ui/ZoneBanner).
	emoji: string,
	-- RGB 0-255 for the placeholder ground and trim.
	ground: { number },
	accent: { number },
	eggs: { ZoneEgg },
	stamina: { [string]: number },
	weights: { [string]: number },
}

local Zones = {}

local list: { ZoneInfo } = {
	{
		id = 1,
		key = "Forest",
		name = "Forest",
		emoji = "🌲",
		ground = { 92, 150, 78 },
		accent = { 50, 96, 48 },
		eggs = {
			{ egg = "Leafy", rarity = "Common", pet = "Squirrel" },
			{ egg = "Cottontail", rarity = "Common", pet = "Bunny" },
			{ egg = "Acorn", rarity = "Uncommon", pet = "Hedgehog" },
			{ egg = "Foxtail", rarity = "Uncommon", pet = "Fox" },
			{ egg = "Toadstool", rarity = "Rare", pet = "Owl" },
			{ egg = "Bear", rarity = "Epic", pet = "Bear" },
			{ egg = "MossStag", rarity = "Legendary", pet = "MossStag" },
			{ egg = "ToadstoolKing", rarity = "Mythic", pet = "ToadstoolKing" },
		},
		stamina = { Common = 50, Uncommon = 80, Rare = 120, Epic = 200, Legendary = 350, Mythic = 450 },
		weights = { Common = 55, Uncommon = 27, Rare = 12, Epic = 5, Legendary = 1, Mythic = 0.2 },
	},
	{
		id = 2,
		key = "Desert",
		name = "Desert",
		emoji = "🏜️",
		ground = { 226, 196, 128 },
		accent = { 176, 120, 62 },
		eggs = {
			{ egg = "Fennec", rarity = "Common", pet = "FennecFox" },
			{ egg = "Sandstone", rarity = "Uncommon", pet = "Armadillo" },
			{ egg = "Sandy", rarity = "Uncommon", pet = "HornedLizard" },
			{ egg = "Caravan", rarity = "Rare", pet = "Camel" },
			{ egg = "Scorpion", rarity = "Epic", pet = "GiantScorpion" },
			{ egg = "PharaohJackal", rarity = "Legendary", pet = "PharaohJackal" },
			{ egg = "Scarab", rarity = "Mythic", pet = "GoldenScarab" },
			{ egg = "Sphinx", rarity = "Mythic", pet = "Sphinx" },
		},
		stamina = { Common = 500, Uncommon = 650, Rare = 850, Epic = 1100, Legendary = 1400, Mythic = 1800 },
		weights = { Common = 52, Uncommon = 27, Rare = 13, Epic = 6, Legendary = 1.7, Mythic = 0.3 },
	},
	{
		id = 3,
		key = "Snow",
		name = "Snow",
		emoji = "❄️",
		ground = { 236, 243, 250 },
		accent = { 140, 190, 230 },
		eggs = {
			{ egg = "Snowball", rarity = "Uncommon", pet = "SnowHare" },
			{ egg = "Snowcap", rarity = "Uncommon", pet = "ArcticFox" },
			{ egg = "Knitted", rarity = "Rare", pet = "Reindeer" },
			{ egg = "FrostWolf", rarity = "Epic", pet = "FrostWolf" },
			{ egg = "Sabertooth", rarity = "Legendary", pet = "SabertoothCat" },
			{ egg = "AuroraOwl", rarity = "Mythic", pet = "AuroraOwl" },
			{ egg = "Mammoth", rarity = "Mythic", pet = "WoollyMammoth" },
			{ egg = "Yeti", rarity = "Secret", pet = "Yeti" },
		},
		stamina = {
			Uncommon = 2500,
			Rare = 3200,
			Epic = 4000,
			Legendary = 5000,
			Mythic = 6200,
			Secret = 7500,
		},
		weights = { Uncommon = 27, Rare = 14, Epic = 6.5, Legendary = 2, Mythic = 0.45 },
	},
	{
		-- Dense jungle: jungle animals, giant insects and fantasy giants. The Eclipse Jaguar took the Jade Temple
		-- Guardian's place when the golems moved to the Golem Egg (decided 26 Nov 2026).
		id = 4,
		key = "Jungle",
		name = "Jungle",
		emoji = "🌴",
		ground = { 58, 122, 50 },
		accent = { 206, 64, 70 },
		eggs = {
			{ egg = "DartFrog", rarity = "Uncommon", pet = "PoisonDartFrog" },
			{ egg = "Leafcutter", rarity = "Rare", pet = "GiantLeafcutterAnt" },
			{ egg = "Centipede", rarity = "Epic", pet = "GiantCentipede" },
			{ egg = "Hercules", rarity = "Legendary", pet = "HerculesBeetle" },
			{ egg = "Anaconda", rarity = "Mythic", pet = "TitanAnaconda" },
			{ egg = "Mantis", rarity = "Secret", pet = "MantisEmpress" },
			{ egg = "VineHydra", rarity = "Eternal", pet = "VineHydra" },
			{ egg = "EclipseJaguar", rarity = "Eternal", pet = "EclipseJaguar" },
		},
		stamina = {
			Uncommon = 9000,
			Rare = 11000,
			Epic = 13500,
			Legendary = 16500,
			Mythic = 20000,
			Secret = 24000,
			Eternal = 28000,
		},
		weights = { Uncommon = 27, Rare = 14, Epic = 6.5, Legendary = 2, Mythic = 0.45 },
	},
	{
		id = 5,
		key = "Ocean",
		name = "Ocean",
		emoji = "🌊",
		ground = { 240, 222, 170 },
		accent = { 40, 150, 200 },
		eggs = {
			{ egg = "Turtle", rarity = "Rare", pet = "SeaTurtle" },
			{ egg = "Dolphin", rarity = "Rare", pet = "Dolphin" },
			{ egg = "Manta", rarity = "Epic", pet = "MantaRay" },
			{ egg = "GreatShark", rarity = "Epic", pet = "GreatShark" },
			{ egg = "Narwhal", rarity = "Legendary", pet = "Narwhal" },
			{ egg = "Hippocampus", rarity = "Mythic", pet = "Hippocampus" },
			{ egg = "Kraken", rarity = "Secret", pet = "Kraken" },
			{ egg = "Abyss", rarity = "Secret", pet = "Leviathan" },
		},
		-- Raised to make room for the Jungle before it (first numbers: to be tuned in playtests).
		stamina = {
			Rare = 32000,
			Epic = 40000,
			Legendary = 50000,
			Mythic = 62000,
			Secret = 75000,
		},
		weights = { Rare = 14, Epic = 6.5, Legendary = 2, Mythic = 0.45 },
	},
	{
		id = 6,
		key = "Volcano",
		name = "Volcano",
		emoji = "🌋",
		ground = { 74, 60, 60 },
		accent = { 235, 95, 40 },
		eggs = {
			{ egg = "Obsidian", rarity = "Rare", pet = "ObsidianGoat" },
			{ egg = "BlazeStallion", rarity = "Epic", pet = "BlazeStallion" },
			{ egg = "VolcanoTortoise", rarity = "Legendary", pet = "VolcanoTortoise" },
			{ egg = "Salamander", rarity = "Legendary", pet = "FireSalamander" },
			{ egg = "Chimera", rarity = "Mythic", pet = "Chimera" },
			{ egg = "MoltenRhino", rarity = "Mythic", pet = "MoltenRhino" },
			{ egg = "Cerberus", rarity = "Secret", pet = "Cerberus" },
			{ egg = "LavaDragon", rarity = "Eternal", pet = "LavaDragon" },
		},
		stamina = {
			Rare = 140000,
			Epic = 175000,
			Legendary = 210000,
			Mythic = 250000,
			Secret = 310000,
			Eternal = 375000,
		},
		weights = {
			Rare = 14,
			Epic = 6.5,
			Legendary = 2,
			Mythic = 0.43,
		},
	},
	{
		id = 7,
		key = "Prehistoric",
		name = "Prehistoric",
		emoji = "🦖",
		ground = { 128, 138, 72 },
		accent = { 232, 148, 40 },
		eggs = {
			{ egg = "Raptor", rarity = "Epic", pet = "Velociraptor" },
			{ egg = "Pteranodon", rarity = "Epic", pet = "Pteranodon" },
			{ egg = "Triceratops", rarity = "Legendary", pet = "Triceratops" },
			{ egg = "Stegosaurus", rarity = "Legendary", pet = "Stegosaurus" },
			{ egg = "Brachiosaurus", rarity = "Mythic", pet = "Brachiosaurus" },
			{ egg = "TRex", rarity = "Secret", pet = "TRex" },
			{ egg = "Mosasaurus", rarity = "Eternal", pet = "Mosasaurus" },
			{ egg = "LunarDragon", rarity = "Eternal", pet = "LunarDragon" },
		},
		stamina = {
			Epic = 500000,
			Legendary = 625000,
			Mythic = 800000,
			Secret = 1000000,
			Eternal = 1250000,
		},
		weights = {
			Epic = 14,
			Legendary = 6.5,
			Mythic = 1.2,
		},
	},
}

Zones.List = list

-- The arches over each zone's start, with its name and the stamina its eggs need (Map/Scenery's gate): shelved
-- 2 Dec 2026, when the owner chose an on-screen pop-up instead ("instead of physical signs at each zone, a pop up of
-- information, the recommended stamina, title, emoji"; Ui/ZoneBanner). Set to true to build them again.
Zones.GATES = false

-- The stamina a zone calls for, as its pop-up recommends it ("Recommended: ⚡ 500 Stamina"): what its easiest eggs
-- need (no egg of the zone ever needs less, however light it is), or nil for a zone with no eggs yet.
function Zones.recommendedStamina(zoneId: number): number?
	local zone = list[zoneId]
	if zone == nil then
		return nil
	end
	local lowest: number? = nil
	for _, requirement in zone.stamina do
		if lowest == nil or requirement < lowest then
			lowest = requirement
		end
	end
	return lowest
end

return Zones
