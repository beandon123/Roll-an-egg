// The thumbnail scenes, drawn by tools/thumbnails.html (run `lune run tools/thumbnails`).
//
// Each scene: an `id` (also the PNG's name), a `label`, the `size` it is laid out at and the `out` size it is saved
// at, the painted `sky`, a `build(scene, kit)` that adds the 3D models and returns what to outline (`subjects`), the
// camera and the light, and an `overlay(ctx, W, H)` that paints titles and touches on top in 2D.
// The game's own eggs and pets come from kit.makeEgg(kind, ...) and kit.makePet(kind, ...).
"use strict";

const DEG = Math.PI / 180;

// Runway colours, in the bright studded look of the zones.
const FOREST = {
  grass: ["#5fcf45", "#4cb83a"],
  rock: ["#a7a19a", "#8f8982"],
  top: ["#6fd64e", "#5cc23f"],
  trees: { trunk: "#7a4a24", leaves: ["#3fae3a", "#52c446", "#2f9a33"] },
};
const PREHISTORIC = {
  grass: ["#93d34a", "#80c23c"],
  rock: ["#d08f52", "#b97a42"],
  top: ["#84cc42", "#72b836"],
  trees: { trunk: "#6e4322", leaves: ["#2f9a3a", "#3fb047", "#24863a"] },
};
const MYSTIC = {
  grass: ["#6b43c9", "#5a37b0"],
  rock: ["#3a2278", "#2e1b63"],
  top: ["#8a5ae6", "#7547d0"],
};

// The game's Prehistoric zone (src/server/Map/Scenery.luau), a touch brighter for a thumbnail: olive studded ground
// with dirt patches and giant footprints, towering warm-stone cliffs with fossil bones in them, green tops.
const PREHISTORIC_ZONE = {
  ground: ["#7ba443", "#6c923a"],
  rock: ["#bb9069", "#a57e5c"],
  top: ["#4fa040", "#46953a"],
  bone: "#ece2ca",
  dirt: ["#9c7f55", "#8d7149"],
  print: "#56712f",
};

const SKY_BLUE = [[0, "#1f7bff"], [0.55, "#6fc0ff"], [1, "#d8f3ff"]];
const SKY_PREHISTORIC = [[0, "#1f7bff"], [0.55, "#79c4ff"], [1, "#fff0c8"]];
const SKY_ORANGE = [[0, "#ff6a00"], [0.5, "#ffb31a"], [1, "#fff0a0"]];
const SKY_PURPLE = [[0, "#14063d"], [0.55, "#5216a8"], [1, "#b46cff"]];

// ------------------------------------------------------------------ 1. Ride the egg
// The hero shot: a player running flat out on top of a giant rolling egg as it charges down the Prehistoric zone's
// runway at you (the owner's pick of zone, 27 Nov 2026).
function rideBuild(wide) {
  return (scene, kit) => {
    const Z = PREHISTORIC_ZONE;
    scene.add(kit.makeGround(Z.ground[0], Z.ground[1]));
    scene.add(kit.makeCliffs({
      width: 170, minH: 26, maxH: 50, rock: Z.rock, top: Z.top, near: 20, far: -900, seed: 4,
      prop: kit.prehistoricProp, propChance: 0.8, fossils: { color: Z.bone, chance: 0.6 },
    }));
    // Studded dirt patches on the ground. (Volcanoes on the skyline were tried, but the haze turned them into grey
    // blocks behind the T-Rex.)
    for (const [x, z, s] of [[-40, -30, 22], [30, 20, 16], [52, -70, 26], [-10, -120, 30], [-55, -200, 26], [35, -260, 34]]) {
      const patch = kit.makeGround(Z.dirt[0], Z.dirt[1], { size: s, y: 0.04 });
      patch.position.x = x; patch.position.z = z;
      scene.add(patch);
    }
    // A huge egg with the rider running on top, filling most of the picture (the owner's asks, 27 Nov 2026): the
    // Lunar Dragon Egg, the Prehistoric zone's Eternal egg (the owner's pick, over the Toadstool and Molten Rhino
    // Eggs). It is turned so its glowing crescent moon lies across the front and its horned end points away to the
    // left, clear of the T-Rex. The rider is drawn a size up as thumbnails do so their face reads, grinning like
    // they're up to something.
    const egg = kit.makeEgg("LunarDragon", { radius: 9, lying: true, roll: 180, yaw: 165 });
    scene.add(egg);
    const rider = kit.makeRider({ face: "mischief", pose: kit.POSES.balance });
    // 2.3 times a player's size (the owner asked for him bigger, 28 Nov 2026), so his face reads on small Home tiles.
    rider.scale.setScalar(2.3);
    // Standing on the shell itself (found by looking straight down onto the egg), not on the tips of its horns.
    egg.updateMatrixWorld(true);
    const shell = [];
    egg.traverse((m) => { if (m.isMesh && !m.material.transparent) shell.push(m); });
    const hit = new THREE.Raycaster(new THREE.Vector3(0, 300, 0.4), new THREE.Vector3(0, -1, 0)).intersectObjects(shell, false)[0];
    rider.position.set(0, (hit ? hit.point.y : egg.userData.height) - 0.3, 0.4);
    rider.rotation.y = 6 * DEG;
    scene.add(rider);
    scene.add(kit.makeDust({ x: 0, z: -4, spread: 34, length: 36, size: 4.6, count: 70, seed: 3 }));
    const camera = wide
      ? kit.frame([egg, rider], { dir: [0.3, 0.06, 1], fov: 38, fill: 1.26, aim: [0, -0.05, 0] })
      : kit.frame([egg, rider], { dir: [0.22, 0.06, 1], fov: 38, fill: 1.24, aim: [0.06, 0.04, 0] });
    // A giant T-Rex roaring behind them (the owner's pick over a flying Lava Dragon, 27 Nov 2026): further down the
    // runway, its legs hidden by the egg, its head rising to one side of the rider so both read.
    const back = 160;
    const base = kit.atScreen(camera, kit.aspect, wide ? 0.84 : 0.82, wide ? 0.72 : 0.6, back);
    const frameHeight = 2 * back * Math.tan((camera.fov / 2) * DEG);
    const rex = kit.DATA.pets.TRex;
    const tall = (wide ? 0.44 : 0.46) * frameHeight;
    const trex = kit.makePet("TRex", { move: "Roar", t: 0.6, scale: tall / (rex.size[1] * rex.scale) });
    // Its roar throws the head up to the sky; levelled a little here so the open jaws face the rider.
    trex.userData.groups.Head.rotation.x += 0.24;
    trex.position.set(base.x, 0, base.z);
    trex.rotation.y = -22 * DEG;
    scene.add(trex);
    // Its giant footprints trailing back down the runway towards the camera's right.
    const toCam = new THREE.Vector3(camera.pos[0] - base.x, 0, camera.pos[2] - base.z).normalize();
    const side = new THREE.Vector3(toCam.z, 0, -toCam.x);
    const step = trex.userData.scale * 9;
    for (let i = 1; i <= 7; i++) {
      const along = i * step * 1.6;
      const across = (i % 2 ? 1 : -1) * step * 0.35 + step * 1.2;
      const px = base.x + toCam.x * along + side.x * across, pz = base.z + toCam.z * along + side.z * across;
      scene.add(kit.makeFootprint(px, pz, Math.atan2(-toCam.x, -toCam.z), trex.userData.scale * 0.9, Z.print));
    }
    // In the wide shot, more eggs rolling down the runway and great bones lie in the open ground on the left,
    // well clear of the T-Rex. (The square icon has no room for them: the egg and T-Rex fill it.)
    if (wide) {
      const spots = [["Raptor", 0.24, 0.64, 120, 5], ["Stegosaurus", 0.06, 0.56, 210, 5.5]];
      for (const [kind, sx, sy, dist, radius] of spots) {
        const at = kit.atScreen(camera, kit.aspect, sx, sy, dist);
        const far = kit.makeEgg(kind, { radius, lying: true, roll: 60, yaw: 10 });
        far.position.set(at.x, 0, at.z);
        scene.add(far);
        scene.add(kit.makeDust({ x: at.x, z: at.z - 5, spread: 12, length: 14, size: 2.4, count: 22, seed: 8 }));
      }
      const bonesAt = kit.atScreen(camera, kit.aspect, 0.1, 0.82, 70);
      scene.add(kit.makeRibcage(bonesAt.x, bonesAt.z, 0.9, 1.6, Z.bone));
    }
    return {
      subjects: [egg, rider, trex],
      focus: [0, 10, 0],
      shadowSize: 70,
      fog: ["#dcefff", 200, 1000],
      camera,
    };
  };
}
SCENES.push({
  id: "icon-ride",
  label: "Icon: ride the egg",
  size: [1024, 1024],
  out: [512, 512],
  sky: { stops: SKY_PREHISTORIC, burst: { x: 0.5, y: 0.36, count: 16, alpha: 0.16, glow: "rgba(255,255,255,0.8)", glowSize: 0.42 }, clouds: [[0.12, 0.16, 0.26], [0.9, 0.1, 0.2]] },
  build: rideBuild(false),
  overlay(ctx, W, H) {
    speedLines(ctx, W, H, { x: 0.5, y: 0.45, count: 44, inner: 0.5, color: "rgba(255,255,255,0.55)" });
  },
});

// ------------------------------------------------------------------ 2. Run!
// A giant T-Rex egg, teeth and all, rolling straight at a terrified player.
SCENES.push({
  id: "icon-run",
  label: "Icon: run from the egg",
  size: [1024, 1024],
  out: [512, 512],
  sky: { stops: SKY_ORANGE, burst: { x: 0.5, y: 0.32, count: 18, alpha: 0.3, color: "#fff6c0", glow: "rgba(255,250,210,0.9)", glowSize: 0.4 } },
  build(scene, kit) {
    scene.add(kit.makeGround(PREHISTORIC.grass[0], PREHISTORIC.grass[1]));
    scene.add(kit.makeCliffs({ width: 120, minH: 30, maxH: 60, rock: PREHISTORIC.rock, top: PREHISTORIC.top, trees: PREHISTORIC.trees, near: 60, far: -600, seed: 12 }));
    const egg = kit.makeEgg("TRex", { radius: 11.5, tip: 6, yaw: -4 });
    egg.position.set(0, 0, -16);
    scene.add(egg);
    const rider = kit.makeRider({ face: "scared", pose: kit.POSES.flee });
    rider.position.set(2, 0.8, 14);
    rider.rotation.y = -10 * DEG;
    scene.add(rider);
    scene.add(kit.makeDust({ x: 0, z: -2, spread: 40, length: 24, size: 4.4, count: 80, seed: 5, colors: ["#fff2d6", "#f0d9ae", "#ffffff"] }));
    return {
      subjects: [egg, rider],
      focus: [0, 12, -6],
      shadowSize: 60,
      fog: ["#ffd98a", 140, 560],
      light: { sunDir: [0.5, 1.1, 0.9] },
      camera: { pos: [3, 2.6, 34], look: [0.6, 13, -6], fov: 54 },
    };
  },
  overlay(ctx, W, H) {
    speedLines(ctx, W, H, { x: 0.5, y: 0.5, count: 40, inner: 0.55, color: "rgba(255,255,255,0.6)" });
  },
});

// ------------------------------------------------------------------ 3. Secret egg
// A giant glowing Secret egg on a purple night, the player staring up at it.
function secretBuild(wide) {
  return (scene, kit) => {
    scene.add(kit.makeGround(MYSTIC.grass[0], MYSTIC.grass[1]));
    scene.add(kit.makeCliffs({ width: wide ? 130 : 100, minH: 26, maxH: 56, rock: MYSTIC.rock, top: MYSTIC.top, near: 60, far: -600, seed: 7 }));
    const egg = kit.makeEgg("Kraken", { radius: 7.6, yaw: 12, lightPower: 3, sparkCount: 90 });
    scene.add(egg);
    scene.add(kit.glowDisc("#ff6ae6", 18, 0.1, 0.9));
    const rider = kit.makeRider({ face: "amazed", pose: kit.POSES.wow });
    rider.position.set(wide ? -12 : -8, 0, 17);
    rider.rotation.y = 26 * DEG;
    scene.add(rider);
    return {
      subjects: [egg, rider],
      focus: [0, 9, 0],
      shadowSize: 50,
      fog: ["#7a35d0", 100, 420],
      light: { sky: 0xd9c2ff, ground: 0x4a2f8a, hemi: 0.8, sun: 0.75, sunColor: 0xffe9ff, rim: 1.0, rimColor: 0xff9cf0 },
      bloom: 1.3,
      camera: wide ? { pos: [-2, 4, 58], look: [-5, 11.5, 0], fov: 34 } : { pos: [-2.5, 3.6, 52], look: [-1.6, 12.6, 0], fov: 36 },
    };
  };
}
SCENES.push({
  id: "icon-secret",
  label: "Icon: Secret egg",
  size: [1024, 1024],
  out: [512, 512],
  sky: { stops: SKY_PURPLE, burst: { x: 0.53, y: 0.5, count: 20, alpha: 0.22, color: "#f0b8ff", glow: "rgba(255,150,240,0.85)", glowSize: 0.45 } },
  build: secretBuild(false),
  overlay(ctx, W, H) {
    const stars = [[0.1, 0.32, 26], [0.88, 0.3, 34], [0.82, 0.62, 20], [0.16, 0.56, 18], [0.7, 0.2, 16], [0.93, 0.48, 14], [0.3, 0.24, 14]];
    for (const [x, y, r] of stars) star(ctx, x * W, y * H, r * 1.4, "#fff3ff");
  },
});

// ------------------------------------------------------------------ 4. Ride your pet
// The player riding a hatched Lava Dragon as it flies, wings spread, fist in the air.
function dragonBuild(wide) {
  return (scene, kit) => {
    scene.add(kit.makeGround(FOREST.grass[0], FOREST.grass[1]));
    scene.add(kit.makeCliffs({ width: wide ? 120 : 190, minH: wide ? 26 : 14, maxH: wide ? 56 : 30, rock: FOREST.rock, top: FOREST.top, trees: FOREST.trees, near: 80, far: -900, seed: 21 }));
    const pet = kit.makePet("LavaDragon", { move: "Fly", t: 0.9, scale: 0.46 });
    pet.rotation.y = (wide ? -58 : -60) * DEG;
    pet.position.y = 9;
    scene.add(pet);
    // Drawn a size up, as thumbnails do for their hero, and sat just ahead of the wings so the rider reads on the
    // dragon's back.
    const rider = kit.makeRider({ face: "mischief", pose: kit.POSES.ride });
    rider.scale.setScalar(1.6);
    rider.rotation.y = 25 * DEG;
    kit.seatRider(pet, rider, 0.2, 3);
    // Eggs rolling down the runway below.
    const egg = kit.makeEgg("Bear", { radius: 4.2, lying: true, roll: 30, yaw: 8 });
    egg.position.set(wide ? -40 : 20, 0, wide ? -40 : -44);
    scene.add(egg);
    const egg2 = kit.makeEgg("Foxtail", { radius: 4.6, lying: true, roll: 80, yaw: -12 });
    egg2.position.set(wide ? 10 : 30, 0, -80);
    scene.add(egg2);
    return {
      subjects: [pet],
      focus: [0, 10, 0],
      shadowSize: 50,
      fog: ["#cdeeff", 140, 700],
      bloom: 1.0,
      camera: wide
        ? kit.frame([pet], { dir: [0.35, 0.08, 1], fov: 34, fill: 1.05, aim: [0, 0, 0] })
        : kit.frame([pet], { dir: [0.25, 0.1, 1], fov: 34, fill: 1.12, aim: [0, 0, 0] }),
    };
  };
}
SCENES.push({
  id: "icon-pet",
  label: "Icon: ride your pet",
  size: [1024, 1024],
  out: [512, 512],
  sky: { stops: SKY_BLUE, burst: { x: 0.5, y: 0.42, count: 16, alpha: 0.18, glow: "rgba(255,255,255,0.8)", glowSize: 0.42 }, clouds: [[0.1, 0.12, 0.24], [0.88, 0.16, 0.22]] },
  build: dragonBuild(false),
  overlay(ctx, W, H) {
    speedLines(ctx, W, H, { x: 0.5, y: 0.45, count: 40, inner: 0.52, color: "rgba(255,255,255,0.5)" });
  },
});

// ------------------------------------------------------------------ Thumbnails (16:9, for the game's page)
SCENES.push({
  id: "thumb-ride",
  label: "Thumbnail: Roll an Egg",
  wide: true,
  size: [1920, 1080],
  sky: { stops: SKY_PREHISTORIC, burst: { x: 0.5, y: 0.4, count: 20, alpha: 0.15, glow: "rgba(255,255,255,0.75)", glowSize: 0.38 }, clouds: [[0.1, 0.13, 0.14], [0.93, 0.1, 0.12]] },
  build: rideBuild(true),
  overlay(ctx, W, H) {
    speedLines(ctx, W, H, { x: 0.5, y: 0.45, count: 50, inner: 0.46, color: "rgba(255,255,255,0.5)" });
  },
});
SCENES.push({
  id: "thumb-pet",
  label: "Thumbnail: hatch and ride",
  wide: true,
  size: [1920, 1080],
  sky: { stops: SKY_BLUE, burst: { x: 0.66, y: 0.42, count: 20, alpha: 0.15, glow: "rgba(255,255,255,0.75)", glowSize: 0.38 }, clouds: [[0.06, 0.7, 0.13], [0.95, 0.12, 0.12]] },
  build: dragonBuild(true),
  overlay(ctx, W, H) {
    speedLines(ctx, W, H, { x: 0.66, y: 0.45, count: 50, inner: 0.42, color: "rgba(255,255,255,0.5)" });
  },
});
SCENES.push({
  id: "thumb-secret",
  label: "Thumbnail: Secret eggs",
  wide: true,
  size: [1920, 1080],
  sky: { stops: SKY_PURPLE, burst: { x: 0.68, y: 0.5, count: 24, alpha: 0.22, color: "#f0b8ff", glow: "rgba(255,150,240,0.85)", glowSize: 0.4 } },
  build: secretBuild(true),
  overlay(ctx, W, H) {
    const stars = [[0.52, 0.2, 26], [0.95, 0.3, 34], [0.9, 0.7, 20], [0.48, 0.62, 18], [0.8, 0.14, 16], [0.06, 0.8, 18], [0.42, 0.9, 14]];
    for (const [x, y, r] of stars) star(ctx, x * W, y * H, r * 1.6, "#fff3ff");
  },
});
