-- The zone pop-up on this device (decided 2 Dec 2026; Ui/ZoneBanner draws it): watches how far down the runway the
-- player is, on foot, on an egg or on a pet, and as they come into a zone puts up its name, emoji and recommended
-- stamina. Coming back into a zone soon after its pop-up was last up (wandering back and forth across the line, or
-- straight back after a fall) shows nothing again.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Load = require(script.Parent.Parent.Load)
local Runway = Load.shared("Runway")

local ZoneBanner = require(script.Parent.Parent.Ui.ZoneBanner)

local localPlayer = Players.LocalPlayer

local ZoneController = {}

-- Seconds before coming back into the same zone puts its pop-up up again.
ZoneController.REPEAT_AFTER = 20

-- The zone the player was in last frame (nil at the hub, behind the runway's start), and when each zone's pop-up was
-- last put up (os.clock()).
local lastZone: number? = nil
local lastShown: { [number]: number } = {}

-- Where the player is down the runway, or nil while they have no character.
local function playerZ(): number?
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		return root.CFrame.Position.Z
	end
	return nil
end

-- Called every frame: notices the player coming into a zone, and moves the pop-up's clock on.
function ZoneController.update(now: number)
	local z = playerZ()
	if z then
		local zone = Runway.zoneAt(z)
		if zone ~= lastZone then
			lastZone = zone
			if zone and now - (lastShown[zone] or -math.huge) >= ZoneController.REPEAT_AFTER then
				lastShown[zone] = now
				ZoneBanner.show(zone, now)
			end
		end
	end
	ZoneBanner.tick(now)
end

function ZoneController.Start()
	RunService.RenderStepped:Connect(function()
		ZoneController.update(os.clock())
	end)
end

return ZoneController
