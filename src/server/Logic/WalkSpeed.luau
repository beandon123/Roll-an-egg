--!strict
-- How fast a player walks on foot, in studs a second: everyone at Tuning.WALK_SPEED (32, decided 4 Dec 2026), twice
-- that with the x2 Speed game pass (Config/Shop, Tuning.SPEED_PASS_MULTIPLIER). A speed an admin picks for themself on
-- the admin panel wins over both, for testing. Riding a pet, its own speed counts instead (MountService).
--
-- Like the other rules in Logic/, plain values in and out, so tests check it outside Studio. WalkSpeedService gives
-- it to the players' characters.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local Tuning = require(Shared.Config.Tuning)

local WalkSpeed = {}

-- `hasSpeedPass`: the player owns the x2 Speed pass. `adminSpeed`: what they picked on the admin panel, if anything.
function WalkSpeed.of(hasSpeedPass: boolean, adminSpeed: number?): number
	if adminSpeed and adminSpeed > 0 then
		return adminSpeed
	end
	return Tuning.WALK_SPEED * (if hasSpeedPass then Tuning.SPEED_PASS_MULTIPLIER else 1)
end

return WalkSpeed
