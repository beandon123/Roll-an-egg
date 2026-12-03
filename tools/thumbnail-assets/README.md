# Thumbnail assets

Used only by the thumbnail studio (`lune run tools/thumbnails`), not by the game.

- `pal-hair.json`, `pal-hair.png`: Roblox's own **Pal Hair**, the "bacon hair" of the classic Roblox avatar
  (catalog item 63690008, by Roblox; mesh 83293901, texture 6858317867), worn by the rider in every thumbnail at the
  owner's request (27 Nov 2026).

## Where they came from

Roblox doesn't let scripts read the mesh or texture of its catalog items (`CreateEditableMeshAsync` and
`CreateEditableImageAsync` refuse them), so they were taken from Roblox Studio itself:

- **Mesh**: the item was loaded in Studio (`InsertService:LoadAsset(63690008)`, then `ContentProvider:PreloadAsync`
  on its Handle), and the mesh read from Studio's content cache (`%LOCALAPPDATA%\Roblox\rbx-storage`): an old text
  mesh ("version 1.00", positions halved), found by matching the Handle's `MeshSize` (1.760 × 1.262 × 1.948). It is
  baked here turned to face +z (Roblox faces -z), with uvs flipped for a three.js texture loaded with `flipY = false`.
- **Texture**: shown unlit and flat in Studio on a square `SurfaceGui` (`LightInfluence = 0`, an `ImageLabel` with the
  texture), captured with the Studio MCP's `screen_capture` from straight in front, and cropped to 512 × 512.

`offset` in the JSON is where the hair's centre sits from the centre of a classic Roblox head (0.25 studs up and 0.25
in front), from the hair's `HairAttachment` and the head's at (0, 0.6, 0); the rider scales it with the head.
