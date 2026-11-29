# Handoff: 28 Nov 2026

For the next Claude session on Roll an Egg. It replaces the 24 Nov handoff (updated through 28 Nov by several
sessions; the committed copy is in git history at `1c44d34`). Read `CLAUDE.md` first (how the owner works, the Studio
workflow, the ground rules), then this. `docs/REQUEST.md` (the design: decided, proposed, built) and `README.md` (what
works and how) stay the source of truth for the game; this file says where the work stands and what to do next.

## The short version

- Work happens on the owner's Windows PC, in `C:\Users\jimen\Roll-an-egg`, on branch
  **`claude/faster-eggs-flicker-stamina-prices`**. Work there directly: **not in a worktree, not in the cloud**
  (Rojo serves this folder, so only edits here reach Studio; a worktree or cloud session starts from old code).
- The branch has **8 commits (22-28 Nov) not merged** into the default branch and **never pushed** to GitHub.
- The newest commit holds **all the 26-28 Nov work in one go** (about 70 changed files, 6,100 lines added, plus new
  files): obstacles that do something, runway fog, pets trampling by size, weights, the Golem Egg and new pets, the
  Molten mutation, themed egg clouds, saddles and pet runs, the pet moves page, the thumbnails. The owner asked for it
  to be committed on 28 Nov once every session had finished. StyLua and Selene passed; **the full test run was not
  done** (to save usage).
- **Tests:** the full run was done on 29 Nov; two out-of-date tests were fixed and all 586 pass (see
  [Checks](#checks)). **Next:** with the owner's OK, push the branch to GitHub as a backup.
- The owner often runs **several sessions in this folder at once** (a thumbnails session was still editing the docs
  at 23:54 on 28 Nov, while this note was written). Before editing, check for other running sessions and look at
  file times (`ls -lt`) so you don't overwrite someone else's edit.

## Git and branches

- **Default branch:** `claude/epic-hamilton-ggi63x` (there is no `main`). Local and GitHub (`origin`) agree at
  `c08d2da`. It has not moved, so merging this branch in later is a fast-forward.
- **Checked out:** `claude/faster-eggs-flicker-stamina-prices`, no upstream. Its commits since the default branch:
    - `3b36288` (22 Nov) eggs flicker before they disappear, more and faster eggs, pets faster than eggs, stamina
      doubling prices
    - `5d7fb75` (23 Nov) every pet in the chunky glowing style, Horned Lizard for the Meerkat, grander pen levels,
      Trails cards and hub restyled, Secret and Eternal eggs rolled on their own, pets ride onto the runway
    - `96d46e2`, `58e0bfe`, `8498792` (23 Nov) old pet looks, the five shelved old-style pets and their five eggs
      deleted (saves swap them for what their zone gives now)
    - `3a7e877` (24 Nov) every zone restyled in the studded look (Ocean under the sea), wider and longer runway,
      towering walls, bigger obstacles, jump to get off a pet, faster eggs and pets
    - `e04ae5b`, `1c44d34` (24 Nov) handoff notes
    - `055ee6d` (25 Nov) railings off so you can fall into a chasm, wider wall gaps, the water's overlapping layers
      fixed, small obstacles in zones 1-3 and bigger in Snow and Volcano, Ocean stones, wrecks and anchors,
      Prehistoric giant trees, zone lengths 800 / 2,000 / 2,200 / 2,400 / 2,600 / 2,800 / 3,000, and the jump
      magnet no longer pulls pet riders onto eggs
- The local branch `claude/mutation-picker-silver-removal` (`b85844d`) is already in the default branch and can be
  deleted. No stashes. `core.autocrlf` is true, so "LF will be replaced by CRLF" warnings are harmless.
- Git-ignored: `tests/.tmp/` (smoke tests' built place) and `tools/out/` (preview pages, pictures sent to the owner,
  and the `measure-*.luau` scripts that measured obstacle sizes).

## Checks

- Last known clean at `3a7e877` (24 Nov): 507 tests passing, StyLua clean, Selene 0 errors and 2 old warnings
  (shadowed names in `tests/specs/client.smoke.spec.luau`). The "Instance has been destroyed" lines near the end
  of a test run come from Fusion closing each test's worlds, not from a failure.
- 28 Nov, at the commit of the 26-28 Nov work: `stylua --check src tests` clean, `selene src tests` 0 errors and the
  same 2 old warnings.
- 29 Nov: the full run on `99fe0f2` gave 584 passed, 2 failed. Both were tests written for the pet sizes before 28 Nov
  (the game itself was right), and both were fixed: the pet-hits-a-rock smoke test now parks the pet just outside its
  real reach (a typical Fox is about 26 studs long now), and the giant-tree test no longer expects every pet to be
  smaller than the smallest giant tree (the heaviest are bulkier; `NEVER_TRAMPLED` is what stops them). With the
  fixes, all 586 tests pass.

## The 26-28 Nov work (one commit)

`README.md` and `docs/REQUEST.md` describe all of it. Several sessions edited the same files at once (docs,
`CLAUDE.md`, `AdminPanel`/`AdminService`, `MountService`, `MountController`, `RunwaySim`, the smoke specs), so it went
in as one commit. New files in it: `src/shared/Config/GolemEgg.luau`, `src/shared/Config/Weights.luau`,
`src/shared/EggDust.luau`, `src/shared/PetModels/Golems.luau`, `src/shared/Weight.luau`,
`tests/specs/eggDust.spec.luau`, `tests/specs/weights.spec.luau`, `thumbnails/`, `tools/pet-moves.html`,
`tools/pet-moves.luau`, `tools/thumbnail-assets/`, `tools/thumbnail-scenes.js`, `tools/thumbnails.html`,
`tools/thumbnails.luau`.

What it holds, roughly oldest first:

1. **Obstacles that do something** (26 Nov; owner: they "temporarily should slow anyone and take a hit to the
   players stamina ... shake and then disappear after being hit"). Hitting one on an egg or a pet slows you to 40%
   and costs stamina (a pet hit: the tier's share of 12 s of riding, `Tuning.PET_HIT_BASIS`, proposed). The obstacle
   shakes, sinks in a puff of dust and is gone for everyone for 30 s (`Config/Obstacles` `KNOCK_*`, proposed;
   `Obstacles.knockLook`, `ObstacleController`, remote `ObstacleKnocked`). Obstacle parts collide with nobody, which
   stopped pets climbing them and being launched. Riderless eggs still swerve round where one stood.
2. **Runway fog** (26 Nov; owner: the fog "isnt active anymore"). The hub keeps light fog; the runway's closes in to
   120-650 studs (`ZoneMoods.baseFog`, `RUNWAY_FOG_*`, used by `DayNightController`); Snow matches, Volcano haze
   90-560. Checked in a Studio play test.
3. **Weights** (26-28 Nov; owner: pets "range from 100 kg to 999,000,000 kg"). Every egg is rolled a weight (100 kg to
   49,999,999 kg on the runway, most 10K-1M; 50M-99M only from the Titan egg event, not built) that sets its size and
   stamina requirement; eggs of 5M kg and up trample obstacles. The pet keeps the weight: it sets the drawn size,
   income and riding cost. Owner's answers: 99M kg stays the top; rarer eggs a bit bigger on top (x1 Common to x1.4
   Eternal, proposed); biggest pets 50% larger (`PET_BULK` top 66); 28 Nov, the sizes below the top scaled into one
   even curve (typical Lunar Dragon 48 studs long, typical Bunny 15 tall). New `Config/Weights`, `Shared/Weight`,
   `weights.spec`; touches most services, controllers and panels. Server smoke tests use typical weights unless a
   test passes `weighed = true`.
4. **Pets trample obstacles their size or smaller** (27 Nov). Size is bulk (cube root of the box): a pet's from its
   root part, an obstacle's from `Config/Obstacles.BULK` (measured from each model). A pet tramples up to 1.2x its
   bulk (`PET_TRAMPLE_MARGIN`, proposed); giant trees never (`NEVER_TRAMPLED`). This replaced "pets of 5M kg and up
   trample everything".
5. **The Golem Egg and new pets** (26-28 Nov). The golems moved to a Robux-only Golem Egg (`Config/GolemEgg.luau`;
   buying, odds, hatching and its egg model are **not built**). Its six, picked by the owner: Coral Golem and Treant
   (Mythic), Mossy Ruins and Lava Golems (Secret), Clockwork Golem (Eternal), Fortress Golem (Divine,
   `meant = "Divine"`, Eternal until Divine exists). Shelved golems: Sand, Rune, Moon, Storm, Glacier, Jade Temple
   Guardian, Celestial. All drawn in `PetModels/Golems.luau`. New zone pets with eggs: Eclipse Jaguar (Jungle
   Eternal), Molten Rhino (Volcano Mythic), Blaze Stallion (Volcano Epic; Cinder Boar shelved), and the **Toadstool
   King** (Forest Mythic, replacing the Treant there; an unhatched Treant egg becomes a Toadstool King egg,
   `REPLACED_EGGS` in `Hatchery.luau`). Eggs renamed: the Owl's is the Mushroom Egg, the Toadstool King's the Crowned
   Toad Egg (display names only). The Toadstool King was redrawn several times; on 28 Nov in chunky blocks to match
   the other pets (pictures in `tools/out/toadstool-king-*.jpg`). The Golden Scarab and Sphinx swapped order.
6. **Molten mutation redrawn, Crystal shelved** (27 Nov). Molten pets are jet black with stripes glowing red, details
   orange to gold, embers and a fiery aura (`PetVariants.plan`). Crystal is `shelved = true` in `Config/Economy` and
   out of the admin picker; saved Crystal pets keep it. The Super Pack gives a Molten Mantis Empress instead.
7. **Themed egg clouds** (27 Nov). `Shared/EggDust.luau` gives each zone its own dust and bits (bubbles in the Ocean,
   snow dust in the Snow...), scaled with the egg's size; `EggController` adds Dust and Bits emitters. Test file
   `eggDust.spec` (listed in `tests/run.luau`).
8. **Saddles, riders moving with their pets, pet runs, the Leviathan** (27-28 Nov). Each pet model has a `seatLimb`;
   `PetRig.addSaddle` (called by MountService) welds a saddle to it and `PetAnimationController` carries the rider
   with that limb every frame. `PetAnimations` has a Run for every skeleton (plus HopRun, CrawlRun), picked by
   `PetAnimations.runFor` and played by MountController while ridden and when a left pet runs on. 28 Nov, after the
   owner looked through every pet's run: HeavyRun (Brachiosaurus, Molten Rhino, Woolly Mammoth stomp), GallopRun
   (Blaze Stallion, Obsidian Goat), FlyRun (Lunar Dragon swoops and banks), a harder serpent swim (Leviathan); a design
   picks its run with `run`. The owner said "looks good" on the pet moves page; **not checked in Studio yet**. The
   Leviathan kept its design with extras to set it apart from the Lunar Dragon (glowing lure, gills, belly dots,
   barnacles, coral, kelp; sea-green lights, `SEA_GREEN`).
9. **Pet moves page** (28 Nov): `lune run tools/pet-moves` serves every pet's ride and pen moves at
   http://localhost:8767/ (poses computed by `Shared/PetAnimations` itself).
10. **Game icon and thumbnails** (27-28 Nov): `thumbnails/` (four icons, three 16:9 thumbnails), drawn by
    `lune run tools/thumbnails` (page at localhost:8766, scenes in `tools/thumbnail-scenes.js`, avatar assets such as
    the Pal Hair in `tools/thumbnail-assets/`). The owner chose `icon-ride.png` and `thumb-ride.png` (huge rolling
    Lunar Dragon Egg in the Prehistoric zone, T-Rex roaring behind, a bacon avatar in a black jacket, blue shirt,
    dark green trousers, white shoes, mischievous grin). On 28 Nov every picture lost its text (the owner's choice)
    and was checked at the sizes Roblox shows them (`tools/out/roblox-sizes-preview.png`).

## Ask the owner to check in Studio

Nothing below has been confirmed by the owner in a play test unless it says so.

- **From 24-25 Nov (committed):** the Snow's and Volcano's lower light; the Ocean's water (light lines, seeing
  through it, from outside, inside and looking up; owner said the looks are good on 25 Nov); the Jungle's vines; the
  taller walls and gate signs passing over them; bigger obstacles and colossal stretches; the new speeds; jumping off
  a pet on the runway (runs on and fades) and at the hub (walks home); falling off the edge three ways (on an egg, on
  a pet, jumping); the fix for hovering stuck over an egg on a pet.
- **Obstacles:** ride an egg and a pet into them; is 30 s before they come back right?
- **Fog:** is the runway fog right, too thick or too thin?
- **Trampling and weights:** with the admin panel's Weight picker, try tiny and giant eggs, a giant egg trampling,
  a light, typical and heavy pet against small and big obstacles; is 1.2x the right leeway? Big pets in the pen.
  Ask (29 Nov) whether the giant trees should be made bigger, now that the heaviest pets are drawn bulkier than the
  smallest of them (they still never trample one).
- **Pets:** look at the new pets and golems (admin panel, Pets tab, and the Golem Egg button). Ask whether the Crowned
  Toad Egg should match the Toadstool King's new colours, and whether the Fortress Golem should look grander as the
  egg's top pet.
- **Molten:** spawn Molten pets in a play test (Edit captures don't show bloom); does the glow match the reference?
- **Egg clouds:** watch eggs roll in every zone; any cloud too thick, too faint, or slowing the game?
- **Riding:** ride a few pets (the Kraken and a giant Leviathan especially): saddle, staying in it, each run (the six
  new runs above too).

## Next steps

1. (Done 29 Nov.) Run the full tests and fix anything that fails.
2. With their OK, back the branch up: `git push -u origin claude/faster-eggs-flicker-stamina-prices`.
3. If they want it in the default branch: a pull request into `claude/epic-hamilton-ggi63x`, or a local fast-forward
   merge. Then update the "Branches" section of `CLAUDE.md` and this file.
4. Walk them through the Studio checks above, and record their answers as (decided) in `docs/REQUEST.md`.
5. Keep committing each finished piece with their OK so nothing sits uncommitted for long again.

**Watch the map's size:** about 110,000 parts (109,669 in `tools/map-preview`, 25 Nov), up from 84,000. If the game
feels slow, especially on phones, cut back the wall layers and the bank props first.

## Owner to-dos

- Every Robux item in `src/shared/Config/Shop.luau` has `productId = 0` (17 developer products) and the game pass
  `gamePassId = 0`. Studio grants them free; a live game refuses them until the owner creates each on the Creator
  Dashboard and pastes the ID in.
- Upload the chosen icon and thumbnails in Studio's Game Settings > Basic Info once the game is published.

## Decided but not built

Manual hatching (eggs still hatch on their own); the Divine rarity (numbers in config); buying and hatching the Golem
Egg (odds, egg model); the Titan Egg event; more obstacle kinds (rolling logs, swinging vines, giant snowballs, ice
patches, crashing waves, falling rocks, dino herds). Also not built: egg duels, other upgrades, teleport pads, the
tutorial, the Growing Eggs menu with Grow All and Skip, a working fuse machine (rules in `Logic/Fuse.luau`), the packs'
gift button, sound beyond the Secret egg alert.

## Built with proposed numbers (confirm before treating as final)

The 140-stud runway mouth; wall heights; the Snow's and Volcano's light; obstacle sizes, row spacing and colossal
stretches; Snow and Volcano obstacle `scale = 1.25`; pets at least 10% faster than eggs; leap, Agility and mount
tolerance scaling; the left pet's 2 s run, 1.5 s fade, 24 studs/s walk home; Forest and Desert restyle; 1 s nightfall;
obstacle slow, pet hit cost and 30 s knock; trample margin 1.2; rarity size multipliers. All marked "(proposed)" in
`docs/REQUEST.md`.

## Tips for working on the owner's PC

- **Rojo:** `rojo serve` is normally running with Studio connected (a running play test must be restarted to pick up
  edits). The owner can start it with `Start Rojo.bat`. If Studio has stale code, restart `rojo serve` in the
  background and ask the owner to press **Connect** in the Rojo plugin.
- **Roblox Studio MCP** works, with limits:
    - `screen_capture` is white when Studio is minimized. Check with PowerShell user32 `IsIconic` on RobloxStudioBeta's
      `MainWindowHandle`, restore with `ShowWindow(h, 4)`, capture, put back with `ShowWindow(h, 7)`.
    - Play-test captures don't show client lighting (fog, tint, exposure). To judge it, build the zone in Edit
      (`require(ServerScriptService.Server.Map.Scenery).buildZone(folder, 5)`), set Lighting by hand, capture, then
      delete the folder and restore Lighting (FogColor 0.75 grey, FogStart 0, FogEnd 100000, ClockTime 14).
    - In a play test, move the player near the spot first (streaming radius 1024): set their `Flying` attribute,
      anchor the root, set its CFrame from the Server datamodel, wait about 5 s.
    - Popups: fire their remote from the Server datamodel. Runway cycle: Workspace attribute `CycleOffset`. Station
      panels: `InputHoldBegin/End` on the ProximityPrompt with attribute `Station`.
    - Pets in Edit: clone `ReplicatedStorage.Shared` into ServerStorage, `require(clone.PetRig).build(kind)` on a
      temporary floor with a temporary BloomEffect, capture, delete it all. Don't stage a whole roster at once
      (captures time out; the MCP then drops for about a minute). Edit particles need the camera parked on them.
- **Preview pages** without Studio: `tools/egg-gallery`, `tools/map-preview`, `tools/ui-preview <scene> <out.html>`,
  `tools/rider-preview`, `tools/pet-preview <zone> <out>`, `tools/pet-moves` (:8767), `tools/thumbnails` (:8766), all
  run with `lune run`. Screenshot UI pages with headless Edge from PowerShell (`Start-Process -Wait`; from Git Bash
  it writes nothing): `msedge.exe --headless=new --disable-gpu --window-size=1280,720 --screenshot=<file.png>
  file:///<path>.html` (in `C:\Program Files (x86)\Microsoft\Edge\Application\`). For 3D pages, serve them over
  localhost and open in the built-in browser (it cannot open `file://`).
- **Tests:** about 13 minutes in full (background); `lune run tests/run <words>` runs matching spec files only. The
  Studio stand-in in `tests/studio.luau` can't read derived properties like `Part.Position`: use `CFrame.Position`.
  Tests needing the pet animator must fire `ChildAdded`/`DescendantAdded` by hand.
- Run `stylua src tests`, never on `tools/`. There is no Python: use Lune or PowerShell. Write big files with the
  Write tool, not shell heredocs.
- The owner wants UI matched closely to their reference screenshots (layout, colours, fonts), vivid and saturated,
  in the game's own art; loosely inspired designs were rejected three times.
