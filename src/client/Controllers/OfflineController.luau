-- Offline earnings on this device: shows the Welcome Back popup (Ui/WelcomeBack) when the server says what the
-- player's pets earned while they were away, and sends its buttons' answers. "Claim!" (or closing it) takes the
-- dollars at x1; "Claim x3" asks the server for Roblox's purchase prompt, and the server closes the popup once the
-- purchase goes through (cancelling the prompt leaves it open). The server works out and pays every dollar.

local Load = require(script.Parent.Parent.Load)
local Net = Load.shared("Net")
local Shop = Load.shared("Config", "Shop")

local UiState = require(script.Parent.Parent.Ui.UiState)

local OfflineController = {}

local function onOfflineEarnings(earnings: unknown)
	if typeof(earnings) == "table" and typeof(earnings.amount) == "number" and earnings.amount > 0 then
		UiState.offlineEarnings:set({
			amount = earnings.amount,
			away = if typeof(earnings.away) == "number" then earnings.away else 0,
		})
	else
		UiState.offlineEarnings:set(nil)
	end
end

function OfflineController.Init()
	Net.OfflineEarnings.OnClientEvent:Connect(onOfflineEarnings)
	UiState.actions.claimOffline = function()
		UiState.offlineEarnings:set(nil)
		Net.ClaimOffline:FireServer()
	end
	UiState.actions.claimOfflineTriple = function()
		Net.RequestPurchase:FireServer(Shop.OfflineTriple.id)
	end
end

return OfflineController
