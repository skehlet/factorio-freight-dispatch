-- Signal check for Steve's network, sent with: .\tools\fd-rcon.ps1 -File tools\route\sigcheck.lua
-- Read-only signal check. For every rail or chain signal, find the block it guards the entrance
-- of (a connected rail whose block lists it in get_inbound_signals) and measure how far a train
-- can run in it: walk forward from that rail through rails of the same block. Flag rail signals
-- whose block can't hold the longest train, and signals that guard nothing.
local surf = game.surfaces.freight
local CONNS = { defines.rail_connection_direction.straight, defines.rail_connection_direction.left, defines.rail_connection_direction.right }
local OPPD = { [defines.rail_direction.front] = defines.rail_direction.back, [defines.rail_direction.back] = defines.rail_direction.front }
local maxlen = 0
for _, t in pairs(game.train_manager.get_trains{ surface = surf }) do
  local along = 0
  for i = 2, #t.carriages do
    local a, c = t.carriages[i - 1].position, t.carriages[i].position
    along = along + math.sqrt((a.x - c.x) ^ 2 + (a.y - c.y) ^ 2)
  end
  maxlen = math.max(maxlen, along + 6)
end
local stoprail = {}
for _, st in pairs(surf.find_entities_filtered{ type = "train-stop" }) do if st.connected_rail then stoprail[st.connected_rail.unit_number] = true end end
-- longest run forward inside the block, starting on `rail` moving towards `tdir`
local function run(rail, tdir)
  local best, stack, seen = 0, { { rail, tdir, rail.rail_length } }, {}
  while #stack > 0 do
    local q = table.remove(stack)
    local r, d, dist = q[1], q[2], q[3]
    local k = r.unit_number .. ":" .. d
    if not seen[k] and dist < 400 then
      seen[k] = true
      best = math.max(best, dist)
      if stoprail[r.unit_number] then best = math.huge end
      local any = false
      for _, c in pairs(CONNS) do
        local nr, nd = r.get_connected_rail{ rail_direction = d, rail_connection_direction = c }
        if nr and nr.is_rail_in_same_rail_block_as(r) then any = true stack[#stack + 1] = { nr, OPPD[nd], dist + nr.rail_length } end
      end
      if not any then
        local dead = true
        for _, c in pairs(CONNS) do if r.get_connected_rail{ rail_direction = d, rail_connection_direction = c } then dead = false end end
        if dead then best = math.huge end -- dead end (stop track)
      end
    end
  end
  return best
end
local function guarded(s)
  for _, r in pairs(s.get_connected_rails()) do
    for _, ib in pairs(r.get_inbound_signals()) do
      if ib == s then
        -- which way is "into the block": the end of r away from the signal
        local p = s.position
        local best
        for _, d in pairs({ defines.rail_direction.front, defines.rail_direction.back }) do
          local e = r.get_rail_end(d)
          local loc = e.location.position
          local dd = (loc.x - p.x) ^ 2 + (loc.y - p.y) ^ 2
          if not best or dd > best[1] then best = { dd, d } end
        end
        return r, best[2]
      end
    end
  end
  -- the signal may sit on the last rail of the block behind it: step across to the next rail
  for _, r in pairs(s.get_connected_rails()) do
    for _, d in pairs({ defines.rail_direction.front, defines.rail_direction.back }) do
      for _, c in pairs(CONNS) do
        local nr, nd = r.get_connected_rail{ rail_direction = d, rail_connection_direction = c }
        if nr and not nr.is_rail_in_same_rail_block_as(r) then
          for _, ib in pairs(nr.get_inbound_signals()) do if ib == s then return nr, OPPD[nd] end end
        end
      end
    end
  end
end
local short, checked, orphans, near = 0, 0, 0, {}
for _, s in pairs(surf.find_entities_filtered{ type = { "rail-signal", "rail-chain-signal" } }) do
  local r, d = guarded(s)
  local p = s.position
  if not r then orphans = orphans + 1 rcon.print(("ORPHAN %s at %.1f,%.1f"):format(s.name, p.x, p.y))
  elseif s.type == "rail-signal" then
    checked = checked + 1
    local len = run(r, d)
    if len < maxlen then short = short + 1 rcon.print(("SHORT block %.0f after rail signal at %.1f,%.1f"):format(len, p.x, p.y)) end
    near[#near + 1] = { len, ("  rail signal %7.1f,%7.1f block %.0f"):format(p.x, p.y, len) }
  end
end
rcon.print(("longest train %.0f tiles; %d rail signals checked, %d with a block shorter than a train; %d signals guarding nothing"):format(maxlen, checked, short, orphans))
table.sort(near, function(a, b) return a[1] < b[1] end)
rcon.print("shortest blocks:")
for i = 1, math.min(12, #near) do rcon.print(near[i][2]) end
