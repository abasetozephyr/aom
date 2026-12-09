# Mythology RTS for macOS — full project plan

This is the complete plan as written before implementation, kept in the
repository as the reference scope. The short tracking checklist and parity matrix
live in `PLAN.md`; this document is the specification it tracks.

## Summary

Build, in Godot 4 for macOS, an original single-player game in the spirit of
Age of Mythology (2002) plus The Titans (2003) feature-for-feature: same core
loop, civilizations, gods, units (same names), economy, victory conditions, game
modes, campaign missions and cutscene structure, god powers with their effects and
animations, contextual cursors/icons, attack animations, ships, scenario editor,
cheat codes, save/load with campaign autosave, the full original
interface/hotkey/minimap system, and every smaller original feature in the audit
sections below — with original art, models and writing, and an original
commissioned score (the original soundtrack is copyrighted and cannot be included
for free; see Soundtrack). **Multiplayer is excluded by request.**

**Completeness protocol (why earlier drafts missed items, and the fix):** earlier
drafts summarized with examples ("e.g.") and generic phrases, which hid real gaps
each rescan then found. This plan replaces that method: before Phase 1 coding,
every original subsystem is transcribed into a parity matrix from primary
references (original tech trees for units/buildings/gods/techs, controls and cheats
references for interface/hotkeys, the originals' mode/map/mission lists), with
counts per list (12 major gods, their minor-god chains and god powers; 4 cultures'
full unit/building rosters; all random-map scripts; all 7 game types; 32 + Golden
Gift + 12 campaign scenarios; every cheat code; every editor
condition/effect category). No list is closed with "e.g." in the checklist — an
item counts as included only when its row is implemented and play-tested. The final
release gate requires zero unticked rows.

**Engine: Godot 4** (MIT-licensed, no royalties; exports a native Universal 2 Mac
`.app`/`.dmg` for Apple Silicon + Intel with built-in signing/notarization
support). Unreal was rejected: 5% royalty over $1M, heavy editor/packaging on
Mac, photoreal tooling wasted on a stylized isometric RTS. All content is
data-driven (units, techs, gods, powers, maps, cheats) so parity is measurable.

## Parity inventory — everything from the originals (except multiplayer)

### Core RTS loop

- 4 resources: food, wood, gold, favor (no stone). Food via hunting, berries,
  livestock, farms, fishing; wood via trees; gold via mines and trade routes;
  market exchange of food/wood/gold (favor excluded) with buy/sell rates that
  shift with transaction size.
- Population 1–300 via Houses (+10) and Town Centers (+15); settlements claimable
  from Classical Age for extra Town Centers/population.
- 4 Ages: Archaic → Classical → Heroic → Mythic, gated by prerequisite buildings
  and resource costs.
- Rock-paper-scissors combat (infantry > cavalry > archers > infantry;
  arrow/siege/hammer ships likewise), siege exempt but cavalry-vulnerable, heroes
  > myth units > humans.
- Unit management: left-click select, drag-box multi-select, **double-click selects
  all visible units of that type**, **Alt+right-click garrisons**, formations,
  stances (aggressive/defensive/stand ground), **attack-move** (units engage
  enemies en route per stance), repair, delete, rally points, gather/build queues
  including **Shift-queueing of villager tasks and multiple building/farm
  placements**, Town Bell (button on the Town Center panel), flares/signals, pause,
  game speed, resign/surrender confirmation, fog of war + line of sight
  (explored-but-unseen areas show terrain without units), minimap, neutral animals
  and huntables (predators such as boars/wolves retaliate when hunted/attacked).
- Finite resources that actually deplete: trees fall and stumps remain, gold
  mines/berries/livestock exhaust, huntables give food and wander, herdables
  (sheep/goats/chickens) are harvested at Town Centers/farms, forest regrows only
  via Gaia powers/setups.
- Resource drop-off buildings as in the original (Town Center and the
  civilization's Granary/Lumber Camp/Mining Camp equivalents by original name),
  with the original economic upgrade lines researched at the Town Center/drop sites.

### Save / load / autosave (explicit — skirmish AND campaign)

- **Manual save/load everywhere:** Save and Load entries in the in-game menu and
  main menu, in both skirmish and campaign. Multiple named slots (user names each
  save; timestamp, map/mode, civilization/god, difficulty, and elapsed game time
  shown in the load list), overwrite confirmation, delete-save, and Load offers
  manual saves plus the autosave.
- **Full game state saved:** every unit (type by original name, owner, position,
  HP, task/queue, upgrades, hero/relic/Priest-empower state), every building
  (construction progress, queues, rally points, garrisoned units, damage/rubble
  state), all players' resources/population/favor, current Age and chosen
  major/minor gods, god powers used or on cooldown (Atlantean reusables,
  including their favor-cost state), research in progress,
  diplomacy/teams/colors/handicaps, tribute history, fog-of-war/explored state,
  map seed and random streams, AI difficulty/personality/state, objectives/hint
  state and scenario trigger/cinematic state, Titan Gate progress, trade-route
  state, elapsed time, game speed, statistics counters, and victory-countdown
  timers (Wonder/King of the Hill/Sudden Death). Loading restores the match so
  play continues identically. Saves are written atomically (temp file + rename);
  corrupt/version-mismatched saves are detected and reported, not silently loaded.
- **Campaign autosave (mandatory):** after each campaign scenario completion,
  progress autosaves automatically (scenario complete, next unlocked,
  difficulty/best completion recorded — for Fall of the Trident, The Golden Gift,
  and New Atlantis independently; finishing the last scenario autosaves the
  campaign as complete). A scenario-start checkpoint autosave means defeat/quit
  never loses progress. Campaign mid-mission saves use the same full-state format
  and remember their campaign + scenario. A **Continue** entry on the main menu
  resumes the latest autosave. Autosave is on by default with an Options toggle.
  Saves live in the Mac app's user-data folder (`user://`) with a versioned format.
- **Skirmish saves** use the same format created from the skirmish setup (map
  script, size, pop limit, starting resources/age, speed, player slots with
  name/civ/god chosen or Random, color, team, difficulty, personality,
  handicap), resumable any number of times (loading does not consume the save).
- **QuickSave/QuickLoad:** F8/F9 quicksave and quickload a dedicated slot, as in
  the original, in both modes.

### Civilizations and gods

- Base game: Greek, Egyptian, Norse — 3 major gods each (9 total, chosen before
  the game), minor god chosen at each age-up; each god grants a unique technology,
  a myth unit, and a one-time god power with its original effect. The 12 major
  gods, every minor-god branch, and every god power are transcribed row-by-row
  into the parity matrix from the originals' god lists — no god, branch, or power
  is left to "etc."
- Culture-specific favor: Greek villagers pray at Temples; Egyptian monuments
  (including monument-researched technologies that unlock bonus myth units at the
  Temple, as in the original); Norse combat/hunting and hero presence.
  Culture-specific civilians (villagers, laborers, gatherers + dwarfs, fishing
  boats).
- The Titans: Atlanteans with major gods Kronos, Oranos, Gaia; Citizens with no
  drop-off point (auto-deposit, expensive/slow to train), Town Centers buildable
  anytime, favor from controlled Town Centers; Oracles (expanding LOS when
  stationary, relic pickup when researched); most human units convertible to heroes
  retaining their strengths/weaknesses; **lesser (minor-god) powers reusable for a
  favor cost** and major-god powers one-time, as in the original (e.g. Kronos
  building-shifting, Oranos Sky Passages, Gaia Lush/Forest); auto-queue; Titan
  Gate + "Secrets of the Titans" research, one Titan per player, gate destroyed =
  no retry.
- Full tech trees and upgrade lines for all four cultures, including Titans
  additions (Beast Slayer, Hands of the Pharaoh, Axe of Muspell, Heroic Fleet) and
  Greek unique units' anti-myth bonuses.

### Units — same names as the original, all seven categories, all four cultures

**Every unit keeps its original name and spelling.** The complete roster for each
culture — transcribed from the originals' tech trees into the parity matrix,
including unique units (Greek Toxotes, Hypaspist, Gastraphetes, Helepolis, Hetairos,
Prodromos; Egyptian Axeman, Spearman, Slinger, Chariot Archer, Camelry, War
Elephant, Petrobollos, Siege Tower; Norse Throwing Axeman, Ulfsark, Raiding
Cavalry, Jarl, Longboat; Atlantean Murmillo, Arcus, Turma, Kataskopos,
Cheiroballistra, Oracle) — is implemented category by category: infantry, archers,
cavalry, siege, naval, heroes, myth units for every god (land, naval — Man O' War,
Servant, Nereid — and flying — Caladria, Stymphalian birds), Atlantean myth units
(Automaton, Argus, Behemoth, Promethean, Lampades, Dryads via Hesperides, etc.),
and Titans. Caravans/trade routes (allied and neutral markets, gold scaling by
distance) and Dock ship upgrades included. Unit upgrades throughout.

- **Hero systems (explicit):** heroes regenerate health over time, collect relics
  and deposit them at Temples for their original bonuses, and have original special
  abilities as command-panel ability buttons with cooldown indicators (Greek hero
  abilities, Hersir, Pharaoh empower stance toggle). Egyptian Priests empower and
  convert myth units. Healers (Valkyrie, Caladria, Servant for naval/coastal
  units, campaign healers) heal friendly units. Campaign-only hero abilities
  (Arkantos' god-gifted powers — including multi-charge campaign grants — Chiron,
  Amanra) work as scripted. Atlantean hero conversion retains each unit's class
  strengths/weaknesses.
- **Signature myth-unit mechanics (explicit):** Phoenix rebirth from its egg; Roc
  unit transport across land/water; Hydra head growth with veterancy; Fenris Wolf
  pack-strength scaling; Automaton self-repair; Promethean splitting; Behemoth
  regeneration; Lampades chaos, Satyr spears, Gigantes shockwaves, Nereid water
  attacks, Man O' War chain-lightning — each implemented with its original effect,
  verified per unit against original unit data.

### Ships (naval, explicitly included)

All three naval classes per culture (arrow ships, siege ships, hammer ships) plus
fishing boats and naval myth units (Man O' War, Servant, Nereid): dock production
and Dock ship upgrades, shore/deep-water placement, ship-vs-ship
rock-paper-scissors, siege ships vs coastal buildings, wakes and shore foam,
cannon/ballista/arrow projectiles, sinking animations, Heroic Fleet anti-myth
bonus.

### Buildings — civilization-specific names and support buildings

Original building sets per culture by original name (full list transcribed into the
parity matrix from original building references, not summarized): Town Center,
House, Temple, Market, Dock, Farm, Granary, Lumber Camp, Mining Camp, Wall,
Tower/Watch Tower, Wonder (setup-gated), and per-culture military/support
buildings — Barracks, Archery Range, Stable, Siege Workshop, Counter Barracks
(Atlantean), Longhouse (Norse), Armory (Greek attack/armor techs), Fortress
(Norse), Lighthouse (Egyptian support building), Mirror Tower (Atlantean support
building), Monument (Egyptian), Sky Passage (Atlantean), Titan Gate (Atlanteans) —
with each support building's original research/aura/LOS effect.

- Construction queues, rally points, Town Bell button on the Town Center, building
  HP/repair, garrison/arrow fire where the original has it. Buildings are placeable
  as in the original (no adjacency rule except farms at Town Centers), elevation
  affects line of sight and ranged advantage, and destroyed buildings leave rubble
  footprints that block movement until cleared/rebuilt.
- Visual age progression: Town Center and key buildings visually upgrade as the
  player advances Ages, as in the original.

### Animation, effects, and god powers (explicit quality targets)

- **Per-unit animation sets:** idle, walk/run, attack, death, gather
  (chop/mine/hunt/fish/farm), repair, build, and special-ability animations for
  every unit category and civ; ships sail/turn/fire/sink; dynamic unit/building
  shadows.
- **Attack animation quality:** readable wind-up/strike/recovery swings for melee,
  draw/release for archers, cavalry charge lances, siege recoil and projectile
  arcs (arrows, ballista bolts, cannonballs, boulders, acid, spears), hit-flinch
  reactions, stylized gore puffs at the original's level, units knocked flying on
  death by heavy units (Minotaur gore, Cyclops throws), projectiles with
  shadows/trails, building destruction (collapse, fire, rubble footprint).
- **Myth-unit signatures:** Hydra head strikes, Nemean Lion pounce,
  Colossus/Behemoth stomps, Promethean splitting, Automaton self-repair sparks,
  Fenris Wolf pack growth, Phoenix egg/rebirth, Roc pickup/carry/drop.
- **Every god power fully reproduced with effect + animation + sound:** Meteor
  (fire trails, explosions, craters, burning), Earthquake (ground cracks, shaking,
  collapse), Tornado (whirling debris), Lightning Storm (bolt strikes), Frost
  (freeze/ice tint), summons (Great Box/Nemean Lion-style), Pestilence rat
  swarms, Bronze, Underworld Passage/Serpent/Sky Passages portals, Gaia
  Forest/Lush growth, Kronos time-shift, Ancestors, Fimbulwinter, Restoration,
  Walking Woods/Berry Bushes, Chicken Meteor, and all remaining powers for all 12
  major gods (9 base + 3 Atlantean) — each with targeting reticle, cast
  animation/sound, area effect, and aftermath terrain/debris state, verified
  against the originals' god-power list row by row.
- **Ambient effects:** water animation and shoreline foam, fire braziers/torches
  with flicker, dust when armies move, ambient nature audio
  (birds/water/wind) mixed under music, bright original-style daytime lighting,
  minimap icons for units/animals.

### Interface, cursors, minimap, and hotkeys (full original layout)

Reproduced screen layout and behaviors:

- **Top-left:** group banners (right-click banner to create group, Shift+right-click
  to add units, left-click to select group — plus Ctrl+1–9 assign, 1–9 select,
  Shift+1–9 add-to-selection).
- **Top-center:** Age Advancement bar with progress, game-time display (toggleable,
  F11), and the god-power display (locked/unused/used states with tooltips).
- **Top banners:** Objective banner (opens objectives), Hero banner (find next
  hero), Idle Villager banner (cycle idle civilians), Idle Military finder.
- **Top-right menu group:** Civilization Chart (tech-tree viewer), Player Status
  (live score/status of all players), Tribute (send food/wood/gold amounts to
  allied players), Chat (Enter; also the cheat entry point and voice-taunt trigger),
  In-Game Menu.
- **Bottom:** Resource Panel (food, wood, gold, population/limit, favor, in the
  original order), Command Panel (contextual per selection, including hero ability
  buttons with cooldowns and attack-move), Stats panel (selected unit/building
  information), Production Queue / Selected Units panel, and the diamond minimap
  (bottom-right) with view rectangle, right-click to move, and its five
  surrounding buttons: **Flare, Town Center center, Combat Filter, Resource
  Filter, Default Filter**.
- **Hotkeys (original defaults, remappable in Options):** Home (cycle event
  notifications), `.` idle villagers, `,` idle military, `/` heroes, Space (center
  on selection), H (select Town Center), F1 help, F2 improvements window, F3
  objectives, F4 score, F5 chat, F6 tribute, F7 diplomacy, F8 QuickSave,
  F9 QuickLoad, F10 in-game menu, F11 game time, Delete, Pause, Enter (chat),
  Ctrl+F12 screenshot (timestamped PNG to the user's Pictures folder). Camera:
  fixed isometric orientation (no free rotation in gameplay, as the original),
  edge/scroll/arrow pan and zoom.
- **Contextual cursors/icons:** default arrow; attack (sword) over enemies with
  attack command; move cursor; gather over trees/gold/animals/berries/fishing;
  repair (hammer) over damaged friendlies; heal/relic cursors for
  heroes/Priests/Oracles; hand over selectable units and UI buttons with
  hover/pressed/disabled states; god-power targeting reticle with red area
  preview; green/red build-placement ghosts. Selection circles (green own / red
  enemy / player colors), health bars, target markers, hover name tooltips.

### Victory conditions and game modes (single-player skirmish)

- Victory: conquest (destroy/eliminate all opponents), Wonder countdown,
  controlling all Town Centers/settlements countdown (Titanomachia-style maps),
  Sudden Death (lose if Town Center destroyed and not rebuilt in time), King of
  the Hill (hold the central monument), Nomad start (one civilian, no Town
  Center, start at a settlement).
- Modes, all playable vs AI in skirmish: Supremacy (standard random-map),
  Conquest, Deathmatch (high starting resources), Lightning (2× speed), Nomad,
  King of the Hill, Sudden Death — all seven original types.
- Random maps: the full original random-map script list (base game + Titans,
  including the Titans' added map types), transcribed by name into the parity
  matrix from original references, each with size, elevation, water, resource
  placement, and starting-position rules, a setup-screen map preview/description,
  and support for loading additional user random-map scripts in this game's own
  format from the user content folder.

### Campaign (highest focus — same as the original, nothing missed)

Recreated **mission-for-mission**: for each of the 44 campaign scenarios plus the
Golden Gift, a per-mission spec sheet is built and verified — original map
layout/terrain, starting forces and resources, player civilization/god, objectives
in exact original terms, hints, enemy kingdoms/AI scripts and attack waves,
scripted events, neutral units/animals, relics, economy setup, victory/defeat
conditions, and balance equivalent to the original difficulty (base difficulties
Easy/Moderate/Hard, as in the original releases).

- **Fall of the Trident (32 scenarios):** Omens → Consequences → Scratching the
  Surface → A Fine Plan → Just Enough Rope → I Hope This Works → More Bandits →
  Bad News → Revelation → Strangers → The Lost Relic → Light Sleeper → Tug of War →
  "Isis, Hear My Plea" → Let's Go → Good Advice → The Jackal's Stronghold →
  A Long Way From Home → Watch That First Step → Where They Belong → Old Friends →
  North → The Dwarven Forge → Not From Around Here → Welcoming Committee → Union →
  The Well of Urd → Beneath the Surface → Unlikely Heroes → All is Not Lost →
  Welcome Back → A Place in My Dreams. Greek, Egyptian, and Norse acts across
  Greece, Egypt, and the Norselands, ending at Atlantis, followed by the recreated
  end-credits sequence.
- **The Golden Gift:** the downloadable Brokk-and-Eitri mini-campaign, included in
  full.
- **The Titans campaign / New Atlantis (12 scenarios):** A Lost People → Atlantis
  Reborn → Greetings from Greece → Odin's Tower → The Ancient Relics → Mount
  Olympus → Betrayal at Sikyos → Cerberus → Rampage → Making Amends → Atlantis
  Betrayed → War of the Titans.
- Campaign progression autosaves after every scenario (see Save/Load); scenario-select
  screen shows per-scenario completion checkmarks grouped by campaign/act;
  difficulty choice and hints saved locally, as in the original. Restart Scenario
  (same seed/setup) available from the in-game menu and defeat screen.
- **Scenario videos, included:** a recreated opening title movie before the first
  main menu (skippable), full-screen cutscene videos for campaign intros/outros and
  act transitions (original animation/rendering matching the originals' story beats,
  shots, and narration content in newly written/recorded form, subtitled with a
  subtitles on/off option, skippable), plus **in-mission cinematics** — scripted
  camera moves, letterbox, unit/dialogue control lock, and timed sequences
  triggered by scenario events, exactly where the original uses them. The scenario
  editor exposes the same cinematic tools.
- **Learn to Play:** interactive tutorial scenarios teaching economy, aging up, god
  powers, and combat.
- **Skirmish:** vs AI on random or custom maps — player count, teams/alliances,
  diplomacy changes, tribute to allies, AI difficulty levels for every opponent, AI
  personalities (the original base-game and Titans personality sets, transcribed by
  name into the parity matrix, including the Titans' added personalities), starting
  ages/resources toggles matching the original setup screen.
- Scenario/campaign browsing and launching for custom content.

### Cheat codes (mandatory — full original set)

Activated exactly as the original: press **Enter** during gameplay, type the code,
press **Enter**. All of the following are implemented with their original effects,
including the joke/easter-egg spawns, and usable in skirmish and campaign:

`ATM OF EREBUS` (+1000 gold) · `JUNK FOOD NIGHT` (+1000 food) ·
`TROJAN HORSE FOR SALE` (+1000 wood) · `MOUNT OLYMPUS` (full favor) ·
`LAY OF THE LAND` (reveal map) · `UNCERTAINTY AND DOUBT` (hide map) ·
`IN DARKEST NIGHT` (nighttime) · `RED TIDE` (red water) ·
`SET ASCENDANT` (animals on minimap) · `CHANNEL SURFING` (skip to next
campaign scenario) · `THRILL OF VICTORY` (instant scenario win) ·
`DIVINE INTERVENTION` (reuse a spent god power) · `WRATH OF THE GODS`
(Lightning Storm, Earthquake, Meteor, Tornado) · `PANDORAS BOX` (random god
powers) · `BAWK BAWK BOOM` (chicken-meteor power) · `FEAR THE FORAGE` (walking
berry bushes power) · `GOATUNHEIM` (turn all units into goats) ·
`ISIS HEAR MY PLEA` (campaign heroes) · `O CANADA` (laser bear) ·
`TINES OF POWER` (forkboy) · `WUV WOO` (flying purple hippo) ·
`I WANT TEH MONKEYS!!!1!` (monkeys galore) · `CONSIDER THE INTERNET` (slow all
units) · `LETS GO! NOW!` (faster game speed; two spaces between `GO!` and
`NOW!`) · `L33T SUPA H4X0R` (faster building) · `MR.MONDAY` (AI handicap) ·
`ENGINEERED GRAIN` (more food from animals). Any Titans-era additions found in
the original data during implementation are added to the same list, not
substituted for these.

- Cheat use is recorded in the save file's metadata flag (as the original marks
  cheated games) so campaign autosave progression remains stable; loading a
  cheated save still plays normally.

### Scenario editor

Full editor parity, including the editor **toolset** as in the original:
selection/eyecandy/objects tools; terrain brushes — raise/lower elevation,
flatten, paint terrain type, paint/shallow/deepen water — with adjustable brush
sizes; unit/building/nature placement by category (units, buildings, nature —
trees/rocks/gold/berries/animals/relics/settlements, eyecandy —
statues/ruins/pillars/fire/effects, naval objects) with **facing rotation and
stacking/overlap support**; erase and copy/paste selection; player/alliance
configuration with per-player difficulty/economy settings; per-unit stat overrides;
**trigger system with the original condition/effect categories**
(timer/breach/unit/objective conditions, repeating/looped triggers;
create/destroy/convert units, modify HP/attack/speed, tribute resources, change
diplomacy, set objectives, send messages/dialog sounds, grant god powers, camera
cinematics, play sounds/music, win/lose), cinematics (camera control,
letterboxing, timed sequences — the same system used by the campaign), map
information/objectives text, random-map seed setting for test generation,
test-play with quick restore, save/load of custom scenarios (files, distinct from
game saves), and custom campaigns built from multiple scenarios with their own
progression autosave.

### Other original features (explicitly included — audit additions)

- **Skirmish setup screen parity:** player name, civilization (or Random), major
  god choice with description/bonus preview and tech-tree viewer before starting,
  player color, team number, AI difficulty per opponent, AI personality, handicap,
  map name/size with preview, population limit, starting resources
  (Low/Medium/High), starting age where the original allows it, game speed, and
  revealed-map/explored toggles — matching the original setup options.
- **Diplomacy + tribute:** diplomacy screen (ally/enemy/neutral stances, mid-game
  changes in skirmish/scenarios) and **tribute** (send food/wood/gold to allied
  players from the Tribute menu, tracked in stats).
- **Objective/hint panel:** objectives banner/screen (primary objectives with
  completion state), Hint button with original-style hint text, and campaign
  briefing text before each scenario.
- **Improvements window + live score + postgame summary:** F2 improvements list
  (researched technologies with descriptions), Player Status/score screen during
  play (F4), and end-of-match statistics per player — units trained/killed/lost,
  buildings razed, resources gathered/sent (incl. tribute), favor/myth usage, game
  time, victory reason.
- **Alerts and feedback:** "Your town is under attack" messenger entries and
  minimap pings, Home-key event cycling, Town Bell ring effect,
  god-power-ready and age-researched notifications, unit acknowledgment voices
  and chat-triggered voice taunts (newly recorded per-culture grunts/acks in the
  original's style, no copied voice acting), ambient nature audio,
  selection/destroyed/building-complete sounds.
- **Help/encyclopedia:** in-game help (F1) with entries for every unit, building,
  god, technology, and god power (original-style descriptions rewritten),
  Civilization Chart tech viewer, hotkey reference (remappable), and how-to-play
  pages tied to Learn to Play.
- **Relics:** randomly placed relics with original bonus variety, relic guardians
  where maps/scripts place them, hero/Priest/Oracle pickup and Temple deposit flow.
- **User content:** custom scenarios, campaigns, and random-map scripts placed in
  the game's user content folder (Documents) appear in the scenario/map browsers,
  as in the original's user scenario support; data-driven design
  (units/techs/maps as data files) doubles as the mod surface.
- **Options/menu completion:** main menu (Single Player, Learn to Play, Scenario
  Editor, Load/Continue, Help, Options, Credits with full credits roll), opening
  title movie (skippable), player profile name saved locally,
  resolution/fullscreen/windowed modes, mouse scroll speed, keyboard hotkeys,
  music/sound/voice volumes, subtitles toggle, difficulty defaults, autosave
  on/off, screenshot capture.
- **Random god/civilization rolls, resign confirmation, victory/defeat banners,
  Restart Scenario, and campaign continue-save** all behave as in the original.

### Soundtrack (checked — original is NOT free to include)

The original score (Stephen Rippy & Kevin McMullan, commercially released on CD by
Sumthing Else in 2002) is copyrighted work owned via the publisher/rights holders
(Microsoft/Xbox Game Studios side). Being free to *listen to* on YouTube grants no
right to download, copy, or ship it in a game, and ripping/embedding YouTube audio
would breach YouTube's terms, break offline play, and still leave the game
infringing. Therefore:

- **Default (what ships):** an original commissioned score in the same
  orchestral-adventure style (menus, Greek/Egyptian/Norse/Atlantean cues,
  campaign and battle loops), with newly recorded sound effects, unit voices, and
  ambient nature audio — no copied original melodies or voice acting.
- **Only lawful path to the original tracks:** a written license from the rights
  holders (Microsoft/Xbox and the composers' publisher/label) covering
  synchronization/distribution in this game, at whatever fee/terms they set (price
  and willingness unknown — it is not free and not guaranteed). The music system is
  built track-for-track so that *if* such a license is obtained before Phase 4,
  licensed original tracks can replace the commissioned cues without code changes;
  if not obtained, the commissioned score ships. No YouTube ripping, no "free
  download" soundtrack sites.

### Presentation, UI, and Mac specifics

- Isometric 3D presentation at the original's fixed camera angle with dynamic
  shadows, original low-poly models/animations/terrain/effects, original score per
  above; cutscene videos rendered from the same original assets.
- Original-style UI flow: main menu (Single Player, Learn to Play, Scenario Editor,
  Load/Continue, Help/Tech Tree, Options, Credits), in-game top banners/menu group
  and bottom panels per Interface section, age-up god-selection dialog,
  diplomacy/tribute/objectives/score/improvements screens, minimap with filters,
  messenger/log text (cheat confirmations appear here as in the original).
- Options: resolution/fullscreen (windowed + borderless), mouse/keyboard/trackpad
  controls, remappable hotkeys, scroll speed, audio volumes, subtitles toggle,
  difficulty defaults, autosave toggle.
- macOS: Universal 2 `.app` + `.dmg`, Retina scaling, ad-hoc signed dev builds
  without a paid account, notarized Gatekeeper-clean release with a paid Apple
  Developer ID, macOS 13+, works on Apple Silicon and Intel.

## Implementation phases

**Phase 0 — Completeness matrix + engine skeleton + Greek prototype.** First
deliverable is the parity matrix itself: every list above transcribed from
original references with counts, as the tracking checklist for all later phases.
Then: Godot 4 project, data-driven definitions using original names, isometric
map/camera (fixed angle, pan/zoom), the full interface skeleton (top
banners/menu group, bottom resource/command/stats/queue panels, diamond minimap
with Flare/TC Combat/Resource/Default filters, group banners), contextual cursors,
double-click select, Alt-garrison, attack-move, Shift-queued tasks, fog/minimap,
messenger log, Greek Archaic→Classical, villagers gathering food/wood/gold (finite
resources, Town Center drop), basic combat with per-unit attack/idle/walk/death
animations and placeholder music hooks, enemy AI, Supremacy win condition, live
score screen and postgame summary, manual + quicksave skirmish saves,
Improvements-window shell. Exported as a Mac `.app` from day one. Exit: one full
match playable end to end, savable mid-match and resumable identically, stats shown
at the end, parity matrix populated with zero "to be researched later" rows for
Phase 0–1 scope.

**Phase 1 — Base-game systems parity.** All 3 base cultures with their full
original building sets, full original unit rosters incl. unique units (transcribed,
not sampled), 9 major gods with every minor-god branch and god power, favor
mechanics (incl. Egyptian monument techs), all 4 ages with building visual
progression, full tech trees, heroes (regeneration, abilities, Pharaoh
empower)/relics/Priest conversion/healers, Roc transport and Phoenix rebirth and
other signature myth mechanics, naval/trade/fishing (all ships, Dock upgrades,
neutral/allied caravan markets), walls/towers/Wonder, settlements, all unit
categories with full animation sets, every base god power with effects, AI
difficulties + personalities (original sets, transcribed by name), the full
original random-map script list with setup previews, full skirmish setup screen
(name/civ/god/color/team/handicap/pop limit/resources/speed), diplomacy +
tribute screens, objective/hint panel, all seven game types, default hotkey map
(remappable) incl. F1–F11 functions and screenshot capture, Learn to Play
tutorials, help/encyclopedia + Civilization Chart, unit acknowledgment
voices/taunts and ambient audio, the full cheat-code set (mandatory, lands here),
commissioned-score tracks, complete skirmish save/load (all state; named slots,
quicksave, overwrite/delete, atomic writes), and user-content folder scanning.
Exit: complete base-game skirmish matches for every culture/god combination, each
savable and resumable mid-match, with every Phase 1 parity-matrix row ticked.

**Phase 2 — Campaign + editor (the focus phase).** Opening title movie, Fall of
the Trident (32 scenarios) and The Golden Gift, recreated mission-for-mission from
per-mission spec sheets (briefings, objectives/hints, scripted events,
trigger-driven sequences), including recreated intro/outro cutscene videos
(subtitled, skippable), in-mission cinematics, and the end-credits sequence;
**campaign autosave after every scenario completion plus scenario-start checkpoint
and Continue slot**; campaign mid-mission manual saves; Restart Scenario;
scenario-select completion checkmarks; full scenario editor (terrain brush toolset
with sizes, facing/stacking placement, copy/paste, stat overrides, full trigger
condition/effect set incl. repeating triggers, cinematic tools); custom
scenario/campaign loading. Exit: the full base campaign completable start to
finish with videos, cinematics, progress autosave after each scenario, and
mid-mission save/load all working, every Phase 2 matrix row ticked.

**Phase 3 — The Titans expansion.** Atlanteans (Citizens, Oracles, hero
conversion incl. Counter Barracks and Mirror Tower support building, Sky Passages,
favor, lesser powers reusable for favor cost, major powers one-time), auto-queue,
Titan Gate/Titans, Atlantean myth units and naval units, Titans tech additions,
Titans random-map additions and AI personalities (transcribed by name), and the New
Atlantis campaign (12 scenarios) with its cutscene videos/cinematics under the same
per-mission spec process and per-scenario autosave; Atlantean score cues added;
Titan Gate construction state included in save format. Exit: Titans content
complete with every Phase 3 matrix row ticked.

**Phase 4 — Polish, soundtrack decision, and Mac release.**
Animation/effects polish pass, cursor/icon/hotkey/minimap edge-case sweep,
alert/voice edge cases, performance pass (200+ units, largest battles),
options/accessibility completion (incl. subtitles behavior in every cinematic),
save-format robustness (versioning, corrupt-save reporting, save-list polish),
final parity-matrix audit: every row ticked, counts re-verified against originals
(12 major gods and all branches/powers, 4 full rosters/building sets, full map
list, 7 game types, 32 + Golden Gift + 12 scenarios, 27+ cheat codes, editor
categories) — release is blocked until the audit passes with zero open rows.
Soundtrack: request the original-soundtrack license early in this phase; ship
licensed original tracks only if written permission is granted, otherwise the
commissioned score is final. Notarized Mac release.

## How to check it works

- **Parity matrix (the completeness gate):** built in Phase 0 from original
  references (StrategyWiki controls/cheats pages, original tech trees/unit/building/
  god lists, Wikipedia mode/campaign structure, Titans feature lists) and maintained
  per phase. Each row = one original feature with its original name; status is
  implemented → play-tested → ticked. Summaries and examples in this plan never
  substitute for matrix rows. A feature missed in prose but present in the matrix is
  still tracked; anything found missing in any rescan is added as rows before it can
  be called included. Release requires zero unticked rows.
- Each phase ships a playable Mac build: install from `.dmg`, launch, play a full
  match in at least one mode from that phase.
- Regression suite per phase: economy/age-up loop for each culture (incl. drop-site
  flow and Shift-queued tasks/buildings), god powers with effects (all 12 major
  gods' sets), hero abilities/regeneration/Priest conversion/healing, Roc transport
  and Phoenix rebirth, trade/naval, Wonder/King of the Hill/Sudden
  Death/Nomad/Lightning/Deathmatch rule checks, AI at every
  difficulty/personality, diplomacy stance changes and tribute sending,
  objective/hint panel, Improvements window content, live score and postgame stats
  accuracy, **save mid-match in skirmish and in campaign (during construction,
  with queued units/research, god power spent/on cooldown, Atlantean lesser power
  favor-cost state, Titan Gate building, naval battle, fog partially revealed) and
  load verifying identical positions/resources/queues/timers; campaign autosave
  verified after each scenario completion (next scenario unlocked, checkmarks
  persisted across app restart), scenario-start checkpoint verified after
  defeat/quit, Continue slot verified after simulated crash/force-quit, F8/F9
  quicksave/quickload verified, corrupt-save detection verified**, **every cheat
  code typed in and verified**, every default hotkey (F1–F11, Home, `. , /`, group
  assign/select/add, H, Space) and screenshot capture (PNG lands in Pictures)
  verified, group banners/minimap filters/flare/TC-center verified, cursor states
  verified, attack-move verified, opening movie skippable, campaign
  mission-by-mission playthrough (objectives, events, cinematics, videos skippable
  + subtitles toggle, Restart Scenario, save/progress, end-credits sequence),
  editor create→test→save→play round-trip incl. brush toolset and trigger effect
  categories, user custom scenario/map loading from the content folder, audio in
  menu/skirmish/campaign contexts.
- Performance gate: 200-unit battle and largest map size sustained without frame
  drops on Apple Silicon; save/load of a maximum-size match completes without
  hitches breaking play.
- Final gate: notarized app launches clean on a fresh Mac account (Gatekeeper), on
  both Apple Silicon and Intel; audio licensing paperwork (or commissioned-score
  credits) on file before release.

## Assumptions and exclusions

- **No multiplayer** (per request): no LAN/internet play, accounts, lobbies,
  matchmaking, chat with other humans, stats/rankings, replays, or observers. All
  seven original game types remain available as single-player skirmish modes vs AI;
  the chat box (incl. taunts), tribute, and diplomacy systems remain fully
  implemented for AI allies and cheat entry. Save/load is local single-player only
  (no cloud saves).
- **Base game + The Titans only.** Later content (Tale of the Dragon's Chinese
  civilization, Extended Edition/Retold additions such as the Titan AI difficulty,
  observer mode, and reworked UI) is out of scope unless added as a future
  expansion.
- **Original soundtrack NOT included by default:** YouTube availability is
  listening-only, not a license; the original score can ship only under a written
  license from its rights holders (cost/availability unknown, not free). Default
  music/voices/ambience are original commissioned recordings in a similar style
  with no copied melodies or voice acting. No ripped audio from YouTube or download
  sites under any phase.
- **Original assets and writing:** no ripped models, textures, animation, video
  files, or verbatim campaign script/dialogue/help text, and no Microsoft
  trademarks in the product name/marketing. Unit/building/god/tech/map/mission
  **names**, cheat-code strings, and interface/hotkey conventions stay identical
  to the original (short factual labels); story/help content is newly written and
  artwork newly rendered to match the originals' missions, events, beats, and
  cutscene structure scene-for-scene in design terms. User-content files use this
  game's own formats (no original binary scenario/save compatibility is claimed).
- "Autosave after each campaign" is implemented as autosave after **each campaign
  scenario completion** (progress + next unlock), a scenario-start checkpoint, and
  a finished-campaign marker — covering both readings of the request.
- The scenario editor and campaign cinematics share one cinematic/trigger system,
  built in Phase 2 and reused for Titans content in Phase 3.
- A paid Apple Developer account is needed only for notarized public distribution;
  ad-hoc builds suffice for development and testing.
- This is a long, phased project: each phase is independently playable and
  shippable, and total scope is "both original releases (single-player), in full —
  verified row-by-row against the parity matrix (missions, opening/cutscene videos,
  effects, animations, full rosters/buildings/maps transcribed from the originals,
  interface/hotkeys/minimap, cursors, ships, names, cheats,
  setup/diplomacy/tribute/objectives/score/improvements/help, support buildings,
  signature myth mechanics, editor toolset, user content, and save/load/autosave in
  skirmish and campaign included; music replaced unless licensed)."
