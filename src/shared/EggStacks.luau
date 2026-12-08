--!strict
-- Eggs not yet put down, in stacks: one tool in the player's Roblox inventory (the server's EggToolService) and one
-- card in the Inventory panel's Eggs tab (Ui/InventoryPanel) for each stack. Eggs share a stack only when they are
-- exactly the same: the same kind, mutation, weight, zone and rarity, and both the tutorial's starter egg or neither
-- (decided 5 Dec 2026: eggs of different sizes or mutations used to share one stack per kind). Weights are whole kg
-- (Shared/Weight), so most eggs are a stack of their own.
-- Worked out the same way on the server and on each player's device. Pure (no Roblox APIs) so the test runner can
-- load it outside Studio.

local Weight = require(script.Parent.Weight)

local EggStacks = {}

-- An egg in the inventory, as saved (Logic/Hatchery's EggItem) or as sent to the player's device.
export type Egg = {
	uid: string,
	kind: string?,
	zone: number?,
	rarity: string?,
	kg: number?,
	variant: string?,
	starter: boolean?,
}

-- Eggs that are exactly the same. `uids` are theirs, in the order they were claimed.
export type Stack = {
	key: string,
	kind: string,
	zone: number,
	rarity: string,
	kg: number,
	-- The mutation its pet hatches with (a fused egg's, or Molten for a magma egg), or nil for none.
	variant: string?,
	starter: boolean,
	uids: { string },
	count: number,
}

-- The mutation an egg carries, or nil: "Normal" counts as none.
local function mutationOf(egg: Egg): string?
	local variant = egg.variant
	return if type(variant) == "string" and variant ~= "" and variant ~= "Normal" then variant else nil
end

-- What sets an egg's stack apart, as one string: eggs with the same key are exactly the same. `kind` overrides the
-- egg's own (the server passes the kind an old save's egg counts as: Logic/Hatchery.eggKindOf).
function EggStacks.key(egg: Egg, kind: string?): string
	return table.concat({
		kind or egg.kind or "",
		mutationOf(egg) or "Normal",
		tostring(Weight.clean(egg.kg)),
		tostring(egg.zone or 0),
		egg.rarity or "",
		if egg.starter then "Starter" else "",
	}, "|")
end

-- The eggs in stacks, in the order each stack's first egg was claimed. `kindOf` gives the kind each egg counts as
-- (its own if left out).
function EggStacks.group(eggs: { Egg }, kindOf: ((Egg) -> string)?): { Stack }
	local byKey: { [string]: Stack } = {}
	local stacks: { Stack } = {}
	for _, egg in eggs do
		local kind = if kindOf then kindOf(egg) else egg.kind or ""
		local key = EggStacks.key(egg, kind)
		local stack = byKey[key]
		if stack == nil then
			stack = {
				key = key,
				kind = kind,
				zone = egg.zone or 0,
				rarity = egg.rarity or "Common",
				kg = Weight.clean(egg.kg),
				variant = mutationOf(egg),
				starter = egg.starter == true,
				uids = {},
				count = 0,
			}
			byKey[key] = stack
			table.insert(stacks, stack)
		end
		table.insert(stack.uids, egg.uid)
		stack.count += 1
	end
	return stacks
end

-- A stack's name, as the hotbar shows it: its mutation (if any), the egg's name, its weight, and how many there are
-- if more than one ("Molten Acorn Egg (1.2K kg) x3").
function EggStacks.label(eggName: string, stack: { variant: string?, kg: number, count: number }): string
	local mutation = if stack.variant and stack.variant ~= "Normal" then `{stack.variant} ` else ""
	local name = `{mutation}{eggName} ({Weight.format(stack.kg)})`
	return if stack.count > 1 then `{name} x{stack.count}` else name
end

return EggStacks
