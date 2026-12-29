-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ASSET LIBRARY (assets round 2): the BUILDING ASSEMBLER (COLOSSEUM_PLUS.md 17.10).
--
-- A + room or overlay may list BUILDINGS; each is a kit shell of a town style plus kit / library pieces and
-- a DOOR HOOKUP to an interior room:
--
--   buildings = {
--     { id = "mart", style = "phenac", x, y?, z, f? (deg, the front faces +z turned by f),
--       kit = "shell_shop"?,                    -- the bk_<style> shell piece (default shell_house)
--       w?, d?, floors?, roof?, windows?, awning?, sign?,   -- overrides of the shell's kit
--       door = { at? (x along the front), to = { room, entry }, back = n, when = cond?, look = false? },
--       parts = { { piece = "theme.id", x, y?, z, f?, scale?, kit? } },   -- in the building's own frame
--       interior = { room = "plus:<id>", title?, w?, d?, dress = "<preset>" | { floor, wall, ... },
--                    base?, props?, npcs?, doors?, obstacles?, zones? },  -- generated south-open room
--     },
--   }
--
-- PlusContent expands each record at load ("-- assets2" lines): the shell and the parts become ordinary
-- `props` (ids "bld_<building>_..."), the door an ordinary + `doors` entry carrying the game's own door
-- panel (style.door: hm/HmDoor - its open / close clip and sound), and `door.back` the place Wes comes out:
-- in a + room an entry of its `entries`, in a disc room's overlay a SPOT (disc rooms keep their own entry
-- tables; a warp to a spot number lands at entry 1 and is moved to the spot on arrival, see M.installWarp).
-- An `interior` becomes its own + room record (hm/HmGround "hall": the game's interior rule 16.4a - the
-- south (camera) side a low cut wall, the doorway and a porch running into the dark, the exit on the porch,
-- going back to the building's `back`). Expansion is idempotent: generated entities are removed and made
-- again, so an editor export that wrote them is harmless.

local M = {}
M.HOLE = os.getenv("CPLUS_DOORHALL") ~= "0" -- cpdoor1: a building's doorway is a real hole in its front wall
M.PREFIX = "bld_"
M.SPOT_BASE = 200          -- overlay spot numbers start above any disc room's entry count
M.spots = {}               -- [disc room] = { [n] = { x, y, z, f } }  (filled by expansion)
M.exits = {}               -- [building id] = { x, z, f } outside its door (filled by expansion; a + room's door
                           -- `to = { room, entry, building = id }` comes out there and follows the building's moves)
M.stats = { expanded = 0, interiors = 0, spotsPlaced = 0, marts = 0 }

-- the interiors' dress presets: one disc room's atlas sub-texture per surface, by reference (hm/HmDress)
M.DRESS = {
  home_phenac = { floor = { room = "M1_houseA_1F", mat = 1, px = { 834, 514, 124, 124 }, tile = 32 },
    wall = { room = "M1_houseA_1F", mat = 1, px = { 770, 2, 124, 124 }, tile = 36 },
    band = { room = "M1_houseA_1F", mat = 1, px = { 2, 130, 100, 100 }, tile = 14, h = 7 },
    trim = { room = "M1_houseA_1F", mat = 1, px = { 130, 178, 124, 22 }, tile = 40 },
    plate = { room = "M1_houseA_1F", mat = 1, px = { 642, 322, 104, 76 }, tile = 30 } },
  pc = { floor = { room = "M1_pc_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 },
    wall = { room = "M1_pc_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 36 },
    band = { room = "M1_pc_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 16, h = 6 },
    trim = { room = "M1_pc_1F", mat = 1, px = { 130, 178, 124, 22 }, tile = 40 },
    plate = { room = "M1_pc_1F", mat = 1, px = { 258, 2, 124, 124 }, tile = 40 } },
  mart = { floor = { room = "M1_pc_1F", mat = 1, px = { 2, 258, 124, 124 }, tile = 36 },
    wall = { room = "M1_houseA_1F", mat = 1, px = { 770, 2, 124, 124 }, tile = 36 },
    band = { room = "M1_out", mat = 1, px = { 450, 225, 76, 190 }, tile = 10, h = 8 },
    trim = { room = "M1_pc_1F", mat = 1, px = { 130, 178, 124, 22 }, tile = 40 },
    plate = { room = "M1_pc_1F", mat = 1, px = { 386, 258, 124, 62 }, tile = 30 } },
  home_pyrite = { floor = { room = "M2_out", mat = 7, px = { 2, 418, 124, 92 }, tile = 36 },
    wall = { room = "M2_out", mat = 7, px = { 2, 130, 142, 118 }, tile = 36 },
    band = { room = "M2_out", mat = 7, px = { 912, 562, 110, 76 }, tile = 24, h = 8 },
    trim = { room = "M2_out", mat = 7, px = { 498, 626, 244, 60 }, tile = 40 },
    plate = { room = "M2_out", mat = 7, px = { 330, 298, 132, 84 }, tile = 24 } },
  home_wood = { floor = { room = "M3_out", mat = 1, px = { 514, 458, 124, 308 }, tile = 24 },
    wall = { room = "M3_out", mat = 1, px = { 386, 258, 74, 186 }, tile = 16 },
    band = { room = "M3_out", mat = 1, px = { 258, 742, 252, 124 }, tile = 40, h = 7 },
    trim = { room = "M3_out", mat = 1, px = { 386, 258, 74, 186 }, tile = 14 },
    plate = { room = "M1_houseA_1F", mat = 1, px = { 642, 322, 104, 76 }, tile = 30 } },
}

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end
M.copy = copy

-- local (building frame) -> world for a building at (bx, bz) turned by f degrees (FieldActor: x' = c x + s z, z' = -s x + c z)
function M.toWorld(b, lx, lz)
  local r = math.rad(b.f or 0)
  local c, s = math.cos(r), math.sin(r)
  return b.x + c * lx + s * lz, b.z - s * lx + c * lz
end
local function r1(v) return math.floor(v * 10 + 0.5) / 10 end

-- the catalog theme record of a style (for its door panel / roof)
function M.style(name)
  local okC, Catalog = pcall(require, "src.colosseum.plus.assets.Catalog")
  if not okC then return nil end
  local okS, st = pcall(function() if not Catalog.state.loaded then Catalog.load() end return Catalog.state end)
  if not okS then return nil end
  for _, th in ipairs(st.themes or {}) do if th.theme == "bk_" .. tostring(name) then return th end end
  return nil
end

-- the shell's kit overrides of a building
function M.shellKit(b, st)
  local k = {}
  for _, n in ipairs({ "w", "d", "floors", "roof", "windows", "awning", "sign", "rise", "chimney", "band", "wy",
    "wing", "setback", "terrace", "overhang", "blade", "canopy", "lit", "panel", "fh" }) do -- (round 2b: the richer shell)
    if b[n] ~= nil then k[n] = copy(b[n]) end
  end
  if b.door == false then k.door = false
  elseif type(b.door) == "table" then
    local dl = st and st.style and st.style.door
    local look = b.door.look ~= false and dl ~= nil
    k.door = { at = b.door.at or 0, open = look or nil, w = dl and dl.w or nil, h = dl and dl.h or nil }
    if look and M.HOLE and type(b.door.look) ~= "table" then local _, d = M.dims(b, st); k.door.hole = tonumber(b.door.hole) or math.max(8, math.min(24, d - 2)) end -- townfit4: door.hole = the doorway's own depth, for a building set into a wall (that wall must not cross the doorway) -- cpdoor1: a real hole in the front wall (BuildKit), this deep (polish/DoorHall's hall stands in it)
  end
  return k
end

-- the depth of a building (its shell's own when not overridden)
local function dims(b, st)
  local w, d = b.w, b.d
  if not (w and d) and st then
    for _, p in ipairs(st.list or {}) do if p.id == (b.kit or "shell_house") and p.kit then w = w or p.kit.w; d = d or p.kit.d end end
  end
  return w or 64, d or 48
end
M.dims = dims

-- expand one building into entity lists; out = { props, doors, obstacles, npcs }, entries (room) / spots (overlay)
function M.expandOne(b, rec, out)
  local st = M.style(b.style or "phenac")
  local w, d = dims(b, st)
  local y = b.y or 0
  local id = M.PREFIX .. tostring(b.id)
  if b.shell ~= false then -- kyogre5: `shell = false` - the building is its parts (a disc building by reference: Phenac's POKeMON CENTER)
  out.props[#out.props + 1] = { id = id, piece = "bk_" .. tostring(b.style or "phenac") .. "." .. tostring(b.kit or "shell_house"),
    x = b.x, y = y, z = b.z, f = b.f or 0, kit = M.shellKit(b, st), _bld = b.id }
  end
  for i, p in ipairs(b.parts or {}) do
    local x, z = M.toWorld(b, p.x or 0, p.z or 0)
    local e = { id = ("%s_p%d"):format(id, i), piece = p.piece, x = r1(x), y = y + (p.y or 0), z = r1(z), f = ((b.f or 0) + (p.f or 0)) % 360,
      scale = p.scale, kit = copy(p.kit), coll = copy(p.coll), solid = p.solid, when = copy(p.when), _bld = b.id }
    out.props[#out.props + 1] = e
  end
  local dr = b.door
  if type(dr) == "table" then
    local at = dr.at or 0
    local fx, fz = M.toWorld(b, at, d / 2 + 4)
    local door = { id = id .. "_door", x = r1(fx), y = y, z = r1(fz), r = dr.r or 7, to = copy(dr.to), when = copy(dr.when), _bld = b.id }
    door.stepIn = dr.stepIn -- polishA: B's walk-in sequence (polish/DoorStepB) on a building door that asks for it
    local dl = st and st.style and st.style.door
    if dl and dr.look ~= false then
      local px, pz = M.toWorld(b, at, d / 2 + 0.9)
      door.look = { room = dl.room, set = dl.set, x = r1(px), y = y, z = r1(pz), f = ((b.f or 0) + (dl.f0 or 0)) % 360 }
      if M.HOLE and b.shell ~= false then door.look.hole, door.look.w, door.look.h = tonumber(dr.hole) or math.max(8, math.min(24, d - 2)), dl.w, dl.h end -- cpdoor1
    end
    if type(dr.look) == "table" and dr.look.room and dr.look.set then local px, pz = M.toWorld(b, dr.look.x or at, dr.look.z or (d / 2 + 0.9)); door.look = { room = dr.look.room, set = dr.look.set, x = r1(px), y = y + (dr.look.y or 0), z = r1(pz), f = ((b.f or 0) + (dr.look.f0 or 0)) % 360 } end -- polishA: a door's own panel (a disc building by reference: its own door set, in the building's frame)
    out.doors[#out.doors + 1] = door
    do local ex, ez = M.toWorld(b, at, d / 2 + 18); M.exits[tostring(b.id)] = { r1(ex), r1(ez), (b.f or 0) % 360 } end
    -- where Wes comes out (facing away from the front)
    if dr.back then
      local ex, ez = M.toWorld(b, at, d / 2 + 18)
      local spot = { r1(ex), y, r1(ez), (b.f or 0) % 360 }
      if rec.kind == "room" then
        rec.entries = rec.entries or {}
        rec.entries[dr.back] = spot
        for i = 1, dr.back - 1 do if rec.entries[i] == nil then rec.entries[i] = rec.entries[1] or spot end end
      else
        M.spots[rec.room] = M.spots[rec.room] or {}
        M.spots[rec.room][dr.back] = spot
      end
    end
  end
end

-- where Wes comes out of a building: { x, y, z, facing } (18 u out from the door, facing away)
function M.spotOf(b)
  local st = M.style(b.style or "phenac")
  local _, d = dims(b, st)
  local at = type(b.door) == "table" and b.door.at or 0
  local ex, ez = M.toWorld(b, at, d / 2 + 18)
  return { r1(ex), b.y or 0, r1(ez), (b.f or 0) % 360 }
end

-- is an entity generated by the assembler?
function M.generated(e) return type(e) == "table" and type(e.id) == "string" and e.id:sub(1, #M.PREFIX) == M.PREFIX end

-- expand a room / overlay record in place (idempotent) -> rec
function M.expandRecord(rec)
  if type(rec) ~= "table" or (rec.kind ~= "room" and rec.kind ~= "overlay") or type(rec.buildings) ~= "table" then return rec end
  local lists = { "props", "doors", "obstacles", "npcs" }
  for _, l in ipairs(lists) do
    local keep = {}
    for _, e in ipairs(type(rec[l]) == "table" and rec[l] or {}) do if not M.generated(e) then keep[#keep + 1] = e end end
    rec[l] = keep
  end
  local out = { props = {}, doors = {}, obstacles = {}, npcs = {} }
  for _, b in ipairs(rec.buildings) do
    if type(b) == "table" and type(b.id) == "string" and type(b.x) == "number" and type(b.z) == "number" then pcall(M.expandOne, b, rec, out) end
  end
  for _, l in ipairs(lists) do for _, e in ipairs(out[l]) do rec[l][#rec[l] + 1] = e end end
  M.stats.expanded = M.stats.expanded + 1
  return rec
end

-- the generated interior rooms of a record's buildings -> list of room records
function M.interiors(rec)
  local list = {}
  if type(rec) ~= "table" or type(rec.buildings) ~= "table" then return list end
  local outerRoom = rec.kind == "room" and rec.id or rec.room
  for _, b in ipairs(rec.buildings) do
    local it = type(b) == "table" and b.interior
    if type(it) == "table" and type(it.room) == "string" then
      local w, d = it.w or 140, it.d or 100
      local porch = 28
      local dress = type(it.dress) == "table" and copy(it.dress) or copy(M.DRESS[it.dress or "home_phenac"] or M.DRESS.home_phenac)
      local back = b.door and b.door.back or 1
      local r = {
        kind = "room", id = it.room, base = it.base or "M1_houseA_1F", title = it.title or tostring(b.id):upper(),
        entries = { { 0, 0, d / 2 - 8, 180 } },
        ground = { kind = "hall", x0 = -w / 2, z0 = -d / 2, x1 = w / 2, z1 = d / 2, wallH = it.wallH or 32,
          south = { h = 9, gaps = { { -16, 16 } }, porch = porch }, dress = dress, plates = copy(it.plates), walls = copy(it.walls),
          exitMark = copy(it.exitMark ~= nil and it.exitMark or rec.exitMarks) }, -- polish4: the way out framed and lit (polish/PolishExit) where the town asks
        props = copy(it.props) or {}, npcs = copy(it.npcs) or {}, obstacles = copy(it.obstacles) or {}, zones = copy(it.zones) or {},
        doors = { { id = "exit", x = 0, y = 0, z = d / 2 + porch - 6, r = 10, to = { room = outerRoom, entry = back } } },
        -- (a disc town's overlay: entry 1 of the disc room + the arrival spot `at` outside the door - PlusField's round-8 rule)
        _generated = b.id,
      }
      if rec.kind == "overlay" then
        local sp = M.spotOf(b)
        r.doors[1].to = { room = outerRoom, entry = 1, at = { sp[1], sp[3], sp[4] } }
      end
      for _, dd in ipairs(it.doors or {}) do r.doors[#r.doors + 1] = copy(dd) end
      list[#list + 1] = r
      M.stats.interiors = M.stats.interiors + 1
    end
  end
  return list
end

-- validate a record's buildings -> list of messages (PlusContent adds them to its errors)
function M.validate(rec, file)
  local errs = {}
  if type(rec) ~= "table" or rec.buildings == nil then return errs end
  local function err(p, s) errs[#errs + 1] = ("%s: buildings%s: %s"):format(file or "?", p, s) end
  if type(rec.buildings) ~= "table" then err("", "a list"); return errs end
  local seen = {}
  for i, b in ipairs(rec.buildings) do
    local at = ("[%d]"):format(i)
    if type(b) ~= "table" then err(at, "a table") else
      if type(b.id) ~= "string" or not b.id:match("^[%a_][%w_]*$") then err(at .. ".id", "an id") elseif seen[b.id] then err(at .. ".id", "duplicate " .. b.id) else seen[b.id] = true end
      if type(b.x) ~= "number" or type(b.z) ~= "number" then err(at, "x and z") end
      if b.style ~= nil and not M.style(b.style) then err(at .. ".style", "no building kit theme bk_" .. tostring(b.style)) end
      if b.door ~= nil and b.door ~= false then
        if type(b.door) ~= "table" or type(b.door.to) ~= "table" or type(b.door.to.room) ~= "string" then err(at .. ".door", "{ to = { room, entry }, back = n }") end
        if type(b.door) == "table" and b.door.back ~= nil and (type(b.door.back) ~= "number" or b.door.back < 1 or b.door.back % 1 ~= 0) then err(at .. ".door.back", "an entry / spot number") end
      end
      for j, p in ipairs(type(b.parts) == "table" and b.parts or {}) do
        if type(p) ~= "table" or type(p.piece) ~= "string" or not p.piece:match("^[%a_][%w_]*%.[%a_][%w_]*$") then err(at .. (".parts[%d]"):format(j), "{ piece = \"theme.id\", x, z }") end
      end
      if b.interior ~= nil and (type(b.interior) ~= "table" or type(b.interior.room) ~= "string" or b.interior.room:sub(1, 5) ~= "plus:") then err(at .. ".interior", "{ room = \"plus:<id>\", ... }") end
    end
  end
  return errs
end

-- ---- run time ------------------------------------------------------------------------------------
M.state = { field = nil, pending = nil }

-- a warp to a disc room's SPOT (an overlay building's `back`): the field loads entry 1, the spot is applied
-- on arrival (PlusField's warp is wrapped once)
function M.installWarp()
  local okP, PF = pcall(require, "src.colosseum.plus.PlusField")
  if not okP or type(PF) ~= "table" or PF._assets2Warp then return end
  PF._assets2Warp = true
  local orig = PF.warp
  PF.warp = function(self, room, entry, ...)
    local sp = M.spots[room] and M.spots[room][entry]
    if sp then
      M.state.pending = { room = room, spot = sp, t = 0 }
      return orig(self, room, 1, ...)
    end
    M.state.pending = nil
    return orig(self, room, entry, ...)
  end
end

-- p.mart(n) for + scripts: the disc's own mart n (FieldShop's windows) opened by a + clerk; the script waits
-- (another module may have put its own `start` on the session's runner instance - models/BoxOpen11 does - so the
-- running session's runner is wrapped too, once, besides the class)
M.MART_QUESTS = { towns2 = true }
function M.wrapStart(owner)
  local start = owner.start
  owner.start = function(self, ref, opts)
    opts = opts or {}
    local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
    local q = ns and self.content and self.content.quests and self.content.quests[ns]
    local fn = opts.fn or (q and q.scripts and q.scripts[name])
    M.stats.starts = (M.stats.starts or 0) + 1
    -- only the quests that sell (others keep opts untouched: models/BoxOpen11 reads `opts.fn` as "not a trigger")
    if type(fn) == "function" and q and (M.MART_QUESTS[ns] or q.martApi == true) then
      M.stats.wrapped = (M.stats.wrapped or 0) + 1
      local o = {}
      for k, v in pairs(opts) do o[k] = v end
      o.fn = function(p, arg)
        p.mart = function(n) return M.openMart(p, n) end
        p.pc = function() return M.openPC(p) end -- kyogre5: the POKeMON storage PC from a + script (HOLLOWMERE's nurse)
        return fn(p, arg)
      end
      opts = o
    end
    return start(self, ref, opts)
  end
end
function M.installScript()
  local okS, PS = pcall(require, "src.colosseum.plus.PlusScript")
  if not okS or type(PS) ~= "table" or not PS.Runner then return end
  if not PS.Runner._assets2 then PS.Runner._assets2 = true; M.wrapStart(PS.Runner) end
  local okB, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  local r = okB and Boot.active and Boot.active.runner
  if r and rawget(r, "start") and not rawget(r, "_assets2") then rawset(r, "_assets2", true); M.wrapStart(r) end
end

function M.openMart(p, n)
  local f = M.state.field
  local shop = f and f.scripts and f.scripts.shop
  if not shop then return false end
  shop.ui = { kind = "mart", sel = 1, top = 1, t = 0, mart = tonumber(n) or 1 }
  shop.ui.list = shop.martList and shop:martList(shop.ui.mart) or {}
  M.stats.marts = M.stats.marts + 1
  for _ = 1, 60 * 60 * 10 do
    if not (shop.ui and shop.ui.kind == "mart") then break end
    p.wait(0)
  end
  return true
end

-- kyogre5: the field's own PC (POKeMON storage: field/FieldShop openPC), waited on like the mart
function M.openPC(p)
  local f = M.state.field
  local shop = f and f.scripts and f.scripts.shop
  if not (shop and shop.openPC) then return false end
  shop:openPC()
  M.stats.pcs = (M.stats.pcs or 0) + 1
  for _ = 1, 60 * 60 * 10 do
    if not (shop.ui and shop.ui.kind == "pc") then break end
    p.wait(0)
  end
  return true
end

-- per frame (assets/PiecesField.tick): the field for p.mart, a pending spot
-- round 2b: a wide water surface (a sea: an hm obstacle `water` with r >= 200) is never dropped by the field's
-- CHARACTER DISTANCE (its actor stands at the disc's far-away centre - the sea vanished from Saltwind's view)
M.WIDE_WATER = 200
function M.installLod()
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if type(Gfx) ~= "table" or type(Gfx.lodSkip) ~= "function" or Gfx._assets2Lod then return end
  Gfx._assets2Lod = true
  local o = Gfx.lodSkip
  Gfx.lodSkip = function(a, ...)
    local ob = type(a) == "table" and a.hmObstacle
    if ob and (ob.kind == "water" or ob.kind == "deep") and ((ob.def and ob.def.r) or 0) >= M.WIDE_WATER then return false end
    return o(a, ...)
  end
end

function M.tick(f)
  M.state.field = f
  pcall(M.installLod)
  pcall(M.installScript) -- (cheap when done; installWarp: spot numbers - the data uses `to.at` instead)
  local pd = M.state.pending
  if pd and f and f.rec and f.player then
    if f.rec.name == pd.room then
      local s = pd.spot
      local pl = f.player
      local y = f.coll and f.coll.floorAt and f.coll:floorAt(s[1], s[3], (s[2] or 0) + 20, 40)
      pl.x, pl.z = s[1], s[3]
      pl.y = type(y) == "number" and y or (s[2] or pl.y)
      pl.facing = s[4] or pl.facing
      f.camTarget = { pl.x, pl.y + 9, pl.z }
      if f.partner then f.partner.x, f.partner.y, f.partner.z = pl.x, pl.y, pl.z + 6 end
      M.state.pending = nil
      M.stats.spotsPlaced = M.stats.spotsPlaced + 1
    else
      pd.t = (pd.t or 0) + 1
      if pd.t > 60 * 20 then M.state.pending = nil end
    end
  end
end

-- the editor's template list (assets/PropsBrowser BUILDINGS page): style x shell
function M.templates()
  local out = {}
  local okC, Catalog = pcall(require, "src.colosseum.plus.assets.Catalog")
  if not okC then return out end
  for _, e in ipairs(Catalog.all()) do
    if e.def.kit and e.def.kit.shape == "shell" then out[#out + 1] = { style = e.theme.theme:sub(4), kit = e.def.id, ref = e.ref, title = e.def.title } end
  end
  return out
end

return M
