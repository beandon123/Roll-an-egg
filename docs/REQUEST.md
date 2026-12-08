# Roll an Egg

This is the agreed game design and build request. It is the source of truth for what gets built.
Items marked (decided) were confirmed by the game's owner; items marked (proposed) are defaults that can still change.

## Game Description
Genre: Skill-based obstacle runner + collect-and-hatch plot tycoon, with light PvP.

Core loop:
1. One long straight runway passes through six zones in order: Forest, Desert, Snow, Ocean, Volcano, Prehistoric.
   Anyone can go anywhere; deeper zones drop rarer, bigger eggs that need more stamina to hold on to.
2. The runway runs in 5-minute cycles: eggs drop and roll, then the runway closes for 10 seconds. Every egg without a
   rider disappears, every egg in a pen hatches 30x faster, and a fresh lineup of eggs starts.
3. Players run (or ride a pet) to the start of the runway and leap onto eggs. While riding they steer to dodge
   obstacles as stamina drains, staying on to fill the Claim meter. If their stamina is below the egg's requirement, they'll fall off before claiming it.
   If a rider runs out of stamina, the egg bounces slightly and cracks, and comes back at the start of its zone.
4. Another player can jump onto the same egg to challenge the rider -> a rhythm-tap duel graded Perfect / Great / Good / Poor;
   the better score wins. A winning challenger steals the egg and its progress, but must have the stamina to cover it.
5. Claimed eggs go straight to inventory. Players put them down anywhere in their pen; eggs grow over real time,
   including while offline, and players open them by hand once they're ready.
6. Hatched pets roam the pen, earn dollars, and double as rideable mounts. Rarer pets earn more and run faster.
7. Dollars (from pets, and from selling unwanted eggs and pets) buy upgrades (above all Max Stamina),
   stamina-boosting trails, and zone teleports -> hold on to bigger, rarer eggs deeper down the runway -> better pets.

Session length: 15-30 min target. First claimed egg in under 60 s, first hatch in about 2 min.

What makes it unique: a "rodeo on a rolling egg." Every ride is a race between your claim meter and your stamina while
dodging obstacles, and every time you leave an egg it cracks a little more. The runway is shared and live, so any
unlocked egg can be stolen mid-ride in a rhythm duel. The world changes as you roll deeper, and so does the prize:
Forest and Desert up to Mythic, Snow and Ocean up to Secret, Volcano and Prehistoric up to Eternal.
Original theme, art, and creatures.

## Target Audience
- Ages 8-14 (core 9-12) -> full under-13 compliance
- Casual players + light grinders; social through the shared runway, duels, and server events
- Platforms: Mobile-first (touch), PC (keyboard/mouse), Console (gamepad). VR not supported.
- Server size: 8 players / 8 plots

## Desired Features
### Runway & Zones
- [ ] One level, winding runway (10,200 studs long, 120 wide at the start; decided: flat and wide; decided: the runway
      itself winds between tall walls with gaps, like the owner's reference screenshots, straight and centred at
      every zone's start, built; this replaces the straight runway with winding walls, as the owner asked) holding
      six zones in order (decided): 1 Forest, 2 Desert, 3 Snow, 4 Ocean,
      5 Volcano, 6 Prehistoric (dinosaurs; added past the Volcano, decided); more zones added later (decided)
    - [ ] No end (decided): whatever the last zone is, it repeats seamlessly. Riders are quietly carried back one
          repeat at a time, and the haze in the distance means the end is never visible
    - [ ] Anyone can ride into any zone (decided); the scenery, music, and obstacles change zone by zone
    - [ ] Runway 140 studs wide at the start with walls down both sides, and a painted "START ZONE" where it leaves
          the hub (proposed, from the owner's reference screenshots; it was 120)
    - [x] The hub raised above the runway, with START ZONE painted along its edge and a short ramp down from it at
          the start of the runway (decided 4 Dec 2026, from the owner's references: "raise the hub above the runway,
          put a slight ramp like pictured", then, the same day, "the ramp you made is too big, use this reference and
          copy it. You cant walk on the actual ramp, its just where eggs come from, and players automatically jump
          when they go past the start zone"; built): the hub 6 studs above the runway and flat right to its edge, a
          pale stone kerb along it, the ramp 20 studs long and as wide as the runway, studded and checkered like the
          Forest's ground; the first zone's eggs roll down it, and stepping onto it launches a leap (the size
          decided 4 Dec 2026, the owner: "Size is right"; `Runway.HUB_RISE`, `RAMP_LENGTH`). The first ramp (10 high, 60 long, cut into the hub with START
          ZONE on it) was replaced the same day
    - [x] One or two eggs at the start of the first zone at all times (decided 4 Dec 2026: "make it so theres 1-2
          eggs spawning from the first zones starting point at all times"; built): whenever fewer than two eggs are
          on its first 120 studs, the next lineup egg leaves at once (at most one every 1.2 s), and none leaves while
          two are there (`Tuning.START_POOL`; the reach and gap proposed). The other zones keep "an egg leaves every
          zone's start at least every 4 seconds"
    - [x] The runway gets wider the further it goes (decided): "wider everywhere" (decided 23 Nov 2026, built), so
          the Ocean, the fifth zone, is about as wide as the snow in the owner's reference: 140, 180, 200, 260, 320,
          400 and 500 studs (it was 120 growing to 400); the walls step out at each gate, and the last zone stays at
          its width through its endless repeats (decided)
    - [ ] The runway gets longer the further it goes (decided): zones of 800, 2,000, 2,200, 2,400, 2,600 and 2,800
          studs, and the Prehistoric zone, which loops, 3,000 (decided 25 Nov 2026: "zone 1 800 studs, zone 2 ... 2000
          studs, every zone after should be this many studs; 2200, 2400, 2600, 2800, and prehistoric loops"; the
          Prehistoric zone's 3,000 carries the pattern on, decided 26 Nov 2026: the length of one lap before it
          repeats; built. They were 1,200, 1,740, 2,280, 1,880, 2,240,
          2,600 and 2,960); each zone's bends come round again every 650 studs or so, so the long zones wind as much as
          the short ones (built). Every zone still has a very wide gap on each side (in the short Forest, its first)
    - [x] The Ocean is under the sea, like the owner's reference (decided 23 Nov 2026, replacing "the Ocean stays a
          boardwalk"; built): a wall of water across the way in and the way out, which riders pass straight through
          (the water is purely visual, decided; no swimming or drowning), the surface overhead and water down both
          sides, blue rock walls like every other zone's, and on each device the fog closes in deep blue with a blue
          tint while its camera is under the water. The old boardwalk is shelved (built)
    - [x] Varying walls and gaps in every zone (decided 23 Nov 2026, built): blocky cliffs in sections of 48-112
          studs, each its own shape (terraces, one great cliff, or a lower wall in front of a towering one); an
          invisible wall all along both edges keeps leaps on the runway. (They were tall walls of about 46-54 studs,
          varying only slightly.)
    - [x] More layers and varying heights, and taller again (decided 24 Nov 2026, later; built): four or five layers
          to every bank, each block of a layer now and then a step higher or lower, one layer in three sections
          leaping up higher still; the wall beside the runway 34-86 studs high in the Forest (heights proposed)
    - [x] Towering walls, and zones that look "big" like the references (decided 24 Nov 2026: the walls of 23 Nov,
          14-36 studs, were "lowered far too much"; built): the wall beside the runway 30-66 studs high in the
          Forest, each zone's walls taller than the last's as it is wider (about 1.7 times as tall in the
          Prehistoric zone), faces of big checkered blocks, props on the ledges half as big again or more, the gate's
          sign raised to 120 studs and the night wall to 114 to go with them (heights proposed)
    - [ ] Fog like the owner's reference screenshots (decided): a bright, milky white-blue fog, crisp close by,
          the runway ahead fading into pale light; a soft blue at night. Pushed back to 260 studs, gone by 1,500,
          so the hub and its cliffs stay crisp like the owner's newer references (23 Nov 2026, built; the numbers
          are proposed. It was 80 and 900, thinned from 40 and 600 on 21 Nov 2026)
        - [x] The fog shows again on the runway (decided 26 Nov 2026: the owner found it "has either been reduced or
              isnt active anymore"; it was on, but from 260 to 1,500 studs it hardly showed on the winding runway, and
              ended past the 1,024 studs a device loads). The hub keeps its light fog; out on the runway it closes in,
              from 120 studs, lost in it by 650, changing over the first 160 studs past the start. The Snow's fog
              matches the runway's and the Volcano's haze is closer still (90 to 560). Built; distances proposed
    - [ ] Natural, fairly large gaps in the walls (decided), now open over a deep chasm with no railing (decided 25
          Nov 2026: falling off kills, see Death below; built; they looked out over a valley with a low railing
          across). Steering an egg into a bank bounces it back, costing stamina and slowing it for a moment (built)
        - [x] Some gaps much larger, "at least 3-4x larger than the current size" (decided 25 Nov 2026; built): about
              a third of the gaps, and always one of the first two on each side of every zone, are 180-300 studs long
              (ordinary ones stay 40-80) (amounts proposed)
    - [ ] Hub + all 8 plots at the start of the runway; players spawn at their plot (see Hub below)
    - [ ] Zone signposts show the stamina you'll want for that zone's eggs
        - [x] Replaced by an on-screen pop-up (decided 2 Dec 2026, from the owner's reference: "instead of physical
              signs at each zone, a pop up of information, the recommended stamina, title, emoji"; built,
              `Ui/ZoneBanner`, `Controllers/ZoneController`): coming into a zone, its name in gold-to-orange letters
              with its emoji on a dark band, and "Recommended: ⚡ 500 Stamina" under it. The arches with signs over each
              zone's start are shelved (`Zones.GATES`)
            - [ ] The recommended stamina is what the zone's easiest eggs need (proposed; the old signs showed the
                  range, "Eggs need 500 - 1.8K stamina"); it stays up 4.5 s and does not come back for the same zone
                  within 20 s (proposed); the emoji (🌲 🏜️ ❄️ 🌴 🌊 🌋 🦖) are proposed
- [ ] Teleport pads at the hub, one per zone, bought with dollars (decided)
    - [ ] Bought in order (Desert, then Snow, then Ocean, then Volcano, then Prehistoric); prices rise steeply so
          they track progress
          (decided; exact prices set during economy tuning)
- [ ] Each zone has an egg chute at its start; eggs roll on down the runway from there and keep their own zone's
      rarity and stamina requirement wherever they roll
    - [ ] Eggs appear on the ground at the start of their zone (no drop from above), roll straight down the strip,
          and leave a thick dust cloud behind them (decided: thicker and more obvious, built); they never leave the
          ground, except for one small bounce before cracking (decided)
    - [x] The cloud follows each zone's theme, is a bit more visible, and scales with the egg's size (decided 27 Nov
          2026: "dust and bubbles for ocean, white snow dust for snow area etc."; built, `Shared/EggDust`). A cloud
          and bits for each zone: earth and leaves (Forest), sand and grains (Desert), white powder and snow clumps
          (Snow), sand and fluttering leaves (Jungle), silt and rising bubbles (Ocean), grey ash and glowing embers
          (Volcano), dirt and pebbles (Prehistoric). The looks, how solid the cloud is, the particle caps (110 and 60
          a second), the radius-2 floor for tiny eggs and how far off it shows are proposed
- [ ] 8 eggs per zone, one per pet (decided). Deeper zones start at a higher rarity (decided):
    - [ ] Forest: 2 Common, 2 Uncommon, Rare, Epic, Legendary, Mythic
    - [ ] Desert: Common, 2 Uncommon, Rare, Epic, Legendary, 2 Mythic
    - [ ] Snow: 2 Uncommon, Rare, Epic, Legendary, 2 Mythic, Secret (no Commons)
    - [ ] Ocean: 2 Rare, 2 Epic, Legendary, Mythic, 2 Secret
    - [ ] Volcano: Rare, Epic, 2 Legendary, 2 Mythic, Secret, Eternal
    - [ ] Prehistoric: 2 Epic, 2 Legendary, Mythic, Secret, 2 Eternal (decided: one Mythic, one Secret, two Eternals)
    - [ ] A drop picks a rarity with the zone's odds, then one of the zone's eggs of that rarity (equal chance)
- [ ] Eggs: lineup rolled per zone at the start of each cycle, at sunrise; down-runway movement fixed by spawn time
      (decided); one lineup egg for every 62.5 studs of zone: 13 in the Forest, 19, 24, 30, 36, 42, then 47 in the
      Prehistoric zone. (Was one for every 75 studs, 11 up to 39, proposed with the
      bigger zones; then 20% more eggs, decided 22 Nov 2026, built)
    - [ ] Lineup eggs appear at the start of their zone a few seconds apart (5 s, or less in the longest zones so
          the whole lineup is out within one lap), roll towards the end of their zone, fade out a quarter of the way
          into the next zone, and appear at the start again, lap after lap, until the closure (decided). One that is
          claimed comes back on its next lap (proposed)
    - [ ] There is always an egg at the start of every zone to jump on (decided): whenever none has left a zone's
          start for 4 s, the zone's lineup egg due next leaves at once (built)
    - [ ] An egg takes 35 to 50 seconds to cross the Prehistoric zone, so the far end of a long zone has no eggs
          for the first part of every day. The cycle was lengthened from 3 to 5 minutes for this (decided): the
          lineup now gets right through even the longest zone twice a day
    - [ ] Mid-cycle drops: now and then an extra egg drops and rolls once. About one drop per zone every 25 s
          (20% more often than the 30 s first proposed, decided 22 Nov 2026, built). Ordinary rarities only: Secret
          and rarer eggs come from their own rolls (below; they were 10x rarer mid-cycle than at sunrise before)
    - [x] Secret and rarer eggs have rolls of their own, never the ordinary odds (decided 22 Nov 2026; built), in
          every zone that has an egg of that rarity:
        - [x] At sunrise, per zone: 15% Secret, 5% Eternal, 1.5% Divine (decided). One that comes up takes the place
              of an ordinary lineup egg and laps all day (proposed); each rarity is rolled on its own (proposed)
        - [x] By day: every 10 s while the runway is open, every such zone rolls a very small chance of dropping one,
              which rolls once; no cap, several can drop on one roll (decided). At normal luck, one somewhere on the
              runway every 2-3 cycles for a Secret, 8-12 for an Eternal, 35-40 for a Divine (decided; built as 2.5,
              10 and 37.5, shared out between the zones that have one). These targets are for the daytime rolls
              alone, on top of the sunrise chances (decided 22 Nov 2026): together about one Secret every 4 minutes
              and one Eternal every 20 on the runway. Rolls stop when the closing warning starts, 27 a day (proposed)
        - [x] Server luck raises both chances (decided): in full for Secrets and Eternals (proposed); for Divines x2
              luck counts as x1.5 and x4 as x2.5 (decided 22 Nov 2026). A test keeps every rare rarity, even at the
              strongest luck, rarer than the one before it at normal luck
        - [ ] Divine: the rarity exists since 29 Nov 2026 (the Golem Egg's Fortress Golem); the runway numbers are in
              the config, waiting for a zone with a Divine egg (exceptionally rare)
    - [ ] Rolling eggs leave a thick cloud of dust in their wake (decided), themed for each zone and as big as the
          egg (decided 27 Nov 2026, built; see above)
- [ ] Egg lifecycle
    - [ ] Never jumped on: fades out a quarter of the way into the next zone (decided); a ridden egg rolls on past
          that line and fades once its rider leaves it
    - [ ] Rider ran out of stamina: bounces slightly, cracks and splats; the same egg comes back at the start of its
          zone ~5 s later (decided)
    - [ ] Left by its rider any other way (jumped off, died): keeps rolling, free for anyone
    - [ ] At each runway closure, every egg without a rider disappears; ridden eggs stay and keep rolling (decided)
    - [x] An egg flickers before it disappears (decided 22 Nov 2026; built): a riderless egg blinks out and back for
          its last 2.5 s before its fade line (where a lineup egg goes to come back at the start of its zone), and
          every riderless egg does the same before the runway closes; slowly at first (3 blinks a second), faster and
          faster to 9. Only eggs within 500 studs of the camera flicker; further off they just fade (proposed)
- [ ] Rarities: Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Eternal (decided) + Titan Egg (event) + Robux egg
    - [x] Rarer eggs are bigger and need more stamina (decided). An egg's size comes from its weight, and rarer eggs
          are a bit bigger on top of that (decided 27 Nov 2026: "rarer eggs should be a bit bigger on top of weight";
          built: x1 Common up to x1.4 Eternal, proposed). See Weights below
    - [ ] Readable from a distance: zone-themed shell + rarity color/glow/particles + size; icon/shape for colorblind players
    - [ ] Secret and Eternal pets show as "???" in the collection book until hatched (proposed)
    - [ ] On-screen message for every player when a Secret or Eternal egg spawns, saying what and where: just
          "Secret spawned in Volcano!" (decided 22 Nov 2026, built; was "Secret egg has spawned in Volcano!"); no
          message for anything below Secret (decided). Shiny white text along the top of
          the screen, up for 5 s, each new one on a line beneath any still up (decided, built: the time it spawned is
          no longer shown), with a sparkle sound so the whole server notices (decided, built)

First-pass egg tuning by rarity (same in every zone; adjust in playtests). The Size column is no longer used: an
egg's size comes from its weight since 26 Nov 2026 (see Weights):

    Rarity     Size   Claim time  Roll speed  Pet speed (Forest -> Prehistoric)  Duel (beats @ tempo)
    Common     1.0x   5 s         44 st/s     48 -> 85 st/s                      6 @ 90 bpm
    Uncommon   1.1x   7 s         50 st/s     55 -> 97 st/s                      6 @ 100 bpm
    Rare       1.25x  9 s         56 st/s     62 -> 110 st/s                     8 @ 110 bpm
    Epic       1.4x   12 s        63 st/s     69 -> 122 st/s                     8 @ 125 bpm
    Legendary  1.6x   15 s        69 st/s     76 -> 135 st/s                     10 @ 135 bpm
    Mythic     1.8x   18 s        75 st/s     108 -> 191 st/s                    10 @ 150 bpm
    Secret     2.0x   22 s        81 st/s     137 -> 243 st/s                    12 @ 160 bpm
    Eternal    2.3x   26 s        88 st/s     168 -> 298 st/s                    12 @ 170 bpm

    Roll speed (decided): depends only on rarity, never on the zone (every Mythic egg rolls at the same speed). The
    base (Common) was made 50% faster than the first pass (18 -> 27 st/s), then 30% faster again (27 -> 35 st/s,
    decided 22 Nov 2026), then 25% faster again (35 -> 44 st/s, decided 24 Nov 2026, built), and rarer eggs roll up
    to 100% faster than that (Eternal 88 st/s), in even steps.
    Pet speed (decided 22 Nov 2026, built): every pet runs 20% faster than an egg of its rarity rolls, plus its
    mutation's small bonus; Mythic pets then 50% faster again, Secret 75% and Eternal 100% (decided 23 Nov 2026,
    built); and each zone's pets 10% faster than the zone before's of the same rarity (decided 24 Nov 2026, built: a
    Forest Mythic pet 108 st/s, a Desert one 119). The eggs' 25% speed-up is for eggs only (decided 24 Nov 2026):
    pets are measured against the egg speeds from before it (a Common 35 st/s up to an Eternal 70). But every pet
    outruns eggs of its rarity (decided 24 Nov 2026; built: at least 10% faster than they roll now, proposed), which
    lifts the Forest's pets up to Legendary: a Common pet 48 st/s, a Common egg 44. With each egg speed-up, the leap
    off the hub (now 66 st/s, half as fast again as a Common egg), steering (Agility 53) and the server's mount
    tolerance (39 studs) were scaled up to match (proposed).

First-pass stamina requirement per egg (base Max Stamina 100; Desert baseline 500 decided, rest proposed):

    Zone        Common  Uncommon  Rare    Epic    Legendary  Mythic   Secret   Eternal
    1 Forest    50      80        120     200     350        450      -        -
    2 Desert    500     650       850     1,100   1,400      1,800    -        -
    3 Snow      -       2,500     3,200   4,000   5,000      6,200    7,500    -
    4 Ocean     -       -         12,500  16,000  20,000     25,000   30,000   -
    5 Volcano   -       -         55,000  70,000  85,000     100,000  125,000  150,000
    6 Prehist.  -       -         -       200,000 250,000    320,000  400,000  500,000

    Riding drains 80% of the egg's requirement over its claim time; bumps cost extra.
    Meeting the requirement leaves a 20% buffer for mistakes; below it, you fall off before the claim finishes.

### Hub (decided; based on the owner's reference screenshot)
- [ ] One plaza behind the start of the runway, walled in (built):
    - [ ] START ZONE pad where the runway leaves the hub (built)
    - [ ] Trails stall on the left and Sell stall on the right (seen from the start zone), facing each other across
          the plaza near the start zone (built; the reference's "Auras" stall became the Trails stall, "Sell Dinos"
          became just "Sell")
    - [ ] Fuse machine in the middle, behind the two stalls, in front of the back row of pens (a golden "?" egg in a
          glass chamber) (built)
    - [ ] The 8 plots (decided, built): 4 across the back of the plaza, gates facing the runway, and 2 down each
          side, gates facing across the plaza (earlier layouts had 4 a side, and 3 a side with 2 at the back)
    - [ ] Terraced cliffs surround the hub on both sides and at the back, like the owner's reference: five rounded
          tiers of pale stone, each topped with thick grass hanging over its edge, with bushes, rocks and trees on
          the ledges; the way out is the runway (decided, built; they replaced sharp low-poly mountains)
- [x] The look of the owner's two newer references (decided 23 Nov 2026: "mimic the feel of these images" in
      colours, ground textures and brightness; built, in the game's own style):
    - [x] The plaza and the plots' grass: bright green studded plastic checkered in 8-stud squares of two greens,
          lined up across the whole hub (built; replaces the grey cobblestones and rough grass). The brick path up
          the middle is gone (decided 23 Nov 2026)
    - [x] Pens have sandy, studded floors like the reference's (built; they were grass)
    - [x] Cliffs: pale stone checkered block by block in two greys, under bright studded grass (built)
    - [x] Brighter, more saturated light: sky light fills the shade, a gentle colour grade (+12% saturation, +5%
          contrast), and the fog pushed back (built; amounts proposed)
    - [x] The runway's zones get a visual upgrade too (decided 23 Nov 2026, built): every zone in the same studded,
          checkered style, each in its own colours, after the owner's reference screenshots (the dinosaurs in them
          ignored; looks redrawn in the game's own style):
        - [x] Snow like the owner's first reference: white and pale blue studded ground with frozen ponds, icy blue
              checkered cliffs under deep snow, frosted white pines, great glassy ice crystals (built). It was far too
              bright (24 Nov 2026): softer whites and deeper blues, and on each device the light turned down a little
              and cooled through the zone (built; amounts proposed)
        - [x] Jungle like the second: a sandy studded floor patched with grass, brown earth cliffs under thick bright
              grass, blocky trees, vines strung across the runway from bank to bank, heaps of purple rocks (built). The
              vines looked like wires and hung far too low (24 Nov 2026): now 3-4 studs thick, thick with leaves, never
              lower than 46 studs, further apart (built)
        - [x] Ocean like the third and fourth: see "The Ocean is under the sea" above; stepped blue rock pillars,
              kelp and coral, light rippling over a pale blue seabed, a string of flags at the way in (built). The water
              had no texture or movement and the way in looked "just like a blue wall" (24 Nov 2026): its walls and
              surface now carry a drifting net of light and swaying bands of light, with wave crests bobbing along the
              top of each wall and foam where it meets the runway (built, moved on each device). Then made like the
              owner's second reference (24 Nov 2026; built): clear water you can see into, a net of thin light lines in
              cells kept within each face (rings had spilled over the edges), and the roof clear water too instead of
              a solid light blue layer
        - [x] The underwater tint and fog look good (decided 25 Nov 2026)
        - [x] No strange triangles on the water's roof, and no water "clipping over itself" (decided 25 Nov 2026;
              built): the wave crests along the top of each wall are gone; the roof is flat tiles square to the world
              that meet edge to edge (tiles turned to follow the bends had overlapped in triangles, the light doubled
              over itself); the water down the sides meets end to end; and each device shows the light only on the
              faces it is looking at from their own side of the water, so from outside you see the wall's net and not
              the roof's through it, and from inside the roof's and the walls' inner faces
        - [x] The Ocean's obstacles are stones, shipwrecks and an anchor, and no clams (decided 25 Nov 2026: "i dont
              like the clams, it should really just be varying stones and maybe a couple different looking
              shipwrecks, maybe an anchor"; built): stepped sea rock pillars, piles of sea stones and great sea rocks
              (each in one of four stone colours), the old shipwreck on its side and a sunken ship's bow nosed up out
              of the sand, and an old iron anchor with its chain, all with barnacles and weed. Coral, kelp and giant
              clams are shelved as obstacles (coral and kelp still grow on the banks; sea stones replace the clams
              there)
        - [x] Volcano like the fifth: dark grey studded ground split by glowing branching cracks, dark cliffs with lava
              pouring down them, trees of glowing orange leaves, lava cones, smoke, a warm haze in the air (built).
              Turned down, a bit too bright (24 Nov 2026): darker ground and rock, a darker smoky haze and the light
              lowered a little on each device (built; amounts proposed)
        - [x] Prehistoric, with no reference ("big": large fauna, rocks): the tallest cliffs of all, warm stone with
              fossils in them, giant footprints across the ground, giant trees, ferns, rocks and bones (built). The
              giant dinosaurs behind the cliffs were tried and removed (decided 24 Nov 2026)
        - [x] Forest and Desert in the same style, with no new reference: bright green and sand (built; proposed)
        - [x] The ground markings (ponds, grass patches, cracks, footprints) are decoration only (decided 23 Nov 2026)
        - [x] Obstacles restyled to the references, with the kinds that don't fit shelved (decided 23 Nov 2026,
              "replace some"; built): ice crystals (Snow), heaps of purple rocks (Jungle), kelp and stepped sea rock
              pillars (Ocean), lava cones (Volcano), giant rocks (Prehistoric); shelved: snowmen, ice boulders, bamboo,
              temple ruins, barrels, obsidian spikes and crags (and the Prehistoric zone's borrowed giant stumps and
              outcrops)
        - [x] Obstacles vary in size more, can be larger, and are slightly less dense (decided 24 Nov 2026; built):
              each from 0.8 times its kind's size to about twice it, most near the small end, the big ones taller too;
              rows every 66-92 studs (they were 54-74) (amounts proposed)
        - [x] Some large obstacles even larger in some areas (decided 24 Nov 2026; built): two colossal stretches of
              260 studs in every zone, each row there led by one of the zone's big obstacles at 1.3-1.9 times the
              biggest they get elsewhere (at most 60% of the runway's width), with extra room around those rows (amounts
              proposed)
        - [x] Smaller obstacles in the first three zones, so riders can dodge them (decided 25 Nov 2026: "they take
              up nearly the whole lane, players still need to be able to evade them, although large obstacles work
              well in later zones, 4 and past"; built): in the Forest, Desert and Snow no colossal stretches, nothing
              bigger than its kind's usual size range (0.8 to about 1.3 times), nothing wider than a fifth of the
              runway, and every row leaves at least half the runway open in one gap (amounts proposed). The Jungle on
              keeps the big and colossal ones
        - [x] The Snow's and the Volcano's obstacles slightly bigger (decided 25 Nov 2026: "snow can use slightly
              bigger obstacles, theres space, volcanos can be slightly bigger as well"; built): each 1.25 times the
              size it would be elsewhere (`scale`, amount proposed), the Snow still within the small zones' limits
        - [x] Giant trees in the Prehistoric zone, "wide and tall" (decided 25 Nov 2026; built): a massive studded
              trunk on buttress roots, a crown of branches, leaf clumps and layered leaf slabs far overhead, vines and
              ferns; about 16 to 42 studs across and 70 to 160 tall, the bigger the taller, and up to about 80 across
              and over 250 tall in the zone's colossal stretches (sizes proposed)
- [ ] Each station opens its panel from a prompt (tap on mobile, E on keyboard, X on gamepad); walking away closes it
      (built)
- [ ] Final art for the stalls and fuse machine (built from parts: market booths with decks, carved posts, striped
      awnings with pennants, framed signs, lanterns and themed displays; a glass-chamber fuse machine on gold-trimmed
      steps with gears, lamp pillars and glowing pads)

### Hub Stations
- [ ] Trails stall (decided; built): buy trails with dollars; the equipped trail streams behind your character and
      multiplies your Max Stamina while equipped
    - [ ] Bought once, kept for good; one equipped at a time; a newly bought trail is equipped unless the current one
          boosts more (proposed)
    - [ ] Nine trails (decided), from simple to spectacular, each boosting more; prices are first-pass (tune with
          the economy):

          Lvl  Trail       Rarity      Price    Max Stamina  Looks
          1    Leaf        Common      $100     x1.5         a plain ribbon
          2    Sunbeam     Common      $1K      x2           a glowing ribbon
          3    Sandstorm   Uncommon    $7.5K    x3           + dust
          4    Bubble      Uncommon    $50K     x4           + bubbles
          5    Frost       Rare        $300K    x6           + a halo and snowflake sparkles
          6    Ember       Epic        $2M      x9           + embers and a light
          7    Thunder     Legendary   $15M     x13          + sparks
          8    Galaxy      Mythic      $100M    x18          + stars
          9    Rainbow     Eternal     $750M    x25          a wide rainbow, white halo, rainbow stars, light

    - [x] The stall's panel: the shared panel look with a card per trail in a row that scrolls sideways; the cards
          follow the owner's second reference (decided 21 Nov 2026, replacing the "Auras" cards; built): a bright
          card in the colour of the trail's rarity (green Uncommon, blue Rare ...; a soft rainbow for Eternal,
          decided 21 Nov 2026, though the owner may change it later), the name and rarity in chunky white letters, a
          big 3D picture of a blocky runner in the trail's colours with the trail sweeping out behind it, "xN
          Stamina", and a big button
    - [x] Cards in the style of the owner's "Auras" reference (decided 22 Nov 2026, after two richer versions
          the owner found "too cheap", then "washed out and plain"; built in Ui/TrailCards, in the game's own
          art): a flat, bright card in the trail's own colour (not its rarity's; proposed colours per trail, a
          turning rainbow for Rainbow) with a grid of little raised squares and a dark outline; the name in white;
          "Lvl N" (its place in the row, proposed) and the rarity word in the rarity's colour; a cream picture box
          with a dark edge holding the runner all in the card's colour, its trail in its real colours, and
          twinkling sparkles; "xN Stamina" on a dark see-through strip; a chunky button with slanted light stripes
          (green to buy or Equip, grey until affordable, gold when equipped); a gold outline on the trail worn
    - [x] The runner in the picture drawn like the reference's figures (decided 22 Nov 2026: the plain blocks
          looked flat and washed out; built): saturated, every block outlined in dark lines, lit hard (bright top
          and chest, deep coloured shadows), a dynamic running pose, and the trail still plainly visible, curling
          out beside it as a bold ribbon. The Rainbow card's runner is gold (proposed)
    - [x] As close to the reference as possible (decided 23 Nov 2026; built): a flame aura in the runner's own
          colour round it like the reference's (a band hugging its outline and tongues of flame licking up all
          round, outlined in a deep shade), raised squares with a light edge on the cards and picture boxes, and
          the Trails panel itself restyled like the reference (charcoal studded body, pale lavender title bar,
          lightning bolt, square red close button, near-black outlines, lavender scroll bar). Only this panel; the
          other panels keep the shared look
    - [x] The reference's background, title bar, colours and lettering too (decided 23 Nov 2026; built): the
          lavender title bar outlined in navy, wider than the body and over its top edge, "TRAILS" in big white
          block letters, a red "X" in a lavender frame; a dark slate studded body; no small print under the cards;
          block letters (GothamBlack) on the cards' level line, stamina strip and button; the reference's rarity
          colours (magenta Epic, orange-gold Legendary, red Mythic); the stamina strip in a dark shade of the card
    - [x] Trails keep boosting Max Stamina, not Speed as on the reference (decided 21 Nov 2026)

    - [ ] Trails stack with Max Stamina bought in the shop and its doublings (built: (base + bought) x doublings x
          packs x trail)
    - [x] Two more trails come in the shop's packs, as each pack's "aura" (decided 21 Nov 2026: the reference's
          auras are trails here; built): the Molten Trail (Epic Pack: glowing lava cooling to obsidian, embers, x5)
          and the Crystal Trail (Super Pack: white, cyan, blue and pink glass, sparkling, x8) (looks and boosts
          proposed)
    - [x] No trail is pack-only (decided 22 Nov 2026; built): the packs' two trails are sold at the stall too,
          priced by their boost (proposed: Molten $125K between the x4 and x6 trails, Crystal $1M between the x6 and
          x9), and the stall lists all eleven cheapest first. They keep their Mythic and Secret rarity
- [ ] Sell stall (decided): sell eggs you don't want, for dollars (built); pets sell there too (built 29 Nov 2026),
      and no longer from the Pets tab (decided 29 Nov 2026)
    - [ ] Eggs: sell 1 or all of a kind; an egg is worth half its stamina requirement (proposed: Forest Common $25,
          Desert Mythic $900, Volcano Eternal $75K)
    - [x] Looks like the owner's "Sell Dinos" reference (decided 29 Nov 2026: "the sell area and fuse area should
          look like this as well"; built): "Sell Pets", a lime title bar, Sort By Value / Rarity, Select All, cards of
          the pets out of the pen and the eggs carried (name, rarity, mutation and size, 3D picture, $/s, price), picked
          by tapping, then "Total Value" and "Sell (n)" sell them together. Pets in the pen and the ridden pet are not
          listed (the reference: "equipped in your pen cannot be sold"). Pets and eggs are on tabs of their own at
          the same stall (decided 2 Dec 2026: "Eggs and pets should both be sellable at the same kiosk, but have
          separate tabs"; built): **Pets (n)** and **Eggs (n)** over the cards, the title "Sell Pets" or "Sell Eggs",
          and changing tab drops the picks
- [ ] Fuse machine (decided): put in 3 of the same pet -> get an egg of that pet, which usually hatches one size
      bigger; it consolidates small pets into bigger ones and clears spare pets out of inventories
    - [ ] Exactly 3 pets of the same species (decided): 3 Woolly Mammoths, never a Mammoth and a Dolphin
    - [ ] Variants and sizes can be mixed (decided)
    - [ ] Variant (decided): each pet put in passes on its variant with a 1 in 3 chance
          (1 Gold + 2 Normal -> 33% Gold; 3 Gold -> 100% Gold)
    - [ ] Size (decided): each pet put in has a 1 in 3 chance to set the size; the result then grows one size from
          it, for sure up to Big and less often after that; if it does not grow it keeps that size:

          Three of      Come out
          Tiny          Small 100%
          Small         Normal 100%
          Normal        Big 100%
          Big           Huge 90%, else Big
          Huge          Giant 80%, else Huge
          Giant         Colossal 70%, else Giant
          Colossal      Titanic 60%, else Colossal
          Titanic       Titanic (the biggest)

          Mixed sizes: 1 Tiny + 2 Normal -> Small 33% or Big 67%; 1 Big + 2 Normal -> Huge 30% or Big 70%
    - [ ] The variant and size rolls are independent (proposed)
    - [ ] The egg always hatches that species (decided), with the rolled variant and size; it takes that rarity's
          hatch time and its result stays hidden ("?") until it hatches (proposed)
    - [x] Switched on (built 29 Nov 2026), with the look of the owner's "Fuse Machine" reference (decided 29 Nov
          2026): three slots with "+" (a picker of the pets out of the pen, the same kind once one is in), pipes to a
          "?" box showing the odds, and "3 Pets Left" / "Fuse!". The egg goes to the inventory carrying its rolled
          mutation (Hatchery hatches it in it). Pets in the pen, the ridden pet and golems (no egg of their own) can't
          go in (proposed)
    - [ ] A fused pet's weight (proposed 29 Nov 2026): the weight of the pet that set the size if it did not grow;
          if it grew, a random weight within the new size (log-even)

### Training Stick (decided; built)
- [ ] Every player has a training stick in front of their plot, like the owner's reference "machine" (decided): they
      walk up to it and roll on it to build stamina, as long as they like (decided). Placed in the plaza on the other
      side of the gate from the green button, with a sign at its front corner (proposed)
- [ ] Rolling is birling (decided): the player runs on the spot on top of the roller while it spins under them,
      with the same running animation as riding an egg (decided), sprinting during a 2x boost (proposed); the roller
      sits over a wooden trough of water (proposed); jump or a Stop button to get off (proposed)
- [ ] 1 stamina 4 times a second at the first tier, with a "+1" over the player's head (decided); it adds to Max
      Stamina for good, through the player's doublings and trail like the rest of it (proposed: the number shown is
      what was really added)
- [ ] A "2x" bubble pops up every few seconds; tapping it gives a 1.5 s boost of double stamina (decided). Every 2.5
      to 5 s, up for 2.5 s (proposed)
- [ ] Upgradeable with dollars, and with Robux in the shop as well (decided); also from the sign beside it
      (proposed)
    - [x] An animation every time the stick is upgraded, made to look excellent (decided 5 Dec 2026, with the pen's;
          built, the look and timings proposed; README "Upgrade shows"): a flash, a shockwave and a fountain of water
          from the trough, a beam of light, and the new roller rising out of the water spinning, its posts beside it,
          landing on its axle with a splash and sparkles; a banner over it. On the owner's screen a big "STICK
          UPGRADED!" card (the tier's name in its colour, its level, what a roll gives; confetti) in place of the
          purchase message. A rider on it at the time stays on. No sound yet
- [ ] Eight tiers to start, each dearer, stronger and better-looking (decided): Stick, Plank, Short Log, Tree Trunk,
      Metal Pipe, Steel Girder, Marble Column (decided), Rainbow Crystal (proposed). First-pass numbers (proposed;
      tune with the economy):

          Lvl  Tier             Rarity     Per rep  Price    Robux
          1    Stick            Common     +1       free     -
          2    Plank            Uncommon   +2       $500     29
          3    Short Log        Rare       +5       $5K      59
          4    Tree Trunk       Epic       +12      $50K     99
          5    Metal Pipe       Legendary  +30      $500K    179
          6    Steel Girder     Mythic     +75      $5M      299
          7    Marble Column    Secret     +200     $50M     499
          8    Rainbow Crystal  Eternal    +500     $500M    799

### Runway Cycle (decided)
- [ ] Every 5 min the runway closes for 10 s, then a new cycle starts with a fresh egg lineup (decided: 5 minutes,
      up from 3, with the bigger zones)
- [ ] Each cycle is one day and night (decided): a day of 4 min 50 s while the runway is open, then a night of 10 s,
      which is the closure (decided; night used to be the last ~30% of the cycle)
    - [x] Day the moment the night's 10 s are up, with no dawn, and broad daylight all day (decided 21 Nov 2026;
          built: the sun crosses from 9 to 4 o'clock); night falls in 1 s as the runway closes (proposed)
    - [x] Night not that dark (decided 21 Nov 2026; built): a moonlit midnight with bright blue ambient light and a
          little extra exposure
    - [x] A wall rises across the mouth of the runway for the night (decided 21 Nov 2026, from the owner's
          reference; built): a big white wall just past the start zone, its ends tucked into the banks, with a moon
          in the clouds and the seconds until day ("7s") on both faces; it springs up out of the ground as night
          falls, is solid so nobody sets off while the runway is closed, and is gone the moment day comes. Each
          device raises its own from the shared clock. Tall, covering most of the entrance (decided 21 Nov 2026;
          built: 136 x 60 studs, just behind the Forest's gate sign, its top just under the sign board)
- [ ] 10 s on-screen warning before each closure (proposed)
- [ ] At closing: every egg without a rider disappears; anyone riding stays on and keeps going; players stay on the track
    - [ ] An egg that loses its rider during the closure disappears too (proposed)
- [ ] During the 10 s closure every egg in the server hatches 30x faster (10 s = 5 min of hatch progress)
- [ ] No runway timer or zone name across the top of the HUD (decided: removed); a short message when the runway is
      about to close, and when it closes (built). (A zone's name now pops up for a few seconds as the player comes
      into it, decided 2 Dec 2026; see Runway & Zones)

### Walking
- [x] Everyone walks at 32 studs a second (decided 4 Dec 2026: "Give all players 32 speed base"; built,
      `Tuning.WALK_SPEED`, `Logic/WalkSpeed`), 64 with the x2 Speed pass (see Monetization). An admin's pick on the
      admin panel wins over both, for testing

### Riding & Claiming
- [ ] Mount: anyone can jump onto any egg (decided) -> riding pose; one rider per egg (the Titan egg too, decided
      1 Dec 2026: others will be able to duel for it once duels exist); the server decides who landed first
    - [ ] While a player is in the air, a red circle around an egg shows which one they are going to land on
          (decided); it follows where their jump is heading
    - [ ] No pixel-perfect landings (decided): once a jumping player gets close to that egg they are drawn onto it,
          like a magnet (no visible tether); the circle tightens when it has hold of them
    - [x] Never while on a pet (bug fix, 25 Nov 2026; built): the owner got stuck hovering over an egg on their pet,
          the magnet holding them there, pet and all, too high to get on it. The circle and the magnet now leave a
          pet rider alone, even one in the air off the top of an obstacle; they jump off their pet first
    - [ ] The egg's stamina requirement is shown on it; below it, you'll fall off before claiming (decided)
- [ ] Riding is steering only (decided): move left/right across the runway width to dodge obstacles; no taps while riding
    - [x] Turning eggs (decided 4 Dec 2026: "players should also be able to steer and rotate eggs, if they so chose to
          turn around they should. However, eggs and pets as well, should automatically accerelate whenever on the
          runway, so yes players can always steer, but their pet and egg would always be moving forwards. This would
          not apply in the hub, players can still ride pets freely there"; built): a ridden egg always rolls forward
          at its own speed, the way it faces, and the rider turns it toward where they steer (as when walking: the
          way they push, from the camera), up to 200 degrees a second, right round if they like (replacing
          sideways-only steering). At a bank it bounces off, turned away from it; rolled back up the ramp to the hub's
          edge it turns round. Let go, it rolls on straight down the runway from where it was (`Tuning.EGG_TURN_RATE`)
    - [x] Pets always run forward on the runway (decided 4 Dec 2026, as above; built): past the START ZONE a
          ridden pet runs on the way it faces, turning toward where its rider steers (260 degrees a second,
          `PET_TURN_RATE`); at the hub it is ridden freely, like walking
    - [ ] Agility upgrade increases steering speed (not built; turning is the same for everyone)
- [ ] Stamina drains while riding (see table) and regenerates on foot or on a pet
- [ ] Claim meter fills while you stay on; 100% = "CLAIMED!" -> egg goes straight into the inventory
    - [ ] The rider stays on and keeps rolling on the claimed egg, just for show (no stamina cost, can't be thrown off),
          until they jump off; it then disappears; nobody else can get on it (decided)
- [ ] Obstacle tiers (decided: no hazard on the runway kills, they only slow you or drain stamina): Bump (lose a
      little stamina + wobble) / Crash (lose more stamina, and the egg slows for a moment) / Slow (lava and tar: the
      egg slows for longer, a little stamina lost; players riding a pet wade through slowly) (built)
    - [x] Running into an obstacle slows anyone and costs stamina, on an egg or on a pet, and the obstacle shakes and
          then disappears (decided 26 Nov 2026: "they temporarily should slow anyone and take a hit to the players
          stamina that run into them, they should also shake and then disappear after being hit, regardless whether
          on an egg or riding a pet"; built). Every tier slows now, a Bump too (0.6 s, proposed). The egg rolls on
          through it, slowed, instead of being knocked aside
    - [x] Mud, lava and tar pools shake and disappear when hit too, like every other obstacle (decided 26 Nov 2026:
          "Pools vanish too"; built)
    - [x] A knocked obstacle shakes for 0.45 s, sinks into the ground in a puff of dust as it fades over 0.35 s, is gone
          for everyone, and rises back 30 s after the hit (built; the times proposed). Out of everyone's way from the
          hit until it is back
    - [x] Obstacles are solid to nobody, so a pet never climbs onto one or is launched into the air off one (the
          owner saw pets "go right over them, sometimes even being launched in the air", 26 Nov 2026; built). The
          rules spot every hit instead
    - [x] Eggs nobody is riding roll straight through obstacles, as if they were not there (decided 2 Dec 2026: "Eggs
          shouldnt move out of the way of obstacles while not being ridden, any unridden eggs would simply clip
          through obstacles"; built): they neither steer round them nor knock them, however heavy. Only riders, on
          eggs or pets, run into obstacles. Steering round them is shelved (Config/Obstacles RIDERLESS_PASS_THROUGH)
    - [x] Climbing onto an egg halfway through an obstacle costs nothing: the obstacle the egg is in does not count for
          that ride (proposed; built), so nobody is hit the moment they get on. One it has not reached yet still counts
    - [ ] Zone-themed obstacles fitting each zone's terrain (decided), in rows across the runway, every row
          leaving a gap for the biggest egg; eggs without a rider roll straight through them (decided 2 Dec 2026,
          below; they steered round them on their own before). Built so far:
          Forest: fallen logs, stumps, bushes, toadstools (Bump), boulders, trees, giant stumps, rock outcrops (Crash);
          Desert: cacti, tumbleweeds, skulls (Bump), sandstone rocks, buttes, sand geysers (Crash);
          Snow: snowdrifts (Bump), frosted pines, ice crystals, walls of ice blocks (Crash);
          Jungle: giant leaves (Bump), jungle trees, heaps of purple rocks, giant flytraps (Crash), mud (Slow);
          Ocean: stepped sea rock pillars, piles of sea stones, great sea rocks, shipwrecks, sunken ships' bows,
          old anchors (Crash; coral, kelp and snapping giant clams shelved, 25 Nov 2026);
          Volcano: basalt, smoking rocks, lava cones (Crash), lava pools, lava bursts (Slow); Prehistoric: giant
          ferns, dinosaur skulls (Bump), giant ribcages, mossy boulders, giant rocks, giant trees (Crash), tar pits
          (Slow)
          (restyled to the owner's newer references, 23 Nov 2026; the rest shelved). Big obstacles like the owner's reference screenshots (decided, built).
          Geysers, flytraps and lava vents go off now and then and warn first; still to come: rolling logs,
          swinging vines, giant snowballs, ice patches, crashing waves, falling rocks, stampeding dino herds
- [ ] Leaving an egg (decided)
    - [ ] Eggs only bounce and crack when the rider runs out of stamina ("loses their balance"); see Egg lifecycle
    - [ ] Any other way of leaving an unclaimed egg leaves it rolling on the ground, and anyone can jump on (claim
          progress starts from 0)
- [x] Leaps last at least 5 seconds (decided 4 Dec 2026: "the jumps must last at least 5 seconds, and players have
      to be able to actually reach the eggs"; built): a leap is 5.2 seconds in the air from the runway's height
      (higher off an egg), with 7.5 to land on an egg. The magnet reaches 36 studs up, and the landing circle looks 6
      seconds ahead (proposed: `LEAP_*`, `JUMP_*` in `Tuning`)
    - [x] A leap goes a little faster than the eggs it should catch (decided 5 Dec 2026: "jump speed being tied to
          your top pets movement speed is far too much, make it so you jump slightly faster than the fastest egg in
          a zone, if your pet is at least as fast as that egg. If not, then whatever egg your pet is as fast as or
          faster, your jump would always be slightly faster to catch up"; built, replacing "players jump speed,
          should match the speed of their pets" from 4 Dec and its 66 floor): 10 studs a second faster
          (`LEAP_CATCH_UP`, proposed) than the fastest egg of the zone they leap in that their pet (picked with
          Ride, else their fastest) is at least as fast as. With no pet, or one slower than every egg there, the
          zone's slowest egg (proposed). Off an egg, never slower than it was rolling (proposed). Leaping off a pet
          goes at the leap's speed, not the pet's. So 54 to 85 studs a second in the Forest, up to 98 in the
          Prehistoric (it was up to 298)
    - [x] Easier to steer (decided 5 Dec 2026: "make it easier to control as well"; built, the way and the numbers
          proposed): the leap carries the player down the runway like the eggs; steering left or right moves them
          across it (50 studs a second) without slowing them, steering back slows them by up to 60% so the eggs
          behind catch up, and letting go carries them straight on. (It turned toward where they steered at 220
          degrees a second before, losing its speed down the runway when they steered sideways.)
    - [x] Easier to snap onto eggs (decided 5 Dec 2026: "make it easier to snap onto eggs"; built, the numbers
          proposed): any egg they come within the magnet's reach of pulls them on, not only the one the circle
          picked by where they would come down (but never the egg they just jumped off, during that leap); the reach
          is 14 studs (was 10), the circle's 20 (was 14), the pull faster (up to 90 studs a second, was 70), and they
          ask to get on 4 studs from the egg (was 2.5)
- [ ] Players never walk on the runway (decided): walking past the start zone, or jumping off an egg, launches a
      floaty leap with a few seconds (7.5 s since 4 Dec 2026) to land on an egg; touching the runway first, or running out of time,
      kills them. Except on a pet (decided 23 Nov 2026, replacing "pets never go on the runway"; built): a pet
      carries its rider past the start zone and down the runway, its feet on the ground. Jumping on it there launches
      the same leap (at the leap's speed since 5 Dec 2026, not the pet's), and the pet goes away; a pet that bucks its rider off there
      (out of stamina) does the same (proposed)
    - [x] Revives (decided 21 Nov 2026: a boost bought in the shop to carry on a run after falling; built): a player
          who misses their leap and has a revive is held where they fell and asked "Use a revive and carry on?" for
          6 s (proposed); REVIVE puts them back in the air just above the nearest egg they could land on, with a
          fresh leap; No thanks, or letting the time run out, sends them back to the hub as before. Sold in the shop
          (+1 for 19, +5 for 79, +15 for 199 Robux, proposed) and in the packs; kept until used
- [ ] Thrown off (stamina at 0, losing a duel): ragdoll + 1.5 s stun, claim progress lost; they are leaping, so only
      a lucky landing on another egg saves them
- [ ] Death (decided: missing an egg when leaping, resetting, and falling off the edge at a gap; walls and obstacles
      never kill): cartoon splat, respawn at your plot; current ride lost; no dollars or items lost
    - [x] Falling off the edge (decided 25 Nov 2026: "remove the fence on the sides of all zones, player should be
          able to fall off and die, riding their pets, an egg, or just jumping off"; built): no railing or invisible
          wall across the gaps; each gap drops away into a deep chasm. An egg steered into the edge there goes over it
          (the egg falls and comes back later like a cracked one; a claimed one stays claimed) and its rider is thrown
          out over the drop; anyone leaping, riding their pet (which goes on without them) or thrown off past the edge
          falls in. Once 24 studs down they have fallen off ("Fell off the edge!"): a revive, if they have one, puts
          them back over the runway (above the nearest egg if there is one), and otherwise back to the hub. Banks
          still bounce eggs back (amounts proposed)
- [ ] Egg-to-egg hopping: progress resets on the new egg; landing within 1 s of leaving the last one refunds 10% stamina
      and builds a hop-combo counter
- [ ] Claim feedback: burst VFX, fanfare, "+1 RARE EGG" popup

### Egg Duels (PvP)
- [ ] Jumping onto an egg someone else is riding starts a duel while their claim is under 75% (decided);
      at 75%+ the egg is "Locked In" and challengers bounce off
- [ ] Anyone can challenge (decided), whatever their stamina
- [ ] The Titan egg too (decided 1 Dec 2026: "1 rider at a time, but players can duel for it"; not planned in detail
      yet): its rider can be challenged like any other
- [ ] Rhythm-tap duel (decided): both players get the same beat pattern; each beat graded Perfect / Great / Good / Poor
    - [ ] Points: Perfect 3, Great 2, Good 1, Poor 0; a missed beat or a mashed tap counts as Poor
    - [ ] Highest total wins; ties go to the defender
    - [ ] Beat count + tempo scale with egg rarity (table above): about 4-5 s per duel after a 1.5 s "Ready..." intro
    - [ ] Timing windows (first pass): Perfect +/-45 ms, Great +/-90 ms, Good +/-140 ms, anything else Poor
    - [ ] Stamina and upgrades play no part in the duel itself (decided)
- [ ] During the duel: claim progress and stamina drain pause; the egg keeps rolling but ignores obstacles;
      duels can't start next to a gap in the side walls
- [ ] A winning challenger takes over with the defender's progress -> "STOLEN!" (decided); loser is thrown off
      (stun, not death)
    - [ ] On takeover, the winner immediately pays the stamina for the progress they inherited; if they can't cover it,
          they're thrown off (decided), so low-stamina players can win duels but can't keep high-tier eggs
- [ ] Anti-grief: 15 s challenge cooldown per player; can't challenge the same player again for 30 s;
      tutorial eggs and players still in the tutorial can't be challenged
- [ ] Server announcements: "Alex stole a Legendary egg from Sam!"

### Weights (decided 26 Nov 2026; built)

The owner: "Create pet sizes, make it so pets can range from 100 kg to 999,000,000 kg ... The Largest of eggs,
Titanic eggs, would only spawn during the titanic egg event ... from 50 million kg up to the max of 99 million kg".
Numbers in `Config/Weights.luau`, worked out by `Shared/Weight.luau`.

- [x] Every egg weighs something, and the pet that hatches from it keeps that weight (decided; built)
- [x] Heaviest: 99 million kg (decided 27 Nov 2026: "Keep max weight 99 million"; built)
- [x] Runway eggs weigh 100 kg to 49,999,999 kg (decided; built); Titanic ones (50 million to 99 million kg) only
      come from the Titan Egg event (decided; built 1 Dec 2026, see Server Events)
- [x] Very small and very large eggs much rarer than the average egg, which is 10,000 kg to 1 million kg, and 1 million
      rarer than 10,000 (decided; built). Odds (proposed): Tiny (100-999 kg) 3%, Small (1K-9.9K) 17%, Normal
      (10K-99.9K) 45%, Big (100K-999K) 28%, Huge (1M-4.9M) 5.5%, Giant (5M-19.9M) 1.2%, Colossal (20M-49.9M) 0.3%;
      within each, any weight as likely as any other along the scale. Half of all eggs are under 50,000 kg, the
      typical weight, where an egg and its pet are as they were before weights
- [x] Eggs from about half the size of a player at the smallest to many times the size of a player (decided; built):
      1.3 studs radius at 100 kg (2.6 across) to 17 at 50 million kg (34 across, about 7 players) and 24 for the
      heaviest Titanic egg (48 across, about 10 players), for a Common egg (sizes proposed). Rarer eggs a bit bigger on
      top (decided 27 Nov 2026; built): x1.05 Uncommon, x1.1 Rare, x1.15 Epic, x1.2 Legendary, x1.25 Mythic, x1.3
      Secret, x1.4 Eternal (proposed; `size` in `Config/Rarities`)
- [x] The heavier the egg, the more stamina it needs to ride and claim it, within the zone's stamina range (decided;
      built): its rarity's requirement times x0.5 at 100 kg, x1 at 50,000 kg, x1.4 at 1 million and x2.2 at 50
      million (proposed), never less than the zone's easiest egg needs nor more than the next zone's easiest
      (proposed reading of "within the zone's stamina range"; the last zone: 1.5 times its hardest). Riding drains it
      faster to match, and it sells for half its requirement, so heavier eggs sell for more
- [x] Very large eggs trample obstacles instead of being slowed (decided; built): from 5 million kg, Giant and up
      (proposed). Ridden, they roll straight through obstacles, knocking each flat; their rider is not slowed and
      loses no stamina. Since 2 Dec 2026 a riderless egg, however heavy, rolls through without knocking anything (see
      Obstacles); before, riderless giants knocked obstacles flat too. (Pets that heavy trampled too, until 27 Nov 2026: see below)
- [x] Pets trample obstacles around their size or smaller (decided 27 Nov 2026: "Make it so pets can trample any
      obstacle that is around their size or smaller, any obstacles bigger, would have the normal effect it would on
      pets, so this means the largest of obstacles, such as the giant trees in prehistoric, would not have any pets
      large enough to trample them"; built). Size is bulk (cube root of width x length x height), measured from every
      obstacle kind's model and every pet's drawn size; "around" is up to 1.2 times the pet's bulk (proposed). A
      trampled obstacle is knocked flat, the pet not slowed, no stamina lost. Giant trees are never trampled. This
      replaced pets trampling everything from 5 million kg
- [x] Pets drawn at their weight's size, a slide on a scale (decided; built): the Lunar Dragon about the size of a
      player at 100 kg (5 studs tall, 14 long) and as large or larger than a fully upgraded pen at the top. The
      biggest pets at least 50% larger than first built (decided 27 Nov 2026: "the largest of pets at 99million kg
      should be at least 50% larger at max"; built: 217 studs long at 99 million kg, was 144; the pen is 140 by 84). Every pet follows the same slide, keeping a little of its
      own build so dragons stay bigger than bunnies of the same weight (proposed: `PET_BULK`, `PET_OWN_BUILD`). So a
      typical (50,000 kg) Bunny is drawn bigger than before (15 studs tall, was 6) and a typical Lunar Dragon smaller
      (48 studs long, was 94)
- [x] Pets grow evenly from the lightest to the heaviest (decided 28 Nov 2026: after the top was made bigger, the
      sizes below it were "too small now, scale them up to match the size progression up to their max sizes, to make
      it look more cohesive"; built): one even curve from 100 kg (unchanged, about a player) to 99 million kg
      (unchanged, 217 studs long for the Lunar Dragon), each tenfold weight drawing a pet about 58% bigger. An average
      pet's bulk: 4.2 at 100 kg, 14.5 at 50,000, 26 at 1 million, 58 at 50 million, 66 at 99 million (was 4.2, 9, 14,
      34, 66)
- [x] Heavier pets earn more dollars a second (decided; built): x0.5 at 100 kg, x1 at 50,000 kg, x2 at 1 million, x6
      at 50 million, x10 at 99 million (proposed)
- [x] Heavier pets cost more stamina to ride: x0.5 at 100 kg up to x5 at 99 million (proposed; built), as the sizes did
- [x] Where it shows (built; proposed): on each runway egg's label (orange for an egg that tramples), the Eggs and Pets
      tabs, the pen's hatching countdowns, the "hatched!" message; eggs hatching in a pen drawn bigger or smaller
      with their weight but never too big for their bed; the Sell stall sells the lightest first; holding an egg
      puts down the heaviest of that kind first; pack pets weigh 1 million kg
- [x] Saves from before weights: each egg and pet is given a weight rolled like a runway egg's from its id (proposed;
      built)
- [x] Admin panel: a Weight picker on the Eggs and Pets tabs (Random, 100 kg, 10K, 1M, 10M, 50M, 99M) for dropping,
      giving and spawning (built)
    - [x] And a slider under it for any weight from 100 kg to 99 million kg, along the scale of powers of ten, to three
          figures (decided 1 Dec 2026: "give me a slider for choosing what kg i want to spawn an egg or pet in"; built)

### Pets
- [ ] Each pet: species, zone, rarity, mutation (called a variant in the code), size, Income/sec, Mount Speed
    - [x] Mutations (decided 21 Nov 2026; built): a hatching pet may come out Gold (8%, x1.5), Diamond (4%, x3) or
          Rainbow (1%, x10), each a little faster to ride; Rainbow runs through every colour from tail to head like
          the owner's reference (teal, blue, purple, red, green head). Odds and worth decided too. Silver was removed
          (decided 21 Nov 2026): saved Silver pets turn Gold
    - [x] Pack-only mutations (built 21 Nov 2026; proposed): Molten and Crystal, each x10 and the fastest to ride;
          they never hatch, they only come with the shop's packs
        - [x] Crystal shelved (decided 27 Nov 2026: "Shelve crystal mutation, focus on molten mutation"; built):
              nothing gives it, the admin panel leaves it out, a pet that has it keeps it and is still drawn as
              see-through cyan glass. The Super Pack's Mantis Empress is Molten in its place (decided 27 Nov 2026)
        - [x] Molten redrawn after the owner's reference pictures of another game's molten triceratops beside its
              normal one (decided 27 Nov 2026; built): the same pet with its hide jet black, its darker stripes and
              bands glowing hot red, its other details (horns, claws, frill, spikes, trim, toes) glowing orange to
              gold, what already glowed burning brightest gold-yellow, embers rising off it and its aura turned to
              fire, and no light of its own so the black stays black (its halo is the glow blooming). Worked out for
              every pet from its colours (`PetVariants.plan`); how much of each turns black (three quarters by
              volume) is proposed
    - [x] Sizes, smallest first (decided): Tiny, Small, Normal, Big, Huge, Giant, Colossal, Titanic. Now the names of
          weights (built 26 Nov 2026): see Weights below. The old per-size hatch odds (40% Tiny ... 1% Titanic) are
          replaced by the weight rolls
    - [x] Titanic pets come only from Titan Eggs and the fuse machine (decided); Titanic weights (50M to 99M kg) only
          from the Titan Egg event (decided 26 Nov 2026; built 1 Dec 2026)
    - [x] Bigger (heavier) pets are drawn bigger and earn more (decided 26 Nov 2026; built): see Weights below
    - [ ] Each zone's pets out-earn the zone before it (a new zone's Commons roughly match the previous zone's best)
- [ ] Mounts: equip one pet as your active mount; summon/unsummon from the HUD (built: Ride on a pet's card, then a
      RIDE button under the tabs). Getting off is done with the jump button (decided 23 Nov 2026; built: no Get Off
      button any more; while riding, the RIDE button says JUMP TO GET OFF)
    - [ ] Riding a pet sets your run speed to its Mount Speed
    - [ ] Riding a pet costs stamina (decided): stamina decides how long you can ride, and the pet bucks you off when
          it runs out
        - [x] The cost scales with the pet's rarity and size (decided 23 Nov 2026; built; numbers proposed): 5 a
              second for a Common of a typical weight (50,000 kg), times 1 / 1.5 / 2 / 3 / 4 / 6 / 8 / 10 from Common to
              Eternal, times x0.5 at 100 kg up to x5 at 99 million kg for its weight (built 26 Nov 2026, replacing
              x0.5 to x5 from Tiny to Titanic; an Eternal of 99 million kg: 250 a second). Too tired to get on with
              less than 2 seconds' riding left (10 stamina for a typical Common). The pet's card shows what it costs
    - [x] Riders sit in a saddle and move with their pet (decided 27 Nov 2026; built): the owner found riders
          clipping under a big Leviathan or Kraken and not following the Kraken's head, and asked for every pet to be
          ridden "with a sort of saddle". A ridden pet wears one (a blanket in its rarity's colour, trimmed in gold, a
          leather seat with a high back and a horn; proposed look), welded to the limb its rider sits on, and the rider's
          body moves and turns with that limb every frame
    - [x] Every pet runs flat out (or flies low) out of its pen, ridden or running on down the runway (decided 27 Nov
          2026, the owner: "akin to flying or running fast"; built: a Run for every skeleton, a HopRun for hoppers and
          a CrawlRun for the centipede; winged pets and dragons fly low with their rider)
    - [x] Some pets run their own way (decided 28 Nov 2026, the owner, after looking through every pet's run: the
          Brachiosaurus "runs with its legs too much, should be more of a stomp", the same for the Molten Rhino and
          Woolly Mammoth; the Obsidian Goat and Blaze Stallion "should be more of a gallop"; the Lunar Dragon "should
          fly gracefully and nimbly, not just hover"; the Leviathan "hardly looks like it's swimming"). Built: a design
          picks its run (`run`); the three heavy pets stomp along in a hurry (HeavyRun), the stallion and goat gallop
          with their feet landing one after another and a gathered leap (GallopRun), the Lunar Dragon flies with a wave
          rippling down its body as it swoops, swerves and banks (FlyRun), and the serpents' Run (now only the
          Leviathan's) sweeps and rolls its coils much harder. The owner approved all six on the pet moves page (28 Nov
          2026: "looks good"); not yet checked in a Studio play test
    - [x] Pets ride onto the runway (decided 23 Nov 2026, replacing "pets stay off the runway"; built): see
          Riding & Claiming. A pet only comes out off the runway (proposed: so it cannot catch a player who missed a
          leap, which is what revives are for), and getting on an egg sends it away until you ride it again
    - [x] A pet its rider jumps off on the runway (or that bucks them off there, or that they leave for an egg) keeps
          running on along the runway for a couple of seconds, then slows down and fades out (decided 23 Nov 2026,
          replacing "stands still and fades after 3 s"; built: full speed for 2 s, following the runway's bends, then
          slowing evenly to a stop as it fades over 1.5 s, times proposed)
    - [x] A pet its rider gets off at the hub walks back to their pen (decided 23 Nov 2026; built: to just outside
          the gate, then in through it, at 24 studs a second, and fades away there over 1.5 s, proposed). The same
          when it bucks them off at the hub, or they get on their training stick
    - [x] Each device moves a left pet on from when, where and how it was left (Shared/LeftPet); the rider's own
          device lets go of it the moment they jump
    - [x] Pets running into obstacles (decided 23 Nov 2026, confirmed 26 Nov 2026; built): the rider loses stamina and
          is slowed down for a moment, and the obstacle shakes and goes. The pet is slowed to 40% for the tier's time,
          and a hit costs the tier's share of 12 seconds of riding that pet (proposed: a Crash is 2.4 seconds' worth, 12
          stamina on a Common pet); with none left, the pet bucks its rider off. The pet hits with its body (60% of
          its size each way, proposed)
    - [x] Mythic pets run 50% faster, Secret 75% and Eternal 100% (decided 23 Nov 2026; built): on top of the 20%
          over an egg of their rarity, so 108, 137 and 168 studs a second
    - [ ] The mounted pet keeps earning while you ride it (decided)
- [ ] Starter pet (a Forest Common) given during the tutorial so new players learn mounting early
- [ ] 8 pets per zone (decided), one per egg, themed to their zone, more fantastic deeper down -> 40 core pets at
      launch; more zones and pets added later (decided)
- [ ] 1 Robux egg on top of the core set (decided), event pets later. It is the **Titan Egg** and its pets are
      **titans** (decided 2 Dec 2026: "rename the golems to titans, and the egg to the titan egg, and change the name of
      the titan egg event into titanic egg event"; built: the egg's name in `GolemEgg.NAME`, "titan" in
      `GolemEgg.PET_WORD`, each titan's name in its design: the Coral, Mossy Ruins, Lava, Clockwork and Fortress Titans,
      and the shelved Storm, Moon, Celestial, Rune, Glacier and Sand Titans and the shelved Lava Titan Egg; the code
      still says GolemEgg and CoralGolem..., so saved pets and the developer products are unchanged; the Treant, the
      Jade Temple Guardian and the Jungle's Titan Anaconda keep their names). Before that the **Giants Egg** (decided
      26 Nov 2026 as the Golem Egg; renamed the Giants Egg 1 Dec 2026, decided: "maybe replace the name of it as Giants
      egg";
      built: every name players see, in the shop, its card, its opening show, the Index and the server's messages,
      comes from `GolemEgg.NAME`. The code still calls it GolemEgg, so saved data, purchases and developer products
      are unchanged. Its golems keep their golem names (decided 1 Dec 2026: "Keep golem names"); the developer
      products' names on the Roblox website are the owner's to change):
      golems only, 6 pets in it (decided: was 5): 1 Legendary, 1 Mythic, 2 Secret, 1 Eternal and 1 Divine. The golems
      left the zones for it (the Lava Golem and the Jade Temple Guardian, then the Treant on 27 Nov 2026) and the
      zones got new pets in their places (below). Its candidates are in
      `src/shared/Config/GolemEgg.luau` until the owner picks the six (see the roster below)
- [ ] All pets rideable, built on ~7 shared skeletons (four-legged, two-legged, winged, low-slung, many-legged,
      floating/swimming for Ocean pets, special) so animations are reused
- [ ] Sell pets for dollars (built)
- [ ] Pet limit (decided): a player can own at most 100 pets in total, pen and inventory together;
      the limit is fixed and can't be upgraded (built 29 Nov 2026 for opening eggs: `Tuning.MAX_PETS`; the admin
      panel and the shop's packs don't check it yet)
    - [x] At 100 pets, eggs can still be placed in the pen and keep growing, but a ready egg can't be opened: the game
          says "You have too many pets" (decided); the egg waits in the pen until you sell a pet to make room (built
          29 Nov 2026)

Roster, one pet per egg (edit freely; Robux-egg pets designed during the art phase). The eggs are in
`src/shared/Config/Zones.luau`:

    1 Forest:   Common: Squirrel, Bunny | Uncommon: Hedgehog, Fox | Rare: Owl | Epic: Bear
                Legendary: Moss Stag | Mythic: Toadstool King (decided 27 Nov 2026, built: in the Treant's place)
    2 Desert:   Common: Fennec Fox | Uncommon: Armadillo, Horned Lizard | Rare: Camel | Epic: Giant Scorpion
                Legendary: Pharaoh Jackal | Mythic: Golden Scarab, Sphinx (decided 26 Nov 2026: in that order, the
                Sphinx the last, top egg; both still Mythic, equally likely)
    3 Snow:     Uncommon: Snow Hare, Arctic Fox | Rare: Reindeer | Epic: Frost Wolf | Legendary: Sabertooth Cat
                Mythic: Aurora Owl, Woolly Mammoth | Secret: Yeti
    4 Jungle:   Uncommon: Poison Dart Frog | Rare: Giant Leafcutter Ant | Epic: Giant Centipede
                Legendary: Hercules Beetle | Mythic: Titan Anaconda | Secret: Mantis Empress
                Eternal: Vine Hydra, Eclipse Jaguar (decided 26 Nov 2026, built: in the Jade Temple Guardian's place)
    5 Ocean:    Rare: Sea Turtle, Dolphin | Epic: Manta Ray, Great Shark | Legendary: Narwhal | Mythic: Hippocampus
                Secret: Kraken, Leviathan (decided 27 Nov 2026: keep its design, but it was too like the Lunar
                Dragon, so add to it as a sea creature of the abyss; a redraw as an anglerfish-eel was turned down.
                Built: a glowing anglerfish's lure over its snout, glowing gill slits on its neck, glowing dots along
                its belly, and barnacles, coral and kelp on its coils; the additions are proposed. Then (decided 28 Nov
                2026) its violet side lights turned sea green, and its aura's violet sparks too)
    6 Volcano:  Rare: Obsidian Goat | Epic: Blaze Stallion | Legendary: Volcano Tortoise, Fire Salamander
                Mythic: Chimera, Molten Rhino | Secret: Cerberus | Eternal: Lava Dragon (decided 26 Nov 2026, built:
                the Molten Rhino in the Lava Golem's place, the Blaze Stallion in the Cinder Boar's; the owner said
                the Stallion could replace "either the boar or goat", and the Boar went as the Rhino is a horned
                charger like it, proposed)
    7 Prehistoric: Epic: Velociraptor, Pteranodon | Legendary: Triceratops, Stegosaurus
                Mythic: Brachiosaurus (decided) | Secret: T-Rex (decided) | Eternal: Mosasaurus, Lunar Dragon (decided)

    Shelved for now (designed, out of the game): Frost Dragon and Magma Dragon (decided), plus the Hermit Crab,
    Fire Salamander (old Common egg), and Magma Toad eggs, whose rarities those zones no longer drop, and the
    King Crab egg (replaced by the Great Shark). The Eternal Phoenix egg (replaced by the Lava Dragon) was shelved
    too, until it was deleted with its pet (23 Nov 2026). Shelved 26 Nov 2026: the Cinder Boar and its egg, and the
    Lava Golem's and Jade Guardian's eggs (their pets are the Golem Egg's). Shelved 27 Nov 2026: the Treant's egg
    (its pet is the Golem Egg's, and the Toadstool King took its place). Players keep pets they already hatched; an
    unhatched egg of one of the four becomes the egg that took its place (built).

    Golem Egg (Robux only; `Config/GolemEgg.luau`): the candidates, each at its proposed rarity, side by side until
    the owner picks six (1 Legendary, 1 Mythic, 2 Secret, 1 Eternal, 1 Divine, decided). All built 26 Nov 2026 except
    as noted; the eight new ones were the owner's picks from ideas offered, built in `PetModels/Golems.luau`:
                Legendary: Sandstone Golem | Mythic: Clockwork Golem, Coral Golem, Lava Golem
                Secret: Glacier Golem, Storm Golem | Eternal: Fortress Golem, Jade Temple Guardian, Moon Golem
                Divine (meant to be): Celestial Golem, Eternal until the game has a Divine rarity
                The Treant joins once the Forest has another Mythic (decided: it stays in the Forest till then; the
                Toadstool King took its place on 27 Nov 2026)
    Buying and hatching the Golem Egg, its odds and its own egg model: built 29 Nov 2026 (see Monetization). The
    admin panel's Pets tab can still spawn the golems and stand them in rows (Golem Egg button).
    Redesigned the same day (decided 26 Nov 2026): the owner asked for golems "more stylized and unique", sent
    reference pictures of golems, and said they "do not have to follow the lava golem's build". The Glacier, Storm,
    Moon, Coral and Celestial Golems and the Jade Temple Guardian were remade, each with a shape of its own (built: a
    crown of ice shards; one great boulder of a head with a mouth of lightning; rough piled moon rocks; a knuckle-walker
    carrying a reef; crescent blades rising from its back; a pagoda roof with boulder flails). The Fortress, Sandstone
    and Clockwork Golems were kept ("do this well"), and the Lava Golem and Treant were to stay as they were. Then
    (decided 26 Nov 2026): "remake fortress, sandstone, and clockwork, make an alternate treant and lava golem as
    well". Built: the Sandstone with a face carved in its chest and great horns on its shoulders; the Fortress a castle
    whose keep is its face (arrow-slit eyes, a gate for a mouth); the Clockwork with a clock face in its chest and a
    huge cog behind its shoulders; and new looks for the Treant (a squat ancient tree with a leafy crown round its
    rider) and the Lava Golem (obsidian, an erupting volcano on its back), drawn beside the originals to compare in
    the admin panel. The owner picks one look for each (open).
    Then (decided 26-27 Nov 2026): "remove the new treant golem, jade temple guardian, celestial golem, redo glacier
    golem to look like its entirely ice rather than just crystals on its back, add more to the coral golem to make it
    more obvious its ocean related, make sandstone golem into a sand golem, and make the gears on the back of the
    clockwork golem less clunky and more detailed". Built: the Treant's new look deleted (the Treant keeps its own);
    the Jade Temple Guardian and Celestial Golem taken out of the Golem Egg and shelved, not deleted (players who had a
    Jade Temple Guardian keep it; proposed); the Glacier Golem made all of ice; the Coral Golem given sea-green stone,
    scallop-shell shoulders, seaweed, urchins, a crab, a starfish, a ring of water with fish and dripping water; the
    Sandstone Golem replaced by a Sand Golem of heaped sand pouring from its fists and mouth; the Clockwork's back gears
    redrawn open and finely detailed, three of them meshing. The egg now has 8 candidates and none meant to be the
    Divine one (open: the owner to say which golem, new or existing, should be Divine).
    Then (decided 27 Nov 2026): "use the new lava golem design as the actual lava golem, and reuse the old lava golem
    design for a different type of golem". Built: the new look (obsidian, an erupting volcano on its back) is now the
    Lava Golem (`LavaGolem`; players who have one see it drawn the new way). Its old shape was first made an Amethyst
    Golem; the owner asked for another kind and, offered a Rune, Toxic, Gold or Mossy Ruins Golem, said "try both rune
    and mossy ruins golem" (decided 27 Nov 2026). Built: both on the old shape (`slabGolem`), the Amethyst Golem
    dropped. The Rune Golem: grey-blue stone, blue light, runestones with glowing runes, a ring of light round a
    rune-stone heart, a belt of light. The Mossy Ruins Golem: weathered temple stone, moss on top, a soft green glow,
    carved columns in its chest, a frieze, vines, ferns, flowers and mushrooms, a carved face. Open: whether to keep
    both or one. Their rarities (both Legendary for now) are proposed: the owner said every golem's rarity will likely
    change and it doesn't matter yet. The egg had 10 candidates then.
    The six (decided 27 Nov 2026): "keep the mossy ruins golem, remove sand, rune, moon, storm, and glacier. Turn
    fortress into divine, clockwork into eternal, mossy ruins and lava golem into secrets, and coral and treant into
    mythics". Built:
                Mythic: Coral Golem, Treant | Secret: Mossy Ruins Golem, Lava Golem | Eternal: Clockwork Golem
                Divine: Fortress Golem
    So the egg is two Mythic, two Secret, one Eternal and one Divine, no Legendary (it was to be one Legendary and one
    Mythic). The Fortress Golem is Divine, a rarity made for it (decided 29 Nov 2026: "rarest golem should be 1%,
    make a new divine tier for it"; built). It was made grander as the egg's top pet (2 Dec 2026: "Make Fortress
    golem look grander, if i dont like the changes we will revert"), with a great golden halo studded with glowing
    jewels behind it, a gold crest over its gate, gold edging, a tall red spire with a glowing gold tip on its watch
    turret and golden sparkles in place of embers, then reverted the same day at the owner's request (decided 2 Dec
    2026: "Revert the fortress golem changes"): it keeps its 29 Nov look, and the grander version is kept in a git
    stash. The Treant is in the egg; the Forest hatched it too until it had another Mythic to take
    its place (decided 26 Nov 2026). The Sand, Rune, Moon, Storm and Glacier Golems are shelved, not deleted (proposed:
    the project keeps retired pets; nobody can own one yet, so they could be deleted outright if the owner prefers).
    Two more titans, then not (decided 3 Dec 2026). Asked "Draft up alternate designs for the clockwork titan" (2 Dec
    2026), three new looks were drawn for the Clockwork Titan at its size and Eternal detail: a Clock Tower, an Orrery
    and a Wind-Up. The owner: "make the clock tower and orrery models", built as the **Clock Tower Titan**
    (`ClockTowerTitan`, a walking clock tower with glowing clock faces, a pendulum window, a belfry head with a bell
    under a copper spire) and the **Orrery Titan** (`OrreryTitan`, a clockwork model of the sky: a sun in its chest
    inside golden rings with planets, a zodiac wheel of stars, a starry globe head with a crescent moon), both Eternal
    in the Titan Egg at 1.5% each beside the Clockwork Titan at 2%. Then, the same day: "remove the 2 new added titans
    and keep clockwork one". Built: both are out of the egg; the egg has its six again and the Clockwork Titan its 5%.
    Then (decided 3 Dec 2026), asked whether to delete them or keep them shelved: "Delete them". Built: the Clock
    Tower and Orrery Titans and the Wind-Up are deleted; a save holding a Clock Tower or Orrery Titan (from that day
    in the egg) gets a Clockwork Titan in its place as it loads, in the collection too, keeping its mutation and
    weight.
    The Forest's new Mythic (decided 27 Nov 2026): offered a Glade Unicorn, Grove Dragon, Toadstool King, Bloom Lion
    and Moonwing Moth, the owner picked the **Toadstool King**. Built: a huge, round, warty olive toad (the low-slung
    skeleton, hopping like the Poison Dart Frog) with a cream belly, a wide grin, glowing golden eyes under sleepy lids,
    a crown of golden toadstools set with glowing jewels round a glowing toadstool, and toadstools of every size all
    over it (red spotted white on its back, haunches and rump, little glowing teal ones down its flanks, bracket fungus
    and moss between them); its rider sits on the broad spotted cap of a great toadstool in the middle of its back. Its
    egg is a toad face with golden eyes, a grin and a little crown. So the Treant is only the Golem Egg's now (its
    drawing moved to `PetModels/Golems.luau`), its egg is shelved, players keep their Treants, and an unhatched Treant
    egg becomes a Toadstool King egg. Then (decided 27 Nov 2026) the owner found its first skin, tiles of olive with
    dark seams, looked like plates, and asked for bumpy skin that looks like skin: it is now smooth and rounded all
    over (body, head, haunches, rump and legs), mottled with darker blotches and covered in raised warts, each darker
    or tan at its base with a pale tip, and its rider's toadstool cap is smooth too. The owner also asked to rename
    both eggs, the Owl's Toadstool Egg and the Toadstool King Egg, whose names were too close: they are the
    **Mushroom Egg** and the **Crowned Toad Egg** (recoloured to match the pet's chunky redraw, decided 2 Dec 2026:
    olive-brown with a darker back, few bumps, a cream belly, fierce glowing gold eyes under heavy brows, a gold collar
    with a glowing jewel and a small red toadstool on each side; proposed names; the eggs' kinds stay `Toadstool` and
    `ToadstoolKing`, so saves keep them). Then (decided 28 Nov 2026) the owner still did not like it and asked for "a
    large brownish greenish toad without all the warts and mushrooms", to "scale those back hard", keep a crown and
    "make it look cool". Built: the same smooth shape in olive-brown, darker brown over its back, a few dark blotches
    and a sprinkling of low bumps; fierce glowing golden eyes under heavy brows (the sleepy lids gone), softly glowing
    glands behind them; its crown kept as it was, a gold chain with a glowing medallion on its chest and gold cuffs on
    its wrists; only a small red toadstool on each haunch is left of the toadstools (the great toadstool seat, the
    clusters, the bracket fungus and the moss are gone), and its rider sits in the saddle on its back. Then the owner
    asked for it to "closely resemble the style of all current pets" (decided 28 Nov 2026): it is drawn in chunky
    blocks like them (a chain of blocks with a darker top and cream belly plates, a block head, block brows, a row of
    knobs down each side of its spine), the same colours and features, its chest chain now a gold collar. Its egg is
    unchanged so far (green, with little toadstools on it; proposed: it could match the new colours).

### Plot & Pen
- [ ] 8 plots around the hub; assigned on join, released on leave; plots can't be raided (built: four fenced pens
      down each side of a plaza in front of the runway; players respawn at theirs)
    - [x] No name sign on the pen (decided 5 Dec 2026: "remove the players name sign on the pen"; built): the board
          with "{name}'s Pen" over the gate is gone, removed outright (not shelved), and the gate is just its two posts
          (the Golden Palace keeps its crowned golden arch across them; the Royal Garden's gold board frame went with
          the board)
    - [x] A small Plot button at the top of the screen takes the player to their plot (decided 4 Dec 2026; built:
          in the middle, orange with a little house, to where they respawn facing into the pen; off any egg first; at
          most once a second; hidden during the tutorial). At the top in the middle (decided 4 Dec 2026)
- [ ] Inventory (decided): claimed eggs go into the player's Roblox inventory (the hotbar: one tool per stack of eggs,
      named with the count) (built)
    - [x] Only there (decided 29 Nov 2026, built; replaced 5 Dec 2026 by the Inventory below): no panel listed the
          eggs not yet put down. The Eggs tab on the right still shows only the eggs placed in the pen (the Growing
          Eggs menu), and its "Put one down" button takes an egg from the Roblox inventory into the player's hand
    - [x] Separate stacks (decided 5 Dec 2026: "they should be separately stacked unless somehow exactly the same";
          built, `Shared/EggStacks`): eggs share a hotbar tool only when they have the same kind, mutation, weight,
          zone and rarity (and both or neither are the tutorial's starter egg). Named "Molten Acorn Egg (1.2K kg) x3"
    - [x] Held upright (decided 5 Dec 2026: "players hold eggs upside down, fix this"; built,
          `EggToolService.gripFor`): the egg's top points up, its bottom in the palm
    - [x] Held at its size (decided 5 Dec 2026: "make the eggs size scale depending on their size"; built,
          `Shared/EggSizes`): half its size in the pen (a typical egg as big as every held egg was before), from a
          radius of 0.45 studs for the lightest up to 2.4 for the heaviest, which is pushed out along the arm to
          clear the body (the scale and limits are proposed)
    - [x] An Inventory menu with Eggs, Pets and Items tabs (decided 5 Dec 2026: "add an egg/pet/items inventories";
          built, `Ui/InventoryPanel`): opened by a Bag tile (a green backpack) at the top of the right edge, in the
          reference style of the Sell stall with a golden title bar; a grid of dark cards and a column on the left
          showing the picked one big with its button. Eggs: a card a stack, HOLD. Pets: in the pen first, PUT IN
          PEN / TAKE OUT and RIDE. Items: zone saddles (EQUIP / TAKE OFF), trails (EQUIP), revives and Lucky Wheel
          spins. One menu with tabs, beside the Pets and Eggs tabs that stay (proposed)
- [ ] Eggs can only be put down on the player's own plot, anywhere in the pen: no nest area, just an open pen where
      pets roam and eggs hatch (decided, built). The player places each one by hand (decided): hold the egg, and
      click or tap the spot; a see-through egg on a ring shows where it would go (built)
- [ ] Pets tab on the right (decided): every pet; put pets in the pen or take them out, and an Equip best button
      that fills the pen with the best (decided, built). The eggs growing have their own Eggs tab (29 Nov 2026,
      built; see the Growing Eggs menu under UI/UX)
    - [x] Drawn like the owner's reference (decided 29 Nov 2026, built in `Ui/PetsPanel`): a purple-grey studded
          panel; "18/18 Active" (pets in the pen out of what it holds) and "15 stored" at the top; near-black rows
          almost edge to edge, each with a 3D picture of the pet, its name, tags for its rarity, mutation and size,
          what it earns a second in big green figures, a rose-red Unequip (or green Equip) button, and under it a
          line: a thin strip in the mutation's colours over a thicker one in the rarity's (a rainbow for Eternal);
          Equip Best hangs from the bottom edge
    - [x] The pictures and buttons match the reference too (decided 29 Nov 2026, built; colours and shapes measured
          off it): each pet faces you, turned a little to the left, filling its picture; buttons have a black edge, a
          thin line inside it, a face fading top to bottom with a faint grid of squares, a band along the foot, and
          white lettering outlined in black over a soft dark halo (the Growing Eggs menu uses the same buttons)
    - [x] Rows exactly like the reference, nothing added (decided 29 Nov 2026, built): no Ride or Sell buttons and no
          opening up. Tapping a row rides that pet, and the pet ridden has a white outline (proposed, built); pets
          are sold at the Sell stall
    - [ ] The pets in the pen first, then the best earners first (proposed, built); a Normal size has no size tag
          (proposed, built)
- [ ] A bigger pen is an upgrade bought with a green button at the front of the pen (decided, built): each level
      widens the pen and holds one more hatching egg and one more pet
    - [x] Every level is a different kind of pen that grows in detail, each grander than the one before (decided 23
          Nov 2026, built; the looks and names are proposed): 1 Starter Pen (plain wooden fence, like the
          reference), 2 Farm Pen (ranch boards, hay bales, troughs, cart wheels), 3 Picket Pen (white pickets, a
          grass and flower border), 4 Garden Pen (adds a hedge, lamp posts, flower boxes, stepping stones), 5 Stone
          Paddock (mossy stone wall, lantern pillars, cobbled edge), 6 Castle Yard (battlements, banners, torches,
          corner towers with blue roofs and flags), 7 Royal Garden (marble balustrade, gold-capped pillars, red
          banners, golden urns, red carpet), 8 Crystal Sanctuary (marble walls grown over with glowing crystals,
          sparkling corner clusters), 9 Golden Palace (golden railings, gem-topped pillars, palace towers, a
          crowned golden arch, a rainbow trim). The gate posts change with each look
    - [x] The green button names the next pen ("Next: Farm Pen") over its price (built, proposed)
    - [x] An animation every time the pen is upgraded, made to look excellent (decided 5 Dec 2026: "Create an
          animation for every time you upgrade your rolling stick and pen space, make it look excellent"; built,
          the look and timings proposed; README "Upgrade shows"): a flash and shockwave at the gate, two sparks racing
          round the fence line with the new fence rising out of the ground behind them, the floor spreading out, then
          a burst of light, sparkles, confetti and fireworks over the pen and a banner naming it. On the owner's
          screen a big "PEN UPGRADED!" card in rainbow letters (the pen's name, level and room; confetti), in place
          of the "Bigger pen!" message. Players nearby see the show in the world but not the card. No sound yet
    - [x] Nothing a pen adds blocks the gate or the ground where eggs go, or reaches into the next plot (built,
          checked by tests)
- [ ] One pet pen per plot (decided)
    - [ ] Capacity: 10 pets at Pen Level 1, +1 per level, up to 18 for now (decided)
    - [ ] Each level bought with dollars, or buy the next level with Robux (decided)
    - [ ] Every pet in the pen roams freely
    - [ ] Eggs hatching at once: 2 at Pen Level 1, +1 per level, up to 10 (built; replaces nests, decided)
    - [ ] Hatched pets pop out of the egg and start roaming (built: the egg bursts open; the 10 rarest pets roam,
          walked round by each player's device)
    - [ ] Dollars are paid straight to the player every second (built; replaces the collect pad)
- [x] Hatch times by rarity, zone and weight (decided 4 Dec 2026; built 4 Dec 2026). They were Common 30 s, Uncommon
      2 m, Rare 5 m, Epic 15 m, Legendary 45 m, Mythic 2 h, Secret 4 h, Eternal 6 h. The owner: early eggs took too
      long; "common eggs should take 10-20 seconds, uncommon no more than a minute, rare between 1-2 minutes, epic 3-6
      minutes, legendaries should be 7-15 minutes, mythics 15-30 minutes, secrets 30 minutes - 2 hours, eternals 2
      hours- 6 hours, divine 8 hours. This should vary between zones, and depend on size."
    - [x] Each rarity's range runs from its first zone (the short end) to its last zone (the long end), longer by the
          same share each zone along, for a typical egg (50,000 kg) (proposed how it spreads; README "Hatching" has
          every zone's time). Divine has no runway egg yet: 8 h
    - [x] Weight (decided): lighter eggs grow quicker, heavier ones slower. The owner's example: a typical Secret T-Rex
          2 h, a Max size one "at least 5 times as long, so 10 hours for now". Then (decided 4 Dec 2026): the
          heaviest runway eggs (just under 50M kg) stay at about 4.3x (8 h 36 m for a T-Rex), and the Titanic eggs of the
          event go on from there to 7x at the heaviest, 99M kg (14 h for a T-Rex). Between (proposed): 0.5x at 100 kg,
          0.65x at 1,000 kg, 0.85x at 10,000 kg, 1.9x at 1M kg, 3x at 10M kg (`Config/Weights.HATCH_TIME`)
    - [x] The Titan Egg (Robux) opens at once, with no growing (built 29 Nov 2026)
    - [ ] Hatching continues offline at normal speed; 30x during each runway closure while you're in a server (decided);
          that works out to ~2x faster while online with today's 5-minute cycles and 10-second closures (e.g., a 15 min
          Prehistoric Legendary in ~8 min)
- [x] Hatching is manual (decided; built 29 Nov 2026): when an egg's timer finishes, it waits, ready, in the pen;
      nothing hatches on its own. Its board says "Ready to open!"
    - [x] Open it in the pen (walk up to it and press Open), or from anywhere in the Growing Eggs menu (see UI/UX)
          (built 29 Nov 2026: the Open prompt shows only to the egg's owner, once it is ready)
    - [x] Hatch animation + rarity reveal when you open it, **where the egg lies, with no cutscene** (decided 6 Dec
          2026: "Make it so hatching doesnt create any sort of cutscene, just when players open an egg either in their
          eggs tab or in their plot, the egg shakes, cracks a couple times or however you can make it, and hatches
          there in a good animation"; built, `HatchAnimationController`): everyone nearby sees the egg rock three times
          on its bed, crack twice with chips and light in the pet's rarity colour leaking out, swell and burst (flying
          blocks, flash, ground ring, sparkles; confetti and a light pillar for Legendary and rarer), and the pet
          spring out, spinning and growing, land where the egg was under its name, rarity and weight, then join the
          pen's pets. The "hatched!" message waits for it. The Hatch Animation setting turns it off (the egg just
          bursts). The timings and which rarities get confetti are proposed. Replaces the hatch show of 5 Dec 2026 (a
          cutscene on a stage of its own, `HatchShowController`), which is shelved. Opened from the Eggs tab,
          nothing extra plays in the tab: the egg hatches in the pen only (decided 7 Dec 2026: "keep as is").
- [ ] Skipping growth with Robux (decided): Skip on one growing egg (at the egg, or on its row in the Growing Eggs
      menu), or Grow All for every growing egg at once; skipped eggs become ready to open (see Monetization)
    - [x] At the egg itself (decided 5 Dec 2026: "add the ability to skip egg timers on the egg itself while its
          growing"; built, `HatchController`): a green SKIP button with the price under the egg's countdown board,
          and a Skip Growth prompt at the egg, only for its owner and not during the tutorial (both proposed)
- [ ] Getting home (decided): ride back up, or reset/die to respawn at your plot (~2 s)
    - [ ] Optional on-screen Reset shortcut, because Roblox's built-in reset is buried in the menu on mobile

### Progression
- [ ] Single soft currency: Dollars (decided; built): earned every second by pets in the pen and by selling pets
- [ ] Upgrades: Max Stamina (main progression stat: lets you hold on to bigger eggs deeper down; built so far through
      the training stick, the shop and trails), Stamina Regen, Agility, Run Speed, Jump, Pen Level, Hatch Speed
    - [ ] Max Stamina has no cap (decided): it can be upgraded forever, at rising cost, so future zones can ask for more
    - [ ] Costs rise steeply; big numbers shown abbreviated (1.2K, 30K, 4.5M)
- [ ] Zone teleport pads bought with dollars, in order (decided)
- [ ] Collection book (index) with per-rarity, per-zone, and full-completion rewards
    - [x] The Index (decided 29 Nov 2026: "the index needs to be created following this sort of design", the
          owner's "Dino Index" reference; built): an Index tab; "Pet Index" with CLAIM ALL; a page per zone and one for
          the Golem Egg, each with a zone card ("COMPLETE:" reward) beside its pets' cards in rarity colours
          (silhouette and "???" until found, "!" while a reward waits); the picked pet on the right (picture, rarity,
          $/s, MUTATIONS n/4) with its Rewards and CLAIM!; "Unlocked: n/62" along the bottom
    - [x] Each zone card shows the zone's look instead of its egg (decided 29 Nov 2026: "remove the egg on the left,
          and replace it with an image representing that areas look. For example, forest should have a forest
          background"; built): a 3D picture of a little corner of the zone (its ground, cliffs, backdrop and props, from
          the map's own pieces) under its sky
    - [x] The Golem Egg's page, which has no zone, shows a golem sanctum (decided 30 Nov 2026: the rocky quarry was "a
          nice idea but try something different, more fantastical or whatever represents golems"; built): the
          Fortress Golem as a giant statue on a rune-carved dais in a glowing magic circle, a gold and rose halo behind
          it (it is Divine), rune pillars crowned with amber crystals, and rock islands floating in a starry twilight
          sky
    - [x] The Index laid out like the owner's five references (decided 30 Nov 2026: "here are some references for
          how i want the index to look, take note of the art underneath the name of the zone on the left"; built):
          each zone card is a tall view down a winding path into the zone, the way the references' painted art is,
          in the game's own blocky style (cliffs, trees or reef up both sides, a landmark far off under the sky, the
          distance fading into haze), darkening to a smaller dark green "COMPLETE:" box at its foot (reward on one
          line, **CLAIMED!** once claimed); square pet cards four to a row, in rarity colours criss-crossed with
          thin lines; and under each page's pets a green "found/total" bar ("8/8") with a bundle of cash at its end.
          The golem sanctum is recomposed the same way: a flagstone path between rune pillars up to the golem
          statue under its halo
    - [x] The Fortress Golem taken out of the sanctum (decided 30 Nov 2026: "remove the fortress golem from its
          picture/view"; built): the dais now holds a golem's heart, a great glowing crystal circled by carved
          stones, in the halo (proposed: the owner can ask for the dais to be left empty instead)
    - [x] Painted zone pictures, not 3D views (tried 30 Nov 2026: "Try painted pictures and we will see what looks
          better"; decided 1 Dec 2026, after comparing the two side by side: "Keep painted"; built): each page's card
          shows a picture painted in 2D like the references' art (a view down a path between terraced cliffs to the
          zone's landmark, brushed over and lit), uploaded to Roblox. The Studio-only switch used to compare them is
          gone. The 3D views are shelved: the server no longer builds their scenes, and `PICTURES = "Views"` in
          `Config/Index.luau` brings them back
    - [x] Five paintings redone (decided 1 Dec 2026: "Jungle doesnt look too much like a real jungle, snow looks too
          plain, ocean lacks detail or interesting sights, and prehistoric isnt distinct enough"; built), each its own
          scene rather than a path between cliffs: **Snow**, an evening on a frozen lake mirroring pink peaks, the
          northern lights and ice spires, icicles on the cliffs and a cabin with a warm window; **Jungle**, a muddy
          trail through rainforest (giant buttressed trunks wound with vines, lianas, banana plants, monstera,
          heliconia, a macaw and a toucan, blue butterflies) to a temple at the foot of a waterfall in the mist;
          **Ocean**, a sandy trail between sunken columns and coral to a shipwreck, a whale overhead, jellyfish, a
          turtle, a school of fish, a treasure chest and an anchor; **Prehistoric**, a swamp at sunset under a smoking
          volcano with long-necked dinosaurs wading, flying reptiles crossing the sun, tree ferns, giant trees and a
          giant's bones by the trail. The old paintings are kept in `tools/out/index-paintings-old/` (not in git)
    - [x] The Golem Egg's page painted with a giant feel (decided 1 Dec 2026: "something giantesque... a painting that
          give off a 'giant' feel", after the owner's references of a giant sword in a valley, a desert citadel and
          frozen giant statues; built): a stone giant as big as the mountains sits among the clouds at sunset with its
          knees up, cradling a glowing egg, a crystal heart in its chest and glowing eyes, moss and trees on its
          shoulders, a second giant striding far off; a giant's sword and shield lie by the trail, and a tiny
          traveller in a red cape rolls an egg towards it. (The sanctum with the golem's heart is gone from the
          painting; the shelved 3D view still has it.)
    - [x] Rewards pay money and stamina, scaling with zone and rarity (decided 2 Dec 2026; amounts proposed 29 Nov
          2026, built): a pet found pays 100 s of a typical Normal one's income and a tenth of its egg's stamina
          requirement as Max Stamina for good; a page completed pays as much again as all its pets.
    - [x] Zone saddles (decided 2 Dec 2026: "there should be a reward for a unique saddle pertaining to that zone,
          that gives bonus total stamina and scales with zones"; built): completing a zone's page also gives that
          zone's saddle (`Config/Saddles.luau`), drawn in the zone's colours in cloth with a glowing gem of its own on
          the horn and each side (the Volcano's trim glows). The Giants Egg's page gives no saddle (proposed). Saved in
          `Saddles`
    - [x] Saddles are picked, and each one's boost depends on its rarity (decided 2 Dec 2026: "make saddles
          choosable, but the percent stamina boost given per saddle depends on the rarity of it"; built): each zone's
          saddle has a rarity rising zone by zone, Forest Common, Desert Uncommon, Snow Rare, Jungle Epic, Ocean
          Legendary, Volcano Mythic, Prehistoric Secret (proposed), and multiplies Max Stamina by its rarity's boost:
          Common +5%, Uncommon +10%, Rare +15%, Epic +20%, Legendary +25%, Mythic +30%, Secret +40% (Eternal +50%,
          Divine +60% for later; proposed). The one picked is on every pet ridden and only it counts. Picked on the
          Index: a claimed zone page's button says **EQUIP!**, or **EQUIPPED!** for the one on (tap it to take it off);
          the saddle's name, rarity (in its colour) and boost are over the box. A newly won saddle goes on if it
          beats the one on. Saved in `SaddleEquipped`; remote `EquipSaddle`. Read as a rarity for each zone's saddle;
          the alternative, saddles won at a random rarity, was not built
    - [x] Each saddle has its own design from its zone's theme, with a small picture of it beside the equip button
          (decided 2 Dec 2026: "each saddle should have its own design based off the theme of their zone, there
          should be a small image of it next to the equip button", then "make the saddles cooler and more
          distinct"; built): `Shared/SaddleDesigns.luau` gives each its own shape: Forest leafy antler branches,
          toadstools and an acorn; Desert golden wings round a glowing sun, tassels and a gold pyramid; Snow an ice
          back, a crown of glowing ice shards, fur and icicles; Jungle a great feather fan, tiger stripes, palm fronds
          and a tiki mask; Ocean a scallop shell back, a wave curling away behind, starfish and a clam with a glowing
          pearl; Volcano an obsidian throne with glowing-tipped ram's horns, lava cracks and drips and a magma orb in
          claws; Prehistoric amber-glowing stegosaurus plates, tail spikes, ribs, teeth and a triceratops skull (the
          pieces chosen are proposed). The picture is a turning 3D view (`PetRig.buildSaddle`) in a
          small square left of the zone card's button, on every page that has a saddle, won or not
          Per-rarity rewards and a full-completion reward are not built. The reference's "EQUIP SADDLE!" banner was
          left out
- [ ] Rebirth: on hold for now (decided); first candidate for a post-launch update

### Onboarding / FTUE
- [x] The tutorial (decided 3 Dec 2026: "Plan out a short tutorial for new players, it can be players spawning in their
      own hub, and then a short playful explanation of how to jump on an egg, and where they would have to jump on a
      starter egg themselves and catch it", then "Go on to hatching", then "Yes, build it"; built 4 Dec 2026; changed
      the same day (decided): "Make new players start near the jump zone already, and make it so they cant see any
      other eggs or players until the tutorial egg has been claimed, remove pip, keep the text bubbles but move them
      somewhere or make it block less of the screen". The lines and numbers below are proposed; they are in
      `Config/Tutorial.luau`). About two minutes, for brand-new players only. It replaces the earlier "guided first
      ride on a slow tutorial egg" and "arrow to your plot -> place egg -> hatch -> starter pet" items:
    - [x] No guide (decided 4 Dec 2026: Pip, the chick in a cracked shell, was taken out with its model, its hops and
          its demo jump). The lines show in a small white bubble at the top right, just under the Skip button, that
          grows only as tall as its words (decided: moved from the middle of the top of the screen, and made about
          half as wide, so it blocks less; the top right confirmed by the owner, 4 Dec 2026: "Top right is fine");
          they move on by themselves or with a tap
    - [x] 1 Start at the runway (decided 4 Dec 2026): new players appear on the START ZONE facing the runway, not at
          their plot (and appear there again if they respawn before the catch). The side tabs and the wallet stay
          hidden until the end; only the stamina bar and a Skip button show (Skip asks "Sure? Tap again" first). The
          walk from the pen along glowing footprints was taken out with it
    - [x] Nothing else in sight before the catch (decided 4 Dec 2026): on the new player's screen only, other eggs are
          not drawn, announced or landed on, and other players (and the pets they ride) are see-through, with their
          name tags off and nothing to bump into; chat bubbles and Roblox's player list are put away too (proposed:
          the chat window stays). Everything comes back the moment the egg is caught (or on Skip)
    - [x] 2 How to jump: "Welcome! Eggs roll down this runway. Catch one and it's yours!"; "Don't step on the runway,
          it's WAY too fast. SPLAT!"; "Run off the edge, then steer onto an egg with the A and D keys!" (or thumbstick,
          or left stick); "You can float for 3 seconds. Make them count!"; "Your egg is waiting for you. GO!"
    - [x] 3 Your starter egg: waits just past the START ZONE (30 studs past where the Forest's eggs land, in the middle
          of the runway), rocking, with a glowing ring and a "YOURS!" sign over it. Only its player can get on it;
          other players (not in the tutorial) see it but are not drawn to it (built that way, so every device shares
          one list of eggs). A medium-sized Forest Common egg that starts rolling the moment they run off the edge, at
          half a Common egg's speed (22 st/s). The wider jump pull was not needed: the egg waits in the middle and rolls
          slowly, and the usual pull reaches it. A miss costs nothing: no splat, back on the START ZONE in a puff
          ("Whoops! Eggs are slippery. Try again!"), the egg back where it waits
    - [x] 4 Catching it: the claim meter and the stamina bar explained one at a time; obstacles still bump the egg but
          can't throw the rider off; stamina stops at a quarter of Max Stamina instead of running out (the ride drains
          more slowly when it has to); the gaps in the banks act like walls. "CAUGHT IT!" with confetti. (The rider's
          air punch is not built)
    - [x] 5 Home: jumping off brings a friendly puff (no splat) that puts them at their gate
    - [x] 6 Growing it: "This pen is ALL yours! Pick your egg from the bar at the bottom." An arrow points at the egg in
          the hotbar until they hold it, and a glowing spot in the middle of the pen shows where to put it down. It
          grows in 10 s (as a typical Forest Common egg does since 4 Dec 2026; a Common took 30 s before) while the bubble
          explains that rarer eggs take longer
    - [x] 7 Hatching it: "It's ready! Walk up and press Open!" with an "OPEN ME!" sign over the egg. It bursts open as
          every egg does, and "NEW PET!" and the pet's name come up big. No mutation on this one. (The egg's shake and
          crack, the hatch reveal for every egg, are not built)
    - [x] 8 Your first pet: it roams the pen as usual, and the side tabs and wallet (with the dollars counter) pop back
          in with a bounce, all at once ("It lives in your pen and earns you dollars every second!"). Riding pets is
          left for later
    - [x] Rules: only players with no eggs or pets and nothing claimed get it (saves from before the tutorial count as
          done if they have anything); Skip at any time. Leaving before the catch starts it over next time; leaving after
          it picks up at planting, growing or hatching, so nobody gets two free eggs. An egg caught instead of the
          starter egg leads them through just the same. It is done once the pet hatches. If the runway is closed, the
          bubble says so ("The runway's closed for now. It opens again soon, wait right here!") and the starter egg
          comes back when it opens. Magma Rain meteors and Titanic eggs leave a starter egg and its rider alone, and a
          miss before the catch never offers a revive (retries are free). The admin panel's Me tab has Restart (which
          puts you on the START ZONE) and Finish buttons for the tutorial
- [ ] Practice duel against an NPC coach that teaches Perfect / Great / Good / Poor timing
- [ ] First runway closure explained with a quick popup ("Eggs hatch 30x faster right now!")
- [ ] First time a player tries an egg above their stamina, a tip explains the requirement number
- [ ] Tutorial unlocks HUD elements step by step; skippable for returning players (built in part with the tutorial,
      4 Dec 2026: the side tabs and wallet hidden until the end, then all back at once; a Skip button throughout)

### Retention
- [x] Daily rewards (decided 5 Dec 2026: "create a daily reward system, 7 day loop"; built, Config/Rewards): one
      reward a day, the day turning over at midnight UTC, opened from the gold calendar tile in the top right corner
    - [x] The seven days (decided 7 Dec 2026: "change daily rewards to 5 min of 2x training, 10 min of income, 2x
          luck for 5 min +1 revive, 2x training and money for 10 min, 2x hatch speed for 15 min, and lastly 7th day
          reward should be 15min of income, 5min of 4x luck, 2 wheel spins"; then "make day 4 be +1 revive and +1
          wheelspin"; built): day 1 x2 training for 5 minutes; day 2 10 minutes of income; day 3 x2 luck for 5
          minutes; day 4 1 revive and 1 wheel spin; day 5 x2 training and x2
          money for 10 minutes; day 6 x2 hatching speed for 15 minutes; day 7 15 minutes of income, x4 luck for 5
          minutes and 2 Lucky Wheel spins. (Replaced the 5 Dec days: 5 min income, x2 luck, x2 money, training and
          money, x4 luck, hatching, and a bigger chest.)
    - [x] The x2 luck (day 3) and the revive (day 4) are two days (decided 7 Dec 2026, when the owner gave day 4 its
          spin too)
    - [ ] The days' names (proposed): 1 "Warm Up", 2 "Pocket Money", 3 "Lucky Day", 4 "Extra Life", 5 "Power Up",
          6 "Quick Hatch", 7 "Treasure Chest"
    - [ ] A missed day loses nothing (proposed): the next login gives the next day's reward; after day 7 it starts
          again at day 1
    - [x] Luck prizes boost the whole server, like the shop's luck (decided 5 Dec 2026: "Whole server"; built; eggs
          on the runway are shared, so luck for one player only would change what everyone sees), with a message
          saying who started it
    - [ ] "Income" is minutes of what the player's pen earns a second when they claim it (proposed), at least $2 a
          second, so a new player still gets something
- [x] Playtime gifts (decided 5 Dec 2026: "gives rewards every 5 minutes up to an hour of playtime"; built): 12
      gifts, one every 5 minutes of play, opened from the pink present tile in the top right corner
    - [ ] They count play since the first login of the day (UTC), across servers, and start again on the first
          session of a new day, never in the middle of one (proposed)
    - [ ] The gifts (proposed): 5 min $ (2 minutes of income), 10 x2 training 5 min, 15 a revive, 20 $ (5 min),
          25 x2 money 5 min, 30 a wheel spin, 35 x2 hatching 10 min, 40 $ (10 min), 45 x2 luck 5 min, 50 x2 money
          10 min, 55 x2 training 10 min, 60 $ (15 min) and a wheel spin
    - [x] Robux speeds them up (decided 5 Dec 2026); see Monetization
- [x] The Lucky Wheel (decided 5 Dec 2026: "a daily free spin wheel. Player can use robux to get more spins"; built):
      one free spin a day, opened from the violet wheel tile in the top right corner; more spins bought or won
    - [x] Ten prizes (decided 7 Dec 2026: "change 10 min cash to 5 min cash, add 4x luck and 30 min cash, they should
          be amongst the rarer rewards"; built; on 5 Dec the owner had cut the wheel to eight, "reduce the amount of
          rewards in the wheel to 8", taking those two off). Chances (proposed, but the two new ones the rarest after
          the egg, decided): $ 5 min of income 25%, x2 money 10 min 16.5%, x2 training 10 min 16.5%, x2 hatching 15
          min 13.5%, x2 luck 10 min 10.5%, 2 revives 9%, +1 spin 4.5%, $ 30 min of income 2.5%, x4 luck 10 min 1.5%,
          the Obsidian Drake's egg 0.5% (decided 5 Dec 2026: "It should be a .5% chance to pull from the wheel").
          Every slice is drawn the same size and the panel lists every chance, as Roblox asks of paid random prizes
    - [x] Ten slices are narrow, so each slice's words read along it (built, proposed), the two rare prizes in gold
          (with a gold border and a twinkle in the prize list, which runs most likely first), and the Drake's egg wears
          a DRAKE EGG tag
    - [x] The Drake's egg shown in the wheel (decided 5 Dec 2026: "show the obsidian drake egg visual in the wheel";
          built): the egg drawn in 3D in its own violet slice on a pale glow, upright as the wheel turns, the wheel
          opening with it under the pointer; and turning on the jackpot card beside the wheel with its 0.5%
    - [x] The Obsidian Drake (decided 5 Dec 2026, with three pictures of prowling, spiked, wingless drakes: "make the
          pet obtainable from the wheel an obsidian drake, something like this, it should be dark, will be an
          eternal"; built): an Eternal pet only the wheel gives, a dark drake of black volcanic glass with violet
          cracks glowing through its hide, violet embers and a violet aura. It replaces the Jackpot Jackalope, which
          was the wheel's pet for a few hours and is shelved (as a Secret)
        - [x] Redrawn slimmer and more agile, its head unlike the Lava Dragon's (asked 5 Dec 2026: "the draks head
              looks a little too similar to the current lava dragon, make it looks a bit different, maybe slimmer ...
              its body could be a bit slimmer as well, should just look more agile overall"; built): a lean body with a
              narrow waist on long legs, a long tail held up off the ground ending in a glass blade, thin blades
              down its neck, back and tail, and a narrow arrowhead head (a pointed snout with a glass keel, a closed
              mouth lined with violet light and two fangs, slanted slit eyes, two long straight horns lying back
              along its neck). It walks rather than stomps. Asked to "Change it more", a third design was drawn the
              same day (a cat-like sprinter on its toes, speed chevrons on its flanks, a short hornless head under
              one tall glass crest), and turned down: "i much prefer the previous design, this one is way too sleek
              and doesnt resemble a drake at all" (decided), so this one came back, until the fourth replaced it
        - [x] A fourth design, more like the owner's first picture (asked 5 Dec 2026, with the picture of a spiky
              wingless drake on the prowl: "if possible make one more iteration or change or new deisgn more akin
              to the first pic i sent, after this last attempt ill decide on a final model"; built), chosen as the
              Drake's final look after seeing all four side by side (decided 5 Dec 2026: "use the 4th, prowler
              design, the others wont be needed"; the other three were not kept): a drake on the prowl,
              high heavy shoulders, its head held low on a short thick neck, a long tail curling up to a point,
              violet cracks, raised bands of armour, a ridge of great glass spines from brow to tail with smaller
              ones down the sides of its neck, and a broad heavy-browed head with small glaring eyes, a crest of
              spines, two ridged horns sweeping back and a shorter pair, and jaws open on white fangs and a violet
              glow; front legs reaching forward on four-clawed hands
    - [x] Its own egg, hatched as usual (decided: "It would have its own egg, and it would have to be hatched as
          usual"; built): the wheel gives the Obsidian Drake Egg (black glass, violet cracks and eyes, a blade ridge,
          swept-back horns, embers), which goes into the player's eggs to be put down in the pen and hatched like any
          other, and hatches the Drake Normal or in a mutation like any egg
    - [x] A random size (decided: "the size, would be random"; built): the egg's weight is rolled like a runway
          egg's, and sets the Drake's size, income and riding cost
    - [x] Magma (decided: "will have a chance to come out as magma only during the magma event ... when the magma
          event is going on, it should have a 5% chance to come out as magma if pulled"; built): during Magma Rain,
          5% of the Drake eggs the wheel gives are magma eggs, which hatch a Molten Drake; never at other times. The
          pop-up says "Magma Obsidian Drake Egg"
    - [x] The Drake's zone (decided 5 Dec 2026, asked whether its egg should count as the furthest zone the player
          has reached or always the last: "Always Prehistoric"; built): its egg always counts as a Prehistoric egg, so
          it grows, earns and rides like a Prehistoric Eternal whatever stage the player is at
    - [ ] The Sell stall doesn't buy the Drake's egg, so it is never sold by mistake (proposed); everyone in the server
          is told when someone wins one, in gold, or in orange for a magma one (proposed)
- [x] The reward panels redrawn "much better and way cooler" (asked 5 Dec 2026; built): bright cards with thick dark
      outlines, whatever waits to be claimed on a gold card that pulses over turning light rays, claimed ones green
      under a big tick; a drawn treasure chest for day 7 and drawn presents for the gifts, with a bar filling over the
      hour of play; a big bright wheel with blinking bulbs, a clicking pointer, a SPIN hub and gold rays behind it, a
      jackpot card and a chip for each prize; a YOU GOT! pop-up over a dimmed screen and a burst of rays (the look
      and layout proposed)
    - [x] The Daily, Gifts and Spin tiles moved up into the top right corner, away from the middle (asked 5 Dec 2026:
          "move the buttons already high up on the screen higher up and less near the middle"; built); the admin
          button, which only admins see, moved under them
- [x] Personal boosts (built with the rewards above): x2 money (multiplies the pen's income, on top of the x2 Dollars
      pass and the Friend Boost), x2 training (each rep on the training stick, on top of its 2x bubbles) and x2
      hatching (eggs in the pen grow twice as fast), shown as timers at the top left under the luck timer
    - [ ] Winning one that is running adds its time; the strongest running one counts; they stop while the player is
          offline and carry on when they come back; offline earnings don't count the money boost (proposed)
- [ ] Daily quests (e.g., claim 5 eggs, win 2 duels, claim a Desert egg, hatch 2 Rares, get 3 Perfects in one duel)
- [x] Offline earnings (decided; built): you get the dollars your pets would have earned in your first hour offline,
      and no dollars at all beyond that hour; a "Welcome back" summary shows what you got (eggs keep growing the whole
      time you're away)
    - [x] The summary is a "Welcome Back!" popup like the owner's reference (decided 21 Nov 2026; built): a treasure
          chest heaped with cash, "OFFLINE EARNINGS:" and the amount in big gold letters, how long you were away,
          a purple "Claim x3" (Robux) and a green "Claim!"
    - [x] Claim x3 costs 49 Robux, one developer product (decided 21 Nov 2026; built)
    - [x] Shown every time you log in, however short the time away, as long as your pets earned something
          (decided 21 Nov 2026; built; a new player or an empty pen still sees nothing); under a minute away it
          says seconds ("12s")
    - [x] The close button claims at x1 (decided 21 Nov 2026), and anything not claimed is paid when you leave, so
          nothing is lost (built)
    - [ ] Earnings use what the pen earns as you come back, the x2 Dollars pass included (proposed)
- [ ] Global leaderboards (decided 21 Nov 2026, from the owner's reference: the same three boards, in the game's
      own design; built): every server's best players, on three boards in a row beside the start zone facing into
      the hub
    - [x] Clear of the first zone's cliff (decided 2 Dec 2026: "the walls clip in the leaderboards"; built): the row
          stands 25 studs into the hub instead of 9, in front of the cliff blocks that reach about 18 studs in where
          the runway's mouth widens
    - [x] Top Stamina (Max Stamina), Top Collectors (different pets ever had, each variant counting: a Gold Fox and a
          Fox are two; selling a pet does not take it off the count; proposed reading of the reference's "variants"),
          Top Earners (dollars a second from the pen) (built)
    - [x] The look (decided 2 Dec 2026: "make the leaderboards look much better"; the arcade style proposed;
          built): an arcade hall of fame. A two-step stone plinth with a gold edge; a deep cabinet framed by a bezel in
          the board's colour, gems at its corners and marquee bulbs all round it chasing two lit, one dim; a banded
          pillar each side topped with a glowing lamp; a big blocky egg crest on top bearing its emblem (a lightning
          bolt, a paw, a coin). The screen is drawn like the game's panels: a glossy title band with an EVERY SERVER
          tag, column labels, a card a player with their face, glossy gold, silver and bronze for the top three, a
          crown for the first, and dim numbered places where nobody is yet; 8 rows. Under it, each player's own line:
          a YOU badge, their face, their score, and their place in a pill ("#100+" past the top 100). (Before: a stone
          plinth, a white rim between two banded pillars, the same crest, plain rows)
    - [ ] "Top Egg Claimers", the first board, is shelved (kept in Config/Leaderboards); eggs stolen and rarest hatch
          boards still to come
- [ ] Community-join reward; opt-in Roblox experience notifications ("Your Mythic egg is ready to open!")

### Server Events (decided 1 Dec 2026: the Titan Egg and Magma Rain; Egg Avalanche removed; Shiny Hour on hold)

The Titan Egg event is called the **Titanic Egg** (decided 2 Dec 2026: "change the name of the titan egg event into
titanic egg event", when the Robux egg became the Titan Egg; built: every name on screen, `CycleClock.EVENT_NAMES`,
the warning, splashes, timer, the egg's TITANIC label, the knock-off and trample messages and the admin buttons; the
code still calls it "Titan"). Below, "Titan Egg" and "Titan egg" mean this event and its egg.

The owner, 1 Dec 2026: "Create the titanic egg event, and magma rain event. They would interchange every 30 minutes,
would have an announcement on screen, perhaps a timer as well showing the next event starting." Numbers in
`Config/Events.luau`; rules in `Logic/RunwaySim`, run by `EventService`; on screen `EventController`, `Ui/EventBanner`,
`MagmaRainController`.

- [x] Rotation (decided 1 Dec 2026): the Titan Egg and Magma Rain take turns every 30 minutes, each once an hour
      (Titan Egg on cycle 0 of every 12, Magma Rain on cycle 6, where the Egg Avalanche was); each lasts its one cycle
      (5 minutes: from sunrise until the runway closes) (built)
- [x] On screen (built): a timer bottom right, just above the day and night clock, always counting down to the next
      event, or showing the one on in its colour with the time it has left; a line in the shiny announcements a minute before one begins (proposed); a big splash as it begins
      (TITAN EGG! / MAGMA RAIN!) and when the Titan egg is won (TITAN EGG WON!); a line when one ends
    - [x] The timer restyled after the owner's reference (decided 2 Dec 2026: "a timer somewhere so players know when
          next events starting or ending"; built): like the day and night clock, a band fading out to the left,
          tinted the event's colour, with the event's picture, its name small ("MAGMA RAIN") and the time big ("in 6m
          16s"); while one is on, "TITAN EGG • Snow" and "3m 12s left" on a stronger band
- [x] The admin panel's Events section starts and stops each event (built). Both can be on at once, and several
      Titan eggs: each Start a Titan Egg lands one more (decided 1 Dec 2026: "Make it so in the admin panel i can
      activate both events at once ... Make it so i can create multiple titanic egg events at the same time"); the
      Titan Egg event is over once every Titan egg on is claimed, or the runway closes
- [x] Titan Egg (built): one Titan egg lands at the start of a zone picked at random, each zone as likely (decided;
      the start of its zone confirmed 1 Dec 2026), coming down out of the sky with a thud and a ring across the ground,
      and rolls down its zone lap after lap until someone claims it or the runway closes; it lands again a few seconds
      after cracking or going over the edge
    - [x] The event ends when the egg is claimed (decided 1 Dec 2026): no other Titan lands that cycle
    - [x] As easy to jump on as any other egg (decided 1 Dec 2026): the red circle picks it, and the jump magnet takes
          hold from any height beside it (it stands far taller than a leap reaches) and pulls the jumper up its side
          onto its top, faster than onto other eggs (`JumpAim` `tall`, `Tuning.JUMP_MAGNET_TALL_SPEED`, proposed)
    - [x] One rider at a time, like any egg (decided 1 Dec 2026: "1 rider at a time, but players can duel for it");
          duelling for it waits for egg duels, which are not built or planned in detail yet. The first design's up to 4
          riders on one claim meter, its map marker 60 s ahead, and its riders' stamina draining at the zone's Common
          rate were dropped
    - [x] Weighs 50 million to 99 million kg (decided 26 Nov 2026, confirmed 1 Dec 2026), the heaviest the rarest
          (proposed: `Weights.TITANIC_ROLL`). Any egg of 50 million kg or more is a Titan egg (`Weights.TITANIC_KG`)
    - [x] Much larger than even the largest eggs, varying with its weight (decided): twice the size a runway egg of its
          weight would be (proposed: 68 to 96 studs across before rarity), but never wider than 70% of its zone
          (proposed; so in the Forest and Desert most Titans are about the same size). Labelled TITAN, readable from far
    - [x] Tramples anyone in front of it, knocking them off their eggs or pets (decided): an egg it catches up with
          (ahead of its middle, touching it, and slower than it) is flattened (it cracks, and comes back like a cracked
          egg) and its rider knocked off ("Trampled by the Titan Egg!"); so is anything under it as it lands; anyone on
          a pet it touches is knocked off their pet. An egg overtaking it from behind passes through (proposed). It
          rolls 15% faster than its rarity (proposed) so it catches up with eggs in its way, and tramples obstacles
    - [x] Needs more stamina than the large and rare eggs of its zone, but comparable to its zone (decided): 1.2 times
          what the hardest egg its zone drops can need, for its commonest, lightest Titan, up to 1.6 times for its
          rarest, heaviest (proposed). Takes twice its rarity's claim time (proposed)
    - [x] Any of the zone's eggs (any of its pets), rarer ones less likely (decided): the zone's usual odds with every
          rarity above its commonest 1.5 times as likely (the earlier "tilted toward the zone's rarer pets", proposed
          amount), and its Secret and Eternal eggs each half as likely as the rarity before them (proposed)
    - [x] Claimed, it goes into the inventory like any egg, and its pet hatches Titanic (the only eggs that can
          hatch Titanic-size pets, with the fuse machine: decided)
- [x] Magma Rain (built): a volcanic atmosphere everywhere, the hub too (decided 1 Dec 2026: "turn the skies into a
      dark volcanic atmosphere"; the hub as well), blended in over 3 seconds: the light dims a little and warms, a
      thick ember-red haze hangs in the distance, ash and embers drift down
    - [x] Made "much cooler" (decided 2 Dec 2026: "make the meteor event look much cooler as well, from the actual
          meteor, the landings, color of the sky"; the looks proposed; built):
        - [x] The sky turns volcanic: near-black crimson overhead, glowing ember red towards the horizon, dark blocky
              ash clouds drifting across it. Each device hangs a shell of glowing parts round its camera out past the
              fog, which the fog paints its colour (Roblox's own sky cannot change colour by day, and an Atmosphere
              would switch off the place's fog)
        - [x] The marker: a scorched disc with a glowing rim and a ring of glowing blocks turning round it, filling
              with orange, pulsing faster and closing in as the moment comes, embers rising from it
        - [x] The meteor: a lumpy blocky rock 7 studs across, cracked with glowing magma, wrapped in a hot glow, with
              a ribbon of fire and a trail of smoke that hangs in the sky
        - [x] The landing: a blinding flash, a shockwave across the ground, a pillar of fire, embers and chunks of
              rock flung out, and a crater of broken rock round a lava pool that cools from white-hot to black and
              smokes, sinking away after 8 seconds; the camera shakes within 120 studs
    - [x] It stays day, and the map only a little darker (decided 1 Dec 2026, after the first play test: "magma rain
          makes the sky turn to night, it shouldnt, it also makes the map just a bit too dark, reduce that"; it had sunk
          the sun to dusk). The sky stayed blue until 2 Dec 2026 (above)
    - [x] Small meteors rain down on the runway (decided), where players can see them (decided 1 Dec 2026, after the
          first play test: "i couldnt see any meteors falling or landing ... either i cant see them, or theyre too
          infrequent"): one near each player about every 2 seconds (proposed), 30 to 320 studs in front of them (from
          the start of the runway for a player at the hub)
    - [x] They land at random on the paths eggs roll (decided 2 Dec 2026: "have the meteors land randomly on the
          paths eggs travel"; built): each is aimed at an egg picked at random, landing on its path up to 16 studs
          ahead of or behind where it will be and 2 across (proposed). Three in four at an egg in front of a player
          picked at random, the fourth at any egg on the runway (decided 2 Dec 2026: the "middle option" of near
          players, anywhere, or both, so the rain falls all down the runway and magma eggs turn up in other zones too).
          With nobody about, or no egg in front of them, any egg on the runway; with no egg on the runway, none falls.
          (Before: a quarter at the egg or pet a player rode, nearly half at a riderless egg, the rest anywhere)
    - [x] A small marker shows where each will land (decided), over the 2.6 seconds before it lands (proposed), so a
          rider who sees it can steer away; the meteor streaks in from high in the sky for its last 2.2 seconds (their
          looks: above)
    - [x] Meteors knock players off their eggs and pets (decided): a knocked-off rider tumbles into a leap (they can
          still land on another egg) and their egg rolls on; 9 studs' reach (proposed)
    - [x] An egg nobody is riding that a meteor hits may turn into a magma egg (decided: "the only way for an egg to
          turn magma is one that is not being ridden"): a 40% chance (decided 2 Dec 2026: first "increase mutation
          chance to 50% after being hit", then "lower the chance to 40%"; it was 30%). A magma egg is drawn jet black with its
          pattern glowing and glowing cracks, labelled "Magma"; a lineup egg stays magma lap after lap; claimed, it
          is a magma egg in the inventory and the pen, and its pet hatches Molten (read as the game's Molten mutation)
    - [x] A magma egg needs no more stamina and sells for no more than the same egg without it (decided 1 Dec 2026)
- [x] Egg Avalanche (one full cycle with 2x eggs in every zone): removed from the game (decided 1 Dec 2026: "egg
      avalanche gone"); Magma Rain took its slot

### Social
- [ ] Egg duels + steal announcements (above)
- [ ] Friends-in-server luck bonus
    - [x] Built instead as a Friend Boost (decided 2 Dec 2026, from the owner's reference: "a friend boost line and a
          button to invite friends"; built): "Friend Boost: 0%" at the bottom of the wallet, bottom left, with a green "+"
          that opens Roblox's own invite window (`Services/FriendService`, `Logic/Friends`)
        - [x] It raises what the pen earns (decided 2 Dec 2026: "Pen income", over luck or Max Stamina; built)
            - [ ] Each Roblox friend in the same server adds +10% to it, up to +50% for five friends (proposed;
                  `Tuning.FRIEND_BOOST_*`); offline earnings leave it out; both friends get a message when the other
                  joins (proposed)
- [ ] Trading: not planned (decided)

### Monetization
- [ ] Robux egg (decided): 1 premium egg, the Golem Egg with 6 golems (decided 26 Nov 2026; see the roster), bought
      in the shop, goes straight to inventory
    - [ ] It never appears on the runway, so a paid egg can't be stolen or cracked
    - [ ] Odds shown before purchase; hidden where PolicyService reports paid random items are restricted (built:
          the card shows each golem's chance; the server refuses the purchase where paid random items are
          restricted)
    - [x] A limited-time egg (decided 29 Nov 2026: "the golems will be put into a limited time robux egg, the design
          and prices should be the same as what you see here"; built): a card at the top of the shop's Featured
          section like the reference ("New!", "GOLEM EGG", "Limited Time!", "Ends in ...", a tile per golem with its
          chance, the rarest big and shown Molten, gift buttons) and its egg model (`Designs.GolemEgg`, mossy carved
          stone with glowing amber runes and a golem face). The rarest is no longer shown Molten (3 Dec 2026, below)
    - [x] Made "100x better" (decided 29 Nov 2026: "make the Golem egg and its shop UI 100x better"; built, the look
          proposed): the card a night scene (moon, stars, mountains, ruins, floating rune stones) with the egg turning
          on a glowing pedestal over turning rays (tap a golem to stand it there instead), a gold title with a light
          sweeping across it, a "LIMITED TIME!" ribbon, the time left, the Divine tile in a shimmering frame; buying
          plays a show (the egg shakes, a flash, the best golem in a burst of light, the rest under it); the egg
          redrawn as a relic of carved temple stone with a rune band, a molten crack, crystal eyes and a crystal crown
    - [x] Divine (decided 29 Nov 2026; built): a ninth rarity above Eternal for the rarest golem, at 1% (decided).
          Its numbers are proposed: pale radiant gold, income 40 (Eternal 25), pet speed boost 2.25, ride cost 13,
          egg size 1.5; no runway egg drops it yet
    - [x] Prices (decided 29 Nov 2026, the reference's): 1 egg 90 Robux, 3 for 225, 10 for 720, 50 for 3,150 (struck
          through from 4,950). Four developer products, `productId = 0` until made on the Creator Dashboard
    - [x] Chances (decided 2 Dec 2026: "1% for divine, 5% for eternal, then fill out the rest properly, treant
          should be rarer than coral, lava should be rarer than ruins"; built): Coral Golem 45%, Treant 27%, Mossy
          Ruins Golem 14%, Lava Golem 8% (these four proposed), Clockwork Golem (Eternal) 5%, Fortress Golem (Divine)
          1%. Were 38, 24, 18, 11, 8 and 1% (29 Nov 2026)
    - [ ] Mutations (decided 29 Nov 2026: the rarest can roll "in magma mutation or any other mutation as well";
          odds proposed): every golem rolls Molten 1%, Rainbow 1%, Diamond 4%, Gold 8%. "Magma" read as the game's
          Molten mutation. The card showed the Fortress Golem in Molten until 3 Dec 2026
    - [x] The Molten tile (decided 3 Dec 2026: "the fortress one has the molten look, it shouldnt be like that. The
          molten mutation should have its own square next to the fortress golem, showing all the titans 1 by 1 with
          the molten mutation. And it should still remain a 1% chance"; built): the Fortress Titan's tile shows it as
          it is, and beside it a tile as big shows every titan in turn, Molten, each for 2.5 seconds (proposed), under
          "★ MOLTEN ★" in a fiery frame with embers, the titan's name under it and "1%" (Molten's chance) in the
          corner; tapping it stands that titan on the pedestal, Molten. The row of seven tiles is drawn a little
          smaller (about 0.82) to fit the card
    - [ ] Bought eggs open at once into golems, without the pen (proposed: 50 eggs would fill the pen for hours), with
          a popup of what came out; golems count as zone 7 pets of their rarity for income, price and speed
          (proposed); refused before the prompt with no room under the 100-pet limit; an Eternal or Molten golem is
          announced to the server (proposed)
    - [ ] When it ends (proposed): 20 Dec 2026, 00:00 UTC (`GolemEgg.ENDS_AT`); the card goes and the server refuses
          new purchases. Gifting (the gift buttons) is not built: they say "Gifting is coming soon!"
- [ ] Game passes: VIP (tag + x1.5 dollars), x2 Dollars, +2 egg spots, Auto-Collect, Faster Hatch, Lucky (better Golden/Rainbow
      chance on hatches)
    - [x] x2 Speed (decided 4 Dec 2026, 30 Robux; built): walk twice as fast, 64 studs a second instead of 32
          (`Shop.PassesById.DoubleSpeed`, `Tuning.SPEED_PASS_MULTIPLIER`); needs its `gamePassId` from the Creator
          Dashboard
- [ ] Developer products: Next Pen Level (decided), Next Training Stick tier (decided; one product per tier), Skip
      Growth (below), Server Luck boost (helps everyone),
      Call the Titan (an extra Titan Egg for the server, limited frequency), dollar packs
    - [ ] Server Luck: x2 and x4 for 15 minutes; every rarity above Common becomes that many times as likely; boosts
          stack by adding time, and the strongest running one applies (proposed). Secret and rarer eggs: their own
          chances are multiplied, in full for Secrets and Eternals, x1.5 / x2.5 for Divines (see Eggs above)
    - [ ] Max Stamina packs (+500 / +5K / +25K, permanent) (proposed, asked for by the owner; amounts and prices set
          during economy tuning)
    - [ ] Double Your Stamina (decided): a repeatable product; each purchase doubles Max Stamina, starting at x2, up to
          x1024 (ten doublings; the owner said "1096x", read as the nearest doubling); one developer product per step
        - [x] Prices (decided 22 Nov 2026; built): 3, 9 and 27 Robux for the first three steps (x1 to x8), then the
              owner's own prices: 54, 99, 139, 199, 279, 329, and 499 for the last, x512 to x1024. 1,637 Robux for
              all ten. Tripling all the way (up to 59,049) and then a 40% rise a step (up to 285) were tried first
              and dropped
        - [x] A quick-buy always on screen (decided 2 Dec 2026, from the owner's reference "x2 Lasso Power ONLY 9";
              built in `Ui/Hud`): a rainbow banner with a lightning bolt and "ONLY <Robux> 3" (the next step's
              price) under it; one tap buys the next doubling. Gone once stamina is doubled all the way
            - [x] On top of the wallet at the bottom left, above Max Stamina (decided 2 Dec 2026; it was at the top
                  left first)
            - [x] It names the multiplier the next purchase reaches: "x2 Stamina", then "x4 Stamina" once x2 is bought,
                  up to "x1024 Stamina" (decided 2 Dec 2026: "If someone bought the 2x, they should see it as 4x")
        - [x] The wallet (decided 2 Dec 2026: "This takes up too much space"): slimmer rows, the count of eggs held
              taken out ("unlikely that its needed at all"), and the Friend Boost at the bottom; from the top: the
              quick-buy, Max Stamina, dollars, Friend Boost
    - [x] Revives (decided; built): +1, +5 and +15 (see Riding & Claiming)
    - [x] Claim x3 on the Welcome Back popup: triples the offline earnings (decided 21 Nov 2026, from the owner's
          reference; built; see Retention)
    - [x] Lucky Wheel spins and playtime gifts sooner (decided 5 Dec 2026: "use robux to get more spins, or to
          accelerate the playtime rewards"; built; see Retention). Prices proposed: 1 spin 29 Robux, 5 for 119, 15
          for 299; the next gift now 19 Robux, every gift now 99. Five developer products, `productId = 0` until made
          on the Creator Dashboard (Studio grants them free). Spins are paid random prizes, so they are refused where
          PolicyService reports those restricted
- [x] Packs (decided 21 Nov 2026, from the owner's reference; built), at the top of the shop: one developer product
      each, a bundle at a big discount. Contents and prices proposed:

          Pack         Robux  Pet (own mutation)             Dollars  Max Stamina      Trail    Revives  Luck
          Epic Pack    149    Molten Sabertooth Cat ($6.5K/s) +$250K  x8, forever      Molten   +2       -
          Super Pack   299    Molten Mantis Empress ($160K/s)  +$1M   x16, forever     Crystal  +3       x2, 15 min

          (The Super Pack's pet was Crystal until Crystal was shelved, 27 Nov 2026; its Crystal Trail stays.)

    - [ ] "Worth" crossed out on each card is what the parts cost in this shop on their own (dollars at the best dollar
          pack's rate, the stamina doublings, revives one at a time, the luck boost; the pet and trail come on top):
          326 (-54%) and 1,245 (-76%) (514 and 1,496 before the doublings were repriced, 22 Nov 2026)
    - [x] One of each pack per player (decided 21 Nov 2026; built): once bought, its card says OWNED and the shop
          turns down another purchase
    - [ ] The packs' Max Stamina boosts don't add up, the biggest counts (proposed); it multiplies Max Stamina,
          training stick reps included
    - [ ] Not built: the reference's gift button (buying a pack for someone else)
- [x] Skip Growth (decided): Grow All finishes every growing egg; Skip finishes one egg (built 29 Nov 2026: one
      developer product per price step in `Shop.SkipGrowthSteps`, all `productId = 0` until the owner creates them;
      free test purchases in Studio). Skip is on each growing egg's row in the Growing Eggs menu, and at the egg
      itself since 5 Dec 2026 (its SKIP button and Skip Growth prompt)
    - [ ] Price scales with the time left, worked out automatically (decided): Grow All adds up the time left on
          every growing egg, Skip uses that one egg's time left; the button always shows the current price, and it
          keeps scaling past 24 hours (decided)
    - [ ] Owner's example prices: about 29 Robux for 1 hour, 79 for 3.5 hours, about 329 for 24 hours. Formula
          (proposed): Robux = 29 x (hours left)^0.764, rounded to the nearest price step; Skip uses the same formula
          (proposed)
    - [ ] Price steps (decided: bigger steps above 300 Robux): every 10 up to 299 (9, 19, 29 ... 299), then every 50
          (349, 399 ... 999); 999 is the top price (about 100 hours, more than a full top-level pen of 6-hour eggs)
          (proposed). Some prices it gives:

          Time left   15 min  30 min  1 h  2 h  3 h  3.5 h  6 h  12 h  24 h  48 h  72 h
          Robux       9       19      29   49   69   79     119  189   349   549   749

    - [ ] Time left is counted at normal speed; the 30x closure boost isn't predicted (proposed, built)
    - [ ] At 100 pets, the purchase prompt warns first that the eggs will be ready but can't be opened (proposed; not
          built)
    - [ ] Grow All is hidden when no egg is growing (proposed, built)
- [ ] Shop UI ("Coop Shop"): sections Packs, Featured (next pen level, Robux or dollars), Luck, Stamina, Revives,
      Dollars, Passes;
      original look (eggshell cream, yolk-yellow buttons, speckled cards) (built)
- [ ] Settings: Music / Effects / Nature volume, show others' pets, show your pets, reduce camera shake, vibration;
      saved to the account (built)
- [ ] Performance Mode (decided 30 Nov 2026; built): a Settings switch players can turn on, on at first for phones
      and tablets (owner: "a perfomance mode players can toggle in the settings, and maybe automatic for any mobile
      players"). Kept apart for touch devices and computers (proposed). On the player's own device: no shadows or
      bloom, fog 20% closer, thinner egg clouds, eggs vanish without fading, the Ocean's light still (all proposed,
      `Config/Performance.MODE`). A slow computer is told once that it exists (below 30 fps for 20 s, proposed)
- [x] No lag opening the shop (owner, 4 Dec 2026: "whenever i open the shop i notice lag, especially on the titan
      eggs page"; fixed): the Titan Egg card's stars no longer pile up a new animation every frame, its animations run
      only while it is on screen, its Molten tile keeps the titans it has drawn, and its moving parts are built in
      small scopes of their own so Fusion's checks no longer look through the whole HUD every frame (README, The
      Titan Egg)
- [ ] Premium player perk + Premium payouts
- [ ] Nothing sold affects duels; they're decided by timing alone

## Design Requests
- [ ] Art style: original, bright, stylized low-poly cartoon
- [ ] All 3D art made by Claude in Blender (decided): pets, obstacles, zone kits, hub, plots, pens,
      teleport pads
    - [ ] Eggs (decided): blocky voxel-style eggs built from parts (no meshes), every egg its own design (56, 8 per
          zone, plus 6 shelved): Commons plain, Uncommon/Rare a zone pattern hinting at the pet inside, Epic and up
          looking like the pet that hatches; Legendary+ glow, Mythic+ give off particles. Still to do: 5
          zone-themed Titan Eggs and the Robux egg; crack + cartoon yolk splat (no gore)
    - [ ] Pets: 48 core + 5 Robux-egg pets, all rideable; shared skeletons with identical bone names;
          animations per skeleton: idle, walk (or swim), run, jump, ride pose
        - [ ] Pets are built from parts in code (decided), rigged with a Motor6D per limb; all 56 zone pets done
              (Forest, Desert, Snow, Jungle, Ocean, Volcano, Prehistoric). First in the same blocky voxel style as
              the eggs; now all in the chunky showpiece style below (decided 23 Nov 2026)
        - [ ] Secret and Eternal pets are exceptionally detailed, well beyond every other pet (decided)
        - [ ] Where blocks on the grid are not enough, showpieces may use parts at any angle, wedges, egg shapes
              (sphere meshes) and Roblox Fire, so they hold their detail at every pet size (decided; every pet is
              now built wholly from them)
        - [ ] Flying animations for winged pets and dragons: Fly and a hovering idle (done for the owls, the
              Pteranodon and the Lava and Lunar Dragons)
        - [x] New looks for the Lava Dragon, T-Rex and Lava Golem in the style of the owner's reference screenshots
              of other games' showpieces (decided, 21 Nov 2026): chunky blocks turned to follow curves rather than
              voxels, segmented necks and tails with pale belly plates and glowing fins, glowing bands, teeth and
              trims, as detailed as possible. Made alongside the old models, not replacing them, so the owner can
              compare them in Studio (decided; built: admin panel, Pets tab, New looks). Which look each pet keeps
              is still the owner's call; the new looks' colours (crimson dragon, dark T-Rex with amber stripes, grey
              rock golem) are proposed
            - [x] Second round (decided 21 Nov 2026): the owner much prefers the new style overall, but found the
                  dragon and T-Rex plain and not unique, and the golem's original design (its body shape, its
                  patterns, and having no face) better. Built: the dragon gained lava cracks, a flame mane with fire,
                  volcanoes on its hips, a nose horn, a curling horn crown, cheek spikes, big eyes and scalloped
                  wings; the T-Rex tiger stripes, the old T-Rex's amber crystals, an upturned tail, a crystal crown,
                  big eyes, a scar and a gap-toothed grin; the golem was rebuilt on the old golem's shape and face
                  (none) from slabs of rock with a wandering web of glowing cracks. The extra features are proposed
                  and can be swapped
            - [x] Third round (decided 22 Nov 2026): the owner is very happy with the golem and wants the T-Rex and
                  Lava Dragon more menacing. Built: narrow glaring eyes in place of the big glinting ones, heavier
                  spiked brows, wider jaws with more and bigger teeth; the dragon darker with a longer, crueller
                  snout and spikes down its jaw; the T-Rex near-black with its skull carried low, a crest of dark
                  horns, three claw scars, and its tail held out stiff (the gap tooth and snaggle tooth are gone)
            - [x] New looks for fourteen more pets in the same style (decided 22 Nov 2026; built, in
                  `PetModels/NewLooks/`): the Moss Stag, Treant, Sphinx, Pharaoh Jackal, Sabertooth Cat, Frost Wolf,
                  Woolly Mammoth, Yeti, Vine Hydra, Jade Temple Guardian, Cerberus, Chimera, Mosasaurus and Lunar
                  Dragon, each keeping what its old design is known for. Secret and Eternal pets (Yeti, Cerberus,
                  Vine Hydra, Jade Temple Guardian, Mosasaurus, Lunar Dragon) and the Treant are built grandest and
                  most detailed (decided)
            - [x] The Lunar Dragon's new look is a different kind of dragon from the four-legged, two-winged Lava
                  Dragon (decided 22 Nov 2026): built as a serpent of the night sky that swims through the air with
                  no wings (the `Serpent` skeleton), two clawed arms holding moon pearls, a silver mane, crescent-moon
                  horns and a crescent moon behind its head (the sky serpent decided 22 Nov 2026, over a wyvern or
                  a many-winged dragon)
            - [x] Fourth round (decided 22 Nov 2026): the Jade Temple Guardian made more menacing and bulkier (hunched,
                  spiked, snarling, red eyes, wider and heavier), the Vine Hydra loosened up (winding necks, dangling
                  tendrils, heads tilted, the middle neck swaying with its head), and the Yeti and Sphinx made more
                  menacing (the Yeti hunched with tusks, a scar and ice claws; the Sphinx darker, snarling, its wings
                  raised). Built
            - [x] New looks for every other pet in the game, in the same style (decided 22 Nov 2026; built: the 39
                  remaining pets, from the Squirrel to the Brachiosaurus, the Ocean's in a new `NewLooks/Ocean.luau`).
                  The commonest stay light and cute; detail grows with rarity, the Secret pets (Mantis Empress,
                  Kraken, Leviathan) built grandest. Each pet's features are proposed and can be swapped
            - [x] Fifth round (decided 22 Nov 2026), the owner's notes on the new looks. Built:
                - Hedgehog redone: a plump dome of quills laid in rows like shingles, banded in browns with cream
                  tips, a cream face narrowing to a pointed snout, a shiny nose, bright eyes, pink paws, an acorn and
                  an oak leaf on its back (proposed: the owner also offered replacing it with another animal)
                - Bear rebuilt after the original: the great grizzled hump and mane, the head held low and
                  snarling with fangs and a tongue, small amber eyes under a scowling brow, moss with four glowing
                  mushrooms, three glowing claw-mark runes on each shoulder, dark lower legs and long pale claws
                - Meerkat replaced by a bigger animal, too small as it was: a Horned Lizard (decided 23 Nov 2026),
                  wide and low enough to ride, with a crown of horns, a fringe of spikes down its flanks and a
                  blotched sandy back. It crawls on the `LowSlung` skeleton
                - The Meerkat renamed the Horned Lizard in the game, and its rarity swapped with the Fennec Fox's
                  (decided 23 Nov 2026; built): the Fennec egg is now the Desert's Common egg and the Sandy egg an
                  Uncommon one hatching the Horned Lizard, drawn in the new style (its only look); the Meerkat was
                  shelved, then removed with the old looks (below). Saves are brought up to date as they load: Meerkats become Horned Lizards, in the
                  collection too, and saved Sandy and Fennec eggs and the pets hatched from them take their new
                  rarities, so old Horned Lizards earn and sell as Uncommon and old Fennec Foxes as Common. Common eggs
                  are plain, so the Fennec egg's ears are painted on its top now instead of standing out
                - Sphinx given a calm, stern face: level eyes, a straight brow, a closed mouth, no fangs
                - Yeti rounder and more detailed: a barrel of fur rounded at the shoulders, chest and hips, a navy
                  chest following its curve, rounded limbs, ice cuffs with icicles, icicles on its coat's hem, and
                  real hands (a palm, four thick fingers and a thumb, every claw hooked ice)
                - Poison Dart Frog more detailed: rounded and glossy, black spots all over (some glowing), bulging
                  eyes, a wide mouth, a pale throat, splayed fingers and toes with round pads
                - Leafcutter Ant's leaf removed (it gained jagged mandibles and is drawn 1.2 times bigger, since
                  most of the old ant's height was its leaf)
                - Centipede's segments made clear (a dark band and joint behind every plate) and more colourful
                  (red plates in two tones, a gold stripe, turquoise spots, yellow and orange legs)
                - Titan Anaconda's neck thickened and its coils tapered evenly to the tail tip
                - Jade Temple Guardian: claws removed (stone fists and carved feet), the torso rebuilt so nothing cuts
                  through anything (split shoulders, the head resting on a gold collar, the chest plates and sun disc
                  apart), and a neutral, strong face (level jade eyes, a straight brow, a closed mouth)
                - Sea Turtle's flat brown slab removed and its shell closed (dark green rim, cream underside)
                - Great Shark's head rebuilt: a long tapering snout, eyes on its sides, a gaping mouth with teeth
                - Kraken given one great eye in place of two
                - Obsidian Goat more detailed: a coat and mane of hanging shards, glassy facets, a crystal crest, a
                  lava fissure and face blaze, glowing nostrils, lava knee bands and a flame-tipped tail
                - Volcano Tortoise's flat slab removed
                - Fire Salamander drawn twice as big, with more detail (spots down its flanks, ridged sides, lava
                  cracks, knobs along its spine, glowing glands, ember nostrils, a red jaw)
                - Stegosaurus plates, Leviathan fins and the Lunar Dragon's mane run unbroken all along their backs
                  (no gap left for a rider, decided)
                - Brachiosaurus drawn half as big again
            - [x] Sixth round (decided 23 Nov 2026): every other pet looks great to the owner. Built: the Yeti's
                  claws, which flared up and out the wrong way, rebuilt to hook down; its face, which was mostly
                  mouth, remade like a great ape's (a brow under a fringe of fur, high cheekbones, a broad flat nose
                  with nostrils, a muzzle with a smaller snarling mouth, short tusks and a white beard). Then (seen
                  in Studio, 23 Nov 2026) its hands still looked back to front: each had its palm forward with the
                  thumb on the inside, as no real hand can. Rebuilt to hang the way real hands do: palms turned in
                  towards its legs, knuckles along the outside, the thumb in front, the fingers curling in under the
                  hand and each claw hooking down
            - [x] The new looks chosen for every pet, and the old models removed completely, not shelved (decided
                  23 Nov 2026; built). Each new look is now its pet, under the pet's own name (`LavaGolem`, not
                  `LavaGolemNew`), one file a zone in `PetModels/` (the `NewLooks` folder is gone); the old models
                  and the Meerkat's are deleted, and so is the admin panel's New looks list with its Both and New
                  buttons. Nothing changes for saves: pets are saved by name, and the names are the same
            - [x] The shelved pets, which no egg hatches and which were still in the first style (the Chameleon,
                  Morpho Queen, Silverback King and Titan Beetle, and the Eternal Phoenix), deleted too (decided
                  23 Nov 2026; built), with the voxel blocks, paint and sculpting tools only they used
            - [x] Their five eggs deleted too (decided 23 Nov 2026; built)
            - [ ] A save holding one of those eggs or pets has it swapped as it loads for what its zone gives at that
                  rarity now, keeping its mutation: the Eternal Phoenix for the Lava Dragon, the Chameleon for the
                  Giant Leafcutter Ant, the Morpho Queen for the Titan Anaconda, and the Silverback King and Titan
                  Beetle for the Mantis Empress; they leave the collection (proposed)
            - [ ] The Frost Wolf (Epic) keeps the light, drifting snow and icy aura of its new look, though glow and
                  auras are otherwise for Legendary and rarer pets (proposed: the owner approved the look)
        - [x] Wedges placed as drawn (decided 21 Nov 2026: not yet; settled 23 Nov 2026): every pet in the game now
              places its wedges the way it is designed, as the old pets with back-to-front wedges are gone (and
              with the shelved pets, the switch between the two ways)
    - [ ] Pet portraits rendered in Blender for inventory, shop, and collection book icons
    - [ ] Built in batches that follow the roadmap
- [ ] Map: hub (plaza with the start zone, Trails stall, Sell stall, fuse machine, the 8 plots across its back and
      down its sides, ringed by terraced cliffs; see Hub) and the teleport pads at the start -> one straight runway: Forest -> Desert -> Snow
      -> Ocean (a causeway over a shallow reef) -> Volcano -> Prehistoric (ferns, tar pits, giant bones), the last
      zone repeating forever; each zone has its own palette, props, lighting,
      and music, with a smooth blend where zones meet
    - [ ] Built from parts in code, in the blocky style of the eggs and pets (done for the runway: checkered
          ground, stepped cliff banks, a railed boardwalk over a reef, zone plants and rocks, distant scenery,
          gates; and the hub: its stations and the terraced cliffs round it)
- [ ] Runway closure moment: horn, eggs without riders pop and vanish in a wave, eggs in pens glow and pulse during the 30x hatch
- [ ] UI/UX: mobile-first, large touch targets; main HUD = dollars, stamina, inventory, growing eggs, shop, index, mount,
      Reset shortcut, next-event timer (built 1 Dec 2026: Ui/EventBanner; the runway-closing timer was removed, decided;
      restyled 2 Dec 2026), the Friend Boost and the "x2 Stamina" quick-buy (built 2 Dec 2026), the Plot button at the
      top (built 4 Dec 2026; see Plot & Pen)
    - [ ] The Eggs and Pets tabs show pictures (decided, built): an egg in a nest, and a paw print
    - [x] The HUD tabs look like the owner's two references (decided 30 Nov 2026, built in `Ui/IconButton` and
          `Ui/HudIcons`; this replaced the floating pictures over their names, earlier the same day, and the boxed
          buttons of 29 Nov). On the left, Shop, Index and Settings are wide bars (lime, sky blue, purple) with
          rounded corners, a thick near-black outline, a thin light line inside it and a lattice of fine light
          diamonds across them, each with its picture on its left (a shopping bag with an egg on it, an open book
          with an egg and a paw, a gear) and its name in big white letters outlined in black. On the right, Eggs,
          Pets and Ride are square tan wooden tiles of the same make with darker braces crossing them like a crate
          and the picture in the middle (a cracked, spotted egg in a straw nest; a coral paw print, as in the
          reference, in place of the fox cub; a saddle), with no name on them except the Ride tile's RIDE or JUMP TO
          GET OFF across its bottom (decided 1 Dec 2026: the Eggs and Pets tiles stay picture-only, after the owner
          compared them with and without names). A red
          round with a white count, ringed in white and near-black, sits on a tab's top right corner when there is
          one. The pictures sway gently; a tab grows under the mouse and squashes when pressed
    - [x] Clicking anywhere on an open panel (the Shop, for one) leaves it open; only a click outside it, its tab
          or its close button closes it (decided 30 Nov 2026, built: the backdrop behind panels lets through clicks
          that land on an open panel)
    - [x] One tab for eggs (decided 29 Nov 2026, built): the Eggs and Growing tabs became one, which opens the
          eggs in the pen (the Growing Eggs menu). Its label says EGGS (decided 30 Nov 2026)
    - [ ] Wallet at the bottom left, like the owner's reference (decided, built): eggs, Max Stamina and dollars as big
          outlined numbers on dark bands that fade out across the screen, green "+" buttons that open the shop, and
          what the pen earns a second under the dollars
    - [ ] Day and night clock at the bottom right, like the owner's reference (decided, built): by day a moon and the
          time until night ("in 3m 20s"), by night a sun and the time until sunrise
    - [x] The look of every panel and button (decided 21 Nov 2026, from the owner's reference of a glossy reward
          card; built in `Ui/Theme` and `Ui/Widgets`): a thick white rim, a glossy white-to-lavender title band, a
          deep indigo body, cards that are dark gradients of their colour with a bright edge (mint for highlights),
          chunky white lettering outlined in dark navy, section headings with a thin line, tilted "NEW!"-style
          stickers, and a purple main button (gold, green and coral ones too) on a darker lip
    - [x] Growing Eggs menu (decided; built 29 Nov 2026 in `Ui/GrowingPanel`): a scrolling list of every egg in your
          pen, each with its egg icon and either a progress bar with the time left or, once ready, an Open button;
          opens from a HUD button (the EGGS tab on the right, above PETS; it was a GROWING tab of its own until the
          tabs were merged on 29 Nov 2026)
        - [x] Drawn like the owner's reference (decided 29 Nov 2026, built; the egg pictures and buttons matched to
              it the same day, colours and shapes measured off it): a tan title bar with "Growing Eggs" and a
              yellow-to-orange Grow All button, a blue-grey studded body, the panel, title bar and rows edged in black
              with a thin blue-grey line inside, rows with a 3D egg on a burst of light rays fanning across the left of
              the row and a square-edged bright green bar with the time left, or a lime Open button
        - [x] A Grow All button in the header and a Skip button on each growing egg's row (decided, built; the
              reference has no Skip, so it sits at the right end of the row and shows its Robux price). Grow All
              shows just its words, as on the reference (decided 29 Nov 2026, built; Roblox's purchase box shows the
              price)
        - [ ] Ready eggs first, then the closest to ready; a last row shows the room left with a "Put one down"
              button that takes an egg from the Roblox inventory into the hand (proposed, built)
        - [ ] The HUD button shows how many eggs are ready to open (proposed, built)
    - [ ] Riding HUD (only while riding): stamina bar, claim meter, obstacle warning markers; leap countdown while
          leaping
    - [x] A green stamina ring out on the runway (decided 4 Dec 2026, from the owner's reference: "add a sort of
          stamina tracker in the form of this green circle when on the runway"; built): a ring floating beside the
          player, filling clockwise from the top with the stamina they have left, the amount on a green disk in its
          middle; yellow then red when low, and it throbs while the egg being ridden will tire them out before it is
          caught. Shown leaping, riding an egg or a pet down the runway; hidden at the hub (placement and colours
          proposed; `Shared/StaminaRing`, `Controllers/StaminaRingController`)
    - [ ] Marker above every egg: its stamina requirement, green if you have enough and red if not;
          above ridden eggs: crossed swords = you can challenge, gold lock = Locked In (75%+)
    - [ ] Duel UI: both players shown wrestling on the egg; beat track at center screen; Perfect/Great/Good/Poor pop-ups;
          live scores side by side; result banner (shows the stamina cost of a steal)
    - [ ] Mobile: left thumb steers, right thumb has Jump; during a duel the right half of the screen becomes the tap area
    - [ ] Keyboard/gamepad prompts swap automatically by input type
- [ ] Audio (proposed: licensed tracks and sounds from Roblox's Creator Store): music per zone; rolling rumble;
      crack; per-rarity cues; claim fanfare; duel beat track + grade sounds; splat; closing horn;
      Titan Egg alarm; Secret egg alert, a sparkle (built, from a sound every Roblox client has; Config/Sounds)
- [ ] VFX: rarity glows, dust trails, crack, claim burst, splat, hatch reveal, duel flash, Titan Egg landing and
      Magma Rain's meteors (built 1 Dec 2026), closure pop wave
- [ ] Accessibility: rarity icons as well as colors; reduce camera shake; haptics toggle; duel timing calibration;
      duels playable with sound off (visual beat first)

## Technical Notes
- Toolchain: Rojo + StyLua + Selene, code in this git repo; Fusion and ProfileStore are committed under `vendor/`
  (see `vendor/README.md`)
- Structure:
    - ReplicatedStorage/Shared: Config (zones, rarity tuning, stamina requirements, spawn odds per zone, hatch times,
      upgrade and teleport costs, trails, sell prices, obstacles, pets, events), HubLayout (where every station and
      cliff is), Types, EggMotion (down-runway position from time + the crack bounce), Obstacles (layout from a fixed
      seed, riderless paths, hits, timing), DuelChart (beat pattern from a seed), NumberFormat (1.2K / 4.5M), Net
    - ServerScriptService/Server/Services: Data, Cycle, Runway, Zone, Teleport, Ride, Duel, Plot, Pen, Hatch, Pet,
      Fuse, Economy, Shop, Stations (trails + selling eggs), Quest, Event, Leaderboard, AntiCheat
    - StarterPlayerScripts/Client/Controllers: Ride, Steering, Duel, Mount, Pen (roaming), Camera, Input, UI, VFX, Sound
    - UI: Fusion
- Persistence (decided): ProfileStore with session locking; versioned schema + migrations; store timestamps
  (placedAt, lastCollect), never running timers; pets stored with unique IDs; teleport pads and trails owned
- Runway cycle: CycleService derives the cycle number and phase (open / warning / closed) from the server clock, so every
  client and late joiner agrees; at each cycle start the server rolls each zone's egg lineup and sends it to clients;
  at closure it removes every egg without a rider
- Hub stations: buying, equipping, selling and fusing are decided on the server; clients ask with the item's id and
  are told the result; never prices, dollars or stamina; per-player rate limit
- Closure hatch boost: at each closure the server adds 290 s of bonus progress (29 x 10 s) to every hatching egg of players
  in that server; stored on the egg, so hatch math stays timestamp-based
- Egg motion (decided): down-runway position = EggMotion(serverTime - spawnTime), fixed by time; a ridden egg is
  driven by its rider (since 4 Dec 2026): it rolls the way it faces as far as the clock says it rolls
  (EggMotion.driveAt), the rider's client turns it and sends where it is, which way it faces and when ~10x/s, the
  server caps each report at the distance it could have rolled since the last and replicates it; riderless eggs follow a path from where they were left, straight through the
  obstacles since 2 Dec 2026 (kept off the banks), worked out the same way on the server and every client
  (Shared/Obstacles); eggs never leave the ground except for
  the crack bounce, recorded as a timed event so every client plays the same one; clients only render eggs in zones
  near them
- Riders on eggs: each client attaches rider characters to its own local copy of the egg (the server publishes who rides
  which egg), so riders don't drift off eggs on other players' screens
- Obstacle hits: client detects hits for instant feedback; the server runs a rough backup check (known obstacle timeline
  vs. the rider's side-to-side position) so cheaters can't ignore hits; near-misses within lag tolerance go to the client
- Ride validation: server owns ride sessions, stamina drain, and claim math; enforces each rarity's minimum claim time;
  mounting is checked against the egg's computed position + player position (with lag tolerance)
- Duels: the server checks the 75% lock when a challenge starts; picks the beat-pattern seed and a start time on the
  shared server clock; each client plays the pattern locally and sends its tap timestamps; the server grades every tap and
  totals the points itself, so connection speed doesn't decide the winner; ties go to the defender; on takeover the server
  charges the inherited-progress stamina; accounts with inhumanly perfect timing across many duels get flagged
- Teleport pads: purchase checked and recorded on the server; the server performs the teleport only for owned pads
- Events: EventService schedules the Titan Egg on cycle 0 of every 12 and Magma Rain on cycle 6 (each once an hour);
  the server picks the Titan's zone and egg and every meteor, and tells every device (built 1 Dec 2026)
- Movement checks: Roblox lets each client move its own character, so the server samples positions ~4x/s and pulls back
  anything faster than the current mount/egg speed + tolerance (lag-aware to avoid false positives)
- Remotes: one Net module; type and range checks; per-player rate limits; client never sends currency, rarity, or time values
- Purchases: ProcessReceipt records each handled purchase ID in the player's profile, so every Robux purchase is granted
  exactly once even if a server crashes mid-purchase; one developer product per pen level and one per Skip Growth price step
  (30 steps of 10 up to 299, then 14 steps of 50 up to 999: 44 products), because developer product prices are fixed
- Skip Growth: when the player presses Skip or Grow All, the server works out the price from the eggs' time left and
  saves which eggs that purchase covers in the player's data; when the receipt arrives it finishes exactly those
  eggs, so eggs placed while the prompt was open aren't included for free
- Hatching & income: calculated from timestamps (plus closure bonus) on demand; opening an egg is a request the server
  checks (timer finished, player owns fewer than 100 pets) before it creates the pet; offline earnings capped at 1 hour of income
- Pens: roaming is cosmetic and runs only on each player's device (the server only stores which pets are in the pen);
  up to 18 pets x 8 pens; only nearby pens animate; distant pets freeze or switch to low-detail models
- StreamingEnabled on: client code tolerates parts that haven't loaded yet; hub, plots, teleport pads, and zone signposts
  set to Persistent
- Performance: reuse egg/VFX objects; cap active eggs per zone; Common/Uncommon eggs <= 70 parts (about 800
  triangles), rarer eggs up to ~230 parts since few are on screen at once; pets <= 4k triangles with LODs;
  VFX on players' devices only; test on low-end mobile
- Lag fixes (decided 30 Nov 2026, from the owner's "eggs outside of view would not render ... unless there is a
  player near them"; built; distances proposed, `Config/Performance`): each device draws only the eggs inside its
  own fog (eggs are drawn per device, so other players do not come into it); egg models kept ready per kind and
  size, the oldest let go first; at nightfall only eggs near the camera fade; the sun moves in 0.05-hour steps and
  jumps to midnight at closing; zones stream out behind a player (`StreamOutBehavior = Opportunistic`); map parts
  thinner than 1 stud or under 64 cubic studs cast no shadow unless they have a 144-square-stud face; the Ocean's
  light only moves near it. See README "Performance"
- Art pipeline: Claude scripts models in Blender (Python) -> shared skeletons -> FBX -> import/upload to Roblox ->
  asset IDs in Shared/Config/Assets; meshes can't sync through Rojo, so models live in the repo as .rbxm files that
  reference uploaded assets; uploads happen under the community, either by importing in Studio or with an
  Open Cloud upload script (needs an API key)
- Ownership (decided): a Roblox Community (formerly called a Group) owns the experience, meshes, and animations
  (by default Roblox only plays animations owned by the experience's owner)
- Analytics: AnalyticsService funnel for tutorial steps + economy sources/sinks; first claim per zone; teleport purchase
  timing; duel win rates and grade spread; falls from low stamina; deaths and knock-offs by zone and obstacle

## Other Notes
- [ ] Game page art (proposed; drafts built 27 Nov 2026 from the owner's reference screenshots of other games'
      thumbnails): a square icon and 16:9 thumbnails in the bright, outlined look of popular Roblox thumbnails (a
      blocky player front and centre with a big expression, a giant subject, sunburst skies), drawn from the
      game's own eggs and pets by `tools/thumbnails`, in `thumbnails/`
    - [x] No text in any of them (decided 28 Nov 2026; built): the titles ("ROLL AN EGG!" and the rest) are gone
    - [x] Made for every size Roblox shows them (decided 28 Nov 2026; built): before you click, the icon shrunk to
          about 150 × 150 and the thumbnail on a small Home page tile; after, the thumbnail large on the game page.
          Icons 512 × 512, thumbnails 1920 × 1080 under 3 MB, the main figures in the middle and nothing that matters
          along the bottom edge, where the player count can sit (Roblox's own guides)
        - [x] The rider drawn bigger in the main icon and thumbnail, 2.3 times a player's size, so his face reads on
              small Home page tiles (decided 28 Nov 2026; built)
    - [x] The main icon and main thumbnail are the player running on top of a huge rolling egg (decided 27 Nov 2026;
          built), the egg and rider taking up most of the picture (decided; built), with one of the game's coolest
          pets behind them so it isn't plain (decided; built): a giant T-Rex roaring at the rider from behind the egg
          (decided 27 Nov 2026, over a Lava Dragon flying behind)
        - [x] Set in the Prehistoric zone (decided 27 Nov 2026; built): its warm-stone cliffs with fossil bones in
              them, monkey-puzzle trees, tree ferns and cycads, olive studded ground with dirt patches and the
              T-Rex's giant footprints, great bones and more eggs rolling in the wide thumbnail
        - [x] A cooler egg than the Toadstool Egg (decided 27 Nov 2026; built): the Lunar Dragon Egg, the
              Prehistoric zone's Eternal egg (decided, over the Molten Rhino Egg), turned so its glowing crescent
              moon lies across the front and its white horns curl out to the left, clear of the T-Rex
        - [x] No other egg crosses the T-Rex: the square icon has no eggs behind, and in the wide thumbnail they roll
              in the open ground on the left (built)
    - [x] The player is the classic Roblox "bacon" avatar that fronts most Roblox thumbnails, not an original
          character (decided 27 Nov 2026; built): Roblox's own Pal Hair, real mesh and texture, on the classic head,
          dressed as in the owner's references: a black jacket over a blue shirt, dark green trousers and white shoes
          (decided; built), with pale skin and a small dark logo on the shirt as the references show (proposed)
        - [x] A mischievous expression (decided 27 Nov 2026; built): a half-lidded sideways glance, one eyebrow
              cocked and a lopsided toothy grin, worn in every picture but running from the T-Rex Egg (scared) and
              the Secret egg (amazed) (proposed: those two)
    - [ ] The other designs, kept as extras: icons running from a giant T-Rex Egg, a glowing Kraken Egg and riding
          a Lava Dragon; thumbnails riding a Lava Dragon and the Kraken Egg (proposed)
- IP: same genre and mechanics as similar Roblox games; all names, art, creatures, map, and UI are original;
  no dinosaurs in the launch roster, so the game stands apart
- Under-13 compliance: TextService filtering on any player text (e.g., pet nicknames); PolicyService checks;
  no off-platform links; complete Roblox's maturity questionnaire; splats stay cartoonish
- Roadmap:
    - MVP (internal playtest, placeholder art): Forest + Desert zones, runway cycle + closures, steering rides,
      obstacles, cracking, claiming, rhythm duels, pen + hatching, ~6 pets with mounting, dollars,
      core upgrades, saving, tutorial
    - Launch: all 5 zones, 40 core pets + Robux egg (5 pets), teleport pads, final art, retention features,
      Titan Egg + Magma Rain (built), monetization, compliance pass, analytics
    - Post-launch: more zones and pets (8 per zone), rebirth, Shiny Hour, event pets, more pen levels, seasonal events
