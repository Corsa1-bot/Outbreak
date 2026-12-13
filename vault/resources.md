# Resources

## In this repo
- `tools/ui/`: ui_kit3.py, ui_kit4.py, ui_textures.py (kit art), cut_icons.py, font_atlas.py, font_preview.py, panel_top.py, prep_fx.py.
- `tools/design/`: export_kit.mjs (+ package.json; `npm i` first), vfx_json_to_lua.py, make_fx_alpha.py, render_tool_icons.py.
- `tools/fx/`: sfx.py, music.py, find.py, rbxm_dump.py, sheet.py, weapons_fx.py.
- ⚠️ Copied from Berg Breakers: several have BergBreakers paths hardcoded at the top — repoint to `assets/` before running.
- `assets/`: Outbreak's own art. `assets/ids.md` = every uploaded id (name → rbxassetid). Add every new upload there.

## On this PC (Berg Breakers, reference only — iceberg theme)
- Root `C:\Users\yaq\Documents\BergBreakers\`: UI\ (tex3/tex4 kits, icons3, fx, fonts, loading, screens, ref\uires), ClaudeDesignBuilds\ (every export + tools), FX\, Blender\, Marketing\, Store\, IdeasBoard\.
- Fonts `...\UI\fonts\`: Bungee, LuckiestGuy, FredokaOne, DenkOne, Bangers, Montserrat-Black, Sarpanch, BuilderSans/Extended.
- Berg Breakers id list: `...\UI\ids_v3.txt`.
- VFX Studio library: `C:\Users\yaq\AppData\Local\Roblox\1826704690\InstalledPlugins\135581141962270\21499806555958\Plugin.rbxm`.
- Swing Game Blender anim pipeline: `C:\Users\yaq\Documents\SwingGame Anim\`.

## Reusable Roblox ids (theme-neutral)
- Cut-corner ring slice 30,30,82,82: 95220500595368. Plain panel bg: 96496075433053 (icy tint — likely re-tint/rebuild for Outbreak).
- FX: Sunburst 14900573154, RadialBeams 1598630577, RisingStars Grid8x8 11676151428, flipbooks 11509655546 (Grid8x8 burst), 86996060393929 (Grid8x8 centre). Alpha-safe UI sprites: 528256032 dust ring, 567395887 swirl, 1084963972 nova wave, 7216979807 embers, 867619398 soft glow. 11895782540 black-backed (3D only). Don't use 94298530939634 as a particle.
- Anims: idle 507766388, wave 507770239.
- Ids uploaded under the user's account work in any of their places; group-owned audio/anims need Use permission.

## Claude Design projects (2nd account has some)
- Pocket Dock HUD: claude.ai/design/p/654c603f-90c1-4962-8aa9-78aa1d77baac
- Backdrop kit: claude.ai/design/p/f5dd7987-dab8-4aca-914a-33ce02deb78b
- [Outbreak 3D game asset kit](https://claude.ai/code/artifact/b826507b-7610-4dfe-9039-6b2d80d4600b) — moved from Claude Design 2026-12-13 (old design/p/6cfa3488 is read-only; files under project/, read with the claude-artifacts tools), main account, primitives kit + armoury guns → tools/design/kit_to_parts.mjs
