-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-6 (-- xdnat6): the next field natives by use - 0.137, 0.149, 35.23, 35.80, 35.84, 35.109,
-- 42.26 - and the pitch sign of XdCut2's 35.83. Installed from XdCut1.install after XdNat5. Env XDNAT6=0 = before.
-- FROM CODE (start.dol USA). Class 0 functions >= 0x36 go to the field host (vtable 0x8040B9C0 +0xC = 0x801BD2C0,
-- jump table 0x8040BBD8 for 0x81..0xA1). Arguments: +8 = the value nearest the receiver = n.top(1).
--   * 0.137 (n) = case 0x801BD538 -> 0x801C7E50: RANDOM: (rand() << 16 | rand()) % n (0x8025CA08 = rand), an int.
--     26 calls (esaba_* kora_gonbe / preprocess, D4_tower_1F_1 colosiamu_battle_control, M1_out talk_104_powalen).
--   * 0.149 (k) = case 0x801BD7D8: THE TREASURE k AS A FIELD OBJECT: 0x80122A44(k) counts the treasure rows (common_rel,
--     0x1C bytes, +0x04 = floor id; table r13-0x752C) before k on this floor -> id 0x7FFF0000 | n; the pair (room
--     handle, id) is found / added in the host's list (+0x18; 0x8023EBCC / 0x8023EC0C) and returned as a CHARACTER
--     value (type 0x23). 45 calls: preprocess / anywaysave_restart hide the room's key items with 35.16 (0)
--     (D1_labo_B1 ID card 18 / data ROM 17, D3_ship_B1_3, D6_dome_1F, M1_houseA_1F, esaba_*). PORT: the value is
--     0x7FFF0000 + k (k = Xd21Box's row id, 0-based as the game's); actorOf resolves it to the treasure's actor
--     (kind "treasure"); 35.16 on it hides / shows it (Xd21Box.visible), until the next floor load (the game rebuilds
--     the objects there).
--   * 35.23 (char, model) = case 0x801C40B8 -> 0x8011E740 "floorReadCharacter": CREATE the character: 0x8029E360
--     finds it already there -> 0 (error print "character init failed"); else a record (0x802977C4) is set up with
--     `model` (0 = the row's own, row +4 via 0x80296FD8) and placed by 0x8011FCE4 (the floor load's placing: byte 0
--     bit 0x80 -> shown, the 35.16 setter) -> 1. 27 calls: M6_out ev_mana_look_sea (14, after its 35.24 deletes),
--     ev_ema_emiri_meets, ev_bigboss_on_board (the same rows re-made with other models). PORT: a row deleted by
--     XdNat5's 35.24, or one the floor load did not place (bit 0x40 clear), comes back: XdNat5's delete mark is
--     cleared, a model id swaps the row's model as 35.70 does (Xd20Story.model20), shown = bit 0x80.
--   * 35.80 (yaw, pitch, speed) = case 0x801C45DC -> 0x8029CA7C: LOOK ALONG A WORLD DIRECTION: like 35.83
--     (0x8029C8AC) but the yaw is NOT added to the character's facing and NOT clamped: aim = head + 1e6 x (sin yaw,
--     -sin pitch, cos yaw) (r2-0x4554 = 1e6, x pi/180 r2-0x4578), mode 3, rates as 35.45 (speed x pi/40, <= 0 at
--     once). 24 calls (D1_out brother_comic_a / _b: 0 / 90 / 180 / 270, D3_ship_deck meet_gorigan, D5_out).
--   * 35.84 (x, y, z, speed) = case 0x801C5594 -> 0x8029CBF8: LOOK AT A POINT: +0xC8..+0xD0 = (x, y, z) (ints ->
--     floats), +0xC4 = 2, the same rates. 23 calls.
--   * 35.83's pitch: 0x8029C8AC stores aim y = head y - 1e6 x sin(pitch) (fnmsubs), so a POSITIVE pitch looks DOWN;
--     XdCut2.dirPoint added it (up). Flipped here (XDNAT6PITCH=0 = XdCut2's sign).
--   * 35.109 (char) = case 0x801C58BC -> 0x800F1BD0(model): with the model's place / turn zeroed and scale 1, every
--     joint's display list (0x802B10F4: GX 0x80 / 0x90 / 0x98 primitives) is walked through 0x800F1D4C - the model's
--     rest-pose vertex bounds are rebuilt (culling), then the place is put back. Nothing drawn changes; the port's
--     models keep their own bounds -> a counted no-op. 29 calls (after 35.70 / 35.108 in preprocess).
--   * 42.26 (slot, text) = case 0x801BB904: the pending battle record 0x804A1710 (0x801F0D90) is cleared first if
--     its +0x18 says it was used (0x801F146C), then u16 [+2 + slot x 2] = text. The battle start (0x8020C9B0) hands
--     the four to the foe trainer (0x801FFCE0 -> 0x8028BE68: trainer +0x14 + slot x 2), read back by the battle's
--     trainer lines (0x80209xxx: slot 1, slot 2 / 3 by outcome). 45 calls (D1_out talk_*_hexa, D4_tower_1F_1
--     colosiamu_battle_control, M2_enter_1F). PORT: kept on the script host (s.battleText42) and handed to the next
--     battle (s.lastBattleText42); THE PORT'S BATTLE SHOWS NO TRAINER QUOTES YET, so nothing reads them.
-- RECONSTRUCTED: 0.137 with n <= 0 returns 0 (the game divides by zero); 35.80's aim is fixed at the call (the
-- game's is too: computed once); 0x8029FA4C(rec, 75) after 35.80 (a first look step) is not modelled.
-- No game data here.

local M = { ON = os.getenv("XDNAT6") ~= "0", PITCH = os.getenv("XDNAT6PITCH") ~= "0" }
M.TREASURE = 0x7FFF0000      -- CODE: 0x80122A44's id (port: + the global row id)
M.FAR = 1000000              -- CODE: r2-0x4554
M.stats = { rnd = 0, tr149 = 0, trHide = 0, cre23 = 0, exists23 = 0, look80 = 0, look84 = 0, bounds109 = 0, text42 = 0, miss = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function bit(v, b) return math.floor(num(v) / b) % 2 == 1 end

-- ---- pure ---------------------------------------------------------------------------------------------
-- 0.137: (hi << 16 | lo) % n, hi / lo = two 15-bit rand() values
function M.random(n, hi, lo)
  n = math.floor(num(n))
  if n <= 0 then return 0 end
  return (math.floor(num(hi)) * 65536 + math.floor(num(lo))) % n
end

-- 35.80's aim: a far point along the WORLD yaw / pitch (degrees) from the head (pitch > 0 = down)
function M.worldDir(a, yaw, pitch)
  local hy = num(a.y) + (a.height or 17) * 0.9
  local r, p = math.rad(num(yaw)), math.rad(num(pitch))
  return { x = num(a.x) + math.sin(r) * M.FAR, y = hy - math.sin(p) * M.FAR, z = num(a.z) + math.cos(r) * M.FAR }
end

-- 35.23: is the row there already? (placed at the floor load and not deleted, or made by an earlier 35.23)
function M.exists(fl, deleted, made)
  if made then return true end
  if deleted then return false end
  local b0 = math.floor(num(fl) / 0x1000000) % 256
  return bit(b0, 0x40)
end
function M.shownAtMake(fl) return bit(math.floor(num(fl) / 0x1000000) % 256, 0x80) end

-- 42.26: the pending record (a used one starts over)
function M.setText(rec, slot, text)
  if rec.used then for k in pairs(rec) do rec[k] = nil end end
  slot = math.floor(num(slot)) % 256
  if slot < 4 then rec[slot] = math.floor(num(text)) % 65536 end
  return rec
end

-- ---- state --------------------------------------------------------------------------------------------
local function roomState(s)
  local r = s._nat6
  if not r or r.rec ~= s.rec then r = { rec = s.rec, made = {}, hide = {} }; s._nat6 = r end -- hide: treasure id -> true
  return r
end

local function treasureOf(s, v)
  local k = num(v) - M.TREASURE
  for _, b in ipairs(s.f and s.f.box21 or {}) do if b.id == k then return b end end
  return nil
end

-- ---- natives ------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  nat[0] = nat[0] or {}
  nat[35] = nat[35] or {}
  nat[42] = nat[42] or {}
  local c0, ch, bt = nat[0], nat[35], nat[42]
  local function prev(o, vm, th, n) if type(o) == "function" then return o(vm, th, n) end return 0 end
  local rnd = (love and love.math and love.math.random) or math.random
  local o137 = c0[137]
  if not o137 then
    c0[137] = function(_, _, n)
      M.stats.rnd = M.stats.rnd + 1
      return M.random(argN(n, 1), rnd(0, 0x7FFF), rnd(0, 0x7FFF))
    end
  end
  c0[149] = function(_, _, n) -- the value only: the treasure is looked up when a native uses it (as the game's list entry)
    M.stats.tr149 = M.stats.tr149 + 1
    return VM.V(T.CHARACTER, M.TREASURE + math.floor(argN(n, 1)) % 65536)
  end
  local o16 = ch[16]
  ch[16] = function(vm, th, n)
    local v = n.recv
    if type(v) == "table" and v.t == T.CHARACTER and num(v.v) >= M.TREASURE then
      -- kept by treasure id: the floor load's preprocess runs before Xd21Box places the room's treasures
      local on = argN(n, 1) ~= 0
      roomState(s).hide[math.floor(num(v.v) - M.TREASURE)] = (not on) or nil
      M.stats.trHide = M.stats.trHide + 1
      if not treasureOf(s, v.v) then M.stats.miss = M.stats.miss + 1 end -- not placed (yet)
      pcall(require("src.xd.Xd21Box").sync, s)
      return 0
    end
    return prev(o16, vm, th, n)
  end
  local o23 = ch[23]
  ch[23] = function(vm, th, n)
    if not s.actorOf then return prev(o23, vm, th, n) end
    local _, kind, row = s:actorOf(n.recv)
    if kind ~= "row" or not row then return prev(o23, vm, th, n) end
    local rs = roomState(s)
    local N5 = package.loaded["src.xd.XdNat5"]
    local del = N5 and N5.ON and N5.deleted and N5.deleted(s) or {}
    local rr = s.rec and s.rec.field and s.rec.field.npcs and s.rec.field.npcs[row]
    local fl = rr and rr.fl
    if M.exists(fl, del[row], rs.made[row]) then M.stats.exists23 = M.stats.exists23 + 1; return 0 end -- CODE: already there -> 0
    del[row] = nil
    rs.made[row] = true
    local fid = math.floor(argN(n, 1) / 65536)
    if fid > 0 then
      local X20 = require("src.xd.Xd20Story")
      local chars = s.f and s.f.index and s.f.index.characters
      local _, crow = X20.charByFile(chars, fid, s.f and s.f.index and s.f.index.xdRow1)
      if crow and crow.name then s.model20 = s.model20 or {}; s.model20[row] = crow.name end
    end
    if s.setRow then s:setRow(row, M.shownAtMake(fl)) end
    pcall(function() require("src.xd.Xd20Story").applyModels(s) end)
    M.stats.cre23 = M.stats.cre23 + 1
    if s.log then s:log(("xdnat6: 35.23 row %d made (model file 0x%X, shown %s)"):format(row, fid, tostring(M.shownAtMake(fl)))) end
    return 1
  end
  local okL, Look = pcall(require, "src.colosseum.field.Look51")
  local X2 = package.loaded["src.xd.XdCut2"]
  if okL and Look and Look.ENABLED and X2 and X2.ON then
    local function look(n, pt, rate, stat)
      local a = s.actorOf and s:actorOf(n.recv)
      if not a then return 0 end
      Look.set(a, 2, pt(a))
      local L = a.look51
      L.rate2, L.dir2, L.xd2 = rate, nil, true
      M.stats[stat] = M.stats[stat] + 1
      return 0
    end
    ch[80] = function(_, _, n)
      local yaw, pitch, sp = argN(n, 1), argN(n, 2), argN(n, 3)
      return look(n, function(a) return M.worldDir(a, yaw, pitch) end, X2.rate(sp), "look80")
    end
    ch[84] = function(_, _, n)
      local x, y, z, sp = argN(n, 1), argN(n, 2), argN(n, 3), argN(n, 4)
      return look(n, function() return { x = x, y = y, z = z } end, X2.rate(sp), "look84")
    end
  end
  local o109 = ch[109]
  ch[109] = function(vm, th, n)
    M.stats.bounds109 = M.stats.bounds109 + 1
    if o109 then return o109(vm, th, n) end
    return 0
  end
  bt[26] = function(_, _, n)
    s.battleText42 = M.setText(s.battleText42 or {}, argN(n, 1), argN(n, 2))
    M.stats.text42 = M.stats.text42 + 1
    return 0
  end
end

function M.install(XS)
  if XS._xdnat6 then return end
  XS._xdnat6 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oA = XS.actorOf
  XS.actorOf = function(s, v)
    if M.ON and type(v) == "table" and type(v.v) == "number" and v.v >= M.TREASURE then
      local b = treasureOf(s, v.v)
      if b then return b.a, "treasure", nil end
      return nil, "treasure", nil
    end
    return oA(s, v)
  end
  local oB = XS.battle
  if type(oB) == "function" then
    XS.battle = function(s, th, id, fallback)
      if M.ON and s.battleText42 and not (th and th.xw and th.xw.kind == "battle" and th.xw.pc == th.pc) then
        s.battleText42.used = true; s.lastBattleText42 = s.battleText42 -- CODE: the start hands them over; +0x18 marks the record used
      end
      return oB(s, th, id, fallback)
    end
  end
  local okB, Box = pcall(require, "src.xd.Xd21Box")
  if okB and Box and not Box._xdnat6 then
    Box._xdnat6 = true
    local oV = Box.visible
    Box.visible = function(known, row)
      local r = oV(known, row)
      if r and M.ON and M._cur and M._ids and M._ids[row] and M._cur.hide[M._ids[row]] then return false end
      return r
    end
    local oS = Box.sync
    Box.sync = function(s, ...)
      M._cur = s and s._nat6 and s._nat6.rec == s.rec and s._nat6 or nil
      M._ids = {}
      for _, b in ipairs(s and s.f and s.f.box21 or {}) do if b.row then M._ids[b.row] = b.id end end
      local ok, e = pcall(oS, s, ...)
      M._cur, M._ids = nil, nil
      if not ok then error(e, 0) end
    end
  end
  local X2 = package.loaded["src.xd.XdCut2"] or select(2, pcall(require, "src.xd.XdCut2"))
  if type(X2) == "table" and X2.dirPoint and not X2._xdnat6 then
    X2._xdnat6 = true
    local oD = X2.dirPoint
    X2.dirPoint = function(a, yaw, pitch) return oD(a, yaw, (M.ON and M.PITCH) and -num(pitch) or pitch) end -- CODE: 0x8029C8AC aim y - sin(pitch)
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat6: 0.137 %d 0.149 %d (hide %d) 35.23 made %d there %d 35.80 %d 35.84 %d 35.109 %d 42.26 %d miss %d"):format(
    t.rnd, t.tr149, t.trHide, t.cre23, t.exists23, t.look80, t.look84, t.bounds109, t.text42, t.miss)
end

return M
