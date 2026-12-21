# antigravity-vfx

A production-ready **Roblox Studio VFX AI Skill** (`SKILL.md`) and reusable Luau controller library for building stylized anime, fantasy, sci-fi, magic-circle, and full-body character buff visual effects in Roblox Studio.

## What This Skill Covers

- **Project-Calibrated Roblox VFX Architecture**: Standardized `EmitCount` / `EmitDelay` / `EmitDuration` attribute-driven emission, `LightInfluence = 0` workflow, `Lighting.Bloom` (`Threshold = 2`) calibration, and high-contrast dual-layer anime composition.
- **Verified Texture & Flipbook Swatch Catalog**: Tested `rbxassetid://` textures, `Grid4x4` `OneShot` flipbooks, beams, trails, and audio IDs.
- **Magic Circle Design & Creation (Section 11)**: Sacred geometry archetypes (Hexagram, Triadic Node, Cardinal Citadel, Satellite Wheel, Broken-Arc Orrery, Pentagram Fringe, Eccentric/Asymmetric, Trefoil/Polar), 6-zone radial proportions, alchemical & elemental glyph grammar, and procedural `Neon` + curved `Beam` construction.
- **Full-Body Character Buff Magic Circle VFX (Section 12)**: Character-relative horizontal scanning rings (`Head → Toe` and `Toe → Head`), synchronized `Highlight` body-scan pulses, level-horizon tracking, and distinct visual identities for Shield, Stamina, Strength, Speed, Healing, and Defense buffs.

## Repository Structure

```text
antigravity-vfx/
├── SKILL.md                             # Main AI agent skill file (12 sections)
├── README.md                            # Repository overview & usage guide
├── scripts/                             # Play-mode verified Luau VFX controllers
│   ├── VFXRunner.luau                   # Generic attribute-driven burst/timed VFX runner
│   ├── FractureController.luau          # Reality-breaking 6-phase pooled Fracture VFX
│   ├── HeavensExecutionController.luau  # 7.9s 6-stage celestial sword anime ultimate
│   └── ArcaneBuffController.luau        # Head-to-toe full-body arcane buff magic circle
└── docs/                                # Verification & test reports
    ├── VFX_TEST_REPORT.md
    └── HEAVENS_EXECUTION_REPORT.md
```

## Installing as an Agent Skill

Copy or clone this repository into your agent skills directory (for example `~/.agents/skills/antigravity-vfx/` or your project's `.agents/skills/antigravity-vfx/`):

```bash
git clone https://github.com/tatsbytats/antigravity-vfx.git ~/.agents/skills/antigravity-vfx
```

## License

MIT
