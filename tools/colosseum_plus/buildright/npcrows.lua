-- townfit3 (CPLUS-TOWNFIT-3, 2026-12-28; USER BUG: "i think cail is inside of a gneerator in pyrite ... due to bad placement of
-- original models in our towns"): the build-right "npcrows" audit - EVERY person the disc can put in a room, in EVERY story
-- state, against EVERY piece of ours. The field only makes the rows its scripts show now, so an audit of the live people
-- misses the rest. This one reads, whatever the flags:
--   ROW     each spawn row of the room (f.rec.field.npcs), shown or not
--   PLACE   each spot a room script puts a row on (native 59); WALK each scripted walk target / path point (61 / 73) and the
--           straight line between the points of one function
--   WANDER  a row that walks by itself (movement type 2: field/Idle44) - its whole circle
-- against the overlay's people, props, buildings, obstacles (all lists, all `when`s, from the data and from the live models).
-- Grades: INSIDE (HIGH) the person stands in our piece; TIGHT (HIGH) under STAND u from its edge; TALK (HIGH) fewer than half
-- of the places round the person Wes can use on the disc are left; ROUTE (MED) our piece lies on a scripted walk / a wander
-- circle. Out: npcrows.tsv (room row kind x z check grade piece gap msg) and npcrows_all.tsv (every spot tested).
-- Env: BR_ROOMS (default = every disc room with an overlay). FIXTURES: warps, forced conditions.
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT
local SC = require("src.colosseum.ScriptCode")
local HG = require("src.colosseum.plus.hm.HmGround")
local Idle = require("src.colosseum.field.Idle44")
local STAND, TALK_R, WALK_R = 5, 10, 5
local PLACE, WALK, PATH_ADD, GLOBAL_MIN = 59, 61, 73, 300
pf.cond = function() return true end
pf.condWhy = function() return nil end
pf.idle = function() return false end -- (with every `when` true our own walk-in triggers and doors would fire: a scene, a warp away)
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end
local out = io.open(OUT .. "npcrows.tsv", "wb")
out:write("room\trow\tkind\tx\tz\tcheck\tgrade\tpiece\tgap\tmsg\n")
local all = io.open(OUT .. "npcrows_all.tsv", "wb")
all:write("room\trow\tchar\tkind\tx\ty\tz\tmsg\tnearest\tgap\n")

local function rooms()
  local s = os.getenv("BR_ROOMS") or ""
  if s ~= "" then local t = {}; for r in s:gmatch("%S+") do t[#t + 1] = r end; return t end
  local t = {}
  for name in pairs(pf:content().overlays or {}) do if name:sub(1, 5) ~= "plus:" then t[#t + 1] = name end end
  table.sort(t); return t
end

-- our pieces: { id, shapes, y }: colliders where they have one, else a circle / the model's own size
local function pieces()
  local list, by = {}, {}
  local function add(id, s, y) local p = by[id]; if not p then p = { id = id, shapes = {}, y = y }; by[id] = p; list[#list + 1] = p end; p.shapes[#p.shapes + 1] = s; p.y = p.y or y end
  for id, s in pairs(f.coll.dyn or {}) do add((tostring(id):gsub("^piece_", ""):gsub("^hm_", ""):gsub("_[cb]%d+$", "")), s, nil) end
  local live = {}
  for _, a in ipairs(f.npcs or {}) do
    if a.x and (a.plus or a.plusId or a.plusKind) then
      local id = tostring(a.plusId or a.name):gsub("^hm_", "")
      live[id] = true
      if (a.radius or 0) > 0 then add(id, { x = a.x, z = a.z, r = a.radius }, a.y) end
      if by[id] then by[id].y = a.y end
    end
  end
  local set = pf:roomSet(f) or {}
  for _, l in ipairs({ "npcs", "props", "obstacles" }) do
    for _, e in ipairs(set[l] or {}) do
      local id = tostring(e.id)
      -- (a thing the game did not build in this state, or one without a collider that still stands there: a generator is 12 u)
      if e.x and not by[id] and not (e.solid == false) then add(id, { x = e.x, z = e.z, r = l == "obstacles" and 12 or 5 }, e.y)
      elseif e.x and l == "obstacles" and e.kind ~= "sign" and e.kind ~= "rider" then add(id, { x = e.x, z = e.z, r = 12 }, e.y) end
    end
  end
  return list
end
-- distance from (x, z) to the edge of a shape (negative = inside)
local function gapTo(s, x, z)
  if s.r then return math.sqrt((s.x - x) ^ 2 + (s.z - z) ^ 2) - s.r end
  local dx, dz = math.max(s[1] - x, 0, x - s[3]), math.max(s[2] - z, 0, z - s[4])
  if dx == 0 and dz == 0 then return -math.min(x - s[1], s[3] - x, z - s[2], s[4] - z) end
  return math.sqrt(dx * dx + dz * dz)
end
local function gap(p, x, z) local g = 1e9; for _, s in ipairs(p.shapes) do g = math.min(g, gapTo(s, x, z)) end; return g end

local function spotsOf()
  local list, rows = {}, f.rec.field and f.rec.field.npcs or {}
  local function add(row, kind, x, y, z, line) list[#list + 1] = { row = row, kind = kind, x = x, y = y, z = z, n = rows[row], line = line } end
  for i, n in ipairs(rows) do
    if not (n[1] == 0 and n[2] == 0 and n[3] == 0) then add(i, Idle.kind(n.fl) == Idle.WANDER and "WANDER" or "ROW", n[1], n[2], n[3]) end
  end
  local vm = f.scripts and f.scripts.vm
  if vm and vm.h then
    for fn in pairs(vm.h.funcs or {}) do
      local ok, calls = pcall(SC.calls, vm.s, vm.h, fn)
      local last = {}
      for _, c in ipairs(ok and calls or {}) do
        local a, k = c.args, nil
        if c.native == PLACE or c.native == PATH_ADD then k = 3 elseif c.native == WALK then k = 4 end
        -- townfit6: WES himself (global 100): where a disc script sets him down he must stand free too - the Stand's rail office stood over one
        if c.native == PLACE and a[1] == 0 and a[2] == 100 and type(a[3]) == "number" and type(a[4]) == "number" and type(a[5]) == "number" and math.abs(a[3]) < 5000 and math.abs(a[5]) < 5000 then
          list[#list + 1] = { row = 0, kind = "WES", x = a[3], y = a[4], z = a[5], n = { id = "wes", msg = "fn " .. tostring(fn) } }
        end
        if k and type(a[2]) == "number" and type(a[k]) == "number" and type(a[k + 1]) == "number" and type(a[k + 2]) == "number" then
          local row = math.floor(a[2]) + 1
          local x, y, z = a[k], a[k + 1], a[k + 2]
          if rows[row] and row < GLOBAL_MIN and math.abs(x) < 5000 and math.abs(z) < 5000 and not (x == 0 and y == 0 and z == 0) then
            local from = c.native ~= PLACE and (last[row] or { rows[row][1], rows[row][2], rows[row][3] }) or nil
            add(row, c.native == PLACE and "PLACE" or "WALK", x, y, z, from)
            last[row] = { x, y, z }
          end
        end
      end
    end
  end
  return list
end

local total, bad = 0, 0
for _, room in ipairs(rooms()) do
  for e = 1, 6 do -- (D4_out's first arrival plays a scene that leads on: try the others)
    if f.rec and f.rec.name == room then break end
    pcall(H.warpTo, room, e); H.unbox()
  end
  if H.busyNow() then pcall(H.drive, "npcrows", { choice = function(o) return #o end }, 2000); H.settle(150) end
  if not (f.rec and f.rec.name == room) then out:write(room .. "\t-\t-\t-\t-\tWARP\tHIGH\tnot in room\t-\t-\n"); L("npcrows " .. room .. " warp failed: now in " .. tostring(f.rec and f.rec.name) .. ", busy " .. tostring(H.busyNow()))
  else
    pf.dirty = true; wait(60)
    local base = f.coll.hmBase or f.coll
    local ps, n, hits = pieces(), 0, 0
    local seen = {}
    local function free(x, y, z) -- can Wes stand there on the disc?
      local ok, fy = pcall(base.floorAt, base, x, z, y + 10, 20)
      if not ok or not fy then return false end
      local px, pz = base:pushWalls(x, fy, z, 4, 17)
      return (px - x) ^ 2 + (pz - z) ^ 2 < 0.16
    end
    for _, s in ipairs(spotsOf()) do
      local k = ("%s:%d:%.0f,%.0f"):format(s.kind, s.row, s.x, s.z)
      if not seen[k] then
        seen[k] = true; n = n + 1; total = total + 1
        local near, ng = "-", 1e9
        local rows = {}
        local function flag(check, grade, p, g) rows[#rows + 1] = { check, grade, p, g } end
        local reach = s.kind == "WANDER" and Idle.RADIUS + 4 or STAND
        for _, p in ipairs(ps) do
          if not p.y or math.abs(p.y - s.y) < 20 then
            local g = gap(p, s.x, s.z)
            if g < ng then near, ng = p.id, g end
            if g < 0 then flag("INSIDE", "HIGH", p.id, g)
            elseif g < STAND then flag("TIGHT", "HIGH", p.id, g)
            elseif g < reach then flag("ROUTE", "MED", p.id, g) end
            if s.line then
              local d = math.sqrt((s.x - s.line[1]) ^ 2 + (s.z - s.line[3]) ^ 2)
              if d < 600 then
                local m = math.max(1, math.ceil(d / 4))
                for i = 0, m - 1 do local t = i / m; local lg = gap(p, s.line[1] + (s.x - s.line[1]) * t, s.line[3] + (s.z - s.line[3]) * t)
                  if lg < WALK_R - 1 then flag("ROUTE", "MED", p.id, lg); break end end
              end
            end
          end
        end
        if s.kind ~= "WALK" then
          local d0, d1, who = 0, 0, {}
          for a = 0, 315, 45 do
            local x, z = s.x + math.sin(math.rad(a)) * TALK_R, s.z + math.cos(math.rad(a)) * TALK_R
            if free(x, s.y, z) then
              d0 = d0 + 1
              local hit
              for _, p in ipairs(ps) do if (not p.y or math.abs(p.y - s.y) < 20) and gap(p, x, z) < 4 then hit = p.id; break end end
              if hit then who[hit] = true else d1 = d1 + 1 end
            end
          end
          if d0 > 0 and d1 * 2 < d0 then local ids = {}; for id in pairs(who) do ids[#ids + 1] = id end; table.sort(ids); flag("TALK", "HIGH", table.concat(ids, ","), d1 / d0) end
        end
        local msg = tostring(s.n and s.n.msg or "-")
        for _, r in ipairs(rows) do
          hits = hits + 1; if r[2] == "HIGH" then bad = bad + 1 end
          out:write(("%s\t%d\t%s\t%.0f\t%.0f\t%s\t%s\t%s\t%.1f\t%s\n"):format(room, s.row, s.kind, s.x, s.z, r[1], r[2], r[3], r[4], msg))
        end
        all:write(("%s\t%d\t%s\t%s\t%.0f\t%.0f\t%.0f\t%s\t%s\t%.0f\n"):format(room, s.row, tostring(s.n and s.n.id), s.kind, s.x, s.y, s.z, msg, near, ng))
        if n % 40 == 0 then wait(1) end
      end
    end
    out:flush(); all:flush()
    L(("npcrows ROOM %s rows %d spots %d pieces %d findings %d"):format(room, #(f.rec.field and f.rec.field.npcs or {}), n, #ps, hits))
  end
end
out:close(); all:close()
L(("npcrows DONE spots %d HIGH %d"):format(total, bad))
