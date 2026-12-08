-- Runs the tutorial for brand-new players (decided 3 Dec 2026, changed 4 Dec; Config/Tutorial, the rules in
-- Logic/Tutorial). Their own device shows it (the client's TutorialController); this service decides which step they
-- are on and tells their device (Net.TutorialStep), puts them on the START ZONE, and looks after their starter egg on
-- the runway (RunwayService):
--
--   Jump   they appear on the START ZONE (and again there if they respawn before the catch: PlotService); their
--          starter egg waits just past it, and sets off the moment they leap. Their device hides every other egg and
--          player until the catch
--   Ride   they are on an egg; their starter egg's ride can't fail (Logic/RunwaySim)
--   Home   caught (saved as CAUGHT): they jump off, and their device puts them back at their gate in a puff
--   Plant  the egg is in their inventory, to put down in their pen
--   Grow   it grows (a starter egg in Tutorial.GROW_TIME seconds: Logic/Hatchery)
--   Open   it is ready: they open it
--   Pet    it hatched (always Normal): their first pet. The tutorial is done (saved as DONE)
--
-- Missing the starter egg costs nothing: their device puts them back on the START ZONE instead of a splat, and the egg
-- goes back to wait for them once they are off the runway. Skip ends it at any time. Leaving before the catch starts it
-- over next time; after it, it picks up where the egg is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CycleClock = require(Shared.CycleClock)
local Net = require(Shared.Net)
local Plots = require(Shared.Plots)
local Runway = require(Shared.Runway)
local TutorialConfig = require(Shared.Config.Tutorial)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local RunwayService = require(script.Parent.RunwayService)
local Tutorial = require(script.Parent.Parent.Logic.Tutorial)

-- How often (seconds) everyone's step is worked out again.
local UPDATE_INTERVAL = 0.1

local TutorialService = {}

type State = {
	-- Their starter egg on the runway, while they have not caught one.
	eggId: number?,
	-- What their device was last told, so it is only told again when something changes.
	sentStep: string?,
	sentKey: string?,
}

-- Players in the tutorial now, by Player.
local states: { [Player]: State } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Where a player in the tutorial appears before the catch: on the START ZONE, facing down the runway.
local function startSpot(): CFrame
	local x, z = TutorialConfig.START_SPOT.x, TutorialConfig.START_SPOT.z
	local spot = Vector3.new(x, Runway.groundY(x, z) + 3, z)
	return CFrame.lookAt(spot, spot + Vector3.new(0, 0, 1))
end

-- Whether a player should appear on the START ZONE rather than at their plot: in the tutorial and not caught yet.
local function startsAtRunway(player: Player): boolean
	local data = DataService.GetData(player)
	return states[player] ~= nil and data ~= nil and data.Tutorial == TutorialConfig.STARTED
end

-- Tells the player's device the step they are on, if it (or what goes with it) has changed.
local function send(player: Player, state: State, step: string, info: { [string]: any })
	local parts = {}
	for _, key in { "eggId", "penLevel", "x", "z", "readyAt", "pet", "variant" } do
		local value = info[key]
		table.insert(parts, if typeof(value) == "number" then tostring(math.floor(value * 10)) else tostring(value))
	end
	local key = table.concat(parts, ",")
	if step == state.sentStep and key == state.sentKey then
		return
	end
	state.sentStep, state.sentKey = step, key
	info.plot = PlotService.GetPlot(player)
	Net.TutorialStep:FireClient(player, step, info)
end

local function removeEgg(state: State)
	if state.eggId then
		RunwayService.RemoveStarterEgg(state.eggId)
		state.eggId = nil
	end
end

-- The tutorial is over for this player (finished, skipped or switched off): their starter egg goes, and their
-- device is told.
local function finish(player: Player, step: string, info: { [string]: any }?)
	local state = states[player]
	if state then
		removeEgg(state)
		states[player] = nil
	end
	info = info or {}
	info.plot = PlotService.GetPlot(player)
	Net.TutorialStep:FireClient(player, step, info)
end

-- Before the catch: keeps their starter egg on the runway (put down again after a closure or the end of its lap),
-- sets it off when they leap, sends it back to wait once they are off the runway without having caught it, and
-- works out their step.
local function beforeCatch(player: Player, state: State, time: number)
	local riding = RunwayService.IsRiding(player)
	local root = rootOf(player)
	local egg = if state.eggId then RunwayService.GetStarterEgg(state.eggId) else nil
	if egg == nil and not riding and CycleClock.getState(time).phase ~= "Closed" then
		state.eggId = RunwayService.AddStarterEgg(player)
		egg = if state.eggId then RunwayService.GetStarterEgg(state.eggId) else nil
	end
	if state.eggId and egg and not egg.ridden then
		if egg.waiting and root and root.Position.Z >= 0 then
			RunwayService.StartStarterEgg(state.eggId)
		elseif not egg.waiting and not riding and (root == nil or root.Position.Z < 0) then
			RunwayService.ResetStarterEgg(state.eggId)
		end
	end
	send(player, state, Tutorial.beforeCatch(riding), { eggId = state.eggId })
end

-- After the catch: their step comes from where the egg is. Once it has hatched, the tutorial is done.
local function afterCatch(player: Player, state: State, data, time: number)
	if RunwayService.IsRiding(player) then
		-- Still rolling on the egg they caught: jump off to go home.
		send(player, state, "Home", {})
		return
	end
	local step, entry = Tutorial.afterCatch(data, time)
	if step == "Pet" then
		data.Tutorial = TutorialConfig.DONE
		local pet = data.Pets[#data.Pets]
		finish(player, "Pet", { pet = if pet then pet.kind else nil, variant = if pet then pet.variant else nil })
		return
	end
	local info: { [string]: any } = { penLevel = data.PenLevel }
	local plot = PlotService.GetPlot(player)
	if entry and plot then
		info.x, info.z = Plots.point(plot, entry.inward, entry.along)
		info.readyAt = Tutorial.readyAt(entry, time)
	end
	send(player, state, step, info)
end

local function update(player: Player, state: State)
	local data = DataService.GetData(player)
	if data == nil then
		return
	end
	local time = now()
	if data.Tutorial == TutorialConfig.STARTED then
		beforeCatch(player, state, time)
	elseif data.Tutorial == TutorialConfig.CAUGHT then
		removeEgg(state)
		afterCatch(player, state, data, time)
	else
		finish(player, "Done")
	end
end

-- Starts (or picks up) the tutorial for a player whose save says they have not finished it. Before the catch they are
-- put on the START ZONE straight away (unless they are riding an egg).
local function begin(player: Player)
	local old = states[player]
	if old then
		removeEgg(old)
	end
	local state: State = { eggId = nil, sentStep = nil, sentKey = nil }
	states[player] = state
	local root = rootOf(player)
	if root and startsAtRunway(player) and not RunwayService.IsRiding(player) then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = startSpot()
	end
	update(player, state)
end

local function onDataLoaded(player: Player, data)
	if not TutorialConfig.ENABLED then
		return
	end
	local status = Tutorial.onLoad(data)
	if status ~= TutorialConfig.DONE then
		begin(player)
	end
end

-- Their device's Skip button.
local function onSkip(player: Player)
	local data = DataService.GetData(player)
	if data == nil or states[player] == nil then
		return
	end
	data.Tutorial = TutorialConfig.DONE
	finish(player, "Done")
end

-- A player claimed an egg: if it is their tutorial's catch, the rest of the tutorial follows the egg.
local function onClaimed(player: Player, _starter: boolean)
	local data = DataService.GetData(player)
	if data and states[player] and data.Tutorial == TutorialConfig.STARTED then
		data.Tutorial = TutorialConfig.CAUGHT
	end
end

-- For the admin panel: starts the tutorial again from the beginning, whatever the player has.
function TutorialService.Restart(player: Player): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	data.Tutorial = TutorialConfig.STARTED
	begin(player)
	return true
end

-- For the admin panel: ends it, as Skip does.
function TutorialService.Finish(player: Player): boolean
	local data = DataService.GetData(player)
	if data == nil then
		return false
	end
	data.Tutorial = TutorialConfig.DONE
	finish(player, "Done")
	return true
end

-- Whether a player is in the tutorial now.
function TutorialService.IsActive(player: Player): boolean
	return states[player] ~= nil
end

function TutorialService.Init()
	Net.SkipTutorial.OnServerEvent:Connect(onSkip)
	RunwayService.OnClaimed(onClaimed)
	DataService.OnLoaded(onDataLoaded)
	-- Before the catch, they appear on the START ZONE rather than at their plot.
	PlotService.SpawnElsewhere(function(player)
		return if startsAtRunway(player) then startSpot() else nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		local state = states[player]
		if state then
			removeEgg(state)
			states[player] = nil
		end
	end)
end

function TutorialService.Start()
	while true do
		for player, state in states do
			if player.Parent == Players then
				update(player, state)
			end
		end
		task.wait(UPDATE_INTERVAL)
	end
end

return TutorialService
