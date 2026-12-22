# Boss Checklist (Don't Starve Together)

[![Steam Workshop](https://img.shields.io/badge/Steam%20Workshop-Boss%20Checklist-1b2838?logo=steam)](https://steamcommunity.com/sharedfiles/filedetails/?id=3839193777)
[![Unique visitors](https://img.shields.io/steam/views/3839193777?label=unique%20visitors&logo=steam)](https://steamcommunity.com/sharedfiles/filedetails/?id=3839193777)

A checklist and guide book for DST bosses, inspired by Terraria's Boss Checklist.

- **Book**: press **B**, or click the book button in the bottom-right corner (left of the map button). The book opens in the centre of the screen; **Esc** closes it. In a game alone the open book pauses the world, like the Cookbook (when Autopause is on in the game's options). The key, the button and the book size (Default, or Large: as big as the Cookbook) are set by each player for themselves in the main menu (Mods → Boss Checklist → Configure Mod; the world's mod settings do not show them), and take effect the next time you join a world; every other option is set by the host.
- **Manual marking** of bosses is off by default; it can be enabled for admins or everyone in the mod settings.
- **Left page**: all 38 bosses the game's Scrapbook marks as bosses, plus 10 mini-bosses the game does not mark (Varg, Ewecus, Poison Birchnut Tree, Gingerbread Varg, Wrathful Rabbit King, Rock Master, Hound Batilisk, Deadly Brightshade, Ink Blight, Mega Blight), in progression order, with a check mark when defeated.
- **Events**: things to do once in a world, tracked like bosses: the Moon Stone ritual, a game with JIMBO, Pearl's Pearl (with a checklist of all 17 of Pearl's tasks, her friendship level and the heavy fish count, read live from the game), powering the Ancient Archive, Wagstaff's Moon Storm experiment, opening the Lunar and Shadow Rifts, and Charlie's three stage plays (The Enchanted Doll, The Pall, A Task Complete). They are always shown, never block the boss progression and are announced in chat when first done.
- **Holidays**: the game's seasonal special events (Hallowed Nights, Winter's Feast, Midsummer Cawnival and every "Year of the..."). The ones running in this world are pinned to the top of the list and marked "Now"; the others are listed last, in grey. Their page says what to do during the holiday. Holidays are never counted or marked.
- **Tabs**: the tabs on top of the book, in the style of the game's Cookbook, show everything (All) or only bosses, mini-bosses, events or holidays. Each player picks a tab for themselves. The counter at the top counts only what the tab shows.
- **Progression reveal**: defeated bosses are always shown. Of the undefeated ones, only the next two are shown (so you can skip a boss you can't reach yet; change this with **Bosses shown ahead**); the rest appear as a black silhouette with "???" until they are defeated. Mini-bosses (Spider Queen, Treeguard, Lord of the Fruit Flies and the 10 above) are always shown, in blue, and never take one of those two places (change this with **Mini-bosses**). Killing a boss out of order reveals it too. Set **Boss reveal** to **All visible** to turn this off.
- **Right page**: portrait, location and season, health and damage, respawn time, how to find or summon it, drops with chances, and tips. A page taller than the book scrolls with the mouse wheel or the arrows on its right.
- **Kill tracking**: done on the server and saved with the world. It is synced between the surface and the caves and shared with all players.

## Project layout

```
modinfo.lua                               mod metadata + config options
modmain.lua                               entry point: loads the settings, imports main/*
main/sync.lua                             defeated list: netvar to clients, shard RPCs, manual-marking RPC
main/kills.lua                            kill detection
main/events.lua                           event detection (wires up each event's `detect`)
main/hud.lua                              adds the book to the HUD, hotkey, mouse wheel
scripts/bosschecklist/bosses.lua          boss definitions (guide text, prefabs, loot tables, order)
scripts/bosschecklist/events.lua          event definitions (guide text, rewards, how each one is detected)
scripts/bosschecklist/holidays.lua        holiday definitions (which special event, what to do in it)
scripts/bosschecklist/registry.lua        lookups over the definitions: by id, by prefab
scripts/bosschecklist/defeat_rule.lua     when a boss made of several prefabs counts as defeated
scripts/bosschecklist/kind.lua            kinds of entries (boss, mini-boss, event, holiday) used by the filters and progression
scripts/bosschecklist/booklist.lua        rows of the left page, the progress counter, the filter rule (pure logic)
scripts/bosschecklist/config.lua          mod settings + "may this player mark bosses" rule
scripts/bosschecklist/codec.lua           text format of the defeated list (netvar and shard sync)
scripts/bosschecklist/progression.lua     which bosses are revealed / next / locked (pure logic)
scripts/bosschecklist/gamedata.lua        reads live game data: names, icons, scrapbook stats
scripts/bosschecklist/drops.lua           reads loot tables and words the drop amounts
scripts/bosschecklist/ui.lua              colours and helpers shared by the widgets
scripts/components/bosschecklist_tracker.lua   world component that stores and saves defeated bosses
scripts/widgets/bosschecklist_book.lua    the book: HUD button, frame, boss list
scripts/widgets/bosschecklist_tabs.lua    the tabs on top of the book
scripts/widgets/bosschecklist_scrollpage.lua  a page that scrolls when its text is too tall (right page)
scripts/widgets/bosschecklist_detail.lua  right page: one boss in detail
```

### Code conventions
- `snake_case` for variables, local functions and the functions of our own modules; `UPPER_CASE` for constants; `PascalCase` for modules and classes.
- Methods of game classes (widgets, components) are `PascalCase`, because the game calls some of them by name (`OnSave`, `OnLoad`, `GetDebugString`) and the rest should match. A leading underscore marks a private method.
- Each file has one job. Game-independent logic (`codec`, `progression`, the wording in `drops`) is kept apart from code that touches the game, so it can be read and checked on its own.
- No globals: modules are shared with `require`, settings come from `bosschecklist/config`.

### Where the data comes from
- **Names** come from `STRINGS.NAMES`, so they are translated automatically.
- **Health, damage and portraits** come from the game's Scrapbook data (`screens/redux/scrapbookdata`).
- **Drop amounts** are shown as `x2` (always 2), `x4-8` (4 always, up to 8 with luck) or `33%` (a single chance). Hover an icon for the full breakdown; `*` marks a drop with a condition.
- **Drops** are read live from the game's `LootTables`, so drop chances follow game updates. Bosses whose loot is built in code (Klaus, Ancient Fuelweaver, Frostjaw) use `extra_drops` instead.
- **Summon and tips text** is written by hand in `bosses.lua`. It was checked against the game's Lua scripts (build 762172; Winter's Feast, Frostjaw and Umbral Abomination: build 768999).

### How kills are detected
A boss counts as defeated when one of these happens:
- it fires `death`,
- it enters a stategraph state tagged `defeated` (Frostjaw),
- its `lootdropper:DropLoot` runs (Nightmare Werepig).

Klaus counts only on his second, unchained death. The Poison Birchnut Tree counts when it is chopped down while it is a monster. The Twins of Terror count once both have died; Ink Blight counts once its whole trio has died, or one of its hidden kind (`any_of`).

### How events are detected
Each event in `events.lua` has a `detect` table, and `main/events.lua` turns it into a listener on the server:
- a game event on a prefab (`moonbase` `timerdone`, `charlie_stage_post` `play_performed`), on the world itself (`forest` / `cave`: Archive power, new rifts) or on every player (`ms_endplayingbalatro`), with an optional `check` that reads the game objects;
- or a prefab appearing in the world, for rewards nothing else gives (`hermit_pearl`, `moonstorm_static_item`).

Pearl's task checklist is not an event of its own: the surface server reads her progress (`friendlevels` on `hermitcrab`) whenever it changes and sends it to clients and to the caves (`main/pearl.lua`), so it is right even for tasks done before the mod was added.

The checks read game internals (e.g. JIMBO's score, the play's script name), so they are written to answer "no" instead of failing if an update renames something; manual marking is the fallback.

## Testing locally

1. Copy or link this folder into the game's mods folder:
   `<Steam folder>\steamapps\common\Don't Starve Together\mods\BossChecklist`
   (from an admin `cmd`: `mklink /J "<that path>" "<path to this folder>"`).
2. Start DST, go to **Create Game → Mods**, and enable **Boss Checklist**. Enable caves to test shard sync.
3. Useful console commands (press `~`, and toggle to **Remote** for server commands):
   - `c_spawn("deerclops")`, then kill it with `c_select() c_sel().components.health:Kill()`
   - `print(TheWorld.components.bosschecklist_tracker:GetDebugString())`
   - `TheWorld.components.bosschecklist_tracker:ClearDefeated("deerclops")`
4. Errors are written to `Documents\Klei\DoNotStarveTogether\client_log.txt`. Search it for `bosschecklist`.

## Tests

```
lua tests/run.lua
```

Run it from the mod folder; it needs a standalone Lua (5.1 or newer) and nothing else. The tests cover the game-independent rules only:

- `test_progression` - which bosses are revealed, next, upcoming or locked in every mode
- `test_drops` - how loot tables are added up and worded (`x2`, `x4-8`, `33%`)
- `test_tracker` - recording and clearing defeats, saving, loading old saves
- `test_codec`, `test_config`, `test_names` - the list format, settings and permissions, item names
- `test_bosses` - the definitions in `bosses.lua`: required fields, order, mini-bosses, `any_of` groups
- `test_defeat_rule` - when a boss made of several prefabs counts as defeated (`require_all`, `any_of`)
- `test_booklist` - which rows each tab shows and in what order, the progress counter
- `test_events` - the definitions in `events.lua` and each event's check (Moon Stone, JIMBO, plays, rifts)
- `test_holidays` - the definitions in `holidays.lua` (every game holiday once), never tracked, translated titles

Widgets, RPCs and kill detection are not covered, because they only run inside the game. `tests/fakes.lua` holds the few fake game globals the tested modules need. The `tests` folder is not used by the game.

## Adding a boss
Add an entry to `scripts/bosschecklist/bosses.lua` and put its id in the `ORDER` list at the bottom of that file. Use the existing entries as a template; the fields are documented at the top of the file. Then run the tests: they check that the new entry is complete. Never rename an existing `id`, because ids are stored in world saves.

## Adding an event
Add an entry with `kind = "event"` and a `detect` table to `scripts/bosschecklist/events.lua` (fields are documented at the top of that file). No other code changes are needed. Add a test of its `check` to `tests/test_events.lua`.

## Adding a holiday
When the game adds a special event, add an entry to `scripts/bosschecklist/holidays.lua` and its value to `GAME_HOLIDAYS` in `tests/test_holidays.lua`. Check every line of its text against the game's scripts.

## Not done yet
- Custom book art (the mod icon `modicon.tex` is built from the game's `book_brimstone` inventory icon plus a check mark; it is stored uncompressed, because DXT compression leaves blocky edges around the check mark).
- Controller support for the book.
- Translations of the guide text.
