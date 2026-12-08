-- The reward systems on this device (Config/Rewards): keeps Ui/RewardsState up to date with what the server sends, ticks
-- its clock once a second, and sends the panels' buttons' answers: claim today's reward, claim a gift, spin the wheel,
-- buy spins or gifts sooner. The server decides and pays everything; for a spin it picks the slice, and this device
-- turns the wheel to it, then shows the prize. While a reward panel or the pop-up is open it also moves the panels'
-- animation clock every frame (RewardsState.time).

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local Rewards = Load.shared("Config", "Rewards")

local RewardsState = require(script.Parent.Parent.Ui.RewardsState)
local UiState = require(script.Parent.Parent.Ui.UiState)

local Fusion = UiState.Fusion
local peek = Fusion.peek

local FAILURE_COLOR = Color3.fromRGB(255, 110, 100)
-- Whole turns the wheel makes before it settles on its slice.
local WHEEL_TURNS = 6
-- The panels (UiState.openPanel) whose pieces move.
local ANIMATED = { Daily = true, Gifts = true, Wheel = true }

local RewardController = {}

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function setState(state: unknown)
	if typeof(state) == "table" and typeof((state :: any).now) == "number" then
		RewardsState.state:set(state)
	end
end

local REASONS = {
	Claimed = "You've claimed that already!",
	Locked = "Keep playing to unlock that gift!",
	NoSpins = "No spins left! Come back tomorrow for a free one.",
	NoGift = "That gift doesn't exist.",
}

local function failed(reason: unknown)
	if typeof(reason) == "string" and REASONS[reason] then
		UiState.showToast(REASONS[reason], FAILURE_COLOR, 3)
	end
end

local function claimDaily()
	local ok, result, state = Net.ClaimDaily:InvokeServer()
	setState(state)
	if ok and typeof(result) == "number" and Rewards.DAILY[result] then
		local day = Rewards.DAILY[result]
		RewardsState.won:set({ heading = `DAY {result}: {string.upper(day.title)}`, prizes = day.prizes })
	else
		failed(result)
	end
end

local function claimGift(index: number)
	local ok, result, state = Net.ClaimGift:InvokeServer(index)
	setState(state)
	if ok and typeof(result) == "number" and Rewards.GIFTS[result] then
		RewardsState.won:set({
			heading = `{result * Rewards.GIFT_EVERY // 60} MINUTE GIFT`,
			prizes = Rewards.GIFTS[result].prizes,
		})
	else
		failed(result)
	end
end

-- The angle (degrees, clockwise) the wheel rests at with slice `index` under the pointer at its top. Slices go
-- clockwise from the top, so slice i's middle is (i - 0.5) slices round; `wobble` (-1 to 1) moves the pointer off the
-- middle a little, so each spin stops somewhere new on its slice.
local function restingAngle(index: number, wobble: number): number
	local width = 360 / #Rewards.WHEEL
	return -((index - 0.5) + wobble * 0.35) * width
end

local function spin()
	if peek(RewardsState.spinning) then
		return
	end
	RewardsState.spinning:set(true)
	local ok, result, state, magma = Net.SpinWheel:InvokeServer()
	if not ok or typeof(result) ~= "number" or Rewards.WHEEL[result] == nil then
		RewardsState.spinning:set(false)
		setState(state)
		failed(result)
		return
	end
	setState(state)
	-- Round from where it rests now, at least WHEEL_TURNS whole turns on, to the slice, fast at first and slowing to
	-- a stop (easing out, like a quartic tween) over Rewards.SPIN_SECONDS.
	local from = peek(RewardsState.wheelAngle)
	local target = restingAngle(result, math.random() * 2 - 1)
	local to = target + (math.ceil((from - target) / 360) + WHEEL_TURNS) * 360
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local along = math.min(1, (os.clock() - started) / Rewards.SPIN_SECONDS)
		RewardsState.wheelAngle:set(from + (to - from) * (1 - (1 - along) ^ 4))
		if along >= 1 then
			connection:Disconnect()
			-- The same place, with the whole turns taken off.
			RewardsState.wheelAngle:set(to % 360)
		end
	end)
	task.delay(Rewards.SPIN_SECONDS + 0.2, function()
		RewardsState.spinning:set(false)
		local prize = Rewards.WHEEL[result].prize
		if prize.kind == "Egg" and magma == true then
			-- The drake's egg came out a magma egg (Magma Rain).
			prize = { kind = "Egg", magma = true }
		end
		RewardsState.won:set({ heading = "THE WHEEL GAVE YOU", prizes = { prize } })
	end)
end

function RewardController.Init()
	Net.RewardsChanged.OnClientEvent:Connect(setState)
	RewardsState.actions.claimDaily = function()
		task.spawn(claimDaily)
	end
	RewardsState.actions.claimGift = function(index: number)
		task.spawn(claimGift, index)
	end
	RewardsState.actions.spin = function()
		task.spawn(spin)
	end
	RewardsState.actions.buy = function(productId: string)
		Net.RequestPurchase:FireServer(productId)
	end
end

function RewardController.Start()
	task.spawn(function()
		local ok, state = pcall(function()
			return Net.GetRewards:InvokeServer()
		end)
		if ok then
			setState(state)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local second = math.floor(serverNow())
		if second ~= peek(RewardsState.clock) then
			RewardsState.clock:set(second)
		end
		if ANIMATED[peek(UiState.openPanel)] or peek(RewardsState.won) ~= nil then
			RewardsState.time:set(os.clock())
		end
	end)
end

return RewardController
