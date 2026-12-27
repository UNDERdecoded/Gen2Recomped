-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-8 (-- xdnat8): the next field natives by use - 37.16, 35.67, 35.112, 38.42, 45.35, 43.24
-- (ride kinds), 40.67 / 40.68, 43.29 / 43.30. Installed from XdCut1.install after XdNat7. Env XDNAT8=0 = before.
-- FROM CODE (start.dol USA). Arguments: n.top(1) = the value nearest the receiver (the last pushed).
--   * 37.16 (species) on a POKeMON receiver = case 0x801BC570 -> 0x801C8BF0 -> 0x801E016C: when the species is valid
--     (0x80146078) its cry sound (0x80145990) is played (0x801851A0 (id, 0, 0)). 10 calls: talking to a POKeMON
--     (M1_out talk_140_massuguma 288 / 289, S3_labo_1F talk_101_dr_fad, S3_labo_B1up PLUSLE 353 / MINUN 354, M6_out
--     ev_mana_look_sea 380). PORT: Xd19Audio.cry (the species row's cry id, as the battle's).
--   * 35.67 (vector) = case 0x801C4544 -> 0x8029CEB8(group, id, x, y, z as ints): LOOK AT A POINT at once: record
--     +0xC8..+0xD0 = the point (ints -> floats), +0xC4 = 2 (point mode), +0x100 / +0x104 = pi (r2-0x45E8: the whole
--     turn in one frame), +0xC3 = 0, +0xC2 = 1. 8 calls (D5_factory_hat battle_gaderi, esaba_A ginpaf_to_camera,
--     S2_building_2F_2 gonza_battle / snatch_put). PORT: XdNat6's 35.84 look (Look51 mode 2) at XdCut2.AT_ONCE.
--   * 35.112 (k) = case 0x801C5984: the character's model gets row k of the 8-byte table 0x8040C038: bytes 0..3 =
--     the four CHANNEL SOURCES (0x800F8CF4 -> 0x800EEF04: every material +0x10..+0x13, mode bit 2), bytes 4..7 = the
--     COLOUR (0x800F8C1C -> 0x800EEEE0: +0x0C..+0x0F, mode bit 1) - the shiny recolour of XdShinyImport exactly.
--     9 calls: esaba_A / B / C preprocess (rows 0..8), each after 35.70 (the spot POKeMON's model) when 60.20 says the
--     spot's POKeMON is shiny. The table's rows equal the species' .pkx recolour blocks (checked: SANDSHREW row 0 =
--     xd_shiny1 pkx_sand c 117,157,98; TRAPINCH row 2 = pkx_nuckrar s 2,1,2,3). PORT: the actor's own model archive's
--     recolour from the cache (Shiny1Look.recolour), drawn by Shiny1Look's FieldActor.draw wrap - no table copied.
--   * 38.42 (floor, x, y, z, angle) = case 0x801C10F4 -> 0x80120230: the next floor's arrival is set at 0x80446F2C
--     (+0x10 = (x, y, z), +0x1C = (0, angle x k, 0), +4 = floor, +0 = the current floor 0x80125AE4) and the floor
--     change asked (0x80125B84). 10 calls: D6_fort_6F hero_fall (floor 83 at y 200: Michael drops through), D6_fort_3F_2
--     / 4F mflo_move (floors 82 / 81). PORT: the floor change of 38.49 (XS:floorChange path, entry 0), then the player
--     put at (x, z) facing `angle` once the room is loaded (y left to the floor: the drop itself is not animated).
--   * 45.35 (id) = case 0x801BAF10 -> 0x800F1E90(model of 0x80105AEC(room, id), 1): model flag 0x400 set (and bit
--     0x20000000 cleared). 0x400 = the model's PLACE IS LOCKED: its place / turn / scale setters (0x800F84EC ..) and its
--     clip's root motion (0x800F8050 ..) leave it alone. 8 calls, all M1_gym_1F (set 1 of the room, the training
--     machine) before its clips. PORT: a.lock35 on the set actor (the port's set actors never take a clip's root
--     motion, so the look is already the locked one); the second argument is not read by the game.
--   * 43.24 (room, row, mode, kind) = case 0x801C1C34 -> 0x801C7A54 (Colosseum's native 197): kinds 2..5 (and any
--     kind when no partner, 0x80153148) -> 0x801C73DC: the row (r13-0x7514 rows of 0x18, count r13-0x7518; +0x14 set)
--     model's place locked (0x800F1E90 (1)), the PLAYER (group 0, 0x64) put on the row's set joint (row +8) through
--     0x802994C4 with offset (0, 0, 0) (0x8029BC70 - XD has no Rui) and the set plays clip `mode` from frame 0
--     (0x801C79D4) -> 0. D4_out_2 carpet_move_1 / _2 (row 105). Kinds 0 / 1 = the lift modes (common24 elevator /
--     elevator_out): the port plays those through models/LiftDoors (Xd13Lift) without this script - logged only.
--     PORT: kinds 2..5 = RideRoom7's ride (its per-frame step) with XD's zero offset, no partner.
--   * 40.67 (x, y) = case 0x801C3B74 -> 0x8005EB6C: process 0xD8 started with (x, y) - THE MONEY WINDOW (M2_hotel_1F
--     talk_170_ojisan1: 40.67 (40, 50), 43.30 money >= 100?, 43.29 (-100), 40.68). 40.68 () = 0x8005EB48 -> 0x8010ED88
--     (0xD8): ended. 4 + 8 calls (D4_tower_1F_2 talk_111_info, M3_houseD_1F talk_136_gym_f). PORT: s.money67 = the
--     open window's place (its drawing is not ported yet - layout not read); 40.68 clears it.
--   * 43.30 () = 0x801C81FC -> 0x8014D6E0(0, 0xC, 0): the player's MONEY. 43.29 (n) = 0x801C81B8: n >= 0 adds
--     (0x8014C8C0), n < 0 takes -n (0x8014C870), both through the setter 0x8014D538; returns the money after.
--     PORT: s.state.money, kept within 0 .. 9,999,999 (the setter's clamp not read: Xd24Story's cap).
-- RECONSTRUCTED: 38.42's y (the fall) and angle scale (degrees, as 35.76 returns); 43.29's clamp.
-- No game data here.

local M = { ON = os.getenv("XDNAT8") ~= "0" }
M.MONEY_MAX = 9999999
M.stats = { cry16 = 0, look67 = 0, shiny112 = 0, shinyMiss = 0, warp42 = 0, place42 = 0, lock35 = 0, ride24 = 0, lift24 = 0,
  miss24 = 0, open67 = 0, close68 = 0, money30 = 0, money29 = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argV(n, k) return n and n.top and n.top(k) or nil end
local function argN(n, k)
  local v = argV(n, k)
  return v and type(v.v) == "number" and v.v or 0
end

-- ---- pure ---------------------------------------------------------------------------------------------
-- 43.29: the money after adding n (negative = taking)
function M.addMoney(st, n)
  if not st then return 0 end
  local v = math.max(0, math.min(M.MONEY_MAX, math.floor(num(st.money) + num(n))))
  st.money = v
  st.dirty = true
  return v
end
-- 35.67: a vector argument -> the point (ints, as fctiwz) or nil
function M.point(v, T)
  if type(v) ~= "table" or type(v.v) ~= "table" or (T and v.t ~= T.VECTOR) then return nil end
  local function i(x) x = num(x); return x >= 0 and math.floor(x) or -math.floor(-x) end
  return { x = i(v.v[1]), y = i(v.v[2]), z = i(v.v[3]) }
end
-- 43.24: the kinds that ride (the rest are the lift modes)
function M.rides(kind) kind = math.floor(num(kind)); return kind >= 2 and kind <= 5 end

-- ---- helpers ------------------------------------------------------------------------------------------
local function setActor(s, id)
  local X8 = package.loaded["src.xd.XdCut8"] or require("src.xd.XdCut8")
  if not (X8 and X8.setOf and X8.setOf(id)) then return nil end
  return X8.setActor(s.f, id)
end

-- 35.112: the recolour of the actor's model archive (now, or once 35.70's model is on: M.dress per tick)
local function recolour(s, a)
  local okL, L = pcall(require, "src.colosseum.battle.Shiny1Look")
  local okX, XSh = pcall(require, "src.xd.XdShiny")
  if not (okL and L and okX and XSh and a and a.m) then return nil end
  local doc = XSh.data and XSh.data(s.f)
  if not doc then return nil end
  pcall(XSh.wrapLook) -- Shiny1Look's doc slot = XD's doc (before any Shiny1Look.data call), then its draw wrap
  pcall(L.install)
  local name = (a.m.rec and a.m.rec.name) or a.archive
  -- the field's character row names the POKeMON model by its short name ("sand"); the shiny doc keys the pkx_ archive
  return name and (XSh.recolour(doc, name) or XSh.recolour(doc, "pkx_" .. name)) or nil, name
end
function M.dress(s)
  local pr = s._shiny112rows
  if pr then
    for _, a in ipairs(s.f and s.f.npcs or {}) do
      local q = a.row and pr[a.row]
      if q and q.rec == s.rec then
        s._shiny112 = s._shiny112 or setmetatable({}, { __mode = "k" })
        s._shiny112[a] = q.k
        pr[a.row] = nil
      end
    end
  end
  local w = s._shiny112
  if not w then return end
  for a in pairs(w) do
    local rc, name = recolour(s, a)
    if rc and a.shiny1 ~= rc then a.shiny1 = rc; M.stats.shiny112 = M.stats.shiny112 + 1
      if s.log then s:log(("xdnat8: 35.112 recolour %s"):format(tostring(name))) end end
  end
end

-- 43.24 kinds 2..5: the player rides the row's set joint (RideRoom7's ride, XD's zero offset)
function M.ride(s, row, clip, kind)
  local f = s.f
  local P = f and f.props
  local d = P and P.doors and P.doors[row]
  local a = d and d.a
  local drow = a and a.doorRow
  if not drow then return nil end
  local okR, R7 = pcall(require, "src.colosseum.models.RideRoom7")
  if not okR then return nil end
  f._ride7 = { a = a, joint = drow.joint or 0, offs = { 0, 0, 0, 0 }, room = f.rec and f.rec.archive, door = row, clip = clip }
  a.lock35 = true
  local p = f.player
  if p then p.move, p.path = nil, nil; pcall(p.setRole, p, "idle") end
  if clip >= 0 then pcall(function() require("src.colosseum.models.PropAnim").hold(a, clip, false) end) end
  pcall(R7.step, f, 0)
  return 0
end

-- ---- natives ------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  for _, c in ipairs({ 35, 37, 38, 40, 43, 45 }) do nat[c] = nat[c] or {} end
  local ch, pk, fl, ui, pl, st45 = nat[35], nat[37], nat[38], nat[40], nat[43], nat[45]
  pk[16] = function(_, _, n)
    local sp = math.floor(argN(n, 1)) % 65536
    local cache = s.f and s.f.cache
    if cache and sp > 0 then pcall(require("src.xd.Xd19Audio").cry, cache, sp) end
    M.stats.cry16 = M.stats.cry16 + 1
    return 0
  end
  local okL, Look = pcall(require, "src.colosseum.field.Look51")
  local X2 = package.loaded["src.xd.XdCut2"]
  ch[67] = function(_, _, n)
    local a = s.actorOf and s:actorOf(n.recv)
    local pt = M.point(argV(n, 1), T)
    if not (a and pt and okL and Look and Look.ENABLED and X2 and X2.ON) then return 0 end
    Look.set(a, 2, pt)
    local L = a.look51
    if L then L.rate2, L.dir2, L.xd2 = X2.AT_ONCE, nil, true end
    M.stats.look67 = M.stats.look67 + 1
    return 0
  end
  ch[112] = function(_, _, n)
    local a, kind, row = nil, nil, nil
    if s.actorOf then a, kind, row = s:actorOf(n.recv) end
    if not a and kind == "row" and row then -- a row not placed yet (35.16 (1) shows it after): recoloured when its actor comes
      s._shiny112rows = s._shiny112rows or {}
      s._shiny112rows[row] = { k = math.floor(argN(n, 1)), rec = s.rec }
      if s.log then s:log(("xdnat8: 35.112 row %d: character row %d not placed yet (recoloured when it is)"):format(math.floor(argN(n, 1)), row)) end
      return 0
    end
    if not a then
      M.stats.shinyMiss = M.stats.shinyMiss + 1
      if s.log then s:log(("xdnat8: 35.112 row %d: no actor for the receiver (%s)"):format(math.floor(argN(n, 1)), tostring(n.recv and n.recv.v))) end
      return 0
    end
    s._shiny112 = s._shiny112 or setmetatable({}, { __mode = "k" })
    s._shiny112[a] = math.floor(argN(n, 1))
    M.dress(s)
    if not a.shiny1 then
      M.stats.shinyMiss = M.stats.shinyMiss + 1
      if s.log then s:log(("xdnat8: 35.112 row %d: no recolour yet for model %s (kept: tried each tick)"):format(math.floor(argN(n, 1)), tostring(a.m and a.m.rec and a.m.rec.name))) end
    end
    return 0
  end
  fl[42] = function(_, th, n)
    local rid = math.floor(argN(n, 1))
    if not s.floorAsked then
      local _, rec = s:roomOfRid(rid)
      s.floorAsked = true
      s._place42 = rec and { archive = rec.archive, x = argN(n, 2), y = argN(n, 3), z = argN(n, 4), facing = argN(n, 5) } or nil
      M.stats.warp42 = M.stats.warp42 + 1
      if s.log then s:log(("xdnat8: 38.42 floor %d at (%g, %g, %g) angle %g"):format(rid, argN(n, 2), argN(n, 3), argN(n, 4), argN(n, 5))) end
      s:floorChange(rid, 0)
    end
    th.done = true
    return VM.BLOCK
  end
  st45[35] = function(_, _, n)
    local a = setActor(s, argN(n, 1))
    if a then a.lock35 = true; M.stats.lock35 = M.stats.lock35 + 1 end
    return 0
  end
  local o24 = pl[24]
  pl[24] = function(vm, th, n)
    local row, mode, kind = math.floor(argN(n, 2)), math.floor(argN(n, 3)) % 65536, math.floor(argN(n, 4))
    if M.rides(kind) then
      local ok, r = pcall(M.ride, s, row, mode >= 32768 and -1 or mode, kind)
      if ok and r then M.stats.ride24 = M.stats.ride24 + 1; return r end
      M.stats.miss24 = M.stats.miss24 + 1
      if s.log then s:log(("xdnat8: 43.24 row %d kind %d: no set row in this room"):format(row, kind)) end
      return -1
    end
    M.stats.lift24 = M.stats.lift24 + 1
    if s.log then s:log(("xdnat8: 43.24 lift mode 0x%X kind %d (the port's lifts: models/LiftDoors)"):format(mode, kind)) end
    if type(o24) == "function" then return o24(vm, th, n) end
    return 0
  end
  ui[67] = function(_, _, n)
    s.money67 = { x = argN(n, 1), y = argN(n, 2) }
    M.stats.open67 = M.stats.open67 + 1
    return 0
  end
  ui[68] = function()
    s.money67 = nil
    M.stats.close68 = M.stats.close68 + 1
    return 0
  end
  pl[30] = function()
    M.stats.money30 = M.stats.money30 + 1
    return math.floor(num(s.state and s.state.money))
  end
  pl[29] = function(_, _, n)
    M.stats.money29 = M.stats.money29 + 1
    local v = M.addMoney(s.state, argN(n, 1))
    if s.log then s:log(("xdnat8: 43.29 money %+d -> %d"):format(math.floor(argN(n, 1)), v)) end
    return v
  end
end

function M.install(XS)
  if XS._xdnat8 then return end
  XS._xdnat8 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oAL = XS.afterLoad
  XS.afterLoad = function(s, ...)
    local r = oAL(s, ...)
    local pl = s._place42
    s._place42, s.money67 = nil, nil -- (s._shiny112 is weak by actor: a room's preprocess may run before this)
    local p = s.f and s.f.player
    if M.ON and pl and p and s.rec and s.rec.archive == pl.archive then
      p.x, p.z, p.facing = pl.x, pl.z, pl.facing
      p.move, p.path = nil, nil
      M.stats.place42 = M.stats.place42 + 1
      if s.log then s:log(("xdnat8: 38.42 arrival placed at (%g, %g) facing %g"):format(pl.x, pl.z, pl.facing)) end
    end
    return r
  end
  local oU = XS.update
  XS.update = function(s, dt)
    local r = oU(s, dt)
    if M.ON and (s._shiny112 or s._shiny112rows) then pcall(M.dress, s) end
    return r
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat8: 37.16 %d | 35.67 %d | 35.112 %d miss %d | 38.42 %d placed %d | 45.35 %d | 43.24 ride %d lift %d miss %d | 40.67 %d 40.68 %d | 43.30 %d 43.29 %d"):format(
    t.cry16, t.look67, t.shiny112, t.shinyMiss, t.warp42, t.place42, t.lock35, t.ride24, t.lift24, t.miss24, t.open67, t.close68, t.money30, t.money29)
end

return M
