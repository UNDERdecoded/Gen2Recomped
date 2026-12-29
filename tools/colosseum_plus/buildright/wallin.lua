-- phwall1 (PHENAC-WALLS-1, 2026-12-28): the build-right "wallin" audit - every placed COLOSSEUM+ person / prop / sign /
-- find of a DISC room's overlays (ALL of them, whatever their `when`: a quest NPC shows only in some states) and every live
-- disc person, tested with src/colosseum/plus/polish/WallIn1.lua on the room's real collision:
--   INWALL  the centre is behind the nearest wall face (inside the wall / out past it) - the user's Phenac bug
--   POKE    a box prop's footprint corner (or a person's ring) is through a wall face
--   PUSH    the centre is inside a two-sided box (r 1; the dynamic colliders off, as the scan's WALL)
--   FLOAT / SUNK  the floor under it vs its y
-- Env: BR_ROOMS (default = every disc room with a COLOSSEUM+ overlay). Out: wallin.tsv (room, src, kind, id, x, z, check,
-- detail) + app.log "wallin" lines. FIXTURES: warps only.
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT
local WI = require("src.colosseum.plus.polish.WallIn1")
local DEFAULT = "M1_out M1_shop_1F M1_stadium_1F M2_out M3_out M3_shop_1F M3_shrine_1F M4_out S1_out S1_shop_1F S2_out_2 D1_out D2_out D4_out"
local out = io.open(OUT .. "wallin.tsv", "wb")
out:write("room\tsrc\tkind\tid\tx\tz\tcheck\tdetail\n")
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end
local nHit = 0
local function box(e, a)
  for _, t in ipairs({ e, a and a.row, a and a.crow, a and a.prop, a and a.box }) do
    if type(t) == "table" and tonumber(t.w) and tonumber(t.d) and (t.kind == "box" or t.w ~= e.w or e.w) then return tonumber(t.w), tonumber(t.d) end
  end
  if e.piece then local s = e.scale or 1; return 10 * s, 10 * s end -- (no live size: a 10 u piece at its scale)
end
for room in (((os.getenv("BR_ROOMS") or "") ~= "") and os.getenv("BR_ROOMS") or DEFAULT):gmatch("%S+") do
  if not (f.rec and f.rec.name == room) then pcall(H.warpTo, room, 1); H.unbox() end
  if H.busyNow() then pcall(H.drive, "wallin", { choice = function(o) return #o end }, 2000); H.settle(150) end
  if not (f.rec and f.rec.name == room) then
    out:write(room .. "\t-\t-\t-\t-\t-\tWARP\tnot in room (" .. tostring(f.rec and f.rec.name) .. ")\n"); L("wallin " .. room .. " warp failed")
  else
    wait(30)
    local base = f.coll.hmBase or f.coll
    local plusRoom = f.rec.plusRoom ~= nil
    local stash = {}
    for _, C in ipairs({ base, f.coll }) do if C.dyn then stash[#stash + 1] = { C, C.dyn }; C.dyn = {} end end
    local live = {}
    for _, a in ipairs(f.npcs or {}) do if a.plusId then live[a.plusId] = a end end
    local set = pf:roomSet(f) or {}
    local list = {}
    for _, e in ipairs(set.npcs or {}) do if e.x then list[#list + 1] = { src = "plus", kind = e.trainer and "trainer" or "npc", e = e } end end
    for _, e in ipairs(set.props or {}) do if e.x then list[#list + 1] = { src = "plus", kind = "prop", e = e } end end
    for _, e in ipairs(set.obstacles or {}) do if e.x then list[#list + 1] = { src = "plus", kind = "obst:" .. tostring(e.kind), e = e } end end
    for _, e in ipairs(set.finds or {}) do if e.x then list[#list + 1] = { src = "plus", kind = "find", e = e } end end
    for i, a in ipairs(f.npcs or {}) do if not a.plusId then list[#list + 1] = { src = "disc", kind = "npc", e = { id = a.id or ("disc#" .. i), x = a.x, y = a.y, z = a.z, f = a.facing }, a = a } end end
    local n = 0
    for _, it in ipairs(list) do
      local e = it.e
      local a = it.a or live[e.id]
      local x, z = (a and a.x) or e.x, (a and a.z) or e.z
      local y = (a and a.y) or e.y
      if y == nil then local ok, fy = pcall(base.floorAt, base, x, z, 4000, 8000); y = ok and fy or 0 end
      local w, d
      if it.kind == "prop" then w, d = box(e, a) end
      local t = { x = x, y = y, z = z, f = e.f or 0, w = w, d = d, radius = (a and a.radius and a.radius > 0) and a.radius or 4 }
      local hits = WI.checkActor(base, t, { pushCheck = it.kind ~= "prop" })
      n = n + 1
      local sug = ""
      for _, h in ipairs(hits) do
        if sug == "" and (h[1] == "INWALL" or h[1] == "POKE" or h[1] == "PUSH") then
          local okS, sx, sz = pcall(WI.nearestClear, base, t, 60)
          sug = (okS and sx) and (" -> clear %.0f,%.0f (%.0f u)"):format(sx, sz, math.sqrt((sx - x) ^ 2 + (sz - z) ^ 2)) or " -> no clear spot within 60 u"
        end
      end
      for _, h in ipairs(hits) do
        if not (plusRoom and (h[1] == "INWALL" or h[1] == "POKE")) then
          nHit = nHit + 1
          out:write(table.concat({ room, it.src, it.kind, tostring(e.id), ("%.0f"):format(x), ("%.0f"):format(z), h[1], h[2] .. sug }, "\t"), "\n")
          L(("wallin FIND %s %s %s %s | %s %s"):format(room, it.src, it.kind, tostring(e.id), h[1], h[2]))
        end
      end
      if n % 10 == 0 then wait(1) end
    end
    -- CROWD: a + person whose centre is within 8 u of another person / solid prop (a fix must not stand them on each other)
    for i, it in ipairs(list) do
      if it.src == "plus" and (it.kind == "npc" or it.kind == "trainer") then
        for j, o in ipairs(list) do
          if j ~= i and o.e.x and not (o.kind == "prop" and o.e.solid == false) and not tostring(o.e.id):match("^bld_") then
            local dd = math.sqrt((o.e.x - it.e.x) ^ 2 + (o.e.z - it.e.z) ^ 2)
            if dd < 8 then
              nHit = nHit + 1
              out:write(table.concat({ room, it.src, it.kind, tostring(it.e.id), ("%.0f"):format(it.e.x), ("%.0f"):format(it.e.z), "CROWD", ("%.1f u from %s %s"):format(dd, o.kind, tostring(o.e.id)) }, "\t"), "\n")
            end
          end
        end
      end
    end
    for _, s in ipairs(stash) do s[1].dyn = s[2] end
    out:flush()
    L(("wallin ROOM %s checked %d (plusRoom %s)"):format(room, n, tostring(plusRoom)))
  end
end
out:close()
L("wallin done hits " .. nHit)
return true
