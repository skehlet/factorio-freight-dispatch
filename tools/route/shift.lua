-- Shift every player entity in a box by (dx, dy), keeping settings and circuit wires: rails,
-- signals, stops (name, limit, priority, colour, control behaviour) and combinators (control
-- behaviour). For moving a whole station with its roundabout. Sent by shift.ps1, which puts
--   local ARGS = { x0 =, y0 =, x1 =, y1 =, dx =, dy =, apply = bool }
-- in front. dx and dy must be even (rail grid). Pieces whose new spot already holds the same
-- piece are dropped (an artery straight the shift lands on). Refuses while a train is in the box.
local surf = game.surfaces.freight
local A = ARGS
local P = rcon and rcon.print or game.print
if A.dx % 2 ~= 0 or A.dy % 2 ~= 0 then P("dx and dy must be even") return end
local area = { { A.x0, A.y0 }, { A.x1, A.y1 } }
for _, t in pairs(surf.find_entities_filtered{ area = area, type = { "locomotive", "cargo-wagon" } }) do
  P(("not shifting: train %d at %d,%d is in the box"):format(t.train.id, t.position.x, t.position.y)) return
end
local ents = {}
for _, e in pairs(surf.find_entities_filtered{ area = area, force = "player" }) do
  if e.name ~= "fd-eye" and e.type ~= "character" then ents[#ents + 1] = e end
end
-- wire ids by entity type
local CIRCUIT = { defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green }
local COMB = { defines.wire_connector_id.combinator_input_red, defines.wire_connector_id.combinator_input_green,
  defines.wire_connector_id.combinator_output_red, defines.wire_connector_id.combinator_output_green }
local function ids(e)
  if e.type:find("combinator") and e.type ~= "constant-combinator" then return COMB end
  return CIRCUIT
end
local index = {}
for i, e in pairs(ents) do index[e.unit_number or ("r" .. i)] = i end
local recs = {}
for i, e in pairs(ents) do
  local r = { name = e.name, x = e.position.x, y = e.position.y, dir = e.direction, type = e.type, wires = {} }
  if e.type == "train-stop" then
    r.stop = { name = e.backer_name, limit = e.trains_limit, prio = e.train_stop_priority, color = e.color }
  end
  local cb = e.get_control_behavior and e.get_control_behavior()
  if cb then
    if e.type == "train-stop" then
      r.cb = { circuit_enable_disable = cb.circuit_enable_disable, logistic_condition = cb.logistic_condition, circuit_condition = cb.circuit_condition, send_to_train = cb.send_to_train,
        read_from_train = cb.read_from_train, read_stopped_train = cb.read_stopped_train, stopped_train_signal = cb.stopped_train_signal,
        read_trains_count = cb.read_trains_count, trains_count_signal = cb.trains_count_signal, set_trains_limit = cb.set_trains_limit,
        trains_limit_signal = cb.trains_limit_signal, set_priority = cb.set_priority, priority_signal = cb.priority_signal,
        connect_to_logistic_network = cb.connect_to_logistic_network }
    elseif e.type == "arithmetic-combinator" or e.type == "decider-combinator" or e.type == "selector-combinator" then
      r.cb = { parameters = cb.parameters }
    end
  end
  for _, id in pairs(ids(e)) do
    local c = e.get_wire_connector(id, false)
    if c then
      for _, cc in pairs(c.connections) do
        local o = cc.target.owner
        local j = index[o.unit_number]
        if j and j > i then r.wires[#r.wires + 1] = { id = id, to = j, to_id = cc.target.wire_connector_id } end
      end
    end
  end
  recs[i] = r
end
local count = {}
for _, r in pairs(recs) do count[r.name] = (count[r.name] or 0) + 1 end
local s = {} for k, v in pairs(count) do s[#s + 1] = v .. " " .. k end
P(("shift by %d,%d: %s"):format(A.dx, A.dy, table.concat(s, ", ")))
if not A.apply then P("dry run; nothing changed") return end
for _, e in pairs(ents) do if e.valid then e.destroy() end end
-- rails first, then the rest
local order = {}
for i, r in pairs(recs) do order[#order + 1] = i end
table.sort(order, function(a, b)
  local ra = recs[a].type:find("rail") and not recs[a].type:find("signal") and 0 or 1
  local rb = recs[b].type:find("rail") and not recs[b].type:find("signal") and 0 or 1
  if ra ~= rb then return ra < rb end
  return a < b
end)
local made, dropped, failed = {}, 0, 0
for _, i in pairs(order) do
  local r = recs[i]
  local x, y = r.x + A.dx, r.y + A.dy
  local same = false
  for _, o in pairs(surf.find_entities_filtered{ position = { x, y }, radius = 0.1, name = r.name }) do if o.direction == r.dir then same = true end end
  if same then dropped = dropped + 1 else
    local e = surf.create_entity{ name = r.name, position = { x, y }, direction = r.dir, force = "player", raise_built = true }
    if e then
      made[i] = e
      if r.stop then
        e.backer_name = r.stop.name
        e.trains_limit = r.stop.limit
        e.train_stop_priority = r.stop.prio
        if r.stop.color then e.color = r.stop.color end
      end
      if r.cb then
        local cb = e.get_or_create_control_behavior()
        for k, v in pairs(r.cb) do pcall(function() cb[k] = v end) end
      end
    else
      failed = failed + 1
      P(("could not place %s at %g,%g"):format(r.name, x, y))
    end
  end
end
local wired = 0
for i, r in pairs(recs) do
  for _, w in pairs(r.wires) do
    local a, b = made[i], made[w.to]
    if a and b and a.get_wire_connector(w.id, true).connect_to(b.get_wire_connector(w.to_id, true)) then wired = wired + 1 end
  end
end
P(("shifted: %d placed, %d dropped (already there), %d failed, %d wires reconnected"):format(
  #recs - dropped - failed, dropped, failed, wired))
