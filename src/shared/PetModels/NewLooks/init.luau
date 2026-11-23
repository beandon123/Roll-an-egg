--!strict
-- New looks, to compare with the pets they may replace: pets rebuilt in the style of the big glowing showpieces of
-- other Roblox games, from chunky blocks turned to follow curves (PetModels/Segmented) instead of sculpted voxels,
-- each with features of its own. One file a zone, with what they share in Common. No egg hatches them; each names the
-- pet it is a new look for (`newLookOf`), which gives it that pet's zone and rarity. Admins spawn them beside the old
-- ones from the admin panel (Pets tab, "New looks").

local Kit = require(script.Parent.Kit)

local NewLooks: { [string]: Kit.Design } = {}
for _, zone in
	{
		require(script.Forest),
		require(script.Desert),
		require(script.Snow),
		require(script.Jungle),
		require(script.Ocean),
		require(script.Volcano),
		require(script.Prehistoric),
	} :: { { [string]: Kit.Design } }
do
	for kind, design in zone do
		NewLooks[kind] = design
	end
end

return NewLooks
