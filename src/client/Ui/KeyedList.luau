-- A list of UI rows kept by key: a row is built when its key appears, destroyed when its key goes or its value
-- changes, and otherwise left exactly as it is. Fusion's own ForPairs can hand a removed row's place to another key and
-- rebuild that key's row (which rows it reuses depends on table order), which throws away 3D pictures and breaks
-- anything holding on to a row. Used by the Growing Eggs panel's rows and the Sell stall's cards.

local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion

local KeyedList = {}

-- Builds a row for each key of `input` (a Fusion state holding { [key]: value }) with `make(rowScope, key, value)`.
-- Returns a Fusion value holding the rows' instances, to put in [Children]. A row is rebuilt only if its value is no
-- longer the same (==) value, so keep unchanged values the same tables.
function KeyedList.build(scope, input, make: (any, any, any) -> Instance)
	local rows: { [any]: { scope: any, instance: Instance, value: any } } = {}
	local out = scope:Value({})

	local function sync()
		local now = Fusion.peek(input) or {}
		local changed = false
		for key, row in rows do
			if now[key] == nil or now[key] ~= row.value then
				Fusion.doCleanup(row.scope)
				rows[key] = nil
				changed = true
			end
		end
		for key, value in now do
			if rows[key] == nil then
				local rowScope = Fusion.innerScope(scope)
				rows[key] = { scope = rowScope, instance = make(rowScope, key, value), value = value }
				changed = true
			end
		end
		if changed then
			local list = {}
			for _, row in rows do
				table.insert(list, row.instance)
			end
			out:set(list)
		end
	end

	sync()
	scope:Observer(input):onChange(sync)
	-- Each row's scope is inside `scope` (Fusion.innerScope), so cleaning `scope` up destroys every row.
	return out
end

return KeyedList
