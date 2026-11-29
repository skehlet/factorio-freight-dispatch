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
   (render an ASCII map of the area; see how earlier sessions did it in `tools/route/`).
2. Write a route file in `tools/route/routes/` (see `dunville-pineford.lua`): ring-centre nodes
   with stamps `{blueprint, exit dir 0=N 1=E 2=S 3=W}` and straight legs between nodes.
   Blueprints (`tools/route/blueprints.lua`, from his book): `exit2` (long), `exit2short`,
   `exit1short` (to a stop), `stop1`.
   **Route files are throwaway:** they only fit one particular game, so `.gitignore` ignores
   everything in `routes/` except the `dunville-pineford.lua` example. Never commit them or
   un-ignore them (Steve's rule, 2026-11-29).
   **Industry stops:** the stop track ends 74 tiles from the ring centre, and ending it at a
   mine's or plant's centre runs into the site buildings (drills, generators; the plan reports
   them as BLOCKED). Measure the buildings' bounding box first and pull the ring back so the
   track ends a few tiles short of them but the stop is still inside the catchment ring (18
   tiles for industries). Ashby needed 12 tiles back, Highwood 8.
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

- Build straight over water (landfill is automatic); don't route around lakes.
- Crossing existing track = a new roundabout placed so every exit has room for a 4-car train;
  removing his track needs his explicit OK on the plan.
- No overlapping roundabouts; keep at least the short-exit spacing.
- Not yet built: automatic route finding (corners and staircases chosen by the builder), and
  crossings. Both were discussed as the way to generalise this.
