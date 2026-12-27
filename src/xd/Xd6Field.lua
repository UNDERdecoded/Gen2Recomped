-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 6 IN THE FIELD (installed into XdFieldScripts, `-- xd6`).
--
-- From start.dol (docs/xd/FORMATS.md "Round 6"):
--   * THE FLOOR'S SONG: the floor-song picker 0x8012AAF4 (Xd6Import: the first
--     row of the room whose condition is 0 or set) plays when a floor loads,
--     before its preprocess (whose 47.16 / 47.18 may still change it).
--   * the P*DA pickup scene's natives (M5_apart_1F look_pda / get_pda):
--       33.50 () -> the camera's first lens value (0x80196AF8: a float; the
--             scene keeps it in a local) / 33.44 (v) sets it back
--             (0x800EC6DC / 0x800EC7F4)
--       33.54 (mode, x, y, z, t, k) the eye move = 33.36's 0x80197BC4 + the
--             move's ease 0x801979DC(k); 33.56 (mode, rx, ry, rz, t, k) the turn
--             = 33.38's 0x80197A54 + 0x801979B4(k)
--       35.75 () -> the character's position (a vector)
--       49.16 (k) E-MAIL k arrives (0x801CF7A4: added unless it is there,
--             0x801CFF1C, + the "new mail" mark 0x804A14F0)
--       49.20 (k) the same, then the P*DA screen opens (0x8005F4C8: process 0x97)
--             - the pickup's own: Krane's first mail; the thread waits for it
--       49.18 () the P*DA screen (0x8005F4C8)
--       43.26 (item, n) the item is given (0x80121668(4, item, n)); 43.27 (item, n)
--             added (n > 0, 0x8014CAE8) / taken (n < 0, 0x8014CA5C)
--   * THE BAG and the party in battle: Battle19 (the Colosseum Snag path) reads
--     `scripts.shop`; XD's adapter gives it XdState's bag / party and XD's item
--     table (Xd6Import: common_rel's 0x28-byte item rows, Colosseum's layout), so a
--     POKe BALL from the bag SNAGS a Shadow POKeMON and the snagged one joins
--     XD's party; the Shadow Monitor's record (XdState.snags) and the Strategy
--     Memo's (XdState.met: every foe seen) are kept.
-- RECONSTRUCTED: 43.26's "obtained" line (the system message the game shows
-- is not read: the item's name and count are printed); the P*DA key (P, the
-- pad's Y, the field menu's P*DA entry) - XD opens it from its menu.

local X6 = {}

X6.PDA_FLAG = 1009 -- get_pda sets it with the P*DA (M5_apart_1F)
X6.stats = { songs = 0, mails = 0, opened = 0, given = 0, snags = 0 }

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

function X6.doc(s)
  if s._r6 == nil then s._r6 = require("src.xd.Xd6Import").load(s.f.cache) or false end
  return s._r6 or nil
end

-- ---- the floor's song (0x8012AAF4) ----------------------------------------------------------
function X6.floorSong(s, rec)
  local doc = X6.doc(s)
  local rid = rec and rec.field and rec.field.rid
  local rows = doc and doc.songs and rid and doc.songs[rid]
  if not rows then return nil end
  local St = require("src.xd.XdState")
  local XI = require("src.xd.Xd6Import")
  -- a row whose sound is not a stream is passed over (0x8012AC48 returns 0 for it)
  local list = {}
  for _, r in ipairs(rows) do list[#list + 1] = r end
  while #list > 0 do
    local r = XI.pickSong(list, function(id) return St.known(s.state, id) end)
    if not r then return nil end
    local okM, played = pcall(require("src.xd.XdMusic").play, s.f.cache, r.sound)
    if okM and played then
      s.song = r.sound
      X6.stats.songs = X6.stats.songs + 1
      s:log(("floor song %d (room %d)"):format(r.sound, rid))
      return r.sound
    end
    for i, q in ipairs(list) do if q == r then table.remove(list, i); break end end
  end
  return nil
end

-- ---- e-mail ---------------------------------------------------------------------------------
function X6.receiveMail(s, k)
  local St = require("src.xd.XdState")
  local st = s.state
  st.mail = st.mail or {}
  for _, m in ipairs(st.mail) do if m.id == k then return false end end
  st.mail[#st.mail + 1] = { id = k, new = true }
  st.dirty = true
  X6.stats.mails = X6.stats.mails + 1
  s:log(("e-mail %d received"):format(k))
  St.save(st)
  return true
end

-- ---- the P*DA screen over the field ---------------------------------------------------------
function X6.openPda(s, opts)
  local f = s.f
  if f.battle then return false end
  local ok, P = pcall(require("src.xd.XdPda").new, f, opts or {})
  if not ok or not P then s:log("P*DA: " .. tostring(P)); return false end
  local done = opts and opts.onClose
  P.onClose = function(me)
    f.battle = nil
    pcall(me.release, me)
    if done then done() end
  end
  require("src.colosseum.field.FieldBattle18").hookField(f)
  f.battle = P
  X6.stats.opened = X6.stats.opened + 1
  return true
end

function X6.hasPda(s) return require("src.xd.XdState").flag(s.state, X6.PDA_FLAG) == 1 end

-- ---- the bag adapter (Battle19 / FieldBag read scripts.shop) ---------------------------------
local Shop = {}
Shop.__index = Shop
function Shop:items()
  if self.data == nil then
    local doc = X6.doc(self.s)
    self.data = doc and doc.items and { items = doc.items } or false
  end
  return self.data or nil
end
function Shop:common() return self.s.f.events and self.s.f.events.common or nil end
-- xd20 (r21 XD-STORY): the scripts' / bag's / treasures' numbering puts the KEY ITEMS at 500+ = the item
-- table's row + 150 (rows 350.. ; checked on the disc: 507 MUSIC DISC = row 357, 511 POKe SNACK = row 361,
-- 560 BATTLE CD 27 = row 410); below 500 the number is the row
function X6.itemRow(items, id)
  if not (items and id) then return nil end
  if id >= 500 then return items[id - 150] or items[id] end
  return items[id]
end
function Shop:itemName(id)
  local d = self:items()
  local it = d and X6.itemRow(d.items, id) -- xd20 (r21)
  local s = it and self.s:text(it.n)
  if type(s) == "string" and #s > 0 then return (s:gsub("[%z\1-\31]", "")) end
  return ("ITEM %d"):format(id)
end
function Shop:price(id) local d = self:items(); local it = d and X6.itemRow(d.items, id); return it and it.p or 0 end -- xd20 (r21): key items' rows
function Shop:add(id, n)
  local bag = self.st.bag
  local v = math.max(0, (bag[id] or 0) + n)
  bag[id] = v > 0 and v or nil
  self.s.state.dirty = true
  return v
end
function Shop:save() require("src.xd.XdState").save(self.s.state) end
function Shop:martList() return nil end
function Shop:heal() for _, m in ipairs(self.st.party) do m.hp = m.max; m.status = nil end; self.s.state.dirty = true end
function Shop:keypressed() return false end
function Shop:gamepadpressed() return false end
function Shop:touchpressed() return false end
function Shop:draw() end
function Shop:update() end
function Shop:hudLine() return "XD bag: " .. tostring((function() local n = 0 for _ in pairs(self.st.bag) do n = n + 1 end return n end)()) .. " kinds" end

-- party members without a name get their species' (the Colosseum menus print m.name)
function X6.nameParty(s)
  local ok, d = pcall(require("src.xd.XdBattle").data, s.f)
  for _, m in ipairs(s.state.party or {}) do
    if not m.name and ok and d and d.xd and d.xd.species then
      local r = d.xd.species[m.species]
      local nm = r and d.common and d.common[r.n]
      m.name = nm and (nm:gsub("[%z\1-\31]", "")) or ("#" .. tostring(m.species))
    end
  end
end

function X6.shop(s)
  local st = s.state
  st.items = st.items or {}
  st.party = st.party or {}
  pcall(X6.nameParty, s)
  local sh = setmetatable({ s = s, st = nil }, Shop)
  -- the Colosseum shop's state shape, on XD's own store (shared tables: saved with xd_state.lua)
  sh.st = setmetatable({ bag = st.items, party = st.party }, { __index = function(_, k)
    if k == "money" then return st.money or 0 elseif k == "coupons" then return st.coupons or 0 end
  end, __newindex = function(_, k, v) if k == "money" or k == "coupons" then st[k] = v; st.dirty = true end end })
  return sh
end

-- xd20 (r21 XD-STORY): (pure) the segment (ax, az) -> (bx, bz) meets the rectangle (closed; a side may be 0 wide)
function X6.segCrosses(ax, az, bx, bz, x1, z1, x2, z2)
  local xmin, xmax, zmin, zmax = math.min(x1, x2), math.max(x1, x2), math.min(z1, z2), math.max(z1, z2)
  local t0, t1 = 0, 1
  local dx, dz = bx - ax, bz - az
  for _, c in ipairs({ { -dx, ax - xmin }, { dx, xmax - ax }, { -dz, az - zmin }, { dz, zmax - az } }) do
    local p, q = c[1], c[2]
    if p == 0 then
      if q < 0 then return false end
    else
      local r = q / p
      if p < 0 then if r > t1 then return false elseif r > t0 then t0 = r end
      else if r < t0 then return false elseif r < t1 then t1 = r end end
    end
  end
  return t0 <= t1
end

-- ---- natives -----------------------------------------------------------------------------------
function X6.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  local cam = cls(33)
  -- xd46s: FROM CODE 33.44's native (0x801BF7B8 .. 0x801BF820): the argument (int or float) -> f1 of 0x800EC7F4 (camera,
  -- f1, aspect, near, far kept from 0x800EC6DC) -> 0x802461D0 stores it at the CObj's +0x40 = the perspective FOVY
  -- (degrees), +0x44 the aspect. So 33.44 (v) SETS THE FIELD OF VIEW (the POKe SPOTs' wild_poke: 33.44 (30) for the
  -- arrival shot; round 6 kept it as a log). 33.50 returns that first lens value = the current FOVY (was 1.0).
  cam[50] = function()
    local c = s.cut and s.cut.cam
    local fov = (c and c.fov and math.deg(c.fov)) or s.lens6 or (s.f and s.f.camFov) or 45
    return VM.V(T.FLOAT, fov)
  end
  cam[44] = function(_, _, n)
    s.lens6 = A(n, 1)
    local c = s.cut and s.cut.cam
    if c and s.lens6 > 1 and s.lens6 < 170 then c.fov = math.rad(s.lens6) end
    return 0
  end
  if cam[36] then cam[54] = function(vm, th, n) return cam[36](vm, th, n) end end
  if cam[38] then cam[56] = function(vm, th, n) return cam[38](vm, th, n) end end
  local ch = cls(35)
  -- 35.27 (x1, z1, x2, z2, h, k): the character's MOVE crosses the rectangle (0x802A3F8C: the move's
  -- segment from its last position 0x80297724 to the current 0x80297668, the rectangle at its
  -- height). M5_out's mana_bye / agent_battle are started by it. RECONSTRUCTED as "the character
  -- ENTERED the rectangle since the last test" (outside at the previous test, inside now): a
  -- character standing in it does not fire it again (the lab's push-back scenes)
  ch[27] = function(_, _, n)
    local a = s:actorOf(n.recv)
    if not a then return 0 end
    local x1, z1, x2, z2 = A(n, 1), A(n, 2), A(n, 3), A(n, 4)
    local inX = a.x >= math.min(x1, x2) and a.x <= math.max(x1, x2)
    local inZ = a.z >= math.min(z1, z2) and a.z <= math.max(z1, z2)
    local inside = inX and inZ
    s.in27 = s.in27 or setmetatable({}, { __mode = "k" })
    local per = s.in27[a] or {}
    s.in27[a] = per
    local key = x1 .. "," .. z1 .. "," .. x2 .. "," .. z2
    local was = per[key]
    per[key] = inside
    -- xd20 (r21 XD-STORY): the move's SEGMENT (last test -> now) crossing the rectangle also fires: a rectangle
    -- of no width is a line the move must cross (M1_gym_B1 ev_emancipation: (-8.33, -12.51) .. (6.71, -12.51));
    -- the "entered" test above never saw the player inside a line
    local lp = per[key .. "p"]
    per[key .. "p"] = { a.x, a.z }
    if not inside and was == false and lp and X6.segCrosses(lp[1], lp[2], a.x, a.z, x1, z1, x2, z2) then return 1 end
    return (inside and was == false) and 1 or 0
  end
  ch[75] = function(_, _, n)
    local a = s:actorOf(n.recv)
    if not a then return VM.V(T.VECTOR, { 0, 0, 0 }) end
    return VM.V(T.VECTOR, { a.x or 0, a.y or 0, a.z or 0 })
  end
  local pda = cls(49)
  local function openWait(th, mailId)
    return s:wait(th, "menu", function(w)
      if not X6.openPda(s, { mail = mailId, onClose = function() w.closed = true end }) then w.closed = true end
    end, function(w) return w.closed end)
  end
  pda[16] = function(_, _, n) X6.receiveMail(s, A(n, 1)); return 0 end
  pda[20] = function(_, th, n)
    local k = A(n, 1)
    if not (th.xw and th.xw.kind == "menu") then X6.receiveMail(s, k) end
    return openWait(th, k)
  end
  pda[18] = function(_, th) return openWait(th, nil) end
  local pl = cls(43)
  pl[26] = function(_, th, n)
    local item, cnt = A(n, 1), math.max(1, A(n, 2))
    local sh = s.shop or X6.shop(s)
    if not (th.xw and th.xw.kind == "message") then sh:add(item, cnt); X6.stats.given = X6.stats.given + 1 end
    local ev = s.f.events
    local name = sh:itemName(item)
    return s:wait(th, "message", function(w)
      if not ev then w.closed = true; return end
      local who = s.f.names and s.f.names.player or "?"
      ev:say({ ("%s obtained %s%s!"):format(who, cnt > 1 and (cnt .. " ") or "", name) }, 2.5)
      w.t1 = s.frame + 150
    end, function(w) return w.closed or s.frame >= (w.t1 or 0) end)
  end
  pl[27] = function(_, _, n)
    local sh = s.shop or X6.shop(s)
    sh:add(A(n, 1), A(n, 2))
    return 1
  end
  for _, fn in ipairs({ 19, 20 }) do cls(45)[fn] = cls(45)[fn] or function() return 0 end end -- effects (kept quiet)
  -- class 7 (the core): ARRAYS. 7.17 (index, value) sets element `index` of the receiving
  -- array (an ARRY row, level-3 param 0x200 + row), 7.16 (index) reads it (the scripts' own
  -- use: the lab's menus store their picks with 7.17 and check_snatchmachine reads element 0
  -- with 7.16). The ARRY rows' initial values are not parsed: elements start at 0
  -- (RECONSTRUCTED); kept for the floor (a new floor starts them again).
  local ar = cls(7)
  local function arr(n)
    local r = n.recv
    local k = r and type(r.v) == "number" and r.v or 0
    s.arr6 = s.arr6 or {}
    s.arr6[k] = s.arr6[k] or {}
    return s.arr6[k]
  end
  ar[16] = function(_, _, n) return arr(n)[A(n, 1)] or 0 end
  ar[17] = function(_, _, n) arr(n)[A(n, 1)] = A(n, 2); return 0 end
  if require("src.xd.XdArr1").ON then require("src.xd.XdArr1").natives(s, nat) end -- xdarr1: class 7 FROM CODE (initial ARRY values, bounds, length / cursor); XDARR1=0 = the two above
end

-- ---- records: foes met, Shadow POKeMON snagged ------------------------------------------------
function X6.recordBattle(st, battle)
  st.met = st.met or {}
  for _, m in ipairs(battle and battle.b and battle.b.sides[2].party or {}) do
    if m.species and not st.met[m.species] then st.met[m.species] = true; st.dirty = true end
    if m.shadowId then
      st.snags = st.snags or {}
      local r = st.snags[m.shadowId] or { species = m.species, level = m.level, room = battle.f and battle.f.rec and battle.f.rec.archive, battle = battle.id }
      r.seen = true
      if m.caught then r.snagged = true end
      st.snags[m.shadowId] = r
      st.dirty = true
    end
  end
end

-- ---- install ------------------------------------------------------------------------------------
function X6.install(XS)
  if XS._xd6 then return end
  XS._xd6 = true
  pcall(function() require("src.xd.Xd8Field").install(XS) end) -- xd8: the field POKeMON's idle clip
  pcall(function() require("src.xd.Xd10Field").install(XS) end) -- xd10: the walk safety net
  pcall(function() require("src.xd.XdWalk1").install() end) -- xdwalk1: XD's walk / run speeds per 30 Hz frame (player, routes, wanderers; XD rows only)
  pcall(function() require("src.xd.Xd13Door").install(XS) end) -- xd13: doors stop / open clip / walk in / warp
  pcall(function() require("src.xd.Xd13Heal").install(XS) end) -- xd13: the POKeMON Center heal (35.101) + start.dol's message tables
  pcall(function() require("src.xd.Xd13Lift").install(XS) end) -- xd13: lifts ride with their doors (models/LiftDoors on XD's lift rows)
  pcall(function() require("src.xd.Xd14Battle").install() end) -- xd14: the sim / tutorial battles' stage (the battle runner's floor)
  pcall(function() require("src.xd.Xd15").install(XS) end) -- xd15: round 15 (battle scene alpha, opening cinematic, battle camera, sound)
  pcall(function() require("src.xd.Xd16").install(XS) end) -- xd16: round 16 (the opening's rig)
  pcall(function() require("src.xd.Xd19Audio").install(XS) end) -- xd19: sound effects (menus, P*DA, doors, lifts, 47.16 effects / cries, battle windows + cries)
  pcall(function() require("src.xd.Xd20Story").install(XS) end) -- xd20: the story's natives from 330 on
  pcall(function() require("src.xd.Xd21Box").install(XS) end) -- xd20 (r21 XD-STORY): the treasures (Xd21Box)
  pcall(function() require("src.xd.Xd21Story").install(XS) end) -- xd20 (r21 XD-STORY): EXP as XD awards it, the walk-on rows, the whiteout
  pcall(function() require("src.xd.Xd22Battle").install() end) -- xd20 (r22 XD-STORY): both sides' battle stats from their IVs / EVs / natures (DPKM rows, member records)
  pcall(function() require("src.xd.Xd22Story").install(XS) end) -- xd20 (r22 XD-STORY): round 22's story natives / repairs
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(X6.natives, s, nat)
    pcall(require("src.xd.Xd21Box").natives, s, nat) -- xd20 (r21 XD-STORY): 43.26 gives as 0x80121668 kind 4 (the disc's lines)
    pcall(require("src.xd.Xd8Field").natives, s, nat) -- xd8: the party natives (43.34 / 43.44 / 37.24-26)
    pcall(require("src.xd.Xd10Field").natives, s, nat) -- xd10: the MOVE TEACHER (40.64 and its checks)
    return nat
  end
  pcall(function() require("src.xd.XdCut1").install(XS) end) -- xdcut1: 35.50 scripted walk / run speed (0x802996B0); XDCUT50=0 = before
  pcall(function() require("src.xd.XdPlay1").install(XS) end) -- xdplay1: XD's talk test (0x802A3444) and press segment (0x8014FF50); XDPLAY1=0 = the Colosseum guess
  pcall(function() require("src.xd.XdPlay2").install(XS) end) -- xdplay2: the follower / partner characters (GIRI group 0 0x65 / 0x68 / 0x69: models 0x80151C90, talk_follower 0x8029912C); XDPLAY2=0 = before
  pcall(function() require("src.xd.XdFieldShadow1").install() end) -- xdshadow1: the field characters' cast shadows (the game's GSmodel shadow: room / follow light, 384 tex); XDFSHADOW1=0 = the port's blob
  pcall(function() require("src.xd.XdFieldLight1").install() end) -- xdlight1: the field characters lit by the room's light sets (the game never loads a character DAT's own set; 0x800EDC74); XDFLIGHT1=0 = before
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    if not s.shop then s.shop = X6.shop(s) end
    s.arr6, s.in27 = nil, nil
    if require("src.xd.XdArr1").ON then s.arr6 = require("src.xd.XdArr1").lazy(s) end -- xdarr1: arrays seeded from the room script's ARRY on first look-up
    pcall(X6.floorSong, s, rec)
    local r = oLoad(s, rec)
    pcall(X6.hookBag, s)
    pcall(function() require("src.xd.Xd7Ui").install(s.f) end) -- xd7: the talk box in the game's font / colours
    return r
  end
  local oUpd = XS.update
  XS.update = function(s, dt)
    s.state.playSeconds = (s.state.playSeconds or 0) + math.min(dt or 0, 0.25) -- the card's play time
    if s.f and s.f.events and not s.f.events._xd7box and s.f.xd7ui ~= false then pcall(function() require("src.xd.Xd7Ui").install(s.f) end) end -- xd7
    local p = s.f and s.f.player -- xd7: the walked distance -> the heart gauge's steps (Xd7Heart)
    if p and not s.f.battle then
      local q = s.lastP7
      if q and q.rec == s.f.rec then pcall(require("src.xd.Xd7Heart").step, s, math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)) end
      s.lastP7 = { x = p.x, z = p.z, rec = s.f.rec }
    end
    return oUpd(s, dt)
  end
  local oKey = XS.keypressed
  XS.keypressed = function(s, key)
    if (key == "p") and X6.hasPda(s) and not s:busy() and not (s.f.events and s.f.events.box) and not (s.f.bag and s.f.bag.ui) then
      return X6.openPda(s, {})
    end
    return oKey(s, key)
  end
  -- WALK-INTO ROWS ON AN XD FLOOR. The Colosseum field decides a method-1 row by the move
  -- CROSSING its plane (field/Cross69: Colosseum's 0x801101B4, the move raised 8.5) since
  -- the Colosseum story round 72 (KEEP_ARM off). XD's own walk-into test is not read: on the
  -- HQ Lab's exits the crossing never fires (the lobby's exit plane sits higher than the
  -- raised move), so the player stood in the doorway. An XD floor keeps the round-5 rule
  -- (touch the plane once re-armed) - RECONSTRUCTED until XD's test is read. Colosseum
  -- floors are not touched.
  local okC, C69 = pcall(require, "src.colosseum.field.Cross69")
  if okC and type(C69) == "table" and C69.owns and not C69._xd6 then
    C69._xd6 = true
    local oOwns = C69.owns
    C69.owns = function(ev, k)
      local sc = ev and ev.f and ev.f.scripts
      if sc and getmetatable(sc) == XS then return false end
      return oOwns(ev, k)
    end
  end
  -- Battle19's snag: the record (the Shadow Monitor)
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB and type(B19) == "table" and B19.snagged and not B19._xd6 then
    B19._xd6 = true
    local oSnag = B19.snagged
    B19.snagged = function(battle, m, item)
      local r = oSnag(battle, m, item)
      local sc = battle.f and battle.f.scripts
      if sc and sc._xd6shop ~= false and sc.state and battle.xd then
        X6.stats.snags = X6.stats.snags + 1
        local st = sc.state
        st.snags = st.snags or {}
        local rr = st.snags[m.shadowId or 0] or {}
        rr.species, rr.level, rr.snagged, rr.seen = m.species, m.level, true, true
        rr.room = battle.f.rec and battle.f.rec.archive
        st.snags[m.shadowId or 0] = rr
        local mems = {}; for _, mem in ipairs(st.party or {}) do mems[#mems + 1] = mem end
        for _, bx in ipairs(st.boxes or {}) do for _, mem in pairs(bx.mons or {}) do mems[#mems + 1] = mem end end -- xdpost3: a full party sends the snag to the PC (MIROR B. x2c: boxed MAKUHITA had no heart gauge -> never opened / purified)
        for _, mem in ipairs(mems) do
          if mem.shadow == m.shadowId then
            if not mem.heart then mem.heart = m.heartPts end
            mem.heartMax = mem.heartMax or m.heartPts -- xd7: the full gauge (0x8013F00C)
            if not mem.nature then mem.nature = math.random(0, 24) end -- xd7: RECONSTRUCTED (the snagged POKeMON's personality roll is not read)
          end
        end
        st.dirty = true
        pcall(require("src.xd.XdState").save, st)
      end
      return r
    end
  end
  -- the battles' records (XdBattle.start's end)
  local XB = require("src.xd.XdBattle")
  if not XB._xd6 then
    XB._xd6 = true
    local oStart = XB.start
    XB.start = function(scripts, id, done)
      return oStart(scripts, id, function(result)
        local b = scripts.f and scripts.f._xd6LastBattle
        if scripts.state then pcall(X6.recordBattle, scripts.state, b) end
        -- a lost battle leaves the party fainted: the port heals it (RECONSTRUCTED: the game's
        -- whiteout / the scripts' own loss paths are not read; a fainted party broke every later battle)
        if result ~= XB.WON and scripts.state then
          for _, m in ipairs(scripts.state.party or {}) do if m.max then m.hp = m.max; m.status = nil end end
          scripts.state.dirty = true
        end
        return done(result)
      end)
    end
    local oNew = XB.new
    XB.new = function(f, id, opts)
      local b, why = oNew(f, id, opts)
      if b then f._xd6LastBattle = b; if f.scripts and f.scripts.state then pcall(X6.recordBattle, f.scripts.state, b) end end
      return b, why
    end
  end
end

-- the field menu's P*DA entry opens XD's P*DA (FieldBag's own says "not ported")
function X6.hookBag(s)
  local bag = s.f.bag
  if not bag or bag._xd6 then return end
  bag._xd6 = true
  local FB = require("src.colosseum.field.FieldBag")
  local oKey = bag.keypressed
  bag.keypressed = function(b, key)
    local u = b.ui
    if u and u.kind == "menu" and (key == "return" or key == "space" or key == "z" or key == "kpenter") and FB.MENU[u.sel] == "PDA" then
      if X6.hasPda(s) then
        b.ui = nil
        X6.openPda(s, {})
        return true
      end
    end
    return oKey(b, key)
  end
end

return X6
