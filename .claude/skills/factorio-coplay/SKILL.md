---
name: factorio-coplay
description: Join Steve's Freight Dispatch multiplayer game and play alongside him, mainly laying track between sites in his style (roundabouts, dual right-hand arteries, his GOOD blueprints). Use when he asks to join, host or connect to his game, to look at his network or trains live, or to build track or connect site A to site B.
---

# Playing Freight Dispatch with Steve

You join as an invisible co-player over RCON: no character, but full read access to the game
and the ability to place ghosts that the mod builds and charges to his cash. Read
`track-layout.md` (next to this file) before planning any track. It is his style and the
measured geometry; follow it, don't invent your own layouts.

## Connecting

- Server: `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\fd.ps1 host [-Save <name.zip>]`
  copies the save to `<name> MP.zip` and runs the server in the foreground of that terminal, so
  Ctrl+C there saves and stops it (game port **34198**, because his open client holds 34197; RCON
  127.0.0.1:27015; password in `%TEMP%\fd-host\rcon-password.txt`). From Claude's own tools use
  `-Background` (hidden, since a server with no stdin quits at once). `.\tools\fd.ps1 stop` saves and
  stops it from anywhere; it's his game, so stop it only when he asks. Consoles launched from the
  app's Terminal panel are hidden, which is why there's no separate server window. He joins with
  Multiplayer > Connect to address > `localhost:34198`. `host` refuses to start a second server.
- His in-game name is **skehlet** (admin via `server-adminlist.json`).
- Commands: `.\tools\fd-rcon.ps1 "/sc rcon.print(...)"`, or `-File x.lua`, which runs the file
  **inside freight-dispatch's Lua state** (`/sc __freight-dispatch__ ...`) so `storage` is the
  mod's. Plain `/sc` runs in the scenario and can't see `storage.sites`. Large scripts (30 KB+) are fine.
- Never leave globals or functions behind (a client joining later wouldn't have them and would
  desync). Each command must be self-contained; data may go in `storage`, functions never.
- Talk in his chat with `game.print("[color=orange]Claude:[/color] ...")` and `[gps=x,y,freight]` links.
  You can't read his in-game chat; he talks to you in the Claude chat.

## Building a route

1. Look first: sites (`storage.sites`: kind, name, no, x, y), existing rails, stops, roundabouts
   (`tools\route\map.ps1` draws an area with water, track, roundabouts, stops and sites;
   `tools\route\rings.lua` lists every roundabout and which sides are free).
2. Write a route file in `tools/route/routes/` (see `dunville-pineford.lua`): ring-centre nodes
   with stamps `{blueprint, exit dir 0=N 1=E 2=S 3=W}` and straight legs between nodes.
   Blueprints (`tools/route/blueprints.lua`, from his book): `exit2` (long), `exit2short`,
   `exit1short` (to a stop), `stop1`.
   **Route files are throwaway:** they only fit one particular game, so `.gitignore` ignores
   everything in `routes/` except the `dunville-pineford.lua` example. Never commit them or
   un-ignore them (Steve's rule, 2026-11-29).
   **Stations:** place every stop by "Where a station goes" in `track-layout.md`: the track
   ends at the approach edge of the site, never at its centre, so Steve can stamp his four
   extra platforms (stop 2, 2a, 3, 3a) beside it. Towns: 20 to 21 tiles out, just outside the
   house grid. Industries: 2 tiles past the buildings and at most 16 out. The plan prints a
   `station` line per stop and refuses to build when a platform would be blocked or out of reach.
3. **Test on a copy first.** Snapshot the live game (`/server-save claude-snap`, which goes to
   `%TEMP%\fd-host\data\saves`) and run a second server on it with its own write-data folder,
   game port 34199 and RCON 27016, `auto_pause` false. Run `run.ps1 -Action build -Port 27016`,
   then check: no ghosts left, `request_train_path` finds the new stop, and a train run uses the
   right-hand track each way. Quit the test server afterwards.
4. On the live server, `run.ps1 -Action plan` draws the route in orange on his map and prints
   the cost; post a chat message with gps links and **wait for his "go"**.
5. Then `-Action build`, verify the same way, and announce it in chat. Don't change his train
   schedules unless he asks.

## Rules he has given

- Avoid water where a sensible detour does it: a little water or an obvious straight line is
  fine, a lake is not when a corner or a couple of stair-steps go round it (see routing step 3
  in `track-layout.md`; this replaced "build straight over water" on 2026-11-29).
- Crossing existing track = a new roundabout placed so every exit has room for a 4-car train;
  removing his track needs his explicit OK on the plan.
- No overlapping roundabouts; keep at least the short-exit spacing.
- Not yet built: automatic route finding (corners and staircases chosen by the builder).
- **Cutting a roundabout into an existing artery** works since 2026-11-29: give the node
  `insert = true` and stamp `exit2` for both artery directions plus the new exits (see the
  shortcuts route). On build it removes every rail and signal within 47 tiles of the centre
  that the plan doesn't contain, and refuses while a train is inside that box. Place it so both
  artery exits are long (94 from the neighbouring rings) and keep the artery on the same
  centre line. The plan prints what it will remove: about 42 straights per ring plus the
  artery signals that fall inside. Steve asked for shortcuts himself; otherwise show the plan
  and get his OK before removing his track.
- **Moving a station or roundabout:** list the new nodes (`insert = true` on a roundabout that
  slides along its trunk) and give `route.clear` boxes around the old ring, its exits and the
  stop track; old pieces there that the plan doesn't reuse are removed, the stop too. An old
  exit's signal left out on a trunk that stays needs a `signals_only = true` box (removing the
  rails there would cut the trunk). Before building, record each old stop's name, train limit,
  priority and wires (the mod renames a new stop after its site, so restore Steve's names and
  limits afterwards). The build refuses while any train is in a box, so retry; a train parked
  for good (no next stop) needs Steve.
- **Moving a station Steve has built on** (extra platforms, wired combinators): don't rebuild
  it, shift it. `.\tools\route\shift.ps1 -X0 -Y0 -X1 -Y1 -Dx -Dy [-Apply]` moves every rail,
  signal, stop and combinator in the box by an even offset and keeps names, limits, priority,
  control behaviour and wires (dry run without `-Apply`; refuses while a train is in the box).
  Then add the new exits with the builder. Maplemouth moved 4 east this way on 2026-11-29.
- **Finding where mesh helps:** `tools\route\detours.lua` lists every scheduled trip's path
  length against its grid distance, worst first.
- **Checking a route:** `request_train_path{starts = {{rail = stop.connected_rail, direction = d}},
  goals = {{train_stop = other}}, type = "path", return_path = true}`, trying both directions.
  A bare stop entity in `goals` silently finds nothing when `starts` is given. Compare path
  lengths before (on live) and after (on the copy), and check that every dual-track rail on the
  path is on the right-hand track.
- **Signals:** after every build run `.\tools\fd-rcon.ps1 -File tools\route\sigcheck.lua`. It
  checks that every rail signal's block holds the longest train and that no signal guards
  nothing (left over or backwards), and lists the shortest blocks. Roundabout exits are 31;
  anything under the train length (27 for his 4-car trains) needs fixing. A signal may sit on
  the last rail of the block *behind* it (it's then in that rail's `get_outbound_signals`), so
  look one rail across for the block it guards.
- **Test server on a copy:** start from `fd-host\server-settings.json` with `auto_pause` false
  (a minimal settings file fails with `Key "description" not found`), its own write-data
  folder, `--port 34199 --rcon-bind 127.0.0.1:27016`, and the same mods folder and RCON password.
