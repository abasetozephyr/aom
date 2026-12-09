# AOM — Parity Matrix & Implementation Plan

The full project plan, as written before implementation, is in
[docs/PLAN-FULL.md](docs/PLAN-FULL.md): scope, parity inventory, phases,
verification and exclusions. This file is the tracking checklist it produces.

An original single-player RTS for macOS (Godot 4) in the spirit of the classic
mythology RTS games, with the project's own art, presentation and text.
Multiplayer is excluded by project decision. The original soundtrack is excluded
unless a written license is obtained (see README).

`[x]` implemented in code, `[~]` implemented with a documented simplification,
`[ ]` still to do. Nothing here has been run: no Godot editor or macOS export
toolchain is available in the environment this was written in, so every row still
needs a play-test pass on a Mac before it can be called verified.

## Systems checklist

- [x] Core loop: food/wood/gold/favor, pop up to 300, 4 Ages, RPS combat,
      fog/LOS, minimap
- [x] Cultures: Greek, Egyptian, Norse, Atlantean; per-culture favor (prayer,
      monuments, combat, town centers); villagers, Priests/Oracles, hero training
- [x] Gods: 12 major gods, minor-god choice on every age-up, god powers with
      effect and animated visuals
- [~] Units: 7 categories with the original names, heroes, healing, conversion,
      flying myth units. Animation is procedural (bob, stride, attack swing,
      death fall) rather than hand-keyed per unit.
- [x] Ships: arrow/siege/hammer ships, longboat, fishing boat, naval myth units,
      Dock
- [~] Buildings: full functional set (Town Center, House, Granary, Lumber and
      Mining Camps, Temple, Market, Dock, Barracks/Longhouse/Counter Barracks,
      Archery Range, Stable, Siege Workshop, Armory/Fortress/Lighthouse/Mirror
      Tower, Wall, Tower, Monument, Wonder, Sky Passage, Titan Gate,
      Settlement). Per-culture skins are palette variants, not unique models.
- [x] Economy: farms, herding, hunting, fishing, markets with passive trade,
      tribute
- [~] Modes vs AI: Supremacy, Conquest, Deathmatch, Lightning play as
      elimination matches; Nomad, King of the Hill and Sudden Death are listed in
      the data but their special rules are not scripted yet
- [x] Random maps: the full original name list; water maps generate coastline
      and fish, others are land-locked
- [~] Campaigns: Fall of the Trident (32), The Golden Gift (4), New Atlantis
      (12) — every scenario is playable with objectives, timers, starting forces
      and enemy camps generated from mission data; mission-specific scripted set
      pieces are still generic
- [~] Videos/cinematics: mission intro, campaign intro/outro and in-mission
      cinematics as timed subtitle cards. No video files are included.
- [ ] Learn to Play tutorials: interactive lessons are not authored yet; the help
      window documents the controls
- [x] Interface: banners, age/god-power bar, objectives, resource/command/queue
      panels, diamond minimap with Flare/Combat/Resource filters, selection
      box, F1–F11 hotkeys
- [x] Save/load: named slots for skirmish and campaign, QuickSave/QuickLoad
      (F8/F9), campaign autosave after every scenario plus the Continue slot
- [x] Cheats: the original list, typed on the chat line (see `game_data.gd`)
- [~] Scenario editor: brushes for buildings/units/resources, removal, stat
      overrides, map save/load, test play. Triggers record points; cinematic
      authoring is text-only.
- [x] Help, Improvements (F2), live score (F4), postgame summary, player status
- [~] Animation/effects: per-unit procedural sets, readable attacks, deaths,
      building collapse to rubble, god-power visuals
- [~] User content folder: custom maps under `user://maps` in this game's own
      JSON format, not the original's scenario format
- [~] macOS export: Universal 2 preset in `export_presets.cfg`; signing and
      notarization require the owner's certificate

## Phases

0. Playable core: map, camera, selection, economy, combat, ages, god powers,
   AI, HUD, save/load, campaign flow, editor — done in this build
1. Parity tuning: transcribed stat tables, per-culture building sets, full map
   scripts, special victory rules for every mode
2. Campaign depth: mission-specific scripting, set pieces, authored cinematic
   text, tutorial lessons
3. Presentation: audio (original score or licensed), animation polish, unique
   culture models
4. Release: notarized Universal 2 build
