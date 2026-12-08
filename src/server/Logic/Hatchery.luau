--!strict
-- The rules for a player's eggs, pen and pets, working on their saved data:
--     Eggs      eggs claimed on the runway, waiting in the inventory
--     Hatching  eggs put down in the player's pen, growing on a timer (Shared/HatchMath); once grown they wait,
--               ready, until the player opens them (decided: hatching is manual)
--     Pets      what has hatched: each Normal or a mutation (Gold, Diamond, Rainbow), in the pen or not
--     PenLevel  how big the pen is: how many eggs can hatch at once and how many pets it holds (Shared/Plots)
--     Dollars   earned by pets in the pen and by selling pets; spent on a bigger pen (Shared/PetWorth)
--     Mount     the pet the player rides (its uid, or "" for none)
-- Like Logic/RunwaySim, this holds rules only: no players, parts or remotes, so it is covered by tests that run
-- outside Studio. InventoryService feeds it the clock and players' requests, and saves and sends the results.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local EggSpec = require(Shared.EggSpec)
local HatchMath = require(Shared.HatchMath)
local PetWorth = require(Shared.PetWorth)
local Plots = require(Shared.Plots)
local Rarities = require(Shared.Config.Rarities)
local Rewards = require(Shared.Config.Rewards)
local Tuning = require(Shared.Config.Tuning)
local Tutorial = require(Shared.Config.Tutorial)
local Weight = require(Shared.Weight)
local Zones = require(Shared.Config.Zones)

-- An egg in the inventory. `kind` is its design name (e.g. "MossStag"); eggs claimed before kinds existed have
-- none, and count as the zone's first egg of their rarity. `kg` is its weight (Shared/Weight), which the pet that
-- hatches from it keeps.
-- `variant` is set on an egg from the fuse machine: the mutation its pet will hatch with (instead of a rolled one).
export type EggItem = {
	uid: string,
	zone: number,
	rarity: string,
	kind: string?,
	kg: number,
	claimedAt: number,
	variant: string?,
	-- The tutorial's starter egg (Config/Tutorial): it grows in Tutorial.GROW_TIME and its pet hatches Normal.
	starter: boolean?,
}

-- An egg hatching in the pen: where it was put down (see Shared/Plots: studs in from the plaza-side fence, and
-- along from the middle), when, and the closure bonus it has banked.
export type Incubating = {
	uid: string,
	zone: number,
	rarity: string,
	kind: string,
	kg: number,
	placedAt: number,
	bonus: number,
	inward: number,
	along: number,
	-- The mutation its pet hatches with, from a fused egg (EggItem.variant); nil means one is rolled.
	variant: string?,
	-- The tutorial's starter egg (EggItem.starter).
	starter: boolean?,
	-- The owner's Hatch boost running for it (a reward; Shared/HatchMath, Logic/Rewards.syncHatch), or nil.
	speed: HatchMath.Speed?,
}

-- A hatched pet. `kind` is its design name in Shared/PetModels; `egg` is the egg it came from.
export type Pet = {
	uid: string,
	kind: string,
	egg: string,
	zone: number,
	rarity: string,
	variant: string,
	-- Its weight (Shared/Weight): how big it is drawn, and how much it earns and costs to ride.
	kg: number,
	inPen: boolean,
	hatchedAt: number,
}

export type Data = {
	Eggs: { EggItem },
	Hatching: { Incubating },
	Pets: { Pet },
	PenLevel: number,
	Dollars: number,
	Mount: string,
	-- Every pet and variant the player has ever had ("SabertoothCat/Molten" -> true), kept when the pet is sold: the
	-- Top Collectors board counts them.
	Discovered: { [string]: boolean }?,
	-- From older saves (see migrate).
	Nests: { any }?,
	NestCount: number?,
	Coins: number?,
}

local Hatchery = {}

----------------------------------------------------------------------------------------------------------------
-- Older saves

-- The first zone a new zone was put in front of, and the save version from which saves count zones with it: the
-- Jungle went in as zone 4, ahead of the Ocean, at version 3. Older saves' eggs and pets from zone 4 on move one on.
local ZONE_INSERTS = { { at = 4, version = 3 } }

-- Pets renamed since: the Meerkat became the Horned Lizard (decided 23 Nov 2026). The Clock Tower and Orrery Titans
-- were in the Titan Egg for a day, then deleted (3 Dec 2026): one a save holds becomes the Clockwork Titan, whose
-- looks they were drawn as (same egg, zone and Eternal rarity).
local RENAMED_PETS = { Meerkat = "HornedLizard", ClockTowerTitan = "ClockworkGolem", OrreryTitan = "ClockworkGolem" }

-- Eggs whose rarity has changed since: the Sandy egg (the Horned Lizard's) and the Fennec egg swapped rarities
-- (decided 23 Nov 2026). Saved eggs and pets keep the rarity they had, so theirs are brought up to date.
local RERATED_EGGS = { Sandy = true, Fennec = true }

-- Eggs deleted since, and the pets they hatched (decided 23 Nov 2026): the Jungle's four candidates the owner did not
-- pick, and the Eternal Phoenix. Each was in a zone once, so a save may hold one; it becomes what its zone gives at
-- its rarity now (the Eternal Phoenix becomes the Lava Dragon, which took its place).
local DELETED_EGGS = { Chameleon = true, Morpho = true, Silverback = true, TitanBeetle = true, EternalPhoenix = true }
local DELETED_PETS =
	{ Chameleon = true, MorphoQueen = true, SilverbackKing = true, TitanBeetle = true, EternalPhoenix = true }

-- Eggs taken out of their zones since, and the egg that took each one's place at the same rarity: the Lava Golem's
-- and the Jade Temple Guardian's, whose pets moved to the Golem Egg, and the Cinder Boar's (shelved) (decided 26 Nov
-- 2026), and the Treant's, whose pet moved to the Golem Egg when the Toadstool King took its place (27 Nov 2026). A
-- save's unhatched egg of one of them becomes the egg that took its place, so no golem hatches from the runway any
-- more; pets already hatched stay as they are.
local REPLACED_EGGS = {
	LavaGolem = "MoltenRhino",
	JadeGuardian = "EclipseJaguar",
	CinderBoar = "BlazeStallion",
	Treant = "ToadstoolKing",
}

-- The egg a zone drops at a rarity, or failing that the one nearest that rarity. Nil if there is no such zone.
local function eggInPlace(zone: number?, rarity: string?): { egg: string, rarity: string, pet: string }?
	local place = if type(zone) == "number" then Zones.List[zone] else nil
	if place == nil then
		return nil
	end
	local info = if rarity then Rarities.Info[rarity] else nil
	local wanted = if info then info.order else 1
	local best, bestGap = nil, math.huge
	for _, entry in place.eggs do
		local gap = math.abs(Rarities.Info[entry.rarity].order - wanted)
		if gap < bestGap then
			best, bestGap = entry, gap
		end
	end
	return best
end

-- Brings data saved by an older version up to date. `savedVersion` is the SchemaVersion the data was saved with
-- (DataService reads it before filling in defaults); without one, only the version-free fixes run. Safe to run on
-- every load.
function Hatchery.migrate(data: Data, savedVersion: number?)
	data.Hatching = data.Hatching or {}
	data.Pets = data.Pets or {}
	data.PenLevel = math.clamp(data.PenLevel or 1, 1, Plots.MAX_LEVEL)
	data.Dollars = data.Dollars or 0
	data.Mount = data.Mount or ""
	-- Eggs from the old nests go down in a row near the gate.
	if data.Nests then
		for index, nest in data.Nests do
			table.insert(data.Hatching, {
				uid = nest.uid,
				zone = nest.zone,
				rarity = nest.rarity,
				kind = nest.kind,
				placedAt = nest.placedAt,
				bonus = nest.bonus or 0,
				inward = 10,
				along = -Plots.DEPTH / 2 + 10 + (index - 1) * Plots.EGG_SPACING * 1.5,
			})
		end
		data.Nests = nil
	end
	data.NestCount = nil
	-- Eggs and pets from before weights (decided 26 Nov 2026) are each given one, rolled like a runway egg's from their
	-- id, so it is the same on every load until it is saved. A weight out of range is put back in it.
	for _, list in { data.Eggs or {}, data.Hatching, data.Pets } do
		for _, item in list :: { any } do
			item.kg = if type(item.kg) == "number" then Weight.clean(item.kg) else Weight.fromSeed(tostring(item.uid))
		end
	end
	-- Zones put in ahead of others since the data was saved: everything from those zones on is one zone further.
	if savedVersion then
		for _, insert in ZONE_INSERTS do
			if savedVersion < insert.version then
				for _, list in { data.Eggs or {}, data.Hatching, data.Pets } do
					for _, item in list do
						if type(item.zone) == "number" and item.zone >= insert.at then
							item.zone += 1
						end
					end
				end
			end
		end
	end
	if data.Coins then
		data.Dollars += data.Coins
		data.Coins = nil
	end
	-- Pets from before variants are Normal; Silver was removed (decided 21 Nov 2026), so Silver pets become Gold, the
	-- nearest mutation; from before choosing, the best of them go in the pen.
	local choosing = false
	for _, pet in data.Pets do
		pet.variant = pet.variant or "Normal"
		if pet.variant == "Silver" then
			pet.variant = "Gold"
		end
		if pet.inPen == nil then
			pet.inPen = false
			choosing = true
		end
	end
	if choosing then
		Hatchery.equipBest(data)
	end
	-- Silver pets in the collection count as Gold ones now.
	if data.Discovered then
		local silver = {}
		for key in data.Discovered do
			local kind = string.match(key, "^(.+)/Silver$")
			if kind then
				table.insert(silver, kind)
			end
		end
		for _, kind in silver do
			data.Discovered[`{kind}/Silver`] = nil
			data.Discovered[`{kind}/Gold`] = true
		end
	end
	-- Renamed pets go by their new names, in the collection too.
	for _, pet in data.Pets do
		pet.kind = RENAMED_PETS[pet.kind] or pet.kind
	end
	if data.Discovered then
		local renamed = {}
		for key in data.Discovered do
			local kind, variant = string.match(key, "^(.+)/(.+)$")
			if kind and RENAMED_PETS[kind] then
				table.insert(renamed, { key, `{RENAMED_PETS[kind]}/{variant}` })
			end
		end
		for _, pair in renamed do
			data.Discovered[pair[1]] = nil
			data.Discovered[pair[2]] = true
		end
	end
	-- Deleted eggs and pets become what their zone gives at their rarity now; they leave the collection.
	for _, list in { data.Eggs or {}, data.Hatching } do
		for _, item in list :: { any } do
			local entry = if DELETED_EGGS[item.kind] then eggInPlace(item.zone, item.rarity) else nil
			if entry then
				item.kind, item.rarity = entry.egg, entry.rarity
			elseif REPLACED_EGGS[item.kind] then
				item.kind = REPLACED_EGGS[item.kind]
			end
		end
	end
	for _, pet in data.Pets do
		local entry = if DELETED_PETS[pet.kind] then eggInPlace(pet.zone, pet.rarity) else nil
		if entry then
			pet.kind, pet.egg, pet.rarity = entry.pet, entry.egg, entry.rarity
		end
	end
	if data.Discovered then
		local deleted = {}
		for key in data.Discovered do
			local kind = string.match(key, "^(.+)/")
			if kind and DELETED_PETS[kind] then
				table.insert(deleted, key)
			end
		end
		for _, key in deleted do
			data.Discovered[key] = nil
		end
	end
	-- Eggs whose rarity has changed, and the pets hatched from them, take their egg's rarity now.
	for _, list in { data.Eggs or {}, data.Hatching, data.Pets } do
		for _, item in list :: { any } do
			local egg = if list == data.Pets then item.egg else item.kind
			if egg and RERATED_EGGS[egg] then
				local zone, rarity = EggSpec.placeOf(egg)
				if zone == item.zone and rarity then
					item.rarity = rarity
				end
			end
		end
	end
	-- Saves from before the collection count it from the pets they have.
	for _, pet in data.Pets do
		Hatchery.discover(data, pet)
	end
end

----------------------------------------------------------------------------------------------------------------
-- The collection

-- The collection's key for a pet: its kind and variant.
function Hatchery.discoveryKey(pet: { kind: string, variant: string? }): string
	return `{pet.kind}/{pet.variant or "Normal"}`
end

-- Marks a pet's kind and variant as found, for good (selling the pet does not undo it).
function Hatchery.discover(data: Data, pet: { kind: string, variant: string? })
	data.Discovered = data.Discovered or {}
	local discovered = data.Discovered :: { [string]: boolean }
	discovered[Hatchery.discoveryKey(pet)] = true
end

-- How many different pets (each kind in each variant) the player has ever had.
function Hatchery.discoveredCount(data: Data): number
	local count = 0
	for _, found in data.Discovered or {} do
		if found then
			count += 1
		end
	end
	return count
end

----------------------------------------------------------------------------------------------------------------
-- Eggs

-- The egg an inventory item is (its design name). The egg of the Lucky Wheel's pet (Config/Rewards.WHEEL_PET) is in
-- no zone's lineup, and stays itself in whichever zone it counts as.
function Hatchery.eggKindOf(item: { zone: number, rarity: string, kind: string? }): string
	if item.kind and (EggSpec.placeOf(item.kind) == item.zone or item.kind == Rewards.WHEEL_PET.egg) then
		return item.kind
	end
	return EggSpec.pickEgg(item.zone, item.rarity, 0) or "Leafy"
end

-- The pet that hatches from an egg (its design name).
function Hatchery.petOf(eggKind: string): string
	if eggKind == Rewards.WHEEL_PET.egg then
		return Rewards.WHEEL_PET.kind
	end
	for _, zone in Zones.List do
		for _, entry in zone.eggs do
			if entry.egg == eggKind then
				return entry.pet
			end
		end
	end
	return eggKind
end

function Hatchery.eggCapacity(data: Data): number
	return Plots.eggCapacity(data.PenLevel)
end

function Hatchery.petCapacity(data: Data): number
	return Plots.petCapacity(data.PenLevel)
end

-- Whether an egg could go down at (inward, along) without crowding the eggs already there.
local function spotFree(data: Data, inward: number, along: number): boolean
	if not Plots.inPen(data.PenLevel, inward, along, Plots.EGG_MARGIN) then
		return false
	end
	for _, other in data.Hatching do
		local di, da = other.inward - inward, other.along - along
		if di * di + da * da < Plots.EGG_SPACING * Plots.EGG_SPACING then
			return false
		end
	end
	return true
end

-- The nearest free spot for an egg to (inward, along) in the pen, or nil if there is no room nearby.
function Hatchery.freeSpot(data: Data, inward: number, along: number): (number?, number?)
	local i, a = Plots.clampToPen(data.PenLevel, inward, along, Plots.EGG_MARGIN)
	if spotFree(data, i, a) then
		return i, a
	end
	for ring = 1, 4 do
		local radius = Plots.EGG_SPACING * ring
		local steps = 8 * ring
		for step = 0, steps - 1 do
			local angle = step / steps * math.pi * 2
			local ci, ca = i + math.cos(angle) * radius, a + math.sin(angle) * radius
			if spotFree(data, ci, ca) then
				return ci, ca
			end
		end
	end
	return nil, nil
end

-- Puts an egg from the inventory down in the pen, at (inward, along) or the nearest free spot. Returns it, or nil
-- and why not: "NoEgg", "Full" (as many eggs are hatching as the pen allows), "NoRoom".
function Hatchery.place(data: Data, eggUid: string, inward: number, along: number, now: number): (Incubating?, string?)
	local index = nil
	for position, item in data.Eggs do
		if item.uid == eggUid then
			index = position
			break
		end
	end
	if index == nil then
		return nil, "NoEgg"
	end
	if #data.Hatching >= Hatchery.eggCapacity(data) then
		return nil, "Full"
	end
	local spotInward, spotAlong = Hatchery.freeSpot(data, inward, along)
	if spotInward == nil or spotAlong == nil then
		return nil, "NoRoom"
	end
	local item = table.remove(data.Eggs, index) :: EggItem
	local entry: Incubating = {
		uid = item.uid,
		zone = item.zone,
		rarity = item.rarity,
		kind = Hatchery.eggKindOf(item),
		kg = Weight.clean(item.kg),
		placedAt = now,
		-- The tutorial's starter egg grows in Tutorial.GROW_TIME: the rest of its rarity's time is banked at once.
		bonus = if item.starter
			then math.max(0, HatchMath.hatchTime(item.zone, item.rarity, item.kg) - Tutorial.GROW_TIME)
			else 0,
		inward = spotInward,
		along = spotAlong,
		variant = item.variant,
		starter = item.starter,
	}
	table.insert(data.Hatching, entry)
	return entry, nil
end

-- The eggs that have finished growing by `now`: ready to open.
function Hatchery.ready(data: Data, now: number): { Incubating }
	local done = {}
	for _, entry in data.Hatching do
		if HatchMath.timeLeft(entry, now) <= 0 then
			table.insert(done, entry)
		end
	end
	return done
end

local function penCount(data: Data): number
	local count = 0
	for _, pet in data.Pets do
		if pet.inPen then
			count += 1
		end
	end
	return count
end

-- Hatches an egg: it leaves the pen and its pet joins the player's pets, Normal or (by `variantRoll`, a random
-- number in [0, 1)) a Gold, Diamond or Rainbow mutation, weighing what its egg did. A new pet goes straight into the
-- pen if there is room. Returns it.
function Hatchery.hatch(data: Data, entry: Incubating, now: number, petUid: string, variantRoll: number): Pet?
	local index = table.find(data.Hatching, entry)
	if index == nil then
		return nil
	end
	table.remove(data.Hatching, index)
	local pet: Pet = {
		uid = petUid,
		kind = Hatchery.petOf(entry.kind),
		egg = entry.kind,
		zone = entry.zone,
		rarity = entry.rarity,
		-- (The tutorial's starter egg always hatches a Normal pet.)
		variant = entry.variant or (if entry.starter then "Normal" else PetWorth.rollVariant(variantRoll)),
		kg = Weight.clean(entry.kg),
		inPen = penCount(data) < Hatchery.petCapacity(data),
		hatchedAt = now,
	}
	table.insert(data.Pets, pet)
	Hatchery.discover(data, pet)
	return pet
end

-- Opens a ready egg (decided: hatching is manual, so a finished egg waits in the pen until its owner opens it) and
-- hatches it (see Hatchery.hatch). Returns the pet, or nil and why not: "NoEgg", "NotReady" (still growing),
-- "TooManyPets" (the player already has Tuning.MAX_PETS pets: the egg waits until they sell one).
function Hatchery.open(data: Data, uid: string, now: number, petUid: string, variantRoll: number): (Pet?, string?)
	local entry = nil
	for _, candidate in data.Hatching do
		if candidate.uid == uid then
			entry = candidate
			break
		end
	end
	if entry == nil then
		return nil, "NoEgg"
	end
	if HatchMath.timeLeft(entry, now) > 0 then
		return nil, "NotReady"
	end
	if #data.Pets >= Tuning.MAX_PETS then
		return nil, "TooManyPets"
	end
	return Hatchery.hatch(data, entry, now, petUid, variantRoll), nil
end

-- Seconds of growth (at normal speed) left on the player's growing eggs, added up, or on one egg if `uid` is given:
-- what Skip Growth's price is worked out from (Config/Shop).
function Hatchery.growthLeft(data: Data, now: number, uid: string?): number
	local total = 0
	for _, entry in data.Hatching do
		if uid == nil or entry.uid == uid then
			total += HatchMath.timeLeft(entry, now)
		end
	end
	return total
end

-- Finishes growing the player's growing eggs (or the one with `uid`), so they are ready to open (Skip Growth, and the
-- admin panel). Returns how many it finished.
function Hatchery.finishGrowing(data: Data, now: number, uid: string?): number
	local count = 0
	for _, entry in data.Hatching do
		if uid == nil or entry.uid == uid then
			local left = HatchMath.timeLeft(entry, now)
			if left > 0 then
				-- A second over, so rounding never leaves a sliver of time to wait.
				entry.bonus += left + 1
				count += 1
			end
		end
	end
	return count
end

-- Banks the hatching boost from the closure that ended as the cycle starting at `cycleStart` began.
function Hatchery.commitClosure(data: Data, cycleStart: number)
	for _, entry in data.Hatching do
		entry.bonus += HatchMath.closureBonus(entry.placedAt, cycleStart)
	end
end

----------------------------------------------------------------------------------------------------------------
-- Pets

local function findPet(data: Data, uid: string): (Pet?, number?)
	for index, pet in data.Pets do
		if pet.uid == uid then
			return pet, index
		end
	end
	return nil, nil
end

-- The pets in the pen.
function Hatchery.penPets(data: Data): { Pet }
	local list = {}
	for _, pet in data.Pets do
		if pet.inPen then
			table.insert(list, pet)
		end
	end
	return list
end

-- Puts a pet in the pen or takes it out. Returns whether it worked, and why not: "NoPet", "Full".
function Hatchery.setInPen(data: Data, uid: string, inPen: boolean): (boolean, string?)
	local pet = findPet(data, uid)
	if pet == nil then
		return false, "NoPet"
	end
	if inPen and not pet.inPen and penCount(data) >= Hatchery.petCapacity(data) then
		return false, "Full"
	end
	pet.inPen = inPen
	return true, nil
end

-- Fills the pen with the player's best pets: the ones that earn the most (the newest first among equals).
function Hatchery.equipBest(data: Data)
	local sorted = table.clone(data.Pets)
	table.sort(sorted, function(a, b)
		local incomeA, incomeB = PetWorth.income(a), PetWorth.income(b)
		if incomeA ~= incomeB then
			return incomeA > incomeB
		end
		return a.hatchedAt > b.hatchedAt
	end)
	local capacity = Hatchery.petCapacity(data)
	for index, pet in sorted do
		pet.inPen = index <= capacity
	end
end

-- Sells a pet. Returns the dollars it fetched, or nil if the player has no such pet.
function Hatchery.sell(data: Data, uid: string): number?
	local pet, index = findPet(data, uid)
	if pet == nil or index == nil then
		return nil
	end
	table.remove(data.Pets, index)
	if data.Mount == uid then
		data.Mount = ""
	end
	local price = PetWorth.sellPrice(pet)
	data.Dollars += price
	return price
end

-- Chooses the pet to ride ("" for none). Returns whether the player has it.
function Hatchery.setMount(data: Data, uid: string): boolean
	if uid ~= "" and findPet(data, uid) == nil then
		return false
	end
	data.Mount = uid
	return true
end

-- The pet the player rides, if they have chosen one.
function Hatchery.mount(data: Data): Pet?
	if data.Mount == "" then
		return nil
	end
	return (findPet(data, data.Mount))
end

----------------------------------------------------------------------------------------------------------------
-- Money and the pen

-- Dollars a second the pets in the pen earn together.
-- Dollars a second from the pets in the pen. `multiplier` is for boosts such as the x2 Dollars pass.
function Hatchery.income(data: Data, multiplier: number?): number
	local total = 0
	for _, pet in data.Pets do
		if pet.inPen then
			total += PetWorth.income(pet)
		end
	end
	return total * (multiplier or 1)
end

-- Buys the next pen level. Returns whether it worked and why not ("Max", "Money"), and what it cost.
function Hatchery.upgradePen(data: Data): (boolean, string?, number?)
	local cost = PetWorth.penUpgradeCost(data.PenLevel)
	if cost == nil then
		return false, "Max", nil
	end
	if data.Dollars < cost then
		return false, "Money", cost
	end
	data.Dollars -= cost
	data.PenLevel += 1
	return true, nil, cost
end

-- Raises the pen a level for free (a Robux purchase). Returns whether it could.
function Hatchery.raisePen(data: Data): boolean
	if PetWorth.penUpgradeCost(data.PenLevel) == nil then
		return false
	end
	data.PenLevel += 1
	return true
end

----------------------------------------------------------------------------------------------------------------

-- What the player's device is told: copies of their eggs, hatching eggs and pets, and their pen and money.
function Hatchery.state(data: Data, incomeMultiplier: number?)
	local eggs = {}
	for _, item in data.Eggs do
		table.insert(eggs, {
			uid = item.uid,
			zone = item.zone,
			rarity = item.rarity,
			kind = Hatchery.eggKindOf(item),
			kg = item.kg,
			claimedAt = item.claimedAt,
			variant = item.variant,
			starter = item.starter,
		})
	end
	return {
		eggs = eggs,
		hatching = table.clone(data.Hatching),
		pets = table.clone(data.Pets),
		penLevel = data.PenLevel,
		eggCapacity = Hatchery.eggCapacity(data),
		petCapacity = Hatchery.petCapacity(data),
		dollars = data.Dollars,
		income = Hatchery.income(data, incomeMultiplier),
		mount = data.Mount,
	}
end

return Hatchery
