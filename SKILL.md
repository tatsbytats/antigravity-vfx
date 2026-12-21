---
name: antigravity-vfx
description: Comprehensive Roblox Studio VFX skill covering stylized anime and combat VFX architecture, verified texture/flipbook catalogs, sacred-geometry Magic Circle design and creation, and full-body vertical Character Buff magic circle VFX.
---

# Roblox VFX Skill — `Place3` VFX Library & Style Guide

## 1. Skill Overview

### What This Skill Teaches
This skill is a verified, project-specific reference for creating, modifying, recreating, and integrating Visual Effects (VFX) that match the visual style, hierarchy, naming conventions, and attribute-driven emission contract of the inspected Roblox Studio project (`Place3`).

### Project-Specific VFX Philosophy
`Place3` is a **stylized anime & combat VFX showcase / asset library** built around **layered `ParticleEmitter`s, scrolling `Beam`s, `Trail`s, and `Grid4x4` `OneShot` flipbooks**, tuned to work with Roblox's `BloomEffect` (`Threshold = 2`, `Intensity = 1`, `Size = 24`).

Key pillars of the project's visual philosophy:
1. **High-Contrast Anime Layering**: Major combat and impact effects pair **additive bright energy** (`LightEmission = 1`, `Brightness = 5..25`) with **non-additive pure black shadow/silhouette layers** (`Color = (0,0,0)`, `LightEmission = 0`, `LightInfluence = 0`) using identical or complementary textures.
2. **Lighting Independence**: Nearly every emitter (176 of 186 model emitters, 94.6%) and 100% of Beams/Trails use `LightInfluence = 0` so colors stay vivid regardless of world shadows or time of day, relying on `Brightness > 2` to trigger `Lighting.Bloom`.
3. **Flipbook-Driven Motion**: Over a third of all model emitters (64 `Grid4x4`, 5 `Grid2x2`, 2 `Grid8x8`) use `FlipbookMode = OneShot` to deliver crisp, hand-animated anime fire, lightning, smoke, blood, slash, and impact frames.
4. **World-Aligned 2D Planes via `VelocityPerpendicular`**: 78 of 186 model emitters use `Orientation = VelocityPerpendicular` with `Speed = 0..0.01` and `EmissionDirection = Top`, `Bottom`, or `Front` to render ground rings, cracks, shockwaves, portals, and flat slash arcs without needing custom `MeshPart`s.
5. **Attribute-Driven Burst & Duration Contract**: Burst and timed emitters carry standardized Roblox Attributes (`EmitCount`, `EmitDelay`, `EmitDuration`) so runtime scripts and Studio VFX plugins can trigger complex multi-layer effects deterministically.

### What an Agent Must Understand Before Creating Effects
- **Current Project State**: As inspected in `Edit` mode, `Place3` is an **asset showcase place** containing **0 Scripts, 0 LocalScripts, 0 ModuleScripts, 0 RemoteEvents/RemoteFunctions, and 0 Light instances**. `ReplicatedStorage`, `ServerStorage`, `ServerScriptService`, `StarterGui`, `StarterPack`, and `StarterPlayer` scripts are currently empty.
- **Showcase vs. Runtime State**: All 186 model emitters currently have `Enabled = true` so artists can preview them continuously in the Workspace gallery. When instantiating burst effects at runtime in gameplay, scripts **must** disable `.Enabled` on cloned burst emitters and trigger them using `EmitCount`, `EmitDelay`, and `EmitDuration`.
- **No Dynamic Light Instances or MeshParts**: Glow is achieved via `ParticleEmitter`/`Beam` `Brightness` + `Lighting.Bloom`, and 3D volume is achieved via layered billboards, curved `Beam` rings, and `VelocityPerpendicular` planes—not `PointLight`s or custom VFX `MeshPart`s.

---

## 2. Project VFX Architecture

### Verified Explorer Hierarchy (`Place3`)
Total inspected VFX-relevant instances across the DataModel:
- `ParticleEmitter`: **281** (186 inside categorized Models + 95 on loose Workspace Parts)
- `Attachment`: **235**
- `Part`: **240**
- `Decal`: **46** (including 34 named texture/flipbook reference boards in Workspace)
- `Beam`: **21** (9 in `Workspace.Beams`, 12 in `Workspace.Auras`)
- `SpecialMesh`: **11** (R6 character `Head` meshes in `Workspace.Heads` and `Workspace.Auras`)
- `Trail`: **1** (`Workspace.vfx pack.Projectile.Trail`)
- `Sound`: **1** (`Workspace.vfx pack.Explosion.Hit.Impact`)
- `PostEffect` + Environment: `Sky`, `Atmosphere`, `Bloom`, `SunRays`, `DepthOfField` (disabled)
- `LuaSourceContainer` (Scripts / LocalScripts / ModuleScripts): **0**
- `RemoteEvent` / `RemoteFunction`: **0**
- `Light` (`PointLight` / `SpotLight` / `SurfaceLight`): **0**

```text
Place3 (DataModel)
├── Workspace
│   ├── vfx pack (Model — 4 multi-layer combat/projectile effects, 45 emitters, 1 Trail, 1 Sound)
│   │   ├── Explosion (Part -> Attachment "Hit" -> 20 ParticleEmitters + Sound "Impact")
│   │   ├── Projectile (Part -> Attachment "Main", "Attachment1", "Attachment2" + Trail + 4 Emitters)
│   │   ├── f (Part -> Attachment "Attachment" -> 18 ParticleEmitters; dark/blue ground impact)
│   │   └── Part (Part -> 3 ParticleEmitters: Line1, Line2, star)
│   ├── Big (Model — 5 large-scale showcase effects, 25 emitters)
│   │   ├── Explosion-01 (Part -> Main -> 5 Emitters)
│   │   ├── Tornado-01 (Part -> Main -> 7 Emitters)
│   │   ├── Ball-01 (Part -> Main, Ball-01 -> 4 Emitters)
│   │   ├── Lighting-01 (Part -> Main, Lighting -> 5 Emitters)
│   │   └── Big-Crack-01 (Part -> Main -> 4 Emitters)
│   ├── Beams (Model — 3 elemental Beam + ParticleEmitter hybrids, 9 Beams, 12 Emitters)
│   │   ├── Waterfall-01 (Part -> Start, End -> 4 Beams, 4 Emitters)
│   │   ├── Wind-01 (Part -> Start, End -> 2 Beams, 4 Emitters)
│   │   └── Lava-01 (Part -> Main, End -> 3 Beams, 4 Emitters)
│   ├── Anime (Model — 36 stylized combat/elemental/ability effects, 68 emitters)
│   │   ├── Charge-01, Blood-01, Blood-02, Blood-Punch-01, Smoke-01 (x2)
│   │   ├── Slash-01, Slashes-01, Fire-Slash-01, Slash-Impact-01
│   │   ├── Lighting-01, Lighting-02, Lighting-03, Shiny-01, Stars-01
│   │   ├── ForceField-01, ForceField-Break-01, Shield-01, Shield-Break-01
│   │   ├── Water-01, Water-02, Splash-01, Fire-01, Fire-02, Fire-03, Flamethrower-01
│   │   ├── Realistic-Explosion-01, Wind-01, Wind-02, Crack-01, Shoot-01
│   │   ├── Punch-01, Punch-02, Punch-03, Portal-01, Portal-Enter-01
│   ├── Heads (Model — 6 R6 Head expression & eye effects, 8 emitters)
│   │   ├── Glowing-Eyes-01, Flamming-Eyes-01 (EyeL, EyeR attachments)
│   │   └── Angry-01, Surprised-01, Surprised-02, Confused-01
│   ├── Auras (Model — 5 R6 Character Rig Auras, 25 emitters, 12 Beams)
│   │   ├── Fire-Aura-01, Water-Aura-01 (limb-mounted emitters H, T, LA, RA, LL, RL)
│   │   └── RNG-Aura-01, RNG-Aura-02, RNG-Aura-03 (HumanoidRootPart Beams + floor/orbit emitters)
│   ├── Particle Storage (Model — 35 structural showcase partition Parts; 0 emitters)
│   └── [Loose Workspace Parts]
│       ├── 34 Named Decal Texture Swatch Parts (flipbook & sprite reference gallery)
│       ├── 71 Single-Emitter Preset Parts
│       └── 8 Multi-Emitter Prototype Parts (2–4 emitters each)
├── Lighting
│   ├── Sky
│   ├── Atmosphere
│   ├── Bloom (BloomEffect — Enabled=true, Intensity=1, Size=24, Threshold=2)
│   ├── SunRays (SunRaysEffect — Enabled=true, Intensity=0.01, Spread=0.1)
│   └── DepthOfField (DepthOfFieldEffect — Enabled=false)
├── ReplicatedStorage (empty)
├── ServerStorage (empty)
├── ServerScriptService (empty)
└── StarterPlayer / StarterGui / StarterPack (empty)
```

### Naming & Container Conventions
- **Effect Root Containers**:
  - Standalone/world effects are `Part` instances named in `PascalCase-NN` format (e.g., `Explosion-01`, `Fire-Slash-01`, `Portal-Enter-01`, `Waterfall-01`).
  - Showcase anchor parts are typically `Size = (1, 1, 1)` (or `(0.5, 0.5, 0.5)` in `vfx pack`), `Anchored = true`, `Transparency = 0.75` (showcase) or `Transparency = 1` (`vfx pack`), `CanCollide = false` (`vfx pack` & `Beams`). For gameplay, anchor parts should always be `Transparency = 1`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`.
  - Character auras are full R6 `Model` rigs named `<Type>-Aura-NN` (`Fire-Aura-01`, `RNG-Aura-01`).
- **Attachment Naming**:
  - `Main`: Primary center emitter anchor at `(0, 0, 0)` (or `(0, -0.6, 0)` for ground-hugging `Big` effects, `(0, -3.0, 0)` for R6 `HumanoidRootPart` floor circles).
  - `Start` / `End` (or `Main` / `End`): Beam endpoints.
  - `Top` / `Bottom` / `Left` / `Right`: Offset spatial anchors for vertical pillars, ground wind rings, and paired aura beams.
  - `Hit`: Impact burst container (`vfx pack.Explosion.Hit`).
  - `EyeL` / `EyeR`: R6 Head eye positions (`(-0.12, 0.26..0.41, -0.60)` and `(0.10, 0.26..0.41, -0.60)`).
  - `BeamAttachment`: Paired attachments on `HumanoidRootPart` for curved 3D rings and rising aura pillars.
- **Attribute-Driven Emission Contract** (Verified across 177 attribute entries):
  - `EmitCount` (`number`, 98 emitters): Number of particles to burst via `emitter:Emit(emitCount)`.
  - `EmitDelay` (`number`, 71 emitters): Seconds to wait before emitting or enabling (`0` or `0.1` are most common).
  - `EmitDuration` (`number`, 8 emitters): Seconds to keep `emitter.Enabled = true` for timed continuous effects (e.g., `0.5` on `Charge-01`) before turning `.Enabled = false`.

---

## 3. VFX Component Reference

### `ParticleEmitter`
Statistical profile across all 186 model emitters in `Place3`:
- **`LightInfluence`**: `0` on **176/186** (94.6%). Always default to `0` for stylized energy/anime VFX; only use `0.1–0.3` or `1` when smoke/debris should pick up ambient scene lighting.
- **`LightEmission`**:
  - `1` (88 emitters): Pure additive glow for energy, sparks, shockwaves, flashes, slashes, and aura highlights.
  - `0` (55 emitters): Alpha-blended opaque/translucent layers for black contrast outlines, dark smoke, blood, rocks, and opaque fire cores.
  - `0.5` (21 emitters): Semi-additive blend used on character auras (`Fire-Aura-01`, `Water-Aura-01`), forcefields, and projectile flares.
  - `0.1` (10 emitters): Subtle self-glow on dense anime fire (`Fire1`, `Flamming-Eyes-01`).
  - *Note on Negative `LightEmission`*: Two inspected emitters (`Anime.Slashes-01.Main.Slashes1` at `-5` and `Anime.Fire-Slash-01.Main.SlashFireSpecs1` at `-1`) have negative `LightEmission` authored via Studio plugins/commands. Standard Roblox rendering clamps `LightEmission` to `[0, 1]`; prefer `LightEmission = 0` with dark `ColorSequence` for dark silhouettes unless intentionally replicating legacy plugin exports.
- **`Brightness`**: Most commonly `5` (65x), `1` (62x), `10` (18x), `2` (13x), `25` (4x), with extreme bloom spikes up to `100` (`vfx pack.Projectile.Main.Smoke`) and `500` (`Big.Explosion-01.Main.Specks1`). Because `Lighting.Bloom.Threshold = 2`, any emitter with `Brightness > 2` triggers bloom.
- **`Orientation`**:
  - `FacingCamera` (90x): Fire, smoke, sparks, flares, rocks, impact flashes, limb auras.
  - `VelocityPerpendicular` (78x): Flat horizontal/oriented planes—shockwave rings, ground cracks, slashes, portals, tornado funnels, eye glints. Requires a tiny `Speed` (`0` or `0.01..0.08`) or directional `EmissionDirection` (`Top`, `Bottom`, `Front`) to lock the plane normal.
  - `VelocityParallel` (17x): Speed-aligned streaks, shards, burst lines (`Rotation = 90` or `-90`, high `Speed = 15..250`, high `Drag = 10..15`).
  - `FacingCameraWorldUp` (1x): Vertical lightning bolts (`Big.Lighting-01.Lighting.Lightning`) that face the camera horizontally without tilting vertically.
- **`FlipbookLayout` & `FlipbookMode`**:
  - `Grid4x4` (64x), `Grid2x2` (5x), `Grid8x8` (2x), `None` (115x).
  - Almost exclusively `FlipbookMode = OneShot` (plays all frames across the particle's `Lifetime` automatically). One debris emitter (`vfx pack.f.Attachment.rocks(14`) uses `Grid2x2` + `PingPong` at `FlipbookFramerate = 0` to pick a static random frame per rock!
- **`LockedToPart`**: `true` (102x) for character auras, eye glows, slashes, portals, forcefields, and charge cores; `false` (84x) for trailing smoke, flying sparks, explosions, and world debris.
- **`ZOffset`**: Used aggressively to prevent z-fighting and control layer draw order:
  - Negative `ZOffset` (`-2` on Head/Torso, `-1` on Limbs) in `Fire-Aura-01`/`Water-Aura-01` pushes the aura behind the character silhouette.
  - Positive `ZOffset` (`0.5` to `20`) lifts core flashes, flares, and shockwaves in front of dark smoke and geometry (e.g., `ZOffset = 20` on `Explosion.Hit.Spark`).

### `Attachment`
- Used as the **universal child container** for emitters, beams, and trails rather than parenting emitters directly to Parts (except R6 limb auras, which parent directly to `Head`, `Torso`, `Left Arm`, `Right Arm`, `Left Leg`, `Right Leg`).
- Enables clean offset positioning (e.g., `Slashes-01.Bottom` at `(0, -3.7, 0)`, `Lighting-01.Lighting` at `(0, 9.9, 0)`, `Waterfall-01.End` at `(0, -6.25, 0)`).

### `Beam` (21 Inspected Instances)
Two distinct architectural patterns in `Place3`:
1. **Elemental Streams (`Workspace.Beams`)**:
   - 2 to 4 stacked `Beam`s sharing the same `Start`/`End` attachments with slightly incremented `ZOffset` (`0`, `0.1`, `0.2`, `0.3`) and varied `Width0`/`Width1` (`1.0` to `5.0`).
   - `FaceCamera = true`, `Segments = 10..14`, `TextureMode = Stretch`, `TextureLength = 0.4..0.6`, `TextureSpeed = 1.5..2.0`, `LightInfluence = 0`.
   - Soft endpoint fade via `Transparency`: `0:1 -> 0.01:0 -> 0.99:0 -> 1:1` (or `0.04:0.75 -> 0.96:0.75` for wind).
2. **Character Aura Geometry (`Workspace.Auras.RNG-Aura-01..03`)**:
   - **3D Circular Ground Rings (`RNG-Aura-01`)**: Two beams between opposite attachments `(0, -2.5, -3.75)` and `(0, -2.5, 3.75)` with `FaceCamera = false`, `Segments = 50`, `Width = 7.5`, and opposing curves (`CurveSize0 = -5, CurveSize1 = 5` and `CurveSize0 = 5, CurveSize1 = -5`).
   - **Rising Aura Pillars (`RNG-Aura-01`, `RNG-Aura-03`)**: Vertical `FaceCamera = true` beams from ground (`Y = -3.0`) upward, fading out at the top (`Transparency: 0:0 -> 0.7:0 -> 1:1` or `0:1 -> 0.1:0.5 -> 0.9:0.5 -> 1:1`).
   - **Converging Energy Arcs (`RNG-Aura-02`)**: Tapered beams (`Width0 = 0.5 -> Width1 = 3..5`, `Brightness = 10`, `TextureSpeed = 3`) from `Left`/`Right` (`±4.5, 0.5, 0`) converging into `Top` (`0, 5.0, 0`).

### `Trail` (1 Inspected Instance)
- Found at `Workspace.vfx pack.Projectile.Trail`:
  - `Attachment0 = Attachment1` at `(2.59, 0, 0)`, `Attachment1 = Attachment2` at `(-2.57, 0, 0)` (~5.16 studs wide).
  - `Texture = rbxassetid://9035707329`, `TextureMode = Stretch`, `TextureLength = 1`, `FaceCamera = true`.
  - `Lifetime = 0.25`, `MinLength = 0.1`, `MaxLength = 0`, `LightEmission = 0`, `LightInfluence = 0`, `Brightness = 4.5`.
  - `Color`: `0:(0,0,0) -> 0.08:(170,170,255) -> 0.27:(170,85,255) -> 0.90:(1,2,3) -> 1:(0,0,0)`.
  - `WidthScale`: `0:0 -> 0.04:0.19 -> 0.16:1.0 -> 0.29:0.29 -> 0.42:0.13 -> 1:0` (sharp tear-drop taper).

### `Lights`, `MeshParts`, `SpecialMeshes`, and `TweenService`
- **Lights**: **0 instances** in `Place3`. Glow relies entirely on `Brightness` + `Lighting.Bloom`. *(Recommendation: If adding dynamic flash lighting for explosions or projectiles in gameplay, attach a short-lived `PointLight` and tween its `Brightness` and `Range` to `0` over `0.15–0.3s`.)*
- **MeshParts**: **0 instances** in `Place3`.
- **SpecialMeshes**: **11 instances**, exclusively standard R6 `Head` meshes inside `Workspace.Heads` and `Workspace.Auras` rigs.
- **TweenService**: **0 scripts** currently exist in `Place3`. *(Recommendation: Use `TweenService` in client-side VFX modules to animate `Beam.Width0/Width1`, `Part.CFrame` for projectile travel, or `PointLight.Brightness`—never use `TweenService` to replace particle curves already handled by `Size`/`Transparency` `NumberSequence`s.)*

### `Lighting` & Post-Processing Calibration
All VFX in `Place3` are authored and calibrated against these exact `Lighting` settings:
- `ClockTime = 14.5`, `Brightness = 3`, `ExposureCompensation = 0`, `GlobalShadows = true`, `ShadowSoftness = 0.2`
- `Ambient = (70, 70, 70)`, `OutdoorAmbient = (70, 70, 70)`, `EnvironmentDiffuseScale = 1`, `EnvironmentSpecularScale = 1`
- `Lighting.Bloom` (`BloomEffect`): `Enabled = true`, **`Threshold = 2`**, **`Intensity = 1`**, **`Size = 24`**
- `Lighting.SunRays`: `Enabled = true`, `Intensity = 0.01`, `Spread = 0.1`
- `Lighting.Atmosphere`: `Density = 0.3`, `Offset = 0.25`, `Haze = 0`, `Glare = 0`
- `Lighting.DepthOfField`: `Enabled = false`

### Verified Workspace Texture & Flipbook Swatch Catalog
`Place3` includes 34 named `Decal` swatch Parts directly in `Workspace` for quick texture reuse:

| Swatch Name | Asset ID | Typical Use |
| :--- | :--- | :--- |
| `smoke flipbook` | `rbxassetid://11446801985` | Animated smoke puff |
| `smoke flipbook 2` | `rbxassetid://10034873151` | Animated smoke puff alt |
| `smoke/fog` | `rbxassetid://5872447086` | Soft ambient fog/smoke |
| `fire flipbook` | `rbxassetid://11509655546` | Animated fire |
| `fire flipbook 2` | `rbxassetid://11534281007` | Animated fire alt |
| `fire flipbook 3` | `rbxassetid://12996605668` | Animated fire alt 2 |
| `lighting flipbook` | `rbxassetid://11515478646` | Animated lightning arc |
| `lightning explosion flipbook` | `rbxassetid://12390096354` | Electric burst flipbook |
| `stravant's lightning` | `rbxassetid://10713705343` | Sharp lightning bolt |
| `lightning ring` / `2` / `3` | `7150933366` / `7150932717` / `6900421398` | Electric shockwave rings |
| `cresent` / `cresent 2` | `rbxassetid://8096189152` / `8084911316` | Slash / crescent arcs |
| `glow` / `glow 2` | `rbxassetid://4509687978` / `6673021984` | Soft radial glow cores |
| `flare` | `rbxassetid://14684195806` | Lens/impact flare |
| `burst` / `burst 2` | `rbxassetid://6490035152` / `9573351641` | Radial impact bursts |
| `light ray` / `light rays` / `tiny light ray` | `1053548563` / `1084975295` / `7886908733` | God-rays & glint beams |
| `light ring` | `rbxassetid://8271495905` | Clean expanding shockwave ring |
| `vortex` | `rbxassetid://6700005265` | Portal / swirl vortex |
| `spinny` / `spinny thing` | `rbxassetid://1084969997` / `917189380` | Rotating energy rings |
| `star thing` | `rbxassetid://1084970835` | Star glint |
| `pentagon` / `octagon` | `rbxassetid://8099267640` / `8095997435` | Stylized geometric particles |
| `offcenter circle` / `circle thing` | `rbxassetid://9918912100` / `10847253852` | Impact rings & bubbles |

Most-reused emitter textures inside the categorized Models:
- `rbxassetid://16664715772` (8x — `Water-Aura-01` & water flipbook)
- `rbxassetid://16676455805` (6x — `Fire-Aura-01` fire flipbook)
- `rbxassetid://13818306392` (5x — anime fire flipbook used in `Big-Crack-01`, `Lava-01`, `Fire-*`)
- `rbxassetid://8037777212` (4x — cross-flare streak in `Explosion` & `Projectile`)
- `rbxassetid://11187840108` (4x — fire embers/specks)
- `http://www.roblox.com/asset/?id=275871881` (4x — waterfall mist clouds)
- `rbxassetid://16923007448` (3x — `Slash-Impact-01` flipbook)
- `rbxassetid://1084982817` (3x — solid soft circle core in `Charge-01`, `Portal-01`)

---

## 4. Existing VFX Examples

### Example 1: `Workspace.vfx pack.Explosion` (High-Contrast Void Explosion)
- **Hierarchy**: `Explosion (Part, 0.5³ Transp=1)` → `Hit (Attachment)` → 20 `ParticleEmitter`s + `Impact (Sound, rbxassetid://5540424854, Vol=3)`.
- **Composition (Dual-Layer Contrast Formula)**:
  - **Expanding Ground/Sphere Rings (`2`, `3`, `4`, `5`, `7`, `Wind`, `Wind1`)**: `VelocityPerpendicular`, `Speed = 0..0.08`, `Spread = 360,360`, expanding rapidly from `0` to `30–59` studs over `0.2–1.5s`. Paired in Purple `(172,98,255)` (`LE=1, Bright=5..10`) and Black `(0,0,0)` (`LE=0, Bright=1..6`).
  - **Cross-Flare Core (`Spark` x2)**: `FacingCamera`, `Tex = rbxassetid://8037777212`, `Squash = -1`, `Size: 8.27 -> 33.74 (0.21) -> 0`, `ZOffset = 20`, `Life = 0.7`, `EmitCount = 1`. One rotated `0°`, one rotated `90°` to form a crisp 4-point anime star flash.
  - **Shockwave (`Shockwave`)**: `FacingCamera`, `Tex = rbxassetid://11536435403`, `Life = 0.12..0.17`, `Size: 0 -> 20.49 (±3.72)`, `ZOffset = 5.59`, `EmitCount = 3`.
  - **High-Velocity Shards & Sparks (`Shards` x2, `Specs` x2, `SpecsDark` x3, `Star`, `blue star 1`)**: `VelocityParallel` shards (`Speed = 158..256`, `Drag = 10`, `EmitCount = 35` purple + `35` black) + `blue star 1` (`Speed = 300..700`, `Drag = 25`, `Bright = 15`, flashing white `(255,255,255)` at `t = 0.36` with squash wobble).
- **Triggering**: Every emitter carries `EmitCount` (`1..50`) and `EmitDelay = 0`.

### Example 2: `Workspace.vfx pack.Projectile` (Energy Projectile with Trail)
- **Hierarchy**: `Projectile (Part, 0.5³ Transp=1)` → `Attachment1 (2.59,0,0)`, `Attachment2 (-2.57,0,0)`, `Main (0,0,0)`, `Trail`.
- **Components**:
  - `Trail`: Tapered purple-to-black ribbon (`Lifetime = 0.25`, `Brightness = 4.5`, `FaceCamera = true`).
  - `Main.Smoke` (x2): `Grid8x8` (`Life = 1..2`, `Drag = 10`, `LockedToPart = false`) + `Grid4x4` (`Life = 0.3..0.7`, `Drag = 100`, `Brightness = 100`, `LockedToPart = true`, `Color: White -> Purple -> Black`).
  - `Main.Spark` (x2): Paired `0°` / `90°` cross-flare (`Size = 5`, `Squash = -1`, `ZOffset = 3`, `LockedToPart = true`).

### Example 3: `Workspace.Big.Explosion-01` (Classic Fiery Flipbook Explosion)
- **Hierarchy**: `Explosion-01 (Part)` → `Main (Attachment)` → `Fire1`, `Fire2`, `Fire3`, `SmokeDark1`, `Specks1`.
- **Key Properties**:
  - `Fire1/2/3`: 3 distinct `Grid4x4` `OneShot` fire flipbooks (`11395089850`, `11395090403`, `11395118687`), `Color = (255,125,92)`, `LE = 0`, `Bright = 4.2`, `Size = 10.7 -> 12.67`, `Life = 0.5`, `Speed = 20`, `Drag = 5`, `ZOffset = 1`, holding opaque until `t = 0.70` then fading rapidly to `1.0`.
  - `SmokeDark1`: Black `(0,0,0)` cloud (`10180479311`), `Size: 13.5 -> 27`, `Life = 2..4`, `Speed = 5`, `Drag = 1`, `ZOffset = 0` (sits behind fire).
  - `Specks1`: `VelocityParallel` red-orange embers `(255,35,6)`, `LE = 1`, `Bright = 500`, `Life = 0.8..2.5`, `Speed = 30`, `Drag = 2`.

### Example 4: `Workspace.Big.Tornado-01` (Stacked Vortex Funnel)
- **Hierarchy**: `Tornado-01 (Part)` → `Main (Attachment at 0,-0.6,0)` → `Windspin1..5`, `Impact1`, `Impact2`.
- **Technique**: 5 `VelocityPerpendicular` layers emitting along `Bottom` (`Speed = 17.5`, `Spread = 6,6`, `RotSpeed = 250`, `LockedToPart = true`) whose `Size` grows linearly `0 -> 14` over `Life = 1.0`, naturally forming an inverted cone funnel! Ground base is anchored by `Impact1` and `Impact2` (`Speed = 0`, `Life = 0.3`, `LE = 1`).

### Example 5: `Workspace.Big.Lighting-01` (Sky-to-Ground Lightning Strike)
- **Hierarchy**: `Lighting-01 (Part)` → `Main (0,-0.6,0)` (3 ground impact rings + `Lighting1` `Grid4x4` sparks) + `Lighting (0,9.9,0)` (`Lightning` bolt).
- **Key Properties**: `Lighting.Lightning` uses `Orientation = FacingCameraWorldUp`, `Grid4x4/OneShot` (`rbxassetid://13771290435`), `Color = (43,135,255)`, `Size = 13`, `Life = 0.5`, `Bright = 5`, `EmitCount = 1`. Ground `Impact1..3` use `VelocityPerpendicular` (`Size = 8..20`, `Life = 0.3`).

### Example 6: `Workspace.Beams.Waterfall-01` & `Workspace.Beams.Lava-01`
- **Hierarchy**: `Part` → `Start` (or `Main`) at `(0,0,0)` and `End` at `(0,-6.25,0)` (or `(0,0,6.25)`).
- **Technique**: 3–4 stacked scrolling `Beam`s (`TextureSpeed = 1.5..2`, `FaceCamera = true`, staggered `ZOffset = 0..0.3`) paired with matching mist (`Clouds`) or fire/ember (`Fire1`, `FireSpecs1`) `ParticleEmitter`s placed on **both** `Start`/`Main` and `End` attachments to hide beam endpoints seamlessly.

### Example 7: `Workspace.Anime.Fire-Slash-01` & `Workspace.Anime.Charge-01`
- **`Fire-Slash-01`**: `Main` → `SlashFire1` (`Color = (255,53,17)`, `RotSpeed = 1000`, `Size = 5`) + `SlashFireSpecs1` (`Color = (255,90,30)`, `RotSpeed = 100`, `Size = 6.3`). Both `VelocityPerpendicular`, `Grid4x4/OneShot`, `Life = 0.3`, `Bright = 10`, `LockedToPart = true`, `EmitCount = 5`.
- **`Charge-01`**: `Main` → `Energy1` & `Energy2` (`Grid4x4/OneShot`, `VelocityPerpendicular`, `Size: 3.69 -> 1.13` shrinking inward!, `Bright = 25`, `LE = 1`, `EmitDuration = 0.5`) + `Core1` (`FacingCamera`, `Tex = 1084982817`, `Size = 0.5`, `Bright = 5`, `LockedToPart = true`).

### Example 8: `Workspace.Heads.Flamming-Eyes-01` & `Workspace.Heads.Glowing-Eyes-01`
- **Hierarchy**: R6 `Head` Part (`SpecialMesh`) → `EyeL (-0.12, 0.26..0.41, -0.60)` and `EyeR (0.10, 0.26..0.41, -0.60)`.
- **Technique**: `VelocityPerpendicular`, `EmissionDirection = Front`, `LockedToPart = true`, `Size = 0.40`, `ZOffset = 0.1`, `Bright = 5`, `Speed = 0`. `Flamming-Eyes-01` uses a `Grid4x4` fire flipbook (`14163162698`); `Glowing-Eyes-01` uses a pulsing soft glow (`16956515291`).

### Example 9: `Workspace.Auras.Fire-Aura-01` & `Workspace.Auras.RNG-Aura-01` / `02`
- **Limb Aura (`Fire-Aura-01`, `Water-Aura-01`)**: Full R6 rig with 6 identical `Grid4x4/OneShot` `FacingCamera` emitters parented directly to `Head` (`H`), `Torso` (`T`), `Left Arm` (`LA`), `Right Arm` (`RA`), `Left Leg` (`LL`), `Right Leg` (`RL`). `Size = 1.1`, `Rate = 20`, `Life = 1`, `LE = 0.5`, `LockedToPart = true`, `ZOffset = -2` (Head/Torso) and `-1` (Limbs).
- **RNG Aura (`RNG-Aura-01`)**: `HumanoidRootPart` hosts `Main` at `(0,-3,0)` (3 `VelocityPerpendicular` floor runes/circles) + 10 `BeamAttachment`s driving 2 curved 3D halo `Beam`s (`CurveSize = ±5`, `Segments = 50`, `FaceCamera = false`, `Width = 7.5`) and 4 rising vertical `Beam` pillars (`Width = 2`, `FaceCamera = true`).

---

## 5. VFX Creation Workflow

Follow this step-by-step workflow when authoring a new VFX asset for this project:

1. **Choose the Category & Naming Convention**:
   - Place under the matching category container (or `ReplicatedStorage.VFX.<Category>` once organized for gameplay) using `PascalCase-NN` (e.g., `Ice-Slash-01`, `Dark-Aura-01`).
2. **Build the Anchor Hierarchy**:
   - Create an invisible, non-colliding anchor `Part` (`Size = (1,1,1)`, `Anchored = true`, `CanCollide = false`, `Transparency = 1`).
   - Add named `Attachment`s: `Main` at `(0,0,0)` for standard effects; `Start`/`End` for beams; `Attachment1`/`Attachment2` + `Main` for trails; `EyeL`/`EyeR` for head effects; `HumanoidRootPart` offsets for RNG auras.
3. **Layer the Visuals (3-Layer Minimum for Combat VFX)**:
   - **Core / Flash Layer**: High `Brightness` (`5..25`), `LightEmission = 1`, high `ZOffset` (`1..20`), short `Lifetime` (`0.12..0.5s`).
   - **Silhouette / Contrast Layer**: Pure black `(0,0,0)` or dark tone, `LightEmission = 0`, `LightInfluence = 0`, lower `ZOffset` (`0..0.5`) to frame the bright energy.
   - **Motion / Secondary Layer**: `VelocityParallel` shards/sparks with high `Speed` + high `Drag` (`7..25`), or `Grid4x4` `OneShot` flipbook fire/smoke/lightning.
4. **Configure `LightInfluence`, `Brightness`, and `ZOffset`**:
   - Set `LightInfluence = 0` on stylized layers.
   - Tune `Brightness` relative to `Lighting.Bloom.Threshold = 2` (`1–2` for crisp non-blooming detail, `5–10` for standard anime glow, `15–25` for peak flash).
   - Assign deliberate `ZOffset` values to prevent z-fighting between co-located emitters.
5. **Stamp Standardized Emission Attributes**:
   - Add `EmitCount` (`number`) and `EmitDelay` (`number`) to every burst `ParticleEmitter`.
   - Add `EmitDuration` (`number`) to every timed continuous emitter (e.g., charge-ups, beams).
6. **Reuse Existing Project Textures First**:
   - Check the Workspace Decal swatch catalog and existing Model emitters (Section 3) before introducing new `rbxassetid://` textures. Never invent unverified asset IDs.
7. **Preview & Validate**:
   - Verify silhouettes, bloom intensity, and fade-out timing under `Place3`'s `Lighting` setup (`ClockTime = 14.5`, `Bloom.Threshold = 2`).

---

## 6. VFX Scripting Standards

> **Important**: `Place3` currently contains **0 scripts and 0 remotes**. The standards below are **recommended production Luau conventions** tailored directly to `Place3`'s verified asset structure (`EmitCount`, `EmitDelay`, `EmitDuration`, `Main`/`Start`/`End` attachments, R6 aura rigs).

- **Client-Side Execution Only**: The server should **never** clone, emit, or tween visual-only VFX. The server validates gameplay logic and fires a `RemoteEvent` (or `UnreliableRemoteEvent` for frequent/non-critical hits) with minimal payload (`effectName`, `cframe` or `targetPart`, optional `params`). Each client runs the VFX locally.
- **Template Storage**: Move finalized showcase assets from `Workspace` into `ReplicatedStorage.VFX.<Category>` so clients can clone them immediately without network streaming lag.
- **Initialization on Clone**: Because showcase assets have `Enabled = true`, cloned burst effects must immediately set `emitter.Enabled = false` on all burst `ParticleEmitter`s before parenting to `Workspace` (or store templates with `Enabled = false`).
- **Attribute-Driven Triggering**:
  - If `EmitDuration > 0`: after `EmitDelay`, set `Enabled = true`, wait `EmitDuration`, then set `Enabled = false`.
  - Else if `EmitCount > 0`: after `EmitDelay`, call `emitter:Emit(emitCount)`.
- **Character Attachment**:
  - **World-locked impacts/explosions**: Parent to a `Workspace.VFX` folder at target `CFrame`, `Anchored = true`.
  - **Character-following effects (auras, eyes, slashes)**: Clone `Attachment`s directly into the character's `HumanoidRootPart`, `Head`, or limb `BasePart`s (or weld an unanchored, `Massless = true`, `CanCollide = false` anchor part via `WeldConstraint`).
- **Cleanup & `Debris`**:
  - Compute total cleanup time dynamically: `max(emitDelay + emitDuration + emitter.Lifetime.Max)` across all emitters, plus a small buffer (`+ 0.25s`), then schedule cleanup via `task.delay` or `Debris:AddItem(instance, totalLifetime)`.
  - For continuous effects (auras/projectiles), disable all emitters/beams/trails first, wait `maxLifetime`, then `:Destroy()` so particles fade out naturally instead of popping out of existence.
- **Performance Guardrails**:
  - Avoid `Rate > 200` on sustained emitters; prefer `EmitCount` bursts (`1..50`) with `Grid4x4` flipbooks.
  - Keep `Beam.Segments` at `10..14` for straight beams and `<= 50` only for curved 3D rings.

---

## 7. Visual Design Guidelines

All palettes and recipes below are derived directly from `Place3`'s inspected assets.

### Project Color Palettes (Verified RGB)
- **Void / Arcane Purple**: Core `(172, 98, 255)` / `(209, 116, 255)` + Contrast `(0, 0, 0)` + Flash `(255, 255, 255)`
- **Fire / Magma**: Core `(255, 53, 12)` / `(255, 80, 21)` + Highlight `(255, 125, 92)` / `(255, 149, 0)` + Ember `(206, 57, 15)` + Smoke `(0, 0, 0)`
- **Electric / Water Blue**: Lightning `(43, 135, 255)` / `(0, 132, 255)` + Water `(21, 126, 255)` / `(16, 151, 255)` + Foam `(255, 255, 255)`
- **Portal / Neon Green & ForceField**: Portal `(98, 255, 122)` + RNG Green `(110, 255, 84)` + ForceField `(107, 153, 102)` + Void Core `(0, 0, 0)`
- **Radiant Gold**: `(255, 221, 84)` / `(255, 255, 93)` / `(255, 212, 57)`
- **Crimson / Blood**: `(217, 18, 18)` / `(130, 0, 0)` / `(255, 17, 0)`
- **Wind / Smoke**: `(255, 255, 255)` / `(140, 140, 140)` / `(115, 115, 115)` / `(83, 83, 83)`

### Effect-Type Recipes
- **Explosions** (`vfx pack.Explosion`, `Big.Explosion-01`): Combine rapid-expand `VelocityPerpendicular` rings (`Life = 0.2–1.5s`, fast initial size ramp), `FacingCamera` `Grid4x4` fire/smoke flipbooks (`Drag = 5`), paired `0°/90°` `Squash = -1` cross-flares (`ZOffset = 20`), and high-speed `VelocityParallel` shards (`Speed = 150..250`, `Drag = 10`).
- **Energy Effects** (`Anime.Charge-01`, `Big.Lighting-01`): Use `LightEmission = 1`, `Brightness = 5..25`, `Grid4x4` `OneShot` energy textures, and sharp transparency bell curves (`0:1 -> 0.2..0.5:0 -> 1:1`).
- **Magic / Portal Effects** (`Anime.Portal-01`, `Anime.Portal-Enter-01`, `Anime.ForceField-01`): Stack a `VelocityPerpendicular` black void core (`ZOffset = 0.5`, `LE = 0`) behind a fast-spinning (`RotSpeed = 1000`) glowing outline (`ZOffset = 1`, `LE = 1`) and an inward-shrinking suction ring (`Size: 5.49 -> 2.09`).
- **Slash Effects** (`Anime.Slash-01`, `Slashes-01`, `Fire-Slash-01`, `Slash-Impact-01`): Use `VelocityPerpendicular` + `LockedToPart = true`, very short `Lifetime` (`0.3–0.5s`), extreme `RotSpeed` (`1000–1250`), `Brightness = 5..10`, and optional directional `VelocityParallel` sparks (`Dir = Left/Right`).
- **Impact Effects** (`vfx pack.f`, `Anime.Punch-01..03`, `Blood-Punch-01`, `Big-Crack-01`): Anchor a `VelocityPerpendicular` ground crack/hit ring (`Speed = 0..0.01`, `Life = 0.3–0.75s`) at `Y = -0.6` or hit normal, layered with a `0.15s` camera-facing flash (`Size: 35 -> 0`) and `VelocityParallel` burst shards + gravity-pulled `Grid2x2` rock debris (`Acceleration = (0, -35, 0)`).
- **Aura Effects** (`Auras.Fire-Aura-01`, `RNG-Aura-01..03`): Either wrap all 6 R6 limbs with `LockedToPart = true`, `ZOffset = -1..-2`, `Grid4x4` flipbooks, OR anchor `HumanoidRootPart` floor rings (`Y = -3.0`) + curved 3D `Beam` halos (`CurveSize = ±5`, `Segments = 50`) + rising `Beam` pillars.
- **Charging Effects** (`Anime.Charge-01`): Invert the size curve (`Size: 3.69 -> 1.13`) on `VelocityPerpendicular` `Grid4x4` emitters with `EmitDuration = 0.5` around a locked `FacingCamera` glowing `Core1`.
- **Projectile Effects** (`vfx pack.Projectile`): Pair a tapered `Trail` (`Lifetime = 0.25`, `WidthScale` teardrop) with locked core cross-flares (`Spark` x2), a locked high-drag inner flame/smoke (`Drag = 100`), and an unlocked trailing flipbook smoke (`LockedToPart = false`, `Drag = 10`). *(Recommendation: Add a subtle `TweenService` scale-in on spawn and trigger `vfx pack.Explosion` on impact.)*

---

## 8. Code Examples

> **Note**: Because `Place3` currently has 0 scripts, these are **recommended, ready-to-use Luau modules** written to match `Place3`'s exact `EmitCount` / `EmitDelay` / `EmitDuration` attributes, `Attachment` structure, and R6 aura limb naming.

### 1. Attribute-Driven VFX Runner Module (`ReplicatedStorage.Modules.VFXRunner`)
```luau
--!strict
-- ReplicatedStorage/Modules/VFXRunner (ModuleScript)
-- Plays Place3 VFX templates honoring EmitCount, EmitDelay, and EmitDuration attributes.

local Debris = game:GetService("Debris")

local VFXRunner = {}

local function getVfxContainer(): Folder
	local folder = workspace:FindFirstChild("VFX")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = "VFX"
	created.Parent = workspace
	return created
end

--- Clones a Place3 burst/timed VFX template (Part or Attachment) at `targetCFrame`,
--- triggers all ParticleEmitters via EmitCount/EmitDelay/EmitDuration, and cleans up safely.
function VFXRunner.PlayAt(template: Instance, targetCFrame: CFrame): Instance
	local clone = template:Clone()

	-- Showcase assets have Enabled = true; disable before parenting so burst emitters don't leak.
	for _, desc in clone:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
		end
	end

	if clone:IsA("BasePart") then
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanQuery = false
		clone.CanTouch = false
		clone.Transparency = 1
		clone.CFrame = targetCFrame
		clone.Parent = getVfxContainer()
	elseif clone:IsA("Attachment") then
		local anchor = Instance.new("Part")
		anchor.Name = template.Name .. "_Anchor"
		anchor.Size = Vector3.one
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.CFrame = targetCFrame
		clone.Parent = anchor
		anchor.Parent = getVfxContainer()
		clone = anchor
	end

	local maxCleanupTime = 0.5

	for _, desc in clone:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			local emitCount = (desc:GetAttribute("EmitCount") :: number?) or 0
			local emitDelay = (desc:GetAttribute("EmitDelay") :: number?) or 0
			local emitDuration = (desc:GetAttribute("EmitDuration") :: number?) or 0
			local emitterEnd = emitDelay + emitDuration + desc.Lifetime.Max
			if emitterEnd > maxCleanupTime then
				maxCleanupTime = emitterEnd
			end

			local function trigger()
				if not desc.Parent then
					return
				end
				if emitDuration > 0 then
					desc.Enabled = true
					task.delay(emitDuration, function()
						if desc.Parent then
							desc.Enabled = false
						end
					end)
				elseif emitCount > 0 then
					desc:Emit(emitCount)
				else
					-- Fallback for showcase emitters that lack EmitCount (e.g. Big.Explosion-01)
					desc:Emit(math.max(1, math.round(desc.Rate * 0.25)))
				end
			end

			if emitDelay > 0 then
				task.delay(emitDelay, trigger)
			else
				trigger()
			end
		elseif desc:IsA("Sound") then
			desc:Play()
			if desc.TimeLength > maxCleanupTime then
				maxCleanupTime = desc.TimeLength
			end
		end
	end

	Debris:AddItem(clone, maxCleanupTime + 0.25)
	return clone
end

--- Gracefully stops a continuous effect (Aura, Beam, Projectile) and destroys it after particles expire.
function VFXRunner.StopAndCleanup(effectRoot: Instance)
	local maxLifetime = 0
	for _, desc in effectRoot:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
			if desc.Lifetime.Max > maxLifetime then
				maxLifetime = desc.Lifetime.Max
			end
		elseif desc:IsA("Beam") then
			desc.Enabled = false
		elseif desc:IsA("Trail") then
			desc.Enabled = false
			if desc.Lifetime > maxLifetime then
				maxLifetime = desc.Lifetime
			end
		end
	end
	Debris:AddItem(effectRoot, maxLifetime + 0.25)
end

return VFXRunner
```

### 2. Applying R6 Character Auras (`Fire-Aura-01` / `RNG-Aura-01` Pattern)
```luau
--!strict
-- Clones either a limb-based aura (Fire-Aura-01, Water-Aura-01) or an HRP Beam aura (RNG-Aura-01..03)
-- onto a live R6 character and returns a cleanup function.

local R6_PARTS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }

local function applyAuraToCharacter(auraTemplate: Model, character: Model): () -> ()
	local added: { Instance } = {}
	local attachmentMap: { [Attachment]: Attachment } = {}

	for _, partName in R6_PARTS do
		local srcPart = auraTemplate:FindFirstChild(partName)
		local dstPart = character:FindFirstChild(partName)
		if srcPart and dstPart and dstPart:IsA("BasePart") then
			for _, child in srcPart:GetChildren() do
				-- Clone custom VFX Attachments (skip default rig Motor6D/Weld/Face attachments)
				if child:IsA("ParticleEmitter") then
					local c = child:Clone()
					c.Parent = dstPart
					table.insert(added, c)
				elseif child:IsA("Attachment") and (#child:GetChildren() > 0 or child.Name == "BeamAttachment" or child.Name == "Top" or child.Name == "Bottom" or child.Name == "Left" or child.Name == "Right") then
					local c = child:Clone()
					c.Parent = dstPart
					attachmentMap[child] = c
					table.insert(added, c)
				end
			end
		end
	end

	-- Rebind cloned Beams so Attachment0 / Attachment1 point to the character's cloned Attachments
	for _, inst in added do
		for _, desc in inst:GetDescendants() do
			if desc:IsA("Beam") then
				if desc.Attachment0 and attachmentMap[desc.Attachment0] then
					desc.Attachment0 = attachmentMap[desc.Attachment0]
				end
				if desc.Attachment1 and attachmentMap[desc.Attachment1] then
					desc.Attachment1 = attachmentMap[desc.Attachment1]
				end
			end
		end
	end

	return function()
		for _, inst in added do
			if inst.Parent then
				inst:Destroy()
			end
		end
	end
end
```

---

## 9. Common Mistakes

1. **Leaving `Enabled = true` on Cloned Burst Effects**: All 186 model emitters in `Place3` have `Enabled = true` for gallery preview. Cloning them directly into gameplay without disabling `.Enabled` causes one-shot explosions and hits to loop infinitely.
2. **Broken `Beam` / `Trail` Attachment References on Clone**: When copying `RNG-Aura-01..03` attachments individually onto a player's `HumanoidRootPart`, cloned `Beam.Attachment0`/`Attachment1` still point to the template's attachments unless rebound.
3. **Forgetting `LightInfluence = 0`**: Leaving `LightInfluence` at Roblox's default (`1`) makes stylized anime fire, slashes, and energy look muddy or grey in shadows—contradicting 94.6% of `Place3`'s emitters.
4. **Ignoring `Lighting.Bloom.Threshold = 2`**: Setting `Brightness = 1` on a supposedly glowing core will produce zero bloom; conversely, setting `Brightness = 500` on large opaque smoke blows out the entire screen.
5. **Omitting the Dark Contrast Layer**: Creating a single additive purple/fire emitter without a paired `LightEmission = 0`, `Color = (0,0,0)` layer produces washed-out, flat VFX that clashes with `vfx pack.Explosion` and `Big-Crack-01`.
6. **Wrong `LockedToPart` Setting**: Using `LockedToPart = false` on character eye glows, limb auras, or melee slashes causes particles to lag behind moving characters; using `LockedToPart = true` on projectile smoke prevents it from leaving a trail.
7. **Destroying Effects Immediately Instead of Disabling First**: Calling `:Destroy()` while particles are still alive makes them pop out abruptly. Always disable `.Enabled = false` and wait `max(Lifetime.Max)` before destroying.
8. **Emitting VFX on the Server**: Never run `emitter:Emit()` or `TweenService` VFX loops on the server; replicate a compact trigger event and render on clients.

---

## 10. AI Agent Instructions

When working on VFX for this Roblox project, every AI agent **must**:
1. **Inspect Before Creating**: Check `Workspace` (`vfx pack`, `Big`, `Anime`, `Beams`, `Heads`, `Auras`) and `ReplicatedStorage` (if migrated) before authoring a new effect from scratch.
2. **Reuse Existing Assets & Textures**: Prefer verified `rbxassetid://` IDs from Section 3's swatch catalog and existing emitters over sourcing or guessing new ones. **Never invent or fabricate asset IDs.**
3. **Follow Project Naming & Hierarchy**: Use `PascalCase-NN` for effect containers, `Main`/`Start`/`End`/`Top`/`Bottom`/`Hit`/`EyeL`/`EyeR` for attachments, and `H`/`T`/`LA`/`RA`/`LL`/`RL` for R6 limb auras.
4. **Preserve the Attribute Contract**: Always set `EmitCount`, `EmitDelay`, and (when applicable) `EmitDuration` on burst/timed emitters.
5. **Match the Visual Design Language**: Default to `LightInfluence = 0`, pair additive highlights (`LE = 1`, `Brightness = 5..15`) with dark contrast layers (`LE = 0`, `Color = 0,0,0`), use `Grid4x4` `OneShot` flipbooks, and calibrate glow against `Lighting.Bloom.Threshold = 2`.
6. **Do Not Mutate Showcase Assets Without Permission**: Clone existing templates rather than overwriting or reorganizing original showcase models unless explicitly instructed.
7. **Distinguish Verified Facts from Recommendations**: Clearly mark any newly proposed scripts, remotes, or lights as recommendations until they are implemented and tested in Studio.
8. **Test in Roblox Studio**: Whenever Studio access is available and permitted, visually verify emitter orientation, `ZOffset` sorting, bloom intensity, and cleanup timing before reporting completion.

---

## 11. Specialized Capability: Magic Circle Design & Creation

This specialized extension equips AI agents with a complete sacred-geometry, symbol-construction, and Roblox VFX framework for designing and animating original, production-quality magic circles across fantasy, anime, sci-fi, and cinematic VFX—while remaining 100% compatible with `Place3`'s `Bloom` calibration (`Threshold = 2`), `LightInfluence = 0` convention, and curved-`Beam` / `VelocityPerpendicular` architecture.

### 11.1 Reference-Derived Structural Archetypes

Learned from structural magic-circle references (6 geometric layouts + 8 arcane school archetypes):

| Archetype | Symmetry / Geometry | Structural Signature | Best Use Cases |
| :--- | :--- | :--- | :--- |
| **A. Hexagram Rune Seal** | 6-fold (2 inverted double-line triangles) | Dense outer runic inscription band (`~15%` radius) → inner double ring → 6-pointed star with 6 vertex sigils & open hexagonal core | Evocation, elemental blasts, divine sealing |
| **B. Triadic Node Array** | 3-fold (Equilateral triangle) | Non-circular outer silhouette: 3 large circular vertex medallions (`90°/210°/330°`) linked by wide inscribed triangle channels + 3 radial inner spokes | Tri-elemental fusion, boss lock-on, summoning altars |
| **C. Cardinal Citadel** | 4-fold + 8-fold (2 rotated squares `45°`) | 4 protruding cardinal medallions (`0°/90°/180°/270°`) + 4 diagonal triangular corner fins + central quartered cross-circle | Abjuration barriers, divine awakening halos, fortress seals |
| **D. Satellite Medallion Wheel** | 6-fold radial nodes | Dense calligraphic outer band → 6 circular satellite medallions orbiting 1 large central focal medallion, tied by a hexagram | Eastern/anime sealing arts, ultimate charge circles |
| **E. Broken-Arc Celestial Orrery** | 8-fold + staggered open arcs | **Interrupted outer arcs** at stepped radii connected by radial leader lines + inner sunburst spoke band + central seal | Futuristic, chronomancy, reality-fracture, sci-fi arcane |
| **F. Pentagram Fringe Seal** | 5-fold (Pentagram + pentagon) | 5 vertex rune orbs + central emblem + **disintegrating particle/splatter outer perimeter** breaking the rigid circle edge | Conjuration, dark/demonic summoning, wild magic |
| **G. Eccentric / Asymmetric Seal** | Off-center nested circles | Inner circle shifted off-center inside a crescent-split outer web (Illusion) or jagged `16`-peak sawtooth crown (Divination) | Illusion, divination, time/space distortion |
| **H. Trefoil / Polar Seal** | 3 overlapping rings or 2 opposing poles | 3 overlapping outer shield rings (Abjuration) OR opposing left sunburst & right crescent moon flanking a central star (Enchantment) | Protective wards, celestial/lunar buffs |

### 11.2 Sacred Geometry & Radial Layering Proportions

Every high-detail magic circle should be constructed from **5 to 7 distinct radial zones** (from outside to inside) so it reads clearly at both close-up and battlefield distance:

1. **Outer Perimeter (`95%–100% R`)**: Double concentric ring (thick outer line + thin inner hairline) OR interrupted staggered arcs / particle fringe.
2. **Inscription / Rune Band (`78%–95% R`)**: Evenly spaced radial glyphs, runes, or tick-marks (`12`, `16`, `24`, or `36` angular divisions).
3. **Primary Geometric Frame (`45%–78% R`)**: Main structural polygon(s)—equilateral triangle (`3`), overlapping rotated squares (`4+4`), pentagram (`5`), hexagram (`6`), or sawtooth crown (`16`).
4. **Satellite Vertex Nodes (`55%–100% R`)**: Small circular medallions anchored at polygon vertices (`3`, `4`, `5`, `6`, or `8` nodes) holding elemental or planetary sigils.
5. **Inner Conduit Ring (`28%–45% R`)**: Counter-rotating ring with radial spokes or tick hatches bridging the main polygon to the core.
6. **Focal Core (`0%–28% R`)**: Clean central emblem—either an open breathing center, an 8-point starburst, a quartered cross, or a single bold focal glyph.

### 11.3 Original Rune, Glyph & Alchemical Symbol Grammar

Derived from classical alchemical and planetary symbol charts, build original glyphs by combining **4 modular geometric primitives** (which translate cleanly to both 2D textures and procedural Roblox `Neon` `Part`s/`Beam`s):

- **Elemental Triangle Primitives**:
  - **Fire**: Upward equilateral triangle (`△`)
  - **Water**: Downward equilateral triangle (`▽`)
  - **Air**: Upward triangle + horizontal crossbar
  - **Earth**: Downward triangle + horizontal crossbar (or quartered circle `⊕`)
- **Celestial / Planetary Primitives**:
  - **Sun**: Circle + central dot (`☉`) | **Moon**: Crescent arc (`☽`)
  - **Astral Nodes**: 6-spoke asterisk (`*`), 6-spoke wheel, or circle with 4 radial tick-pegs
- **Compound Glyph Rules (for Original Inscriptions)**:
  - Combine 1 **base body** (circle, vertical stem, triangle, or diamond) + 1 **modifier** (horizontal crossbar, crescent cap, diagonal slash, or double-tick) + optional **terminal dots/loops**.
  - Maintain uniform stroke weight within a band; reserve heavier stroke weight (`1.5x–2.0x`) for primary polygons and central emblems.

### 11.4 Theme & Style Matrix (Calibrated to `Place3` Lighting)

All `ParticleEmitter`s and `Beam`s must use `LightInfluence = 0` and calibrate `Brightness` against `Lighting.Bloom.Threshold = 2`:

| Magic Circle Style | Primary + Secondary RGB | Contrast / Accent | Geometry & Motion Signature |
| :--- | :--- | :--- | :--- |
| **Divine / Celestial** | Gold `(255, 215, 75)` + White `(255, 255, 255)` | Electric Blue `(52, 185, 255)` + Violet `(145, 78, 255)` | Archetypes A/C/D; slow majestic counter-rotation (`0.4–1.2 rad/s`), rising gold motes, `Brightness = 5..8` |
| **Arcane / Evocation** | Cyan `(56, 235, 255)` + Royal Blue `(26, 62, 195)` | White `(255, 255, 255)` | Archetypes A/H; crisp hexagram/trefoil barriers, snappy scale-in (`Quint Out`), `Brightness = 5..9` |
| **Elemental (Fire / Water / Wind / Earth)** | Fire `(255, 80, 21)` / Water `(21, 126, 255)` / Wind `(230, 245, 255)` / Earth `(168, 128, 72)` | Black `(8, 8, 16)` contrast | Archetypes B/A; elemental triangle core (`△`/`▽`), flipbook sparks/mist on outer rim |
| **Dark / Necromancy / Void** | Crimson `(235, 48, 58)` or Void Purple `(172, 98, 255)` | Pure Black `(0, 0, 0)` (`LE = 0`) | Archetypes F/G; pentagram + disintegrating fringe, erratic flicker, jagged inner starburst |
| **Futuristic / Chrono / Reality** | Iridescent White `(245, 250, 255)` + Electric Cyan `(56, 235, 255)` | Ultraviolet `(118, 48, 255)` + Chrome `Reflectance = 0.9` | Archetype E; interrupted staggered arcs, stepped `Quart InOut` rotation ticks, `ForceField`/`Glass` holographic panes |

### 11.5 Roblox VFX Implementation & Animation Architecture

Combine these Roblox-native layers to bring any magic circle to life without relying on nonexistent custom shaders:

1. **Concentric Glowing Rings (`Beam` 3D Rings)**:
   - Use `Place3`'s opposing curved-`Beam` technique (`Attachment0` at `(0,0,-R)`, `Attachment1` at `(0,0,+R)`, `CurveSize0 = ±1.33*R`, `CurveSize1 = ∓1.33*R`, `FaceCamera = false`, `Segments = 36..50`, `Texture = rbxassetid://12781812529`).
   - Animate `radius` and `Width0/Width1` smoothly for crisp expansion and dissolution.
2. **Sacred Polygons & Procedural Runes (`Neon` / `ForceField` `Part`s)**:
   - Construct triangles, rotated squares, pentagrams, hexagrams, and radial tick marks procedurally from thin anchored `Neon` bars (`Size = (edgeLen, 0.12, 0.12)`).
   - Offset layers slightly along the normal axis (`±0.08` to `±0.25` studs) to create true 3D holographic depth and prevent z-fighting.
3. **Counter-Rotation & Staggered Timing**:
   - Never spin all layers at the same speed or direction! Alternate CW/CCW speeds across concentric zones (e.g., outer ring `+0.45 rad/s`, rune band `-0.90 rad/s`, inner polygon `+1.35 rad/s`, core `-0.60 rad/s`).
   - Stagger layer materialization (`outer → polygon → satellite nodes → core`) over `0.4–0.9s` using `Quint Out` easing.
4. **Floating Symbols, Energy Particles & Light Pulses**:
   - Pair the circle with `VelocityPerpendicular` ground glow/seal emitters (`rbxassetid://8271495905`, `Speed = 0.01`, `LightInfluence = 0`), slowly rising geometric motes (`rbxassetid://8099267640` pentagon / `rbxassetid://8095997435` octagon), floating 3D vertex crystals oscillating vertically (`sin(t * 2.5 + idx)`), and a subtle pulsing `PointLight`.
   - Always ground-snap horizontal magic circles via downward `workspace:Raycast` (`hit.Position + Vector3.new(0, 0.15, 0)`).

#### Reusable Procedural Polygon & Ring Helper (Luau)
```luau
--!strict
-- Builds a procedural N-sided Neon polygon (or star when `step > 1`, e.g., N=5, step=2 for Pentagram)
-- centered at `originCF` with radius `R` in the local XZ plane.
local function buildNeonPolygon(
	parent: Instance,
	originCF: CFrame,
	sides: number,
	radius: number,
	step: number,
	thickness: number,
	color: Color3
): { BasePart }
	local bars: { BasePart } = {}
	for i = 0, sides - 1 do
		local a0 = (i / sides) * math.pi * 2
		local a1 = (((i + step) % sides) / sides) * math.pi * 2
		local p0 = Vector3.new(math.cos(a0) * radius, 0, math.sin(a0) * radius)
		local p1 = Vector3.new(math.cos(a1) * radius, 0, math.sin(a1) * radius)
		local mid = (p0 + p1) * 0.5
		local len = (p1 - p0).Magnitude

		local bar = Instance.new("Part")
		bar.Name = string.format("PolyEdge_%d", i + 1)
		bar.Size = Vector3.new(thickness, thickness, len)
		bar.Material = Enum.Material.Neon
		bar.Color = color
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanQuery = false
		bar.CanTouch = false
		bar.CastShadow = false
		bar.CFrame = originCF * CFrame.lookAt(mid, p1)
		bar.Parent = parent
		table.insert(bars, bar)
	end
	return bars
end
```

### 11.6 Image-Based Reference Learning Workflow

Whenever given new magic-circle reference images, follow this 5-step decomposition before authoring:
1. **Identify Symmetry & Silhouette**: Determine fold count (`3`, `4`, `5`, `6`, `8`, `12`) and whether the perimeter is closed, interrupted (broken arcs), fringed (particles), or protruding (satellite medallions/trefoil).
2. **Map Radial Zones**: Break the image into concentric percentage bands (`Outer Ring`, `Rune Band`, `Primary Polygon`, `Satellite Nodes`, `Inner Ring`, `Focal Core`).
3. **Extract Line Weight & Contrast Hierarchy**: Note which elements are thick primary anchors vs. thin secondary hairlines vs. dense texture/inscription bands.
4. **Translate to Roblox Layers**: Assign curved `Beam`s to circles/arcs, procedural `Neon`/`ForceField` bars to polygons/ticks, `VelocityPerpendicular` emitters to organic fringes/glows, and floating 3D medallions to vertex nodes.
5. **Choreograph Motion & Cleanup**: Assign counter-rotating angular velocities, staggered reveal/dissolve curves, synchronized light pulses, and clean `Debris` / connection teardown.

---

## 12. Specialized Capability: Full-Body Character Buff Magic Circle VFX

This specialization extends Section 11 (Magic Circle Design & Creation) for **character-relative, vertical full-body buff effects** where a magic circle acts as a living **scanning and enchantment mechanism** that physically sweeps from toe-to-head (or head-to-toe) through a moving character before applying a persistent buff aura.

### 12.1 7-Stage Vertical Buff Scan Choreography (`~1.8s` Activation → Persistent Buff)

Using R6/R15 `HumanoidRootPart` (`HRP`) as the vertical reference (`Feet ≈ HRP.Y - 3.0`, `Center = HRP.Y`, `Crown ≈ HRP.Y + 3.2`):

| Stage | Timing | Vertical Offset (`HRP.Y`) | Visual & Mechanical Behavior |
| :--- | :--- | :--- | :--- |
| **1. Activation** | `0.00s – 0.25s` | `-3.0` (Feet) | Base ground magic circle blooms smoothly (`Quint Out`) beneath the character's feet (`Beam` ring + `VelocityPerpendicular` ground seal). |
| **2. Formation** | `0.25s – 0.55s` | `-3.0` (Feet) | Counter-rotating inner rings, sacred polygon frame (`buildNeonPolygon`), and rune nodes lock in; subtle upward light pulse begins. |
| **3. Ascension** | `0.55s – 1.35s` | `-3.0 → +3.2` (or reverse) | Primary horizontal scanning ring + holographic rune plane travel smoothly upward through the character's entire body (`Cubic InOut`), accompanied by 4 vertical rising `Beam` pillars (`FaceCamera = true`). |
| **4. Body Scan** | `0.55s – 1.35s` | Synced to scan height | As the ring crosses the body, a synchronized body-scan highlight (`Highlight` with subtle `FillTransparency = 0.68..0.85` & emissive outline) + silhouette-following particles/trails pulse across the character. |
| **5. Full-Body Enhancement** | `1.25s – 1.60s` | `+3.2` (Crown) → Full Body | At the crown, the scanning ring triggers a crisp horizontal expanding shockwave (`Width → 0`, `Radius: 3.5 → 9.0`), a brief `PointLight` peak, and a full-body energy flash. |
| **6. Buff Application** | `1.45s+` | Attached to Character | Handoff to buff-specific persistent VFX: limb emitters (`ZOffset = -1..-2` per `Place3` `Fire-Aura-01`), protective `ForceField` dome (Shield), or speed trails. |
| **7. Completion / Dissolve** | `1.55s – 1.90s` | Ground + Crown | Base and scan rings thin out (`Width → 0`), particles disable cleanly (`Enabled = false`), and scan geometry cleans up via `Debris` without popping. |

### 12.2 Buff-Specific Visual Identity Matrix

Calibrated to `Place3`'s `Lighting.Bloom.Threshold = 2` (`LightInfluence = 0` on all emitters/beams):

| Buff Type | Primary / Secondary RGB | Magic Circle Geometry | Body-Scan & Persistent VFX Signature |
| :--- | :--- | :--- | :--- |
| **Shield Buff** | Cyan `(56, 235, 255)` + Royal Blue `(26, 62, 195)` + Gold `(255, 215, 75)` | Hexagram / Trefoil Abjuration (`6`-fold or `3` overlapping shield rings) | Transparent `ForceField` spherical/ellipsoidal barrier (`Transparency = 0.72`), hexagonal defensive runes, crisp blue-gold scan ring (`Brightness = 5`). |
| **Stamina Buff** | Emerald `(48, 235, 118)` + Gold `(255, 221, 84)` | Concentric pulsating rings + 6-spoke conduit wheel | Energetic upward-flowing particles, rhythmic radial pulse waves (`sin(t * 5)`), revitalizing green-gold light shimmer (`Brightness = 4.5`). |
| **Strength Buff** | Crimson `(235, 42, 42)` + Fiery Orange `(255, 95, 24)` + Black `(8, 8, 16)` | Heavy double-walled Triangle / Cardinal Citadel (`4`-fold) | Dense upward ember/shard burst, powerful high-contrast expanding rings (`Brightness = 7..9`), intense limb aura (`ZOffset = -1..-2`). |
| **Speed Buff** | Electric Cyan `(80, 225, 255)` + Pure White `(255, 255, 255)` + Pale Gold | Streamlined broken-arc rings (Archetype E) with fast spin (`2.5–4.0 rad/s`) | Fast toe-to-head sweep (`0.55s` scan), aerodynamic wind rings (`VelocityPerpendicular`), silhouette-following `Trail` ribbons on arms/legs. |
| **Healing Buff** | Soft Mint `(125, 255, 165)` + White `(255, 255, 255)` + Warm Gold `(255, 232, 130)` | Open lotus/starburst halo + gentle rising rune motes | Slow, soothing scan (`0.95s`), buoyant floating particles (`Acceleration = (0, 3, 0)`), soft radiating waves (`Brightness = 3.5..4.5`, zero harsh bloom). |
| **Defense Buff** | Royal Blue `(32, 92, 235)` + Chrome Silver `(215, 228, 240)` + Gold `(255, 215, 75)` | Heavy 8-fold overlapping-square Citadel (Archetype C) | Grounded metallic-blue reinforcement pulse, steady rotating waist/foot bastion rings, crisp white-blue `Highlight` rim. |

### 12.3 Character Alignment & Readability Rules (Roblox-Specific)

1. **Level-Horizon Tracking**: Update horizontal scanning rings every `RunService.RenderStepped` using `CFrame.new(hrp.Position + Vector3.new(0, scanY, 0))` (position-only tracking, **not** `hrp.CFrame` pitch/roll) so the magic circle stays level and circular even while the character runs, jumps, or turns.
2. **Non-Obstructive Visibility**:
   - Keep horizontal scan rings outside the character's torso radius (`radius = 3.2–4.2` studs) with soft `Transparency` (`0.15–0.45`) so the character silhouette remains 100% readable.
   - Use negative `ZOffset` (`-2` on `Head`/`Torso`, `-1` on limbs) for persistent buff emitters so particles frame the character rather than covering their face.
   - Keep body-scan `Highlight.FillTransparency >= 0.65` and fade it to `1.0` immediately after the scan completes.
3. **Roblox-Native Scan Simulation**: Because Roblox does not expose arbitrary custom surface shaders, achieve the visible body-scan effect cleanly by combining a moving horizontal `Beam` + translucent `ForceField` scan disc, 4 vertical rising `Beam` conduits, a synchronized `Highlight` outline/fill pulse, and upward-drifting rune `ParticleEmitter`s.

### 12.4 Reusable Luau Vertical Buff Scan Pattern
```luau
--!strict
-- Sweeps a character-relative horizontal magic circle from feet (Y - 3.0) to crown (Y + 3.2),
-- pulses a body-scan Highlight, fires a completion shockwave, and cleans up automatically.

local RunService = game:GetService("RunService")

local function playVerticalBuffScan(
	character: Model,
	ringTemplate: Part, -- Place3 opposing curved-Beam ring (RingA/RingB + 2 Beams)
	primaryColor: Color3,
	accentColor: Color3,
	onScanComplete: (() -> ())?
)
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then return end

	local vfxFolder = workspace:FindFirstChild("VFX") or workspace
	local container = Instance.new("Folder")
	container.Name = "BuffScan_" .. character.Name
	container.Parent = vfxFolder

	local colorSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, primaryColor),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, accentColor),
	})

	local function makeRing(name: string): (Part, Attachment, Attachment, { Beam })
		local r = ringTemplate:Clone()
		r.Name = name
		local a = r:FindFirstChild("RingA") :: Attachment
		local b = r:FindFirstChild("RingB") :: Attachment
		local beams: { Beam } = {}
		for _, c in r:GetChildren() do
			if c:IsA("Beam") then
				c.Color = colorSeq
				c.LightInfluence = 0
				c.Enabled = true
				table.insert(beams, c)
			end
		end
		r.Parent = container
		return r, a, b, beams
	end

	local baseRing, baseA, baseB, baseBeams = makeRing("BaseFootCircle")
	local scanRing, scanA, scanB, scanBeams = makeRing("VerticalScanRing")

	local hl = Instance.new("Highlight")
	hl.Name = "BuffBodyScanHighlight"
	hl.FillColor = primaryColor
	hl.OutlineColor = accentColor
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.Parent = character

	local elapsed = 0
	local completeFired = false
	local TOTAL = 1.85

	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		if not hrp.Parent or elapsed >= TOTAL then
			if conn then conn:Disconnect() end
			hl:Destroy()
			container:Destroy()
			return
		end

		local pos = hrp.Position
		local formIn = math.clamp(elapsed / 0.35, 0, 1)
		local fadeOut = math.clamp((elapsed - 1.45) / 0.40, 0, 1)
		local vis = formIn * (1 - fadeOut)

		-- 1. Ground base ring stays locked to feet (HRP.Y - 3.0)
		local baseR = 3.8 * (0.4 + 0.6 * formIn)
		baseRing.CFrame = CFrame.new(pos.X, pos.Y - 3.0, pos.Z) * CFrame.Angles(0, elapsed * 1.4, 0)
		baseA.Position = Vector3.new(0, 0, -baseR)
		baseB.Position = Vector3.new(0, 0, baseR)
		for idx, bm in baseBeams do
			local s = if idx == 1 then -1 else 1
			bm.CurveSize0 = baseR * 1.33 * s
			bm.CurveSize1 = -baseR * 1.33 * s
			bm.Width0 = 0.28 * vis
			bm.Width1 = 0.28 * vis
		end

		-- 2. Vertical scanning ring sweeps from -3.0 (feet) -> +3.2 (crown) over 0.45s..1.35s
		local scanT = math.clamp((elapsed - 0.45) / 0.90, 0, 1)
		local scanEase = if scanT < 0.5 then 4 * scanT ^ 3 else 1 - (-2 * scanT + 2) ^ 3 / 2
		local scanY = -3.0 + 6.2 * scanEase
		local burstExpand = math.clamp((elapsed - 1.35) / 0.45, 0, 1)
		local scanR = 3.2 + burstExpand * 5.2
		local scanVis = math.clamp((elapsed - 0.35) / 0.2, 0, 1) * (1 - burstExpand)

		scanRing.CFrame = CFrame.new(pos.X, pos.Y + scanY, pos.Z) * CFrame.Angles(0, -elapsed * 2.6, 0)
		scanA.Position = Vector3.new(0, 0, -scanR)
		scanB.Position = Vector3.new(0, 0, scanR)
		for idx, bm in scanBeams do
			local s = if idx == 1 then -1 else 1
			bm.CurveSize0 = scanR * 1.33 * s
			bm.CurveSize1 = -scanR * 1.33 * s
			bm.Width0 = 0.42 * scanVis
			bm.Width1 = 0.42 * scanVis
		end

		-- 3. Synchronized Body-Scan Highlight pulse
		local scanBell = math.sin(scanT * math.pi)
		hl.FillTransparency = 1 - 0.28 * scanBell
		hl.OutlineTransparency = 1 - 0.85 * scanBell

		if not completeFired and elapsed >= 1.35 then
			completeFired = true
			if onScanComplete then onScanComplete() end
		end
	end)
end
```
