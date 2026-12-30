-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (-- xdmich1): THE SNAG MACHINE BYTE (player record sub-block 1 +0x959) in the port's player state.
-- FROM CODE (start.dol USA, GC-SAVES-6 kit gc/gcsave6 CKPT 1, re-read here):
--   * 43.65 (value, update) (dispatcher table 0x8040BBD8 idx 43 -> fn table 0x8040BE60) -> setter 0x80152A50(player,
--     value, update): +0x959 = value; update ~= 0 also swaps the field player's model at once. Callers: M5_labo_1F
--     snatch_give (2, 1) at story 80, D3_ship_bridge recovery_rinto (1, 1) with story 750, S2_building_2F_2 snatch_put
--     (2, 1) with story 800 (common24 flagshop = debug). Pushes: update first, value last (n.top(1) = value).
--   * The ROOM LOAD picks the player's model from +0x959 (0x8014D874 with +0x958 passed as 0 by the field calls
--     0x8011E55C / 0x80151B10 / 0x80151BE0): 0 rinto_0000 (file 0x16C9), 1 rinto_2000 (0x2025), 2 rinto_1000 (0x169F,
--     the machine on his arm). A script's 35.70 on the player (XdCut9.player70) lasts until the next room load.
--   * ITEM > BALL in battle (0x800A4C40): after the box-space check, 0x80152AD8 reads the battle copy of +0x959; unless
--     it is 2 or the battle kind is 12 / 13 the game shows msg 0x5000 (20480, "You need the SNAG MACHINE") and the ball
--     is not used (return 1 = back to the bag); else 0x801F924C (msg 0xC378 when it refuses) and the throw.
-- PORT: XdState.snag (0 / 1 / 2) is set by 43.65 and saved with the state; a state without it (older saves) derives it
-- from the story value 964 (GcXdField.snagForStory: < 90 -> 0, 90..749 -> 2, 750..799 -> 1, >= 800 -> 2 - the same rule
-- the card export uses). The room load swaps the field player to the byte's model BEFORE the room's scripts run (so a
-- preprocess 35.70, e.g. M5_out's rinto_1100, still wins). XD battles refuse a ball with line 20480 when the byte is not
-- 2 (battle kind 12 / 13 excepted); RECONSTRUCTED: the port refuses at the throw (no ball spent, no throw), the game in
-- the bag (XdBag1's USE path; not changed here). XDMICH1=0 = before.
-- No game data here.

local M = { ON = os.getenv("XDMICH1") ~= "0" }
M.FILE = { [0] = 0x16C9, [1] = 0x2025, [2] = 0x169F } -- rinto_0000 / rinto_2000 / rinto_1000
M.MSG_NO_MACHINE = 0x5000
M.FREE_KINDS = { [12] = true, [13] = true }
M.STORY = 964
M.stats = { set = 0, room = 0, swaps = 0, refused = 0 }

local function XF() return require("src.save_convert.GcXdField") end

-- ---- pure ---------------------------------------------------------------------------------------------
-- the byte for a state: its own (43.65 / a card), else from the story value
function M.snag(st)
  if type(st) ~= "table" then return 0 end
  local v = tonumber(st.snag)
  if v == 0 or v == 1 or v == 2 then return v end
  local story = type(st.vals) == "table" and tonumber(st.vals[M.STORY]) or 0
  return XF().snagForStory(story) or 0
end

function M.setSnag(st, v)
  v = tonumber(v)
  if type(st) ~= "table" or not (v == 0 or v == 1 or v == 2) then return false end
  if st.snag ~= v then st.snag = v; st.dirty = true end
  M.stats.set = M.stats.set + 1
  return true
end

-- the field player's model file for the byte
function M.baseFile(st) return M.FILE[M.snag(st)] or M.FILE[0] end

-- ITEM > BALL allowed? (byte 2, or battle kind 12 / 13)
function M.canThrow(st, kind) return M.snag(st) == 2 or M.FREE_KINDS[tonumber(kind) or -1] == true end

-- ---- field --------------------------------------------------------------------------------------------
-- swap the field player to model file `fid` (as XdCut9.player70); true when swapped
function M.swapPlayer(s, fid)
  local f = s and s.f
  local a = f and f.player
  local chars = f and f.index and f.index.characters
  if not (a and chars and fid and f.modelRec) then return false end
  local _, row = require("src.xd.Xd20Story").charByFile(chars, fid)
  if not (row and row.name) then return false end
  local cur = a.crow89 or a.crow
  if type(cur) == "table" and cur.name == row.name and a.m and a.m.rec and a.m.rec.name == row.name then return false end
  local rec = f:modelRec(row.name, "people_archive")
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(A.model, f, rec)
  if not (rec and ok and m and m.mesh) then return false end
  a.m, a.clip, a.clipIx, a.role = m, nil, nil, nil
  require("src.xd.XdCut9").setCrow(a, row)
  pcall(function() a:setRole("idle") end)
  M.stats.swaps = M.stats.swaps + 1
  return true
end

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end

function M.natives(s, nat)
  if not M.ON then return end
  nat[43] = nat[43] or {}
  nat[43][65] = function(_, _, n)
    local v, upd = num(n.top(1)), num(n.top(2))
    if M.setSnag(s.state, v) and upd ~= 0 then pcall(M.swapPlayer, s, M.FILE[v]) end
    if s.log then pcall(s.log, s, ("43.65 snag machine byte %d (update %d)"):format(v, upd)) end
    return 0
  end
end

function M.install(XS)
  if type(XS) ~= "table" or XS._xdmich1 then return end
  XS._xdmich1 = true
  local o = XS.natives
  if type(o) == "function" then
    XS.natives = function(s)
      local nat = o(s)
      if type(nat) == "table" then pcall(M.natives, s, nat) end
      return nat
    end
  end
  local oL = XS.loadRoom
  if type(oL) == "function" then
    XS.loadRoom = function(s, ...)
      if M.ON and s and s.f and s.f.player then -- before the room's scripts: a preprocess 35.70 still wins
        local okS, sw = pcall(M.swapPlayer, s, M.baseFile(s.state))
        if okS and sw then M.stats.room = M.stats.room + 1 end
      end
      return oL(s, ...)
    end
  end
  pcall(M.installBattle)
end

-- ---- battle -------------------------------------------------------------------------------------------
local function battleState(self)
  local f = self and self.f
  local st = f and f.scripts and f.scripts.state
  if type(st) ~= "table" then local okS, S = pcall(require, "src.xd.XdState"); st = okS and S and S.current or nil end
  return st
end

function M.installBattle()
  local B19 = require("src.colosseum.battle.Battle19")
  if B19._xdmich1 then return end
  B19._xdmich1 = true
  local oBall = B19.doBall
  B19.doBall = function(self, ch, ev)
    if M.ON and type(self) == "table" and self.xd17 and not self.xdWild and type(ev) == "table" then
      local row = self.xdBattle
      if not M.canThrow(battleState(self), row and row.kind) then
        M.stats.refused = M.stats.refused + 1
        ev[#ev + 1] = { t = "msg", id = M.MSG_NO_MACHINE, xdmich1 = true }
        return
      end
    end
    return oBall(self, ch, ev)
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdmich1: 43.65 %d | room swaps %d (all %d) | balls refused %d"):format(t.set, t.room, t.swaps, t.refused)
end

return M
