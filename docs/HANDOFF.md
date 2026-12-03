# Handoff: 1 Dec 2026 (evening)

For the next Claude session on Roll an Egg. It replaces the 28 Nov handoff, which several sessions kept adding to
until 1 Dec (its committed copy is in git history at `cd66efe`; the additions made after that were never committed,
but everything in them that still matters is below, in `README.md` or in `docs/REQUEST.md`). Read `CLAUDE.md` first
(how the owner works, the Studio workflow, the ground rules), then this. `docs/REQUEST.md` (the design: decided, proposed, built) and `README.md` (what works and how)
stay the source of truth for the game; this file says where the work stands and what to do next.

The owner's weekly Claude usage was at 93% at midnight on 2 Dec (it resets 4 Dec 2026, 20:00 UTC). Work in small,
finished pieces and keep this file current.

## The short version

- Work happens on the owner's Windows PC, in `C:\Users\jimen\Roll-an-egg`, on branch
  **`claude/faster-eggs-flicker-stamina-prices`**. Work there directly: **not in a worktree, not in the cloud** (Rojo
  serves this folder, so only edits here reach Studio; a worktree or cloud session starts from old code).
- The branch has **13 commits (22 Nov to 2 Dec) not merged** into the default branch and **pushed** to GitHub
  (`origin`, 2 Dec, with the owner's OK), so a cloud session can see it.
- Commit `7012552` (2 Dec, at the owner's request) holds **all the 29 Nov to 1 Dec work in one go** (72 changed
  files, about 6,800 lines added, plus about 30 new files and the `paintings/` folder), listed under
  [The 29 Nov to 1 Dec work](#the-29-nov-to-1-dec-work-one-commit). The newest commit holds the 2 Dec 2026 changes
  (zone saddles and more, listed under [Ask the owner to check in Studio](#ask-the-owner-to-check-in-studio)).
  Nothing is left uncommitted.
- **First job:** ask whether the owner wants the branch merged into the default branch. See [Next steps](#next-steps).
- **Last edits of the day:** the "Titanic egg and magma rain events" session finished two more pieces on 1 Dec: at
  about 20:20 the Titan egg as easy to jump onto as any other egg, Magma Rain staying day and lighter, and meteors near
  players (660 tests passed); then, at about 23:15, the admin panel running both events at once and several Titan eggs,
  with a Stop button for each event, and a weight slider on the Eggs and Pets tabs (663 passed, 0 failed). Neither
  piece has been tried in Studio. The "Pets UI design" session's last edits (about 20:04) were in the folder for both
  runs. No session was running at midnight on 2 Dec.
- The owner runs **several sessions in this folder at once**. Before editing, check for running sessions and look at
  file times (`ls -lt`) so you don't overwrite someone else's edit.

## Git and branches

- **Default branch:** `claude/epic-hamilton-ggi63x` (there is no `main`). Local and GitHub (`origin`) agree at
  `c08d2da`. It has not moved, so merging this branch in later is a fast-forward.
- **Checked out:** `claude/faster-eggs-flicker-stamina-prices`, pushed 2 Dec and tracking its copy on `origin`,
  13 commits ahead of the default branch:
    - `3b36288` (22 Nov) eggs flicker before they vanish, more and faster eggs, pets faster than eggs, stamina doubling
      prices
    - `5d7fb75` (23 Nov) every pet in the chunky glowing style, grander pen levels, Trails cards and hub restyled,
      Secret and Eternal eggs rolled on their own, pets ride onto the runway
    - `96d46e2`, `58e0bfe`, `8498792` (23 Nov) old pet looks, the five shelved old-style pets and their eggs deleted
    - `3a7e877` (24 Nov) every zone restyled (Ocean under the sea), wider and longer runway, towering walls, bigger
      obstacles, jump to get off a pet
    - `e04ae5b`, `1c44d34` (24 Nov) handoff notes
    - `055ee6d` (25 Nov) railings off (fall into a chasm), wider wall gaps, Ocean stones and wrecks, Prehistoric giant
      trees, zone lengths 800 / 2,000 / 2,200 / 2,400 / 2,600 / 2,800 / 3,000
    - `99fe0f2` (28 Nov) obstacles slow and drain then vanish, runway fog, weights for every egg and pet, pets trample
      obstacles their size, the Golem Egg's golems and new zone pets, Molten redrawn, themed egg clouds, saddles and
      pet runs, the pet moves page, the thumbnails
    - `cd66efe` (29 Nov) two out-of-date tests fixed, all 586 passed
    - `7012552` (2 Dec): all the 29 Nov to 1 Dec work below, in one commit
    - the newest commit (2 Dec): Giants Egg odds, Sell tabs, zone saddles each of its own design (picked in the
      Index, boosting Max Stamina by rarity), the Crowned Toad Egg recoloured, an admin button for a whole zone's
      pets, and the Rojo launcher restarting itself after a crash
- The local branch `claude/mutation-picker-silver-removal` is already in the default branch and can be deleted. No
  stashes. `core.autocrlf` is true, so "LF will be replaced by CRLF" warnings are harmless.
- Git-ignored: `tests/.tmp/` (smoke tests' built place) and `tools/out/` (preview pages, pictures, test logs,
  measuring scripts, the old paintings in `tools/out/index-paintings-old/`).

## Checks

- Last full test run: **663 passed, 0 failed** (1 Dec, late evening, `tools/out/events-test-run4.log`), with all the
  uncommitted work below in the folder, the events' last fixes included (before that: 656 at 15:35). StyLua and Selene
  clean.
- StyLua and Selene clean (0 errors, the 2 old warnings about shadowed names in
  `tests/specs/client.smoke.spec.luau`) when the work was committed on 2 Dec. No code or test file changed between
  that last full test run and the commit.
- The "Instance has been destroyed" lines near the end of a test run come from Fusion closing each test's worlds, not
  from a failure.

## The 29 Nov to 1 Dec work (one commit)

`README.md` and `docs/REQUEST.md` describe all of it in detail; this is the map.

1. **Pets and Growing Eggs panels** (29 Nov, from the owner's reference screenshots): `Ui/PetsPanel` (rows with a 3D
   pet, tags, income, Equip/Unequip, Equip Best; tapping a row rides the pet), `Ui/GrowingPanel` (eggs growing with a
   time bar and Skip, or Open), `Ui/KeyedList` (rows kept strictly by key). **Hatching is manual now**:
   `Hatchery.open`, remote `OpenEgg`, an Open prompt on each egg's bed, max 100 pets (`Tuning.MAX_PETS`).
   **Skip Growth**: `Shop.skipGrowthPrice`, 44 step products (all `productId = 0`), Grow All.
2. **HUD restyle** (29 Nov to 1 Dec): one EGGS tab (the old Eggs panel is gone; unplaced eggs live in the Roblox
   backpack); `Ui/ChunkyButton` for panel buttons; the tabs are `Ui/IconButton` bars (Shop lime, Index sky, Settings
   purple) and wooden tiles (Eggs, Pets, Ride; only Ride is named, owner's choice 1 Dec) with pictures from
   `Ui/HudIcons`. Clicking inside a panel no longer closes it (`overBackdrop` in `Hud.luau`).
3. **Sell, Fuse, the Index** (29 Nov to 1 Dec): shared look in `Ui/StudPanel`, `Ui/CardBits`, `Ui/PetPictures`. Sell
   cards with Sort/Select All/Sell (remote `SellItems`); a working fuse machine (`FusePets`, `Fuse.apply`); the Index
   (`IndexPanel`, `IndexController`, `IndexService`, `Logic/Index`, `Config/Index`, `Shared/Collection`, rewards saved
   in `IndexClaimed`). Its zone cards show **painted pictures** (owner chose them over 3D views, 1 Dec):
   `tools/index-paintings.html`, served by `lune run tools/index-paintings` (localhost:8768), PNGs in `paintings/`,
   uploaded to Roblox and listed by id in `Config/Index.PAINTINGS`. Five were repainted on 1 Dec (Snow, Jungle, Ocean,
   Prehistoric, Giants Egg). The 3D views (`Map/IndexScenes`, `Ui/ZonePictures`) are shelved, built only while
   `Config/Index.PICTURES` is "Views".
4. **The Giants Egg** (built as the Golem Egg on 29 Nov, renamed 1 Dec; `Config/GolemEgg`, `Logic/GolemEggs`,
   `Ui/GolemEggCard`, `Designs.GolemEgg`): Robux only, 1/3/10/50 eggs for 90/225/720/3,150 Robux (4 products,
   `productId = 0`), opened at once with a show, ends 20 Dec 2026 (proposed). The name is shown only through
   `GolemEgg.NAME`; ids, remotes and saves still say GolemEgg. Its golems keep their golem names (decided 1 Dec). Its
   Index painting is a stone giant cradling an egg. A ninth rarity, **Divine**, exists for its Fortress
   Golem (numbers proposed; no runway egg drops it). Gift buttons only say "coming soon".
5. **Lag fixes and Performance Mode** (30 Nov; README "Performance", `Config/Performance`): eggs are drawn only when
   the camera could see them, sun in steps, `StreamOutBehavior = Opportunistic`, fewer shadow casters
   (`MapService.trimShadows`), `PerformanceController` and `Client/Device`, two settings (auto on for touch devices).
6. **Server events** (1 Dec; README "Server events", `Config/Events`, REQUEST "Server Events"): the **Titan Egg** and
   **Magma Rain** take turns every 30 minutes (`CycleClock.eventForCycle`/`nextEvent`), warned 60 s ahead, with a
   timer and splash (`Ui/EventBanner`, `EventController`). Titan: any egg of 50M kg+ (`Weights.TITANIC_KG`), dropped
   at the start of a zone, 2x size, tramples slower eggs, one rider, the event ends when every Titan egg out is claimed. Magma Rain:
   a warm, smoky light everywhere that stays day (after the owner's first play test: the sky had gone to night and the
   map too dark; a red sky would need painted sky pictures, since an Atmosphere does not draw in this place), meteors
   aimed near players (`RunwaySim.setWatchers`: one near each player about every 2 s, 30-320 studs in front of them)
   knock riders off and turn 30% of unridden eggs Molten (`MagmaRainController`: bigger, seen falling longer, the
   marker lights the ground). The **Egg Avalanche was removed outright**. Admin panel: Events > Start / Stop. Rules in
   `Logic/RunwaySim` (`startTitan`, `setMagmaRain`...), new remotes `EventNotice`, `MeteorFalling`, `EggMutated`, tests
   in `tests/specs/events.spec.luau`. Jumping onto a Titan works like any egg: the jump magnet
   takes hold from any height beside it and draws the jumper up onto its top (tested in full, 20:20). Later on 1 Dec
   (owner's request): the admin panel can run both events at once and several Titan eggs (`RunwaySim.titans` by
   `titanId`, `getTitans`; `EventService` keeps a set; `ServerEvent` "Titan,MagmaRain" via `CycleClock.eventsOn`;
   `TitanZones` "2,4"), with Stop buttons for each, and a weight slider under the Weight buttons (`AdminPanel.weightAt`).

## Ask the owner to check in Studio

Nothing here has been confirmed by the owner in a play test unless it says so.

- **Events (newest):** admin panel > Events > **Start a Titan Egg** (each press lands one more, in a random zone): the
  drop and thud, its size and label, jumping on it from beside it, being trampled on an egg and on a pet, claiming
  it, the splash. **Start Magma Rain**: the warm, smoky light (it should stay day now), ash, meteors landing near you
  and their markers, being knocked off, eggs turning magma, a magma egg's pet hatching Molten. Both at once: press
  Start a Titan Egg two or three times, then Start Magma Rain; the status line and the countdown ("TITAN EGG + MAGMA
  RAIN" with the Titans' zones) should list both, and **Stop the Titan Eggs** / **Stop Magma Rain** should each stop
  only its own. The **weight slider** on the Eggs and Pets tabs (100 kg at the left to 99M kg at the right; drop an
  egg and check its weight label). The countdown timer on a phone-sized window. Then the numbers in `Config/Events`
  (meteor rate, 30% magma chance, Titan size and stamina).
- **Index:** the five new paintings and the Giants Egg name everywhere (shop card, opening show, Index page).
- **Performance:** ride from the Jungle to the Prehistoric zone through a nightfall (eggs should only appear out of
  the fog); Settings > Graphics > Performance Mode; the Ocean's light; stations still look right with fewer shadows.
- **Pets and eggs panels:** on a phone-sized window; the Open prompt at an egg in the pen.
- **From 24-28 Nov (committed, still unchecked):** obstacles (is the 30 s return right?), runway fog thickness,
  trampling and weights with the admin Weight picker (is 1.2x the right leeway? should the giant trees be bigger now
  that the heaviest pets outsize the smallest?), the new pets and golems, Molten pets in a play test, egg clouds in
  every zone, riding (saddles, the six new runs, the Kraken and a giant Leviathan), falling off the edge, jumping off
  a pet.
- **2 Dec 2026 changes (the owner's answers to the open questions; check all of them):**
    - Giants Egg odds: Divine 1%, Eternal 5% (decided), Coral 45%, Treant 27%, Mossy Ruins 14%, Lava 8% (proposed);
      the shop card shows them.
    - Sell stall: **Pets** and **Eggs** tabs (`StationPanels`).
    - Index: rewards already paid money and stamina scaling with zone and rarity (confirmed). New **zone saddles**
      (`Config/Saddles.luau`): completing a zone's page gives its saddle, drawn in the zone's colours with a glowing
      gem. Each saddle has a rarity rising zone by zone (Forest Common up to Prehistoric Secret), which sets its Max
      Stamina boost (+5% up to +40%, proposed). The player picks one in the Index (a claimed zone page's button says
      EQUIP! or EQUIPPED!); only it counts, and it goes on their pet next time they call it. Check: complete a page
      (admin panel, Pets tab: pick the zone, then **Give all this zone's pets**), claim it, equip it, call and ride
      a pet, and look at the saddle and Max Stamina.
    - Each zone's saddle has its own design and shape (`Shared/SaddleDesigns.luau`; made "cooler and more distinct"
      at the owner's request): leafy antler branches (Forest), golden wings and sun (Desert), an ice-shard crown
      (Snow), a feather fan and tiki mask (Jungle), a shell back and curling wave (Ocean), an obsidian throne with
      ram's horns (Volcano), stegosaurus plates and a triceratops skull (Prehistoric). A small picture of it sits
      beside the zone card's button (`PetRig.buildSaddle`, `PetPictures` with `Saddle = true`). All seven were
      built side by side and checked in Studio; the picture in the Index and the saddle on a ridden pet still need
      the owner's look in a play test.
    - Crowned Toad Egg recoloured like the Toadstool King (olive-brown, dark back, gold eyes, brows and collar).
    - Fortress Golem made grander (golden halo with glowing jewels behind it, gold crest over its gate, gold edging,
      a tall spire on its turret, golden sparkles), then **reverted at the owner's request** the same day: it looks
      as it did in commit `7012552` again. The grander version is kept in a git stash, "Fortress Golem made grander
      (2 Dec 2026), reverted at the owner's request" (`git stash list`; bring it back with
      `git checkout stash@{N} -- src/shared/PetModels/Golems.luau`).
- **Questions still open:** the Giants Egg's end date (20 Dec, proposed); golems at zone 7 income; whether saddles
  should instead be won at a random rarity (built as one fixed rarity per zone).

Record each answer as (decided) in `docs/REQUEST.md`.

## Next steps

1. Check nobody else is editing (running sessions, `ls -lt`).
3. (Done 2 Dec: the branch is pushed to GitHub as a backup and tracks `origin`. Push again after each commit.)
3. With the owner's OK, back the branch up: `git push -u origin claude/faster-eggs-flicker-stamina-prices`.
4. If they want it in the default branch: a pull request into `claude/epic-hamilton-ggi63x`, or a local fast-forward
   merge. Then update the "Branches" section of `CLAUDE.md` and this file.
5. Walk them through the Studio checks above.
6. Keep committing each finished piece with their OK so nothing sits uncommitted for days again.

## Owner to-dos (outside the code)

- Every Robux item in `src/shared/Config/Shop.luau` has `productId = 0` (now about 65 developer products: the
  originals, the 4 Giants Egg products and the 44 Skip Growth steps) and the game pass `gamePassId = 0`. Studio grants
  them free; a live game refuses them until each is created on the Creator Dashboard and its id pasted in. Rename the 4
  Golem Egg products to Giants Egg there.
- Upload the chosen icon and thumbnails (`thumbnails/icon-ride.png`, `thumb-ride.png`) in Studio's Game Settings >
  Basic Info once the game is published.

## Decided but not built

Egg duels (the Titan will be duelled for once they exist), more obstacle kinds (rolling logs, swinging vines, giant
snowballs, ice patches, crashing waves, falling rocks, dino herds), the hatch rarity reveal, other upgrades, teleport
pads, the tutorial, the packs' and Giants Egg's gift buttons, sound beyond the Secret egg alert, a Divine look in the
Pets panel. Shiny Hour is on hold.

## Built with proposed numbers (confirm before treating as final)

Everything marked "(proposed)" in `docs/REQUEST.md`, mainly: runway mouth, wall heights, obstacle sizes and the slow,
hit cost and 30 s knock; trample margin 1.2; rarity size multipliers; pets 10% faster than eggs; the left pet's run
and walk home; Divine's numbers; the fused-weight rule; the Giants Egg end date; every number in `Config/Events` and
`Config/Performance`; `Tuning.JUMP_MAGNET_TALL_SPEED`.

**Watch the map's size:** about 103,000 parts (30 Nov). If the game feels slow, especially on phones, cut the wall
layers and the bank props first.

## Tips for working on the owner's PC

- **Rojo:** `rojo serve` is normally running with Studio connected (a running play test must be restarted to pick up
  edits). The owner can start it with `Start Rojo.bat`. If Studio has stale code, restart `rojo serve` in the
  background and ask the owner to press **Connect** in the Rojo plugin. Rojo 7.7.1 (the newest release) can crash
  on a file-removed event whose folder it cannot find (`Result::unwrap()` NotFound, `src\change_processor.rs` line
  179, in `handle_vfs_event`). Since 2 Dec 2026 `Start Rojo.bat` starts Rojo again after such a crash. It only gives
  up when Rojo stops within 15 seconds of starting, for example when the port is already taken.
- **Roblox Studio MCP** works, with limits:
    - `screen_capture` is white when Studio is minimized. Check with PowerShell user32 `IsIconic` on
      RobloxStudioBeta's `MainWindowHandle`, restore with `ShowWindow(h, 4)`, capture, put back with
      `ShowWindow(h, 7)`. ViewportFrames built while Studio is minimized stay blank.
    - Play-test captures don't show client lighting (fog, tint, exposure). To judge it, build the zone in Edit
      (`require(ServerScriptService.Server.Map.Scenery).buildZone(folder, 5)`), set Lighting by hand, capture, then
      delete the folder and restore Lighting (FogColor 0.75 grey, FogStart 0, FogEnd 100000, ClockTime 14).
    - In a play test, move the player near the spot first (streaming radius 1024): set their `Flying` attribute,
      anchor the root, set its CFrame from the Server datamodel, wait about 5 s.
    - Popups: fire their remote from the Server datamodel. Runway cycle: Workspace attribute `CycleOffset`. Station
      panels: `InputHoldBegin/End` on the ProximityPrompt with attribute `Station`. Events: the admin panel's Events
      section, or `StartEvent` with an optional `zone`.
    - Pets in Edit: clone `ReplicatedStorage.Shared` into ServerStorage, `require(clone.PetRig).build(kind)` on a
      temporary floor with a temporary BloomEffect, capture, delete it all. Don't stage a whole roster at once
      (captures time out; the MCP then drops for about a minute). Edit particles need the camera parked on them.
    - Uploading images: Studio MCP's `upload_image` from a localhost URL; check they load with
      `ContentProvider:PreloadAsync`.
- **Preview pages** without Studio, all with `lune run`: `tools/egg-gallery`, `tools/map-preview`,
  `tools/ui-preview <scene> <out.html>` (scenes include `pets`, `growing`, `titan`, `magma`), `tools/rider-preview`,
  `tools/pet-preview <zone> <out>`, `tools/pet-moves` (:8767), `tools/thumbnails` (:8766), `tools/index-paintings`
  (:8768). Screenshot UI pages with headless Edge from PowerShell (`Start-Process -Wait`; from Git Bash it writes
  nothing): `msedge.exe --headless=new --disable-gpu --window-size=1280,720 --screenshot=<file.png>
  file:///<path>.html` (in `C:\Program Files (x86)\Microsoft\Edge\Application\`). For 3D pages, serve them over
  localhost and open in the built-in browser (it cannot open `file://`).
- **Tests:** about 13 minutes in full (run in the background); `lune run tests/run <words>` runs matching spec files
  only. The Studio stand-in in `tests/studio.luau` can't read derived properties like `Part.Position`: use
  `CFrame.Position`. Tests needing the pet animator must fire `ChildAdded`/`DescendantAdded` by hand. The stand-in's
  clock starts in cycle 601 so test servers don't launch a Titan egg.
- Run `stylua src tests`, never on `tools/`. There is no Python: use Lune or PowerShell. Write big files with the
  Write tool, not shell heredocs.
- The owner wants UI matched closely to their reference screenshots (layout, colours, fonts), vivid and saturated, in
  the game's own art; loosely inspired designs were rejected three times.
