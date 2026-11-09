# Puchamon: the real version (Godot 4 plan)

Status: research and planning only, nothing built yet. Written 2026-10-30.
Source demo: `../puchamon/` (Flutter). Reference data: `../puchamon/lib/game/`.

Hard rule for everything below: the creatures, world, maps and story are ours.
Monster-catching *mechanics* (catch, party, types, evolution, turn-based 1v1) are
fine; no Pokémon names, sprites, maps, music, story or UI copied.

---

## 1. Engine choice

| | Godot 4 | Unity | GameMaker | Flutter + Flame |
|---|---|---|---|---|
| Fit for a 2D tile RPG | Excellent: TileMapLayer, AnimatedSprite2D, built-in translations, Resources | Good, but a 3D-first editor with a lot of UI | Excellent for 2D | OK; tilemaps via Tiled plugin, more DIY |
| Can Claude write most of it as text? | Yes: `.gd`, `.tscn`, `.tres`, `project.godot` are all plain text | Partly: scenes/prefabs are YAML with GUIDs, painful by hand | Partly: GML is fine, project files are fiddly | Yes, it's all Dart |
| Android + Windows export | Free, built in (needs Android SDK + JDK once) | Free tier, heavy install | Paid license needed for mobile export | Yes (already working) |
| Cost / license | Free, MIT | Free tier with terms | Paid for mobile | Free |
| Learning curve for you | Low-medium | High (you already said too complex) | Medium | Low (you know it), but no level editor |

**Recommendation: Godot 4 (latest 4.x stable), GDScript, 2D.**
- Every file Claude produces is readable text, so Claude can create scenes, data and
  scripts directly and you only open the editor to paint maps, tweak and press Play.
- The editor gives you what Flutter lacks for an RPG: a visual tilemap painter,
  animation editor, and one-click export to APK and `.exe`.
- GDScript is close to Python; the demo's Dart logic ports almost line by line.
- Flame would let us reuse code, but every map, warp and cutscene would be hand-built
  in code with no visual editor; that stops scaling at 3-4 towns.

---

## 2. Scope (decided with you)

| Topic | Decision |
|---|---|
| Platforms | Android APK + Windows PC. Touch controls (on-screen D-pad + A/B) on phone, keyboard/gamepad on PC. Landscape. |
| Playable characters | All four: Crispo, Pollo, El G8, Liandro. Picked at New Game. |
| World | One shared map: **3 towns + a final area, 5-6 routes**, a few interiors (houses, heal center, shop, a cave or forest). Same map for everyone; events and dialog change depending on who you play. |
| Town challenges | The 3 friends you are *not* playing lead the 3 towns. 4 friends minus you = exactly 3 leaders, so no stand-ins are needed. Fixed order by difficulty (see 2.1). |
| Final bosses (one per character) | **Crispo** vs his ex; her ace is a creature that is literally a job application ("solicitud de empleo"). **Pollo** vs a CADAFE engineer with an electric (volt) team. **El G8** vs a creepy forest lady with ghost-type creatures. **Liandro** vs a lady with bird creatures (both scary to him). |
| Creatures | About 30 (the current 14 plus ~16 new, memes welcome), with evolutions. You make the art in ChatGPT following section 6. |
| Battles | Classic 1v1, up to 4 moves, switching, items, status effects (sleep, burn, paralysis-style, poison-style), XP, evolution, catching. |
| Save | 3 slots + autosave, local files only. |
| Audio | Free CC0 music and SFX, credited in-game. |
| Tiles | Try a CC0 tileset and ChatGPT tiles (spec in 6.3); you pick whichever looks better. |
| Multiplayer | None. Single-player only. |
| Languages | Spanish (default) and English. |

### 2.1 Character-dependent structure

```
Town 1: Los Próceres     -> leader = 1st friend in order, not counting you
Route 1, Route 2
Town 2: Bello Monte      -> leader = 2nd friend
Route 3 (night savanna), Route 4 (forest)
Town 3: El Progreso      -> leader = 3rd friend
Route 5, Cave (Túnel)
Final area: G8 Land      -> your personal boss (ex / CADAFE / forest lady / bird lady)
```
(Full world design in 2.6.)

Leader order (easiest to hardest): `[Pollo, El G8, Crispo, Liandro]` with you
removed. Example: playing Crispo gives Pollo, El G8, then Liandro. Playing Liandro
gives Pollo, El G8, Crispo. Each friend has a team per slot (level 1, 2 or 3 tier),
so whoever ends up in Town 3 is always the hardest fight.

Each leader has extra dialog lines for each playable character
("Pollo talking to Crispo" is different from "Pollo talking to El G8"). That's
where most of the jokes live, and it's only text.

### 2.2 New types

The demo has `normal, fire, water, leaf, volt, earth`. The bosses need two more:
- **spooky** (Espanto): for the forest lady.
- **wind** (Viento): for the bird lady. A first guess: strong vs leaf, weak vs volt.

That's 8 types, all in one data table so balancing is just editing numbers. The
exact matchups get decided in M2.

### 2.3 The nurse (heal centers)

Every heal center is run by the same guy: the user's vet friend **Lubin**, known in game as
**Enfermero Lubinoso**, in a
loud, over-the-top pink nurse outfit with a cap and apron, plus his own touches. It
must be our own design, not Nurse Joy's hair or hat. He shows up in every town
("I commute", he says).

Talking to him gives a menu: **Curar / Coquetear / Irse** (Heal / Flirt / Leave).
- **Heal:** heals the party, as usual.
- **Flirt:** a trainer battle with a different button and different dialog. His
  ace is **Conocán** (name confirmed), an original healer creature: a fluffy dog
  in a cone of shame holding a giant syringe. Moves: healing, team heal, "Inyección"
  (Injection). It's a creature only he has, so it never appears on the map. Cheesy
  romantic battle music. You can rematch him, with his team scaling to your badges.
  Win: some money, a flirty line, and a small chance of a relic. Lose: he heals you
  anyway ("soy un profesional").
- **Each character flirts differently** (all text, using the dialog fallback in 3.4):
  - Crispo: compares him to his ex mid-flirt.
  - El G8: an anime-style confession ("senpai...").
  - Liandro: is relieved, since he only freezes up around women.
- **Pollo:** pressing Flirt makes his girlfriend **Darianny** (shown in game as
  **"Polla"**; she's OK being in the game) appear (her portrait plus a speech
  bubble; you make her art). The music cuts and the record scratches, she breaks up
  with him, and the screen goes straight to a special **game over**: *"GAME OVER:
  Pollo ahora está soltero"*. Then you continue from the last autosave, which is
  always taken on entering a heal center, so it's a joke and not a punishment. It
  gets tracked as a "you did it anyway" counter on the save screen.

### 2.4 Blessings and curses (Hades-style passives)

System name in game: **Bendiciones y Maldiciones**. Event spots on routes and in
towns (a roadside stand, a shrine, a strange noise at night) offer **3 random
choices, pick 1**. You carry up to **3 blessings at once** and can swap one out at
the next spot. **Curses are forced** (you don't pick them), don't use a slot, and
expire on their own. Each spot works once per save. There are about 2 spots per
route, plus fixed story ones.

Your list, turned into rules:

| Name | Type | Effect |
|---|---|---|
| **Pumagás** | Blessing (instant) | Pick up to 2 party creatures: +1 level each (+2 if picked at a rare spot). |
| **Mango verde con adobo** | Blessing (instant) | Unlocks one creature's **hidden trait** (each species has a normal trait and a rare hidden one, e.g. "Piel de Concha": takes -25% from crits). Needs the traits system from M2. |
| **El Silbido del Silbón** | Curse (forced, story spot on a night route) | Next battle: your whole team at -50% attack/defense/speed. If you win it, the curse turns into a blessing: +50% back, plus a 10% chance per creature that one able to evolve does so right away. Flavor: "si lo oyes cerca, está lejos". |
| **Botella de cachicamo** | Blessing | +30% crit chance, and crits do 200% damage. Side effect (my idea): each turn there's a 10% chance your creature is "prendido" (tipsy) and hits a random move. |
| **El teléfono de Crispo** | Blessing (mixed) | Your team is 20% slower, but volt-type moves do +20% damage. Joke: sometimes at battle start it "se apagó" and nothing happens. If you play Crispo, it's "your phone back" with its own line. |

My extra ideas (approved, keeping them):

| Name | Type | Effect |
|---|---|---|
| **Arepa reina pepiada** | Blessing | Heal 15% HP after every won battle. |
| **Tizana de Pollo** | Blessing | "Quiero frutica no juguito": cures status at the end of each turn, 1 time per battle. |
| **El apagón** | Curse | Next 2 battles: volt moves fail on turn 1, but spooky moves +20%. |
| **La cola de la gasolina** | Curse | Next battle: you always move last on turn 1. Afterwards +10% speed for the rest of the route. |
| **"Toche" de El G8** | Blessing | The first time each battle that one of your creatures would faint, it survives with 1 HP. |
| **Bug en producción** (Liandro only) | Mixed | Random stat swap each battle; Liandro breaks the fourth wall about it. |
| **La Sayona te vio** | Curse (forced, night event on Sabana de Noche) | In the legend she punishes unfaithful men, so she shows up for sure **if you've flirted with Lubinoso**, and otherwise only rarely. Next 2 battles: you can't flee, and your creatures take +20% damage. If you win both, she leaves you alone and you get a rare spooky blessing. Every character gets a reaction line, and Pollo's is the most guilty one. |

How it's built: each blessing or curse is a `RelicData` Resource that lists **hooks**
(`on_pick`, `on_battle_start`, `modify_damage`, `modify_speed`, `modify_crit`,
`on_turn_end`, `on_battle_end`) with numbers. The battle engine calls the hooks at
those moments, so adding a new one is mostly data, plus a tiny script for weird
ones like the Silbón. Rarity tiers (common/rare/legendary) control how often each
one is offered. Some are tied to a specific character.

### 2.5 Pets as starters

Each character's real pet is their starter. The other friends' pets lead their own
teams when you fight them as town leaders, so every playthrough meets all four.

| Owner | Starter -> evolution | Proposed type (balance in M2) |
|---|---|---|
| Liandro | **Gigi** (poodle) -> **Nala** (poodle, Gigi's mom) at lv 16 | normal; Nala adds wind (a flying poodle vs the bird lady) |
| El G8 | **Willy** -> **Perro Gei** (lv 16) -> exaggerated final form, name TBD (lv 32); the only 3-stage pet line, the user makes the art | spooky; the final form adds leaf |
| Crispo | **Crisportuga** (morrocoy) -> **Crisportanque** (grown-up armored war-morrocoy) at lv 16 | earth |
| Pollo | **Cleo** (cat) -> **Cleopatra** (grown-up diva cat) at lv 16 | water; Cleopatra adds earth to resist the CADAFE volt team |

The two dog lines use the user's real dogs as each stage: the evolution is the
other real dog. It's a joke ("Gigi grew up into her own mom") the Puchadex text
can play with. Crisportuga and Cleo evolve into grown-up versions of
themselves; the evolution names are my placeholders. El G8's line is the only one
with 3 stages (Willy -> Perro Gei -> exaggerated form); the others have 2.

Gigi/Nala, Perro Gei/Willy and the nurse's Conocán are all dogs, and Gigi and
Nala are both poodles, so every one needs a clearly different silhouette, color or
accessory: Nala bigger with a bow and a "mom" pose, Gigi small and fluffy. The
demo's starters (Brasito, Gotín, Brotito) become normal wild or gift creatures.

### 2.6 World: the region of Llanandes

Region name (my pick, change freely): **Llanandes**, from *Llanos + Andes*. The
journey goes from the flat, hot llanos of Guanare up into the cold Táchira-style
Andes, so the map tells the story by itself: you start on flat ground and end up
climbing into the fog.

| Area | Inspiration | Content and jokes |
|---|---|---|
| **Los Próceres** (Town 1) | Liandro's urb, "a little city inside Guanare" | Starting town. Plaza with busts of made-up próceres who have silly plaques, a heal center (Lubinoso), a bodega, your home, gym 1. It brags about being a city ("Ciudad Próceres, población: 40"). |
| **Route 1: La Sabana** | Llanos | Flat grassland, cattle, garzas, morichales. Wild creatures: normal/leaf/earth. First blessing spot (an arepera stand). |
| **Route 2: Río Guanare** | The river | Riverbank and a ford, fishing spot, water creatures, a "chalana" ferry man with jokes. |
| **Bello Monte** (Town 2) | Pollo's urb, on a hill with a bad reputation | Built up a hillside with staircases and alleys, graffiti and one streetlight that works. NPCs warn you not to come at night. A **"mercado negro" relic stand** that sells blessings (and slips you a curse sometimes). An NPC "se le perdió el teléfono" and suspects you. Gym 2 at the top of the hill. |
| **Route 3: Sabana de Noche** | Llanos legends | Night version of the llanos with a darker palette and fireflies. **El Silbón's story curse** happens here, and **La Sayona** roams it (2.4). Spooky creatures. |
| **Route 4: Montaña Baja** | Foothills | First hills and forest, coffee farms, leaf/wind creatures. |
| **El Progreso** (Town 3) | Crispo's urb, just a regular urb | The joke is that **nothing ever progresses**: an eternal construction site, an "Obras en progreso desde 1998" sign, a half-built bridge, potholes with names, a gas queue (**La cola de la gasolina** curse spot). Gym 3. |
| **Route 5: Carretera al Páramo** | The Andes road | Curvy mountain road, landslides, fog. |
| **Cave: El Túnel** | Mountain tunnel | Dark, earth/spooky creatures, a lost trucker NPC. |
| **G8 Land** (final area) | El G8's home turf, the Táchira Andes | Cold páramo, frailejones, fog, adobe and red-tile houses, pastelitos andinos and chicha andina, "¡toche!" on the welcome sign, people speaking gocho. The **four final-boss locations** are here, and only yours opens: **Crispo:** the ex's office, where she sits behind a desk with the job application. **Pollo:** a CADAFE substation, all sparks and blackouts. **El G8:** the haunted forest behind his house, home of the creepy lady. **Liandro:** an eagle cliff, the bird lady's nest. If you play El G8, the whole area gets "welcome home" dialog. |

Assumed details: each town gets one heal center, one shop (a bodega), the gym
lot and 3-5 NPC houses, mostly sharing one interior map. Every town and route has
its own music track (2.8), and the region map/fly screen shows Llanandes as a
hand-drawn map. If you send real photos or screenshots of the urbs, we use them as
art reference the same way as the Minecraft houses.

### 2.7 Gyms = the friends' houses

Each town's gym (in game: **"La Casa de <name>"**, a fight there earns a **chapa**
as the badge) is the leader's own house:
- **Liandro, Pollo, El G8:** their Minecraft houses, redrawn in our pixel style
  from their screenshots.
- **Crispo** (he doesn't play): a **casa de zinc**, a tin-sheet shack.

The leader of each town depends on who you play (2.1), so **the gym building
changes too**. Each town has a gym lot of a fixed size. On map load, the game
places the exterior sprite and loads the interior map for whichever friend leads
that town. It's one swap per town, done in code, with no duplicated maps.

- **Exteriors:** one building sprite per house that fits the lot. The plan is
  6x5 tiles (96x80 px), and a bit bigger is fine if the house needs it. The door
  sits at a fixed spot so the warp always lines up.
- **Interiors:** one small interior map per house (4 total), themed on the real
  house (from the inside screenshots, if you have them). An optional per-house
  gimmick comes in M3, for example darkness in El G8's, a "bug" maze in Liandro's,
  or a leaky tin roof in Crispo's.
- Whoever you are playing doesn't lead a gym, so your own house becomes **your
  home** in Town 1 (start of the game, free healing). So everyone's house appears in
  every playthrough.

Legal note: Minecraft's block textures belong to Mojang, so we **redraw** the houses
(same shape, layout and colors) in our own style instead of pasting screenshots.
Your builds are yours; the textures aren't.

### 2.8 Sound design (expanded)

- **Music you choose:** you pick the background tracks (town, routes, title). For
  sharing only among friends, any track works. If it's ever posted publicly, swap
  in CC0 or properly licensed tracks.
- **Battle music by context:** wild, trainer, town leader, nurse flirt (cheesy
  romance), and one final-boss track per character.
- **Low health:** when your active creature drops below 25% HP, the battle music
  switches to a tense variant (or adds an alarm/heartbeat layer). It switches back
  when healed or swapped. Godot 4's `AudioStreamInteractive` /
  `AudioStreamSynchronized` handle this without gaps.
- **Stingers** (short one-shot sounds): blessing picked (warm choir "aaah"), curse
  (low ominous hit), El Silbón's whistle (ElevenLabs sound effects), level up,
  evolution, catch, crit, super effective.
- **Record scratch** for sudden bad moments: the music stops dead and the scratch
  plays. Used for Pollo's breakup, getting cursed, a failed catch on the last ball,
  and the ex appearing. Kept rare so it stays funny.
- **Voices: short barks,** 10-15 per character: battle start, win, lose, catch, low
  HP, evolution, flirt, and their catchphrases ("toche!", "Qdo mal que shi",
  "Tranquilo causa no te asustes"). Spanish in both languages, since they're
  catchphrases.
  - **Best option:** the friends record themselves on their phones. It's free and
    the most authentic.
  - **Use ElevenLabs** for bosses, NPCs, the nurse if he can't record, and the
    Silbón. Only clone a friend's voice with their OK.
- **Text blips:** while dialog types out, each character has their own pitched
  "blip" sound (no real words), so you can tell who's talking.
- **Mixer:** buses Master / Music / SFX / Voice with sliders in Settings. Music
  automatically ducks under voice barks.

---

## 3. Architecture

### 3.1 Project layout

```
puchamon_godot/
  godot_plan.md            <- this file
  project.godot
  autoload/                <- global singletons
  data/
    species/*.tres         <- one Resource per creature
    moves/*.tres
    items/*.tres
    trainers/*.tres
    encounters/*.tres      <- wild tables per route
    type_chart.tres
    translations.csv       <- key, es, en
  scenes/
    main.tscn              <- root: holds current map/battle + UI layer
    title/                 <- title, save-slot picker, character select
    world/
      player.tscn, npc.tscn, warp.tscn, encounter_zone.tscn, trigger.tscn
      maps/town_1.tscn, route_1.tscn, ... interiors/
    battle/battle.tscn     <- presentation only
    ui/dialog_box.tscn, menu.tscn, party.tscn, bag.tscn, puchadex.tscn, touch_controls.tscn
  scripts/
    battle/battle_engine.gd <- pure rules, no nodes (testable)
    events/                 <- small event-script runner
  assets/
    trainers/  creatures/  tiles/  ui/  audio/  fonts/
  tools/                    <- Python/EditorScripts: sprite cleanup, ASCII-map importer
  tests/                    <- battle/type-chart tests (GUT or a plain test scene)
```

### 3.2 Autoloads (global singletons)

| Autoload | Job |
|---|---|
| `Data` | Loads all species/moves/items/trainers at startup; `Data.species("brasito")`. |
| `GameState` | Who you are playing (`player_id`), party, PC box, bag, money, story flags, Puchadex seen/caught, current map + position. |
| `SaveManager` | 3 slots + autosave as JSON in `user://` (works the same on Android and PC). Versioned so old saves still load. |
| `SceneRouter` | Map changes, warps, fade transitions, entering/leaving battle. |
| `Dialog` | Shows lines with portrait + expression, choices, waits for input. |
| `Events` | Runs small scripted sequences (talk, move NPC, give item, start battle, set flag). |
| `Relics` | Blessings/curses you carry, active curses, the 3-choice offer screen, calls hooks for the battle engine. |
| `Audio` | Music per map with crossfade, battle/low-HP transitions, stingers, record-scratch "music stop", voice barks with ducking, text blips. |
| `Settings` | Language, volume, text speed, touch-control size. |

### 3.3 Data as JSON files

**Changed during M1:** the game data lives in plain JSON files in `data/`
(`species.json`, `moves.json`, `types.json`, `trainers.json`, `relics.json`,
`maps/*.json`) instead of Godot `.tres` Resources. They're easier to write, review
and diff, any text editor opens them, and one file holds a whole table (all ~30
creatures) instead of 30 separate files. The `Data` autoload loads them at startup.
Saves are JSON too. Text lives in `data/translations.csv` (`keys,es,en`).

`SpeciesData` fields (ported from `species.dart`): id, type(s), base stats
(hp/atk/def/spd), catch rate, XP yield, learnset `[(level, move)]`, evolution
`{into, level}`, sprites (front, back, icon, rare front/back), Puchadex text key.

### 3.4 Character-aware dialog and events

All text goes through translation keys with a lookup fallback chain:

```
npc.pollo.town_intro.crispo   <- used if you play Crispo
npc.pollo.town_intro          <- default for everyone else
```

So adding a special line for one character means adding one row in
`translations.csv`; nothing else changes. Events can also check
`GameState.player_id` (`if player == "g8": ...`) for bigger differences, such as
which final area opens or which boss waits there.

### 3.5 Battle

`battle_engine.gd` is pure logic (no nodes), ported from `battle.dart` and extended
with 4-move sets, status, items, switching, stat stages, catching, XP/evolution and
trainer AI (pick super-effective moves, switch when badly matched), species
traits/hidden traits, and the relic hooks from 2.4. `battle.tscn`
only animates what the engine reports (a list of events like `damage`, `faint`,
`status`, `text`). This keeps the rules testable without running the game.

### 3.6 Overworld

Grid movement (16 px tiles, 4 directions, walk/run), TileMapLayers for ground /
decor / collision, Y-sort so you can walk behind trees and roofs. Tall-grass areas
are `EncounterZone` nodes pointing at an `EncounterTable`. Warps are small
`Area2D` nodes with a target map + spawn point.

Pixel-perfect settings: base resolution 480x270, viewport stretch with integer
scaling, nearest filtering. Scales cleanly to 1080p and phone screens.

### 3.7 Translations

Godot's built-in `TranslationServer` with one CSV (`key,es,en`). The existing ARB
strings in `../puchamon/lib/l10n/app_es.arb` / `app_en.arb` get converted to that
CSV by a script, and the jokes carry over.

### 3.8 Content delivery (re: Firebase)

Bundle everything in the APK/exe. 30 creatures x 5 small PNGs is a few MB, and
Firebase would add accounts, network code and failure cases for no gain. New meme
creatures = a new APK you send the group. If the roster ever grows a lot, we can
revisit downloadable content packs later.

---

## 4. How the existing assets carry over

| Asset | Reuse |
|---|---|
| Species, moves, type chart (`lib/game/*.dart`) | Ported to `.tres` by a script; names and stats are kept as the starting balance. |
| Battle formulas (`battle.dart`) | Ported to GDScript as the core of `battle_engine.gd`. |
| ARB translations | Converted to `translations.csv`. |
| Trainer portraits (`assets/trainers/*_portrait*.png`, ~187 px) | Used directly in the dialog box (downscaled to 64-96 px). The neutral/happy/serious/surprised expressions keep their current meaning. |
| Full-body sprites (`crispo.png` etc., ~490-520 px) | Used as the trainer image in battle intros and on the character-select screen. |
| Direction sprites (`*_down/up/left/right.png`) | **Not usable as-is on the map**: they're one frame each and ~500 px. On a 16 px grid the walk sprite needs to be about 24x32 px with 3 frames per direction. You re-generate small walk sheets (6.2) and the existing ones become the reference image. |
| Crop scripts (`art_source/*.py`) | Basis for `tools/clean_sprite.py` (background removal, crop, nearest-neighbor downscale, palette cleanup). |
| Procedural creature painter | Kept only as a temporary placeholder until your real creature art arrives. |

---

## 5. Who does what

**You, in the Godot editor / on your machine**
- Install Godot 4 (latest stable), the export templates, JDK 17 and the Android SDK
  (Claude gives a step-by-step checklist in M0); make a debug keystore once.
- Paint or polish maps with the TileMap painter (Claude rough-lays maps first, see below).
- Generate art in ChatGPT using the prompts in section 6 and drop files into
  `assets/` with the given names.
- Play on your phone and PC, report bugs, write and approve jokes with the friends.
- Press Export to build the APK and `.exe` and send them to the group.

**Claude, as files**
- All GDScript, scene files (`.tscn`), data (`.tres`), `project.godot`, input map,
  export presets, translations.
- Rough map layouts written as ASCII text and turned into TileMapLayers by an
  editor tool script (`tools/ascii_to_tilemap.gd`). Godot's tile data is a binary
  blob that nobody can write by hand, so the importer lets Claude block out maps
  and leaves the detail work for you.
- Python tools for cleaning up AI art (background removal, grid snapping, icon
  generation, sheet slicing).
- Balance numbers, trainer teams, encounter tables, dialog drafts in ES/EN.
- Tests for the battle engine and type chart.

Housekeeping: the project sits in OneDrive. Godot's `.godot/` cache folder churns
a lot, so exclude it from sync (or keep the project outside OneDrive). Also run
`git init` for `puchamon_godot/` from day one so experiments can be undone.

---

## 6. Art guide (for ChatGPT)

General rules that keep everything consistent:
1. Reuse **one fixed style block** word for word in every prompt (below).
2. One subject per image. Ask for a **solid pure magenta (#FF00FF) background**. Fake
   checkerboard "transparency" (as on Pollo's sheet) is hard to remove; our script
   keys out magenta cleanly.
3. For back sprites, evolutions and rare colors, **attach the front image** and ask
   for a variation of it, so the creature stays the same.
4. Expect a big image (~1024 px). The cleanup script snaps it to the real pixel
   grid and downsizes it; you don't resize anything by hand.
5. Original designs only: memes, jokes and Venezuelan references are great, but no
   existing characters or other games' creatures.

**Style block** (paste into every creature prompt):
> Pixel art game sprite, 96x96 pixel grid, crisp hard pixels, no anti-aliasing, no
> blur, 1-pixel dark outline, max 16 colors, soft light from top-left, cute chunky
> proportions, full body visible and centered, no text, no ground shadow, solid
> pure magenta #FF00FF background.

### 6.1 Creatures (per creature: 3 required + 2 for the rare color)

| File | How to get it |
|---|---|
| `<id>_front.png` | Style block + "Front 3/4 view facing left. Creature: <concept>, <type> type, colors <x/y>." |
| `<id>_back.png` | Attach the front image: "Same creature, same colors and pixel style, seen from behind in 3/4 view facing right." |
| `<id>_icon.png` | Auto-generated 32x32 from the front sprite by the script. Generate it yourself only if the auto version looks bad. |
| `<id>_rare_front.png`, `<id>_rare_back.png` | Attach the sprite: "Exact same sprite and pose, only change the color palette to <new colors>." If ChatGPT keeps changing the shape, skip it: a palette-swap shader in Godot can do rare colors automatically. |

Evolutions: attach the base form: "Evolved form of this creature: bigger, more
mature, same color scheme and type, extra <feature>." Keep the same style block.

Before generating, fill one design card per creature (Claude prepares the list of
~30 with types and roles so the type spread is balanced):

```
id: pollito_rex   name_es: Pollirrex   name_en: Chickrex
type: wind        evolves_from: pollin (lv 16)
concept: a rooster that thinks it's handsome, wears a tiny chain
meme/joke: "Qdo mal que shi" on its Puchadex entry
```

### 6.2 People (trainers, leaders, bosses)

For each of the 4 friends and the 4 bosses plus a few generic NPCs:
- **Walk sheet**: attach the existing full-body sprite. "Top-down RPG overworld
  walking sprite sheet of this character, chibi, 24x32 pixels per frame, 3 frames
  (step-left, stand, step-right) for each direction: down, left, right, up, in a 3x4
  grid, same outfit and colors, crisp pixel art, solid magenta background." AI
  grids are often uneven, so the slicing script finds each frame automatically, and
  we redo only the frames that come out wrong.
- **Portraits**: same as the current ones (neutral, happy, serious, surprised).
- **Battle image**: full-body like the current `crispo.png`.
- Bosses: the ex, the CADAFE engineer, the forest lady, the bird lady. The ex's ace
  creature ("Solicitud" job-application monster) gets a creature design card like
  the others.
- **The nurse:** a walk sheet, 4 portraits (add a "flirty" one) and a battle image.
  Prompt hint: "male nurse in an exaggerated pink nurse uniform with a cap and
  apron", plus his real look. Don't mention any other game's nurse.
- **Pollo's girlfriend:** portraits only (neutral, angry, the breakup face). A
  full-body image is optional.

**Walk-sheet pipeline (tested with Crispo, 2026-10-31):** ChatGPT's sheet came out
as a clean 3x4 grid on magenta. `tools/slice_sheet.gd` removes the background and
the purple fringe, snaps the art to its pixel grid, shrinks it to **24x32 (32 px tall,
chosen size)** and lines up the frames:
`godot --headless --script tools/slice_sheet.gd -- art_source/<id>_walk_sheet.webp assets/trainers/<id>_walk.png 3 4 24 32 32`.
If the front/back steps use the same leg (Pollo's did), add `0,3` at the end to
mirror the first step into the last for those rows. Keep the original sheets in
`art_source/`. Characters without a sheet fall back to
their old sprites automatically.

### 6.2b Pets (starters)

Attach a **real photo of the pet** together with the style block: "Turn this
animal into a cute creature game sprite, keep its real fur colors and markings,
<type> type accents". Do the front sprite first, then the back sprite and the
evolutions from that image (6.1). Stage 1 should still look like the real pet, and
stages 2-3 get more exaggerated. Conocán (the nurse's cone dog) is made the same
way, without a photo.

**Creature prompts that worked (Gigi, 2026-10-31):**
- Front: photo of the pet + the style block + "Standing on all four legs in an
  alert, playful battle-ready pose, front 3/4 view facing left, looking at the
  viewer." (A first try without the pose line came out lying down.)
- Back, in the same chat with the front attached: "Same creature, same fur, same
  colors and the exact same pixel art style and pixel size. Now seen from behind
  in a 3/4 back view, facing away from the viewer toward the upper right: we see
  her back, her tail, and the back of her head with one ear. Standing on all four
  legs, alert, full body visible and centered. No text, no ground shadow, solid
  pure magenta #FF00FF background."
- Cleanup: `godot --headless --script tools/slice_sheet.gd -- art_source/creatures/<id>_front.webp assets/creatures/<id>_front.png 1 1 96 96 96`
  (same for `_back`). ChatGPT drew Gigi on a ~96 grid (~12.5 px per pixel), so
  she stays crisp at ~85 px.

### 6.3a Gym houses (from Minecraft screenshots)

Per house, attach the **front, back and top screenshots** together:

> Redraw this house as a top-down 3/4 view RPG pixel art building, 16 px tile grid
> scale, about 96x80 pixels, same shape, layout, materials and colors as the
> screenshots but **not Minecraft block textures**: smooth hand-drawn pixel art
> walls, roof and windows, 1 px dark outline, limited palette, door centered at
> the bottom, solid magenta background.

- The **top screenshot** gives the outline and roof shape, the **front** gives the
  door/window side the player sees, and the **back** is only for reference (the
  view never shows it).
- If the first try comes out too blocky, add "less cubic, rounded details,
  cozy". If it loses the house's identity, say which 2-3 features must stay (the
  tower, the pool, the glass roof...).
- **Casa de zinc (Crispo):** no screenshot; prompt "a small Venezuelan tin-sheet
  shack, corrugated zinc roof and walls, rust patches, mismatched sheets, a plastic
  chair outside, same style".
- **Interiors:** same idea at room scale ("top-down RPG interior room, 10x8 tiles");
  furniture as separate objects if possible, so collision is easy.
- Save as `assets/gyms/<friend>_exterior.png` and `<friend>_interior_ref.png`.

### 6.3b Relic icons

One 32x32 icon per blessing/curse (Pumagás, mango with adobo, the Silbón's hat,
the cachicamo bottle, Crispo's cracked phone...). Style: "pixel art item icon, 32x32
pixel grid, 1 px dark outline, solid magenta background". Blessings get a gold
frame and curses a purple one, both added by the game, so don't draw frames.

### 6.3 Tiles

**Option A: CC0 pack (fastest).** Candidates: *Ninja Adventure* asset pack
(itch.io, CC0, 16 px top-down; also includes CC0 music and SFX) and Kenney's
*Tiny Town* / *RPG Urban* packs (CC0, 16 px). Check the license on the download
page when you grab it; Claude records it in the credits.

**Option B: ChatGPT tiles.** AI is bad at seamless repeating tiles and good at whole
objects, so split it like this:
- Ask for **whole objects** as single sprites: each house, the heal center, shop,
  trees, rocks, fences, signs, a Venezuelan bodega, an arepera stand, a CADAFE power
  pole. Style: "top-down 3/4 view RPG pixel art, 16 px grid scale, 1 px dark outline,
  limited palette, solid magenta background." These become decoration sprites with
  collision, not tiles.
- For **ground** (grass, path, sand, water, cave floor) ask for "a seamless tileable
  16x16 pixel grass texture tile" one type at a time; the script tests that the
  edges match. Edges between ground types (grass-to-path borders) are usually
  easier from the CC0 pack.
- In practice, a mix often looks best: CC0 ground and edges plus your AI buildings
  and Venezuelan props, kept to one palette.

### 6.4 Audio

See 2.8 for the design. Placeholder and gap-filler sources: the Ninja Adventure
pack, OpenGameArt (CC0 filter), Kenney audio packs. Credits screen lists everything.

Track list to fill: title, each town, routes, forest/cave, night route, wild battle,
trainer battle, leader battle, nurse flirt battle, 4 final-boss tracks, low-HP
variant, victory jingle, game over (and Pollo's breakup game over).

Formats and naming: music and voices as `.ogg`, short SFX as `.wav`.
`assets/audio/voice/pollo_battle_start_01.ogg`,
`assets/audio/sfx/record_scratch.wav`, `assets/audio/music/battle_wild.ogg`
(plus `battle_wild_lowhp.ogg` if it's a separate track). For loops, tell Claude the
loop point or export the track already cut to loop.

---

## 7. Milestones

Each milestone ends with an APK + `.exe` the friends can actually play.

### M0: Setup (short)
Godot + Android export working on your phone with an empty project; repo
initialized; folder layout, autoloads stubbed, input map, pixel-perfect settings,
touch controls overlay. **Goal: kill the Android-export risk on day one.**

### M1: Vertical slice (recommended first real milestone)
A thin version of the whole game:
- Title -> 3 save slots -> **character select with all 4**.
- **Town 1** (outside + 1 interior: your house or the heal center) and **Route 1**
  with tall grass, built with the CC0 tileset as placeholder.
- Grid movement with the real friend walk sheets (or the current sprites scaled
  down as a stopgap), NPCs, warps, dialog box with portraits and expressions.
- Battle engine v1: 4 moves, the 6 current types, catching, XP, level up, one
  evolution, ported from the demo. ~6 creatures (3 starters + 3 wild), using your
  first ChatGPT creature art or placeholders.
- **Town 1 leader fight** chosen by the rule in 2.1, with leader dialog that changes
  per playable character. This proves the main idea of the game.
- **The 4 pets as starters** (stage 1 only; placeholders until the art arrives).
- **Heal center with the nurse:** Heal / Flirt, the flirt battle with Conocán, and
  **Pollo's breakup game over**. It's cheap to build and is the strongest proof of
  the per-character idea.
- **One blessing spot** on Route 1 offering Pumagás, cachicamo and Crispo's phone,
  which proves the relic hooks in battle.
- Audio basics: buses, map music, battle music, the low-HP switch, record scratch,
  and a couple of voice barks per character.
- Autosave + manual save/load, Spanish/English switch.
- **Done when:** a friend installs the APK, picks any of the 4, gets their pet,
  walks Town 1 -> Route 1, picks a blessing, catches something, flirts with the
  nurse (Pollo gets dumped), beats the leader, saves, closes the app, and continues.

### M2: Battle depth
Status effects, items/bag, switching, stat stages, trainer AI, shop, Puchadex,
party/PC box, rare colors, 8 types, **species traits + hidden traits** (for the
mango), **the full blessing/curse set incl. El Silbón**, pet evolutions, ~15 creatures.

### M3: World
Towns 2 and 3, Routes 2-5, forest and cave, all route trainers, leaders 2 and 3,
money and chapas, the 4 gym houses (exteriors swapped by leader, 4 themed
interiors with gimmicks), ~25 creatures. In M1, Town 1's gym uses a placeholder
building until the first house art arrives.

### M4: Four stories
Final area, the four personal bosses and their teams, an ending for each
character, character-specific side events along the way.

### M5: Content and polish
Full ~30+ creatures (memes!), music and SFX, balance pass, credits, settings,
Android icon/splash, performance check on a low-end phone.

---

## 8. Open questions for later
- Confirm the placeholder evolution names Crisportanque and Cleopatra.
- Minecraft screenshots for Liandro's, Pollo's and El G8's houses (front, back, top,
  plus inside if possible).
- Which background tracks you pick, and whether the friends record their own barks.
- Creature roster list (Claude drafts ~30 design cards with a balanced type spread;
  you and the friends fill in the jokes).
- Photos or references of Los Próceres, Bello Monte, El Progreso and Táchira spots for the town art (optional). Region name "Llanandes" is a placeholder.
- Final type chart for spooky and wind.
- Whether Liandro's playthrough gets extra fourth-wall breaking (fake crash
  screens, "editing" the game) on top of the bird-lady boss.

---

## 9. Progress log

### M0: done (2026-10-31)
Godot 4.7.2 installed, APK and Windows `.exe` export working, tested on Liandro's
phone (Galaxy S22+) and PC.

### M1 vertical slice: first version done (2026-10-31)
What's playable (`builds/puchamon.apk`, `builds/windows/Puchamon.exe`):
- Title → 3 save slots → pick any of the 4 friends → intro with a line per
  character → your pet joins (Gigi / Willy / Crisportuga / Cleo, lv 5).
- **Los Próceres**: plaza with the "Prócer Desconocido" bust, signs, 2 NPCs with
  character-specific lines, a locked house, the gym house and the Puchamon Center.
- **Puchamon Center**: Lubinoso with Curar / Coquetear / Irse. Flirting means a
  battle against Conocán, with different lines per character. **Pollo flirting
  gets him dumped by Polla → special GAME OVER screen** → continue from the
  center, and the breakup counter is kept.
- **Gym (Casa del jefe)**: the leader is picked by the rule in 2.1 (Pollo, or El G8
  if you are Pollo), with their sprite, portrait, per-character intro line,
  defeat line and the Los Próceres chapa.
- **Route 1 (La Sabana)**: tall grass with 5 wild species, a kid trainer, the
  **arepa stand blessing spot** (pick 1 of 3 from Pumagás, cachicamo, Crispo's
  phone, arepa reina pepiada, "Toche"), and a roadblock: "end of the M1 demo".
- Battles: 4 moves, 8 types incl. dual types, stat moves, healing moves, potions,
  Puchabolas (catching), switching, XP, level up, learning moves, evolution at
  lv 16, trainer AI, money. Blessings actually change battles (speed, crits,
  volt damage, tipsy attacks, heal after wins, survive with 1 HP).
- Losing everything: half your money, wake up healed at the Puchamon Center.
- Menu (C/Tab or ≡ on the phone): team, blessings, save, language, quit to title.
- Spanish/English everywhere, touch controls on phones.

Still placeholder in M1:
- Tiles: generated in code (`scripts/world/tiles.gd`).
- Generic NPC sprites, and Lubinoso's sprite and portrait.
- Creatures without art (they show as colored blobs).
- No music or sound files yet: the audio code is ready and stays silent until
  files exist.

Tests: `tests/battle_test.tscn` (rules, data, save) and `tests/world_test.tscn`
(plays the whole slice with fake button presses) both pass headless. Screenshots:
`godot --path . res://tests/screenshots.tscn -- <folder>`.

**Art wanted next (in this order):**
1. Lubinoso: portraits (neutral, happy, serious, surprised, **flirty**) and a full-body
   image, saved as `lubinoso_portrait*.png` and `lubinoso.png`.
2. Polla: portraits (`polla_portrait.png`, `_angry`, `_breakup`).
3. Conocán front/back (the cone dog with the syringe).
4. Route 1 wild creatures, front/back: Pelusín, Brotito, Piedrolo, Plumazo, Voltilla.
5. Willy front/back (El G8's starter); Perro Gei's sprites are now his evolution.
6. A tileset choice (section 6.3), then real tiles replace the generated ones.

### Tiles + audio from Ninja Adventure (2026-10-31)
- The raw pack sits in `assets/tiles/ninja_adventure/` (CC0; ignored by Godot and
  git). Only the used files are copied into the project: 7 tileset sheets in
  `assets/tiles/pack/` and music/sfx in `assets/audio/` (about 15 MB).
- `scripts/world/tiles.gd` draws maps with the pack: autotiled dirt paths and
  water, tall grass, flowers, hedges, signs, the "Prócer" statue, interior walls,
  floors and counters. Buildings and trees are y-sorted sprites ("stamps") listed
  in each map's JSON. `tools/build_maps_m1.py` regenerates the town and Route 1.
- Music: title, town, route, Puchamon Center, leader's house, wild battle, trainer
  battle, Lubinoso flirt battle, game over. To change a song, replace the file
  in `assets/audio/music/` and keep its name.
- Sounds: hits, super effective, faint, Puchabola, catch, level up, victory,
  heal, blessing, money, doors, menu select, game over.
- Still missing: a **record scratch** for Pollo's breakup (the pack has none):
  generate one with ElevenLabs sound effects and save it as
  `assets/audio/sfx/record_scratch.wav`.

### Art pass + M2 part 1 (2026-11-01)
- All pets have real sprites, with evolutions: Gigi → Nala, Willy → Perro Gei →
  **Alpha** (level 32, Espanto, signature move Aullido del Alfa), Crisportuga →
  Crisportanque, Cleo → Cleopatra. Also Conocán and the 5 Route 1 creatures.
- Every person in Los Próceres and Route 1 has art: Bonaldes (Route 1 trainer
  with a Piedrolo), Danielito (the kid), the arepa lady, the neighbor, the old
  man, and Lubinoso's walk animation. Pink/violet details close to magenta need
  `--strict` in `slice_sheet.gd` / `cut_sprite.gd`.
- **Status effects:** sleep, burn, paralysis, poison (one at a time, kept until
  healed). New status moves: Hora del Chinchorro, Corrientazo, Mango Biche,
  Fosforito. New item: Remedio.
- **Bodega El Portu** in Los Próceres: Poción, Puchabola, Remedio. No credit.
- **Puchadex** in the menu: seen/caught, sprite, types, a funny entry per species
  (the player's own pet has its own entry).
- **Blessings and curses:** Tizana de Pollo, Bug en producción (Liandro only),
  and the curses El apagón (can hit when entering Route 1), La cola de la
  gasolina, El Silbón and La Sayona. Curses count down per battle. The Silbón,
  the Sayona and the gas line still need their places in the world (M3: night
  route, gas station); test builds have "[Debug] Maldíceme" to try them.
- **PC box** in the Centro Puchamon (store/take out, stored ones heal) and
  **team order** in "Equipo" (put one first, see its moves and trait).
- **Traits:** every species has a trait and a rare hidden one (data/traits.json,
  8 shared effects with per-species names). 5% of wild ones carry the hidden
  trait; the **Mango verde con adobo** blessing wakes it up.
- **Rare colors:** 1 in 50 wild ones, hue-shifted per species at runtime
  (no extra art), with a sparkle and a ✦ next to the name.
- El Portu has his art and lines in the style of a Venezuelan comedy bodeguero.
- Left for M3: the type balance pass (once there are more creatures).

### M3 part 1: Route 2 + Bello Monte (2026-11-01)
- Route 1's road north opens with the first chapa ("gates" in the map JSON:
  blocked cells that open when a flag is set).
- **Route 2: Río Guanare**: the river splits the route; the chalana boatman takes
  you across for Bs. 20 or a bad joke. Water encounters (Gotín, Charcoto,
  Pulpocho), a fisherman and a river girl as trainers. Music: "Boat".
- **Bello Monte** (town 2, gym tier 2): Centro, bodega (El Portu's branch), the
  leader's house at the top, the mercado negro (Bs. 150 for a blessing, 25%
  chance it's a curse), governor Primitivo with Manuel (a battle), a neighbor
  who warns about the night, and a neighbor who lost his phone. Music: "Good Time".
- Leaders now have teams for all three tiers; chapas per town (★★★ in the menu).
- Maps: tools/build_maps_m3.py (helpers in tools/maplib.py). Interiors for new
  towns are copies of the Los Próceres ones with their exits re-pointed.
- Art still needed: Gotín, Gotarrón, Charcoto, Pulpocho (front/back); the
  boatman, fisherman, river girl, Primitivo, Manuel, black market vendor and
  phone neighbor (sheets + walk sheets).


### M3 part 1 tweaks (2026-11-01)
- **Ziu-Ling** (a shy old classmate, blushes through every line) is always the
  first leader. The friends now lead towns 2-4: Bello Monte's leader is Pollo
  (El G8 when you play Pollo). Each friend has teams for towns 2, 3 and 4, so a
  4th town is needed for the last friend.
- Bello Monte's shop is El Portu's licorería **La Perra que Llora** (same items,
  its own lines, a crying dog). Its outside uses shop_blue until
  assets/buildings/licoreria.png exists (Tiles.CUSTOM_STAMPS).
- Route 2 has the rubble of Primitivo's bridge ("r" in maps), with a sign; the
  boatman and Primitivo joke about it.
- The black market vendor is now a buhonero.

### Fixed town leaders, Rubén, Crispo's pets (2026-11-02)
- Each town has a fixed leader (Data.TOWN_LEADERS): Los Próceres Ziu-Ling,
  Bello Monte Pollo, El Progreso Crispo, G8 Land El G8. When you play that
  friend, a stand-in leads the town (Data.STAND_INS): Rubén, Pollo's cousin,
  for Bello Monte, Manuel (Crispo's cousin) for El Progreso. El G8 still
  needs one, and Liandro has no town for now.
- Rubén is also an optional fight outside the leader's house for everyone but
  Pollo (map NPC field "hide_for"). His ace is his dog Valentín (trainer only).
- Crispo's pets, from his own art (tools/white_to_magenta.gd cuts sprites drawn
  on white): Bonifacio (wild on Route 2) evolves at 16 into La Misu (spooky);
  León (big dog, lv 16+, for Route 3/4 when they exist); Tuktuk is
  Crisportanque's evolution at 32.

### Los Próceres is now Avenida Unda (2026-11-02)
- The first town shows as "Avenida Unda" (Guanare's main street going north;
  it meets la Carrera 5ta at la Concha Acústica, a future legendary spot).
  Internal ids stay los_proceres / gym_proceres / badge_proceres so saves keep
  working. "Los Próceres" is free for Liandro's gym later.

### Blessing stands, one per route (decided 2026-11-02)
- Each new route gets a food vendor offering a pick of 3 blessings, like the
  arepa lady on Route 1. Route 3 (night): Rafa, the perrocalientero ("¿Con
  todo, corazón?"). Route 4: a cachapera. Later: raspadero, guarapo guy.

### M3 part 2a: Route 3, Sabana de Noche (2026-11-02)
- Bello Monte's road north (top right) opens with its chapa and leads to
  Route 3: a night map ("night": true in the map JSON tints it dark blue),
  music "Dark Forest".
- The Silbón: the first time you enter, his whistle plays (tools/
  make_whistle.py synthesizes do-re-mi-fa-sol-la-si). Close-sounding = he's
  far, nothing happens; far-sounding = he's near, curse.
- The Sayona: a step trigger at the bend ("triggers" in the map JSON). Always
  for anyone who flirted with Lubinoso (flag flirted_lubinoso), 35% otherwise,
  once per save.
- Rafa the perrocalientero: a blessing stand (Events._blessing_stand, shared
  with the arepa lady). Trainers: a coplero and a mototaxista. Night
  encounters: Ziksudo, Bonifacio, Tuteke, Brasito, León, rare La Misu...
- The road north (to Route 4) is blocked by a landslide for now (flag
  route4_open).
- Art: Rafa, the coplero, the mototaxista and La Sayona (portraits) are in.
- Jhosttyn (el Cuatrico): his door in Avenida Unda opens when you carry a
  curse, and he plays it away. The coplero hints at it. He plays the user's joropo.wav while he cures you.

### M3 part 2b: La Mata del Diablo (2026-11-03)
- Route 3's north exit leads to a clearing where El Diablo (Florentino y el
  Diablo tribute) stands in the only gap of a hedge: a short contrapunteo,
  then a battle (Zankilldor 18, Brasaurio 19, Azabache 21; Azabache is his
  horse, Espanto/Fuego, can't be caught). Tuned by simulation: a lv 18-20
  team wins often with a Water counter, rarely without; an all-Normal team
  can't. The sign hints he fears holy water.
- Beating him: "Está amaneciendo", he vanishes ("gone_after" on map NPCs),
  you get the Copla de Florentino (15% less damage taken), and Route 3 plus
  the clearing are daytime for good ("day_after" / "day_music" in the map).
  No more Sayona in daylight. Own battle music ("Dark Castle") and clearing
  music ("Tension").
- The landslide to Route 4 moved to the clearing's north exit.
- Art: El Diablo (portraits + walk sheet) and Azabache are in.

### M3 part 2c: Route 4, Montaña Baja (2026-11-03)
- The Devil's clearing now leads north to Route 4: a winding mountain road
  with boulders and pines, music "Ascension".
- The Viejo pajúo again: you tell him you fought the Devil (the user's lines,
  a nod to "Yo también canté con él"), and he doesn't believe you.
- A cachapera's blessing stand, a spring that heals your team (no Centro up
  here), and trainers: a gallero (Rockillo, Gallorock), a pajarero (Turpy,
  Periku, Plumazo) and an excursionista (Piedrolo, Vireleaf, León).
- Wild: Rockillo, Piedrolo, Turpy, Vireleaf, Plumazo, Periku, León, rare
  Gallorock and Virefox (levels 19-23).
- The road to El Progreso is closed («Obras en progreso desde 1998»; flag
  progreso_open) until M3 part 3.
- Art: the cachapera, the gallero, the pajarero and the excursionista are in.

### M3 part 3a: El Progreso (2026-11-03)
- Route 4's top leads to El Progreso, Crispo's town (town 3, gym tier 2,
  badge_progreso). Leader: Crispo, or Manuel when you play Crispo.
- Centro (new respawn point), El Portu's third branch (shop_style
  "progreso" -> PORTU3_ lines), and the leader's house (sign: "Es de zinc,
  pero es de él").
- The gas line: four people waiting at the pump. Join it (once) for the
  gasolina curse (go last next battle, then 10% faster for 3 battles).
- NPCs: an obrero on phase one since 1998, a neighbor about Crispo (only
  works out; to Crispo: "tu mamá dice que vayas a buscar trabajo").
- The road north (Route 5 / El Túnel) is closed for now (flag route5_open).
- Ideas for art: Crispo's casa de zinc and a gas station as custom building
  stamps (like La Perra que Llora); the gas line and neighbors reuse art.

### M3 part 3b: Route 5 and El Túnel (2026-11-03)
- El Progreso's road north opens with its chapa (a guard: "Órdenes de
  arriba") and climbs Route 5, "Subida a los Andes": switchbacks, pines, a
  fresas con crema blessing stand, a gocho and a ciclista. Wild lv 23-26.
- El Túnel: a cave map ("cave": true → dirt floor, dark tint, wild
  Puchamon anywhere off the road; the road is paved "P"). A camionero whose
  gas truck broke down ("si llego, se acaba la cola"). Wild lv 25-27.
- The far end of the tunnel looks out on G8 Land, closed by a landslide
  ("Pronto. Toche."; flag g8land_open) until M4.
- Art needed: the fresera, the gocho, the ciclista, the camionero.

### M4 part 1: G8 Land maps (2026-11-09)
- Built by tools/build_maps_m4.py from El G8's San Cristóbal photos; art in
  assets/buildings/g8_*.png (Tiles.CUSTOM_STAMPS).
- The tunnel's landslide is gone: El Túnel leads to **Lomas del Viento**
  (boulders, wind-type wilds lv 28-31, an excursionista and a parapentista,
  the lookout over the Sambil, and the bird lady's nest, hinting at Liandro's
  final boss).
- **San Cristóbal** (town 4, gym_tier 3, badge_g8land): El G8's house Qta.
  Paraíso is the gym (Jorge, his brother, stands in when you play El G8),
  Farmatodo is the shop (El Portu works there too, shop_style "farmatodo"),
  the Puchamon center, a pastelitos andinos blessing stand, the colector
  (fast travel to visited Guanare towns for Bs. 30; El G8 rides free), the
  Redoma Aurinegra, the stadium and a hincha, the Centro Cívico (hint at
  Crispo's ex), the CADAFE substation (hint at Pollo's boss), the Iglesia
  San José, both UCAT sites, El G8's Psychology professor (the Comegente is
  only ever mentioned, never drawn), a pimpinero and the Parque Metropolitano.
- **Chorro del Indio**: the waterfall, the statue on its trunk, a turista,
  wild lv 29-32, and the haunted forest path (closed; El G8's boss).
- Story after G8 Land: back to the Guanare part of Llanandes ("¿Cómo volví
  aquí? No creo que sea por la magia del cine"), more lore and a mini boss;
  Liandro shows up later as an almost-final boss.
- Gym sign keys are now SIGN_GYM_<LEADER> (SIGN_GYM.<leader> doubled as the
  per-character line, so playing Crispo showed his zinc-house sign elsewhere).
- Art needed: Jorge (from his photo), the chofer, the pastelera, the
  professor, the hinchas, the pimpinero, the parapentista, the turista.
