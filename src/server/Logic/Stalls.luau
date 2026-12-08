--!strict
-- The rules of the hub's stalls: buying and equipping trails at the Trails stall (and the trails the shop's packs
-- give), and selling eggs at the Sell stall. Both pay and charge in dollars.
--
-- These functions change a player's saved data table directly and never touch players, parts, or remotes:
-- StationService checks what clients send, calls these, and tells the client what changed. Keeping them free of
-- Roblox objects means they are covered by tests that run outside Studio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local EggSpec = require(Shared.EggSpec)
local Rewards = require(Shared.Config.Rewards)
local Trails = require(Shared.Config.Trails)

local Hatchery = require(script.Parent.Hatchery)

-- Why a trail purchase or equip did or did not go through.
export type TrailResult =
	"Bought"
	| "BoughtAndEquipped"
	| "Equipped"
	| "Unknown"
	| "Owned"
	| "NotOwned"
	| "NotEnoughDollars"

local Stalls = {}

-- Adds a trail to what the player owns, and equips it unless the one already equipped boosts stamina more.
-- Returns whether it was equipped.
local function addTrail(data, trail: Trails.TrailInfo): boolean
	data.Trails.Owned[trail.id] = true
	local equipped = Trails.ById[data.Trails.Equipped]
	if equipped == nil or trail.stamina >= equipped.stamina then
		data.Trails.Equipped = trail.id
		return true
	end
	return false
end

-- Buys a trail (any trail, the packs' ones included). A new trail is equipped straight away unless the one already
-- equipped boosts stamina more.
function Stalls.buyTrail(data, trailId: string): (boolean, TrailResult)
	local trail = Trails.ById[trailId]
	if trail == nil then
		return false, "Unknown"
	end
	if data.Trails.Owned[trailId] then
		return false, "Owned"
	end
	if data.Dollars < trail.price then
		return false, "NotEnoughDollars"
	end

	data.Dollars -= trail.price
	if addTrail(data, trail) then
		return true, "BoughtAndEquipped"
	end
	return true, "Bought"
end

-- Gives a player a trail for free (a pack from the shop), equipped unless theirs boosts more. Returns whether they
-- did not have it already.
function Stalls.giveTrail(data, trailId: string): boolean
	local trail = Trails.ById[trailId]
	if trail == nil or data.Trails.Owned[trailId] then
		return false
	end
	addTrail(data, trail)
	return true
end

-- Equips a trail the player owns.
function Stalls.equipTrail(data, trailId: string): (boolean, TrailResult)
	if Trails.ById[trailId] == nil then
		return false, "Unknown"
	end
	if not data.Trails.Owned[trailId] then
		return false, "NotOwned"
	end
	data.Trails.Equipped = trailId
	return true, "Equipped"
end

-- The ids of the trails a player owns, in the stall's order (cheapest first).
function Stalls.ownedTrails(data): { string }
	local owned = {}
	for _, trail in Trails.All do
		if data.Trails.Owned[trail.id] then
			table.insert(owned, trail.id)
		end
	end
	return owned
end

-- Dollars one egg sells for (half its stamina requirement, so heavier eggs fetch more: Shared/EggSpec.sellValue), or
-- nil if it is not for sale: not an egg any zone drops, or the Obsidian Drake's, the Lucky Wheel's rarest prize
-- (Config/Rewards.WHEEL_PET; proposed: so it is never sold by mistake).
function Stalls.eggValue(item: { zone: number, rarity: string, kg: number?, kind: string? }): number?
	if item.kind == Rewards.WHEEL_PET.egg then
		return nil
	end
	return EggSpec.sellValue(item.zone, item.rarity, item.kg)
end

-- Sells up to `count` of the player's eggs of one kind (an egg kind from Config/Zones, such as "Acorn"): the lightest
-- (cheapest) first, and the newest first among eggs of the same worth. Eggs already put down in the pen are not for
-- sale. Returns how many were sold and the dollars they made.
function Stalls.sellEggs(data, kind: string, count: number): (number, number)
	if count < 1 then
		return 0, 0
	end
	local candidates = {}
	for index, egg in data.Eggs do
		local value = Stalls.eggValue(egg)
		if value and Hatchery.eggKindOf(egg) == kind then
			table.insert(candidates, { index = index, value = value })
		end
	end
	table.sort(candidates, function(a, b)
		if a.value ~= b.value then
			return a.value < b.value
		end
		return a.index > b.index
	end)
	local chosen = {}
	local sold, dollars = 0, 0
	for _, candidate in candidates do
		if sold >= count then
			break
		end
		table.insert(chosen, candidate.index)
		sold += 1
		dollars += candidate.value
	end
	-- Taken out from the back, so the places of the rest do not move.
	table.sort(chosen, function(a, b)
		return a > b
	end)
	for _, index in chosen do
		table.remove(data.Eggs, index)
	end
	data.Dollars += dollars
	data.Stats.EggsSold = (data.Stats.EggsSold or 0) + sold
	return sold, dollars
end

-- Whether a pet may be sold at the Sell stall: not while it is in the pen (like the owner's reference: "equipped in
-- your pen cannot be sold"), nor while it is the pet the player rides.
function Stalls.canSellPet(data, pet: { uid: string, inPen: boolean }): boolean
	return not pet.inPen and data.Mount ~= pet.uid
end

-- Sells the pets and eggs picked on the Sell stall's cards, by uid (the stall's "Sell (n)"): pets for their price
-- (Shared/PetWorth.sellPrice), eggs for half their stamina requirement. Pets that may not be sold (Stalls.canSellPet),
-- eggs already in the pen, and uids the player does not have are skipped. Returns how many were sold and the dollars
-- they made.
function Stalls.sellItems(data, petUids: { string }, eggUids: { string }): (number, number)
	local sold, dollars = 0, 0
	for _, uid in petUids do
		local pet = nil
		for _, candidate in data.Pets do
			if candidate.uid == uid then
				pet = candidate
				break
			end
		end
		if pet and Stalls.canSellPet(data, pet) then
			local price = Hatchery.sell(data, uid)
			if price then
				sold += 1
				dollars += price
				data.Stats.PetsSold = (data.Stats.PetsSold or 0) + 1
			end
		end
	end
	for _, uid in eggUids do
		for index, egg in data.Eggs do
			if egg.uid == uid then
				local value = Stalls.eggValue(egg)
				if value then
					table.remove(data.Eggs, index)
					sold += 1
					dollars += value
					data.Dollars += value
					data.Stats.EggsSold = (data.Stats.EggsSold or 0) + 1
				end
				break
			end
		end
	end
	return sold, dollars
end

return Stalls
