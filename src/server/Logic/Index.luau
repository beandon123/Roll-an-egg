--!strict
-- The rules for claiming the Index's rewards (Shared/Collection): a pet's once it has been found, a page's once all
-- its pets have been. Each pays dollars and Max Stamina for good (Config/Index), and can be claimed once.
--
-- Like the other rules in Logic/, this works on a player's saved data with no players, parts or remotes, so it is
-- covered by tests outside Studio. IndexService checks what clients send and runs it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local Collection = require(Shared.Collection)

export type Claimed = { dollars: number, stamina: number, count: number }

local Index = {}

-- The keys the client may ask for: one reward, or every one ready.
Index.ALL = "All"

local function claimedOf(data): { [string]: boolean }
	data.IndexClaimed = data.IndexClaimed or {}
	return data.IndexClaimed
end

-- What the player's device is told: the pets they have found ("Fox/Gold" keys) and the rewards they have claimed.
function Index.state(data): { discovered: { string }, claimed: { string } }
	local discovered, claimed = {}, {}
	for key, found in data.Discovered or {} do
		if found then
			table.insert(discovered, key)
		end
	end
	for key, done in claimedOf(data) do
		if done then
			table.insert(claimed, key)
		end
	end
	table.sort(discovered)
	table.sort(claimed)
	return { discovered = discovered, claimed = claimed }
end

-- Claims one reward ("pet:Fox", "page:Forest") or, with Index.ALL, every one ready. Pays the dollars and adds the Max
-- Stamina (to MaxStaminaBonus, like the shop's). Returns what was paid; `count` is 0 if nothing could be claimed.
function Index.claim(data, key: string): Claimed
	local discovered = data.Discovered or {}
	local claimed = claimedOf(data)
	local keys = if key == Index.ALL then Collection.claimable(discovered, claimed) else { key }
	local total: Claimed = { dollars = 0, stamina = 0, count = 0 }
	for _, one in keys do
		local reward, ready = Collection.rewardOf(discovered, claimed, one)
		if reward and ready then
			claimed[one] = true
			total.dollars += reward.dollars
			total.stamina += reward.stamina
			total.count += 1
		end
	end
	data.Dollars = (data.Dollars or 0) + total.dollars
	data.MaxStaminaBonus = (data.MaxStaminaBonus or 0) + total.stamina
	return total
end

return Index
