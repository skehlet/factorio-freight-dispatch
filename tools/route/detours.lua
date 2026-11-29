-- How roundabout are the trips trains actually make? For every train, each pair of consecutive
-- stops in its schedule (and the pad/interrupt-free wrap from last to first) is measured:
-- path length against the Manhattan distance (our arteries are N-S/E-W only, so 1.0 is
-- ideal). Sent with: .\tools\fd-rcon.ps1 -File tools\route\detours.lua
local surf = game.surfaces.freight
local stops = {}
for _, e in pairs(surf.find_entities_filtered{ type = "train-stop" }) do
  stops[e.backer_name] = stops[e.backer_name] or {}
  table.insert(stops[e.backer_name], e)
end
local function path(a, b)
  local best
  for _, d in pairs({ defines.rail_direction.front, defines.rail_direction.back }) do
    local r = game.train_manager.request_train_path{ starts = { { rail = a.connected_rail, direction = d } }, goals = { { train_stop = b } }, type = "path" }
    if r.found_path and (not best or r.total_length < best) then best = r.total_length end
  end
  return best
end
local seen, rows = {}, {}
for _, t in pairs(game.train_manager.get_trains{ surface = surf }) do
  local s = t.get_schedule()
  local names = {}
  for i = 1, s.get_record_count() do
    local r = s.get_record{ schedule_index = i }
    if r.station and stops[r.station] then names[#names + 1] = r.station end
  end
  for i = 1, #names do
    local an, bn = names[i], names[i % #names + 1]
    local k = an .. ">" .. bn
    if an ~= bn and not seen[k] then
      seen[k] = true
      local a, b = stops[an][1], stops[bn][1]
      local p = path(a, b)
      local m = math.abs(a.position.x - b.position.x) + math.abs(a.position.y - b.position.y)
      rows[#rows + 1] = { ratio = p and p / m or 99, text = ("train %3d  %-32s -> %-32s path %5s  manhattan %5d  x%.2f"):format(
        t.id, an, bn, p and math.floor(p) or "none", m, p and p / m or 99) }
    end
  end
end
table.sort(rows, function(a, b) return a.ratio > b.ratio end)
for _, r in pairs(rows) do rcon.print(r.text) end
