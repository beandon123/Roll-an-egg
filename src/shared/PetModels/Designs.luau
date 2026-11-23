--!strict
-- The look of every pet, by name. Which egg each pet hatches from is set in Config/Zones (`pet`).
-- Each design draws limbs on the pet builder in PetModels:
--     x left (+x) and right (-x); y up from the ground; z forward.
--     pet:limb() and pet:limbPair() make a limb (the ...Pair version mirrored across the middle of the pet), and
--     limb:part() places one block, wedge or ball at any angle; pet:seat(), pet:light(), pet:particles() and
--     pet:aura() add the rest.
-- Every pet in the game is drawn in the chunky style of the big glowing showpieces of other Roblox games: chunky
-- blocks turned to follow curves rather than voxels, with segmented necks and tails, belly plates, glowing fins,
-- bands and trims (the toolkit is PetModels/Segmented, what the creatures share is in PetModels/Common). One file a
-- zone beside this one (Forest, Desert, Snow, Jungle, Ocean, Volcano and Prehistoric .luau), merged in below, and
-- the shelved pets, which no egg hatches, in Shelved.luau.

local Kit = require(script.Parent.Kit)

local Designs: { [string]: Kit.Design } = {}

for _, zone in
	{
		require(script.Parent.Forest),
		require(script.Parent.Desert),
		require(script.Parent.Snow),
		require(script.Parent.Jungle),
		require(script.Parent.Ocean),
		require(script.Parent.Volcano),
		require(script.Parent.Prehistoric),
		-- Shelved designs, kept for later: no zone's egg hatches them.
		require(script.Parent.Shelved),
	} :: { { [string]: Kit.Design } }
do
	for kind, design in zone do
		Designs[kind] = design
	end
end

return Designs
