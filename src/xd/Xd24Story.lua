-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 24 (XD-STORY): THE COMMON SCRIPT, THE TV MESH, PRIZE MONEY, THE ROW'S WHITEOUT BYTE, FOE NATURES
-- (installed by Xd22Story `-- xd20 (r24 story)`; the data: Xd24StoryImport, cache v24). No game data here.
--   * 0.142 (id, args ...) runs the COMMON SCRIPT's function id % 0x10000 (id 0x0596xxxx: common_rel's own TCOD)
--     with the caller's other arguments, and the caller waits for its end (RECONSTRUCTED: the wait - every caller
--     on the disc goes on only after the function's work: tv_flag_check, watch_common_news). The common script runs
--     on a VM of its own with the room's natives; its character values name ITS character table (the room's
--     table is swapped in while it steps).
--   * modify_floor: the floor load's call (the function's name; Colosseum's "Modify") is run at load for the rooms
--     whose modify_floor drives a TV (0.142 / 38.50) - the TV screensavers (tv_flag_check). Other rooms' modify_floor
--     stay unrun as before (RECONSTRUCTED scope: the port never ran it; the TV rooms only, to keep the rest as played).
--   * THE TV MESH: 0x800F89F4 binds the movie's render target to every DObj's first TObj of the object the TV row's
--     +0x08 names (38.34) / 38.50's model argument - a ROOM SET (id & 0xFFFF = 0x1000 + k). The v24 import gives a TV
--     room's static sets materials of their own (rec.sets114); the movie's current frame becomes those parts'
--     image (and the 38.34 movie is no longer drawn over the view when it is on the mesh). Screensavers are drawn.
--   * PRIZE MONEY (0x8021A790): factor x the highest foe level x the class PAY (trainer +0x05, the class table's
--     u16) x the player's multiplier (1 - the hold effect is not ported in XD); factor 4 when the battle kind's
--     flag +0x0A is set (the prize then goes to a running total 0x801C8128 - not paid to the wallet, logged), else 1
--     for one trainer a side (the style's +0x02), 2 for more. Paid at the battle's end with fight text 20023
--     (codes 0x13 the player, 0x2F / 0x4B the prize) before the closing "finish".
--   * THE WHITEOUT: the battle row's byte +0x04 (0x801F16B8) replaces round 23's guess (Xd23Story.rowWhiteout).
--   * FOE NATURES: the deck row's (+0x1E >> 3) & 0x1F (Xd22Battle.row's rule) for the foes' stats.

local M = { ON = true }
M.COMMON_GROUP = 0x0596
M.TEXT_PRIZE = 20023
M.CROSSING = { [0] = "D6_out_foot", [1] = "M6_out" } -- 38.63's two callers' far sides (RECONSTRUCTED)
M.CROSSING_ENTRY = 1
M.CODE = { PLAYER = 0x13, PRIZE = 0x4B, PRIZE2 = 0x2F }
M.stats = { calls = 0, done = 0, modify = 0, bound = 0, frames = 0, paid = 0, total = 0, banked = 0, natures = 0, wo = 0 }

local function num(v) return v and type(v.v) == "number" and v.v or 0 end
local function A(n, k) return num(n and n.top and n.top(k)) end

function M.doc(f)
  if not f then return nil end
  if f._xd24 == nil then f._xd24 = require("src.xd.Xd24StoryImport").load(f.cache) or false end
  return f._xd24 or nil
end

-- ---- prize ------------------------------------------------------------------------------------
-- (pure) the prize of a won battle: amount, banked (nil when the tables are missing)
function M.prize(doc, row, class, levels, mult)
  if not (doc and doc.pay and row) then return nil end
  local pay = doc.pay[class or -1] or 0
  local maxLv = 0
  for _, lv in ipairs(levels or {}) do if lv > maxLv then maxLv = lv end end
  local kind = doc.kinds and doc.kinds[row.kind or -1]
  local bank = kind and kind.bank or false
  local factor
  if bank then factor = 4 else
    local st = doc.styles and doc.styles[row.style or -1]
    factor = (st and (st.trainers or 1) > 1) and 2 or 1
  end
  return factor * maxLv * pay * (mult or 1), bank
end

-- (pure) a trainer row's class (the import's u16 +0x04: +0x04 the Shadow mask, +0x05 the class)
function M.classOf(t) return t and t.class and t.class % 256 or nil end

function M.pay(app)
  local f = app.f
  local doc = M.doc(f)
  local row = app.xdBattle
  local foe = app.xdFoe
  if not (doc and row and foe and foe.row) then return end
  local levels = {}
  local side = app.b and app.b.sides and app.b.sides[2]
  for _, m in ipairs(side and side.party or {}) do levels[#levels + 1] = m.level or 0 end
  local prize, bank = M.prize(doc, row, M.classOf(foe.row), levels, 1)
  local sc = f and f.scripts
  if not prize or prize <= 0 then return end
  if bank then
    M.stats.banked = M.stats.banked + prize
    local okB, tot = pcall(function() return require("src.xd.XdPost6").bank((sc and sc.state) or require("src.xd.XdState").get(), prize) end) -- xdpost6: 0x801C8128 = value 793 (the knockout prize total)
    if sc and sc.log then pcall(sc.log, sc, ("xd24 prize %d banked (battle kind %s: the running total, not the wallet) -> total %s"):format(prize, tostring(row.kind), tostring(okB and tot))) end -- xdpost6: + total
    return
  end
  local St = require("src.xd.XdState")
  local st = sc and sc.state or St.get()
  st.money = math.min(9999999, (st.money or 0) + prize)
  st.dirty = true
  M.stats.paid, M.stats.total = M.stats.paid + 1, M.stats.total + prize
  if sc and sc.log then pcall(sc.log, sc, ("xd24 prize $%d (class %s pay %s, levels max, battle %s): money now %d"):format(prize, tostring(M.classOf(foe.row)), tostring(doc.pay[M.classOf(foe.row)]), tostring(app.id), st.money)) end
  local q = app.queue
  if type(q) == "table" then
    local at = #q + 1
    for i = #q, 1, -1 do if q[i].t == "finish" then at = i; break end end
    local name = (St.playerName and St.playerName(st, f and f.cache)) or "MICHAEL"
    table.insert(q, at, { t = "msg", id = M.TEXT_PRIZE, vars = { [M.CODE.PLAYER] = name, [M.CODE.PRIZE] = tostring(prize), [M.CODE.PRIZE2] = tostring(prize) } })
  end
end

-- xd20 (r25 story): Battle19 / Battle20 REDEFINE BA:next when they load (at the first battle, after this install), which
-- dropped the wrapper - the prize was never paid. The wrapper is put back on top whenever it is not the current BA.next
-- (each XD battle built: XdBattle.new below).
function M.ensurePrize()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA.next ~= M._prizeNext then BA._xd24prize = nil; M.installPrize() end
end
function M.installPrize()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._xd24prize then return end
  BA._xd24prize = true
  local orig = BA.next
  M._prizeNext = function(self, ...)
    local r = orig(self, ...)
    local e = rawget(self, "cur") or self.cur
    if M.ON and e and e.t == "end" and e.result == "won" and rawget(self, "xdBattle") and not rawget(self, "_paid24") then
      rawset(self, "_paid24", true)
      local ok, err = pcall(M.pay, self)
      if not ok then M.stats.error = tostring(err) end
    end
    return r
  end
  BA.next = M._prizeNext
end

-- ---- foe natures --------------------------------------------------------------------------------
-- (pure) the nature of a deck row's +0x1E byte (nil when out of range)
function M.natureOf(b1e)
  if type(b1e) ~= "number" then return nil end
  local n = math.floor(b1e / 8) % 32
  return n <= 24 and n or nil
end

function M.installNatures()
  local XB = require("src.xd.XdBattle")
  if XB._xd24nat then return end
  XB._xd24nat = true
  local oT = XB.trainer
  XB.trainer = function(d, deckNo, idx)
    local out = oT(d, deckNo, idx)
    if not (M.ON and out and out.party and d and d.xd) then return out end
    local doc = d.f24 and M.doc(d.f24) or d._xd24doc
    local name = d.xd.deckIds and d.xd.deckIds[deckNo]
    local tails = doc and doc.deckTail and name and doc.deckTail[name]
    local deck = name and d.xd.decks and d.xd.decks[name]
    local t = deck and deck.trainers and deck.trainers[idx]
    if not (tails and t) then return out end
    local i = 0
    for k6, p in ipairs(t.mons or {}) do
      local m, row = deck.mons[p], p
      local sh = XB.isShadowSlot(t, k6 - 1) and XB.shadowOf(d, deckNo, p) or nil
      if sh and sh.row.mon and deck.mons[sh.row.mon] then m, row = deck.mons[sh.row.mon], sh.row.mon end
      if m then
        i = i + 1
        local src = out.party[i]
        local tl = tails[row]
        local nat = tl and M.natureOf(tl[1])
        if src and nat then src.nature = nat; M.stats.natures = M.stats.natures + 1 end
        if src and tl and tl[1] then local gb = math.floor(tl[1] / 2) % 4; src.gender = (gb == 0 and "m") or (gb == 1 and "f") or false end -- xd20 (r28 menus): the deck row's gender bits ((+0x1E >> 1) & 3, 0x8028BAE8): 0 male, 1 female, else none (the HP box's byte +0x28)
        if src and sh and src.gender == nil then src.gender = require("src.xd.Xd50Hud").shadowGender(d, m.sp, sh.id) end -- xd50m: a Shadow POKeMON's story row has +0x1E / +0x1F = 0 (no tail): its gender from a PID-like roll on the species' ratio (Dolphin d395g1: SWELLOW female; the port drew every one male)
      end
    end
    return out
  end
  local oNew = XB.new -- xd20 (r25 story): the prize wrapper back on top of BA.next for each battle (see M.ensurePrize)
  XB.new = function(...) local b, e = oNew(...); pcall(M.ensurePrize); return b, e end
  local oData = XB.data
  XB.data = function(f, ...)
    local d = oData(f, ...)
    if type(d) == "table" and f then d._xd24doc = M.doc(f) end
    return d
  end
end

-- ---- the whiteout byte ----------------------------------------------------------------------------
-- (pure) true / false from the row's +0x04, nil when the cache has none
function M.rowWhiteout(doc, id)
  local v = doc and doc.wo and doc.wo[id]
  if v == nil then return nil end
  return v ~= 0
end

-- ---- the common script ------------------------------------------------------------------------------
function M.commonVm(s, nat)
  if s.cvm24 ~= nil then return s.cvm24 or nil end
  s.cvm24 = false
  local bytes = require("src.xd.Xd24StoryImport").loadCommon(s.f and s.f.cache)
  if not bytes then return nil end
  local VM = require("src.xd.XdScriptVM")
  local vm = VM.new(bytes, { natives = nat or s:natives(), name = "common", log = function(l) if s.log then pcall(s.log, s, "[common] " .. l) end end })
  s.cvm24 = vm or false
  return vm
end

-- run fn on the common VM with the room's script swapped for the common one (its character table)
local function asCommon(s, vm, fn)
  local sc0 = s.sc
  s.sc = vm.sc
  local ok, r = pcall(fn)
  s.sc = sc0
  if not ok then error(r, 0) end
  return r
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local C = require("src.xd.XdScriptCode")
  nat[0] = nat[0] or {}
  nat[0][142] = function(vm, th, n)
    if not M.ON then return 0 end
    local child = th.c24
    if child then
      if child.done then th.c24 = nil; M.stats.done = M.stats.done + 1; return 0 end
      return VM.BLOCK
    end
    local id = A(n, 1)
    if math.floor(id / 65536) ~= M.COMMON_GROUP then
      if s.log then pcall(s.log, s, ("xd24 0.142 id 0x%X not a common function (logged)"):format(id)) end
      return 0
    end
    local cvm = M.commonVm(s, nat)
    if not cvm then
      if not s.warn24 and s.log then s.warn24 = true; pcall(s.log, s, "xd24 0.142: no common script in this cache (re-import, cache 24)") end
      return 0
    end
    local fn = cvm.sc.funcs[id % 65536 + 1]
    if not fn then return 0 end
    -- the argument count: the caller's next instruction pops them (0.142's own id included)
    local code = vm and vm.sc and vm.sc.code
    local nw = code and code[th.pc + 1]
    local cnt = 1
    if nw then local op, sub = C.split(nw); if op == C.OP.POP then cnt = sub end end
    local args = {}
    for k = 2, cnt do args[#args + 1] = VM.copy(n.top(k)) end
    M.stats.calls = M.stats.calls + 1
    if s.log then pcall(s.log, s, ("xd24 0.142 common %s (%d arg(s))"):format(tostring(fn.name), #args)) end
    local t = cvm:spawn(fn.at, args)
    t.tag = "common " .. tostring(fn.name)
    asCommon(s, cvm, function() cvm:step(t, VM.STEP_CAP) end)
    if t.done then M.stats.done = M.stats.done + 1; return 0 end
    th.c24 = t
    return VM.BLOCK
  end
  -- 38.63 (k): the ROBO KYOGRE crossing (0x801C17D4 -> 0x800A6D2C: k kept at r13 - 0x53B4, then the special
  -- floor 0x3A9 - a module of its own with model file 0x1B87, not ported): the scene's floor change to the far side.
  -- RECONSTRUCTED destinations from the two callers: k = 0 (GATEON's pier, M6_out ev_mechakyogre) -> CITADARK ISLE's
  -- foot (D6_out_foot), k = 1 (D6_out_foot) -> the port (M6_out); entry 1; the crossing's own scene is not shown.
  nat[38] = nat[38] or {}
  nat[38][63] = function(_, th, n)
    if not M.ON then return 0 end
    local k = A(n, 1)
    local want = M.CROSSING[k]
    local rid
    for _, rec in ipairs(s.f and s.f.index and s.f.index.rooms or {}) do if (rec.archive or rec.name) == want and rec.field and rec.field.rid then rid = rec.field.rid end end
    if s.log then pcall(s.log, s, ("xd24 38.63 (%d): the ROBO KYOGRE crossing -> %s (floor %s)"):format(k, tostring(want), tostring(rid))) end
    do local K45 = require("src.xd.Xd45Kyogre"); if K45.ON and not s.floorAsked and K45.begin(s, k) then s.floorAsked = true; M.stats.crossings = (M.stats.crossings or 0) + 1; th.done = true; return VM.BLOCK end end -- xd45s: the crossing scene (floor 0x3A9, src/xd/Xd45Kyogre: its own floor change at the end)
    if not rid then return 0 end
    M.stats.crossings = (M.stats.crossings or 0) + 1
    if not s.floorAsked then
      s.floorAsked = true
      s.stats.floors = s.stats.floors + 1
      s:floorChange(rid, M.CROSSING_ENTRY)
    end
    th.done = true
    return VM.BLOCK
  end
  nat[38][30] = function(_, _, n) -- (a, fn): the next floor's arrival function (0x8011E954: +0x2C = a, +0x28 = fn) - logged
    if s.log then pcall(s.log, s, ("xd24 38.30 (%d, 0x%X): the arrival's common function (logged)"):format(A(n, 1), A(n, 2))) end
    return 0
  end
  -- the TV natives: the movie on the TV set's parts
  local o34, o50 = nat[38][34], nat[38][50]
  if o34 then
    nat[38][34] = function(vm, th, n)
      local r = o34(vm, th, n)
      pcall(function()
        local XM = require("src.xd.Xd22Movie")
        local doc = XM.doc(s.f)
        local rid = s.rec and s.rec.field and s.rec.field.rid
        local row = doc and doc.tv and XM.tvRow(doc.tv[rid], A(n, 1))
        if row and s.movie22 then M.bind(s, "movie22", row.model) end
      end)
      return r
    end
  end
  if o50 then
    nat[38][50] = function(vm, th, n)
      local r = o50(vm, th, n)
      pcall(M.bind, s, "tv22", A(n, 4))
      return r
    end
  end
end

-- ---- the TV mesh ----------------------------------------------------------------------------------------
-- (pure) the room material numbers of set k in rec.sets114
function M.setMaterials(rec, k)
  for _, r in ipairs(type(rec) == "table" and type(rec.sets114) == "table" and rec.sets114 or {}) do
    if r.set == k then return r.hide end
  end
  return nil
end

-- (pure) the mesh parts of material numbers (CmdlMesh: info.materials[k].first -> the part whose first is +1)
function M.partsOf(cm, mats)
  local want = {}
  for _, k in ipairs(mats or {}) do
    local mat = cm and cm.info and cm.info.materials and cm.info.materials[k]
    if mat then want[(mat.first or 0) + 1] = true end
  end
  local out = {}
  for _, p in ipairs(cm and cm.parts or {}) do if want[p.first] then out[#out + 1] = p end end
  return out
end

function M.bind(s, key, modelId)
  if not M.ON then return false end
  local f = s.f
  local k = require("src.xd.Xd13Heal").setOf(modelId)
  local mats = k and f and M.setMaterials(f.rec, k)
  local parts = mats and f.room and M.partsOf(f.room, mats)
  s.tv24 = s.tv24 or {}
  if not (parts and #parts > 0) then
    s.tv24[key] = nil
    if s.log then pcall(s.log, s, ("xd24 TV %s: model 0x%X set %s not tagged in this room (cache 24)"):format(key, modelId or 0, tostring(k))) end
    return false
  end
  s.tv24[key] = { parts = parts, set = k, room = f.room }
  M.stats.bound = M.stats.bound + 1
  if s.log then pcall(s.log, s, ("xd24 TV %s on set %d (%d part(s))"):format(key, k, #parts)) end
  return true
end

local function restore(b)
  for _, p in ipairs(b and b.parts or {}) do
    if p._tv24 ~= nil then p.image = p._tv24 or nil; p._tv24 = nil end
  end
end

-- each frame: the current frame of the bound movie (the scene's 38.34 one first) on its parts
function M.frame(s)
  local tv = s.tv24
  if not (tv and M.ON) then return end
  local f = s.f
  for _, key in ipairs({ "movie22", "tv22" }) do
    local b = tv[key]
    if b and (b.room ~= (f and f.room) or not (s[key] and s[key].mv)) then restore(b); tv[key] = nil end
  end
  local b = tv.movie22 or tv.tv22
  local m = b and (tv.movie22 and s.movie22 or s.tv22)
  local img = m and m.mv and m.mv.image
  if b and img then
    for _, p in ipairs(b.parts) do
      if p._tv24 == nil then p._tv24 = p.image or false end
      p.image = img
    end
    M.stats.frames = M.stats.frames + 1
  end
  if tv.movie22 and tv.tv22 and tv.movie22 ~= b then restore(tv.tv22) end
end

-- (pure) does a function of the script call one of these natives? { [class * 1000 + fn] = true }
function M.fnCalls(sc, name, want)
  local C = require("src.xd.XdScriptCode")
  local at = sc and sc.byName and sc.byName[name]
  if not at then return false end
  local stop = sc.n
  for _, g in ipairs(sc.funcs or {}) do if g.at > at and g.at < stop then stop = g.at end end
  local k = at
  while k < stop do
    local w = sc.code[k]
    if not w then break end
    local op, sub, p = C.split(w)
    if op == C.OP.NATIVE and want[sub * 1000 + p] then return true end
    k = k + C.length(w)
  end
  return false
end
M.MODIFY = "modify_floor"
M.TV_CALLS = { [142] = true, [38050] = true }

function M.install(XS)
  if M._done then return end
  M._done = true
  pcall(M.installPrize)
  pcall(M.installNatures)
  pcall(function() require("src.xd.Xd48Learn").install() end) -- xd48m: a level-up move in battle -> XD's chain after it (before Xd25Evo wraps XB.start: learns run first)
  pcall(function() require("src.xd.Xd49Learn").install() end) -- xd49m: ... asked IN the battle as the game does (Dolphin l49*); Xd48Learn stands down
  pcall(function() require("src.xd.Xd25Evo").install(XS) end) -- xd20 (r25 story): evolution after a won battle (cache 26)
  pcall(function() require("src.xd.Xd28Dark").install() end) -- xd28s: an unpurified Shadow LUGIA's own model (row 0x1A1, pkx_darklugia)
  pcall(function() require("src.xd.Xd28Ending").install(XS) end) -- xd28s
  pcall(function() require("src.xd.Xd34Cam").install(XS) end) -- xd34s: the field camera from the room's camera rows
  pcall(function() require("src.xd.Xd35Spot").install(XS) end) -- xd35s: the POKe SPOTs' timer (runs once a spots table is known)
  pcall(function() require("src.xd.Xd28Post").install(XS) end) -- xd28s: the ORRE COLOSSEUM desk's menus (40.23 / 40.29 / 0.151): floor 183 (the ending movie) / 927 (the save question, the staff roll)
  local okW, W23 = pcall(require, "src.xd.Xd23Story")
  if okW and W23 then
    W23.rowWhiteout = function(s, id)
      if not M.ON then return nil end
      local v = M.rowWhiteout(M.doc(s and s.f), id)
      if v ~= nil then M.stats.wo = M.stats.wo + 1 end
      return v
    end
  end
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    s.nat24 = nat
    return nat
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    if s.tv24 then for _, b in pairs(s.tv24) do restore(b) end; s.tv24 = nil end
    if s.cvm24 then s.cvm24.threads = {} end
    local r = oLoad(s, rec)
    -- the floor load's modify_floor, for the TV rooms
    if M.ON and s.vm and s.sc and M.fnCalls(s.sc, M.MODIFY, M.TV_CALLS) then
      local VM = require("src.xd.XdScriptVM")
      local ok, th = pcall(s.vm.call, s.vm, M.MODIFY, {}, VM.STEP_CAP)
      M.stats.modify = M.stats.modify + 1
      if ok and th and not th.done then th.done = true end
      s.vm.threads = {}
      if s.log then pcall(s.log, s, "xd24 modify_floor run (the TV)") end
    end
    return r
  end
  local oStep = XS.step
  XS.step = function(s)
    local n = oStep(s)
    local cvm = s.cvm24
    if cvm and #cvm.threads > 0 then pcall(asCommon, s, cvm, function() cvm:update() end) end
    pcall(M.frame, s)
    return n
  end
  pcall(function()
    local XM = require("src.xd.Xd22Movie")
    local oDraw = XM.draw
    XM.draw = function(s, L)
      if M.ON and s and s.tv24 and s.tv24.movie22 then return end -- on the TV mesh, not over the view
      return oDraw(s, L)
    end
  end)
end

return M
