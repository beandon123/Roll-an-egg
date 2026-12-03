--!nocheck
-- The Index's painted zone pictures (decided 30 Nov 2026: the owner asked to try painted pictures like their
-- references beside the 3D views, "and we will see what looks better"). The page tools/index-paintings.html paints
-- each Index page's picture in 2D: a view down a path to the zone's landmark (five redone 1 Dec 2026 at the owner's
-- request), laid out in perspective and then painted over in thousands of brush strokes, with its glows and sparks on
-- top.
-- From the repository root:
--     lune run tools/index-paintings
-- serves the page at http://localhost:8768/index-paintings.html until stopped (Ctrl+C). Open it in a browser: it
-- paints every picture, shows each as the Index's card will (its name on top, the reward box over its foot), and its
-- Save button writes them into paintings/ as <page id>.png (add `?save=1` to the address to save as soon as they are
-- painted). The saved PNGs are served back at http://localhost:8768/paintings/<page id>.png, which is where Studio's
-- image upload fetches them from; their Roblox image ids go in src/shared/Config/Index.luau (Index.PAINTINGS).

local fs = require("@lune/fs")
local net = require("@lune/net")

local PORT = 8768
local PAGE = "tools/index-paintings.html"
local SAVE_DIR = "paintings"

if not fs.isDir(SAVE_DIR) then
	fs.writeDir(SAVE_DIR)
end

net.serve(PORT, function(request)
	local path = string.gsub(request.path, "^/", "")
	if request.method == "POST" then
		local name = string.match(path, "^save/([%w%-_]+%.png)$")
		if name == nil then
			return { status = 400, body = "bad name" }
		end
		-- Pictures for checking (the contact sheet) go with the other tool output, not beside the paintings.
		local folder = if string.match(name, "^debug%-") then "tools/out" else SAVE_DIR
		fs.writeFile(folder .. "/" .. name, request.body)
		print(`Saved {folder}/{name} ({math.floor(#request.body / 1024)} KB)`)
		return { status = 200, body = "saved" }
	end
	local painting = string.match(path, "^paintings/([%w%-_]+%.png)$")
	if painting and fs.isFile(SAVE_DIR .. "/" .. painting) then
		return {
			status = 200,
			headers = { ["Content-Type"] = "image/png", ["Cache-Control"] = "no-store" },
			body = fs.readFile(SAVE_DIR .. "/" .. painting),
		}
	end
	if path == "" or path == "index-paintings.html" then
		return {
			status = 200,
			headers = { ["Content-Type"] = "text/html; charset=utf-8", ["Cache-Control"] = "no-store" },
			body = fs.readFile(PAGE),
		}
	end
	return { status = 404, body = "not found" }
end)
print(`Serving the Index paintings at http://localhost:{PORT}/index-paintings.html (Ctrl+C to stop)`)
