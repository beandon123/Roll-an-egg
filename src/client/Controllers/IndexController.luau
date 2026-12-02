-- The local player's side of the Index (Ui/IndexPanel): asks the server which pets they have found and which rewards
-- they have claimed, again whenever their pets change (a hatch, a purchase), and claims rewards when its buttons are
-- pressed. The server decides what is ready and what it pays (IndexService).

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local NumberFormat = Load.shared("NumberFormat")

local IndexPanel = require(script.Parent.Parent.Ui.IndexPanel)
local UiState = require(script.Parent.Parent.Ui.UiState)

local GOOD_COLOR = Color3.fromRGB(120, 235, 130)

local IndexController = {}

-- Seconds to wait after the pets change before asking again, so a burst of changes is one request.
local REFRESH_DELAY = 0.5
local refreshQueued = false

local function refresh()
	local ok, state = pcall(function()
		return Net.GetIndex:InvokeServer()
	end)
	if ok then
		IndexPanel.setState(state)
	end
end

local function queueRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.delay(REFRESH_DELAY, function()
		refreshQueued = false
		refresh()
	end)
end

-- Claims one reward ("pet:Fox", "page:Forest") or every one waiting ("All").
local function claimIndex(key: string)
	task.spawn(function()
		local ok, claimed, paid, state = pcall(function()
			return Net.ClaimIndex:InvokeServer(key)
		end)
		if not ok then
			return
		end
		if typeof(state) == "table" then
			IndexPanel.setState(state)
		end
		if claimed and typeof(paid) == "table" and typeof(paid.dollars) == "number" then
			local stamina = if typeof(paid.stamina) == "number" then paid.stamina else 0
			UiState.showToast(
				`+${NumberFormat.abbreviate(paid.dollars)} and +{NumberFormat.abbreviate(stamina)} Max Stamina!`,
				GOOD_COLOR
			)
		end
	end)
end

function IndexController.Init()
	UiState.actions.claimIndex = claimIndex
	UiState.scope:Observer(UiState.pets):onChange(queueRefresh)
	-- Opening the Index asks again, in case anything was missed.
	UiState.scope:Observer(UiState.openPanel):onChange(function()
		if UiState.Fusion.peek(UiState.openPanel) == "Index" then
			queueRefresh()
		end
	end)
end

function IndexController.Start()
	refresh()
end

return IndexController
