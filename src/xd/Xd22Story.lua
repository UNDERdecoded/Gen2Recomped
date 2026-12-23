-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 22 (XD-STORY): the story from 630 on (installed by Xd6Field `-- xd20`).
--   * OLD SAVES: a member purified before round 21 kept its Shadow moves (round 21 gives the
--     POKeMON's own moves back at the purification: Xd21Story.restoreMoves). At a room's load
--     every purified member (party and PC boxes) that still knows a move of its Shadow row
--     (DeckData_DarkPokemon +0x0C..+0x12) gets its own moves (the Story row's +0x14..+0x1A).
--   * NATIVES read this round (start.dol, class 35 table 0x8040C0D8; FORMATS "Round 22 (XD-STORY)"):
--     35.58 (0x80298F80) / 35.59 (0x80298F18): the character's own routine stopped (0x802979AC),
--       flags 0x100 / 0x400 off and bit 31 on - and back: the port's XD characters run no routine
--       (no idle walk), so the port keeps the hold as a flag (a.hold22) for the walk net only;
--     35.102 (on) (0x80298634): the character's motion mode +0x54 kept in +0x57 and a walking
--       mode (4 / 5) stopped; off: put back - the same: kept as a flag;
--     35.87 (0x8029B700): +0x155 = 0 (35.88's "ready" back off: a.ready20 = nil);
--     35.98 (f) (0x802A2E58): +0x178 = f (kept: a.f178);
--     43.49 (0x801C2370 -> 0x8014BB50): the count of the 0x80 Shadow records (r13 - 0x42C0, 0x18 bytes) whose
--       state (0x8014B2F4) is 3 or more (0x8014B024: the snagged ones, purified included) - 43.59's walk with
--       the test 0x8014B024 instead of 0x8014B058 (state 4);
--     40.17 / 40.18, 38.34 / 38.50: Xd22Movie.
-- No game data here.

local M = { stats = { repaired = 0, natives = {} } }

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end
local function count(k) M.stats.natives[k] = (M.stats.natives[k] or 0) + 1 end

-- (pure) 43.49: the Shadow POKeMON snagged so far (purified included)
function M.snaggedCount(st)
  local seen, n = {}, 0
  for id, r in pairs(st and st.snags or {}) do if (r.snagged or r.purified) and not seen[id] then seen[id] = true; n = n + 1 end end
  for _, m in ipairs(M.members(st)) do if m.shadow and not seen[m.shadow] then seen[m.shadow] = true; n = n + 1 end end
  return n
end

function M.natives(s, nat)
  nat[43] = nat[43] or {}
  nat[43][49] = function() count("43.49"); return M.snaggedCount(s.state) end
  nat[35] = nat[35] or {}
  local c = nat[35]
  local function actor(n) return s.actorOf and s:actorOf(n.recv) or nil end
  c[58] = function(_, _, n) count("35.58"); local a = actor(n); if a then a.hold22 = true end; return 0 end
  c[59] = function(_, _, n) count("35.59"); local a = actor(n); if a then a.hold22 = nil end; return 0 end
  c[102] = function(_, _, n) count("35.102"); local a = actor(n); if a then a.pause22 = A(n, 1) ~= 0 or nil end; return 1 end
  c[87] = function(_, _, n) count("35.87"); local a = actor(n); if not a then return 0 end; a.ready20 = nil; return 1 end
  c[98] = function(_, _, n) count("35.98"); local a = actor(n); if a then a.f178 = A(n, 1) end; return 0 end
end

-- (pure) does the member know one of its Shadow row's moves?
function M.hasShadowMoves(mem, dark)
  local sr = dark and dark.shadow and mem and mem.shadow and dark.shadow[mem.shadow]
  if not (sr and sr.moves) then return false end
  local set = {}
  for _, id in ipairs(sr.moves) do if id and id > 0 then set[id] = true end end
  for _, id in ipairs(mem.moves or {}) do if set[id] then return true end end
  return false
end

-- (pure) the members of a state: party, then the PC boxes
function M.members(st)
  local out = {}
  for _, m in ipairs(st and st.party or {}) do out[#out + 1] = m end
  for _, b in ipairs(st and st.boxes or {}) do
    for _, m in pairs(b.mons or {}) do if type(m) == "table" then out[#out + 1] = m end end
  end
  return out
end

-- (pure) repair: purified members with Shadow moves get their own moves (decks = the battle data's decks)
function M.repair(st, decks)
  local dark, story = decks and decks.DarkPokemon, decks and decks.Story
  if not (dark and story) then return 0 end
  local S21 = require("src.xd.Xd21Story")
  local n = 0
  for _, mem in ipairs(M.members(st)) do
    if mem.shadow and mem.purified and M.hasShadowMoves(mem, dark) then
      local own = S21.ownMoves(dark, mem.shadow, story)
      if own then mem.moves = own; n = n + 1 end
    end
  end
  if n > 0 and st then st.dirty = true end
  M.stats.repaired = M.stats.repaired + n
  return n
end

function M.install(XS)
  if M._done then return end
  M._done = true
  pcall(function() require("src.xd.Xd22Movie").install(XS) end) -- the scripts' movies (38.34 / 38.50) + the news narration (40.17 / 40.18)
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  pcall(function() require("src.xd.Xd22Spot").install() end) -- the player spots a Shadow POKeMON in battle (0x80226148)
  pcall(function() require("src.xd.Xd22Pose").install() end) -- no T-pose: channels a clip has no track for hold the previous motion's values (HSD JObjs)
  pcall(function() require("src.xd.Xd23Story").install(XS) end) -- xd20 (r23 story): round 23's story natives / fixes
  pcall(function() require("src.xd.Xd24Story").install(XS) end) -- xd20 (r24 story): the common script (0.142), the TV mesh, prize money, the row's whiteout byte, foe natures
  local oUpd = XS.update
  XS.update = function(s, dt)
    pcall(require("src.xd.Xd22Pose").mark, s.f)
    return oUpd(s, dt)
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    local r = oLoad(s, rec)
    pcall(require("src.xd.Xd22Pose").mark, s.f)
    if not s._xd22repair and s.f and s.state then
      s._xd22repair = true
      pcall(function()
        local d = require("src.xd.XdBattle").data(s.f)
        local n = M.repair(s.state, d and d.xd and d.xd.decks)
        if n > 0 and s.log then s:log(("xd22: %d purified member(s) given their own moves back"):format(n)) end
      end)
    end
    return r
  end
end

return M
