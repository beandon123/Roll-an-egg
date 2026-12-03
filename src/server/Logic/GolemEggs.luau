--!strict
-- The rules for opening Golem Eggs (Config/GolemEgg), the Robux egg sold for a limited time in the shop. Bought eggs
-- open at once, without going through the pen (a bundle of 50 would fill it for hours): each one rolls a golem by the
-- chances on the shop card, then a mutation (Molten among them), and a weight like a runway egg's. The golems join the
-- player's pets, into the pen while it has room, and count in the collection.
--
-- Like the other rules in Logic/, this works on a player's saved data with no players, parts or remotes, so it is
-- covered by tests outside Studio. ShopService runs it when a purchase goes through.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local GolemEgg = require(Shared.Config.GolemEgg)
local Tuning = require(Shared.Config.Tuning)
local Weight = require(Shared.Weight)

local Hatchery = require(script.Parent.Hatchery)

local GolemEggs = {}

-- Most eggs one purchase can open (the biggest bundle).
GolemEggs.MAX_COUNT = 50

-- How many more pets a player has room for under the pet limit (Config/Tuning.MAX_PETS), or math.huge with no limit.
function GolemEggs.room(data): number
	local limit = (Tuning :: any).MAX_PETS
	if type(limit) ~= "number" then
		return math.huge
	end
	return math.max(0, limit - #data.Pets)
end

-- Opens `count` Golem Eggs for the player. `random` returns a number in [0, 1) and is called three times an egg (the
-- golem, its mutation, its weight); `newUid` gives each golem its id. Returns the golems, in the order they hatched.
-- Paid-for eggs always open, even past the pet limit: ShopService checks for room before the purchase.
function GolemEggs.open(data, count: number, random: () -> number, newUid: () -> string, now: number): { Hatchery.Pet }
	local golems = {}
	for _ = 1, math.clamp(math.floor(count), 0, GolemEggs.MAX_COUNT) do
		local entry = GolemEgg.rollPet(random())
		local pet: Hatchery.Pet = {
			uid = newUid(),
			kind = entry.pet,
			egg = GolemEgg.EGG,
			zone = GolemEgg.ZONE,
			rarity = entry.rarity,
			variant = GolemEgg.rollMutation(random()),
			kg = Weight.rollEgg(random()),
			inPen = false,
			hatchedAt = now,
		}
		table.insert(data.Pets, pet)
		Hatchery.discover(data, pet)
		Hatchery.setInPen(data, pet.uid, true)
		table.insert(golems, pet)
	end
	data.Stats = data.Stats or {}
	data.Stats.GolemEggsOpened = (data.Stats.GolemEggsOpened or 0) + #golems
	return golems
end

return GolemEggs
