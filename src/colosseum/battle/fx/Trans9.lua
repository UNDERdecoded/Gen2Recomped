-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE / LINK BATTLE STARTS GET THEIR TRANSITION (move fx round 9; round 7's fx/Trans7 covered the battles
-- started through field/FieldBattle18 only).
--
-- FROM CODE (start.dol): BATTLE MODE's battle start 0x80069A60 sets flag 0xE05 (0x801903B0 - the flag that skips the
-- field's fade-in afterwards) and calls the same transition start 0x8020DAD0 as native 102, with battle row 0x20A /
-- 0x20B / 0x20C by its style word (+0x04 = 0 / 1 / 2). Those rows' +0x10 is transition row 3 on the USA disc (the
-- rolling Poke Balls, wipe_ball00, sound 1127, 2.5 s): fx/Trans7 draws it from the cache (colosseum_fx7).
-- The battle's end is 0x801EFF44 for every battle: to black over 1.0 s.
-- Port:
--   * BATTLE MODE (front/BattleMode5, one "-- fx r9" line after its battle starts): the menu's last frame is copied
--     at the next draw, the battle waits while the field part runs, the reveal is drawn over the battle, the end
--     fades to black; no fade back (0xE05).
--   * a LINK battle in the 3D scene (online/ColoOnline battle3d, one "-- fx r9" line): fx/Trans7's field hooks as a
--     story battle, row 0x20A (single) / 0x20B (double). RECONSTRUCTED: the link battle's row is not traced (0x20A /
--     0x20B are BATTLE MODE's; the transition is the same row 3 for all three). The link battle waits during the
--     field part on both machines alike.

local M = {}
M.OFF = false
M.stats = { battleMode = 0, link = 0, err = nil }

local function Tr() return require("src.colosseum.battle.fx.Trans7") end

-- the battle row 0x8020DAD0 gets from BATTLE MODE's style
function M.modeRow(style)
  if style == 1 then return 0x20B elseif style == 2 then return 0x20C end
  return 0x20A
end

local function installBM(BM)
  if BM._fxTrans9 then return end
  BM._fxTrans9 = true
  local oUpdate, oDraw = BM.update, BM.draw
  function BM:update(dt, ...)
    local T = self._t9
    if T and not self.battle then Tr().release(T); self._t9, T = nil, nil end
    if T then
      if T.pending then return end                      -- the menu's frame is copied at the next draw
      if not Tr().update(T, dt or 0) then Tr().release(T); self._t9 = nil
      elseif T.phase == "field" then return end         -- the battle is "loading"
    end
    local b = self.battle
    if b and b.phase == "done" and not b.finished and not M.OFF then
      self._t9out = (self._t9out or 0) + math.min(dt or 0, 1 / 20) -- 0x801EFF44: to black over 1.0 s first
      if self._t9out < Tr().OUT then return end
    elseif not b then self._t9out = nil end
    return oUpdate(self, dt, ...)
  end
  function BM:draw(L, ...)
    local T = self._t9
    if T and T.pending then
      local b = self.battle
      self.battle = nil
      local me = self
      local ok, t = pcall(Tr().begin, self.f, T.id, function() oDraw(me, L) end)
      self.battle = b
      if ok and t then self._t9 = t; M.stats.battleMode = M.stats.battleMode + 1 else self._t9 = nil; M.stats.err = tostring(t) end
      T = self._t9
    end
    if T and T.phase == "field" and self.battle then
      love.graphics.clear(0, 0, 0, 1)
      local ok, e = pcall(Tr().draw, T, self.f)
      if not ok then M.stats.err = tostring(e); Tr().release(T); self._t9 = nil end
      return true
    end
    local r = oDraw(self, L, ...)
    if T and self.battle then
      local ok, e = pcall(Tr().draw, T, self.f)
      if not ok then M.stats.err = tostring(e); Tr().release(T); self._t9 = nil end
    end
    if self.battle and self._t9out then Tr().black(self.f, self._t9out / Tr().OUT) end
    return r
  end
end

-- BATTLE MODE's battle has just been made (bm.battle set)
function M.battleMode(bm, b)
  if M.OFF or Tr().DISABLE or not (bm and b and bm.f) then return end
  local BM = getmetatable(bm) and getmetatable(bm).__index
  if type(BM) ~= "table" then BM = require("src.colosseum.front.BattleMode5") end
  installBM(BM)
  local style = bm.cfg and bm.cfg.style or 0
  bm._t9 = { pending = true, id = M.modeRow(style) }
  bm._t9out = nil
end

-- a link battle has just been put on the field (f.battle = lb)
function M.link(f, lb)
  if M.OFF or Tr().DISABLE or not (f and lb) or f._trans7 then return end
  local T7 = Tr()
  local double = lb.b and lb.b.double
  local id = double and 0x20B or 0x20A
  local b = f.battle
  f.battle = nil
  local drawField = function() local F = getmetatable(f) and getmetatable(f).__index; local d = rawget(f, "draw") or (F and F.draw); if d then d(f) end end
  local ok, T = pcall(T7.begin, f, id, drawField)
  f.battle = b
  if not (ok and T) then M.stats.err = tostring(T); return end
  f._trans7 = T
  T7.hookField(f)
  T7.hookBattle(f, lb)
  M.stats.link = M.stats.link + 1
end

return M
