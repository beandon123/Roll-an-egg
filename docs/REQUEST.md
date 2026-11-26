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
    - [ ] Natural, fairly large gaps in the walls (decided), now open over a deep chasm with no railing (decided 25
          Nov 2026: falling off kills, see Death below; built; they looked out over a valley with a low railing
          across). Steering an egg into a bank bounces it back, costing stamina and slowing it for a moment (built)
        - [x] Some gaps much larger, "at least 3-4x larger than the current size" (decided 25 Nov 2026; built): about
              a third of the gaps, and always one of the first two on each side of every zone, are 180-300 studs long
              (ordinary ones stay 40-80) (amounts proposed)
    - [ ] Hub + all 8 plots at the start of the runway; players spawn at their plot (see Hub below)
    - [ ] Zone signposts show the stamina you'll want for that zone's eggs
- [ ] Teleport pads at the hub, one per zone, bought with dollars (decided)
    - [ ] Bought in order (Desert, then Snow, then Ocean, then Volcano, then Prehistoric); prices rise steeply so
          they track progress
          (decided; exact prices set during economy tuning)
- [ ] Each zone has an egg chute at its start; eggs roll on down the runway from there and keep their own zone's
      rarity and stamina requirement wherever they roll
    - [ ] Eggs appear on the ground at the start of their zone (no drop from above), roll straight down the strip,
          and leave a thick dust cloud behind them (decided: thicker and more obvious, built); they never leave the
          ground, except for one small bounce before cracking (decided)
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
      Prehistoric zone; more during an Egg Avalanche. (Was one for every 75 studs, 11 up to 39, proposed with the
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
        - [ ] Divine: the numbers are in the config, waiting for the rarity and its eggs (exceptionally rare)
    - [ ] Rolling eggs leave a thick cloud of dust in their wake (decided)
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
    - [ ] Rarer eggs are bigger and need more stamina (decided)
    - [ ] Readable from a distance: zone-themed shell + rarity color/glow/particles + size; icon/shape for colorblind players
    - [ ] Secret and Eternal pets show as "???" in the collection book until hatched (proposed)
    - [ ] On-screen message for every player when a Secret or Eternal egg spawns, saying what and where: just
          "Secret spawned in Volcano!" (decided 22 Nov 2026, built; was "Secret egg has spawned in Volcano!"); no
          message for anything below Secret (decided). Shiny white text along the top of
          the screen, up for 5 s, each new one on a line beneath any still up (decided, built: the time it spawned is
          no longer shown), with a sparkle sound so the whole server notices (decided, built)

First-pass egg tuning by rarity (same in every zone; adjust in playtests):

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
- [ ] Sell stall (decided): sell eggs you don't want, for dollars (built); pets sell from the Pets tab (built)
    - [ ] Eggs: sell 1 or all of a kind; an egg is worth half its stamina requirement (proposed: Forest Common $25,
          Desert Mythic $900, Volcano Eternal $75K)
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
    - [ ] Not switched on yet: the rules are in `Logic/Fuse` (tested) and the machine's panel explains them; fusing
          needs pet sizes first (below)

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
      about to close, and when it closes (built)

### Riding & Claiming
- [ ] Mount: anyone can jump onto any egg (decided) -> riding pose; one rider per egg (Titan Egg excepted);
      the server decides who landed first
    - [ ] While a player is in the air, a red circle around an egg shows which one they are going to land on
          (decided); it follows where their jump is heading
    - [ ] No pixel-perfect landings (decided): once a jumping player gets close to that egg they are drawn onto it,
          like a magnet (no visible tether); the circle tightens when it has hold of them
    - [x] Never while on a pet (bug fix, 25 Nov 2026; built): the owner got stuck hovering over an egg on their pet,
          the magnet holding them there, pet and all, too high to get on it. The circle and the magnet now leave a
          pet rider alone, even one in the air off the top of an obstacle; they jump off their pet first
    - [ ] The egg's stamina requirement is shown on it; below it, you'll fall off before claiming (decided)
- [ ] Riding is steering only (decided): move left/right across the runway width to dodge obstacles; no taps while riding
    - [ ] Agility upgrade increases steering speed
- [ ] Stamina drains while riding (see table) and regenerates on foot or on a pet
- [ ] Claim meter fills while you stay on; 100% = "CLAIMED!" -> egg goes straight into the inventory
    - [ ] The rider stays on and keeps rolling on the claimed egg, just for show (no stamina cost, can't be thrown off),
          until they jump off; it then disappears; nobody else can get on it (decided)
- [ ] Obstacle tiers (decided: no hazard on the runway kills, they only slow you or drain stamina): Bump (lose a
      little stamina + wobble) / Crash (lose more stamina, and the egg slows for a moment) / Slow (lava and tar: the
      egg slows for longer, a little stamina lost; players riding a pet wade through slowly) (built)
    - [ ] Zone-themed obstacles fitting each zone's terrain (decided), in rows across the runway, every row
          leaving a gap for the biggest egg; eggs without a rider steer round them on their own. Built so far:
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
- [ ] Players never walk on the runway (decided): walking past the start zone, or jumping off an egg, launches a
      floaty leap with a few seconds (3.5 s) to land on an egg; touching the runway first, or running out of time,
      kills them. Except on a pet (decided 23 Nov 2026, replacing "pets never go on the runway"; built): a pet
      carries its rider past the start zone and down the runway, its feet on the ground. Jumping on it there launches
      the same leap, carried on at the pet's speed, and the pet goes away; a pet that bucks its rider off there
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

### Pets
- [ ] Each pet: species, zone, rarity, mutation (called a variant in the code), size, Income/sec, Mount Speed
    - [x] Mutations (decided 21 Nov 2026; built): a hatching pet may come out Gold (8%, x1.5), Diamond (4%, x3) or
          Rainbow (1%, x10), each a little faster to ride; Rainbow runs through every colour from tail to head like
          the owner's reference (teal, blue, purple, red, green head). Odds and worth decided too. Silver was removed
          (decided 21 Nov 2026): saved Silver pets turn Gold
    - [x] Pack-only mutations (built 21 Nov 2026; proposed): Molten (black obsidian, its pale markings glowing like
          lava, shedding embers) and Crystal (see-through cyan glass, sparkling), each x10 and the fastest to ride;
          they never hatch, they only come with the shop's packs
    - [ ] Sizes, smallest first (decided): Tiny, Small, Normal, Big, Huge, Giant, Colossal, Titanic
    - [ ] Every hatch rolls a size; the bigger the size, the lower its chance (decided); first-pass odds (proposed;
          in `Config/PetTraits`, not rolled on hatch yet):

          Size       Runway egg   Titan Egg
          Tiny       40%          30%
          Small      28%          25%
          Normal     18%          20%
          Big        8%           12%
          Huge       4%           7%
          Giant      1.5%         3.5%
          Colossal   0.5%         1.5%
          Titanic    -            1%

    - [ ] Titanic pets come only from Titan Eggs and the fuse machine (decided)
    - [ ] Bigger pets are drawn bigger and earn more (proposed; multipliers set during economy tuning)
    - [ ] Each zone's pets out-earn the zone before it (a new zone's Commons roughly match the previous zone's best)
- [ ] Mounts: equip one pet as your active mount; summon/unsummon from the HUD (built: Ride on a pet's card, then a
      RIDE button under the tabs). Getting off is done with the jump button (decided 23 Nov 2026; built: no Get Off
      button any more; while riding, the RIDE button says JUMP TO GET OFF)
    - [ ] Riding a pet sets your run speed to its Mount Speed
    - [ ] Riding a pet costs stamina (decided): stamina decides how long you can ride, and the pet bucks you off when
          it runs out
        - [x] The cost scales with the pet's rarity and size (decided 23 Nov 2026; built; numbers proposed): 5 a
              second for a Normal-sized Common, times 1 / 1.5 / 2 / 3 / 4 / 6 / 8 / 10 from Common to Eternal, times
              0.5 / 0.75 / 1 / 1.5 / 2 / 3 / 4 / 5 from Tiny to Titanic (an Eternal Titanic: 250 a second). Pets do
              not have sizes yet, so every pet counts as Normal for now. Too tired to get on with less than 2 seconds'
              riding left (10 stamina for a Common). The pet's card shows what it costs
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
    - [ ] Pets running into obstacles (decided 23 Nov 2026; not built, waiting for the owner's obstacle redesign):
          the obstacle hit fades out slowly, and the rider loses stamina and is slowed down for a moment. For now
          pets pass obstacles with nothing happening: only eggs check for hits, and a big pet holds its rider up
          above most of them (the owner noticed it on the Lava Dragon)
    - [x] Mythic pets run 50% faster, Secret 75% and Eternal 100% (decided 23 Nov 2026; built): on top of the 20%
          over an egg of their rarity, so 108, 137 and 168 studs a second
    - [ ] The mounted pet keeps earning while you ride it (decided)
- [ ] Starter pet (a Forest Common) given during the tutorial so new players learn mounting early
- [ ] 8 pets per zone (decided), one per egg, themed to their zone, more fantastic deeper down -> 40 core pets at
      launch; more zones and pets added later (decided)
- [ ] 1 Robux egg with 5 unique pets on top of the core set (decided) -> 45 pets at launch; event pets later
- [ ] All pets rideable, built on ~7 shared skeletons (four-legged, two-legged, winged, low-slung, many-legged,
      floating/swimming for Ocean pets, special) so animations are reused
- [ ] Sell pets for dollars (built)
- [ ] Pet limit (decided): a player can own at most 100 pets in total, pen and inventory together;
      the limit is fixed and can't be upgraded
    - [ ] At 100 pets, eggs can still be placed in the pen and keep growing, but a ready egg can't be opened: the game
          says "You have too many pets" (decided); the egg waits in the pen until you sell a pet to make room

Roster, one pet per egg (edit freely; Robux-egg pets designed during the art phase). The eggs are in
`src/shared/Config/Zones.luau`:

    1 Forest:   Common: Squirrel, Bunny | Uncommon: Hedgehog, Fox | Rare: Owl | Epic: Bear
                Legendary: Moss Stag | Mythic: Treant
    2 Desert:   Common: Fennec Fox | Uncommon: Armadillo, Horned Lizard | Rare: Camel | Epic: Giant Scorpion
                Legendary: Pharaoh Jackal | Mythic: Sphinx, Golden Scarab
    3 Snow:     Uncommon: Snow Hare, Arctic Fox | Rare: Reindeer | Epic: Frost Wolf | Legendary: Sabertooth Cat
                Mythic: Aurora Owl, Woolly Mammoth | Secret: Yeti
    4 Ocean:    Rare: Sea Turtle, Dolphin | Epic: Manta Ray, Great Shark | Legendary: Narwhal | Mythic: Hippocampus
                Secret: Kraken, Leviathan
    5 Volcano:  Rare: Obsidian Goat | Epic: Cinder Boar | Legendary: Volcano Tortoise, Fire Salamander
                Mythic: Chimera, Lava Golem | Secret: Cerberus | Eternal: Lava Dragon
    6 Prehistoric: Epic: Velociraptor, Pteranodon | Legendary: Triceratops, Stegosaurus
                Mythic: Brachiosaurus (decided) | Secret: T-Rex (decided) | Eternal: Mosasaurus, Lunar Dragon (decided)

    Shelved for now (designed, out of the game): Frost Dragon and Magma Dragon (decided), plus the Hermit Crab,
    Fire Salamander (old Common egg), and Magma Toad eggs, whose rarities those zones no longer drop, and the
    King Crab egg (replaced by the Great Shark). The Eternal Phoenix egg (replaced by the Lava Dragon) was shelved
    too, until it was deleted with its pet (23 Nov 2026).

### Plot & Pen
- [ ] 8 plots around the hub; assigned on join, released on leave; plots can't be raided (built: four fenced pens
      down each side of a plaza in front of the runway, the owner's name over the gate; players respawn at theirs)
- [ ] Inventory (decided): claimed eggs go into the player's Roblox inventory (the hotbar: one tool per kind of egg,
      named with the count) and appear in an Eggs tab on the right of the screen (built)
- [ ] Eggs can only be put down on the player's own plot, anywhere in the pen: no nest area, just an open pen where
      pets roam and eggs hatch (decided, built). The player places each one by hand (decided): hold the egg, and
      click or tap the spot; a see-through egg on a ring shows where it would go (built)
- [ ] Pets tab on the right (decided): eggs hatching with their countdowns, every pet; put pets in the pen or take
      them out, and an Equip best button that fills the pen with the best (decided, built)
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
          crowned golden arch, a rainbow trim). The gate posts and name board change with each look
    - [x] The green button names the next pen ("Next: Farm Pen") over its price (built, proposed)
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
- [ ] Hatch times: Common 30 s, Uncommon 2 m, Rare 5 m, Epic 15 m, Legendary 45 m, Mythic 2 h, Secret 4 h, Eternal 6 h
      (Titan/Robux eggs set per egg)
    - [ ] Hatching continues offline at normal speed; 30x during each runway closure while you're in a server (decided);
          that works out to ~2.6x faster while online (e.g., Legendary ~17 min)
- [ ] Hatching is manual (decided): when an egg's timer finishes, it waits, ready, in the pen; nothing hatches on its
      own (not built yet: today eggs hatch by themselves when the timer ends)
    - [ ] Open it in the pen (walk up to it and press Open), or from anywhere in the Growing Eggs menu (see UI/UX)
    - [ ] Hatch animation + rarity reveal when you open it
- [ ] Skipping growth with Robux (decided): Skip on one growing egg (at the egg, or on its row in the Growing Eggs
      menu), or Grow All for every growing egg at once; skipped eggs become ready to open (see Monetization)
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
- [ ] Rebirth: on hold for now (decided); first candidate for a post-launch update

### Onboarding / FTUE
- [ ] Guided first ride in the Forest on a slow tutorial egg (guaranteed claim) that teaches steering and stamina
- [ ] Practice duel against an NPC coach that teaches Perfect / Great / Good / Poor timing
- [ ] Arrow to your plot -> place egg in your pen -> 30 s hatch -> open it -> starter pet -> teaches mounting and pet income
- [ ] First runway closure explained with a quick popup ("Eggs hatch 30x faster right now!")
- [ ] First time a player tries an egg above their stamina, a tip explains the requirement number
- [ ] Tutorial unlocks HUD elements step by step; skippable for returning players

### Retention
- [ ] Daily login streak rewards
- [ ] Playtime gifts (5 / 10 / 20 / 30 min)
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
    - [x] Top Stamina (Max Stamina), Top Collectors (different pets ever had, each variant counting: a Gold Fox and a
          Fox are two; selling a pet does not take it off the count; proposed reading of the reference's "variants"),
          Top Earners (dollars a second from the pen) (built)
    - [x] The look (built): a stone plinth, a white rim between two banded pillars topped with glowing lamps in the
          board's colour, and a big blocky egg on top bearing its emblem (a lightning bolt, a paw, a coin); the
          screen drawn like the game's panels (glossy title band, indigo body, a row a player with their face, gold,
          silver and bronze for the top three); 8 rows; under it, each player's own score and place ("#100+" past
          the top 100)
    - [ ] "Top Egg Claimers", the first board, is shelved (kept in Config/Leaderboards); eggs stolen and rarest hatch
          boards still to come
- [ ] Community-join reward; opt-in Roblox experience notifications ("Your Mythic egg is ready to open!")

### Server Events (decided: Titan Egg + Egg Avalanche; Shiny Hour on hold)
- [ ] Rotation (decided): each event happens once an hour, alternating every 30 min
      (Titan Egg on cycle 0 of every 12, Egg Avalanche on cycle 6); HUD shows the next event's countdown
- [ ] Titan Egg: a much larger egg that can land in any zone, with an equal chance per zone (decided)
    - [ ] Announced 60 s ahead with a map marker showing where it will land; zone-themed giant shell
    - [ ] Up to 4 players ride it together and share one claim meter; no duels
    - [ ] Riders' stamina drains at that zone's Common rate (decided)
    - [ ] Everyone still on at 100% gets a Titan egg that can only hatch pets from that zone,
          with odds tilted toward the zone's rarer pets (decided)
    - [ ] Titan eggs are the only eggs that can hatch Titanic-size pets (decided; see Pets)
- [ ] Egg Avalanche: once an hour, one full cycle with 2x eggs in every zone (decided)

### Social
- [ ] Egg duels + steal announcements (above)
- [ ] Friends-in-server luck bonus
- [ ] Trading: not planned (decided)

### Monetization
- [ ] Robux egg (decided): 1 premium egg with 5 unique pets, bought in the shop, goes straight to inventory
    - [ ] It never appears on the runway, so a paid egg can't be stolen or cracked
    - [ ] Odds shown before purchase; hidden where PolicyService reports paid random items are restricted
- [ ] Game passes: VIP (tag + x1.5 dollars), x2 Dollars, +2 egg spots, Auto-Collect, Faster Hatch, Lucky (better Golden/Rainbow
      chance on hatches)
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
    - [x] Revives (decided; built): +1, +5 and +15 (see Riding & Claiming)
    - [x] Claim x3 on the Welcome Back popup: triples the offline earnings (decided 21 Nov 2026, from the owner's
          reference; built; see Retention)
- [x] Packs (decided 21 Nov 2026, from the owner's reference; built), at the top of the shop: one developer product
      each, a bundle at a big discount. Contents and prices proposed:

          Pack         Robux  Pet (own mutation)             Dollars  Max Stamina      Trail    Revives  Luck
          Epic Pack    149    Molten Sabertooth Cat ($6.5K/s) +$250K  x8, forever      Molten   +2       -
          Super Pack   299    Crystal Mantis Empress ($160K/s) +$1M   x16, forever     Crystal  +3       x2, 15 min

    - [ ] "Worth" crossed out on each card is what the parts cost in this shop on their own (dollars at the best dollar
          pack's rate, the stamina doublings, revives one at a time, the luck boost; the pet and trail come on top):
          326 (-54%) and 1,245 (-76%) (514 and 1,496 before the doublings were repriced, 22 Nov 2026)
    - [x] One of each pack per player (decided 21 Nov 2026; built): once bought, its card says OWNED and the shop
          turns down another purchase
    - [ ] The packs' Max Stamina boosts don't add up, the biggest counts (proposed); it multiplies Max Stamina,
          training stick reps included
    - [ ] Not built: the reference's gift button (buying a pack for someone else)
- [ ] Skip Growth (decided): Grow All finishes every growing egg; Skip finishes one egg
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

    - [ ] Time left is counted at normal speed; the 30x closure boost isn't predicted (proposed)
    - [ ] At 100 pets, the purchase prompt warns first that the eggs will be ready but can't be opened (proposed)
    - [ ] Grow All is hidden when no egg is growing (proposed)
- [ ] Shop UI ("Coop Shop"): sections Packs, Featured (next pen level, Robux or dollars), Luck, Stamina, Revives,
      Dollars, Passes;
      original look (eggshell cream, yolk-yellow buttons, speckled cards) (built)
- [ ] Settings: Music / Effects / Nature volume, show others' pets, show your pets, reduce camera shake, vibration;
      saved to the account (built)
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
      Reset shortcut, next-event timer (the runway-closing timer was removed, decided)
    - [ ] The Eggs and Pets tabs show pictures (decided, built): an egg, and a paw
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
    - [ ] Growing Eggs menu (decided): a scrolling list of every egg in your pen, each with its egg icon and either a
          progress bar with the time left or, once ready, an Open button; opens from a HUD button (today the Pets tab
          lists the eggs hatching, and they hatch on their own when the timer ends)
        - [ ] A Grow All button in the header and a Skip button on each growing egg's row, each showing its
              Robux price (decided)
        - [ ] The HUD button shows how many eggs are ready to open (proposed)
    - [ ] Riding HUD (only while riding): stamina bar, claim meter, obstacle warning markers; leap countdown while
          leaping
    - [ ] Marker above every egg: its stamina requirement, green if you have enough and red if not;
          above ridden eggs: crossed swords = you can challenge, gold lock = Locked In (75%+)
    - [ ] Duel UI: both players shown wrestling on the egg; beat track at center screen; Perfect/Great/Good/Poor pop-ups;
          live scores side by side; result banner (shows the stamina cost of a steal)
    - [ ] Mobile: left thumb steers, right thumb has Jump; during a duel the right half of the screen becomes the tap area
    - [ ] Keyboard/gamepad prompts swap automatically by input type
- [ ] Audio (proposed: licensed tracks and sounds from Roblox's Creator Store): music per zone; rolling rumble;
      crack; per-rarity cues; claim fanfare; duel beat track + grade sounds; splat; closing horn;
      Titan Egg alarm; Secret egg alert, a sparkle (built, from a sound every Roblox client has; Config/Sounds)
- [ ] VFX: rarity glows, dust trails, crack, claim burst, splat, hatch reveal, duel flash, Titan Egg landing,
      closure pop wave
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
- Egg motion (decided): down-runway position = EggMotion(serverTime - spawnTime), fixed by time; side-to-side position is
  steered by the rider: the rider's client predicts it and sends updates ~10x/s, the server caps them at the rider's
  Agility speed and replicates them; riderless eggs follow a path round the obstacles from where they were left,
  worked out the same way on the server and every client (Shared/Obstacles); eggs never leave the ground except for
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
- Events: EventService schedules the Titan Egg on cycle 0 of every 12 and Egg Avalanche on cycle 6 (each once an hour);
  the server picks the Titan's zone and drop spot and announces them ahead of time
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
- Art pipeline: Claude scripts models in Blender (Python) -> shared skeletons -> FBX -> import/upload to Roblox ->
  asset IDs in Shared/Config/Assets; meshes can't sync through Rojo, so models live in the repo as .rbxm files that
  reference uploaded assets; uploads happen under the community, either by importing in Studio or with an
  Open Cloud upload script (needs an API key)
- Ownership (decided): a Roblox Community (formerly called a Group) owns the experience, meshes, and animations
  (by default Roblox only plays animations owned by the experience's owner)
- Analytics: AnalyticsService funnel for tutorial steps + economy sources/sinks; first claim per zone; teleport purchase
  timing; duel win rates and grade spread; falls from low stamina; deaths and knock-offs by zone and obstacle

## Other Notes
- IP: same genre and mechanics as similar Roblox games; all names, art, creatures, map, and UI are original;
  no dinosaurs in the launch roster, so the game stands apart
- Under-13 compliance: TextService filtering on any player text (e.g., pet nicknames); PolicyService checks;
  no off-platform links; complete Roblox's maturity questionnaire; splats stay cartoonish
- Roadmap:
    - MVP (internal playtest, placeholder art): Forest + Desert zones, runway cycle + closures, steering rides,
      obstacles, cracking, claiming, rhythm duels, pen + hatching, ~6 pets with mounting, dollars,
      core upgrades, saving, tutorial
    - Launch: all 5 zones, 40 core pets + Robux egg (5 pets), teleport pads, final art, retention features,
      Titan Egg + Egg Avalanche, monetization, compliance pass, analytics
    - Post-launch: more zones and pets (8 per zone), rebirth, Shiny Hour, event pets, more pen levels, seasonal events
