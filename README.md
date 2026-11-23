# Roll an Egg

A Roblox game: eggs roll down a long shared runway, players jump on and ride them to claim them, then hatch them
into pets back at their plot. The full design is in [docs/REQUEST.md](docs/REQUEST.md).

## What works so far

The first playable slice: **the runway, riding, hatching and pens**, plus **the shop, settings and admin panel**.

- The map: the hub with a painted START ZONE where the runway begins, then a level runway that winds through seven
  zones (Forest, Desert, Snow, Jungle, Ocean, Volcano, Prehistoric) like a canyon, each longer and wider than the one
  before (800 studs long and 120 wide in the Forest, up to 2,960 by 400 in the Prehistoric zone), each with its own
  checkered ground, tall stepped cliffs capped with grass hanging over their edges (a boardwalk over a reef in the
  Ocean), plants and rocks, distant hills, and a gate with the zone's name (see [The runway](#the-runway)). The
  cliffs down both sides are broken by fairly large gaps that look out over a valley, with a low railing across.
- The runway never ends. The last zone repeats seamlessly past the end (ground, banks, gate and obstacles), and
  riders are quietly carried back one repeat at a time, so nobody ever reaches an end or sees one.
- The hub's stations, in the plaza between the plots: the **Trails** stall (nine trails that stream behind you and
  multiply your Max Stamina), the **Sell** stall (sell eggs you don't want), and the **fuse machine** (its panel
  explains fusing; fusing itself is not switched on yet). The hub is a bright field of studded grass checkered in two
  greens, with sandy pens, ringed by terraced cliffs of pale checkered stone and grass, in the bright, saturated look
  of the owner's references. See [Hub stations](#hub-stations) and [The hub's look](#the-hubs-look).
- Three leaderboard boards in a row beside the start zone: **Top Stamina**, **Top Collectors** (different pets
  found, each mutation counting) and **Top Earners** (dollars a second), each ranking every server's best, with your
  own score and place on a strip under it. See [Leaderboards](#leaderboards).
- Day and night: each runway cycle is one day. It is broad daylight the moment it begins; when the runway closes,
  night falls in a second (moonlit, not dark) and a big white wall rises across the mouth of the runway, showing a
  moon in the clouds and the seconds until day ("7s"). It is solid, so nobody sets off while the runway is closed.
  After 10 seconds the wall is gone and it is day again at once.
- At the start of each day every zone rolls a lineup of eggs that appear on the
  ground at the start of their zone and roll down the runway lap after lap; now and then an extra egg drops
  mid-cycle. There is always an egg at the start of every zone to jump on: one leaves it at least every 4 seconds.
  Secret and Eternal eggs have rolls of their own: at sunrise each zone has a 15% chance of a Secret and a 5%
  chance of an Eternal in its lineup, and every 10 seconds by day a tiny chance of dropping one (see
  [The runway](#the-runway)).
  Rarity sets their size, speed (35 studs a second for a Common egg up to 70 for an Eternal one; walking is 16) and
  stamina requirement. Rolling eggs kick up a thick cloud of dust. An egg about to disappear flickers for its last
  few seconds first: at the end of its lap, and as the runway closes.
- When a Secret or Eternal egg spawns, every player sees a line of shiny white text along the top of the screen for
  5 seconds ("Secret spawned in Volcano!"), each new one beneath any still up, and hears a sparkle (a lineup
  egg on its first lap of the day only). Other eggs spawn quietly.
- Zone-themed obstacles on the runway, small and big (giant stumps, rock outcrops, buttes, walls of ice blocks,
  shipwrecks, obsidian crags). Eggs nobody is riding steer round them; riders have to steer clear themselves, or
  lose stamina and slow down. No obstacle or wall kills anyone.
- Every zone has 8 eggs, each with its own blocky model built from parts (see below).
- Blocky pet models for all 56 zone pets, rigged with joints so they can be animated and ridden (see below), every
  zone's drawn in the showpiece style (sculpted voxels, glowing Neon, auras, with bloom in the lighting).
- Players never walk on the runway. Walking past the start zone, or jumping off an egg, launches a floaty leap with
  3.5 seconds to land on an egg. Touching the runway first, or running out of time, kills you (back to your plot).
  Except on a pet: a pet carries you onto the runway and down it, and jumping off it there launches the same leap.
- **Revives**: if you have one when you miss your leap, you are held where you fell and asked "Use a revive and
  carry on?" for 6 seconds. **REVIVE** puts you back in the air just above the nearest egg, with a fresh leap;
  **No thanks**, or letting the time run out, sends you back to your plot as usual. Revives are bought in the shop
  (and come in its packs) and kept until used (`src/server/Logic/Revives.luau`; the numbers are `REVIVE_*` in
  `Config/Tuning`).
- On an egg: steer left/right and stay on until the claim meter fills. Steering into the side of the runway (a bank,
  or the railing across a gap) bounces the egg back off it, which costs some stamina.
- Riders run on top of their egg as it rolls, faster on faster eggs. They lean into their steering and stumble when
  the egg bumps into something. As their stamina is about to run out they wobble and windmill their arms. Once the
  egg is theirs they punch the air, and when they are thrown off they tumble away. Players rolling on their training
  stick run the same way (see [Riding animation](#riding-animation)).
- A claimed egg goes into your inventory straight away, but you keep rolling on it (no stamina cost) until you jump
  off; then it disappears (a lineup egg comes back on its next lap). Nobody else can get on it.
- Stamina drains while riding. If it runs out first, you lose your balance and tumble off, and the egg bounces
  slightly and cracks. A cracked egg comes back at the start of its zone a few seconds later. Jumping off an
  unclaimed egg (or dying on it) leaves it rolling for anyone.
- The 5-minute runway cycle: the runway is open all day (4 minutes 50 seconds), then, after a warning, closes for
  the 10-second night, which clears every egg without a rider.
- Claimed eggs go into your Roblox inventory (the hotbar at the bottom of the screen, one tool per kind of egg, such
  as "Acorn Egg x3") and the **Eggs** tab on the right. Hold one and click (or tap) a spot in your pen to put it
  down: it hatches there on a timer, faster while the runway is closed, sometimes as a Gold, Diamond or Rainbow
  mutation.
- The **Pets** tab shows the eggs hatching and every pet you have. Put pets in your pen or take them out, or
  **Equip best**. Pets in the pen roam it and earn dollars every second. Sell pets for dollars.
- The green button at the front of your pen buys a bigger pen: room for more eggs at once and more pets. Every
  level is a new kind of pen, each grander than the last, from a plain wooden Starter Pen to a Golden Palace (see
  [A bigger pen](#a-bigger-pen)).
- Ride any of your pets round the hub and down the runway: it carries you faster than the eggs of its rarity roll
  (much faster for Mythic, Secret and Eternal pets), but costs stamina while you ride, more for rarer and bigger
  pets, and bucks you off when your stamina runs out.
- Each player gets one of 8 plots when they join, with their name over the gate, and respawns there. Everything is
  saved (ProfileStore); older saves are brought up to date as they load (eggs and pets saved before the Jungle
  went in as zone 4 move one zone along). See [Eggs, pens and pets](#eggs-pens-and-pets).
- A **training stick** in front of every pen: a roller over a trough of water. Step up and roll on it (birling) for
  as long as you like: every quarter of a second adds Max Stamina for good, with a "+1" floating over your head, and
  "2x" bubbles pop up to tap for a burst of double stamina. Eight tiers, from a twig to a rainbow crystal, bought with
  dollars or Robux. See [The training stick](#the-training-stick).
- The HUD: Shop and Settings tabs on the left edge, eggs, Max Stamina and dollars (with what your pen earns a
  second) at the bottom left as big numbers on dark bands (the green "+" buttons open the shop at that section), the
  Eggs (an egg), Pets (a paw) and Ride tabs on the right edge, the day and night clock at the bottom right (a moon and
  "in 3m 20s" until night by day, a sun and the time until sunrise by night), a timer while a server luck boost runs,
  the stamina and claim meters (bottom centre), a "Land on an egg!" countdown while leaping, and the shiny white
  lines along the top when Secret and rarer eggs spawn. There is no runway timer or zone name across the top: a
  short message says when the runway is about to close, and when it closes.
- Every panel and button shares one glossy look (`src/client/Ui/Theme.luau` and `Widgets.luau`): a thick white rim,
  a white-to-lavender title band, a deep indigo body, cards in dark gradients with bright edges, chunky white
  lettering outlined in navy, section headings with a thin line, and a purple main button on a darker lip.
- **Shop** ("Coop Shop"): two **packs** at the top (see [Packs](#packs)), the next tier of the training stick and
  the next pen level, each for Robux or dollars (the same upgrades as the stick's sign and the pen's green button),
  x2 / x4 server luck for 15 minutes (rarer eggs for everyone), Max Stamina packs, Double Your Stamina (each purchase
  doubles Max Stamina, from x2 up to x1024; 3, 9 and 27 Robux for the first three, then 54, 99, 139, 199, 279, 329
  and 499 for the last),
  revives (+1, +5, +15), dollar packs, and the x2 Dollars pass (every pet
  in your pen earns double). Robux purchases are granted exactly once, and only reported to Roblox once saved.
- **Settings**: Music / Effects / Nature volume, show others' pets / your pets, reduce camera shake, vibration.
  Saved to the player's account.
- The Egg Avalanche server event: twice the eggs in every zone for one runway cycle, once an hour.
- **Offline earnings**: every time you log in, a **Welcome Back!** popup shows what your pets earned while you were
  gone (only your first hour away counts; a new player or an empty pen sees nothing), with a treasure chest heaped
  with cash and the amount in big gold letters. **Claim!** takes it; **Claim x3** (49 Robux) takes three times as
  much; the red close button takes it at x1. Anything not claimed is paid when you leave, so it is never lost. The rules are in
  `src/server/Logic/Offline.luau`, the popup in `src/client/Ui/WelcomeBack.luau`.
- An admin panel for testing (see below), and a Model Showroom far from the hub where every pet and egg stands on
  display.

The eggs, pets, runway, plots, hub stations and the cliffs round the hub have their real look; the UI uses emoji
for most icons (the Eggs and Pets tabs have pictures drawn from frames). Not built yet: duels, other upgrades,
teleport pads, the Titan Egg event, the tutorial, and all sound apart from the Secret egg alert. The pet and comfort
settings are saved for the systems that will read them.

## Try it in Roblox Studio

You need [Rojo](https://rojo.space/docs/v7/getting-started/installation/) 7.7 (the command-line tool).
The easiest way to get the right versions of everything is [Rokit](https://github.com/rojo-rbx/rokit):

```bash
rokit install
```

Then build a place file and open it in Studio:

```bash
rojo build -o RollAnEgg.rbxl
```

Open it with *File > Open from File* and press **Play**.

### Keeping Studio up to date

The code lives in this repository; a place file is a snapshot of it. Two ways to get new changes into Studio:

- **Rebuild** (simplest): get the latest code (`git pull`), run `rojo build -o RollAnEgg.rbxl` again, and open the
  new file. Anything you built by hand in the old place file is not in the new one.
- **Live sync** (keeps your place): install the Rojo plugin once (`rojo plugin install`, then restart Studio), open
  your place, run `rojo serve` in this folder, and press **Connect** in Studio's Rojo plugin. Studio then picks up
  every change to the code as soon as it lands in the folder (after a `git pull`, too). Rojo only replaces the
  scripts it manages (`ReplicatedStorage.Shared` and `.Packages`, `ServerScriptService.Server` and
  `.ServerPackages`, `StarterPlayer.StarterPlayerScripts.Client`); parts and models you added yourself are left
  alone. Publish from Studio as usual when you are happy with it. Shortcut: double-click `Start Rojo.bat` in this
  folder to start `rojo serve`, and keep its window open while you work. Turning on **Sync Reminder** in the Rojo
  plugin's settings makes Studio offer to connect whenever you open a place you have synced before.

Saving works in Studio only if the place is published and *Game Settings > Security > Enable Studio Access to API
Services* is on. Otherwise the game still runs and simply does not save.

### Controls

| Action | Keyboard | Phone / tablet | Gamepad |
| --- | --- | --- | --- |
| Land on an egg | Steer onto it while leaping | Thumbstick | Left stick |
| Steer | A / D | Thumbstick | Left stick |
| Leap off an egg | Jump | Jump button | A |
| Put an egg down | Pick it in the hotbar (1-9), or **Hold** on its card in the Eggs tab, then click a spot in your pen | Tap it in the hotbar, then tap a spot in your pen | Pick it, aim at the spot, R2 |
| Eggs and pets | Click the **Eggs** / **Pets** tabs on the right | Tap them | Select them |
| Ride / get off your pet | **Ride** on its card, then the **RIDE** / **GET OFF** button | Tap them | Select them |
| Buy a bigger pen | Walk up to the green button by your gate, hold E | Hold its prompt | Hold X |
| Roll on your training stick | Walk up to it, E | Tap its prompt | X |
| Tap a "2x" bubble | Click it | Tap it | Select it |
| Get off the training stick | Jump, or **STOP** | Jump button, or **STOP** | A |
| Upgrade the training stick | E at the sign beside it, or the shop | Tap the sign's prompt | X |

### Selling things for Robux

Every price and amount is in `src/shared/Config/Shop.luau`. Each Robux item needs its ID from the Creator
Dashboard (*Monetization > Developer Products* or *Passes*), pasted into its `productId` / `gamePassId`. There is
one developer product per pen level, one per training stick tier, and one per stamina doubling (x1 to x2, x2 to x4
...), because a product's price is fixed. The doublings cost 3, 9, 27, 54, 99, 139, 199, 279, 329 and 499 Robux
(`Shop.DOUBLING_ROBUX`): set each product's price on the dashboard to match. Each pack (`Shop.Packs`) and each revive bundle is a developer product too,
and so is **Claim x3** on the Welcome Back popup (`Shop.OfflineTriple`), which the shop itself never lists.

While an ID is `0`, the item cannot be bought in a live game ("This isn't for sale yet"). In Studio, buying it grants
it straight away, so the whole shop can be tried before the products exist. The price shown comes from Roblox once an
ID is set, so changing a price on the dashboard is enough.

### Admin panel

Admins get a red **ADMIN** button at the top right of the screen. In Studio everyone is an admin. In a live game the
experience's owner is (the user who owns it, or the owner of the community that owns it), plus anyone whose user ID
is listed in `src/server/Config/Admins.luau`. The server checks every command, so nobody else can use them.

| Tab | What it does |
| --- | --- |
| Eggs | Pick a zone, then **Drop** any of its eggs on the runway or **Give** it to your inventory. Eggs drop in front of you (on the runway) or at the start of their zone. Drop a random egg, every egg of the zone, or clear the runway. |
| Pets | Pick a zone and a mutation (Normal, Gold, Diamond, Rainbow, or the packs' Molten and Crystal), then **Spawn** any of the zone's pets next to you or **Give** it to your inventory, in that mutation. Stand all of the zone's pets in front of you (in that mutation too), or remove the ones you spawned. **New looks**: for each pet with a new look being tried out (the Lava Golem, Lava Dragon and T-Rex), **Both** stands the old pet on your left and its new look on your right, and **New** spawns just the new look. |
| Me | **Fly** (move to fly where the camera looks; Space or E to rise, Q or Ctrl to sink) at 40 to 320 studs a second. Walk speed. Stamina: Max x5, 10M, refill, and reset (back to 100 plus what you bought in the shop and trained). Dollars: add $1K, $1M or $1B, or reset to 0, and **Welcome back** (the offline earnings popup, as if you had been away an hour; nothing is saved in Studio, so a play test never shows it otherwise). Training stick: a tier down or up, the last tier, or clear the Max Stamina trained on it. What is in your inventory, clearing it, and **Hatch eggs now** (finishes every egg hatching in your pen). |
| Events | Start or stop an **Egg Avalanche**. Close the runway now (night falls and the wall rises), or open it now (skipping the rest of a closure). |
| Teleport | The hub, the **Model Showroom**, the end of the last zone, the start of any zone, or any other player. |

Eggs and pets given to you are saved like any others: eggs go into your inventory, ready to place in your pen, and
pets go straight into your pen if there is room. The Titan Egg event is not built yet, so the panel cannot start one.

### Model Showroom

A floor 3,000 studs to the side of the hub where every pet and egg model stands on display, with a name over each.
Get there from the admin panel's Teleport tab; a prompt on the pad where you arrive takes you back to the hub.

If you imported the pet and egg models into the place (see *Pet models* below), they are moved onto the showroom floor
when the game starts, laid out as you left them and with any changes you made: pets on the left of the yellow aisle,
eggs on the right. Whatever was not imported is built from the game's code the first time someone goes there (it
takes a few seconds), so the showroom always has everything.

That move only lasts while the game runs. To move the imported models out of the hub for good, so they are out of the
way while you build too, stop the game, run this once in Studio's command bar (*View > Command Bar*), and save:

```lua
require(game.ServerScriptService.Server.Services.ShowroomService).MoveImportedModels()
```

## Eggs, pens and pets

Every egg you claim on the runway goes into your Roblox inventory: the hotbar at the bottom of the screen has a tool
for each kind of egg you hold, named with how many you have ("Acorn Egg x3"); holding one puts the egg in your hand.
The **Eggs** tab on the right of the screen lists them too, each with its rarity and how long it takes to hatch, and a
3D preview of the one you pick (its **Hold** button puts that egg in your hand). `EggToolService` keeps the tools
in step with your saved eggs (they come back when you respawn); `EggToolController` puts them down.

**Your pen.** Your plot is one of 8 fenced pens at the hub, four across the back facing the runway and two down
each side of the plaza, with your name over the gate (`src/shared/Plots.luau` lays them out; `src/server/Services/PlotService.luau` hands them out and builds
them). It is an open, sandy yard: hold an egg and click (or tap) anywhere in it, and the egg goes down right there (or as near
as it can without crowding another one), on a little straw bed with a countdown above it. While you hold an egg, a
see-through egg on a ring shows where it would go: green in your pen, red anywhere else. A new pen hatches 2 eggs at
once and holds 10 pets.

**Hatching.** Hatch times go by rarity, from 30 seconds for a Common egg to 6 hours for an Eternal one
(`src/shared/Config/Rarities.luau`). They are worked out from timestamps (`src/shared/HatchMath.luau`), so eggs keep
hatching while you are offline. While the runway is closed every egg in the server hatches 30 times as fast, and that
extra time is kept when the next cycle starts. When an egg hatches it bursts open. Its pet is Normal, or with luck a
mutation: **Gold** (8%, shiny gold), **Diamond** (4%, bright icy-blue glass) or **Rainbow** (1%, every
colour from a teal tail through blue, purple and red to a green head). Each sparkles, is worth 1.5, 3 or 10 times as
much, and is a little faster to ride (`src/shared/PetVariants.luau` draws them; the odds are in
`Config/Economy`). Silver was removed: any Silver pets already saved turn Gold.
Two more mutations never hatch and only come with the shop's packs: **Molten** (black obsidian whose pale markings
glow like lava, shedding embers) and **Crystal** (see-through cyan glass, sparkling), each worth 10 times as much
and the fastest to ride.

**Pets and dollars.** The **Pets** tab lists the eggs hatching and every pet you have, each with what it earns. Pets
in your pen wander round it and earn dollars every second, more for rarer pets, pets from deeper zones (10 times the
zone before) and mutations. **Put in pen** / **In pen** chooses which pets are in it; **Equip best** fills it with
the ones that earn the most. **Sell** (tap twice) pays 150 seconds of the pet's earnings. Dollars show at the top
left, with what your pen earns a second.

**A bigger pen.** The green button at the front of your pen, beside the gate, buys the next size up (the price and
the name of the next pen are over it): the fence moves out 10 studs, and the pen hatches one more egg at once and
holds one more pet, up to 10 eggs and 18 pets at level 9. The numbers are in `src/shared/Config/Economy.luau`.

Every level is its own kind of pen, each grander and more detailed than the last (names in
`src/shared/Config/PenLooks.luau`, built from parts by `src/server/Map/PenModels.luau`; the gate posts and the name
board are restyled to match):

| Level | Pen | What it looks like |
| --- | --- | --- |
| 1 | Starter Pen | a sandy yard with a plain wooden fence, like the owner's reference |
| 2 | Farm Pen | a ranch fence of boards on capped posts, hay bales in the back corners, water troughs, cart wheels |
| 3 | Picket Pen | a white picket fence round a border of grass with flowers |
| 4 | Garden Pen | the picket fence inside a hedge, lamp posts, flower boxes, a stepping-stone path from the gate |
| 5 | Stone Paddock | a low wall of mossy stones, pillars with lanterns, a wooden rail, a cobbled edge, potted bushes |
| 6 | Castle Yard | battlements, red banners, torches, a tower with a blue roof and a flag at every corner |
| 7 | Royal Garden | a marble balustrade, gold-capped pillars with red banners, golden urns, a red carpet, a gold-framed board |
| 8 | Crystal Sanctuary | lavender marble walls grown over with glassy crystals, glowing clusters, sparkling corner crystals |
| 9 | Golden Palace | golden railings, gem-topped pillars, palace towers, a crowned golden arch over the gate, a rainbow trim |

Everything a pen adds stands on or just outside the fence line, or lies flat on the floor, so it never blocks the
gate or the ground where eggs go, and never reaches into the next plot (`tests/specs/pens.spec.luau` checks every
level, as well as a part budget of 900 a pen). The grass behind a pen, where it will grow, is checkered like the
hub's.

**Riding pets.** **Ride** on a pet's card brings it out under you; then the **RIDE** / **GET OFF** button below the
tabs gets you on and off it. A pet carries you 20% faster than an egg of its rarity rolls, and the rarest pets
faster again: Mythic pets 50%, Secret 75% and Eternal 100% (42 studs a second for a Common pet, 66 for a Legendary,
108 for a Mythic, 137 for a Secret, 168 for an Eternal, plus a little for mutations; walking is 16). The pet speeds
are worked out from the egg speeds (`PET_SPEED_OVER_EGG` and `PET_SPEED_BOOST` in `src/shared/Config/Economy.luau`),
so they keep up if the eggs change.

Riding costs stamina every second, more for rarer and bigger pets (`PetWorth.rideDrain`, numbers `PET_RIDE_*` in
`Tuning.luau`): 5 a second for a Normal-sized Common, times 1, 1.5, 2, 3, 4, 6, 8 or 10 from Common to Eternal, times
0.5, 0.75, 1, 1.5, 2, 3, 4 or 5 from Tiny to Titanic. Pets have no size yet, so every pet counts as Normal for now:
a Common costs 5 a second (20 seconds at the starting 100 stamina), an Eternal 50. The pet's card shows its cost.
When your stamina runs out, the pet bucks you off, and you have to rest until you have at least 2 seconds' riding
again before it will carry you. Your stamina comes back as usual once you are off.

**Pets on the runway.** A pet carries you past the start zone and down the runway, its feet on the ground: no leap,
and touching the runway is fine. Press jump there to leap off it for an egg, carried on at the pet's speed (the red
circle and magnet help you land as usual); the pet goes away. If it bucks you off there (or you press GET OFF), you
leap for an egg the same way, though with no stamina left an egg will not carry you far. A pet only comes out off the
runway, so it cannot catch you after a missed leap (revives are for that), and getting on an egg sends it away.
Either way it stays away until you ride it again at the hub. At the end of the endless last zone a pet rider is
carried back one loop like everyone else (`src/server/Services/MountService.luau`,
`src/client/Controllers/RideController.luau`; the stamina rules in `src/server/Logic/RunwaySim.luau`).

The rules are in `src/server/Logic/Hatchery.luau` and `src/shared/PetWorth.luau`, run by
`src/server/Services/InventoryService.luau`.

## The training stick

Every plot has a training stick in the plaza in front of its pen, on the other side of the gate from the green
button: a roller held between two posts over a wooden trough of water (with a lily pad and a rubber duck), a glowing
strip round its foot in the tier's colour, the tier's name floating above, and a sign at its front corner.

**Rolling.** Walk up to your stick and use its prompt (**Start rolling**): you are stood on top of the roller,
facing the plaza, and run on the spot while it spins under your feet (birling), the same way riders run on the eggs
(see [Riding animation](#riding-animation)): a steady run, and a flat-out sprint during a 2x boost. Stay as long as you like; jump, or press **STOP**, to step off. Only the plot's
owner can use its stick, so nobody else sees its prompts.

- Every quarter of a second is a **rep**: 4 a second. Each rep adds Max Stamina for good, and the amount floats up
  over your head ("+1" on the first tier). Other players see your numbers too.
- What a rep adds goes through your multipliers like the rest of your Max Stamina: (base + bought + trained) x
  doublings x trail. With the x1.5 Leaf Trail, a first-tier rep shows "+1.5".
- Every few seconds (2.5 to 5) a **"2x" bubble** pops up somewhere round the middle of the screen, its ring
  shrinking as its 2.5 seconds run out. Tap it in time and every rep for the next 1.5 seconds counts double: the
  numbers turn gold, the roller spins faster, sparkles and a warm light burst from it, and a "2x STAMINA!" bar drains
  over the card at the bottom of the screen.
- While rolling, a card above the stamina bar shows the tier, what each roll and each second gives, the Max Stamina
  gained so far, and the **STOP** button. The water splashes under the roller, and a plank or a girder rocks its rider
  up and down as it turns.

**Upgrading.** Eight tiers, each dearer, stronger and better-looking than the one before. Upgrade one tier at a time
with dollars or Robux: from the sign beside the stick (its prompt opens the upgrade panel: the stick now and the
next tier turning in 3D, what it gives, the two prices, and all eight tiers in a row) or from the shop's Featured
section. The sign itself shows the next tier, the stamina a second now and after, and both prices. A stick that
upgrades bursts with sparkles; if you are rolling at the time, you carry on, on top of the new one.

| Lvl | Tier | Rarity | Per rep | Per second | Dollars | Robux | Looks |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Stick | Common | +1 | +4 | free | | a crooked twig with knots, two shoots and leaves |
| 2 | Plank | Uncommon | +2 | +8 | $500 | 29 | three nailed boards with iron bands |
| 3 | Short Log | Rare | +5 | +20 | $5K | 59 | a stubby log with ridged bark, tree rings and a toadstool |
| 4 | Tree Trunk | Epic | +12 | +48 | $50K | 99 | a long, mossy trunk with bark plates, branch stubs and a sapling |
| 5 | Metal Pipe | Legendary | +30 | +120 | $500K | 179 | a steel pipe with bolted flanges, gold bands and rivets |
| 6 | Steel Girder | Mythic | +75 | +300 | $5M | 299 | a riveted red I-beam with holes, end plates and a stencil |
| 7 | Marble Column | Secret | +200 | +800 | $50M | 499 | a fluted marble column with gold bands, capitals and gems |
| 8 | Rainbow Crystal | Eternal | +500 | +2K | $500M | 799 | rainbow glass facets round a glowing core, with sparkles |

The posts change with the tier too: timber for the wooden rollers, steel for the pipe and girder, marble for the
column, dark crystal for the last. Per rep and per second are before multipliers. The tiers, gains and timings are in
`src/shared/Config/Sticks.luau` (first-pass numbers, to tune with the economy), the Robux prices in
`src/shared/Config/Shop.luau`.

How it is built:

- The rules (reps, the bubbles, upgrades) are in `src/server/Logic/Training.luau`, run by
  `src/server/Services/TrainingService.luau`. The server decides everything: reps come from its clock alone, a bubble
  only counts if it is the one it put up and is still in time, and it holds the rider's character in place.
  Max Stamina trained is saved as `TrainedStamina`, the tier as `StickLevel`.
- The rollers are built from parts in `src/shared/StickModels.luau` (shared, so the upgrade panel can show them in
  3D); the stand round them in `src/server/Map/TrainingStand.luau`; where it stands in `src/shared/Plots.luau`.
- Each device spins the rollers and floats the numbers (`src/client/Controllers/TrainingController`), and runs the
  riders with the riding animation (`RiderAnimationController`, see [Riding animation](#riding-animation)); how hard
  they run, normally and in a boost, is `RUN_PACE` and `BOOST_RUN_PACE` in `Config/Sticks.luau`. The screens are in
  `src/client/Ui/TrainingUi.luau`.

## Hub stations

Walk up to a station in the plaza and use its prompt (tap it, or press E): its panel opens in the middle of the
screen, and closes again when you walk away. Where they stand is in `src/shared/HubLayout.luau`, along with the
terraced cliffs round the hub; `src/server/Map/Stations.luau` and `src/server/Map/Cliffs.luau` build them.

The Trails and Sell stalls are market booths: a plank deck on a stone base, carved posts, a counter, a striped
awning with pennants, a framed signboard and lanterns that light up at night. The Trails stall has a sample of every
trail hanging on its back wall, glass cases with glowing orbs, and ribbons of light arching over its sign; the Sell
stall has coin stacks, a balance, a money bag and crates of eggs. The fuse machine is a glass chamber on gold-trimmed
steps with the golden "?" egg floating inside, gears, four lamp pillars and three glowing pads in front.

- **Trails**: trails cost dollars, are kept for good, and one is equipped at a time. The equipped trail streams
  behind your character and multiplies your Max Stamina, on top of Max Stamina bought in the shop and its
  doublings. There are nine, each dearer, stronger and fancier than the one before:

  | Lvl | Trail | Rarity | Price | Max Stamina | Looks |
  | --- | --- | --- | --- | --- | --- |
  | 1 | Leaf | Common | $100 | x1.5 | a plain green ribbon |
  | 2 | Sunbeam | Common | $1K | x2 | a glowing golden ribbon |
  | 3 | Sandstorm | Uncommon | $7.5K | x3 | sand, kicking up dust |
  | 4 | Bubble | Uncommon | $50K | x4 | aqua, trailing bubbles |
  | 5 | Frost | Rare | $300K | x6 | ice, with a halo and snowflake sparkles |
  | 6 | Ember | Epic | $2M | x9 | fire, with embers and a warm light |
  | 7 | Thunder | Legendary | $15M | x13 | crackling blue-white, throwing sparks |
  | 8 | Galaxy | Mythic | $100M | x18 | deep space, full of stars |
  | 9 | Rainbow | Eternal | $750M | x25 | a wide rainbow with a white halo, rainbow stars and a light |

  Two more come in the shop's packs, as each pack's "aura", and are sold at the stall too (no trail is pack-only),
  priced by their boost: the **Molten Trail** (Epic Pack; Mythic, $125K: glowing lava cooling to black obsidian,
  shedding embers, Max Stamina x5) and the **Crystal Trail** (Super Pack; Secret, $1M: white, cyan, blue and pink
  glass, sparkling, x8). The stall lists all eleven cheapest first.

  The stall's panel shows a card for each in a row that scrolls sideways, in the style of the owner's "Auras"
  reference (`src/client/Ui/TrailCards.luau`): a flat, bright card in the trail's own colour (green Leaf, yellow
  Sunbeam, sand Sandstorm, aqua Bubble ... a slowly turning rainbow for Rainbow) with a grid of little raised squares
  and a dark outline; the name in white; "Lvl N" (its place in the row) and its rarity, the rarity word in the
  rarity's colour (letter by letter in rainbow colours for Eternal); a cream picture box with a dark edge, holding a
  3D runner all in the card's colour (gold on the Rainbow card) with its trail curling out beside it in the trail's
  real colours (a bold glowing ribbon, with its halo and particles) and a few twinkling sparkles. The runner is drawn
  like the reference's figures: saturated, every block outlined in dark lines, lit hard (bright tops and chest, deep
  coloured shadows), in a dynamic running pose, wrapped in a flame aura of its own colour (a band hugging its
  outline and tongues of flame licking up all round it, each outlined in a deep shade) that, with the runner, fills
  most of the box. Then the boost ("x4 Stamina") on a strip in a dark shade of the card's colour; and a chunky button with light stripes across its right end: the price (green once affordable, grey until
  then), Equip (green) or Equipped (gold). The trail you wear has a gold outline. The sparkles and the rainbow move
  with `UiState.stationClock`, which `StationController` moves only while the panel is open. Unlike the other
  panels, the Trails panel itself copies the reference too: a pale lavender title bar outlined in navy, a little
  wider than the body and sitting over its top edge, with "TRAILS" in big white block letters (GothamBlack), a
  lightning bolt and a square red "X" in a lavender frame; a dark slate body covered in little raised squares,
  outlined in near-black; a lavender scroll bar; and no line of small print. The cards use the same block letters
  for the level line, stamina strip and button (the name in GothamBold), and the reference's bold rarity colours
  (magenta Epic, orange-gold Legendary, red Mythic ...). The list is in `src/shared/Config/Trails.luau`; `StationService` draws them on characters.
- **Sell**: sell 1 or all of a kind of egg from your inventory, for half its stamina requirement in dollars (a
  Forest Common egg sells for $25). Eggs already hatching in your pen are not for sale; pets sell from the Pets tab.
- **Fuse machine**: three of the same pet go in, and an egg of that pet comes out, usually hatching a size bigger.
  The rules are written and tested (`src/server/Logic/Fuse.luau`, sizes in `src/shared/Config/PetTraits.luau`), but
  pets do not have sizes yet, so for now the machine's panel only explains how it will work.

The rules are in `src/server/Logic/Stalls.luau` (and `Logic/Stats.luau` for Max Stamina), run by
`src/server/Services/StationService.luau`; the panels are `src/client/Ui/StationPanels.luau`.

## The hub's look

The hub follows the owner's reference screenshots from other games (the idea, in the game's own style):

- **Ground**: Roblox's classic studded plastic in a bright green, checkered in 8-stud squares of two greens lined up
  with the world grid, so the plaza and every plot's grass meet without a seam (`Build.checker` in
  `src/server/Map/Build.luau`, laid by `MapService` for the plaza and `PenModels` behind each pen). The brick path up
  the middle of the plaza is gone. Pens have sandy, studded floors.
- **Cliffs**: pale stone, the blocks checkered in two greys, under thick, bright studded grass
  (`src/server/Map/Cliffs.luau`).
- **Light**: bright and saturated. `MapService` lets the sky's light fill the shade (`EnvironmentDiffuseScale` 0.6)
  and adds a colour grade (`Lighting.ColorGrade`: a little more saturation and contrast), and keeps the fog far
  enough out that the hub stays crisp. The colours and amounts are at the top of `MapService` and `Cliffs`.

The runway's zones keep their own colours.

## Leaderboards

Three boards stand in a row beside the start zone, against the first zone's cliff, facing into the hub, so players
see them walking from their plots to the runway (where: `HubLayout.leaderboardSpot`). Left to right:

| Board | Counts | Colour and emblem |
| --- | --- | --- |
| **Top Stamina** | Max Stamina | gold, a lightning bolt |
| **Top Collectors** | different pets ever had, each mutation counting (a Gold Fox and a Fox are two); selling a pet does not take it off | blue, a paw |
| **Top Earners** | dollars a second from the pen (the number under your dollars) | green, a coin |

Each is built from parts in the game's blocky style: a stone plinth, a white rim between two pillars banded in the
board's colour with a glowing lamp on top, and a big blocky egg on top with the board's emblem on its front. The
screen is drawn like the game's panels: a glossy title band with an "EVERY SERVER" tag, then a row for each of the
top 8 players, with their face, display name and @username, and their score; gold, silver and bronze for the top
three. Under the screen, each player sees their own line: "YOUR STAMINA 1.2K #12" ("#100+" outside the top 100).

Each board ranks every server's players from its own OrderedDataStore, written and read once a minute; the players in
the server are merged in with their live scores, so a change shows within 5 seconds. Without the store (Studio
without API access) a board ranks the players in the server. The boards are in `src/shared/Config/Leaderboards.luau`
(the old "Top Egg Claimers" board is kept there, shelved), built and kept up to date by
`src/server/Services/LeaderboardService.luau`; the rankings are `src/server/Logic/Rankings.luau`, the count of pets
found is `Hatchery.discoveredCount`, and each player's own line is drawn by
`src/client/Controllers/LeaderboardController.luau`.

## Packs

The top of the shop has two packs, each one Robux purchase that gives a bundle at once, at a big discount. Each player
can buy each pack once (the card then says OWNED).

| | Epic Pack ("MOST POPULAR") | Super Pack ("BEST VALUE") |
| --- | --- | --- |
| Price | 149 Robux | 299 Robux |
| Pet | Molten Sabertooth Cat, $6.5K a second | Crystal Mantis Empress, $160K a second |
| Dollars | +$250K | +$1M |
| Max Stamina | x8, for good | x16, for good |
| Trail (the pack's "aura"; also sold at the stall) | Molten Trail (x5) | Crystal Trail (x8) |
| Revives | +2 | +3 |
| Server luck | | x2 for 15 minutes |
| "Worth" (crossed out) | 326 Robux (-54%) | 1,245 Robux (-76%) |

Each card shows the pack's pet turning over a burst of rays, a tile for each thing in it, what those things would
cost bought on their own in this shop (dollars at the best dollar pack's rate, the stamina doublings, revives one at
a time, the luck boost; the pet and the trail come on top), and the price. The pet is a pet from the runway in a
mutation only packs give (see [Eggs, pens and pets](#eggs-pens-and-pets)); it goes into the pen if there is room. The
Max Stamina boosts of the two packs do not add up: the biggest counts. It multiplies Max Stamina on top of everything
else, training stick reps included. The packs are in `Config/Shop` (`Shop.Packs`), what buying one does in
`src/server/Logic/Packs.luau`, run by `ShopService`.

## The runway

The runway is level, and gets longer and wider the further it goes, the banks stepping out at each gate
(`src/shared/Runway.luau`):

| Zone | Length | Width | Eggs in its lineup |
| --- | --- | --- | --- |
| Forest | 800 | 120 | 13 |
| Desert | 1,160 | 140 | 19 |
| Snow | 1,520 | 160 | 24 |
| Jungle | 1,880 | 200 | 30 |
| Ocean | 2,240 | 260 | 36 |
| Volcano | 2,600 | 320 | 42 |
| Prehistoric | 2,960 | 400 | 47 |

The first three zones are each 20 studs wider than the one before; from the Jungle (zone 4) on, each is a quarter
wider than the one before, to the nearest whole 20-stud ground tile, up to zone 7 (zones added after that would stay
as wide as it). The last zone's endless repeats keep its width. Wider zones get more obstacles to a row, and longer
ones more rows, so none is emptier than the first.

A bright, milky fog hangs over the runway far ahead: the hub and its cliffs stay crisp and clear, and from 260 studs
away everything fades into pale white-blue, lost in it by 1,500 (Lighting's own fog, set in studs by `MapService`;
there is no `Atmosphere`, which would hide it). It turns a soft blue at night (`DayNightController`). See
[The hub's look](#the-hubs-look) for the rest of the lighting.

**It winds** like a canyon: its centre line swings out to one side and back, or across from one side to the other
(`Runway.BENDS`), up to about 70 studs, once for every 650 studs or so of each zone, and is back in the middle,
running straight, at every zone's start. Gameplay never sees the bends: eggs, obstacles and steering all work in
runway space (distance down the runway, and how far across it from the centre line), and only drawing and checking
characters turns that into the world (`Runway.worldX`, `Runway.lateralOf`). It has no end: whatever the last zone
is, it repeats past the end of the runway (the map builds a copy of it, obstacles and bends and all), and anything
reaching the end of the loop is carried back one repeat to a spot that looks exactly the same. Each device draws the
eggs there at their copy nearest the player, so nothing seems to move.

**Banks and gaps.** Tall stepped cliffs run down both sides, three steps of stone capped with grass (or sand, snow or
rock) hanging over their edges: the wall beside the runway stands 46 to 54 studs high, the step behind it 28 to 36
studs higher and the back step 38 to 50 higher again (the Ocean has a 7-stud boardwalk railing instead). The runway
widens zone by zone, from 120 studs in the Forest to 400 in the Prehistoric zone, the banks stepping out at each gate.
The banks are broken by gaps of 40 to 80 studs at irregular spacing (none by a zone's gate). Each gap looks out over
a valley, with a low wooden railing across it and an invisible wall above. Nothing at the edge kills: a rider who
steers their egg into a bank or a railing bounces back off it, losing 10% of the egg's stamina requirement and slowing
for a moment. Players never walk on the runway:
walking past the start zone, or jumping off an egg, starts a floaty leap with 3.5 seconds to land on an egg, and
touching the runway first sends them back to the hub.

**Landing.** While a player is in the air, a red circle around an egg shows which one they are heading for: the egg
nearest where their jump will come down, allowing for the egg drifting sideways round the bends
(`src/shared/JumpAim.luau`). Once they are close to it, they are drawn onto it like a magnet, so a landing never has
to be pixel-perfect; the circle tightens when it has hold of them.

**Eggs.** Each runway cycle (5 minutes) is one day and one night (`src/shared/CycleClock.luau`): it is broad
daylight as a cycle begins, and the sun crosses from morning (9 o'clock) to afternoon (4 o'clock) over the 4 minutes
50 seconds the runway is open (long enough for an egg to roll right through the longest zone twice). As the runway
closes, night falls in one second to a moonlit midnight (lighter than a real night: brighter ambient light and a
little extra exposure), and the night wall springs up out of the ground just past the start zone
(`HubLayout.NIGHT_WALL`: 136 studs wide, its ends tucked into the banks, 60 high, so it fills the entrance up to just
under the Forest's gate sign, which hangs in front of it), with a moon in the clouds and a
countdown on both faces. Each device raises its own wall and works out the sky from the shared clock
(`DayNightController`), so nothing is sent. Ten seconds later the next cycle begins: the wall is gone and it is day
at once, with no dawn. At the start of each day every zone rolls a lineup of eggs with its usual odds: one egg for every 62.5 studs the zone is long
(the table above), so the long zones are as full of eggs as the short ones. They appear on the ground at the start of
the zone a few seconds apart (5 seconds, or less in the longest zones, so that the whole lineup is out within one
lap), roll to a quarter of the way into the next zone (the last zone's into its first copy), fade out, and appear at
the start again, lap after lap, until the runway closes. So that there is always an egg to jump on at the start of
every zone, whenever none has left it for 4 seconds the zone's lineup egg due next leaves at once. A lineup egg that
is claimed comes back on its next lap; one that cracks (only when its rider runs out of stamina) comes back 5
seconds later.
About every 25 seconds a zone also drops an extra, mid-cycle egg that rolls once. (Both were made 20% more plentiful
on 22 Nov 2026: one egg for every 75 studs, and a drop every 30 seconds, before.) The lineup and the mid-cycle drops
only ever roll ordinary rarities, Common to Mythic. A ridden egg rolls on past its fade line until its rider leaves
it. The numbers are in `src/shared/Config/Tuning.luau`; the rules are in `src/server/Logic/RunwaySim.luau`.

**Secret and rarer eggs.** Secret and Eternal eggs (and Divine ones, once they exist) never come from the ordinary
odds. They have two rolls of
their own, in every zone that has an egg of that rarity (Secrets: Snow, Jungle, Ocean, Volcano, Prehistoric;
Eternals: Jungle, Volcano, Prehistoric):

- **At sunrise**, each zone has a set chance of one in its lineup: 15% for a Secret, 5% for an Eternal, 1.5% for a
  Divine. One that comes up takes the place of an ordinary lineup egg and laps all day. Each rarity is rolled on its
  own, so one morning can bring both.
- **By day**, every 10 seconds while the runway is open (27 rolls a day, stopping when the closing warning starts),
  every such zone has a tiny chance of dropping one at its start, which rolls once. There is no limit, so two zones
  can drop one on the same roll. The chance is worked out from how often one should drop somewhere on the runway at
  normal luck: a Secret every 2.5 cycles, an Eternal every 10, a Divine every 37.5. That is shared out between the
  zones that have one: about 1 in 340 a roll for each Secret zone, 1 in 810 for each Eternal zone.

Every one of them gets the on-screen alert ("Secret spawned in Snow!") and sparkle. **Server luck** (x2 or x4)
multiplies both chances in full for Secrets and Eternals; for Divines it counts for half its extra, so x2 luck
counts as x1.5 and x4 as x2.5. (These daytime targets come on top of the sunrise chances.) On average, on the whole
runway:

| | Normal luck | x2 luck | x4 luck |
|---|---|---|---|
| Secret | 1.15 a cycle (one every ~4 min) | 2.3 a cycle | 4.6 a cycle |
| Eternal | 0.25 a cycle (one every ~20 min) | 0.5 a cycle | 1 a cycle |
| Divine (if one zone has it) | 0.04 a cycle (one every ~2 hours) | 0.06 a cycle (~80 min) | 0.1 a cycle (~48 min) |

A test (`tests/specs/shared.spec.luau`, "EggSpec rare eggs") makes sure that even the strongest luck the game sells
keeps each rare rarity rarer than the one before it at normal luck. The numbers are `RARE_EGGS` and
`RARE_ROLL_INTERVAL` in `src/shared/Config/Tuning.luau`; the chances are worked out in `src/shared/EggSpec.luau`.

**Flickering before an egg goes.** A riderless egg flickers for its last 2.5 seconds before it reaches its fade line,
and every riderless egg does the same for the last 2.5 seconds before the runway closes, so players can see it is
about to vanish: it blinks out and back 3 times a second at first, faster and faster up to 9. Getting on it stops
the flicker. Each device works out when from the shared clock (where the egg is, and `Shared/CycleClock`), so
nothing is sent; only eggs within 500 studs of the camera flicker (further off they just fade). The rule is
`EggMotion.flickerOut`, the numbers `EGG_FLICKER_*` in `Tuning.luau`, the drawing in `EggController`.

**Obstacles.** Each zone has its own obstacles in rows across the runway, laid out from a fixed seed so every
server and player gets the same runway (`src/shared/Obstacles.luau`; kinds, sizes and mixes in
`src/shared/Config/Obstacles.luau`). Every row leaves a gap wide enough for the biggest egg. No obstacle kills
anyone. What happens to the rider of an egg that hits one (the egg is always knocked aside, clear of the row):

| Zone | Bump (10% of the egg's stamina) | Crash (20%, and the egg slows for 1.2 s) | Slow (12%, and the egg slows for 2 s) |
| --- | --- | --- | --- |
| Forest | fallen logs, stumps, bushes, toadstools | boulders, trees, giant stumps, rock outcrops | |
| Desert | cacti, tumbleweeds, skulls | sandstone rocks, buttes, sand geysers* | |
| Snow | snowdrifts, snowmen | pines, ice boulders, walls of ice blocks | |
| Jungle | giant leaves | bamboo thickets, jungle trees, temple ruins, giant flytraps* | mud pits |
| Ocean | coral, barrels | sea rocks, shipwrecks, giant clams* | |
| Volcano | obsidian spikes | basalt columns, smoking rocks, obsidian crags | lava pools, lava vents* |
| Prehistoric | giant ferns, dinosaur skulls | giant ribcages, mossy boulders, giant stumps, rock outcrops | tar pits |

\* These go off now and then: a few seconds of warning (puffing smoke or sand, or a trembling shell or jaw), then a
burst or a snap. They are harmless in between. A slowed egg rolls at 40% of its speed (`Shared/EggMotion` works it
out from the clock, so every device draws it in the same place). The numbers are `Tuning.HIT_EFFECTS`.

An egg nobody is riding steers round every obstacle on its own, along a path worked out the same way on the server
and on every device. A ridden egg goes where its rider steers. The rider's device spots a hit at once and reports
it; the server checks the report, and also catches hits on its own when an egg is well inside an obstacle.

### Riding animation

Everyone riding an egg runs on top of it as it rolls under them, and so does everyone rolling on their
[training stick](#the-training-stick). Every player sees it, and R15 and R6 characters both work.

- **Running:** quick steps on the spot, leaning forwards, arms pumping, bobbing up between steps. The feet are
  quicker on faster eggs (2.4 strides a second on a Common egg, the slowest, up to 3.2 on an Eternal one, the
  fastest) and the strides longer.
- **On the training stick:** the same run, at a steady pace, and flat out during a 2x boost. A plank or a girder
  rocks its rider up and down as it turns.
- **Landing** on an egg: a quick squash, then straight into the run.
- **Steering:** they lean into the turn and look where they are going, with the outside arm out for balance.
- **Bumps:** they rock with the egg, arms thrown out, and run on.
- **Running out of stamina:** in the last 3 seconds before it runs out they hunch over, wobble more and more and
  windmill their arms. Other players see this too: the server keeps the time each rider's stamina will run out on
  their Player (the `StaminaRunsOutAt` attribute).
- **Claimed:** one fist punched up high, pumping, for the rest of the ride.
- **Thrown off** (out of stamina): arms and legs flailing as they tumble through the air, until they get their
  balance back.

The poses are worked out in `src/shared/RiderPose.luau` (pure math, tested outside Studio). On each device,
`src/client/Controllers/RiderAnimationController.luau` sets them on every rider's joints every frame, blending in and
out so nothing snaps. Characters come with one of two kinds of joint, and both work:

- **AnimationConstraint** (Roblox's avatar joint upgrade, the default for new experiences): the pose is set on each
  joint's `Transform` in `RunService.PreSimulation`, after Roblox's own animations have set theirs, as Roblox's
  documentation says to.
- **Motor6D** (older characters): Roblox's animations set every joint's `Transform` each frame, so the pose goes into
  each joint's `C0` instead, just before the frame is drawn, cancelling out whatever those animations are doing; every
  `C0` is put back when the ride is over.

Riders stand on the egg (`EggController`), as high above it as they would stand above the ground.

To watch it without opening Studio:

```bash
lune run tools/rider-preview
```

Then open `tools/out/rider-preview.html` in a browser. It shows a rider in every situation above, on an egg or a
training stick, on an R15 or R6 character, from behind (as in the game), the side or the front, in slow motion if you
like.

**The look** (`src/server/Map/`): `Scenery` builds each zone's checkered ground (blending into the next zone's
colours, each row of tiles centred on the runway where it is), tall stepped cliffs that players cannot climb, built
in short segments that follow the bends, with valleys beyond the gaps (in the Ocean, a railed boardwalk over a reef
with islets and a lighthouse), the zone's plants and rocks on the banks, distant hills, mesas, mountains or
volcanoes, and the gate.
`ObstacleModels` builds each obstacle, in the same blocky style as the eggs and pets, sized to the footprint the
rules use. The client adds the dust behind rolling eggs (`EggController`), animates the obstacles that go off
(`ObstacleController`), and runs the day and night (`DayNightController`).

To look at the map without opening Studio:

```bash
lune run tools/map-preview
```

Then open `tools/out/map-preview.html` in a browser: buttons along the top jump to each zone, drag to look round. Each
plot's training stick shows a different tier (plot 1 the first, plot 8 the last), some with a player rolling on it.

To look at the on-screen UI without opening Studio:

```bash
lune run tools/ui-preview trails
```

Then open `tools/out/ui-preview.html`. The scenes are `hud`, `trails`, `trails-end` (the panel scrolled to the last
trails), `sell`, `shop` (opening on the packs), `eggs` (the Eggs panel), `secret` (the shiny lines along the top
when Secret and Eternal eggs spawn), `revive` (the revive offer after a missed leap), `stick` (the training stick's
upgrade panel), `training` (rolling on the stick, with a 2x boost and a bubble) and `welcome` (the Welcome Back
popup with offline earnings). It runs the game's own client scripts and draws their GUI objects in HTML, and the models in 3D previews as
flat-shaded drawings: a close sketch, not Roblox's renderer (fonts and emoji are the browser's).

## Egg models

Eggs are blocky, voxel-style models built from parts in code, so they need no uploaded meshes. Each zone has 8 eggs,
listed in `src/shared/Config/Zones.luau` with their rarity (a zone can have two eggs of the same rarity). A drop
picks a rarity with the zone's odds, then one of the zone's eggs of that rarity. Every egg has its own design in
`src/shared/EggModels/Designs.luau`:

- **Common**: plain, the zone's colour and one simple mark.
- **Uncommon, Rare**: a zone pattern with a hint of the pets inside (an acorn, a turtle shell, a knitted sweater).
- **Epic and up**: the egg looks like its pet: ears, horns, tusks, fins and markings, like the Great Shark's fin,
  gills and teeth or the Lava Golem's glowing cracks and boulder shoulders.
- **Legendary and up** glow in their rarity colour; **Mythic and up** also give off particles.

Designs are drawn standing up on a voxel grid (layers 1-16 from the round bottom to the point; x and z from -6 to 5).
On the runway the egg lies on its side and rolls. A design marked `shelved` is out of the game for now (the Frost
Dragon and Magma Dragon eggs, and the Jungle candidates that were not picked, among others); put it back in a zone's
list to bring it back.

In the game, the admin panel's Eggs tab drops any egg, or all 8 of a zone's eggs one after another, and the Model
Showroom stands every egg on end. To see every egg in 3D without opening Studio:

```bash
lune run tools/egg-gallery
```

Then open `tools/out/egg-gallery.html` in a browser.

## Pet models

Pets are built the same blocky way, one design per pet. Each egg in `Config/Zones.luau` names the pet that hatches
from it. Every pet has its model:

- Forest: Squirrel, Bunny, Hedgehog, Fox, Owl, Bear, Moss Stag, Treant
- Desert: Fennec Fox, Armadillo, Horned Lizard, Camel, Giant Scorpion, Pharaoh Jackal, Sphinx, Golden Scarab (the
  Horned Lizard took the Meerkat's place and swapped rarities with the Fennec Fox: the Fennec egg is the Desert's
  Common egg, its ears painted on as Commons are plain, and the Sandy egg an Uncommon one that hatches the Horned
  Lizard. It is drawn in the new style, below, and
  has no older look; the Meerkat is shelved. Saves from before are brought up to date when they load
  (`Hatchery.migrate`): Meerkats become Horned Lizards, in the collection too, and saved Sandy and Fennec eggs and the
  pets from them take their new rarities)
- Snow: Snow Hare, Arctic Fox, Reindeer, Frost Wolf, Sabertooth Cat, Aurora Owl, Woolly Mammoth, Yeti
- Jungle: Poison Dart Frog, Giant Leafcutter Ant, Giant Centipede, Hercules Beetle, Titan Anaconda, Mantis Empress,
  Vine Hydra, Jade Temple Guardian (two Eternals)
- Ocean: Sea Turtle, Dolphin, Manta Ray, Great Shark, Narwhal, Hippocampus, Kraken, Leviathan
- Volcano: Obsidian Goat, Cinder Boar, Volcano Tortoise, Fire Salamander, Chimera, Lava Golem, Cerberus, Lava Dragon
- Prehistoric: Velociraptor, Pteranodon, Triceratops, Stegosaurus, Brachiosaurus, T-Rex, Mosasaurus, Lunar Dragon

**The showpiece style.** Pets are drawn to look like the big showpiece pets of Roblox simulator games: part-built
voxel models with real proportions, light baked into their colours (lighter tops, darker undersides), crisp angled
claws, fangs, horns, quills and tufts of fur, and, the rarer they are, more that glows. Each zone has its own file
beside `Designs.luau`: `PetModels/Forest.luau`, `PetModels/Desert.luau`, `PetModels/Snow.luau`,
`PetModels/Jungle.luau`, `PetModels/Ocean.luau`, `PetModels/Volcano.luau` and `PetModels/Prehistoric.luau`:

| Rarity | Size (a player is 5 studs) | What glows |
| --- | --- | --- |
| Common, Uncommon | About a player's height | Nothing: natural animals with glossy eyes |
| Rare | Taller than a player (the Owl, 9 studs; the Camel, 10) | A first touch: the Owl's eyes, the Camel's harness jewels |
| Epic | Twice a player's height, long (the Bear, 14 studs long; the Giant Scorpion, 16; the Pteranodon's wings, 27 across) | Eyes and markings: the Bear's claw-mark runes and mushrooms, the Scorpion's eyes and venom, the Velociraptor's crest and sickle claws |
| Legendary | Three times (the Moss Stag, 17 studs to its antler tips; the Pharaoh Jackal, 13; the Stegosaurus, 19 to the tips of its plates) | Eyes, markings and tips, a light, fireflies or sparkles, and an aura swirling at its feet: the Triceratops's eye-spotted frill, the Stegosaurus's plates rimmed in light |
| Mythic | Three to five times (the Treant, 26 studs; the Sphinx, 18; the Woolly Mammoth, 17; the Brachiosaurus, 30) | All of that, more of it: the Treant's cracks and heart, the Sphinx's cracks, inscription and ankh, the Scarab's blazing sun disc, the Aurora Owl's aurora feathers, the Brachiosaurus's rows of lights and the glowing mushrooms in the moss on its back |
| Secret | Five to eight times, colossal (the Yeti, 24 studs; the Kraken, 33 tall and 39 across; the Leviathan, 41 tall and 87 long; Cerberus, 32 tall; the T-Rex, 33 tall and 64 long; the Mantis Empress, 32 tall) | The most of all: the Yeti's crystal clusters; the Kraken's glowing veins, suckers and eyes under a gold crown with glowing gems, its writhing tentacles; the Leviathan's huge fanged maw, glowing portholes, glass fins and lure; Cerberus's three fire-maned heads; the T-Rex's glowing amber stripes and amber crystals, its jaws open on a glowing throat |
| Eternal | Colossal (the Lava Dragon, 34 tall with wings spanning 65; the Lunar Dragon, 37 tall with wings spanning 67; the Mosasaurus, 83 long; the Vine Hydra, 36 tall; the Jade Temple Guardian, 45 to the tips of its plumes) | The Lava Dragon's lava glowing between obsidian scales, burning wings with glowing veins, fire in its jaws; the Lunar Dragon's starry scales and wings, glowing mane, crescent moon round its head and blue moonfire; the Mosasaurus's violet lights of the deep |

The game's Lighting has a `BloomEffect` (named `Bloom`, set up by `MapService`), so Neon throws a soft halo the way
it does round the showpiece pets of other games. Only light brighter than sunlit ground blooms. To try the game
without it, delete `Lighting.Bloom` in Studio, or remove it from `MapService`.

Every pet is rideable: a design sets where the rider sits (`pet:seat`), and the mount lifts the rider to it at any
size. Pets bigger than about 10 studs are built from coarser cells (a design's `U`), so they keep their detail with
fewer, larger blocks and build quickly: no Forest pet takes more than a second to build or has more than about 1,000
blocks, and none in the game more than about 1,400. The size a pet hatches at (Tiny to Titanic) is not decided yet;
the models are built to be scaled.

The drawing tools are in `src/shared/PetModels/Kit.luau`, shared by every design. `newSculpt` models each limb cell
by cell out of rounded shapes (`ellipsoid`, and `rod` for tapering tubes such as necks, tails and tentacles, with
`curl` for a spiral at the end), colours it by rules (`coat` for patterns like stripes, belly plates and lava seams,
told which way the clay faces at each cell, so a pale belly ends cleanly, `patches` for soft patches of moss or
grizzled fur, `cracks` for the seams between plates (lava glowing between plates of rock), `nearPath` for the pale
fringe of a tail, `trace` for lines, and `bake` for the light from above), and packs it into as few blocks as it can.
`surface` lists the cells on its outside with the way each faces, for setting quills, tufts of fur and moss over it.
`crystal` and `crystalCluster` grow faceted shards of ice (or any gem), glowing at their points if a design asks.
Thin details leave the grid altogether and are built from parts at any angle (`blade`, `taper` for points, `egg` for
balls and eyes, `triangle` for a flat sheet such as a wing membrane or leaf, and `feather` for a banded feather),
placed in the design's own units with `inUnits`, so horns, claws, fangs, wings, fins and eyes stay crisp however big
a pet is shown. Some carry Roblox `Fire` too: the Lava Dragon's flames, the Lunar Dragon's blue moonfire, the
Chimera's breath, the Volcano Tortoise's crater and the Fire Salamander's tail. (The Eternal Phoenix, built wholly
from angled parts, is shelved for now, its design kept.) `PetRig` builds the angled parts as turned parts,
`WedgePart`s, parts with a sphere `SpecialMesh`, and small welded parts holding each `Fire`.

**New looks, to compare.** Every pet in the game has a second design in a newer style, kept beside the old one so the
two can be compared before either is chosen (`PetModels/NewLooks/`, one file a zone, each design named after its pet
with `New` on the end, such as `LavaGolemNew`, and the helpers they share in `NewLooks/Common.luau`). No egg hatches
them; each names the pet it is a new look for (`newLookOf`), which gives it that pet's zone and rarity, and it keeps
that pet's skeleton so it moves the same way, except the Lunar Dragon's, which is a different kind of dragon altogether.
How much detail each has grows with its rarity: the commonest stay light (a player may own many), and the Secret and
Eternal pets and the Treant are the grandest. Instead of sculpted voxels they are built the way the
big glowing showpieces of other Roblox games are, from chunky blocks turned to follow curves, with the toolkit in
`PetModels/Segmented.luau`: `chain` runs a neck, body or tail as a chain of blocks through a list of points, each block
with a lighter cap on top, a pale belly plate underneath, glowing bands leaning forward like ribs, a glowing fin and
side spikes; `seg`, `block`, `wedge`, `spike`, `plate`, `ball` and `horn` draw in a `frame` that can be moved, turned
and grown, so a head is modelled straight, then tilted and sized into place; `plated` builds a limb of hewn rock over a
glowing core that shows through the cracks; and `boulder` and `pillar` tile an egg shape or a tapering rod with slabs of
rock round a glowing core, each slab tipped, sized and nudged a little so the glowing gaps between them wander like a
web of cracks, some slabs cracked across, and a `pick` function colouring each slab (or leaving it out, for a hollow).
`NewLooks/Common.luau` adds what the creatures share: fur as tapering strands (`tuft`, and along a chain `mane` and
hanging `fringe`), `leaf`, `flower` and masses of `foliage`, layered `flame`s, eyes (`eye`, big with a glint, and
`glare`, narrow and glowing, for anything menacing), an `ankh`, `branch`es, horns and tusks wound round a `spiral`,
dangling vines (`tendril`), pairs of legs (`legPair`, with or without a shin limb) and jointed insect legs
(`insectLeg`), and patterns laid along a chain's blocks (`stripes` like a tiger's, `cracks` of light, `crystals`,
`spines` and `scutes`). Each new look has features of its own, so it is not just a plainer copy of the style. A few
differ from their old pet on purpose: the Fire Salamander's is twice as big, and the Leafcutter Ant's (its leaf gone)
and the Brachiosaurus's are drawn bigger; `petModels.spec` lists these. The Horned Lizard, which replaced the Meerkat
(too small for the game), is drawn in this style from the start, so it has no new look of its own. The new looks of the
latest rounds:

- **Forest**: a Squirrel with an acorn and a huge curling tail tipped with a glowing leaf; a Bunny with a crown of
  little flowers; a plump Hedgehog under rows of banded, cream-tipped quills laid like shingles, with a pointed cream
  face, an acorn and an oak leaf; a Fox with black socks, a white-tipped brush and a glowing leaf on its brow; a plump
  barred Owl with huge glowing eyes; and a Bear built after the old one, its grizzled hump and mane, its head held low
  and snarling, small amber eyes under a scowling brow, moss and glowing mushrooms on its back, glowing claw-mark runes
  on its shoulders and long pale claws.
- **Desert**: the Horned Lizard (the Meerkat's replacement, hatched in the game as it is), wide and low enough to
  ride, with a crown of horns, spiny brows and a fringe of spikes down its flanks; an Armadillo banded in dark rings
  with a glowing gem on its brow; a big-eared Fennec Fox in a gold collar; a Camel with a lapis saddle blanket, tassels
  and a gold bridle; a menacing Giant Scorpion in amber and bronze with a sting glowing turquoise; and a grand Golden
  Scarab inlaid with lapis, wings of gold, lapis and turquoise feathers spread wide, holding up a blazing sun disc.
- **Snow**: a Snow Hare with frost glowing at its ear tips and whiskers; an Arctic Fox with a gem of ice on its brow; a
  Reindeer with frost-tipped antlers and a red-and-gold harness of bells; and an Aurora Owl whose feathers fade into the
  glowing colours of the aurora, a crest of stars on its brow.
- **Jungle**: a glossy blue Poison Dart Frog spotted in black (some spots glowing), with bulging eyes, a wide mouth
  and round toe pads; a Leafcutter Ant with jagged mandibles and no leaf; a Giant Centipede whose every plate is clearly
  its own (red in two tones, a dark band and joint behind each, a gold stripe, turquoise spots, yellow and orange legs);
  a Hercules Beetle with its great horns and a spotted olive-gold shell; a coiled Titan Anaconda ringed in black with
  glowing gold spots, moss and ferns, its thick neck tapering evenly through its coils to its tail; and a grand orchid
  Mantis Empress in pink and white trimmed in gold, a gown of great petals, raptorial arms spiked in gold.
- **Ocean**: a Sea Turtle with a closed shell carrying coral, a starfish and a pearl; a Dolphin with a glowing stripe; a
  Manta Ray patterned in glowing chevrons; a scarred Great Shark with a long tapering snout and a gaping mouth of teeth
  under it; a Narwhal with a tusk wound in light; a Hippocampus with a mane of glowing fins and a curling fish's tail; a
  grand Kraken with one great glowing eye, a towering banded mantle and eight tentacles (one hung with an anchor); and a
  grand Leviathan rearing its dragon's head high, ribbon fins all along its back.
- **Volcano**: an Obsidian Goat split by lava, with a coat and mane of obsidian shards, a crystal crest, a lava blaze
  and lava-ringed horns; a Cinder Boar with a crest of fire and lava-tipped tusks; a Volcano Tortoise whose shell is a
  volcano, lava running down from its burning crater; and a Fire Salamander, twice as big, spotted in glowing orange
  down its back and flanks, with flames down its back and glowing glands behind its eyes.
- **Prehistoric**: a feathered Velociraptor striped in glowing amber with glowing sickle claws; a Pteranodon with
  amber-veined wings and a crest edged in light; a Triceratops with a spiked frill bearing glowing eye-spots; a
  Stegosaurus with plates all along its back and tail, glowing at their edges; and a Brachiosaurus half as big again,
  with amber crystals up its neck, the whole neck swaying with its head.

The earlier rounds' new looks:

- **Moss Stag**: warm brown segments, a moss mane and beard, a glowing vine with leaves down each flank, and great
  antlers hung with moss and tipped with glowing leaves.
- **Treant** (built grand): a walking oak of bark plates split by green light, a glowing heart in its chest, a scowling
  face, a crown of leaves in blossom on branches with glowing sap knots, mossy shoulders trailing vines and flowers,
  twig fingers, and legs flaring into roots over the ground.
- **Pharaoh Jackal**: sleek black with a blue sheen, a stepped collar of gold, lapis and turquoise, tall ears cuffed in
  gold, a golden cobra at its brow, gold-lined glowing eyes, and glowing ankhs on its flanks.
- **Sphinx**: dark weathered sandstone with turquoise light through the cracks, the striped headdress and beard of a
  pharaoh, a cobra with its hood flared and eyes alight, a calm, stern face (level eyes, a straight brow, a closed
  mouth), great wings of gold, lapis and turquoise raised up and back, a glowing ankh and inscriptions.
- **Frost Wolf**: a pale coat under a slate saddle, a thick mane, a dark mask round glowing eyes with frost markings, a
  snarl, ice crystals and ice claws, and a great bushy tail.
- **Sabertooth Cat**: front-heavy, navy-striped silver-blue, long flat sabres frosted at the tips, a rune on its brow,
  ice-crystal armour, and claws of ice.
- **Woolly Mammoth**: long hanging wool capped with snow, a domed head, a curling trunk, huge tusks banded with
  glowing frost runes, and ice crystals on its back.
- **Yeti** (grand, made menacing): hunched, its head thrust low and forward, a rounded barrel of a body under a
  shaggy coat of white fur hanging in rows, icicles at its hem, a navy chest following its curve, a scarred navy face
  scowling over narrow icy eyes, a face like a great ape's (a heavy brow under a fringe of fur, high cheekbones, a broad
  flat nose, a snarling muzzle with two fangs above and two below and ice glowing in its throat, short tusks and a
  white beard), ram's horns tipped with ice, ice cuffs on its forearms, and great hands hanging near the ground the way
  real ones hang, palms turned in towards its legs, knuckles along the outside, a thumb in front and four thick
  fingers curling in under them, each claw of ice hooking down.
- **Vine Hydra** (grand, loosened up): a bulb of bark wrapped in spiralling vines with leaves, seed pods and orchids,
  vines trailing from it, giant leaves round its foot, a crown of huge red petals that a rider sits in, three flytrap
  heads glowing red inside on long necks that wind like vines, leaves and dangling tendrils on them, each head tilted
  its own way, the middle neck belonging to its head so the whole neck sways, root legs, and a tail ending in a bud.
- **Jade Temple Guardian** (grand, bulky): a hulking jade idol hunched forward, its head resting on a gold collar
  between huge spiked shoulders, a calm, strong face (level jade eyes under a straight heavy brow, a closed mouth), a
  gold sun disc between broad chest plates, obsidian spikes on its back, shoulders and knees, fists and feet of carved
  stone with no claws, a stepped headdress fanned with feathers, gold ear spools, vines and orchids.
- **Chimera**: a tawny lion with a mane of living fire and jaws open on flames, a black goat's head with spiral horns
  and violet eyes rising from its haunches, and a rearing serpent for a tail.
- **Lava Golem**: the old golem's shape and face (none) in slabs of basalt with lava through every crack.
- **Cerberus** (grand): three hounds' heads, each wreathed in fire, glaring and fanged, with spiked iron collars
  trailing broken chain, on a charcoal body split by lava, with obsidian spines, molten claws and a tail of fire.
- **Lava Dragon** (made menacing): dark crimson split by lava, a fire mane, volcanoes on its hips, a long cruel head
  with narrow glaring eyes under spiked brows, a nose horn, a curling horn crown, jaws gaping on white-hot fangs, spikes
  down its jaw, and deeply scalloped wings.
- **T-Rex** (made menacing): near-black with glowing orange tiger stripes, fiery amber crystals, a skull carried low and
  crested with dark horns, narrow red eyes under horned brows, three claw scars, jaws gaping on great teeth, and a stiff
  tail ending in a crystal.
- **Mosasaurus** (grand): a deep sea-blue sea monster swimming through the air, violet chevrons and lines of light down
  it with glowing spots, a ridge of spines glowing at their points, a long crocodile skull agape on rows of teeth, great
  paddles edged in light, and a tail bending down into a tall glowing fin.
- **Lunar Dragon** (grand, a new kind of dragon): no wings and no hind legs, a serpent of the night sky (the `Serpent`
  skeleton, swimming through the air) coiling in waves, starry midnight scales, a silver mane all along it, violet
  ribbon fins, moonstone crystals, crescent-moon horns, long glowing whiskers, a crescent moon rising behind its head,
  two clawed arms each holding a glowing moon pearl, and a crescent blade of moonlight on its tail.

Spawn them in Studio from the admin panel (Pets tab, **New looks**), or see them on the preview page with
`lune run tools/pet-preview --new-looks` (then open `tools/out/pet-preview.html`).

`PetRig` has always placed the older designs' angled parts spun half a turn about their own up. Blocks and balls look
the same either way, but wedges come out back to front in the game (wing webs show as jagged shards, claws and teeth
slope the wrong way), though the preview pages draw them as designed. The new looks set `trueWedges`, so their wedges
are placed exactly as drawn; the older pets were left as they are so they keep the look they have in the game.

Rare pets give off light and particles (`pet:light`, `pet:particles`: sparkles, embers, bubbles, snow, or fireflies
that blink as they drift), and the rarest an aura (`pet:aura`): wisps of light winding up from a ring round their
feet, a soft glow pooled under them and sparks thrown up, built by `ModelEffects.addAura` on a flat invisible disc
welded to the pet's root.

To see a zone's pets without opening Studio, on a grassy stage beside a player, with their glow, flames and auras:

```bash
lune run tools/pet-preview 1
```

Then open `tools/out/pet-preview.html` in a browser (leave out the zone number for every pet). Add
`--mutation=Rainbow` (or `Gold`, `Diamond`) to see every pet in that mutation's colours.

Each pet is made of limbs (Body, Head, legs, wings, tail...) on one of a few shared skeletons: four legs, low and
four-legged, strider (four legs that bend: each leg's shin hangs from its upper leg at the knee, or behind at the
hock, so a hoof or paw folds up as it steps: the Moss Stag, Bear, Camel, Pharaoh Jackal, Sphinx, Reindeer, Woolly
Mammoth, Triceratops, Stegosaurus and Brachiosaurus), beast (a strider with a jaw hanging from its head, to snarl and
roar: the Frost Wolf, Sabertooth Cat and Chimera), three-headed (a beast whose two side heads, each with its neck,
hang from the body and move on their own: Cerberus), winged, dragon (four legs that bend at the knee and a pair of
wings), two legs, giant (two legs and two arms that bend at the knee and elbow: the Yeti, Treant and Lava Golem),
theropod (two legs, small arms and a tail: the raptor), tyrant (a theropod with knees and a jaw, for the T-Rex), six
legs, swimmer (fins and a tail; these float: a design drawn up off the ground is moved down onto it and floats that
much higher), eight tentacles, serpent (a chain of coils), or snake (a neck and head, and behind them a chain of eight
lengths on the ground, each hanging from the one before, drawn coiled so it can uncoil: the Titan Anaconda).
`Shared/PetRig` builds the Roblox model: every limb turns on a `Motor6D` at its joint, so pets that share a skeleton
can share their animations. A limb drawn with `limbPair` and a parent on the left (a left shin hanging from the left
leg) hangs its mirror image from the right one.

How pets move is in `src/shared/PetAnimations.luau`: for each skeleton, a few moves (Idle, Walk, Stomp, Hop, Crawl,
Swim, Slither, and Roar for theropods, tyrants and beasts), each a set of waves that turn or shift its limbs. Winged
pets (the owls and the Pteranodon) and dragons (the Lava and Lunar Dragons) also **Fly** (up off the ground, tipped
forward, wings beating in long strokes, legs tucked back) and **Hover** (flying on the spot, upright, rising with each
beat). A winged design says how far its wings turn out to be spread (`wingSpread`), so owls that fold their wings at
their sides open them to fly. The Leviathan swims with a wave rolling down its coils to the tail fan, from side to
side and up and down, rising off the ground and riding up and down with each stroke while its fins row; the Kraken
hauls itself along, the four tentacles on the ground reaching forward and dragging back in diagonal pairs while the
four raised ones lash and curl and its body heaves with each pull. The Titan Anaconda rests coiled, a slow ripple
running round its coils; when it moves it uncoils into an S trailing straight back from its reared neck, and a wave
runs down the S from the neck to the tail, so the curves flow backwards along its body the way a real snake pushes
itself along, its head held steady, looking ahead. Moves are layered so pets look alive rather than mechanical: a
limb's motion is usually several waves at speeds that never quite line up (a standing pet breathes, shifts its weight,
and looks round with a slow turn, a quicker glance, a nod and a tilt), what hangs off a limb follows it a little late
(a head steadies itself against the body's bob, a tail swings after it, a forearm bends as its arm swings forward),
steps and hops are eased in and out with no jerk where a foot leaves the ground or lands, and wings beat with a
quicker downstroke than recovery and twist through each stroke. The same moves drive the gallery (pick one with the
buttons under a pet) and the game: `PetAnimationController` on the client plays them on rigged pets by setting each
joint's `Motor6D.Transform`. A pet plays its `Move` attribute, or by default hovers if it can fly and walks (or swims,
crawls or slithers) on the spot if not. Each pet starts at its own point in its moves, so a pen of pets never moves in
lockstep, and when its move changes (a pen pet stopping to rest, a mount setting off) it eases from where it was into
the new one over 0.4 seconds (`PetAnimations.blend`) instead of snapping; a snake takes 1.2 seconds, so you see it
uncoil as it sets off and coil back up as it stops (`PetAnimations.blendTime`).

In the game, the admin panel's Pets tab stands any pet, or all of a zone's pets, in front of you, and the Model
Showroom has them all. They move as they would in the game; set a pet's `Move` attribute in the Properties window
(for example to `Fly`) to see its other moves.

To work on the models by hand in Studio, export them as model files:

```bash
lune run tools/export-models
```

This writes `tools/out/RollAnEgg-Pets.rbxm` and `tools/out/RollAnEgg-Eggs.rbxm`: every pet and every egg, built by
the game's own code (`PetRig`, `EggRig`), in a folder per zone, standing in rows on the ground (swimmers float). In
Studio, right-click Workspace in the Explorer, choose **Insert > Import Roblox Model**, and pick a file (older
Studios call it **Insert from File...**; or drag the file into the viewport). The pets come rigged, with a `Motor6D` per limb; they move when the game plays their animations.
Keep the folder names (`Roll an Egg Pets`, `Roll an Egg Eggs`): that is how the game finds them to move them into the
Model Showroom (see above).

## Project layout

```
default.project.json   How the folders below map into the Roblox place (read by Rojo)
docs/REQUEST.md        The agreed game design
src/shared/            ReplicatedStorage.Shared: config and math used by both server and client
  Config/                Zones, rarities, tuning numbers. Change game balance here.
src/server/            ServerScriptService.Server
  Config/                Server-only settings: who the admins are
  Logic/                 The rules of the game, with no Roblox objects, so they can be tested outside Studio
  Map/                   Builds the look of the map: zone scenery, obstacle models, the players' plots and each
                         level's pen (PenModels), the hub's stations and the cliffs round it
  Services/              Connect the rules to players, saved data, the map, and remotes; events, teleports,
                         the Model Showroom, and the admin panel's commands
src/client/            StarterPlayerScripts.Client
  Controllers/           Egg drawing, riding and the riders' running animation (eggs and training sticks), HUD
                         updates, the shop and settings, pet animation, admin flight, the admin panel
  Ui/                    The Fusion HUD; the Eggs and Pets panels; the Shop, Settings and hub station panels
                         (Theme and Widgets hold the shared look); and the admin panel
tests/                 Automated tests (see below)
tools/                 egg-gallery.luau: a web page that shows every egg and pet model in 3D;
                       pet-preview.luau: a web page that stands a zone's pets on a Roblox-like stage;
                       map-preview.luau: a web page that shows the map in 3D;
                       ui-preview.luau: a web page that sketches the HUD and its panels;
                       rider-preview.luau: a web page that shows riders running on a rolling egg or training stick;
                       export-models.luau: every pet and egg as Studio model files (.rbxm)
vendor/                Fusion and ProfileStore, copied in unchanged (see vendor/README.md)
```

How the pieces talk to each other:

- **Eggs are not parts on the server.** The server sends "an egg appeared / was mounted / was left / is gone", and
  every device draws the eggs itself from the shared server clock (`Shared/EggMotion`). Eggs stay smooth and use
  almost no network traffic.
- **The server decides everything that matters**: whether a mount counts, stamina, claims, what gets saved.
  Clients only ask and steer. Every remote is listed in `Shared/Net`.

## Tests

```bash
lune run tests/run
```

The whole run takes about 13 minutes, mostly the smoke tests. To run only some spec files, name them (any part of
the file name):

```bash
lune run tests/run shared offline
```

There are two kinds:

- **Rule tests** check the game's rules and numbers directly (config, egg movement, the runway cycle, riding,
  stamina, cracking, the banks, the endless last zone, closures, shop prices, settings, luck boosts, the training
  stick's reps, bubbles, upgrades and rider's pose, packs, revives, offline earnings, and the leaderboards' rankings
  and where they stand), and that every
  egg and pet model exists, is unique and has nothing floating loose, and that every egg stays within its part
  budget. Pets have none. Every level of pen is built and checked against its part budget, the gate and the egg
  ground (`pens.spec`). Pets are also checked for the limbs their skeleton needs, and for differently coloured
  blocks sharing a face (which flicker in Roblox).
- **Smoke tests** build the place with Rojo and run the real server and client scripts against a stand-in for
  Roblox Studio (`tests/studio.luau`). They catch misspelled properties and wiring mistakes. Purchases are tested
  by calling the game's own ProcessReceipt with made-up receipts. Each test's worlds are closed when it ends (their
  scripts stop and their maps are destroyed), so the whole run stays within a few gigabytes of memory.

The tests cannot check anything that needs the real engine: physics, animation, input, how things look and feel.
Those need a play test in Studio.

Code style and lint:

```bash
stylua src tests
```

```bash
selene src tests
```
