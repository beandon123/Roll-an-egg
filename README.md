# Roll an Egg

A Roblox game: eggs roll down a long shared runway, players jump on and ride them to claim them, then hatch them
into pets back at their plot. The full design is in [docs/REQUEST.md](docs/REQUEST.md).

## What works so far

The first playable slice: **the runway, riding, hatching and pens**, plus **the shop, settings and admin panel**.

- The map: the hub, raised 6 studs above the runway with START ZONE painted along its front edge, then a short
  ramp down onto a level runway that winds through seven
  zones (Forest, Desert, Snow, Jungle, Ocean, Volcano, Prehistoric) like a canyon, each longer and wider than the one
  before (800 studs long and 140 wide in the Forest, then 2,000 long in the Desert, up to 3,000 by 500 in the
  Prehistoric zone). Every zone is
  built in the chunky studded style of the owner's references: studded ground checkered in two colours, blocky
  cliffs checkered the same way that change shape every few dozen studs, the zone's plants and rocks, and distant
  hills. Coming into a zone, its name pops up on screen instead of a sign (see the HUD below). Each has a look of its own: frozen ponds and ice crystals in the Snow, vines
  strung across the Jungle, the Ocean under the sea behind a wall of water, glowing cracks in the Volcano, giant
  dinosaurs in the Prehistoric zone (see [Each zone's look](#each-zones-look)). The cliffs down both sides are broken
  by fairly large gaps that drop away into a deep chasm, with nothing across them: fall in and you die. About a third
  of them are very wide
  (180 to 300 studs, the rest 40 to 80), at least one on each side of every zone.
- The runway never ends. The last zone repeats seamlessly past the end (ground, banks and obstacles), and
  riders are quietly carried back one repeat at a time, so nobody ever reaches an end or sees one.
- The hub's stations, in the plaza between the plots: the **Trails** stall (nine trails that stream behind you and
  multiply your Max Stamina), the **Sell** stall (pick pets out of your pen and eggs on cards and sell them together),
  and the **fuse machine** (three of the same pet in, an egg that hatches a size bigger out). The Sell and Fuse panels
  copy the owner's references (29 Nov 2026). The hub is a bright field of studded grass checkered in two
  greens, with sandy pens, ringed by terraced cliffs of pale checkered stone and grass, in the bright, saturated look
  of the owner's references. See [Hub stations](#hub-stations) and [The hub's look](#the-hubs-look).
- Three leaderboard boards in a row beside the start zone, built like arcade halls of fame with chasing marquee
  lights: **Top Stamina**, **Top Collectors** (different pets found, each mutation counting) and **Top Earners**
  (dollars a second), each ranking every server's best, with your own score and place on a strip under it. See
  [Leaderboards](#leaderboards).
- The **Index** (the collection book, from the Index tab on the left): every pet, page by zone and one for the Titan
  Egg, a silhouette until found; each pet found and each page completed pays dollars and Max Stamina to claim. See
  [The Index](#the-index).
- Day and night: each runway cycle is one day. It is broad daylight the moment it begins; when the runway closes,
  night falls in a second (moonlit, not dark) and a big white wall rises across the mouth of the runway, showing a
  moon in the clouds and the seconds until day ("7s"). It is solid, so nobody sets off while the runway is closed.
  After 10 seconds the wall is gone and it is day again at once.
- At the start of each day every zone rolls a lineup of eggs that appear on the
  ground at the start of their zone and roll down the runway lap after lap; now and then an extra egg drops
  mid-cycle. There is always an egg at the start of every zone to jump on: one leaves it at least every 4 seconds,
  and the first zone's start always has one or two eggs on it (decided 4 Dec 2026).
  Secret and Eternal eggs have rolls of their own: at sunrise each zone has a 15% chance of a Secret and a 5%
  chance of an Eternal in its lineup, and every 10 seconds by day a tiny chance of dropping one (see
  [The runway](#the-runway)).
  Rarity sets their speed (44 studs a second for a Common egg up to 88 for an Eternal one; walking is 32) and
  stamina requirement. Every egg also weighs something, from 100 kg to 49,999,999 kg: its weight sets its size
  (half a player across up to about 7 players tall, rarer eggs a bit bigger on top) and scales its stamina
  requirement within its zone's range, and
  the pet that hatches from it keeps it (see [Weights](#weights)). Rolling eggs kick up a thick cloud themed for the
  zone they roll through, as big as the egg (see [Egg clouds](#egg-clouds)). An egg about to disappear flickers for its last
  few seconds first: at the end of its lap, and as the runway closes.
- When a Secret or Eternal egg spawns, every player sees a line of shiny white text along the top of the screen for
  5 seconds ("Secret spawned in Volcano!"), each new one beneath any still up, and hears a sparkle (a lineup
  egg on its first lap of the day only). Other eggs spawn quietly.
- Zone-themed obstacles on the runway, small and big (giant stumps, rock outcrops, buttes, ice crystals, heaps
  of purple rocks, sea rocks, shipwrecks and anchors, lava cones, giant rocks). In the first three zones they are kept
  small enough to dodge, with at least half the runway open past every row; the big and colossal ones start in the
  Jungle. Eggs nobody is riding roll straight through them, as if they were not there, knocking nothing (decided 2 Dec
  2026); riders have to steer clear themselves. Running into one, on an egg or on a pet, costs stamina and slows you
  down for a moment, and the obstacle shakes, sinks into the ground in a puff of dust and is gone for everyone for 30
  seconds. Climbing onto an egg halfway through an obstacle costs nothing: the obstacle it is in does not count for
  that ride (the next one does). Obstacles are solid to nobody, so a pet never climbs onto one or gets thrown into the
  air. No obstacle or wall kills anyone; falling off the edge at a gap does. Ridden eggs of 5 million kg and
  up **trample** obstacles: they go straight through, knocking them flat, for free. A pet tramples the obstacles
  around its size or smaller the same way (bigger pets trample more), but never a giant tree.
- Every zone has 8 eggs, each with its own blocky model built from parts (see below).
- Blocky pet models for all 56 zone pets, rigged with joints so they can be animated and ridden (see below),
  all drawn in the chunky showpiece style (blocks turned to follow curves, glowing Neon, auras, with bloom in the
  lighting).
- Players never walk on the runway. Stepping past the START ZONE onto it, or jumping off an egg, launches a long, floaty
  leap: over 5 seconds in the air, with 7.5 to land on an egg (decided 4 Dec 2026). It carries you down the runway a
  little faster (10 studs a second) than the fastest egg of the zone that your pet keeps up with, so you gain on it and
  every slower egg (the zone's slowest egg with no pet); off a faster egg, at that egg's speed. Steer left or right to
  move across the runway without slowing down, or back to slow down so the eggs behind catch up; let go and you carry
  straight on. Come close to any egg (except the one you just left) and it pulls you on (decided 5 Dec 2026). Touching the
  runway first, or running out of time, kills you (back to your plot). Except on a pet: a pet carries you onto the
  runway and down it, always running forward while you steer it (at the hub you ride it freely), and jumping off it
  there launches the same leap.
- Out on the runway a **green stamina ring** floats beside you, filling clockwise with the stamina you have left, the
  amount on a green disk in its middle; it turns yellow, then red, as you run low (decided 4 Dec 2026).
- **Revives**: if you have one when you miss your leap (or fall off the edge), you are held where you fell and asked "Use a revive and
  carry on?" for 6 seconds. **REVIVE** puts you back in the air just above the nearest egg, with a fresh leap;
  **No thanks**, or letting the time run out, sends you back to your plot as usual. Revives are bought in the shop
  (and come in its packs) and kept until used (`src/server/Logic/Revives.luau`; the numbers are `REVIVE_*` in
  `Config/Tuning`).
- On an egg: it always rolls forward, the way it faces, and you steer to turn it, right round if you like (decided
  4 Dec 2026); stay on until the claim meter fills. Steering into a bank bounces the egg back off it, turned away,
  which costs some stamina; steering into the edge at a gap sends the egg over it, and you with it.
- **Falling off the edge** (decided 25 Nov 2026): the gaps in the banks have no railing. Ride your egg over the edge
  there, run your pet off it, or leap or get thrown off past it, and you fall into the chasm and die ("Fell off the
  edge!"), unless you use a revive, which puts you back over the runway.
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
- Claimed eggs go into your Roblox inventory (the hotbar at the bottom of the screen) and the **Inventory** (the Bag
  tile on the right). Eggs share a hotbar tool only when exactly the same (kind, mutation and weight), such as
  "Acorn Egg (1.2K kg) x3". Hold one (it stands upright in your hand, as big as its weight makes it) and click (or
  tap) a spot in your pen to put it down: it grows there on a timer, faster while the runway is closed, then waits,
  ready, until you open it (the **Open** prompt at the egg, or the **Eggs** tab on the right, which lists the eggs in
  your pen). Then it hatches where it lies: it rocks, cracks twice, bursts, and the pet springs
  out, sometimes as a Gold, Diamond or Rainbow mutation. **Grow All** and **Skip** finish growing eggs for Robux, and a
  growing egg can be skipped at the egg itself too (its green **SKIP** button, or the Skip Growth prompt).
- The **Inventory** (the Bag tile, top of the right edge) has three tabs: **Eggs** (one card a stack, with **HOLD**),
  **Pets** (put one in your pen or take it out, or ride it) and **Items** (zone saddles, trails, revives and Lucky
  Wheel spins, with **EQUIP**).
- The **Pets** tab lists every pet you have, each with a 3D picture, its tags (rarity, mutation, size) and what it
  earns. **Equip** / **Unequip** puts pets in your pen or takes them out, or **Equip Best**. Pets in the pen roam it
  and earn dollars every second. Tap a pet to ride it; sell pets at the Sell stall.
- The green button at the front of your pen buys a bigger pen: room for more eggs at once and more pets. Every
  level is a new kind of pen, each grander than the last, from a plain wooden Starter Pen to a Golden Palace (see
  [A bigger pen](#a-bigger-pen)). Each upgrade, of the pen or the training stick, puts on a show: the new one rises
  out of the ground with light, sparkles and fireworks, and a big "PEN UPGRADED!" card pops up (see
  [Upgrade shows](#upgrade-shows)).
- Ride any of your pets round the hub and down the runway: it carries you faster than the eggs of its rarity roll
  (much faster for Mythic, Secret and Eternal pets), but costs stamina while you ride, more for rarer and heavier
  pets, and bucks you off when your stamina runs out.
- Each player gets one of 8 plots when they join, and respawns there. Everything is
  saved (ProfileStore); older saves are brought up to date as they load (eggs and pets saved before the Jungle
  went in as zone 4 move one zone along, and deleted eggs and pets become what their zone gives at that rarity
  now). See [Eggs, pens and pets](#eggs-pens-and-pets).
- A **training stick** in front of every pen: a roller over a trough of water. Step up and roll on it (birling) for
  as long as you like: every quarter of a second adds Max Stamina for good, with a "+1" floating over your head, and
  "2x" bubbles pop up to tap for a burst of double stamina. Eight tiers, from a twig to a rainbow crystal, bought with
  dollars or Robux. See [The training stick](#the-training-stick).
- The HUD: a small orange **Plot** button at the top in the middle, with a little house on it, that takes you to your
  own plot from anywhere (see [Walking](#walking)); Shop, Index and Settings tabs on the left edge; at the bottom left, the wallet, slim rows of big numbers
  on dark bands: from the top, the **stamina quick-buy** (a rainbow banner with a lightning bolt naming the multiplier
  the next Double Your Stamina step reaches, "x2 Stamina", then "x4 Stamina" once x2 is bought, up to "x1024 Stamina",
  with "ONLY <Robux> 3" under it: one tap buys that step, the same as the shop's Buy button; gone once stamina is
  doubled all the way), Max Stamina and dollars (with what your pen earns a second; their green "+" buttons open the
  shop at that section), and at the bottom the **Friend Boost** ("Friend Boost: 20%": each Roblox friend in your
  server adds +10% to what your pen earns, up to +50%; its green "+" opens Roblox's own invite window,
  `Services/FriendService`, `Logic/Friends`, numbers in `Tuning.FRIEND_BOOST_*`; offline earnings leave it out). (The
  count of eggs held was taken out of the wallet on 2 Dec 2026 at the owner's request.) The
  Eggs, Pets and Ride tabs on the right edge (the left tabs are wide bars, lime, sky blue and purple, outlined in
  near-black with a lattice of fine light diamonds across them, each with its picture and its name in big white
  letters; the right tabs are square tan wooden tiles with dark braces crossing them like a crate and a picture in
  the middle, only the Ride tile also naming itself; the pictures, a shopping bag, an open book, a gear, an egg in a
  nest, a coral paw print and a saddle, sway gently; `Ui/IconButton`, pictures drawn from frames in
  `Ui/HudIcons`), the day and night clock at the bottom right (a moon and
  "in 3m 20s" until night by day, a sun and the time until sunrise by night) with the server events' timer above it
  (see [Server events](#server-events)), a timer while a server luck boost runs, the stamina and claim meters (bottom
  centre), a "Land on an egg!" countdown while leaping, and the shiny white lines along the top when Secret and rarer
  eggs spawn. There is no runway timer across the top: a short message says when the runway is about to close, and
  when it closes.
- **The zone pop-up** (`Ui/ZoneBanner`, `Controllers/ZoneController`): coming into a zone, on foot, on an egg or on a
  pet, its name in gold-to-orange letters with its emoji ("Volcano 🌋") on a dark band with fine lines along its
  edges, and under it "Recommended: ⚡ 140K Stamina", what its easiest eggs need (`Zones.recommendedStamina`), the
  amount in sky blue. It slides in, stays 4.5 seconds and fades; coming back into a zone within 20 seconds of its
  pop-up shows nothing again. It replaced the arches with signs over each zone's start, which are shelved
  (`Zones.GATES`; set it to true to build them again).
- The Shop, Index, Settings and station panels open in the middle over a dimmed backdrop. One closes on its close
  button, on its own tab, or on a click outside it; a click anywhere on the panel itself never closes it (the
  backdrop, `Hud.luau`, lets through clicks that land on an open panel).
- Every panel and button shares one glossy look (`src/client/Ui/Theme.luau` and `Widgets.luau`): a thick white rim,
  a white-to-lavender title band, a deep indigo body, cards in dark gradients with bright edges, chunky white
  lettering outlined in navy, section headings with a thin line, and a purple main button on a darker lip.
- **Shop** ("Coop Shop"): two **packs** at the top (see [Packs](#packs)), the limited-time **Titan Egg** (titans
  only, 1, 3, 10 or 50 at a time, each titan's chance on its card; see [The Titan Egg](#the-titan-egg)), the next tier of the training stick and
  the next pen level, each for Robux or dollars (the same upgrades as the stick's sign and the pen's green button),
  x2 / x4 server luck for 15 minutes (rarer eggs for everyone), Max Stamina packs, Double Your Stamina (each purchase
  doubles Max Stamina, from x2 up to x1024; 3, 9 and 27 Robux for the first three, then 54, 99, 139, 199, 279, 329
  and 499 for the last),
  revives (+1, +5, +15), dollar packs, and two game passes: x2 Dollars (every pet
  in your pen earns double) and x2 Speed (walk twice as fast, 30 Robux; see [Walking](#walking)). Robux purchases are granted exactly once, and only reported to Roblox once saved.
- **Settings**: Music / Effects / Nature volume, show others' pets / your pets, hatching in the pen (**Hatch Animation**),
  reduce camera shake, vibration, and
  **Performance Mode** (on at first on phones and tablets, off on computers; see [Performance](#performance)).
  Saved to the player's account.
- The game is kept light enough for phones: each device draws only the eggs inside the fog, zones unload behind you,
  only big parts cast shadows, and the sun moves in small steps (see [Performance](#performance)).
- **Server events** (see [Server events](#server-events)): the **Titanic Egg** and **Magma Rain** take turns every 30
  minutes, with a countdown on screen, a warning a minute before and a big splash as each begins. A giant Titanic egg
  lands in a random zone and tramples whoever is in its way; Magma Rain darkens the sky and drops meteors that knock
  riders off and can turn eggs into magma eggs (they hatch Molten).
- **Offline earnings**: every time you log in, a **Welcome Back!** popup shows what your pets earned while you were
  gone (only your first hour away counts; a new player or an empty pen sees nothing), with a treasure chest heaped
  with cash and the amount in big gold letters. **Claim!** takes it; **Claim x3** (49 Robux) takes three times as
  much; the red close button takes it at x1. Anything not claimed is paid when you leave, so it is never lost. The rules are in
  `src/server/Logic/Offline.luau`, the popup in `src/client/Ui/WelcomeBack.luau`.
- **The tutorial** for brand-new players (see [The tutorial](#the-tutorial)): they start on the START ZONE with
  nothing in sight but a starter egg of their own (no other eggs or players until they catch it), short lines in a
  small bubble show them how to jump and ride, then they plant it, grow it and hatch their first pet. About two
  minutes, and Skip ends it at any time.
- **Daily rewards, playtime gifts and the Lucky Wheel** (see
  [Daily rewards, gifts and the Lucky Wheel](#daily-rewards-gifts-and-the-lucky-wheel)): three coloured tiles in the
  top right corner. A reward a day on a 7-day loop, a gift every 5 minutes of play up to an hour, and a free spin of the
  wheel a day, with boosts to money, training, hatching and luck, cash, revives, spins and the egg of a wheel-only
  Eternal pet, the Obsidian Drake (a magma egg now and then during Magma Rain). Robux buys more spins, or the gifts
  sooner.
- An admin panel for testing (see below), and a Model Showroom far from the hub where every pet and egg stands on
  display.

The eggs, pets, runway, plots, hub stations and the cliffs round the hub have their real look; the UI uses emoji
for most icons (the Eggs, Growing and Pets tabs have pictures drawn from frames). Not built yet: duels, other upgrades,
teleport pads, and all sound apart from the Secret egg alert. The pet and comfort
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
  folder to start `rojo serve`, and keep its window open while you work. Rojo 7.7.1 sometimes crashes ("NotFound" in
  `change_processor.rs`, a Rojo bug); the window then starts it again by itself, and you press **Connect** again.
  Turning on **Sync Reminder** in the Rojo plugin's settings makes Studio offer to connect whenever you open a place
  you have synced before.

Saving works in Studio only if the place is published and *Game Settings > Security > Enable Studio Access to API
Services* is on. Otherwise the game still runs and simply does not save.

### Controls

| Action | Keyboard | Phone / tablet | Gamepad |
| --- | --- | --- | --- |
| Land on an egg | Steer onto it while leaping | Thumbstick | Left stick |
| Steer (turn your egg or pet the way you push; in a leap, move across the runway, or back to slow down) | W A S D | Thumbstick | Left stick |
| Leap off an egg | Jump | Jump button | A |
| Put an egg down | Pick it in the hotbar (1-9), or **HOLD** in the Inventory, or **Put one down** in the Eggs tab, then click a spot in your pen | Tap it in the hotbar (or HOLD in the Inventory), then tap a spot in your pen | Pick it, aim at the spot, R2 |
| Eggs and pets | Click the **Eggs** / **Pets** tabs on the right | Tap them | Select them |
| Ride your pet | **Ride** on its card, then the **RIDE** button | Tap them | Select them |
| Get off your pet | Jump | Jump button | A |
| Go to your plot | Click **Plot** at the top of the screen | Tap it | Select it |
| Buy a bigger pen | Walk up to the green button by your gate, hold E | Hold its prompt | Hold X |
| Roll on your training stick | Walk up to it, E | Tap its prompt | X |
| Tap a "2x" bubble | Click it | Tap it | Select it |
| Get off the training stick | Jump, or **STOP** | Jump button, or **STOP** | A |
| Upgrade the training stick | E at the sign beside it, or the shop | Tap the sign's prompt | X |

### Walking

Everyone walks at **32 studs a second** on foot (decided 4 Dec 2026; Roblox's own is 16), and at 64 with the **x2
Speed** game pass (30 Robux, in the shop's Passes). The rule is `src/server/Logic/WalkSpeed.luau`, the numbers
`Tuning.WALK_SPEED` and `Tuning.SPEED_PASS_MULTIPLIER`. `WalkSpeedService` sets it on the server for every new
character (and `StarterPlayer.CharacterWalkSpeed`, so a character starts at it), when a player buys or already owns
the pass, when an admin picks a speed on the admin panel (that pick wins, for testing), and when a player gets off a
pet (a ridden pet's own speed counts while they ride).

The **Plot** button at the top of the screen takes a player to their own plot from anywhere: the spot in the plaza
outside their gate where they respawn, facing into their pen (`TeleportService.ToPlot`, remote `GoToPlot`). It takes
them off any egg they ride first, works at most once a second, and is hidden (and refused) during the tutorial.

### Selling things for Robux

Every price and amount is in `src/shared/Config/Shop.luau`. Each Robux item needs its ID from the Creator
Dashboard (*Monetization > Developer Products* or *Passes*), pasted into its `productId` / `gamePassId`. There is
one developer product per pen level, one per training stick tier, and one per stamina doubling (x1 to x2, x2 to x4
...), because a product's price is fixed. The doublings cost 3, 9, 27, 54, 99, 139, 199, 279, 329 and 499 Robux
(`Shop.DOUBLING_ROBUX`): set each product's price on the dashboard to match. Each pack (`Shop.Packs`) and each revive bundle is a developer product too,
and so is **Claim x3** on the Welcome Back popup (`Shop.OfflineTriple`), which the shop itself never lists.
The reward panels sell five more, listed in `src/shared/Config/Rewards.luau` (`Rewards.Products`): Lucky Wheel spins
(1 for 29 Robux, 5 for 119, 15 for 299) and the playtime gifts sooner (the next one for 19, all of them for 99).

While an ID is `0`, the item cannot be bought in a live game ("This isn't for sale yet"). In Studio, buying it grants
it straight away, so the whole shop can be tried before the products exist. The price shown comes from Roblox once an
ID is set, so changing a price on the dashboard is enough.

### Admin panel

Admins get a red **ADMIN** button at the top right of the screen. In Studio everyone is an admin. In a live game the
experience's owner is (the user who owns it, or the owner of the community that owns it), plus anyone whose user ID
is listed in `src/server/Config/Admins.luau`. The server checks every command, so nobody else can use them.

| Tab | What it does |
| --- | --- |
| Eggs | Pick a zone and a **Weight** (Random, or 100 kg up to 99M kg, or any weight on the slider under them), then **Drop** any of its eggs on the runway or **Give** it to your inventory, at that weight. Eggs drop in front of you (on the runway) or at the start of their zone. Drop a random egg, every egg of the zone, or clear the runway. |
| Pets | Pick a zone, a mutation (Normal, Gold, Diamond, Rainbow, or the packs' Molten) and a **Weight**, then **Spawn** any of the zone's pets next to you or **Give** it to your inventory, in that mutation and at that weight. Stand all of the zone's pets in front of you (the same), or remove the ones you spawned. |
| Me | **Fly** (move to fly where the camera looks; Space or E to rise, Q or Ctrl to sink) at 40 to 320 studs a second. Walk speed. Stamina: Max x5, 10M, refill, and reset (back to 100 plus what you bought in the shop and trained). Dollars: add $1K, $1M or $1B, or reset to 0, and **Welcome back** (the offline earnings popup, as if you had been away an hour; nothing is saved in Studio, so a play test never shows it otherwise). Training stick: a tier down or up, the last tier, or clear the Max Stamina trained on it. What is in your inventory, clearing it, and **Hatch eggs now** (finishes growing every egg in your pen and opens them all). Tutorial: **Restart tutorial** (from the start, whatever you own: the way to see it with an account that already plays) and **Finish tutorial** (as Skip does). Rewards: **New day** (today's daily reward, free spin and gifts again), **+5 min play** (towards the gifts), **+10 spins**, **All boosts x2** (money, training and hatching for 5 minutes), **End boosts**, **Drake egg** and **Magma drake egg** (the wheel's rarest prize, as if won: an Obsidian Drake Egg, or a magma one that hatches Molten). |
| Events | **Start a Titanic Egg** (in a random zone; press again for another, several at once) or **Start Magma Rain** now (both can run together), or stop either. Close the runway now (night falls and the wall rises), or open it now (skipping the rest of a closure). |
| Teleport | The hub, the **Model Showroom**, the end of the last zone, the start of any zone, or any other player. |

Eggs and pets given to you are saved like any others: eggs go into your inventory, ready to place in your pen, and
pets go straight into your pen if there is room.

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
for each **stack** of eggs you hold. Eggs share a stack only when they are exactly the same: the same kind, mutation,
weight, zone and rarity (decided 5 Dec 2026; before, every egg of a kind shared one tool whatever its size or
mutation). Weights are whole kg, so most eggs are a stack of their own. A tool is named for its mutation, the egg, its
weight and how many there are ("Molten Acorn Egg (1.2K kg) x3"; `src/shared/EggStacks.luau`). Holding one puts the
egg in your hand, standing upright (the first version held eggs upside down) and as big as its weight and rarity
make it: half its size in the pen, from a small one for the lightest up to a handful for the heaviest
(`src/shared/EggSizes.luau`; `EggToolService.gripFor` holds it with its bottom in the palm and pushes a big one out
along the arm). The same stacks are the cards on the Inventory's Eggs tab (below), and the **Eggs** tab on the right
shows the eggs in your pen (the Growing Eggs panel, below), whose "Put one down" button takes an egg from the
inventory into your hand. `EggToolService` keeps the tools in step with your saved eggs (they come back when you
respawn); `EggToolController` puts them down.

**The Inventory** (`src/client/Ui/InventoryPanel.luau`; decided 5 Dec 2026: "add an egg/pet/items inventories"). The
Bag tile (a green backpack) at the top of the right edge opens a menu in the middle of the screen, in the reference
style of the Sell stall and the Index, with a golden title bar. Three tabs (**Eggs**, **Pets** with how many of the
100 you hold, **Items**) sit over a grid of dark studded cards, three to a row, and a column on the left shows the
picked card big, with what it is and a button:
- **Eggs**: a card for each stack (its 3D egg, Molten if it is, its rarity, mutation and size, "x2" and its weight),
  the rarest and heaviest first. The column adds its grow time; **HOLD** puts that stack in your hand and shuts the
  menu, so you can click a spot in your pen.
- **Pets**: every pet, the ones in your pen first, then the best earners, with what it earns a second and IN PEN and
  RIDE (your chosen ride) marks. **PUT IN PEN** / **TAKE OUT**, and **RIDE**.
- **Items**: the zone saddles won in the Index (its 3D saddle and boost, **EQUIP** / **TAKE OFF**), the trails bought
  (a ribbon in their colours, **EQUIP**), revives and Lucky Wheel spins, each with how many.
An empty tab says where its things come from. Like the rest of the HUD it only reads what the server sent; its
buttons use the same remotes as the Pets panel, the hotbar, the Index and the Trails stall.

**Hatching** (`src/client/Controllers/HatchAnimationController.luau`; decided 6 Dec 2026: no cutscene, "the egg
shakes, cracks a couple times ... and hatches there in a good animation"). Whether you open an egg at the egg or from
the Eggs tab, it hatches where it lies in your pen, and everyone nearby sees it: it rocks on its straw bed three times,
each harder than the last; the first two crack it, with a puff of shell chips and light in the pet's rarity colour
leaking out of the cracks; it swells, then bursts, its blocks flying apart and bouncing away, with a flash, a ring
along the ground and sparkles (confetti and a pillar of light for Legendary and rarer). The pet springs out, growing as
it spins, and lands where the egg was with its name, rarity and weight over it; then it walks off among your pen's
other pets (or shrinks away into your Pets if it isn't going in the pen). The "hatched!" message waits for it to land.
The camera and your controls are never touched. **Hatch Animation** in Settings (Pets) switches it off (the egg just
bursts), and eggs far from your camera just burst too. When the pen's pets change, the ones already there now stay
where they are instead of all jumping to new spots. The earlier hatch show, a cutscene on a stage of its own
(`HatchShowController`, 5 Dec 2026), is shelved: the client no longer starts it.

**Your pen.** Your plot is one of 8 fenced pens at the hub, four across the back facing the runway and two down
each side of the plaza (`src/shared/Plots.luau` lays them out; `src/server/Services/PlotService.luau` hands them out and builds
them). There is no name board over the gate (the owner had it taken off, 5 Dec 2026): the **Plot** button at the top
of the screen takes you to yours. It is an open, sandy yard: hold an egg and click (or tap) anywhere in it, and the egg goes down right there (or as near
as it can without crowding another one), on a little straw bed with a countdown above it. While you hold an egg, a
see-through egg on a ring shows where it would go: green in your pen, red anywhere else. A new pen grows 2 eggs at
once and holds 10 pets.

**Hatching.** How long an egg takes to grow goes by its rarity, its zone and its weight (the owner's ranges, 4 Dec
2026). Each rarity has a range (`hatchTime` in `src/shared/Config/Rarities.luau`): Common 10-20 seconds, Uncommon 30
seconds to a minute, Rare 1-2 minutes, Epic 3-6, Legendary 7-15, Mythic 15-30, Secret 30 minutes to 2 hours, Eternal
2-6 hours, Divine 8 hours. A typical egg (50,000 kg) from the first zone with an egg of that rarity takes the short end,
one from the last zone with one the long end, and the zones between take longer by the same share each zone along:

| Rarity | Forest | Desert | Snow | Jungle | Ocean | Volcano | Prehistoric |
|---|---|---|---|---|---|---|---|
| Common | 10s | 20s | | | | | |
| Uncommon | 30s | 38s | 48s | 1m | | | |
| Rare | 1m | 1m 09s | 1m 19s | 1m 31s | 1m 44s | 2m | |
| Epic | 3m | 3m 22s | 3m 47s | 4m 15s | 4m 46s | 5m 21s | 6m |
| Legendary | 7m | 7m 57s | 9m 01s | 10m 15s | 11m 38s | 13m 13s | 15m |
| Mythic | 15m | 16m 50s | 18m 54s | 21m 13s | 23m 49s | 26m 44s | 30m |
| Secret | | | 30m | 42m 26s | 1h | 1h 24m | 2h |
| Eternal | | | | 2h | | 4h 09m | 6h |

Then its weight makes it quicker or slower (`Config/Weights.HATCH_TIME`, `Weight.hatchFactor`): half the time at
100 kg, 0.85 times at 10,000 kg, 1.9 times at 1M kg, 3 times at 10M kg, 4.3 times at 50M kg (about the heaviest runway
egg) and 7 times at the heaviest Titanic egg, 99M kg (both decided 4 Dec 2026). So a typical T-Rex egg takes 2 hours, a
100 kg one 1 hour, the heaviest runway one about 8 hours 36 minutes and a 99M kg Titanic one 14 hours, and a
typical Forest Common egg 10 seconds, a 100 kg one 5. The pen's eggs carry their zone (a `Zone`
attribute) so each player's device counts down the same time as the server. The times are worked out from timestamps (`src/shared/HatchMath.luau`), so eggs keep
growing while you are offline. While the runway is closed every egg in the server grows 30 times as fast, and that
extra time is kept when the next cycle starts. A grown egg does not hatch by itself (decided: hatching is manual): it
waits in the pen, its board saying "Ready to open!", until you open it, with the **Open** prompt at the egg (only you
see it, on your own eggs) or the **Open** button in the **Eggs** tab (`Hatchery.open`, the `OpenEgg` remote). At
100 pets (`Tuning.MAX_PETS`, pen and inventory together) a ready egg can't be opened ("You have too many pets"): it
waits until you sell one. When an egg is opened it bursts open. Its pet is Normal, or with luck a
mutation: **Gold** (8%, shiny gold), **Diamond** (4%, bright icy-blue glass) or **Rainbow** (1%, every
colour from a teal tail through blue, purple and red to a green head). Each sparkles, is worth 1.5, 3 or 10 times as
much, and is a little faster to ride (`src/shared/PetVariants.luau` draws them; the odds are in
`Config/Economy`). Silver was removed: any Silver pets already saved turn Gold.
One more mutation never hatches and only comes with the shop's packs: **Molten**, worth 10 times as much and the
fastest to ride. It follows the owner's reference pictures of another game's molten pets: the same pet with its hide
turned jet black, its darker markings and bands glowing hot red, its other details (horns, claws, frills, spikes,
trim, pale patches) glowing orange to gold, and whatever already glowed burning brightest, gold-yellow, with embers
rising off it and its aura turned to fire. Telling hide from markings takes the whole pet, so `PetVariants.plan`
sorts the pet's colours first: the most used ones (three quarters of it) and close shades of them are its hide and
turn black, except broad bands darker than the hide, which glow red; of the rest, darker shades of the hide glow red
and everything else glows orange to gold. A Molten pet gives off no light of its own (a light inside it turned the
black brown); its halo is its glowing parts blooming. **Crystal** (see-through cyan glass, sparkling), the Super
Pack's old mutation, is shelved: nothing gives it any more, the admin panel leaves it out, and a pet that has it is
still drawn that way.

**The Eggs tab** (`src/client/Ui/GrowingPanel.luau`; one tab for eggs since 29 Nov 2026, the Growing Eggs panel),
drawn after the owner's reference, with its colours and
button shapes measured off it: a tan title bar with "Growing Eggs" and a yellow-to-orange **Grow All** button (just
the words, as on the reference; Roblox's purchase box shows the price), over a blue-grey studded body with a row per
egg in your pen. The panel, its title bar and every row have a black edge with a thin blue-grey line inside it. Each
row has a 3D picture of the egg on a burst of light rays fanning out across the left of the row, then either a
square-edged bar filling bright green as it grows, with the time left on it, and a **Skip** button with its own
price, or, once it is ready, a lime **Open** button. Ready eggs come first, then the ones closest to ready; a last
row shows the room left for more eggs, with a **Put one down** button that takes an egg from your Roblox inventory
into your hand (or, with none, says to claim eggs on the runway). The tab's badge counts the eggs ready to open.

**Skip Growth.** Grow All finishes every growing egg and Skip finishes one, so they are ready to open. The price
follows the time left at normal speed (Grow All adds up every growing egg's): Robux = 29 x (hours left)^0.764,
rounded to the nearest price step, every 10 Robux up to 299 and every 50 up to 999 (`Shop.skipGrowthPrice`; 9 for 15
minutes, 29 for an hour, 349 for a day). Each step is a developer product of its own (`Shop.SkipGrowthSteps`, all
`productId = 0` until the owner creates them); in Studio they are free test purchases. The server works the price out
again, remembers which egg was asked for (`ShopService`), and finishes it when the purchase arrives (or every growing
egg, if that one is no longer growing). A growing egg can be skipped at the egg itself too (decided 5 Dec 2026): a
green **SKIP** button with the price under its countdown board, and a **Skip Growth** prompt at the egg (E on a
keyboard), both only for its owner and not during the tutorial (`HatchController`; the prompt is built by
`Map/PlotModels`).

**Pets and dollars.** The **Pets** tab (`src/client/Ui/PetsPanel.luau`), drawn after the owner's reference, with its
colours and button shapes measured off it: a purple-grey studded panel, "5/18 Active" (pets in your pen, out of how
many it holds) and "3 stored" (the rest) at the top, and near-black rows almost edge to edge, the pets in your pen
first and the best earners first. Each row has a 3D picture of the pet facing you (turned a little to the left), its
name, small tags for its rarity, its mutation and its size (none for a Normal size), what it earns a second in big
green figures, a rose-red **Unequip** button (take it out of the pen) or a green **Equip** one, and under the row a
line: a thin strip in the mutation's colours over a thicker one in the rarity's (a rainbow for Eternal). A green
**Equip Best** button hangs from the panel's bottom edge and fills the pen with the ones that earn the most. Nothing
else, exactly like the reference (decided 29 Nov 2026): tap a row to ride that pet (the pet you ride has a white
outline); pets are sold at the Sell stall. Rows are kept while their pet is owned (`Ui/KeyedList`), and the 3D
pictures are built the first time the tab opens, each framed to fill its box (`PetsPanel.fitCamera`). Both tabs'
buttons are the reference's (`PetsPanel.button`, `PetsPanel.STYLES`): a black edge (dark green for Open), a thin line
inside it, a face fading from top to bottom with a faint grid of little squares, a band along the foot, and white
lettering outlined in black over a soft dark halo. Pets in your pen wander round it and earn dollars every second, more
for rarer pets, pets from deeper zones (10 times the zone before) and mutations. Selling pays 150 seconds of the pet's
earnings. Dollars show at the top left, with what your pen earns a second.

**A bigger pen.** The green button at the front of your pen, beside the gate, buys the next size up (the price and
the name of the next pen are over it): the fence moves out 10 studs, and the pen hatches one more egg at once and
holds one more pet, up to 10 eggs and 18 pets at level 9. The numbers are in `src/shared/Config/Economy.luau`.

Every level is its own kind of pen, each grander and more detailed than the last (names in
`src/shared/Config/PenLooks.luau`, built from parts by `src/server/Map/PenModels.luau`; the gate posts are restyled
to match):

| Level | Pen | What it looks like |
| --- | --- | --- |
| 1 | Starter Pen | a sandy yard with a plain wooden fence, like the owner's reference |
| 2 | Farm Pen | a ranch fence of boards on capped posts, hay bales in the back corners, water troughs, cart wheels |
| 3 | Picket Pen | a white picket fence round a border of grass with flowers |
| 4 | Garden Pen | the picket fence inside a hedge, lamp posts, flower boxes, a stepping-stone path from the gate |
| 5 | Stone Paddock | a low wall of mossy stones, pillars with lanterns, a wooden rail, a cobbled edge, potted bushes |
| 6 | Castle Yard | battlements, red banners, torches, a tower with a blue roof and a flag at every corner |
| 7 | Royal Garden | a marble balustrade, gold-capped pillars with red banners, golden urns, a red carpet |
| 8 | Crystal Sanctuary | lavender marble walls grown over with glassy crystals, glowing clusters, sparkling corner crystals |
| 9 | Golden Palace | golden railings, gem-topped pillars, palace towers, a crowned golden arch over the gate, a rainbow trim |

Everything a pen adds stands on or just outside the fence line, or lies flat on the floor, so it never blocks the
gate or the ground where eggs go, and never reaches into the next plot (`tests/specs/pens.spec.luau` checks every
level, as well as a part budget of 900 a pen). The grass behind a pen, where it will grow, is checkered like the
hub's.

**Riding pets.** **Ride** on a pet's card brings it out under you; then the **RIDE** button below the tabs gets you
on it. Jumping gets you off it (decided 23 Nov 2026: there is no Get Off button; while you ride, the RIDE button says
**JUMP TO GET OFF**). Jump off at the hub and the pet walks back to your pen, out of the plaza and in through the gate
(24 studs a second, `PET_HOME_SPEED`), and fades away there.

A ridden pet wears a **saddle** (decided 27 Nov 2026, `PetRig.addSaddle`): a blanket in the colour of its rarity,
trimmed in gold, over its back, and a dark leather seat with a high back and a horn topped with a gold knob, sized for
the rider whatever the pet's size. You sit in it, and you **move with the pet**: each pet's seat is on one of its limbs
(its `seatLimb`: the Body for most, the Kraken's mantle, or as a design says), the saddle is welded to that limb, and
every frame `PetAnimationController` moves and turns your body just as that limb moves, through the joint that holds
your body to your root part (so you bob, rock and rear with its back, and never sink into a big pet that rises under
you). While you move, the pet **runs flat out** (decided 27 Nov 2026: `PetAnimations.runFor`): four-legged pets
gallop, lizards scuttle, hoppers bound, bipeds and titans sprint leaning forward, swimmers swim hard, the Kraken hauls
itself along at full stretch, serpents swim fast, and winged pets and dragons fly low with you on their back. A pet
you leave on the runway runs on the same way. Some pets have a run of their own (decided 28 Nov 2026, after the owner
looked through every pet's run on the `tools/pet-moves` page; a design's `run`): the Brachiosaurus, Woolly Mammoth and
Molten Rhino stomp along in a hurry (HeavyRun: short, quick, heavy steps, feet lifted high, the body heaving onto
each one), the Blaze Stallion and Obsidian Goat truly gallop (GallopRun: hind feet, then front feet, then a gathered
leap, rocking nose up and down, the neck pumping), and the Lunar Dragon flies (FlyRun: a wave rippling up and down its
body from neck to tail as it climbs, dives, swerves and banks). The Leviathan swims harder: its coils sweep from side
to side, more towards the tail, and roll up and down a quarter beat behind, its fins rowing.

A pet carries you 20% faster than an egg of its rarity rolled before the eggs were made 25% faster (24 Nov 2026: that
speed-up was for eggs only), the rarest pets faster again (Mythic pets 50%, Secret 75% and Eternal 100%), but always
at least 10% faster than eggs of its rarity roll now, so every pet outruns them; and each zone's pets 10% faster than
the zone before's of the same rarity. A Forest pet runs 48 studs a second for a Common, 76 for a Legendary, 108 for a
Mythic, 137 for a Secret and 168 for an Eternal, plus a little for mutations; a Desert pet 10% faster, and so on, up
to 298 for a Prehistoric Eternal (walking is 32, or 64 with the x2 Speed pass). The numbers are `PET_EGG_BASE_SPEED`, `PET_SPEED_OVER_EGG`,
`PET_SPEED_BOOST`, `PET_MIN_OVER_EGG` and `PET_ZONE_SPEEDUP` in `src/shared/Config/Economy.luau`
(`PetWorth.mountSpeed`).

Riding costs stamina every second, more for rarer and heavier pets (`PetWorth.rideDrain`, numbers `PET_RIDE_*` in
`Tuning.luau`): 5 a second for a Common of a typical weight (50,000 kg), times 1, 1.5, 2, 3, 4, 6, 8 or 10 from Common
to Eternal, times x0.5 at 100 kg up to x5 at 99 million kg for its weight (see [Weights](#weights)): a typical Common
costs 5 a second (20 seconds at the starting 100 stamina), a typical Eternal 50. The pet's card shows its cost.
When your stamina runs out, the pet bucks you off, and you have to rest until you have at least 2 seconds' riding
again before it will carry you. Your stamina comes back as usual once you are off.

**Pets on the runway.** A pet carries you past the start zone and down the runway, its feet on the ground: no leap,
and touching the runway is fine. Press jump there to leap off it for an egg, at a leap's speed, not the pet's (the red
circle and magnet help you land as usual, but only once you are off: they leave a pet rider alone, even one carried
into the air off the top of an obstacle, who would otherwise be held hovering over the egg, pet and all, too high to
get on it); the pet lets go of you at once and keeps running on down the runway for 2
seconds, following its bends, then slows to a stop as it fades away over 1.5 seconds (`Shared/LeftPet`, the times
`PET_LEFT_RUN` and `PET_LEFT_FADE` in `Tuning.luau`; one left on the runway any other way does the same, and one left
at the hub any way walks home to your pen). If it bucks you off there, you leap for an egg the same way, though with
no stamina left an egg will not carry you far. A pet only comes out off the
runway, so it cannot catch you after a missed leap (revives are for that), and getting on an egg sends it away. Either
way it stays away until you ride it again at the hub. At the end of the endless last zone a pet rider is carried back
one loop like everyone else (`src/server/Services/MountService.luau`, `src/client/Controllers/MountController.luau`
runs and fades left pets, `src/client/Controllers/RideController.luau`; the stamina rules in
`src/server/Logic/RunwaySim.luau`).

**Pets running into obstacles** (decided 26 Nov 2026: obstacles "temporarily should slow anyone and take a hit to the
players stamina that run into them ... regardless whether on an egg or riding a pet"). A pet that runs into an
obstacle slows to 40% of its speed for the obstacle's slow time (0.6 s for a Bump, 1.2 s for a Crash, 2 s for lava, mud
or tar) and costs its rider stamina: the tier's share of 12 seconds of riding that pet (`Tuning.PET_HIT_BASIS`,
proposed), so a Bump costs 1.2 seconds of riding (6 stamina on a Common pet), a Crash 2.4 (12) and a Slow 1.44 (7.2).
If that takes the last of it, the pet bucks you off. The obstacle shakes and sinks away, as it does for an egg (see
Obstacles). The pet hits with its body: 60% of its size each way from its middle, at least 1.5 studs
(`Config/Obstacles` `PET_BODY_*`), turned the way it faces, so a long pet running sideways reaches further across.
Your own device spots the hit at once, reports it, slows the pet and shows what it cost; the server checks the report
against where it sees your pet, catches hits on its own when the pet is well inside one, and takes the stamina
(`RunwaySim.reportPetHit` and `checkPet`, run by `RunwayService`; `RideController` on the device).

The rules are in `src/server/Logic/Hatchery.luau` and `src/shared/PetWorth.luau`, run by
`src/server/Services/InventoryService.luau`.

## Weights

Every egg and pet weighs something (decided 26 Nov 2026), from **100 kg** to **99 million kg**. The numbers are in
`src/shared/Config/Weights.luau` (proposed, to tune in play tests) and worked out by `src/shared/Weight.luau`.

**How eggs are weighed.** Every egg is rolled a weight as it drops on the runway (`RunwayService` gives `RunwaySim` a
weigher); a lineup egg keeps its weight lap after lap. Runway eggs weigh 100 kg to 49,999,999 kg, most of them 10,000
kg to 1 million kg, and very light and very heavy ones are rare. Each weight has a size name:

| Size | Weight | Runway egg | What it means |
| --- | --- | --- | --- |
| Tiny | 100 to 999 kg | 3% | Half a player across; needs half the stamina; its pet earns half |
| Small | 1,000 to 9,999 kg | 17% | |
| Normal | 10,000 to 99,999 kg | 45% | 50,000 kg is typical: an egg needs what it always did, its pet earns what it always did |
| Big | 100,000 to 999,999 kg | 28% | |
| Huge | 1M to 4.99M kg | 5.5% | 1M kg: 11 studs across, x1.4 stamina, its pet earns x2 |
| Giant | 5M to 19.9M kg | 1.2% | An egg this heavy **tramples** obstacles; 5M kg: 17 studs across |
| Colossal | 20M to 49.9M kg | 0.3% | 50M kg: 34 studs across (about 7 players), x2.2 stamina, its pet earns x6 |
| Titanic | 50M to 99M kg | Titanic Egg event only | A Titanic egg, drawn twice as big: 99M kg (the heaviest, decided) 96 studs across, its pet earns x10 |

Within each size, any weight is as likely as any other along the scale of powers of ten. Titanic weights come only
from the Titanic Egg event (`Weight.rollTitanic`, the heaviest the rarest; see [Server events](#server-events)).

**What a weight does.** Everything is a slide on the scale, changing smoothly between the weights in the config:
- **The egg's size**: its radius goes from 1.3 studs at 100 kg (half a player across) through 3.5 for a typical egg
  to 17 at 50 million kg and 24 at 99 million (`EGG_RADIUS`), for a Common egg. Rarer eggs are a bit bigger on top
  (decided 27 Nov 2026; `size` in `Config/Rarities`, proposed): x1.05 Uncommon, x1.1 Rare, x1.15 Epic, x1.2
  Legendary, x1.25 Mythic, x1.3 Secret and x1.4 Eternal, so the weight still matters most (a 10M kg Common is far
  bigger than a 100 kg Eternal). A player leaping at a big egg can get on it from low on its side.
- **The egg's stamina requirement**: its rarity's requirement in its zone (`Config/Zones`) times x0.5 at 100 kg up to
  x2.2 at 50 million kg (`EGG_STAMINA`), but never less than the zone's easiest egg needs, nor more than the next
  zone's easiest egg (in the Prehistoric zone, 1.5 times its hardest). So a giant Forest Mythic never needs more than
  a Desert Common (500). Riding it drains faster to match, and it sells for half its requirement, as before
  (`EggSpec.requirement`, `EggSpec.sellValue`).
- **Trampling**: a ridden egg of 5 million kg or more (`TRAMPLE_KG`) knocks flat every obstacle it rolls into. Its
  rider is never slowed and loses no stamina ("Trampled a boulder!"). Its weight shows in orange on its label. Since
  2 Dec 2026 an egg nobody is riding, however heavy, rolls through obstacles without knocking them
  (`Config/Obstacles` `RIDERLESS_PASS_THROUGH`; false brings back the rule from before, when riderless eggs swerved
  round obstacles and only the heavy ones rolled straight on, knocking them flat, `RunwaySim._trampleObstacles`).
  Pets trample by size instead (below).
- **Pets trample obstacles their size or smaller** (decided 27 Nov 2026: "pets can trample any obstacle that is around
  their size or smaller, any obstacles bigger, would have the normal effect ... the giant trees in prehistoric, would
  not have any pets large enough to trample them"). Size is bulk: the cube root of width x length x height, in studs,
  the same measure the weights size pets by. A pet tramples an obstacle up to 1.2 times its own bulk
  (`PET_TRAMPLE_MARGIN`, "around their size", proposed): knocked flat as usual, but the pet is not slowed and its
  rider loses no stamina ("Trampled a bush!"). Bigger obstacles slow it and cost stamina as usual. Giant trees are
  never trampled (`NEVER_TRAMPLED`), however big the pet: since the biggest pets were made 50% larger (28 Nov 2026),
  the heaviest Lava Dragons, Leviathans and a few others are drawn bulkier than the smallest giant trees (up to 94,
  against 65), so it is the rule that stops them. Each obstacle kind's bulk was measured from its model at many sizes
  (`Config/Obstacles` `BULK`, each within 15%; measure again if a model changes much); a pet's is its root part's
  (`Obstacles.petBulk`, `Obstacles.petTramples`). What a pet of average build tramples, by weight (shares of each zone's
  obstacles, Forest to Prehistoric, measured 27 Nov 2026):

  | Weight | Pet bulk (all pets) | Forest | Desert | Snow | Jungle | Ocean | Volcano | Prehistoric |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | 100 kg | 3-7 studs | 38% | 54% | 0% | 10% | 0% | 10% | 3% |
  | 10,000 kg | 5.5-12 | 57% | 70% | 20% | 40% | 23% | 53% | 40% |
  | 50,000 kg (typical) | 6.5-15 | 57% | 84% | 47% | 52% | 37% | 64% | 53% |
  | 1 million kg | 10-23 | 67% | 87% | 78% | 67% | 72% | 80% | 73% |
  | 20 million kg | 20-44 | 100% | 100% | 100% | 93% | 95% | 95% | 82% |
  | 99 million kg | 48-107 | 100% | 100% | 100% | 100% | 100% | 100% | 91% |

  A typical Fox (about 3 by 7 by 16 studs) tramples bushes, stumps, toadstools, logs and the smallest boulders, but
  not a bigger boulder, an oak, a giant stump or a rock outcrop.
- **The pet keeps its egg's weight** (`Hatchery.place` and `hatch`). It is drawn at that weight's size
  (`PetRig.build(kind, variant, kg)`): a pet of average build (as big as a Reindeer) is drawn about 4 studs bulky at
  100 kg, 14.5 at 50,000 kg, 26 at 1 million, 58 at 50 million and 66 at 99 million kg (`PET_BULK`): one even curve,
  a pet growing about 58% each time its weight is multiplied by ten (decided 28 Nov 2026: the sizes between were "too
  small", so they were scaled up to lead smoothly to the top). Every pet keeps a little of its own build
  (`PET_OWN_BUILD`), so dragons stay bigger than bunnies of the same weight. A Lunar Dragon is about a player tall
  (5 studs, 14 long) at 100 kg, 48 studs long at 50,000 kg, 87 at 1 million, 189 at 50 million and 217 at 99 million
  kg, half as long again as a fully upgraded pen (140 by 84; the owner wanted the biggest pets at least 50% larger
  than the first build's 144). A typical Bunny is 15 studs tall. A pet too big to walk about its pen stands in the
  middle of it.
- **The pet's income**: x0.5 at 100 kg, x1 at 50,000 kg, x2 at 1 million, x6 at 50 million and x10 at 99 million
  (`PET_INCOME`).
- **The pet's riding cost**: x0.5 at 100 kg up to x5 at 99 million (`PET_RIDE_COST`), on top of its rarity's.

**Where you see it.** Each egg on the runway shows its weight between its rarity and its stamina requirement; the
Eggs and Pets tabs, the hatching countdowns in your pen and the "hatched!" message show it too. Eggs hatching in your pen are drawn bigger or smaller with their weight, but never too big for
their straw bed. The **Sell** stall sells the lightest egg of a kind first. Each weight is its own stack in the hotbar
and the Inventory, and a held egg is as big as its weight makes it (`Shared/EggSizes`). Pack pets weigh 1 million kg (`PACK_KG`).

**Older saves.** Eggs and pets saved before weights are each given one when the save loads, rolled like a runway
egg's from their id, so it is the same every time (`Hatchery.migrate`, `Weight.fromSeed`).

**Testing it.** The admin panel's Eggs and Pets tabs have a **Weight** picker (Random, 100 kg, 10K, 1M, 10M, 50M
and 99M kg): eggs dropped and given, and pets given and spawned, get that weight.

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
upgrades puts on a show (see [Upgrade shows](#upgrade-shows)); if you are rolling at the time, you carry on, on top
of the new one.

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

## Upgrade shows

Asked for on 5 Dec 2026 ("make it look excellent"): every time a pen or a training stick is upgraded, however it was
bought (the green button, the stick's sign, the shop, dollars or Robux), the new one puts on a show.

- **A bigger pen.** A flash and a shockwave ring at the gate, a puff of dust, and two glowing sparks race off round
  the fence line, one each way, meeting at the back. The new pen's fence comes up out of the ground behind them, post
  by post, with a little bounce; the sandy floor spreads out to its new size. As the sparks meet: a burst of light,
  sparkles and confetti over the pen, then fireworks from its corners and sides, and a banner over it with the pen's
  name, its level and the room it has.
- **A new stick.** A flash, a shockwave ring and a fountain of water from the trough; a beam of light shoots up and
  the new roller rises out of the water, spinning, its posts coming up beside it, then drops onto its axle with a
  splash and sparkles. A banner over it names the tier, its level and what a roll gives. Someone rolling at the time
  stays on, and the roller rises only a little under them.
- **On the owner's screen**, a big card pops in over everything (even an open shop): "PEN UPGRADED!" or "STICK
  UPGRADED!" in rainbow letters with rays turning behind them, the new pen's or tier's name in its colour, a LEVEL pill
  and what it gives, while confetti tumbles down the screen (3.4 seconds). It takes the place of the purchase's
  one-line message ("Bigger pen! ..."), which is taken down. Other players near enough to see (420 studs) get the show
  in the world and the banner, but no card.
- In Performance Mode there are fewer sparkles, fireworks and confetti. There is no sound yet.

How it is built:

- The server marks each upgrade with the server time it happened: `PenUpgradedAt` on the plot
  (`PlotService`, only for a pen that grows while its owner plays, never the one put up as they arrive) and
  `UpgradedAt` on the stand (`TrainingService`). The server still builds the new pen or stick at once, as before.
- `src/client/Controllers/UpgradeController.luau` watches the marks on every device and starts a show for one that
  changes while it watches and is under 3 seconds old (so joining, or coming back from far away, never replays one).
  It lifts the server's parts down out of sight on this device only and brings them up, solid again only once they
  are back (so nobody is shoved), and puts every part back exactly where the server built it at the end. The roller is
  moved through `TrainingController`, which asks `UpgradeController.RollerShow` how high and how far round it is.
- The timings, the easing, the order the fence comes up in, and the card's words are plain maths in
  `src/shared/UpgradeShow.luau`, tested by `tests/specs/upgradeShow.spec.luau`; the client smoke tests ("Client:
  upgrade shows") play both shows through.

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
- **Sell** ("Sell Pets", built 29 Nov 2026 after the owner's "Sell Dinos" reference): a lime green title bar with a
  paw; pets and eggs on tabs of their own, **Pets (n)** and **Eggs (n)** over the cards (2 Dec 2026; the title says
  "Sell Pets" or "Sell Eggs", and changing tab drops the picks); on the left "Sort By:" **Value** or **Rarity** (the one in use green, with a blue arrow), **Select All** with a
  round tick box, and a note that pets in your pen (and the pet you ride) cannot be sold; on the right a grid of dark
  cards, three to a row, one for each pet out of your pen and each egg you carry: its name in its mutation's colour,
  its rarity, mutation and size in small coloured capitals, its 3D picture, what it earns a second in big green
  figures ("EGG" for an egg), and its price on a dark bar with a bundle of cash. Tap cards to pick them (green outline
  and tick); the bottom bar shows the **Total Value** and **Sell (n)** sells them all at once (remote `SellItems`,
  `Stalls.sellItems`). A pet sells for 150 seconds of what it earns; an egg for half its stamina requirement (a
  typical Forest Common egg $25; heavier eggs sell for more). Eggs already in the pen are not for sale. This is the
  only place pets are sold (the Pets tab has no Sell button, decided 29 Nov 2026).
- **Fuse machine** (built 29 Nov 2026 after the owner's "Fuse Machine" reference): a magenta title bar; "Bring 3
  same Pets to Fuse" over "Fusing gives an egg that hatches a size bigger!"; three dark slots, each "Empty" with a
  green "+" and the size of the pet put in at its foot; dark pipes from the slots to a box with a big "?" (the odds of
  each size and mutation once three are in); and a green button counting "3 Pets Left", then "Fuse!". The "+" opens
  a picker of the pets that can go in: out of the pen, not ridden, and the same kind as any already in (titans cannot:
  they have no egg to come back as). Tapping a full slot takes its pet out. A card beside the machine shows three
  small pets making about one big one, until "OK!". Fusing takes the three pets and puts an egg of their kind in your
  inventory, hatching in the rolled mutation and size (the rules in `src/server/Logic/Fuse.luau`: each pet put in has
  a 1 in 3 chance to pass on its mutation and to set the size, which then grows a step, surely up to Big). The egg
  weighs what the pet that set its size did; when the size grows, a weight within the new size (proposed). Remote
  `FusePets`.

The rules are in `src/server/Logic/Stalls.luau`, `Logic/Fuse.luau` (and `Logic/Stats.luau` for Max Stamina), run by
`src/server/Services/StationService.luau`; the panels are `src/client/Ui/StationPanels.luau`, the Sell and Fuse ones
in the frame of `src/client/Ui/StudPanel.luau` (coloured title bar, studded dark body, square red "X"), with their
cards' 3D pictures from `src/client/Ui/PetPictures.luau` (each built only once its card is on screen, a couple a
frame) and their labels from `src/client/Ui/CardBits.luau`.

## The hub's look

The hub follows the owner's reference screenshots from other games (the idea, in the game's own style):

- **Ground**: Roblox's classic studded plastic in a bright green, checkered in 8-stud squares of two greens lined up
  with the world grid, so the plaza and every plot's grass meet without a seam (`Build.checker` in
  `src/server/Map/Build.luau`, laid by `MapService` for the plaza and `PenModels` behind each pen). The brick path up
  the middle of the plaza is gone. Pens have sandy, studded floors.
- **Cliffs**: pale stone, the blocks checkered in two greys, under thick, bright studded grass
  (`src/server/Map/Cliffs.luau`).
- **Raised, with a ramp** (decided 4 Dec 2026, from the owner's references): the hub stands `Runway.HUB_RISE` (6)
  studs above the runway, flat right to its front edge, its front a low cliff of grass on stone. START ZONE is painted
  along that edge, behind a pale stone kerb, and past it the runway begins with a short ramp down, `Runway.RAMP_LENGTH`
  (20) studs long and as wide as the runway, studded and checkered like the Forest's ground, with stone under it
  (`MapService.buildRamp`, `buildStartZone`). The first zone's eggs appear on it and roll down it. Nobody walks on it:
  it is part of the runway, so stepping onto it on foot launches a leap. Everything standing on the hub (plots, pens,
  stations, leaderboards, the spawn) sits at `Runway.HUB_Y`; `Runway.groundY(x, z)` (the same as `surfaceY(z)`)
  gives the ground's height anywhere: the hub, the ramp or the runway. The owner confirmed the size the same day. (The first ramp,
  earlier the same day, was 10 high and 60 long, cut into the hub, with START ZONE on it; the owner found it too big.)
- **Light**: bright and saturated. `MapService` lets the sky's light fill the shade (`EnvironmentDiffuseScale` 0.6)
  and adds a colour grade (`Lighting.ColorGrade`: a little more saturation and contrast), and keeps the hub's fog
  far enough out that the hub stays crisp (it closes in out on the runway; see [The runway](#the-runway)). The colours and amounts are at the top of `MapService` and `Cliffs`.

The runway's zones have the same studded, checkered look, each in its own colours (see
[Each zone's look](#each-zones-look)).

## Leaderboards

Three boards stand in a row beside the start zone, in front of the first zone's cliff, facing into the hub, so players
see them walking from their plots to the runway (where: `HubLayout.leaderboardSpot`). They stand 25 studs into the hub
(`LEADERBOARD_Z`), clear of the cliff's blocks, which reach about 18 studs into it where the runway's mouth widens
(moved 2 Dec 2026, when the owner saw the cliff cutting through them). Left to right:

| Board | Counts | Colour and emblem |
| --- | --- | --- |
| **Top Stamina** | Max Stamina | gold, a lightning bolt |
| **Top Collectors** | different pets ever had, each mutation counting (a Gold Fox and a Fox are two); selling a pet does not take it off | blue, a paw |
| **Top Earners** | dollars a second from the pen (the number under your dollars) | green, a coin |

Each is built from parts in the game's blocky style, as an arcade hall of fame (restyled 2 Dec 2026, when the owner
asked for the boards to "look much better"; `src/server/Map/LeaderboardModels.luau`): a two-step stone plinth with a
gold edge; a deep cabinet framed by a bezel in the board's colour, with a gem at each corner and marquee bulbs all
round it that chase, two lit and one dim (each device runs the chase); a banded pillar each side with a glowing lamp
on top; and a big blocky egg crest on top with the board's emblem on its front. The screen is drawn like the game's
panels: a glossy title band with an "★ EVERY SERVER ★" tag, column labels, then a card for each of the top 8
players, with their face, display name and @username, and their score; glossy gold, silver and bronze for the top
three, a crown for the first, and dim numbered places where nobody is yet. Under the screen, each player sees their
own line: a YOU badge, their face, "YOUR STAMINA 1.2K", and their place in a pill, "#12" ("#100+" outside the top
100).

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
| Pet | Molten Sabertooth Cat, $6.5K a second | Molten Mantis Empress, $160K a second |
| Dollars | +$250K | +$1M |
| Max Stamina | x8, for good | x16, for good |
| Trail (the pack's "aura"; also sold at the stall) | Molten Trail (x5) | Crystal Trail (x8) |
| Revives | +2 | +3 |
| Server luck | | x2 for 15 minutes |
| "Worth" (crossed out) | 326 Robux (-54%) | 1,245 Robux (-76%) |

Each card shows the pack's pet turning over a burst of rays, a tile for each thing in it, what those things would
cost bought on their own in this shop (dollars at the best dollar pack's rate, the stamina doublings, revives one at
a time, the luck boost; the pet and the trail come on top), and the price. The pet is a pet from the runway in
Molten, the mutation only packs give (see [Eggs, pens and pets](#eggs-pens-and-pets)); it goes into the pen if there
is room. The
Max Stamina boosts of the two packs do not add up: the biggest counts. It multiplies Max Stamina on top of everything
else, training stick reps included. The packs are in `Config/Shop` (`Shop.Packs`), what buying one does in
`src/server/Logic/Packs.luau`, run by `ShopService`.

## The Titan Egg

The Robux egg, holding only titans, sold for a limited time at the top of the shop's **Featured** section (built 29
Nov 2026 after the owner's reference, redesigned the same day: "make the Golem egg and its shop UI 100x better").
It was the Golem Egg, then the Giants Egg (1 Dec 2026), until the owner renamed it the Titan Egg and its golems
titans (2 Dec 2026: "rename the golems to titans, and the egg to the titan egg"). Its name comes from
`GolemEgg.NAME` in `Config/GolemEgg.luau` (and "titan" from `GolemEgg.PET_WORD`), each titan's from its design; the
code still calls it GolemEgg (its config, design, remotes, Index page id and saved data), so nothing saved or bought
changes. Its developer products' names on the Roblox website are set
there, by hand.

**The card** (`src/client/Ui/GolemEggCard.luau`) is a little night scene: a sky from deep indigo to a warm glow, a moon
with its halo, twinkling stars, blocky mountains and ruined pillars on the skyline, rune stones floating in the air.
On the left the egg turns slowly and floats over a stone pedestal with glowing runes, in front of turning golden rays;
tap a titan's tile and the pedestal shows that titan with its name, rarity and chance instead (tap the pedestal to
bring the egg back; tap the Molten tile and it shows the titan that tile shows, Molten, with "MOLTEN 1%"). On the
right "TITAN EGG" in gold with a band of light sweeping across it, a red "★ LIMITED TIME! ★" ribbon with folded ends,
"Ancient titans awaken! Hatch the DIVINE Fortress Titan, 1%", and three facts (6 titans, opens at once, 4 mutations);
a throbbing "NEW!" sticker; the time left on a pill ("⏰ Ends in 19d 23h", red in the last day). Below, on a dark
stone strip, a tile for each titan in its rarity's colour with its name and chance; the Divine Fortress Titan's tile
is biggest, its titan turning as it is, in a frame of shimmering gold, white and rose under "★ DIVINE ★", with
sparkles round it. Beside it, as big, the **Molten tile** (decided 3 Dec 2026; until then the Fortress Titan was
shown Molten, and the owner: "it shouldnt be like that. The molten mutation should have its own square next to the
fortress golem, showing all the titans 1 by 1 with the molten mutation. And it should still remain a 1% chance"):
every titan in turn, Molten and turning, each for 2.5 seconds (`GolemEgg.shownAt`, `SHOWN_EVERY`), its name under it,
in a fiery frame under "★ MOLTEN ★" with embers round it and "1%" (Molten's chance) in the corner. The row of seven
is drawn a little smaller to fit the card (`GolemEggCard.rowScale`, about 0.82). Then four buttons, each with a gift
button beside it:

| Eggs | Robux | |
| --- | --- | --- |
| 50 | 3,150 | struck through from 4,950, "SAVE 36%" |
| 10 | 720 | |
| 3 | 225 | |
| 1 | 90 | |

| Titan | Rarity | Chance |
| --- | --- | --- |
| Coral Titan | Mythic | 45% |
| Treant | Mythic | 27% |
| Mossy Ruins Titan | Secret | 14% |
| Lava Titan | Secret | 8% |
| Clockwork Titan | Eternal | 5% |
| Fortress Titan | **Divine** | 1% |

**Divine** (decided 29 Nov 2026: "rarest golem should be 1%, make a new divine tier for it") is the game's ninth and
rarest rarity, above Eternal: pale radiant gold, drawn shimmering gold, white and rose on the Titan Egg's card and
show. A Divine pet earns 40 a second in the Forest's scale (Eternal 25), runs 2.25 times as fast as its egg speed
(Eternal 2), costs 13 times the base to ride (Eternal 10), and glows brightest. No runway egg is Divine yet: the rare
egg numbers for one wait in `Config/Tuning` (`RARE_EGGS.Divine`). Adding it changed no egg's roll speed (they are
measured up to Eternal, `Rarities.RUNWAY_TOP_ORDER`).

Each titan can also come out in a mutation: Molten 1%, Rainbow 1%, Diamond 4%, Gold 8% (Molten otherwise only comes
in the packs). Bought eggs open at once, without going through the pen: the titans join your pets (into the pen while
it has room) and count in the Index and the Top Collectors board. **The show**: the screen darkens, the Titan Egg
shakes harder and harder in a burst of golden light ("Opening 10 Titan Eggs..."), there is a white flash, and the best
titan stands turning in the light with its name and rarity ("YOU HATCHED · Clockwork Titan · ETERNAL!", Divine in
shimmering gold), the rest in a row under it, the same ones counted together ("x3"), and "AWESOME!" to close it.
Titans earn, sell and ride like the deepest zone's pets of their rarity. An Eternal, Divine or Molten titan is
announced to the whole server. A purchase is refused before Roblox's prompt if you have no room for that many pets
under the 100-pet limit, if Roblox's rules forbid paid random items where you live (`PolicyService`), or once the egg
has left the shop (`GolemEgg.ENDS_AT`, proposed: 20 Dec 2026); a purchase already paid for is always given. The gift
buttons only say "Gifting is coming soon!" for now. Its four products have `productId = 0` until they are made on the
Creator Dashboard (Studio grants them free).

**The egg** (`Designs.GolemEgg`, redrawn 29 Nov 2026): a relic of old temple stone, built of staggered carved blocks
in three weathered tones with dark mortar between them; a band of amber runes round its middle; a crack of molten
gold down its right side; a titan's face (a heavy jutting brow, deep-set eyes of glowing crystal, a carved mouth);
mossy boulder shoulders with glowing runes; a cap of moss with hanging vines and little flowers; a crown of glowing
crystal shards; rubble round its foot. It is drawn at Divine, and being only ever drawn one at a time (never on the
runway) it may use up to 320 blocks (282).

The numbers are in `src/shared/Config/GolemEgg.luau`, opening in `src/server/Logic/GolemEggs.luau`, run by
`ShopService` (remote `GolemEggsOpened`); the card and the show in `src/client/Ui/GolemEggCard.luau`, which
`ShopPanel` and `ShopController` (its clock, moving only while the card is in view in the open shop, or the show is
up) use. The turning pictures are `PetPictures.view` with `Spin` and `Bob`; the Molten tile and the pedestal keep every
titan they have drawn (`Keep`) and show it again at once.

**Shop lag, fixed 4 Dec 2026** (owner: "whenever i open the shop i notice lag, especially on the titan eggs page").
Measured in a Studio play test: about 39 ms a frame with the shop shut, about 117 ms with it open, wherever it was
scrolled. Four causes, all on this card:

- Each of the sky's 14 twinkling stars made a new animated value every frame instead of using one made once, and
  none was ever freed, so every frame the shop was open left 14 more for every later frame to step through: the shop
  got slower the longer it had been open, all session. Fixed in `scenery`; a client smoke test checks that nothing new
  hangs on the card's clock from frame to frame.
- The card's animations ran every frame the shop was open, even scrolled to another section. Now they run only while
  the card is on screen (`GolemEggCard.isLive`, using `PetPictures.onScreen`).
- The Molten tile rebuilt a 300 to 970-part titan every 2.5 seconds (4 to 16 ms each, a stutter every time). It now
  keeps the six it has drawn. Pictures are also built a few milliseconds' worth a frame (`PetPictures` `BUILD_BUDGET`),
  not two at a time, so the first opening spreads its titans out.
- Every time one of the card's 60 or so moving parts read the clock, Fusion checked that the clock lives at least as
  long as the part, by looking through every entry of the scopes both were made in, and the whole HUD is built in one
  scope of thousands of entries: about 11 ms of scripts every frame the card was in view (the script profiler hides
  it; timing the frame's `RenderStepped` handlers shows it). The clock and the card's other state now have a small
  scope of their own, and each part of the card and the show is built in a small one (`Fusion.innerScope`), so each
  check looks through dozens: about 0.7 ms now. Anything else read every frame should be built the same way.

Hiding the card's eight 3D pictures (about 4,700 parts) made no difference to the frame time. After all four, in a
fresh play test: about 8 ms a frame with the shop shut and about 13 ms on the Titan Egg card, steady after 20 seconds.

## The Index

The collection book (built 29 Nov 2026 after the owner's "Dino Index" reference), opened from the blue **Index** tab
on the left, which shows a red count of the rewards waiting. A sky blue title bar with "Pet Index", **CLAIM ALL** and
the square red "X". On the left, a page for each zone (and one for the Titan Egg), one under another, laid out like
the owner's references of 30 Nov 2026: a tall card with the zone's name over a painted picture looking down a path
into the zone (see below), darkening towards its foot, where a dark green box says what completing the page pays
("COMPLETE:", then "$2.82K +138" and a **CLAIM!** button, **FIND ALL** until every pet is found, **CLAIMED!** after);
beside it its pets' square cards, four to a row, each in its rarity's colour criss-crossed with thin dark lines, with
the pet's name over its 3D picture (a dark silhouette and "???" until found, a red "!" in the bottom corner while its
reward waits); and under them a green bar of how many of the page's pets are found ("5/8") with a bundle of cash at
its end. On the right, the picked pet: its picture, name,
rarity, what a typical one earns a second, **MUTATIONS 1/4** (Normal, Gold, Diamond and Rainbow; Molten too for
titans), and its **Rewards** (dollars and Max Stamina) with **CLAIM!**, **CLAIMED!** or **NOT FOUND**. At the bottom
a book and a blue bar: "Unlocked: 5/62".

A pet counts as found once you have had it in any mutation (kept when it is sold). Its reward (proposed): 100 seconds
of what a typical Normal one earns, and a tenth of its egg's stamina requirement added to Max Stamina for good (a
Squirrel $100 and +5). A page pays as much again as all its pets together. Each can be claimed once.

**Zone saddles** (2 Dec 2026): completing a zone's page also gives that zone's saddle (`src/shared/Config/Saddles.luau`,
named on its zone card just over the COMPLETE box, and in the claim message). Each is drawn in its zone's colours in
cloth, with a glowing gem of its own on the horn and on each side (the Volcano's trim glows too), in place of the
plain saddle in the pet's rarity colour (`PetRig.addSaddle`, given the saddle by `MountService`), and each has its
zone's own design and shape (`src/shared/SaddleDesigns.luau`, decided 2 Dec 2026, then made cooler and more
distinct the same day): leafy branches growing up behind like antlers, red toadstools and an acorn for the Forest;
golden wings spread round a glowing sun, tasselled drapes and a gold pyramid for the Desert; a back of clear ice, a
crown of glowing ice shards, fur and icicles for the Snow; a great fan of bright feathers, tiger stripes, palm fronds
and a tiki mask for the Jungle; a scallop shell back, a wave curling away behind it, starfish and a clam holding a
glowing pearl for the Ocean; an obsidian throne with great ram's horns glowing at their tips, lava cracks and drips
and a magma orb in claws for the Volcano; stegosaurus plates glowing amber, tail spikes, ribs, teeth and a
triceratops skull for the Prehistoric. The Snow, Ocean and Volcano replace the leather back with their own
(`ownBack`). A small picture of it (`PetRig.buildSaddle`, drawn by
`Ui/PetPictures` with `Saddle = true`) sits beside its zone card's button. Each has a rarity,
rising zone by zone (Forest Common, Desert Uncommon, Snow Rare, Jungle Epic, Ocean Legendary, Volcano Mythic,
Prehistoric Secret), which sets how much it multiplies Max Stamina (`Saddles.BOOST`: +5% Common up to +40% Secret,
proposed; `Logic/Stats`). You pick the one you ride with: once a zone page is claimed its button says **EQUIP!**, or
**EQUIPPED!** for the one on (tap it again to take it off), and the saddle's name, rarity and boost are written over
the box. Only the one picked counts, and it goes on your pet the next time you call it. A newly won saddle goes on
by itself if it beats the one on. Owned saddles are saved in `Saddles`, the one picked in `SaddleEquipped` (remote
`EquipSaddle`, `IndexService`; rules in `Logic/Index`). The pages and
sums are in `src/shared/Collection.luau` (numbers in `Config/Index.luau`), claiming in `src/server/Logic/Index.luau`,
run by `IndexService` (remotes `GetIndex`, `ClaimIndex`; claimed rewards saved in `IndexClaimed`); the panel is
`src/client/Ui/IndexPanel.luau`, kept up to date by `IndexController`.

The zone pictures were made two ways, painted and 3D, and the owner compared them side by side and kept the paintings
(1 Dec 2026). The 3D views are shelved: `PICTURES = "Views"` in `Config/Index.luau` brings them back for everybody.

**Painted pictures** (what the cards show): one image a page, painted in 2D like the references' art. Each is a view
down a winding path to the zone's landmark, laid out in perspective and fading into the sky's colour with distance,
then painted over in thousands of brush strokes, with glows and sparks on top (the sun, lava, crystals, embers, snow,
bubbles). The Forest, Desert and Volcano run between terraced cliffs to the same landmarks as the 3D views below. Five
were repainted at the owner's request (1 Dec 2026), each a scene of its own:
- **Snow**: an evening on a frozen lake that mirrors pink peaks, the northern lights and a cluster of ice spires;
  icicles hang from the cliffs, and a cabin on the shore has a warm window and smoke from its chimney.
- **Jungle**: a muddy trail through rainforest, between giant buttressed trunks wound with vines, lianas, banana
  plants, monstera and red heliconia, with a macaw, a toucan and blue butterflies, to a temple at the foot of a
  waterfall in the mist.
- **Ocean**: a sandy trail between sunken columns and coral to a shipwreck with a torn sail, a whale gliding
  overhead, jellyfish, a turtle and a school of fish, and a treasure chest and an anchor by the trail.
- **Prehistoric**: a swamp at sunset under a smoking volcano, long-necked dinosaurs wading in it, flying reptiles
  crossing the sun, tree ferns, giant trees and a giant's bones by the trail.
- **Titan Egg**: a stone giant as big as the mountains, sitting among the clouds with its knees up, cradling a
  glowing egg, a crystal heart in its chest; a second giant strides far off, a giant's sword and shield lie by the
  trail, and a tiny traveller in a red cape rolls an egg towards it.

The paintings they replaced are kept in `tools/out/index-paintings-old/` (not in git). `lune run tools/index-paintings`
serves a page at http://localhost:8768 that paints them, shows each as its card will, and saves them into
`paintings/`. They are uploaded to Roblox as images and listed by image id in `Config/Index.luau` (`PAINTINGS`); a
card shows its painting as an `ImageLabel` cropped to the card. To change one, edit its scene in
`tools/index-paintings.html`, save it, upload the PNG again (Studio's image upload fetches it from
http://localhost:8768/paintings/) and put the new id in.

**3D views** (shelved 1 Dec 2026; recomposed 30 Nov 2026 after the owner's references, views looking down a path
into each zone) are built with the map's own pieces (`src/server/Map/IndexScenes.luau`): standing on a winding path
and looking down it, the zone's checkered ground, its trees, plants and rocks beside the path (the same kinds its
banks have), cliffs or reef rising both sides, and far off a landmark under its sky: rolling hills and a blue mountain (Forest),
flat-topped mesas under a blazing sun (Desert), snow-capped peaks beyond snowy pines (Snow), a temple ruin under
shafts of light with vines hanging (Jungle), a rock arch with light streaming down through the water, fish and bubbles
(Ocean), a smoking volcano over a river of lava between cliffs pouring with lava (Volcano), and a canyon of towering
cliffs, monkey puzzles and a dinosaur skull with pale mesas and a volcano beyond (Prehistoric). Everything fades into
the sky's colour with distance, like the haze in a painting. The Titan Egg's page is a titan sanctum: a flagstone path
between glowing rune pillars up to a rune dais where a titan's heart hangs (a great glowing crystal circled by carved
stones) under a gold and rose halo, with rock islands floating in a starry twilight sky (the Fortress Titan stood
there at first; the owner had it taken out, 30 Nov 2026). Only while `PICTURES` is `"Views"`, the server builds them
once at start into `ReplicatedStorage.IndexScenes` (about 3,300 parts in all, 250 to 650 a scene, none of them in the
world), each with its sky, light and shot in attributes (`Eye`, `Target`, `FieldOfView`);
`src/client/Ui/ZonePictures.luau` copies each into its card once it scrolls into sight (two a check), the shot filling
the card above its "COMPLETE:" box and the camera taking in more below, behind the box; a card scrolled out of the
list stops being drawn. A page with no painting would show its 3D view.

## Server events

The **Titanic Egg** (the Titan Egg until 2 Dec 2026, when the owner renamed it: "change the name of the titan egg
event into titanic egg event"; the code still calls it Titan) and **Magma Rain** take turns, one every 30 minutes
(decided 1 Dec 2026): the Titanic Egg on the hour
(cycle 0 of every 12, `Shared/CycleClock`), Magma Rain on the half hour (cycle 6). Each lasts its one runway cycle, from
sunrise until the runway closes (5 minutes). The numbers are in `src/shared/Config/Events.luau`; the rules in
`src/server/Logic/RunwaySim.luau` (tested in `tests/specs/events.spec.luau`); `EventService` runs the schedule and
tells everyone.

**On screen** (`Controllers/EventController`, `Ui/EventBanner`):
- Bottom right, just above the day and night clock and styled like it (restyled 2 Dec 2026 after the owner's
  reference), a timer always counts down to the next event: the event's picture (🥚 or ☄️), its name small in its
  colour ("MAGMA RAIN") and the time big ("in 24m 53s"), on a band tinted the event's colour that fades out to the
  left. While one is on: its name with where the Titanic eggs are ("TITANIC EGG • Snow") and the time it has left ("3m 12s
  left"), on a stronger band.
- A minute before one begins, a line in the shiny announcements at the top ("A TITANIC EGG lands in 60s!").
- As it begins, a big splash across the upper middle of the screen: **TITANIC EGG!** (which egg, how heavy, which zone)
  or **MAGMA RAIN!**; **TITANIC EGG WON!** when someone claims the Titanic egg; a line when one ends.

**The Titanic Egg.** One Titanic egg lands at the start of a zone picked at random (each zone as likely), dropping out of
the sky with a thud of dust and a ring across the ground, and rolls down its zone lap after lap until someone claims
it (that ends the event) or the runway closes. If it cracks or goes over the edge it lands again 5 seconds later.
- Any egg of **50 million kg or more** is a Titanic egg (`Weights.TITANIC_KG`); the event's weighs 50M to 99M kg, the
  heaviest the rarest. It is drawn **twice as big** as a runway egg of its weight (68 to 96 studs across before its
  rarity), never wider than 70% of its zone, labelled **TITANIC**, and readable from far off.
- It is one of its zone's eggs: the zone's usual rarity odds with every rarity above the commonest 1.5x as likely, and
  its Secret and Eternal eggs each half as likely as the rarity before them (`EggSpec.titanOdds`), so rarer is always
  less likely.
- It needs **more stamina than any other egg of its zone**: 1.2x what the hardest egg the zone drops can need for its
  commonest, lightest Titanic egg, up to 1.6x for its rarest, heaviest (`EggSpec.titanRequirement`); it takes twice its
  rarity's claim time and rolls 15% faster than its rarity.
- It **tramples** whoever is in its way: an egg it catches up with (ahead of its middle, touching it, and slower than
  it) is flattened, cracking like an egg whose rider ran out of stamina, and its rider is knocked off ("Trampled by
  the Titanic Egg!"); so is anything under it as it lands. Anyone on a pet it touches is knocked off their pet. An egg
  overtaking it from behind passes through. It tramples obstacles too.
- Getting on is as easy as any other egg: the red circle picks it, and the jump magnet takes hold from any height
  beside it (it stands far taller than a leap reaches) and pulls you up its side onto its top (`JumpAim` `tall`); the
  server allows getting on from low down its side (`RunwayService`). One rider at a time, like any egg (decided; others will be able to duel for it once
  egg duels exist).
- Claimed, it goes into the inventory like any egg, and its pet hatches Titanic. Claiming it ends the event: no other
  Titanic egg lands that cycle.

**Magma Rain.** A volcanic sky and atmosphere everywhere, the hub too, blended in over 3 seconds (made "much cooler"
2 Dec 2026, at the owner's request: the meteors, their landings and the colour of the sky). The sky turns near-black
crimson overhead, glowing ember red towards the horizon, with dark blocky ash clouds drifting across it; the light
dims a little and warms, a thick ember-red haze hangs in the distance, and ash and embers drift down round the camera
(`DayNightController`'s `MAGMA`, `MagmaRainController`). Roblox's own sky can only change colour with the time of
day, and an Atmosphere would switch off the place's fog, so each device hangs a shell of glowing parts round its
camera, out past the fog (`MagmaSky`: a ceiling high above and walls far off): the fog paints the walls its ember red,
and the ceiling fades from dark crimson overhead into it. The sky blue comes back when it ends.
- Meteors fall **on the paths eggs roll** (decided 2 Dec 2026: "have the meteors land randomly on the paths eggs
  travel"): each is aimed at an egg picked at random, landing on its path a little ahead of or behind where it will
  be (up to 16 studs either way along it, 2 across). Three in four are aimed where players can see them: at an egg
  30 to 320 studs in front of a player picked at random (from the start of the runway for someone at the hub). The
  fourth is aimed at any egg on the runway, so the rain falls all down it and magma eggs turn up in other zones too
  (decided 2 Dec 2026, the owner's "middle option"; `anywhere`). A meteor falls for each player about every 2
  seconds, so about three in every 8 seconds land in front of each player. With nobody about, or no egg in front of
  them, any egg on the runway will do, and with no egg on the runway none falls (`RunwaySim._meteorTarget`,
  `RunwaySim.setWatchers`, fed by `RunwayService`).
- Each shows a **marker** where it will land 2.6 seconds before: a scorched disc with a glowing rim and a ring of
  glowing blocks turning round it, filling with orange, pulsing faster and closing in as the moment comes, with embers
  rising from it, so a rider who sees it can steer away.
- The **meteor**, a lumpy blocky rock 7 studs across cracked with glowing magma and wrapped in a hot glow, streaks down
  out of the clouds for its last 2.2 seconds, with a ribbon of fire behind it and a trail of smoke that hangs in the
  sky (no smoke in Performance Mode).
- The **landing**: a blinding flash, a shockwave rolling out across the ground, a pillar of fire, embers and chunks of
  rock flung out in every direction, and a crater: a ring of broken rock round a pool of lava that cools from
  white-hot to black and smokes, then sinks away after 8 seconds. The camera shakes for anyone within 120 studs.
- Where it lands (9 studs' reach), anyone riding an egg or a pet is **knocked off** into a tumbling leap (they can
  still land on another egg); their egg rolls on.
- An egg **nobody is riding** that it hits has a **40%** chance (raised from 30% on 2 Dec 2026, `Config/Events`
  `moltenChance`; 50% was tried first) of turning into a **magma egg**: drawn jet black with its
  pattern glowing red to gold and glowing cracks up its sides, a fiery light and embers (`EggModels.get(kind,
  "Molten")`), labelled "Magma". A lineup egg stays magma lap after lap. Claimed, it is a magma egg in the inventory
  and in the pen, and its pet hatches **Molten**. It needs no more stamina and sells for no more than the same egg
  without it (decided).

From the admin panel **both events can be on at once, and several Titanic eggs**: each Start a Titanic Egg lands one more
(`ServerEvent` is then "Titan,MagmaRain", read with `CycleClock.eventsOn`; `TitanZones` lists their zones). The
Titanic Egg event is over once every Titanic egg on is claimed, or the runway closes.

The **Egg Avalanche** (twice the eggs in every zone for a cycle) was taken out of the game when Magma Rain took its
slot (decided 1 Dec 2026).

## The tutorial

Brand-new players get a short tutorial (planned with the owner on 3 Dec 2026, built 4 Dec, and changed the same day:
they start at the START ZONE, see nothing else until they catch their egg, and the chick guide Pip was taken out;
`docs/REQUEST.md`, Onboarding / FTUE). Short lines show in a small white bubble at the top right of the screen, just
under the **Skip tutorial** button (tap it twice); each line moves on by itself, or sooner with a tap. Until the end,
the side tabs and the wallet are tucked away: only the stamina bar shows.

| Step | What happens |
| --- | --- |
| Jump | They appear on the START ZONE, facing the runway (and appear there again if they respawn before the catch). The bubble explains: don't walk on the runway, run off the edge and steer onto an egg (with this device's controls), and you float for 3 seconds. Their **starter egg** waits on the runway, rocking, with a glowing ring and a **YOURS!** sign. Until they catch it, every other egg and every other player is hidden on their screen (see below). |
| Ride | The starter egg (a Forest Common egg) sets off the moment they run off the edge, at half a Common egg's speed. The bubble explains the claim meter and stamina. The ride can't fail: stamina stops at a quarter of Max Stamina, obstacles bump the egg but can't throw them off, and the gaps in the banks act like walls. A miss costs nothing: no splat, they are back on the START ZONE in a puff, and the egg goes back to wait. |
| Home | **CAUGHT IT!** with confetti, and the other eggs and players come back into sight. When they jump off, a puff puts them at their gate. |
| Plant | "This pen is ALL yours!" An arrow points down at the egg in the hotbar, and a glowing spot in the middle of the pen shows where to put it down. |
| Grow | It grows in 10 seconds, as a typical Forest Common egg does (it was quicker than a Common egg's 30 until 4 Dec 2026, when grow times came down; `Tutorial.GROW_TIME` still makes sure it never takes longer). |
| Open | An **OPEN ME!** sign over the egg: walk up and press Open. |
| Pet | It hatches (always Normal), and **NEW PET!** with its name comes up big. The tabs and wallet pop back in with a bounce. The tutorial is done. |

**Nothing else in sight before the catch**: on the new player's screen only, other eggs are not drawn (nor announced,
nor can they be landed on), other players' characters and the pets they ride are see-through with their name tags
off, and they can't be bumped into; chat bubbles and Roblox's player list are put away too (the chat window stays).
Everything comes back the moment the egg is caught, or when they skip. Nobody else's screen changes.

**Who gets it**: only players with nothing yet (no eggs, pets or claims). Saves from before the tutorial count as
done, so players who already play never see it. Their save remembers how far they got: leaving before the catch
starts it over next time, and leaving after it picks up at planting, growing or opening. If they catch another egg
instead of the starter egg, it leads them through with that one. While the runway is closed, the bubble says so and
the starter egg comes back when it opens. Meteors and Titanic eggs leave the starter egg and its rider alone. Other
players (not in the tutorial) see a starter egg, but only its own player can land on it.

**To try it in Studio** with an account that already plays: the admin panel's **Me** tab, **Restart tutorial**.

**How it works**: the numbers, the start spot and the lines are in `src/shared/Config/Tutorial.luau`; the rules (who
gets it, which step they are on) in `src/server/Logic/Tutorial.luau`; the starter egg's rules in `Logic/RunwaySim`
(`addStarterEgg` and the rest; a starter egg carries `starterFor`, its player's user id) and `Logic/Hatchery` (it grows
in `Tutorial.GROW_TIME`, always hatches Normal). `TutorialService` works out each player's step ten times a second and
tells their device (`Net.TutorialStep`); it puts them on the START ZONE (as they start, and through
`PlotService.SpawnElsewhere` when they respawn before the catch), puts their starter egg down, sets it off as they leap
and sends it back to wait when they miss. On the device, `Controllers/TutorialController` shows it all (the lines, the
signs, the puffs home) with `Ui/TutorialUi`, and hides the rest before the catch with `EggController.HideOthers` (the
eggs) and `src/client/HideOthers.luau` (the players); `RideController` asks it before a missed leap turns into a splat
(`UiState.tutorialRetry`). `Config/Tutorial.ENABLED` turns it off (the smoke tests do, unless a test asks for it).

## Daily rewards, gifts and the Lucky Wheel

Asked for by the owner on 5 Dec 2026 (`docs/REQUEST.md`, Retention), and redrawn the same evening when they asked to
make the panels "much better and way cooler". Three tiles in a row in the top right corner of the screen open them
(moved up into the corner, away from the middle, the same evening; the admin button sits under them): a gold calendar
(**Daily**), a pink present (**Gifts**) and a violet wheel (**Spin**). Each shows a red count while something is
waiting, and a line under it: "CLAIM!", the time to the next one, or "FREE!".

The panels share a look: the game's menu frame with a bright title bar, bright cards with thick dark outlines, and
for whatever is waiting to be claimed a gold card that pulses, its outline flashing, its picture bobbing over turning
light rays, with a green CLAIM! band; claimed cards turn green under a big tick. Things only move while their panel
is open.

- **Daily rewards**: one a day, the day turning over at midnight UTC. The panel shows days 1 to 6 as blue cards in two
  rows and day 7's Treasure Chest beside them: a tall purple card with a drawn wooden chest (gold bands and lock, a
  purple gem, coins spilling round it) over turning gold rays, and everything in it listed. A big CLAIM DAY button
  underneath (or the time to the next day). Missing a day loses nothing: the next login gives the next day's reward.
  After day 7 it starts again at day 1.

  | Day | Reward |
  | --- | --- |
  | 1 Warm Up | x2 training for 5 minutes |
  | 2 Pocket Money | 10 minutes of income |
  | 3 Lucky Day | x2 luck for 5 minutes |
  | 4 Extra Life | 1 revive and 1 wheel spin |
  | 5 Power Up | x2 training and x2 money for 10 minutes |
  | 6 Quick Hatch | x2 hatching for 15 minutes |
  | 7 Treasure Chest | 15 minutes of income, x4 luck for 5 minutes, 2 spins |

  (The owner's days, 7 Dec 2026; the day 7 card lists its prizes one a row when it holds three or fewer.)

- **Playtime gifts**: 12 gifts, one every 5 minutes of play up to an hour, each claimed from its card: a drawn present
  in its own colours (the hour's last in gold), with its prize under it. A bar across the top fills up over the hour,
  a notch at each gift, with the time played today and the time to the next gift. Play counts from the first login
  of the day, across servers, and starts again on the first session of a new day (never in the middle of one).
  **Next gift now** (19 Robux) and **All gifts now** (99) count the play still needed as played.
- **The Lucky Wheel**: one free spin a day, and spins bought (1, 5 or 15) or won (a gift, the day 7 chest, the wheel's
  own +1 Spin). The server picks the slice; the wheel turns to it for 5 seconds before the prize shows, and messages to
  the server (luck, the egg) wait for it. Ten prizes (the owner's, 7 Dec 2026), every slice drawn the same size, and
  the panel lists each prize's chance, the most likely first: 5 minutes of cash 25%, x2 money 16.5%, x2 training
  16.5%, x2 hatching 13.5%, x2 luck 10.5%, 2 revives 9%, +1 spin 4.5%, then the rare ones, **30 minutes of cash**
  2.5% and **x4 luck** 1.5% (gold words on the wheel, and a gold border and a twinkle in the list), and the
  **Obsidian Drake's egg** 0.5%. Each slice's words read along it, from by the hub out to its icon at the rim.
  The wheel is big and bright: each slice shaded from rim to middle under gold dividers, a gold rim of bulbs that
  blink (and chase round while it spins), a red pointer that clicks over each divider, a red SPIN button in the
  middle (it spins too) and gold rays turning behind it. The Drake's egg stands in its own violet slice, drawn in 3D
  on a pale glow with a gold-edged DRAKE EGG tag at its foot, staying upright as the wheel turns; the wheel opens
  with it under the pointer. Beside the wheel,
  the **jackpot** card shows the egg turning over purple rays with its 0.5%, then every other prize as a chip in its
  slice's colour with its chance, the SPIN button (with a red count of the spins held, or the time to the next free
  one) and the Robux spins (the 15 marked BEST!). Spins are paid random prizes, so they can't be bought where Roblox
  restricts those (PolicyService), like the Titan Egg.
- **Prizes**: **income** is minutes of what your pen earns a second right now (at least $2 a second). **Luck** starts
  server luck for everyone, like the shop's, with a message saying who started it (the eggs on the runway are shared,
  so luck can't be for one player only). **Boosts** are your own: **x2 money** multiplies what your pen earns (on top
  of the x2 Dollars pass and the Friend Boost; not offline earnings), **x2 training** each rep on the training stick
  (on top of its 2x bubbles), **x2 hatching** how fast the eggs in your pen grow. They show as timers at the top left,
  under the luck timer. Winning one that is running adds its time; the strongest running one counts; they stop while
  you are offline and carry on when you come back.
- **The Obsidian Drake**: an Eternal pet only the wheel gives: a drake of black volcanic glass on the prowl, its
  shoulders high and heavy, its back sloping down to its hips, its head held low on a short thick neck, and its long
  tail sweeping back and curling up to a point. Violet cracks glow through its hide, raised bands of armour run
  across its back, flanks and legs, and a ridge of great glass spines runs from its brow to the tip of its tail, with
  smaller ones down the sides of its neck. Its head (unlike the Lava Dragon's: no horn on its nose, no crown curling
  up) is broad and heavy-browed, with small violet eyes glaring from under the brow, a crest of spines, two ridged
  horns sweeping back along its neck and a shorter pair under them, and its jaws open on white fangs and a violet
  glow in its throat. Its front legs reach forward on great four-clawed hands. It gives off violet embers and a
  violet aura, and walks rather than stomps. The wheel gives its **egg**, the Obsidian Drake Egg (black
  glass with violet cracks and eyes, a blade ridge and swept-back horns), which goes into your eggs: put it down in
  the pen and it grows and hatches like any other, as a Normal Drake or in a mutation. Its weight is rolled like a
  runway egg's, so each Drake is a random size. It always counts as a Prehistoric Eternal, however far you have got,
  so it grows, earns and rides like one. During **Magma Rain**, 5% of the Drake eggs the wheel gives are **magma
  eggs** ("Magma Obsidian Drake Egg"), which hatch a Molten Drake; never at other times. Everyone in the server is
  told when someone wins one. The Sell stall doesn't buy it, so it is never sold by mistake. (The wheel's pet was the
  Jackpot Jackalope for a few hours; it is shelved.)
- A **YOU GOT!** pop-up shows what each claim or spin gave, over a dimmed screen and a burst of gold rays: each
  prize on a tile of its own colour, up to three a row; the Drake's egg on a big tile, turning in 3D, marked ETERNAL
  (or MAGMA).

**How it works**: every number is in `src/shared/Config/Rewards.luau`; the rules (the loop, the gifts, the wheel's
spins, boosts, paying out) in `src/server/Logic/Rewards.luau`, saved as `Daily`, `Playtime`, `Wheel` and `Boosts` in
the player's data. `RewardService` runs them: it counts each session's play, pauses boosts when the player leaves,
pays prizes out (server luck through `ShopService.AddLuck`, the Robux products through `ShopService`), and sends each
player their state (`Net.RewardsChanged`, `GetRewards`, `ClaimDaily`, `ClaimGift`, `SpinWheel`). The money boost is
read by `InventoryService`, the training boost by `TrainingService`. The hatching boost puts a `speed` on each egg in
the pen (`Shared/HatchMath.speedBonus`), banked into the egg's `bonus` when the boost changes or ends, so the timers
stay timestamps. On the device, `Controllers/RewardController` keeps `Ui/RewardsState` up to date and turns the
wheel, and moves the panels' animation clock (`RewardsState.time`) every frame only while a reward panel or the
pop-up is open; `Ui/RewardPanels` draws the tiles, panels, boost timers and pop-up, and `Ui/RewardPictures` the chest
and presents. The Drake is drawn in
`src/shared/PetModels/Prizes.luau` and its egg in `src/shared/EggModels/Designs.luau` (`ObsidianDrake`, an egg no zone
drops); `Config/Rewards.WHEEL_PET` names both, and `Hatchery` keeps the egg its own kind in any zone, so it always
hatches the Drake. Whether a spin's egg is a magma one is decided by the server (`Logic/Rewards.pay`, Magma Rain read
from `EventService`), which tells the spinning player's pop-up.

## The runway

The runway is level, 6 studs below the hub, after a short ramp down from the hub's edge at its start (see
[The hub's look](#the-hubs-look)), and
gets longer and wider the further it goes, the banks stepping out at each gate (`src/shared/Runway.luau`):

| Zone | Length | Width | Eggs in its lineup |
| --- | --- | --- | --- |
| Forest | 800 | 140 | 13 |
| Desert | 2,000 | 180 | 32 |
| Snow | 2,200 | 200 | 35 |
| Jungle | 2,400 | 260 | 38 |
| Ocean | 2,600 | 320 | 42 |
| Volcano | 2,800 | 400 | 45 |
| Prehistoric | 3,000 | 500 | 48 |

The widths are the owner's (`Runway.ZONE_WIDTHS`, 23 Nov 2026: "wider everywhere", so the Ocean, the fifth zone, is
about as wide as the snow in their reference), each a whole number of the 20-stud ground tiles. So are the lengths,
also the owner's (`Runway.ZONE_LENGTHS`, 25 Nov 2026: a short Forest of 800, then 2,000 for the Desert and 200 more for
each zone after; the Prehistoric zone's 3,000, the length of one lap before it repeats, carries the pattern on, decided 26 Nov). They were 1,200, 1,740, 2,280, 1,880,
2,240, 2,600 and 2,960. The first zone's
width is also the mouth of the runway at the hub. The last zone's endless repeats keep its width. Wider zones get more obstacles to a row, and longer
ones more rows, so none is emptier than the first.

A bright, milky fog hangs over the runway ahead. At the hub it is light, so the hub and its cliffs stay crisp and
clear: from 260 studs away things fade into pale white-blue, lost in it by 1,500. Out on the runway it closes in, so
what lies ahead fades into a haze: from 120 studs, lost in it by 650, well before the 1,024 studs a device loads, so
the far runway fades away rather than stopping short (decided 26 Nov 2026: the owner found the fog "has either been
reduced or isnt active anymore"; the light fog hardly showed on the winding runway; distances proposed). Each device
changes from one to the other over the first 160 studs past the start, by where its camera is
(`ZoneMoods.baseFog`). It is Lighting's own fog, set in studs (by `MapService` on the server, by `DayNightController`
on each device); there is no `Atmosphere`, which would hide it, and Roblox's fog never covers the sky. It turns a soft
blue at night (`DayNightController`). Three zones
have a light of their own, worked out on each device from where its camera is (`Shared/ZoneMoods`): under the
Ocean's water the fog closes in, bright sea blue (from 30 studs, lost in it by 650), and everything is tinted blue,
changing within a few studs as you pass through a wall of water; through the Snow the light is turned down a little
and cooled, so all that white is not blinding; and through the Volcano a dark, smoky haze hangs in the air, the light turned down a little (it was a pale
peach haze, too bright, until 24 Nov 2026). The Snow's fog is as close as the rest of the runway's (from 120 studs,
lost by 650) and the Volcano's haze closer still (90 and 560). The
Snow's and the Volcano's come in over the first 160 studs of the zone and go again before its end. See [The hub's look](#the-hubs-look) for the
rest of the lighting.

**It winds** like a canyon: its centre line swings out to one side and back, or across from one side to the other
(`Runway.BENDS`), up to about 70 studs, once for every 650 studs or so of each zone, and is back in the middle,
running straight, at every zone's start. Gameplay never sees the bends: eggs, obstacles and steering all work in
runway space (distance down the runway, and how far across it from the centre line), and only drawing and checking
characters turns that into the world (`Runway.worldX`, `Runway.lateralOf`). It has no end: whatever the last zone
is, it repeats past the end of the runway (the map builds a copy of it, obstacles and bends and all), and anything
reaching the end of the loop is carried back one repeat to a spot that looks exactly the same. Each device draws the
eggs there at their copy nearest the player, so nothing seems to move.

**Banks and gaps.** Blocky cliffs run down both sides, four or five layers of studded blocks checkered in the
zone's two colours and capped with its grass (or sand, snow or rock) hanging over their edges, the face beside the
runway built of big blocks about 18 studs tall. They come in sections of 48 to 112 studs, each with a shape of its own
(decided 23 Nov 2026: "varying walls"; more layers and heights, 24 Nov): nearly half are terraces of tall steps,
some are one great cliff with lower steps behind it, the rest a lower wall in front of a towering cliff; in a third of
them one layer further back leaps up higher still; and block by block each layer stands now and then a step higher
or lower than its neighbours. They tower over the runway (decided 24 Nov 2026, when the walls of the day before were
"lowered far too much", and taller again later that day): the wall beside it stands 34 to 86 studs high in the
Forest, and each zone's walls are taller than the last's, as it is wider (up to about 140 beside the runway and well
over 200 at the back in the Prehistoric zone, `wallScale` in `Scenery`'s palettes; the Ocean's stay under its water,
at 160). Near a zone's start no step tops 110 studs, so the gate's sign (120 studs up, shelved since 2 Dec 2026)
would pass over. An invisible wall runs the whole way along both edges, well above where a leap can carry anyone.
The runway widens zone by zone, from 140 studs in the Forest to 500 in the Prehistoric zone, the banks stepping out at
each gate.
The banks are broken by gaps of 40 to 80 studs at irregular spacing (none by a zone's gate), and about a third of them
are very wide, 180 to 300 studs (decided 25 Nov 2026: "at least 3-4x larger"; `WIDE_GAP_*` in `Shared/Runway`), with
one of the first two on each side of every zone always wide. A rider who steers their egg into a bank bounces back
off it, losing 10% of the egg's stamina requirement and slowing for a moment.

**Falling off.** The gaps are open (decided 25 Nov 2026: "remove the fence on the sides of all zones, player should be
able to fall off and die, riding their pets, an egg, or just jumping off"): no railing, no invisible wall, and the
ground stops at the edge. Beyond it a sheer cliff drops into a chasm whose floor is 84 to 116 studs down, far below
where the server catches anyone (`FALL_KILL_DEPTH`, 45), closed off by rock under the banks at each end. An egg pressed
against the edge there goes over it (`Runway.overGap`; `Logic/RunwaySim` ends the ride, "FellOff", and the egg falls
for everyone, "Fell", coming back later like a cracked egg), and its rider is thrown out over the drop. Anyone who
drops `FALL_OFF_DROP` (24) studs below the runway beside it, however they got there (leaping, on their pet, thrown off
or off their egg), has fallen off: their own device (`RideController`) shows "Fell off the edge!" and treats it like a
missed leap, so a revive puts them back over the runway (above the nearest egg, or straight above the runway beside
where they went over) and otherwise they go back to the hub. A pet they were riding goes on without them, and a pet
can never be called out past the start of the runway. The banks keep their invisible wall, so no leap lands on
them. Players never walk on the runway:
stepping past the START ZONE onto it (the ramp at its start included), or jumping off an egg, starts a floaty leap
with 7.5 seconds to land on an egg, and
touching the runway first sends them back to the hub.

**Riding down the runway** (decided 4 Dec 2026: the eggs used to roll out of reach). Steering works like walking: the
player pushes the way they want to go, from the camera, and whatever carries them turns that way, a little at a time:

- **A ridden egg** always rolls forward at its own speed, the way it faces, and turns toward where its rider steers
  at up to `Tuning.EGG_TURN_RATE` (200) degrees a second, right round if they like, back up the runway. Its rider's
  device moves it and sends where it is, which way it faces and when, ten times a second (`RideLateral`); the server
  (`RunwaySim.setDrive`) never lets a report move it further than it could have rolled since the last, and passes it
  on to everyone (`EggLateral`). Every device carries it on in a straight line in between (`EggMotion.driveAt`). At a
  bank it bounces off, turned away from it (`EggMotion.bounceOffSide`); rolled back up the ramp to the hub's edge it turns
  round (`bounceOffStart`). Turned across the runway it reaches further along it when it hits obstacles
  (`EggMotion.footprint`). Once its rider leaves, it rolls on straight down the runway from where it was. With nobody
  steering, it goes exactly as before.
- **A ridden pet** past the START ZONE always runs forward, the way it faces, turning toward where its rider
  steers at `PET_TURN_RATE` (260) degrees a second (`RideController.driveCharacter`). At the hub it is ridden freely.
- **A leap** lasts 5.2 seconds from the runway's height (`2 x LEAP_UP_SPEED / (196.2 x LEAP_GRAVITY)`, about 32
  studs up at the top), longer off an egg, with `LEAP_TIME` (7.5) to land. It carries the player down the runway
  `LEAP_CATCH_UP` (10) studs a second faster than the fastest egg of the zone they leap in that their pet is at least
  as fast as (the one they picked with Ride, else their fastest, `PetWorth.mountSpeed`); with no pet, or one slower
  than every egg there, the zone's slowest egg. Off an egg it is never slower than that egg was rolling (`Shared/Leap
  .speed`, `RideController.leapSpeedFor`; decided 5 Dec 2026, replacing the pet's own speed, up to 298, from 4 Dec).
  So a Forest leap goes 54 (no pet) to 85 studs a second (a pet as fast as its Mythic egg, 75), a Prehistoric one up
  to 98. Leaping off a pet goes at the leap's speed too, not the pet's.
- **Steering a leap** (decided 5 Dec 2026: "make it easier to control"; `Shared/Leap.steer`, called from
  `RideController.driveCharacter`). The leap carries the player down the runway like the eggs, following its bends.
  Steering left or right moves them across it at up to `LEAP_STRAFE_SPEED` (50) studs a second without slowing them
  down; steering back toward the hub slows them by up to `LEAP_BRAKE` (60%), so the eggs behind catch up; letting go
  carries them straight on. The velocity eases toward that at `LEAP_STEER_RESPONSE` (6 a second, about a third of a
  second to get there), so it never jerks, and a tumbling player (thrown or knocked off) is eased back to it once they
  have their balance. (Until 5 Dec 2026 a leap turned toward where they steered at 220 degrees a second, keeping its
  speed, which lost all its speed down the runway when they steered sideways.) The magnet reaches
  `JUMP_MAGNET_HEIGHT` (36) studs up, and the circle looks `JUMP_AIM_LOOKAHEAD` (6) seconds ahead.
  `tests/specs/leap.spec.luau` checks the numbers.

**The stamina ring** (decided 4 Dec 2026, from the owner's reference). Out on the runway (leaping, on an egg or on a
pet) a green ring floats beside the player, filling clockwise from the top with the stamina they have left, the
amount on a green disk in its middle. Below 30% it turns yellow, then red, and it throbs while the egg being ridden
will tire them out before it is caught. It is a BillboardGui on the character, a fixed size on screen, hidden at the
hub (`Controllers/StaminaRingController`; the sums in `Shared/StaminaRing`). The HUD's stamina meter stays as it was.

**Landing.** While a player is in the air, a red circle around an egg shows which one they are heading for: the egg
nearest where their jump will come down (within `JUMP_AIM_RANGE`, 20 studs), allowing for the egg drifting sideways
round the bends (`src/shared/JumpAim.luau`). Once they are close to it (`JUMP_MAGNET_RANGE`, 14 studs across the
ground), they are drawn onto it like a magnet (`JUMP_MAGNET_PULL` 10, at up to `JUMP_MAGNET_SPEED` 90 studs a second),
so a landing never has to be pixel-perfect; the circle tightens when it has hold of them, and they ask to get on once
within `MOUNT_REACH` (4) studs of it. An egg they are already that close to wins over the one they would come down on,
so passing close by any egg catches them; the egg they just jumped off cannot, for the whole leap off it (decided
5 Dec 2026: "make it easier to snap onto eggs"; the ranges were 14, 10 and 2.5, the pull 9 and the speed 70 before).
Neither happens to a player on their pet: they jump off it first.

**Eggs.** Each runway cycle (5 minutes) is one day and one night (`src/shared/CycleClock.luau`): it is broad
daylight as a cycle begins, and the sun crosses from morning (9 o'clock) to afternoon (4 o'clock) over the 4 minutes
50 seconds the runway is open (long enough for an egg to roll right through the longest zone twice). As the runway
closes, night falls in one second to a moonlit midnight (lighter than a real night: brighter ambient light and a
little extra exposure; the moon is up at once and the light dims over the second, and by day the sun moves in small
steps every 2 seconds, see [Performance](#performance)), and the night wall springs up out of the ground just past the start zone
(`HubLayout.NIGHT_WALL`: 156 studs wide, its ends tucked into the banks, 114 high, so it fills the entrance up to just
where the Forest's gate sign hung before it was shelved), with a moon in the clouds and a
countdown on both faces. Each device raises its own wall and works out the sky from the shared clock
(`DayNightController`), so nothing is sent. Ten seconds later the next cycle begins: the wall is gone and it is day
at once, with no dawn. At the start of each day every zone rolls a lineup of eggs with its usual odds: one egg for every 62.5 studs the zone is long
(the table above), so the long zones are as full of eggs as the short ones. They appear on the ground at the start of
the zone a few seconds apart (5 seconds, or less in the longest zones, so that the whole lineup is out within one
lap), roll to a quarter of the way into the next zone (the last zone's into its first copy), fade out, and appear at
the start again, lap after lap, until the runway closes. So that there is always an egg to jump on at the start of
every zone, whenever none has left it for 4 seconds the zone's lineup egg due next leaves at once. The first zone's
start always has one or two (decided 4 Dec 2026, `Tuning.START_POOL`): whenever fewer than two riderless eggs are on
its first 120 studs, its next lineup egg leaves at once (at most one every 1.2 seconds), and while two are there its
lineup eggs wait their turn (`RunwaySim.eggsAtStart`). A lineup egg that
is claimed comes back on its next lap; one that cracks (only when its rider runs out of stamina) comes back 5
seconds later.
About every 25 seconds a zone also drops an extra, mid-cycle egg that rolls once. (Both were made 20% more plentiful
on 22 Nov 2026: one egg for every 75 studs, and a drop every 30 seconds, before.) The lineup and the mid-cycle drops
only ever roll ordinary rarities, Common to Mythic. A ridden egg rolls on past its fade line until its rider leaves
it. The numbers are in `src/shared/Config/Tuning.luau`; the rules are in `src/server/Logic/RunwaySim.luau`.

**Secret and rarer eggs.** Secret and Eternal eggs (and Divine ones, once a zone has one) never come from the ordinary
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

**Obstacles.** Each zone has its own obstacles in rows across the runway, a row every 66 to 92 studs, laid out from a
fixed seed so every server and player gets the same runway (`src/shared/Obstacles.luau`; kinds, sizes and mixes in
`src/shared/Config/Obstacles.luau`). Each one is its own size (decided 24 Nov 2026: "vary in size more, be
potentially larger, slightly less dense"): from 0.8 times its kind's size up to about twice it (`sizeScale`), most of
them near the small end and a few huge, the big ones taller too. And each zone from the Jungle on has two colossal
stretches of 260 studs (24 Nov 2026: "make some of the large obstacles be even larger in some areas"), where every row
leads with one of its big obstacles (a heap of purple rocks, great sea rock, shipwreck, lava cone or giant rock) at 1.3
to 1.9 times the biggest any of them gets elsewhere, never taking more than 60% of the runway's width, with extra room
before and after it to swerve. Every row leaves a gap wide enough for the biggest egg.

The first three zones (Forest, Desert, Snow) are kept `small` (decided 25 Nov 2026: obstacles there "take up nearly
the whole lane, players still need to be able to evade them"): no colossal stretches, each obstacle only 0.8 to about
1.3 times its kind's size, none wider than a fifth of the runway (`SMALL_MAX_SHARE`), and every row leaves at least
half the runway open in one gap (`SMALL_MIN_OPEN`). On average a row there blocks about a sixth of the runway, at most
under a third. A zone's `scale` makes all its obstacles bigger: the Snow's and the Volcano's are 1.25 times the size
(decided 25 Nov 2026: "slightly bigger"), the Snow's still within the limits above. No obstacle kills anyone. What
happens to the rider of an egg that hits one (the egg rolls on through it where its rider steered it, slowed to 40% of
its speed; a pet rider pays as in "Pets running into obstacles" under [Eggs, pens and pets](#eggs-pens-and-pets)):

| Zone | Bump (10% of the egg's stamina, slowed 0.6 s) | Crash (20%, slowed 1.2 s) | Slow (12%, slowed 2 s) |
| --- | --- | --- | --- |
| Forest | fallen logs, stumps, bushes, toadstools | boulders, trees, giant stumps, rock outcrops | |
| Desert | cacti, tumbleweeds, skulls | sandstone rocks, buttes, sand geysers* | |
| Snow | snowdrifts | frosted pines, ice crystals, walls of ice blocks | |
| Jungle | giant leaves | jungle trees, heaps of purple rocks, giant flytraps* | mud pits |
| Ocean | | stepped sea rock pillars, piles of sea stones, great sea rocks, shipwrecks, sunken ships' bows, old anchors | |
| Volcano | | basalt columns, smoking rocks, lava cones | lava pools, lava vents* |
| Prehistoric | giant ferns, dinosaur skulls | giant ribcages, mossy boulders, giant rocks, giant trees | tar pits |

The Snow, Jungle, Ocean, Volcano and Prehistoric obstacles follow the owner's newer reference screenshots (23 Nov
2026). The kinds they replaced are shelved, not deleted (their models are still in `ObstacleModels`, and each comes
back by adding it to its zone's mix in `Config/Obstacles.luau`): snowmen and ice boulders, bamboo thickets and
temple ruins, barrels, obsidian spikes and obsidian crags, and the Forest's giant stumps and rock outcrops in the
Prehistoric zone. The Ocean's are stones, shipwrecks and an anchor (decided 25 Nov 2026: "i dont like the clams, it
should really just be varying stones and maybe a couple different looking shipwrecks, maybe an anchor"): each rock in
one of four stone colours (blue-grey, slate, sandstone, weedy teal), the shipwreck on its side and a sunken ship's bow
nosed up out of the sand with portholes and a bowsprit, and an iron anchor with rust and its chain trailing off, all
with barnacles and weed. Its coral, kelp and giant clams are shelved (coral and kelp still grow on its banks). The
Prehistoric zone has giant trees (decided 25 Nov 2026: "wide and tall"): a massive studded trunk on buttress roots
filling its footprint, and far above the riders a crown of branches, leaf clumps and layered leaf slabs with vines
hanging down; about 16 to 42 studs across and 70 to 160 tall, the bigger the taller, and up to about 80 across and
over 250 tall in the zone's colossal stretches.

\* These go off now and then: a few seconds of warning (puffing smoke or sand, or a trembling jaw), then a
burst or a snap. They are harmless in between. A slowed egg rolls at 40% of its speed (`Shared/EggMotion` works it
out from the clock, so every device draws it in the same place). The numbers are `Tuning.HIT_EFFECTS`.

**A knocked obstacle shakes, then goes** (decided 26 Nov 2026: "they should also shake and then disappear after being
hit, regardless whether on an egg or riding a pet"; mud, lava and tar pools too, decided 26 Nov 2026). Whoever runs into
it, it rocks about its foot for 0.45 s, then sinks into the ground in a puff of dust as it fades away over 0.35 s, and is
gone for everyone. 30 seconds after the hit it rises back out of the ground over 0.8 s (`KNOCK_SHAKE`, `KNOCK_SINK`,
`KNOCK_RETURN`, `KNOCK_RISE` in `Config/Obstacles`; the times are proposed). From the moment it is hit until it is back
it is in nobody's way, so riders right behind pass through where it was. In the endless last zone an obstacle and its
copies one loop on go together. The server keeps when each was hit and tells every device (`ObstacleKnocked`, and the
snapshot for a player who joins); each device draws it from that time (`Obstacles.knockLook`, drawn by
`ObstacleController`). Eggs nobody is riding still swerve round where a knocked obstacle stood, so every device works
their paths out the same way.

Obstacles are solid to nobody (decided 26 Nov 2026; `MapService` turns off every obstacle part's collisions). Solid, a
pet stepped up onto most of them, its rider sitting high, and was sometimes thrown into the air off them. The rules spot
every hit instead, for eggs and pets alike, and a leap can no longer land on top of an obstacle.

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

**The look** (`src/server/Map/`): `Scenery` builds each zone's studded, checkered ground (blending into the next
zone's colours, each row centred on the runway where it is), the blocky cliffs in sections of their own shapes, built
in short segments that follow the bends (`Along`), with deep chasms beyond the gaps, the zone's plants and rocks on the
banks (`Props`), and distant hills, mesas, mountains or volcanoes. The gate (an arch over the zone's start with its
name and the stamina its eggs need) is shelved, built only while `Zones.GATES` is on. `ZoneDressing` adds what makes each zone
its own (below). The Ocean's old boardwalk over a reef is shelved in `Scenery` (`sea` on a palette brings it back).

### Each zone's look

Every zone follows the owner's references (decided 23 Nov 2026), in its own colours. Everything on the ground here is
decoration only: nothing slows or slides an egg (decided the same day).

| Zone | Ground | Cliffs | What else |
| --- | --- | --- | --- |
| Forest | bright green, like the hub | pale stone under grass, like the hub's cliffs | clover patches; oaks, pines, flowers |
| Desert | sand, with paler drifts | sandstone under sand | cacti, palms, mesas in the distance |
| Snow | soft white and pale blue, frozen ponds, the light turned down a little | icy blue under deep snow, dirt showing through | frosted pines, great ice crystals |
| Jungle | sand, patched with grass | brown earth under thick grass | blocky trees, thick leafy vines strung high across the runway from bank to bank (46 studs or more above it), purple rocks |
| Ocean | pale sea blue, light rippling over it | blue rock | under the sea: a wall of water across each end (riders pass straight through) with light rippling over it, the water's surface overhead rippling the same way, water down both sides, bubbles, kelp, coral and sea stones, a string of flags at the way in |
| Volcano | dark grey, split by glowing cracks | dark rock, lava pouring down, lava rivers on the ledges | trees of glowing orange leaves, dead trees, smoke vents, smoking volcanoes |
| Prehistoric | olive green with dirt patches and giant footprints | the tallest cliffs of all, warm stone with fossils in it | giant trees and ferns, great bones (the giant dinosaurs that stood behind the cliffs were removed, 24 Nov 2026) |

The Ocean's water itself (its walls, surface and sides) is always loaded on every device, so from inside it there is
water in every direction for the fog to turn blue. Its texture is drawn on it (a SurfaceGui on each wall and piece of
the surface: a net of thin pale lines in cells, like light rippling through water, over broad faint bands of light,
all kept within the face), and each device keeps it moving (`WaterController`): the nets drift and the bands sway,
all from the clock. Like the owner's reference (24 Nov 2026), the walls of water and the surface are clear enough to
see the sea floor, rocks and kelp through them from outside.

Nothing in the water lies over itself (decided 25 Nov 2026: there were "strange triangle shapes on its roof" and it
was "clipping over itself"). The surface is flat tiles about 280 studs long, square to the world and meeting edge to
edge, each reaching across the water wherever the runway bends under it (tiles turned to follow the bends had
overlapped in triangles); the water down the sides is straight pieces meeting end to end; and the wave crests along
the tops of the walls are gone. Each face's light is marked as seen from inside the water or from outside it, and
`WaterController` shows it only to a camera on that side (`ZoneMoods.inWater`) and in front of the face: from outside
you see the wall's net and not the surface's through it; from inside, the surface's underside and the inside of the
walls.

The props on the ledges are 1.6 times the size their palettes give, and more again in the zones with taller walls, so
they suit the towering cliffs.
`ObstacleModels` builds each obstacle, in the same blocky style as the eggs and pets, sized to the footprint the
rules use. The client adds the cloud behind rolling eggs (`EggController`, see [Egg clouds](#egg-clouds)), animates
the obstacles that go off and the ones someone knocked down (`ObstacleController`), and runs the day and night
(`DayNightController`).

### Egg clouds

A rolling egg kicks up a cloud from a strip across its width on the ground just behind it (decided 27 Nov 2026: the
owner asked for it to follow each zone's theme, be "a bit more visible" and scale with the egg). `Shared/EggDust`
holds the looks and the scaling, and `EggController` gives each egg two ParticleEmitters, **Dust** (the cloud) and
**Bits** (what is flung out of it), switching them to the next zone's look as the egg rolls into it:

| Zone | Cloud | Bits |
| --- | --- | --- |
| Forest | light brown earth | green leaves and grass |
| Desert | pale sand | sand grains |
| Snow | white powder, glowing a touch | clumps of snow |
| Jungle | sand | leaves fluttering down |
| Ocean | silt that hangs in the water | bubbles rising (a round ring texture) |
| Volcano | grey ash rising on the heat | glowing embers floating up |
| Prehistoric | dirt | pebbles |

The bits are little blocks (Roblox's built-in square particle), in the game's blocky style, except the bubbles. The
cloud is more solid than the old dust (5% see-through at first, was 20%), grows to 2.7 egg radii (was 2.3) and lasts
up to 2.4 s (was 2), and is shaded less by the light, so it shows in the Snow's and Volcano's dimmed light and at
night. Everything is written for a typical egg (radius 3.5) and scales with the egg's radius: sizes, speeds and
pushes grow as it does, the number of particles only with the square root (they are bigger), up to 110 a second
for the cloud and 60 for the bits. Eggs smaller than radius 2 get the cloud of a radius-2 egg so it still shows.
A cloud shows to cameras within 260 studs plus 14 for each stud of the egg's radius (309 for a typical egg, up to
640). A new egg appears with a puff of both. All of these numbers are proposed.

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
trails), `sell`, `shop` (opening on the packs), `secret` (the shiny lines along the top
when Secret and Eternal eggs spawn), `revive` (the revive offer after a missed leap), `stick` (the training stick's
upgrade panel), `training` (rolling on the stick, with a 2x boost and a bubble), `welcome` (the Welcome Back
popup with offline earnings), `pets` (the Pets tab with pets of every mutation and size, one ridden) and
`growing` (the Eggs tab's Growing Eggs panel, some eggs ready, some growing, one more to put down), `titan` and
`magma` (the server events' splash and timer), `zone` (the zone pop-up, the Friend Boost and the quick-buy), and the
reward panels: `daily`, `gifts`, `wheel` and `won` (the pop-up after winning the Drake's egg). A second argument names the page to write
(`lune run tools/ui-preview pets tools/out/ui-pets.html`). It runs the game's own client scripts and draws their GUI objects in HTML, and the models in 3D previews as
flat-shaded drawings: a close sketch, not Roblox's renderer (fonts and emoji are the browser's).

## Egg models

Eggs are blocky, voxel-style models built from parts in code, so they need no uploaded meshes. Each zone has 8 eggs,
listed in `src/shared/Config/Zones.luau` with their rarity (a zone can have two eggs of the same rarity). A drop
picks a rarity with the zone's odds, then one of the zone's eggs of that rarity. Every egg has its own design in
`src/shared/EggModels/Designs.luau`:

- **Common**: plain, the zone's colour and one simple mark.
- **Uncommon, Rare**: a zone pattern with a hint of the pets inside (an acorn, a turtle shell, a knitted sweater).
- **Epic and up**: the egg looks like its pet: ears, horns, tusks, fins and markings, like the Great Shark's fin,
  gills and teeth or the Lava Titan's glowing cracks and boulder shoulders.
- **Legendary and up** glow in their rarity colour; **Mythic and up** also give off particles.

Designs are drawn standing up on a voxel grid (layers 1-16 from the round bottom to the point; x and z from -6 to 5).
On the runway the egg lies on its side and rolls. A design marked `shelved` is out of the game for now (the Frost
Dragon and Magma Dragon eggs among them); put it back in a zone's list to bring it back.

In the game, the admin panel's Eggs tab drops any egg, or all 8 of a zone's eggs one after another, and the Model
Showroom stands every egg on end. To see every egg in 3D without opening Studio:

```bash
lune run tools/egg-gallery
```

Then open `tools/out/egg-gallery.html` in a browser.

## Pet models

Pets are built the same blocky way, one design per pet. Each egg in `Config/Zones.luau` names the pet that hatches
from it. Every pet has its model:

- Forest: Squirrel, Bunny, Hedgehog, Fox, Owl, Bear, Moss Stag, Toadstool King (the Toadstool King took the
  Treant's place, 27 Nov 2026)
- Desert: Fennec Fox, Armadillo, Horned Lizard, Camel, Giant Scorpion, Pharaoh Jackal, Golden Scarab, Sphinx (the
  Horned Lizard took the Meerkat's place and swapped rarities with the Fennec Fox: the Fennec egg is the Desert's
  Common egg, its ears painted on as Commons are plain, and the Sandy egg an Uncommon one that hatches the Horned
  Lizard. The Meerkat's model went with the old looks. Saves from before are brought up to date when they load
  (`Hatchery.migrate`): Meerkats become Horned Lizards, in the collection too, and saved Sandy and Fennec eggs and the
  pets from them take their new rarities)
- Snow: Snow Hare, Arctic Fox, Reindeer, Frost Wolf, Sabertooth Cat, Aurora Owl, Woolly Mammoth, Yeti
- Jungle: Poison Dart Frog, Giant Leafcutter Ant, Giant Centipede, Hercules Beetle, Titan Anaconda, Mantis Empress,
  Vine Hydra, Eclipse Jaguar (two Eternals; the Jaguar took the Jade Temple Guardian's place, 26 Nov 2026)
- Ocean: Sea Turtle, Dolphin, Manta Ray, Great Shark, Narwhal, Hippocampus, Kraken, Leviathan
- Volcano: Obsidian Goat, Blaze Stallion, Volcano Tortoise, Fire Salamander, Chimera, Molten Rhino, Cerberus, Lava
  Dragon (the Stallion took the Cinder Boar's place and the Rhino the Lava Titan's, 26 Nov 2026)
- Prehistoric: Velociraptor, Pteranodon, Triceratops, Stegosaurus, Brachiosaurus, T-Rex, Mosasaurus, Lunar Dragon
- The Titan Egg (`Config/GolemEgg.luau`), the Robux egg, which holds only titans. Its six (decided 27 Nov 2026): the
  Coral Titan and Treant (Mythic), the Mossy Ruins and Lava Titans (Secret), the Clockwork Titan (Eternal) and the
  Fortress Titan (Divine, the rarity made for it). Titans from the egg count as the deepest zone's pets of their
  rarity (zone 7, proposed). The Treant was the Forest's Mythic too until the Toadstool King took its place. The egg is sold in the shop for a limited time (see [The Titan Egg](#the-titan-egg)); the admin panel's Pets
  tab also has a Titan Egg button to spawn them or stand them all in rows.
- Shelved (`shelved` on the design: no egg hatches it, players keep theirs): the Cinder Boar. Its egg and the Lava
  Titan's, Jade Guardian's and Treant's eggs are shelved too; a save's unhatched egg of one of them becomes the egg
  that took its place when it loads (`Hatchery.migrate`), so no titan hatches from the runway.

**The chunky style.** Every pet is drawn in the style of the big glowing showpieces of other Roblox games: chunky
blocks turned to follow curves rather than voxels, necks, bodies and tails in segments with lighter caps and pale belly
plates, glowing bands, fins, cracks and trims, and, the rarer the pet, more detail and more that glows. The commonest
stay light (a player may own many); the Secret and Eternal pets and the Treant are the grandest. This replaced the
pets' first models, sculpted from voxels, which were compared with it side by side in Studio and then removed (decided
23 Nov 2026). Each zone has its own file beside `Designs.luau`: `PetModels/Forest.luau`, `PetModels/Desert.luau`,
`PetModels/Snow.luau`, `PetModels/Jungle.luau`, `PetModels/Ocean.luau`, `PetModels/Volcano.luau` and
`PetModels/Prehistoric.luau`, and the Titan Egg's own titans in `PetModels/Golems.luau`. A few are drawn bigger than others of their rarity on purpose: the Fire Salamander
(twice the scale), the Leafcutter Ant and the Brachiosaurus.

| Rarity | Size (a player is 5 studs) | What glows |
| --- | --- | --- |
| Common, Uncommon | About a player's height (the Bunny, 6 studs; the Hedgehog, 11 long; the Horned Lizard, 14 long and 9 wide) | A touch at most: the Squirrel's leaf-tipped tail, the Snow Hare's frosty ear tips, the Armadillo's gem, the Poison Dart Frog's spots |
| Rare | Taller than a player (the Owl, 9 studs; the Camel, 11; the Reindeer, 17 to its antler tips) | A first touch: the Owl's huge eyes, the Reindeer's frost-tipped antlers, the Dolphin's stripe |
| Epic | Twice a player's height, long (the Bear, 12 tall and 19 long; the Giant Centipede, 29 long; the Pteranodon's wings, 28 across) | Eyes and markings: the Bear's claw-mark runes and mushrooms, the Scorpion's turquoise sting, the Velociraptor's amber stripes and sickle claws. The Frost Wolf alone also has a light, drifting snow and an icy aura, a look the owner approved |
| Legendary | Three times (the Moss Stag, 21 studs to its antler tips; the Pharaoh Jackal, 15; the Stegosaurus, 19 to the tips of its plates; the Fire Salamander, 47 long) | Eyes, markings and tips, a light, fireflies or sparkles, and an aura swirling at its feet: the Triceratops's eye-spotted frill, the Stegosaurus's plates glowing at their edges |
| Mythic | Three to nine times (the Treant, 35 studs; the Sphinx, 22; the Woolly Mammoth, 20; the Brachiosaurus, 47 tall) | All of that, more of it: the Treant's cracks and heart, the Sphinx's cracks, inscriptions and ankh, the Scarab's blazing sun disc, the Aurora Owl's aurora feathers, the Lava Titan's lava through every crack |
| Secret | Colossal (the Yeti, 27 studs; the Kraken, 31 tall and 39 across; the Leviathan, 41 tall and 93 long; Cerberus, 35 tall; the T-Rex, 32 tall and 72 long; the Mantis Empress, 30 tall) | The most of all: the Kraken's one great eye; the Leviathan's ribbon fins and glowing lure; Cerberus's three fire-wreathed heads; the T-Rex's orange tiger stripes and amber crystals |
| Eternal | Colossal (the Lava Dragon, 42 tall with wings spanning 70; the Lunar Dragon, 94 long; the Mosasaurus, 102 long; the Vine Hydra, 35 tall; the Jade Temple Guardian, 49 tall) | The Lava Dragon's lava cracks, fire mane and white-hot fangs; the Lunar Dragon's starry scales, silver mane, moon pearls and crescent moon; the Mosasaurus's violet lights of the deep |

The game's Lighting has a `BloomEffect` (named `Bloom`, set up by `MapService`), so Neon throws a soft halo the way
it does round the showpiece pets of other games. Only light brighter than sunlit ground blooms. To try the game
without it, delete `Lighting.Bloom` in Studio, or remove it from `MapService`.

Every pet is rideable: a design sets where the rider sits (`pet:seat`), and the mount lifts the rider to it at any
size. Most pets have 50 to 300 parts; the grandest more (the Treant about 960, the Vine Hydra about 1,080, the most of
any). The size a pet hatches at (Tiny to Titanic) is not decided yet; the models are built to be scaled.

The drawing toolkit is `PetModels/Segmented.luau`: `chain` runs a neck, body or tail as a chain of blocks through a list
of points, each block with a lighter cap on top, a pale belly plate underneath, glowing bands leaning forward like ribs,
a glowing fin and side spikes; `seg`, `block`, `wedge`, `spike`, `plate`, `ball` and `horn` draw in a `frame` that can
be moved, turned and grown, so a head is modelled straight, then tilted and sized into place; `plated` builds a limb of
hewn rock over a glowing core that shows through the cracks; and `boulder` and `pillar` tile an egg shape or a tapering
rod with slabs of rock round a glowing core, each slab tipped, sized and nudged a little so the glowing gaps between
them wander like a web of cracks, some slabs cracked across, and a `pick` function colouring each slab (or leaving it
out, for a hollow). `PetModels/Common.luau` adds what the creatures share: fur as tapering strands (`tuft`, and along a
chain `mane` and hanging `fringe`), `leaf`, `flower` and masses of `foliage`, layered `flame`s, eyes (`eye`, big with a
glint, and `glare`, narrow and glowing, for anything menacing), an `ankh`, `branch`es, horns and tusks wound round a
`spiral`, dangling vines (`tendril`), pairs of legs (`legPair`, with or without a shin limb) and jointed insect legs
(`insectLeg`), and patterns laid along a chain's blocks (`stripes` like a tiger's, `cracks` of light, `crystals`,
`spines` and `scutes`). Both build on the parts in `PetModels/Kit.luau` (`taper`, `blade`, `egg`, colours). Some pets
carry Roblox `Fire` too: the Lava Dragon (ten flames), Cerberus, the Lava Titan, the Chimera, the Fire Salamander, the
Volcano Tortoise and the Cinder Boar. `PetRig` builds the angled parts as turned parts, `WedgePart`s, parts with a
sphere `SpecialMesh`, and small welded parts holding each `Fire`, every one, wedges included, placed exactly as drawn.

Only the pets the eggs hatch have models. The pets that were shelved in the first, sculpted style (the Jungle's four
candidates the owner did not pick, the Chameleon, Morpho Queen, Silverback King and Titan Beetle, and the Eternal
Phoenix) were deleted at the owner's request (23 Nov 2026), with the voxel blocks, paint and sculpting tools only they
used, and their eggs went too. Each was in a zone once, so saves holding one are brought up to date when they load
(`Hatchery.migrate`): each of those eggs and pets becomes what its zone gives at that rarity now (an Eternal Phoenix
becomes a Lava Dragon, keeping its mutation), and they leave the collection.

What each pet looks like:

- **Forest**: a Squirrel with an acorn and a huge curling tail tipped with a glowing leaf; a Bunny with a crown of
  little flowers; a plump Hedgehog under rows of banded, cream-tipped quills laid like shingles, with a pointed cream
  face, an acorn and an oak leaf; a Fox with black socks, a white-tipped brush and a glowing leaf on its brow; a plump
  barred Owl with huge glowing eyes; a Bear with a grizzled hump and mane, its head held low and snarling, small amber
  eyes under a scowling brow, moss and glowing mushrooms on its back, glowing claw-mark runes on its shoulders and long
  pale claws; a Moss Stag in warm brown segments, a moss mane and beard, a glowing vine with leaves down each flank, and
  great antlers hung with moss and tipped with glowing leaves; and the Toadstool King, a huge, round toad (low-slung,
  hopping; redrawn 28 Nov 2026 in the chunky block style of the other pets), olive-brown with a darker brown back
  domed over its shoulders, a few dark blotches and a row of knobs down each side of its spine, cream belly plates
  and throat, a wide mouth turned up at the corners, fierce glowing golden eyes under heavy brows and softly glowing
  glands behind them; it wears a crown of golden toadstools set with glowing jewels round a glowing toadstool, a gold
  collar with a glowing jewel on its chest and gold cuffs on its wrists, and a small red toadstool grows on each
  haunch. Its rider sits in the saddle on its back.
- **Desert**: the Horned Lizard, wide and low enough to ride, with a crown of horns, spiny brows and a fringe of spikes
  down its flanks; an Armadillo banded in dark rings with a glowing gem on its brow; a big-eared Fennec Fox in a gold
  collar; a Camel with a lapis saddle blanket, tassels and a gold bridle; a menacing Giant Scorpion in amber and bronze
  with a sting glowing turquoise; a Pharaoh Jackal, sleek black with a blue sheen, a stepped collar of gold, lapis and
  turquoise, tall ears cuffed in gold, a golden cobra at its brow, gold-lined glowing eyes, and glowing ankhs on its
  flanks; a Sphinx of dark weathered sandstone with turquoise light through the cracks, the striped headdress and beard
  of a pharaoh, a cobra with its hood flared and eyes alight, a calm, stern face (level eyes, a straight brow, a closed
  mouth), great wings of gold, lapis and turquoise raised up and back, a glowing ankh and inscriptions; and a grand
  Golden Scarab inlaid with lapis, wings of gold, lapis and turquoise feathers spread wide, holding up a blazing sun
  disc.
- **Snow**: a Snow Hare with frost glowing at its ear tips and whiskers; an Arctic Fox with a gem of ice on its brow; a
  Reindeer with frost-tipped antlers and a red-and-gold harness of bells; a Frost Wolf, a pale coat under a slate
  saddle, a thick mane, a dark mask round glowing eyes with frost markings, a snarl, ice crystals and ice claws, and a
  great bushy tail; a front-heavy Sabertooth Cat, navy-striped silver-blue, long flat sabres frosted at the tips, a rune
  on its brow, ice-crystal armour, and claws of ice; an Aurora Owl whose feathers fade into the glowing colours of the
  aurora, a crest of stars on its brow; a Woolly Mammoth, long hanging wool capped with snow, a domed head, a curling
  trunk, huge tusks banded with glowing frost runes, and ice crystals on its back; and a grand, menacing Yeti, hunched,
  its head thrust low and forward, a rounded barrel of a body under a shaggy coat of white fur hanging in rows, icicles
  at its hem, a navy chest following its curve, a scarred navy face like a great ape's (a heavy brow under a fringe of
  fur, narrow icy eyes, high cheekbones, a broad flat nose, a snarling muzzle with two fangs above and two below and ice
  glowing in its throat, short tusks and a white beard), ram's horns tipped with ice, ice cuffs on its forearms, and
  great hands hanging near the ground the way real ones hang, palms turned in towards its legs, knuckles along the
  outside, a thumb in front and four thick fingers curling in under them, each claw of ice hooking down.
- **Jungle**: a glossy blue Poison Dart Frog spotted in black (some spots glowing), with bulging eyes, a wide mouth
  and round toe pads; a Leafcutter Ant with jagged mandibles and no leaf; a Giant Centipede whose every plate is clearly
  its own (red in two tones, a dark band and joint behind each, a gold stripe, turquoise spots, yellow and orange legs);
  a Hercules Beetle with its great horns and a spotted olive-gold shell; a coiled Titan Anaconda ringed in black with
  glowing gold spots, moss and ferns, its thick neck tapering evenly through its coils to its tail; a grand orchid
  Mantis Empress in pink and white trimmed in gold, a gown of great petals, raptorial arms spiked in gold; a grand Vine
  Hydra, a bulb of bark wrapped in spiralling vines with leaves, seed pods and orchids, vines trailing from it, giant
  leaves round its foot, a crown of huge red petals that a rider sits in, three flytrap heads glowing red inside on long
  necks that wind like vines, leaves and dangling tendrils on them, each head tilted its own way, root legs, and a tail
  ending in a bud; and a grand Eclipse Jaguar, a towering black jaguar with a blue sheen spotted with rosettes glowing
  gold round jade hearts, a gold collar hung with jade gems, layered gold shoulder plates, gold cuffs, a gold diadem
  with a jade gem, fangs tipped with jade, jade claws, a long tail ringed with jade light ending in a gold tip, and
  behind its head the eclipse: a black sun in a blazing ring of gold with rays bursting from it.
- **Ocean**: a Sea Turtle with a closed shell carrying coral, a starfish and a pearl; a Dolphin with a glowing stripe; a
  Manta Ray patterned in glowing chevrons; a scarred Great Shark with a long tapering snout and a gaping mouth of teeth
  under it; a Narwhal with a tusk wound in light; a Hippocampus with a mane of glowing fins and a curling fish's tail; a
  grand Kraken with one great glowing eye, a towering banded mantle and eight tentacles (one hung with an anchor); and a
  grand Leviathan rearing its dragon's head high, ribbon fins all along its back, and (to set it apart from the
  Lunar Dragon as a monster of the deep, 27-28 Nov 2026) a glowing lure dangling over its snout on a long stalk like an
  anglerfish's, glowing gill slits down its neck, cyan and sea-green lights down its sides (violet before, like the
  Lunar Dragon's), a row of glowing dots along its belly, and barnacles, coral and strands of kelp grown over its
  coils.
- **Volcano**: an Obsidian Goat split by lava, with a coat and mane of obsidian shards, a crystal crest, a lava blaze
  and lava-ringed horns; a Blaze Stallion, a coal-black horse with a mane and tail of streaming fire, a white-hot
  blaze down its face, glowing eyes and nostrils, cracks of lava, and hooves burning at the fetlock (an Epic: no light
  or sparkles); a shelved Cinder Boar with a crest of fire and lava-tipped tusks; a Volcano Tortoise whose shell is a
  volcano, lava running down from its burning crater; a Fire Salamander, twice as big, spotted in glowing orange down its
  back and flanks, with flames down its back and glowing glands behind its eyes; a Chimera, a tawny lion with a mane of
  living fire and jaws open on flames, a black goat's head with spiral horns and violet eyes rising from its haunches,
  and a rearing serpent for a tail; a Molten Rhino, a great armoured rhino with a plate of obsidian on each flank,
  lava glowing in the seams sunk between them and zigzagging down each, a magma belly, a towering curved horn ringed
  with lava and white-hot at its tip with a second behind it, lava dripping from its mouth, obsidian crystals on its
  hump and a little volcano smoking on its rump; a grand Cerberus, three hounds' heads each wreathed in fire, glaring and fanged,
  with spiked iron collars trailing broken chain, on a charcoal body split by lava, with obsidian spines, molten claws
  and a tail of fire; and a menacing Lava Dragon, dark crimson split by lava, a fire mane, volcanoes on its hips, a long
  cruel head with narrow glaring eyes under spiked brows, a nose horn, a curling horn crown, jaws gaping on white-hot
  fangs, spikes down its jaw, and deeply scalloped wings.
- **Prehistoric**: a feathered Velociraptor striped in glowing amber with glowing sickle claws; a Pteranodon with
  amber-veined wings and a crest edged in light; a Triceratops with a spiked frill bearing glowing eye-spots; a
  Stegosaurus with plates all along its back and tail, glowing at their edges; a Brachiosaurus half as big again, with
  amber crystals up its neck, the whole neck swaying with its head; a menacing T-Rex, near-black with glowing orange
  tiger stripes, fiery amber crystals, a skull carried low and crested with dark horns, narrow red eyes under horned
  brows, three claw scars, jaws gaping on great teeth, and a stiff tail ending in a crystal; a grand Mosasaurus, a deep
  sea-blue sea monster swimming through the air, violet chevrons and lines of light down it with glowing spots, a ridge
  of spines glowing at their points, a long crocodile skull agape on rows of teeth, great paddles edged in light, and a
  tail bending down into a tall glowing fin; and a grand Lunar Dragon, a different kind of dragon: no wings and no hind
  legs, a serpent of the night sky (the `Serpent` skeleton, swimming through the air) coiling in waves, starry midnight
  scales, a silver mane all along it, violet ribbon fins, moonstone crystals, crescent-moon horns, long glowing
  whiskers, a crescent moon rising behind its head, two clawed arms each holding a glowing moon pearl, and a crescent
  blade of moonlight on its tail.
- **The Titan Egg's titans** (`PetModels/Golems.luau`, the Treant too), each with a shape of its own after the
  owner's reference pictures of golems (26 Nov 2026). Its six (decided 27 Nov 2026):
  - Mythic: a Coral Titan of sea-green stone (`stone` in `Golems.luau`: big flat-faced stones, a lighter facet on top,
    a darker one under) that walks on its knuckles, a skull-like mask of bleached coral for a face, a whole reef on its
    back where its rider sits (corals, sea fans, glowing anemones, kelp, a crab, a clam with a pearl), great scallop
    shells on its shoulders, seaweed hanging from it, sea urchins and barnacles on its arms, a starfish on its chest, a
    ring of water round it with little tropical fish swimming in it, glowing rings on its fists and water dripping
    from them; and a grand Treant, a walking oak of bark plates split by green light, a glowing heart in its chest, a
    scowling face, a crown of leaves in blossom on branches with glowing sap knots, mossy shoulders trailing vines and
    flowers, twig fingers, and legs flaring into roots over the ground (the Forest's Mythic until the Toadstool King
    took its place).
  - Secret: a Mossy Ruins Titan in the shape the Lava Titan had before, the game's first golem a quarter bigger
    (`slabGolem` in `Golems.luau`: hewn slabs over a glowing core, a hollow in the chest, a small head under a heavy
    brow, boulder shoulders, great fists, short thick legs), of weathered temple stone with moss on every face turned
    up and a soft green glow in its few cracks, two little carved columns wound with ivy in its chest before a glowing
    heart, a carved frieze round its hips, vines hanging over its chest and off its shoulders, a carved face with eyes
    of green light, moss and a flower on its head, mossy stone horns, moss mounds with ferns, flowers and mushrooms on
    its shoulders and back, vines round its forearms, and grass and a mushroom at its feet; and a Lava Titan of rough
    black obsidian, lava glowing in every gap and running in cracks, carrying an erupting volcano on its back,
    obsidian shards bursting from it, narrow blazing eyes, a jaw full of lava dripping from its teeth and glowing
    knuckles (first drawn as a new look to compare, it became the Lava Titan's look on 27 Nov 2026).
  - Eternal: a Clockwork Titan of brass and copper with a great clock face in its chest under glass, three open gears
    meshing behind its shoulders (`fineGear`: a toothed rim, spokes, an inner ring and a bolted hub; brass, copper and
    steel), steam stacks, a domed head with one lens eye, pincer hands and legs of coiled springs.
  - Divine: a Fortress Titan, a walking castle whose keep is its face (arrow slits blazing for eyes under scowling
    stone brows, its gate for a mouth with a portcullis for teeth), battlements round its top where its rider sits
    behind a watch turret, banners and ivy, round towers under red spires for shoulders. Divine is the rarity made for
    it (29 Nov 2026; see [The Titan Egg](#the-titan-egg)).
- **Shelved titans** (out of the Titan Egg at the owner's request; drawn still, so players who have one keep it). On
  26 Nov 2026: the Jade Temple Guardian, a carved jade temple guardian under a two-tiered pagoda roof dragging stone
  balls on chains (one could be had from the Jungle before the Eclipse Jaguar), and the Celestial Titan, a marble and
  gold guardian with two great crescent blades of starry night sky rising from its back. On 27 Nov 2026, when the
  owner picked the six: a Glacier Titan made all of ice, rough blocks of clear blue glacier ice (Glass) with frost on
  their tops and a cold blue glow between them, a frozen heart in a ring of shards, ridges of crystals down its back,
  a low head of ice with eyes of cold light and a jaw of icicles, icicles and caps of snow; a Storm Titan that is one
  great boulder for a body and a head, a wide mouth of lightning teeth, narrow blazing eyes, a crown of thundercloud
  with bolts bursting from it, huge hands near the ground with rings of lightning on their backs; a Moon Titan of
  rough moon rocks piled into its shape, craters glowing in them, a great glowing crescent on its head and a ring of
  light round its chest carrying three little moons; a Sand Titan heaped of soft lumps of sand, rippled like dunes,
  sand pouring from its fists and mouth into piles on the ground, a sandstorm swirling round its middle, turquoise
  eyes and a golden scarab in its chest; and a Rune Titan in the Mossy Ruins Titan's shape, of grey-blue stone with
  blue light in its gaps, runestones carved with glowing runes (the game's own strokes and diamonds) in its chest and
  standing on its back and shoulders, a ring of light round a rune-stone heart, a belt of light and bands of light
  round its arms and ankles. (Tried and dropped the same day, not shelved: an Amethyst Golem in that shape.)
- **New looks to compare** (`alternateOf` on a design: no egg hatches it; it has its pet's rarity and skeleton and
  stands with the titans in the admin panel's Titan Egg rows and on the pet moves page): none now. The Lava Titan's
  became its look and the Treant's was removed at the owner's request. Three drawn for the Clockwork Titan on 2 Dec
  2026, a Clock Tower, an Orrery and a Wind-Up (a tin toy), were deleted at the owner's request on 3 Dec 2026
  ("Delete them"), after the Clock Tower and Orrery Titans had spent that day in the Titan Egg. A save holding one of
  those two gets a Clockwork Titan in its place as it loads (`Hatchery.migrate`, `RENAMED_PETS`), in the collection
  too, keeping its mutation and weight.

Rare pets give off light and particles (`pet:light`, `pet:particles`: sparkles, embers, bubbles, snow, or fireflies
that blink as they drift), and the rarest an aura (`pet:aura`): wisps of light winding up from a ring round their
feet, a soft glow pooled under them and sparks thrown up, built by `ModelEffects.addAura` on a flat invisible disc
welded to the pet's root.

To see a zone's pets without opening Studio, on a grassy stage beside a player, with their glow, flames and auras:

```bash
lune run tools/pet-preview 1
```

Then open `tools/out/pet-preview.html` in a browser (leave out the zone number for every pet). Add
`--mutation=Rainbow` (or `Gold`, `Diamond`, `Molten`) to see every pet in that mutation's colours.

To watch every pet's moving animation in a loop, zone by zone (the move it plays ridden, and the one it walks its pen
with), with pause, slow motion, frame by frame and a list of pets to mark for changes:

```bash
lune run tools/pet-moves
```

and open http://localhost:8767/ while it runs (Ctrl+C stops it). The poses are worked out by `Shared/PetAnimations`
itself, 30 times a second, and written into the page, so the page plays exactly what the game does.

Each pet is made of limbs (Body, Head, legs, wings, tail...) on one of a few shared skeletons: four legs, low and
four-legged, strider (four legs that bend: each leg's shin hangs from its upper leg at the knee, or behind at the
hock, so a hoof or paw folds up as it steps: the Moss Stag, Bear, Camel, Pharaoh Jackal, Sphinx, Reindeer, Woolly
Mammoth, Triceratops, Stegosaurus and Brachiosaurus), beast (a strider with a jaw hanging from its head, to snarl and
roar: the Frost Wolf, Sabertooth Cat and Chimera), three-headed (a beast whose two side heads, each with its neck,
hang from the body and move on their own: Cerberus), winged, dragon (four legs that bend at the knee and a pair of
wings), two legs, giant (two legs and two arms that bend at the knee and elbow: the Yeti, Treant and Lava Titan),
theropod (two legs, small arms and a tail: the raptor), tyrant (a theropod with knees and a jaw, for the T-Rex), six
legs, swimmer (fins and a tail; these float: a design drawn up off the ground is moved down onto it and floats that
much higher), eight tentacles, serpent (a chain of coils), or snake (a neck and head, and behind them a chain of eight
lengths on the ground, each hanging from the one before, drawn coiled so it can uncoil: the Titan Anaconda).
`Shared/PetRig` builds the Roblox model: every limb turns on a `Motor6D` at its joint, so pets that share a skeleton
can share their animations. A limb drawn with `limbPair` and a parent on the left (a left shin hanging from the left
leg) hangs its mirror image from the right one.

How pets move is in `src/shared/PetAnimations.luau`: for each skeleton, a few moves (Idle, Walk, Stomp, Hop, Crawl,
Swim, Slither, Run, and Roar for theropods, tyrants and beasts; Run is what a pet plays out of its pen, ridden or
running on down the runway, and hoppers have a HopRun and the centipede a CrawlRun; a design can pick a run of its
own with `run`: HeavyRun, GallopRun or FlyRun), each a set of waves that turn or shift its limbs. Winged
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
Showroom has them all. Its **Give all this zone's pets** button (2 Dec 2026, command `GiveZonePets`) puts one of
every pet in the zone picked (or the Titan Egg's titans) into your inventory, in the mutation and at the weight
picked, so you can complete and claim that zone's Index page (and win its saddle) for testing. They move as they would in the game; set a pet's `Move` attribute in the Properties window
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

## The game's icon and thumbnails

Pictures for the game's page on Roblox, in the bright, outlined look of popular Roblox thumbnails (a blocky player
front and centre with a big expression, a giant subject, sunburst skies), drawn from the game's own eggs and pets,
built by the same code the game uses, with no text in them (the owner's choice, 28 Nov 2026: Roblox shows the
game's name beside them anyway). They are in `thumbnails/`:

- Icons (512 × 512, the square picture in Roblox's game lists): `icon-ride.png`, **the main icon** (running on top
  of a huge rolling Lunar Dragon Egg, its glowing crescent moon to the front, that fills most of the picture, a
  giant T-Rex roaring at them from behind, in
  the Prehistoric zone: its warm-stone cliffs with fossils, monkey-puzzle trees and ferns, and giant footprints),
  `icon-run.png` (running from a giant
  T-Rex Egg), `icon-secret.png` (staring up at a glowing Kraken Egg) and `icon-pet.png` (riding a Lava Dragon).
- Thumbnails (1920 × 1080, shown small on Home page tiles and large at the top of the game's page):
  `thumb-ride.png`, **the main thumbnail** (the same huge egg in the middle and the T-Rex behind, great bones and
  more eggs rolling in the open ground on the left), `thumb-pet.png` (riding a Lava Dragon) and `thumb-secret.png`
  (the Kraken Egg).

They are made to work at every size Roblox shows them, after Roblox's guides: icons 512 × 512 (shrunk to about
150 × 150 in lists), thumbnails 16:9 at 1920 × 1080 and under 3 MB, with nothing that matters along the bottom edge,
where Roblox can lay the player count over a Home page tile. The main figures sit in the middle, clear of the
rounded corners. `tools/out/roblox-sizes-preview.png` (made on 28 Nov 2026) shows the main icon and thumbnail at the
Home page sizes and on the game page.

The player in every picture is the classic Roblox "bacon" avatar that fronts most Roblox thumbnails, dressed as in
the owner's references: Roblox's own Pal Hair (its real mesh and texture, in `tools/thumbnail-assets/`, whose README
says how they were taken from Studio) on the classic head, drawn a size up as thumbnails do, pale skin, a black
jacket hanging open over a bright blue shirt with a small dark logo, dark green striped trousers and chunky white
shoes, and a drawn face: a mischievous grin (half-lidded sideways glance, one eyebrow cocked, a lopsided toothy
grin) unless the scene calls for another (scared running from the T-Rex Egg, amazed at the Secret egg).

To draw them again after a change (to an egg's or pet's look, or to a scene in `tools/thumbnail-scenes.js`):

```bash
lune run tools/thumbnails
```

Then open http://localhost:8766/thumbnails.html in a browser. It draws every scene, each with a **Save PNG** button
that writes it into `thumbnails/`. `?scene=icon-run` shows one scene large, and `&save=1` saves it as soon as it is
drawn. `?scene=debug-lineup-3` stands a zone's eggs in a row and `?scene=debug-pets` the pets the scenes can use, for
choosing what to feature (those save into `tools/out`). Stop it with Ctrl+C.

How it draws: three.js renders each scene at one and a half times its size (once for the Neon glow, once for the
picture), draws a thick dark outline round the main figures from their silhouette, paints the sky behind and speed
lines and sparkles on top, and scales it down. (A `title` helper for chunky lettering is still in the page, unused.) The rider is drawn for the thumbnails only; in the game each
player is their own avatar. `?scene=debug-rider` shows the rider close up from four sides.

To use them: publish the game, then in Studio open **Game Settings > Basic Info** and upload the icon under **Game
Icon** and the thumbnails under **Thumbnails**. Roblox checks each picture before it shows.

## Performance

Built 30 Nov 2026 (owner: "the game lags pretty badly in later zones, as well as whenever the night/day cycle
change"). Measured before: every device drew all 253 lineup eggs on the runway (about 13,000 parts), the map was
about 103,000 parts with 92,000 of them casting shadows, a device kept every zone it had passed loaded, and at
nightfall every egg faded out in the same moment. The numbers are in `src/shared/Config/Performance.luau`.

- **Only the eggs inside the fog are drawn** (`EggController`). An egg has a model on a device only while the camera
  could see it: once its near end comes within the fog's end plus 40 studs, and it is put away again once it is 120
  studs past it (never further than 1,100 studs, about what a device loads of the map). Further off an egg is just
  numbers: where it is still comes from the shared clock, so riding, jumping, riders held on their eggs and the
  server's rules are unchanged; an egg out of sight is looked at every 8 frames to see whether it has come near.
  On the runway that is roughly 30 to 40 eggs instead of 253. Egg models are copied from up to 80 kept ready (one
  per kind and size), letting go of the one used longest ago when another is needed (it used to throw all 120 away
  and start again, and there are more sizes than that, so eggs were rebuilt from scratch almost every lap).
- **Nightfall**: only eggs within 500 studs of the camera fade out when they go; the rest are simply gone. The sun
  moves in steps of 0.05 hours (one every 2 seconds, `CycleClock.sunTime`) instead of every frame, and goes straight
  to midnight as the runway closes (the light still dims over the second), so each device works out its light and
  shadows again about once every 2 seconds rather than 60 times a second.
- **Zones unload behind you**: the Workspace's `StreamOutBehavior` is `Opportunistic` (`default.project.json`), so a
  device lets go of map parts beyond the streaming radius (1,024 studs) instead of keeping every zone it has passed
  until it runs out of memory.
- **Fewer shadows**: `MapService` turns shadows off on map parts thinner than 1 stud or smaller than 64 cubic studs,
  unless they have a face of 144 square studs or more (roofs, wide slabs): 45,000 shadow casters instead of 92,000
  in the zones. The plots and leaderboards get the same once every service has started, and so does anything added
  to the map later (a pen rebuilt for its next level).
- **The Ocean's water** draws and moves its rippling light only for a camera within 700 studs of it along the runway
  (`WaterController`).
- **Performance Mode** (Settings, Graphics). On the player's own device: no shadows and no bloom glow, the fog 20%
  closer in (so fewer eggs and less of the map), egg clouds at 40% and seen from 60% as far, eggs that go without
  fading, and the Ocean's light holding still (`PerformanceController`). It is a separate setting on phones and
  tablets (a touch screen and no keyboard, `Client/Device`), where it starts on, and on computers, where it starts
  off, so a choice on one does not follow the player to the other. A computer that runs below 30 frames a second for
  20 seconds (after its first 30) with it off is told once: "Game running slowly? Turn on Performance Mode in
  Settings".

The tests cannot measure frame rate: play through the later zones and a nightfall in Studio, and on a phone, to feel
the difference. `tools/out/measure-perf.luau` (not in git) counted the parts above.

## Project layout

```
default.project.json   How the folders below map into the Roblox place (read by Rojo)
docs/REQUEST.md        The agreed game design
src/shared/            ReplicatedStorage.Shared: config and math used by both server and client
  Config/                Zones, rarities, tuning numbers. Change game balance here.
src/server/            ServerScriptService.Server
  Config/                Server-only settings: who the admins are
  Logic/                 The rules of the game, with no Roblox objects, so they can be tested outside Studio
  Map/                   Builds the look of the map: zone scenery (Scenery, Along, Props, ZoneDressing), obstacle
                         models, the players' plots and each level's pen (PenModels), the hub's stations and the
                         cliffs round it
  Services/              Connect the rules to players, saved data, the map, and remotes; events, teleports,
                         the Model Showroom, the tutorial, and the admin panel's commands
src/client/            StarterPlayerScripts.Client
  HideOthers.luau        Hides every other player on this device, for the tutorial before the catch
  Controllers/           Egg drawing, riding and the riders' running animation (eggs and training sticks), HUD
                         updates, the shop and settings, pet animation, the lighting and the Ocean's moving water,
                         the tutorial, the pen and stick upgrade shows, admin flight, the admin panel
  Ui/                    The Fusion HUD; the Eggs and Pets panels; the Shop, Settings, Index and hub station
                         panels (Theme and Widgets hold the shared look; StudPanel, CardBits and PetPictures the
                         reference-style menus' frame, labels and 3D card pictures; KeyedList keeps list rows by
                         key, so a row is never rebuilt while its item stays); and the admin panel
tests/                 Automated tests (see below)
tools/                 egg-gallery.luau: a web page that shows every egg and pet model in 3D;
                       pet-preview.luau: a web page that stands a zone's pets on a Roblox-like stage;
                       pet-moves.luau (with pet-moves.html): a page that plays every pet's moving animation;
                       map-preview.luau: a web page that shows the map in 3D;
                       ui-preview.luau: a web page that sketches the HUD and its panels;
                       rider-preview.luau: a web page that shows riders running on a rolling egg or training stick;
                       export-models.luau: every pet and egg as Studio model files (.rbxm);
                       thumbnails.luau (with thumbnails.html and thumbnail-scenes.js): draws the game's icon and
                       thumbnails; thumbnail-assets/: the rider's Pal Hair;
                       index-paintings.luau (with index-paintings.html): paints the Index's zone pictures
paintings/             The Index's painted zone pictures, as uploaded to Roblox (see The Index)
thumbnails/            The game's icon and thumbnail pictures (see above)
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

- **Rule tests** check the game's rules and numbers directly (the Titan Egg's prices, chances, mutations and opening,
  the Index's pages and rewards, Sell (n) and fusing in `golemEgg.spec`; the server events in `events.spec`: the Titanic
  egg's size, stamina and odds, its laps, trampling and claim, meteors, knock-offs and magma eggs; config, egg
  movement, turning ridden eggs, the leap's air time, speed and steering (`leap.spec`), the ramp, the stamina ring, the
  runway cycle, riding,
  stamina, cracking, the banks, the endless last zone, the zones' widths and their light (under the sea, the
  Volcano's haze), each zone's egg cloud and how it scales with the egg (`eggDust.spec`), closures, shop prices,
  settings, luck boosts, the training
  stick's reps, bubbles, upgrades and rider's pose, packs, revives, offline earnings, the daily rewards, playtime
  gifts, Lucky Wheel and boosts, and the Obsidian Drake's egg (its odds, weight, Prehistoric zone, hatching and magma chance)
  (`rewards.spec`), the leaderboards' rankings
  and where they stand, the tutorial's steps and starter egg in `tutorial.spec`, and the upgrade shows' timings,
  the order a pen's fence comes up in and their cards' words in `upgradeShow.spec`), and that every
  egg and pet model exists, is unique and has nothing floating loose, and that every egg stays within its part
  budget. Pets have none. Every level of pen is built and checked against its part budget, the gate and the egg
  ground (`pens.spec`). Pets are also checked for the limbs their skeleton needs and their least detail by rarity.
- **Smoke tests** build the place with Rojo and run the real server and client scripts against a stand-in for
  Roblox Studio (`tests/studio.luau`). They catch misspelled properties and wiring mistakes, and check the map:
  every zone's studded ground, its walls changing height and walled in the whole way, the Ocean's water (riders pass
  through it) and each zone's dressing (only for show). Purchases are tested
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
