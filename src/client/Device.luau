-- Which kind of device this is: "Touch" for a phone or tablet (a touch screen and no keyboard), "Computer" for
-- everything else (consoles and touch-screen laptops included). Some settings are kept apart for each kind
-- (Config/Settings `device`).

local UserInputService = game:GetService("UserInputService")

local Device = {}

function Device.kind(): "Touch" | "Computer"
	local ok, touch = pcall(function()
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end)
	return if ok and touch == true then "Touch" else "Computer"
end

return Device
