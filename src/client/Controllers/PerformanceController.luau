-- Performance Mode on this device (decided 30 Nov 2026; what it changes is Config/Performance.MODE). The setting is
-- kept apart for phones and tablets, where it starts on, and for computers, where it starts off (Config/Settings,
-- Client/Device), so a player's choice on one does not follow them to the other.
--
-- Here it turns off shadows and the glow (bloom) on this device only; the other controllers ask IsOn() for the rest:
-- the fog closer in (DayNightController), fewer and thinner egg clouds and eggs that go without fading
-- (EggController), and the Ocean's light holding still (WaterController).
--
-- A computer running slowly with it off is told once, a while after the player joins, that it is in the settings.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Load = require(script.Parent.Parent.Load)
local Performance = Load.shared("Config", "Performance")
local Settings = Load.shared("Config", "Settings")

local Device = require(script.Parent.Parent.Device)
local UiState = require(script.Parent.Parent.Ui.UiState)

local PerformanceController = {}

local device = Device.kind()
local key = Settings.performanceKey(device)
local on = false
local listeners: { (boolean) -> () } = {}

-- Whether Performance Mode is on on this device.
function PerformanceController.IsOn(): boolean
	return on
end

-- Calls `callback(on)` whenever Performance Mode is turned on or off.
function PerformanceController.OnChanged(callback: (boolean) -> ())
	table.insert(listeners, callback)
end

-- Shadows and bloom, which only this device sees changed. (Lighting's Bloom is the server's, so it is looked for
-- again whenever something new arrives in Lighting.)
local function applyLighting()
	Lighting.GlobalShadows = not on
	local bloom = Lighting:FindFirstChild("Bloom")
	if bloom and bloom:IsA("BloomEffect") then
		bloom.Enabled = not on
	end
end

local function read()
	local value = UiState.settings[key]
	local now = value ~= nil and UiState.Fusion.peek(value) == true
	if now == on then
		return
	end
	on = now
	applyLighting()
	for _, callback in listeners do
		task.spawn(callback, on)
	end
end

-- Tells a computer player once that Performance Mode is there, if the game runs below SLOW_FPS frames a second for
-- two SLOW_WINDOW stretches running (after the first SLOW_GRACE seconds) while it is off. Frame times come from
-- Heartbeat itself.
local function watchSpeed()
	if device ~= "Computer" then
		return
	end
	local played, frames, window, slowWindows = 0, 0, 0, 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(deltaTime: number)
		played += deltaTime
		frames += 1
		window += deltaTime
		if window < Performance.SLOW_WINDOW then
			return
		end
		local fps = frames / window
		frames, window = 0, 0
		if on or played < Performance.SLOW_GRACE then
			slowWindows = 0
			return
		end
		slowWindows = if fps < Performance.SLOW_FPS then slowWindows + 1 else 0
		if slowWindows >= 2 then
			connection:Disconnect()
			UiState.showToast("Game running slowly? Turn on Performance Mode in Settings", nil, 8)
		end
	end)
end

function PerformanceController.Init()
	read()
	local value = UiState.settings[key]
	if value then
		UiState.scope:Observer(value):onChange(read)
	end
	Lighting.ChildAdded:Connect(function(child)
		if on and child:IsA("BloomEffect") then
			applyLighting()
		end
	end)
end

function PerformanceController.Start()
	watchSpeed()
end

return PerformanceController
