-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-3 (-- xdnat3): hooks over XdCut7 / XdCut8 / Xd20Story so the face natives land on the
-- character the game means. Installed from XdCut1.install after XdCut8. Env XDNAT3=0 = before.
-- FROM CODE (start.dol USA):
--   * THE CHARACTER LOOKUP 0x802982D8 -> 0x80297854 (every class-35 native on a character) scans the live character
--     records (stride 0x1B0, count r13-0x4268, base r13-0x4264) for byte +0 != 0 (in use), +0x14 == the GIRI group and
--     +0x18 == the REL index. It never looks at visibility: a row the room placed (REL byte 0 bit 0x40) but a script
--     hid (35.16 (0) - the bit 0x80 / preprocess case) is still found, so 35.94 / 95 / 103 / 104 / 108 set their
--     state on a HIDDEN character and it shows with that state later. The port's actorOf only knows the visible
--     actors (Field.placeNpcs makes none for a hidden row), so XdCut7/8 counted a "miss" and dropped the state.
--     Seen in D1_labo_B1 lovelina_battle (35.94 on GIRI 11 = group 102 index 7 = row 8, hidden by preprocess
--     35.16 (0) at pc 79 unless story 964 == 340: then preprocess places + shows her on the lift, pc 283 .. 346),
--     D1_labo_B2 np_lovelina_talk (GIRI 5 = row 2) and M5_labo_1F sad_conference (GIRI 9 = row 6, and the player).
--     PORT: a per-room STAND-IN record per such row takes the state; it moves onto the row's actor once one exists.
--   * 35.70 (file) swaps the character's MODEL; the character's row is looked up from the model (0x80297018(model id)),
--     so the eye parts (row +0x2F..+0x32) and mouth parts (+0x28..+0x2E) 35.94 / 35.96 use are the NEW model's.
--     D6_out_dome ev_goligan_fight: REL row 2 = gaderi_0000 (character id 35, no mouth parts), row 3 = ardos_0000
--     (id 19); pc 1916 / 2432 35.70 (0x19300400) makes Gorigan gaderi_0100 (file 0x1930, mouth part 33) before his
--     35.96 at pc 2243. Xd20Story swapped the mesh but left FieldActor.crow on gaderi_0000, so XdCut8.faceOf found
--     no mouth joints. PORT: crow follows 35.70 (a clip-set view of XdCut3 keeps its slots over the new row).
--   * 35.70 on the PLAYER (39 calls: file 0x16A0 = rinto_1100, back with 0x16C9 = rinto_0000 in
--     M5_labo_1F snactch_machine_put etc.) - Xd20Story only handles REL rows. The room load picks the player's model
--     with 0x80152948(player, +0x958, +0x959): +0x958 == 1 -> 0x169E / 0x1EE2 / 0x16A0 (rinto_0100 / 2100 / 1100)
--     for +0x959 = 0 / 1 / 2, else 0x16C9 / 0x2025 / 0x169F (rinto_0000 / 2000 / 1000). The port's field player is
--     always rinto_0000 and does not keep +0x958 / +0x959, so a swap here would change the player's look room by
--     room; behind XDNAT3PLAYER=1 (default OFF) until a Dolphin frame settles which model the field shows.
-- No game data here.

-- xdnat5: XDNAT3PLAYER now ON by default (XDNAT3PLAYER=0 = before). FROM CODE: the field's room-load calls of
--   0x8014D874 (0x8011E55C, 0x80151B10 / 0x80151BE0) pass 0, so +0x958 is never read there (only the menu / card
--   calls 0x80030254 / 0x800562B0 / 0x800563CC pass 1 -> rinto_x100); the model follows +0x959 alone, which the
--   new game sets to 0 (0x8014D48C; 0x801CEDA8 - 2 only on the r13-0x558C == 1 start, 0x801CECAC) and only
--   38.117 (no script calls it) / 0x800675AC.. (a menu) change. FROM DOLPHIN RAM (xd/npc1 clean states fr6 story
--   280, fr21 570, fr24 890, s990spot): +0x958 = +0x959 = 0 in the trainer record copies (0x80474C60 /
--   0x80479580) and the field player (character 0x64) model word +0x1C = 0x16C90400 = rinto_0000 at all four -
--   the port's default; a 35.70 swap lasts until the next room load, as here.
local M = { ON = os.getenv("XDNAT3") ~= "0", PLAYER = os.getenv("XDNAT3PLAYER") ~= "0" }
M.stats = { ghost = 0, applied = 0, crow = 0, player = 0 }
-- the class-35 natives that only set state on the character (safe on a stand-in)
M.STATE = { 94, 95, 103, 104, 108 }
M.KEYS = { "blink94", "rate", "stride104", "scale108" }

-- ---- pure ---------------------------------------------------------------------------------------------
-- the room's stand-in records (reset when the room's GIRI group changes)
function M.ghosts(s)
  local g = s._ghost9
  if not g or g.group ~= s.group then g = { group = s.group, rows = {} }; s._ghost9 = g end
  return g.rows
end

-- the stand-in for REL row `row` (created on first use)
function M.ghostOf(s, row)
  local rows = M.ghosts(s)
  local g = rows[row]
  if not g then g = { ghost9 = row, touched = {} }; rows[row] = g; M.stats.ghost = M.stats.ghost + 1 end
  return g
end

-- copy a stand-in's touched state onto the actor; false when nothing was carried
function M.carry(g, a, noEyes)
  if not (g and a) then return false end
  local any = false
  for _, k in ipairs(M.KEYS) do
    if g.touched[k] then
      local v = g[k]
      if k == "blink94" and v and noEyes and noEyes(a.crow) then v = nil end
      a[k] = v
      any = true
    end
  end
  return any
end

-- the index row of model `name` (lowest id)
function M.rowByName(chars, name)
  local best, bid
  for id, r in pairs(chars or {}) do
    if type(r) == "table" and r.name == name and (not bid or id < bid) then best, bid = r, id end
  end
  return best, bid
end

-- point the actor's character row at `row` (keeps an XdCut3 clip-set view over it)
function M.setCrow(a, row)
  if not (a and type(row) == "table") then return false end
  local base = a.crow89 or a.crow
  if base == row then return false end
  if a.crow89 then
    a.crow89 = row
    if type(a.crow) == "table" then setmetatable(a.crow, { __index = row }) end
  else a.crow = row end
  if a.m then a.m.xdwalk1 = nil end
  return true
end

-- ---- hooks -----------------------------------------------------------------------------------------------
local function snap(t)
  local o = {}
  for _, k in ipairs(M.KEYS) do o[k] = t[k] end
  return o
end

function M.natives(s, nat)
  if not M.ON then return end
  local ch = nat[35]
  if type(ch) ~= "table" then return end
  for _, id in ipairs(M.STATE) do
    local o = ch[id]
    if type(o) == "function" then
      ch[id] = function(vm, th, n)
        s._ghost9on = true
        s._ghost9used = nil
        local ok, r = pcall(o, vm, th, n)
        s._ghost9on = nil
        local g = s._ghost9used
        s._ghost9used = nil
        if g and g.before then
          for _, k in ipairs(M.KEYS) do if g[k] ~= g.before[k] or id == 95 and k == "blink94" then g.touched[k] = true end end
          g.before = nil
        end
        if not ok then error(r, 0) end
        return r
      end
    end
  end
  if M.PLAYER then
    local o70 = ch[70]
    ch[70] = function(vm, th, n)
      local r = type(o70) == "function" and o70(vm, th, n) or 0
      pcall(M.player70, s, n)
      return r
    end
  end
end

-- XDNAT3PLAYER: 35.70 on the player swaps the player's model + row (kept for the room)
function M.player70(s, n)
  local _, kind = s:actorOf(n.recv)
  if kind ~= "player" then return end
  local v = n.top and n.top(1)
  local fid = v and type(v.v) == "number" and math.floor(v.v / 65536) or nil
  local f = s.f
  local chars = f and f.index and f.index.characters
  local X20 = require("src.xd.Xd20Story")
  local _, row = X20.charByFile(chars, fid)
  local a = f and f.player
  if not (a and row and row.name and f.modelRec) then return end
  local rec = f:modelRec(row.name, "people_archive")
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(A.model, f, rec)
  if rec and ok and m and m.mesh then
    a.m, a.clip, a.clipIx, a.role = m, nil, nil, nil
    M.setCrow(a, row)
    pcall(function() a:setRole("idle") end)
    M.stats.player = M.stats.player + 1
  end
end

-- per tick: stand-in state onto actors that now exist
function M.step(s)
  local g = s._ghost9
  if not (g and g.group == s.group and next(g.rows)) then return end
  local X7 = package.loaded["src.xd.XdCut7"]
  local noEyes = X7 and X7.noEyeParts
  for _, a in ipairs(s.f and s.f.npcs or {}) do
    local gh = a.row and g.rows[a.row]
    if gh then
      if M.carry(gh, a, noEyes) then M.stats.applied = M.stats.applied + 1 end
      g.rows[a.row] = nil
    end
  end
end

-- Xd20Story.applyModels: each swapped actor's row follows its new model
function M.wrapModels(X20)
  if type(X20) ~= "table" or X20._xdnat3 or type(X20.applyModels) ~= "function" then return end
  X20._xdnat3 = true
  local o = X20.applyModels
  X20.applyModels = function(s, ...)
    local r = o(s, ...)
    if M.ON and s and s.model20 and s.f then
      local chars = s.f.index and s.f.index.characters
      for _, a in ipairs(s.f.npcs or {}) do
        local name = a.row and s.model20[a.row]
        local cur = a.crow89 or a.crow
        if name and a.m and a.m.rec and a.m.rec.name == name and not (type(cur) == "table" and cur.name == name) then
          local row = M.rowByName(chars, name)
          if M.setCrow(a, row) then M.stats.crow = M.stats.crow + 1 end
        end
      end
    end
    return r
  end
end

function M.install(XS)
  if XS._xdnat3 then return end
  XS._xdnat3 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oA = XS.actorOf
  XS.actorOf = function(s, v)
    local a, kind, row = oA(s, v)
    if not a and M.ON and s._ghost9on and kind == "row" and row and not s._setup6 then
      local g = M.ghostOf(s, row)
      g.before = snap(g)
      s._ghost9used = g
      return g, kind, row
    end
    return a, kind, row
  end
  local oU = XS.update
  if type(oU) == "function" then
    XS.update = function(s, dt, ...)
      local r = oU(s, dt, ...)
      if M.ON and s.vm then local ok, e = pcall(M.step, s); if not ok then M.lastError = e end end
      return r
    end
  end
  pcall(function() M.wrapModels(require("src.xd.Xd20Story")) end)
  pcall(function() require("src.xd.XdMich1").install(XS) end) -- xdmich1: the Snag Machine byte (43.65, the room load's player model, the ITEM > BALL gate)
end

function M.hudLine()
  local t = M.stats
  return ("xdnat3: stand-ins %d carried %d | crow70 %d | player70 %d"):format(t.ghost, t.applied, t.crow, t.player)
end

return M
