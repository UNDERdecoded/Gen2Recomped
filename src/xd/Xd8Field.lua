-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 8'S FIELD NATIVES (the party, as the scripts ask for it). No love.*.
--
-- Read from start.dol (docs/xd/FORMATS.md "Round 8"):
--   * 43.34 () the party's count; 43.44 (i) party member i (a POKeMON object, the
--     receiver of class 37). M3_shrine_1F's dark_pokemon_status (Logan) walks the party
--     with them to find a Shadow POKeMON.
--   * 37.24 (handler 0x801BC6E0 -> 0x801468B0 (mon)): 1 when the record's +0xBA u16 is
--     non-zero and 0x8014C358 (that value) is 0. The scripts use it as "a SHADOW POKeMON":
--     D2_pc_1F's move tutor (talk_103_research1_m) answers 37.24 = 1 with "that's a SHADOW
--     POKeMON! Even I can't teach it any new moves" - +0xBA is the Shadow id and 0x8014C358
--     the purified test (RECONSTRUCTED from that use; 0x8014C358 is not read).
--   * 40.33 () the party picker (the move tutor's "which POKeMON?"): the member's index,
--     -1 = cancelled. The game's picker screen is not ported: a choice box of the party's
--     names + CANCEL (the tutor's loop asks again after each answer, so the pick must WAIT
--     for the player - an instant 0 looped the talk for ever on a Shadow POKeMON).
--   * 37.25 (0x801BC6FC -> 0x80146DE8 (mon, k)): move k's id (0x80146E20 builds the move
--     list with the heart level 0x8013EBD0 hiding a Shadow's moves; the hiding is not
--     read: the move as stored).
--   * 37.26 (0x801BC758 -> 0x80146D48 (mon)): the record's +4 u16 - the Shadow id
--     (0 = not a Shadow POKeMON). RECONSTRUCTED: a purified member (mem.purified) keeps no id here.
-- A member is a party table of XdState (mem.shadow = the Shadow id, mem.heart its gauge).

local M = {}

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

-- the party member a class-37 receiver names (43.44 returns i + 1; 0 = none) (pure)
function M.member(party, recv)
  local k = recv and type(recv.v) == "number" and recv.v or 0
  return party and party[k] or nil
end
-- 37.24 (pure): a Shadow POKeMON not yet purified
function M.isShadow(mem) return (mem and mem.shadow and not mem.purified) and 1 or 0 end
-- 37.26 (pure): the Shadow id until the POKeMON is purified
function M.shadowId(mem)
  if not (mem and mem.shadow) then return 0 end
  if mem.purified then return 0 end
  return tonumber(mem.shadow) or 0
end

-- 37.27 (pure)
function M.heart(mem)
  if not (mem and mem.shadow) then return -1 end
  if mem.purified then return -1 end
  return math.max(0, math.floor(mem.heart or 0))
end
-- the state-4 Shadow records (pure). xd9: READ - the only raise to 4 is 0x8014C39C
-- (shadow id -> its record -> 0x8014B31C (rec, 4)), called once, by the PURIFICATION routine
-- 0x80232E14 (+0x454), which also restores the moves (0x80146DE8 loop, 0x8013F594), clears
-- status 0x3E (Reverse Mode) and plays sound 0x3B5: state 4 = PURIFIED. (Round 8 took it as
-- "the heart is open".) Party and the snag records (st.snags) are counted.
function M.purifiedCount(party, snags)
  local c, seen = 0, {}
  for _, m in ipairs(party or {}) do if m.shadow and m.purified then c = c + 1; seen[m.shadow] = true end end
  for id, r in pairs(snags or {}) do if r.purified and not seen[id] then c = c + 1 end end
  return c
end
-- 0x801C8C7C (pure): the party's members (6) that are a Shadow POKeMON (0x801468B0) whose
-- gauge ratio (0x8013EFA0) is 0 - the RELIC STONE's candidates
function M.openList(party)
  local out = {}
  for i, m in ipairs(party or {}) do if i <= 6 and m.shadow and not m.purified and (m.heart or 1) <= 0 then out[#out + 1] = i end end
  return out
end
-- the purification (0x80232E14's effects that this port keeps): the record's state 4, no
-- Reverse Mode; the member is a POKeMON again (its Shadow moves' restore and the stored
-- experience are not ported)
function M.purify(mem, st)
  if not (mem and mem.shadow) then return false end
  mem.purified, mem.heart, mem.reverse7, mem.status3E = true, 0, nil, nil
  if st then
    st.snags = st.snags or {}
    local r = st.snags[mem.shadow] or {}
    r.purified, r.snagged = true, true
    st.snags[mem.shadow] = r
    st.dirty = true
  end
  M.stats.purified = (M.stats.purified or 0) + 1
  return true
end

M.stats = { kept = 0 }
-- the clip request repeats the one playing (pure): same clip, same loop mode, still playing
function M.sameClip(a, clip, loop)
  if not (a and a.clip and a.role == "script") then return false end
  if a.clipIx ~= math.floor(clip) + 1 then return false end
  return not (a.oneShot and a.oneShotDone) -- xd9: the disc keeps any same clip not ended (0x8029D950)
end
-- the picker's options (pure): the party's names, then CANCEL
function M.pickOptions(party)
  local o = {}
  for i, m in ipairs(party or {}) do o[i] = m.name or ("#" .. tostring(m.species)) end
  o[#o + 1] = "CANCEL"
  return o
end
-- a choice box pick (0-based) -> 40.33's answer (pure)
function M.pickResult(party, pick)
  local n = #(party or {})
  if type(pick) ~= "number" or pick < 0 or pick >= n then return -1 end
  return pick
end
-- xd9: 40.33 is 0x80015358 (6, 0, 0): the POCKET MENU's party screen in its "choose" mode
-- (0x80014FDC; the relic stone's 50.17 opens kind 7). The port shows the field menu's own
-- party page (FieldBag, XD-skinned by Xd7Ui: each member's name, level, HP, SHADOW share,
-- and the CANCEL row) titled with pocket_menu's "Choose a POKeMON." (15041, read from the
-- player's cache); A on a member answers its index, A on CANCEL, B / back / a tap outside
-- answer -1. The cursor starts on the first member (RECONSTRUCTED: the screen's code is not
-- read further).
M.PROMPT_ID = 15041
function M.prompt(f)
  local ok, t = pcall(f.cache.loadLua, f.cache, "data/generated/xd_text/pocket_menu.lua")
  local v = ok and type(t) == "table" and t[M.PROMPT_ID]
  return type(v) == "string" and (v:gsub("[%z\1-\31]", " "):gsub("%s+", " "):gsub("^ ", "")) or "Choose a POKeMON."
end
function M.openPicker(s, onPick, accept)
  local f = s.f
  local bag = f and f.bag
  if not bag then return false end
  M.hookPicker(bag)
  bag.ui = { kind = "party", sel = 1, pick8 = onPick, accept8 = accept, prompt = M.prompt(f) }
  return true
end
-- the bag's keys while it picks (one wrap per bag): A answers, B cancels
function M.hookPicker(bag)
  if bag._xd8pick then return end
  bag._xd8pick = true
  local oKey = bag.keypressed
  bag.keypressed = function(b, key)
    local u = b.ui
    if not (u and u.pick8) then return oKey(b, key) end
    local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
    local B = key == "escape" or key == "backspace" or key == "x"
    local n = #b:party()
    if A or B then
      local pick = (A and u.sel <= n) and (u.sel - 1) or -1
      if pick >= 0 and u.accept8 and not u.accept8(pick) then return true end
      local cb = u.pick8
      b.ui = nil
      cb(pick)
      return true
    end
    if key == "up" or key == "w" or key == "down" or key == "s" then return oKey(b, key) end
    return true
  end
end
function M.pickParty(s, th)
  local party = s.state and s.state.party or {}
  return s:wait(th, "menu", function(w)
    if #party == 0 then w.result = -1; w.closed = true; return end
    local function done(pick) w.result = M.pickResult(party, pick); w.closed = true; s.choice8 = (s.choice8 or 0) + 1 end
    if not M.openPicker(s, done) then
      local ev = s.f and s.f.events -- no field menu: the plain list
      if not ev then w.result = -1; w.closed = true; return end
      ev.choiceBox = { sel = 1, opts = M.pickOptions(party), cb = done }
    end
  end, function(w) return w.closed end)
end

-- a species' name from the battle data (XdBattle.data: the species row's name id in common)
function M.speciesName(f, sp)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  local r = ok and d and d.xd and d.xd.species and d.xd.species[sp]
  local nm = r and d.common and d.common[r.n]
  return nm and (nm:gsub("[%z\1-\31]", "")) or nil
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  local function party() return s.state and s.state.party or {} end
  local pl = cls(43)
  pl[34] = function() return #party() end
  pl[44] = function(_, _, n)
    local i = A(n, 1)
    if i < 0 or i >= #party() then return VM.V(T.INT, 0) end
    return VM.V(T.INT, i + 1)
  end
  cls(40)[33] = function(_, th) return M.pickParty(s, th) end
  -- 35.17 (clip, ?, loop): a request for the clip the character is already playing does not
  -- start it again (a looping clip keeps its frame; a play-once clip still running runs on);
  -- the field's POKeMON replayed their clips from frame 0 on every request. xd9: READ - the
  -- handler 0x801C3F8C -> 0x8029DA58 -> 0x8029D950 restarts (0x8029DAD4) only when the
  -- clip has ended (0x800F3340 / 0x800F334C) or the current clip (0x800F26D0) is another;
  -- then sets the loop flag (0x802A3C50 (obj, loop)): a play-once clip holds its last frame
  local ch = cls(35)
  local o17 = ch[17]
  if o17 then
    ch[17] = function(vm, th, n)
      local a = M.CLIP8 ~= false and s.actorOf and s:actorOf(n.recv)
      if a and M.sameClip(a, A(n, 1), A(n, 3) ~= 0) then a.oneShot = A(n, 3) == 0; M.stats.kept = M.stats.kept + 1; return 0 end -- xd9: then the loop flag (0x802A3C50)
      return o17(vm, th, n)
    end
  end
  -- xd9: 37.22 (member) its species; 40.28 (code, v) with code 50 names that species (the
  -- tutor's "your EEVEE": the base 40.28 read v as a message id and printed "0")
  local o28 = cls(40)[28]
  cls(40)[28] = function(vm, th, n)
    if A(n, 1) == 50 or A(n, 1) == 78 then -- xd41s: code 78 too (esaba_*'s wild_poke: 40.28 (78, the spot's species from 60.17) -> "It's a wild [78]!", msg 45063)
      local nm = M.speciesName(s.f, A(n, 2))
      if nm then s.codes = s.codes or {}; s.codes[A(n, 1)] = nm; return 0 end
    end
    if A(n, 1) == 0x2D then -- xdpost3: code 0x2D = an item's name (Xd21Box.CODE.ITEM): the COLOSSEUM prize "we also present you with this [45]" printed "319" (colosiamu_result 40.28 (id, 45); run x3d)
      local okS, shop = pcall(function() return s.shop or require("src.xd.Xd6Field").shop(s) end)
      local nm = okS and shop and shop.itemName and shop:itemName(math.floor(A(n, 2)))
      if nm then s.codes = s.codes or {}; s.codes[0x2D] = nm; return 0 end
    end
    return o28 and o28(vm, th, n) or 0
  end
  local pk = cls(37)
  pk[24] = function(_, _, n) return M.isShadow(M.member(party(), n.recv)) end
  pk[22] = function(_, _, n) local m = M.member(party(), n.recv); return m and (m.species or 0) or 0 end -- xd9
  pk[25] = function(_, _, n)
    local mem = M.member(party(), n.recv)
    local mv = mem and mem.moves and mem.moves[A(n, 1) + 1]
    return type(mv) == "table" and (mv.id or 0) or tonumber(mv) or 0
  end
  pk[26] = function(_, _, n) return M.shadowId(M.member(party(), n.recv)) end
  -- 37.27 (0x801BC774 -> 0x80146970 -> 0x8014AE34): the member's Shadow record's +0x24 (its
  -- heart gauge); -1 when it has no record (not a Shadow POKeMON)
  pk[27] = function(_, _, n) return M.heart(M.member(party(), n.recv)) end
  -- 43.59 (0x801C25A0 -> 0x8014BB08): the count of the 0x80 Shadow records (0x18 bytes each,
  -- r13 - 0x42C0) whose 3-bit state (byte +0, bits 5-7: 0x8014B2F4) is 4 = purified
  pl[59] = function() return M.purifiedCount(party(), s.state and s.state.snags) end
  -- 50.17 (mode, ?, ?) (0x801B9010 -> 0x80233A78 -> 0x80233948): the RELIC STONE. Modes 0 / 1:
  -- with candidates (0x801C8C7C) the game's POKeMON picker (0x80015358 kind 7) and the
  -- purification task (0x8014D6E0 (0, 3, pick)). The picker here: a choice box of the
  -- candidates + CANCEL; the purification scene itself is not ported (the result only)
  cls(50)[17] = function(_, th, n)
    local mode = A(n, 1)
    if mode ~= 0 and mode ~= 1 then return 0 end
    local pt = party()
    local list = M.openList(pt)
    if #list == 0 then return 0 end
    return s:wait(th, "menu", function(w)
      local ok = {}
      for _, i in ipairs(list) do ok[i] = true end
      local function done(pick)
        local i = type(pick) == "number" and pick >= 0 and pick + 1
        if i and ok[i] then M.purify(pt[i], s.state); pcall(function() require("src.xd.Xd19Audio").play(s.f.cache, 0x3B5) end); s:log(("50.17 relic stone: %s purified"):format(tostring(pt[i].name))) end -- xd19: the purification sound 0x3B5 (0x80232E14)
        s.choice8 = (s.choice8 or 0) + 1
        w.closed = true
      end
      if not M.openPicker(s, done, function(pick) return ok[pick + 1] == true end) then
        local ev = s.f and s.f.events
        if not ev then w.closed = true; return end
        local opts = {}
        for k, i in ipairs(list) do opts[k] = pt[i].name or ("#" .. tostring(pt[i].species)) end
        opts[#opts + 1] = "CANCEL"
        ev.choiceBox = { sel = 1, opts = opts, cb = function(pick) done(type(pick) == "number" and list[pick + 1] and list[pick + 1] - 1 or -1) end }
      end
    end, function(w) return w.closed end)
  end
  return nat
end

-- a POKeMON model's idle clip (pure): its .pkx motion row 0's first part (XdBattleImport's
-- pkx motion rows: the clip the game idles a POKeMON on), 1-based; nil when unknown
function M.pkxIdle(doc, archive)
  local info = doc and doc.pkx and doc.pkx.models and archive and doc.pkx.models[archive]
  local r = info and info.mot and info.mot[0]
  local v = r and r.a and r.a[1]
  return type(v) == "number" and v >= 0 and v + 1 or nil
end

-- the field's POKeMON (a model named as a pkx_ archive) idle on their .pkx's idle row (row 0,
-- part kind 2 = the idle loop); the character table's slots are a person's. (M5_labo_1F's
-- BLISSEY: row 0 names clip 0, the clip the fallback already chose - checked in the app.)
function M.markIdles(f)
  if M.CLIP8 == false or not f then return 0 end
  local okD, doc = pcall(f.cache.loadLua, f.cache, require("src.xd.XdBattleImport").PATH)
  if not (okD and type(doc) == "table") then return 0 end
  local n = 0
  for _, a in ipairs(f.npcs or {}) do
    local m = a.m
    local nm = m and m.rec and m.rec.name -- a room's POKeMON model is named as its pkx_ archive (M5_labo_1F's "happinas")
    local ix = nm and (M.pkxIdle(doc, "pkx_" .. tostring(nm)) or M.pkxIdle(doc, tostring(nm)))
    if ix and m.anims and ix <= #m.anims.clips then
      m.xdIdle8 = ix
      if a.role == "idle" and a.clipIx ~= ix then
        local c = require("src.colosseum.field.FieldActor").clip(m, ix)
        if c then a.clip, a.clipIx, a.frame = c, ix, 0; n = n + 1 end
      end
    end
  end
  M.stats.idles = (M.stats.idles or 0) + n
  return n
end

function M.install(XS)
  if XS._xd8 then return end
  XS._xd8 = true
  local FA = require("src.colosseum.field.FieldActor")
  if not FA._xd8 then
    FA._xd8 = true
    local oRole = FA.roleClip
    FA.roleClip = function(m, row, role)
      if role == "idle" and m and m.xdIdle8 and M.CLIP8 ~= false then return m.xdIdle8 end
      return oRole(m, row, role)
    end
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    local r = oLoad(s, rec)
    pcall(M.markIdles, s.f)
    return r
  end
  -- xd9: THE LOOP SAFETY NET. A talk that shows the same message more than M.REPEAT_MAX
  -- times with no player choice in between (YES / NO, a menu, a party pick) is ended and
  -- logged loudly with the script position. A choice resets the count: a faithful flow
  -- (picking a Shadow POKeMON again at the tutor) is never cut.
  local oMsg = XS.message
  XS.message = function(s, th, id, speaker, choice, name)
    local fresh = not (th.xw and th.xw.kind == "message" and th.xw.pc == th.pc)
    if fresh and M.repeatGuard(s, th, id) then return 0 end
    local r = oMsg(s, th, id, speaker, choice, name)
    if choice and r ~= require("src.xd.XdScriptVM").BLOCK then s.choice8 = (s.choice8 or 0) + 1 end
    return r
  end
  local oMenu = XS.menu
  XS.menu = function(s, th, id)
    local r = oMenu(s, th, id)
    if r ~= require("src.xd.XdScriptVM").BLOCK then s.choice8 = (s.choice8 or 0) + 1 end
    return r
  end
end

M.REPEAT_MAX = 3
-- true = the talk was ended (pure apart from the log / the thread)
function M.repeatGuard(s, th, id)
  if th.tag ~= "talk" and th ~= s.talk then return false end -- xd10: talks only: a room's main loop repeating a line (M3_shrine_1F's 38288 each time the player tries to leave) is the game's flow
  local g = th.rep8
  local ch = s.choice8 or 0
  if not g or g.id ~= id or g.choice ~= ch then g = { id = id, n = 0, choice = ch }; th.rep8 = g end
  g.n = g.n + 1
  if g.n <= M.REPEAT_MAX then return false end
  th.done = true
  if s.cut then s.cut.locked = false end
  M.stats.loops = (M.stats.loops or 0) + 1
  local line = ("LOOP SAFETY NET: message %s shown %d times in one talk with no choice between (script %s pc %s, fn %s) - the talk was ended"):format(tostring(id), g.n, tostring(s.rec and s.rec.archive), tostring(th.pc), tostring(th.fn))
  if s.log then s:log(line) end
  pcall(function() require("src.core.Logger").info("%s", line) end)
  print("[xd] " .. line)
  return true
end

return M
