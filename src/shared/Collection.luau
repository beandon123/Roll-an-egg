--!strict
-- The Index (the collection book): a page for each zone, in runway order, and one for the Golem Egg; on each page its
-- pets, most common first. A pet is found once the player has had it in any mutation (their saved `Discovered`, kept
-- when the pet is sold). Each pet found has a reward to claim, and each page completed a bigger one (Config/Index).
-- Worked out the same way on the server (which pays) and on each player's device (which shows it).
-- Pure math (no Roblox APIs) so the test runner can load it outside Studio.

local GolemEgg = require(script.Parent.Config.GolemEgg)
local Index = require(script.Parent.Config.Index)
local PetWorth = require(script.Parent.PetWorth)
local Saddles = require(script.Parent.Config.Saddles)
local Weights = require(script.Parent.Config.Weights)
local Zones = require(script.Parent.Config.Zones)

export type Entry = { kind: string, egg: string, zone: number, rarity: string, page: string }
export type Page = {
	id: string,
	name: string,
	-- The zone, or nil for the Golem Egg's page.
	zone: number?,
	entries: { Entry },
	mutations: { string },
}
-- saddle: a zone page's saddle (Config/Saddles), given with its reward.
export type Reward = { dollars: number, stamina: number, saddle: string? }

local Collection = {}

local pages: { Page } = {}
for _, zone in Zones.List do
	if #zone.eggs > 0 then
		local page: Page =
			{ id = zone.key, name = zone.name, zone = zone.id, entries = {}, mutations = Index.MUTATIONS }
		for _, egg in zone.eggs do
			table.insert(
				page.entries,
				{ kind = egg.pet, egg = egg.egg, zone = zone.id, rarity = egg.rarity, page = page.id }
			)
		end
		table.insert(pages, page)
	end
end
do
	local page: Page = {
		id = "GolemEgg",
		name = GolemEgg.NAME,
		zone = nil,
		entries = {},
		mutations = Index.GOLEM_MUTATIONS,
	}
	for _, golem in GolemEgg.pets do
		table.insert(
			page.entries,
			{ kind = golem.pet, egg = GolemEgg.EGG, zone = GolemEgg.ZONE, rarity = golem.rarity, page = page.id }
		)
	end
	table.insert(pages, page)
end

local pagesById: { [string]: Page } = {}
local entriesByKind: { [string]: Entry } = {}
for _, page in pages do
	pagesById[page.id] = page
	for _, entry in page.entries do
		entriesByKind[entry.kind] = entry
	end
end

Collection.Pages = pages
Collection.PagesById = pagesById
Collection.EntriesByKind = entriesByKind

-- The keys rewards are saved under: "pet:Fox", "page:Forest".
function Collection.petKey(kind: string): string
	return "pet:" .. kind
end
function Collection.pageKey(pageId: string): string
	return "page:" .. pageId
end

-- Whether the player has ever had this pet, in any mutation.
function Collection.isFound(discovered: { [string]: boolean }, kind: string): boolean
	local prefix = kind .. "/"
	for key, found in discovered do
		if found and string.sub(key, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- How many of its page's mutations the player has had this pet in, and how many there are.
function Collection.mutationsFound(discovered: { [string]: boolean }, entry: Entry): (number, number)
	local page = pagesById[entry.page]
	local list = if page then page.mutations else Index.MUTATIONS
	local count = 0
	for _, mutation in list do
		if discovered[`{entry.kind}/{mutation}`] then
			count += 1
		end
	end
	return count, #list
end

-- What finding a pet pays: dollars, and Max Stamina for good.
function Collection.petReward(entry: Entry): Reward
	local income =
		PetWorth.income({ zone = entry.zone, rarity = entry.rarity, variant = "Normal", kg = Weights.TYPICAL_KG })
	local zone = Zones.List[entry.zone]
	-- A rarity no egg of its zone drops (the Divine Fortress Golem) counts as half again the zone's dearest egg.
	local requirement = 0
	if zone then
		local dearest = 0
		for _, value in zone.stamina do
			dearest = math.max(dearest, value)
		end
		requirement = zone.stamina[entry.rarity] or dearest * 1.5
	end
	return {
		dollars = math.floor(income * Index.PET_DOLLAR_SECONDS + 0.5),
		stamina = math.max(1, math.floor(requirement * Index.PET_STAMINA_SHARE + 0.5)),
	}
end

-- What completing a page pays.
function Collection.pageReward(page: Page): Reward
	local dollars, stamina = 0, 0
	for _, entry in page.entries do
		local reward = Collection.petReward(entry)
		dollars += reward.dollars
		stamina += reward.stamina
	end
	local saddle = Saddles.ById[page.id]
	return {
		dollars = dollars * Index.PAGE_BONUS,
		stamina = stamina * Index.PAGE_BONUS,
		saddle = if saddle then saddle.id else nil,
	}
end

-- Whether every pet on a page has been found.
function Collection.isComplete(discovered: { [string]: boolean }, page: Page): boolean
	for _, entry in page.entries do
		if not Collection.isFound(discovered, entry.kind) then
			return false
		end
	end
	return true
end

-- The reward behind a key ("pet:Fox", "page:Forest"), and whether it can be claimed now (found or complete, and not
-- claimed yet). Nil for a key that is no reward.
function Collection.rewardOf(
	discovered: { [string]: boolean },
	claimed: { [string]: boolean },
	key: string
): (Reward?, boolean)
	local kind = string.match(key, "^pet:(.+)$")
	if kind then
		local entry = entriesByKind[kind]
		if entry == nil then
			return nil, false
		end
		return Collection.petReward(entry), not claimed[key] and Collection.isFound(discovered, kind)
	end
	local pageId = string.match(key, "^page:(.+)$")
	local page = if pageId then pagesById[pageId] else nil
	if page == nil then
		return nil, false
	end
	return Collection.pageReward(page), not claimed[key] and Collection.isComplete(discovered, page)
end

-- Every reward that can be claimed now, pets first, in book order.
function Collection.claimable(discovered: { [string]: boolean }, claimed: { [string]: boolean }): { string }
	local keys = {}
	for _, page in pages do
		for _, entry in page.entries do
			local key = Collection.petKey(entry.kind)
			local _, ready = Collection.rewardOf(discovered, claimed, key)
			if ready then
				table.insert(keys, key)
			end
		end
	end
	for _, page in pages do
		local key = Collection.pageKey(page.id)
		local _, ready = Collection.rewardOf(discovered, claimed, key)
		if ready then
			table.insert(keys, key)
		end
	end
	return keys
end

-- How many of the book's pets the player has found, and how many there are ("Unlocked: 65/71").
function Collection.counts(discovered: { [string]: boolean }): (number, number)
	local found, total = 0, 0
	for _, page in pages do
		for _, entry in page.entries do
			total += 1
			if Collection.isFound(discovered, entry.kind) then
				found += 1
			end
		end
	end
	return found, total
end

-- Dollars a second a typical Normal one of this pet earns (the Index's "$1/s").
function Collection.income(entry: Entry): number
	return PetWorth.income({ zone = entry.zone, rarity = entry.rarity, variant = "Normal", kg = Weights.TYPICAL_KG })
end

return Collection
