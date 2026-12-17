-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LIGHT / RADIANT POKeMON ON THE WIRE - THE DESIGN, BEHIND A FLAG (online round 9).
--
-- docs/colosseum/COLOSSEUM_PLUS.md 7.8 ("the Light ledger"): Light and Radiant
-- POKeMON (a COLOSSEUM+ system, no gameplay yet) may be traded and battled
-- everywhere. A COLOSSEUM+ peer gets the Light data; a vanilla Colosseum or a
-- Gen 3 peer gets an ORDINARY POKeMON (Light moves swapped back, no bonus) and
-- the sender's save keeps a LEDGER row that restores the data when the
-- POKeMON comes home. This file is that wire field and the ledger, pure (no
-- LOVE, no game data), so the Light round only has to fill member.light.
--
-- THE FIELD. ColoMonCodec packets ("colo1") take an optional `lx` block:
--
--   lx = { v = 1,            format of this block
--          t = 0 | 1 | 2,    tier: none / LIGHT / RADIANT
--          g = 0..99999,     Glow (4,500 = LIGHT, 13,500 = RADIANT in the plan)
--          w = 0..9999,      link / Colosseum wins counted toward RADIANT
--          sw = { { s = 1..4, l = light move id, o = the move it replaced }, ... } (<= 4)
--          k = "<pid>:<tid>:<sid>:<line>" the ledger key (see L.key) }
--
-- ColoMonCodec.unpack keeps only the keys it knows, so a vanilla Colosseum
-- build (any round before this) drops `lx` without a word - nothing breaks,
-- and a member arrives ordinary. L.ENABLED (default false) gates every use:
-- off, no packet carries `lx` and an incoming one is ignored.
--
-- THE MEMBER. A COLOSSEUM+ party member's own record (the Light round writes
-- it): member.light = { tier, glow, wins, swaps = { { slot, light, orig } } }.
--
-- BATTLES. L.battleLight: the Light layer runs only when both hellos say
-- COLOSSEUM+ with Light on and the room rule is not "classic"; against a
-- vanilla or Gen 3 peer it is off for BOTH sides (both machines compute the
-- same battle: the lockstep hash stays equal).

local L = {}

L.ENABLED = false      -- the wire field: off until the Light round turns it on
L.V = 1
L.MAX_GLOW = 99999
L.MAX_WINS = 9999
L.MAX_MOVE = 1023
L.TIERS = { [0] = "none", [1] = "LIGHT", [2] = "RADIANT" }
L.LEDGER_MAX = 256      -- rows kept per save (oldest dropped first)

local function int(v, lo, hi)
  if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
  v = math.floor(v)
  if v < lo or v > hi then return nil end
  return v
end

-- ------------------------------------------------------------ the ledger key

-- (personality, OT id, OT secret id, species line): values that survive a
-- trade in Colosseum and the Gen 3 games. lineOf(species) -> the line's first
-- species (an evolution keeps its key); without it the species itself.
function L.key(m, lineOf)
  if type(m) ~= "table" then return nil end
  local pid = int(m.pid or m.personality, 0, 2 ^ 32 - 1)
  local sp = int(m.species, 1, 65535)
  if not (pid and sp) then return nil end
  local tid = int(m.otId, 0, 65535) or 0
  local sid = int(m.otSid or m.secretId, 0, 65535) or 0
  local line = sp
  if type(lineOf) == "function" then
    local ok, v = pcall(lineOf, sp)
    if ok and int(v, 1, 65535) then line = math.floor(v) end
  end
  return ("%d:%d:%d:%d"):format(pid, tid, sid, line)
end

-- ------------------------------------------------------------ the wire block

-- member.light -> lx (nil when the member has no Light data / the flag is off)
function L.pack(m, lineOf, force)
  if not (L.ENABLED or force) or type(m) ~= "table" or type(m.light) ~= "table" then return nil end
  local li = m.light
  local t = int(li.tier, 0, 2) or 0
  local g = int(li.glow, 0, L.MAX_GLOW) or 0
  if t == 0 and g == 0 then return nil end
  local lx = { v = L.V, t = t, g = g, w = int(li.wins, 0, L.MAX_WINS) }
  local sw = {}
  for _, s in ipairs(type(li.swaps) == "table" and li.swaps or {}) do
    local slot, lm, om = int(s.slot, 1, 4), int(s.light, 1, L.MAX_MOVE), int(s.orig, 1, L.MAX_MOVE)
    if slot and lm and om and #sw < 4 then sw[#sw + 1] = { s = slot, l = lm, o = om } end
  end
  if #sw > 0 then lx.sw = sw end
  lx.k = L.key(m, lineOf)
  return lx
end

-- an incoming lx, checked and copied; nil, why when it is not one (the
-- POKeMON itself is never refused for a bad lx: the caller drops the block)
function L.check(lx)
  if type(lx) ~= "table" then return nil, "not a Light block" end
  local v = int(lx.v, 1, 999)
  if not v then return nil, "bad version" end
  local out = { v = v, t = int(lx.t, 0, 2), g = int(lx.g, 0, L.MAX_GLOW) }
  if not (out.t and out.g) then return nil, "bad tier / Glow" end
  if lx.w ~= nil then out.w = int(lx.w, 0, L.MAX_WINS); if not out.w then return nil, "bad wins" end end
  if lx.sw ~= nil then
    if type(lx.sw) ~= "table" or #lx.sw > 4 then return nil, "bad swaps" end
    out.sw = {}
    local seen = {}
    for _, s in ipairs(lx.sw) do
      local slot, lm, om = type(s) == "table" and int(s.s, 1, 4), type(s) == "table" and int(s.l, 1, L.MAX_MOVE), type(s) == "table" and int(s.o, 1, L.MAX_MOVE)
      if not (slot and lm and om) or seen[slot] then return nil, "bad swap" end
      seen[slot] = true
      out.sw[#out.sw + 1] = { s = slot, l = lm, o = om }
    end
  end
  if lx.k ~= nil then
    if type(lx.k) ~= "string" or not lx.k:match("^%d+:%d+:%d+:%d+$") or #lx.k > 48 then return nil, "bad key" end
    out.k = lx.k
  end
  return out
end

-- lx -> member.light (the member got its packet's moves already)
function L.apply(m, lx)
  local c = L.check(lx)
  if not (c and type(m) == "table") then return false end
  local swaps = {}
  for _, s in ipairs(c.sw or {}) do swaps[#swaps + 1] = { slot = s.s, light = s.l, orig = s.o } end
  m.light = { tier = c.t, glow = c.g, wins = c.w, swaps = swaps }
  return true
end

-- ------------------------------------------------------------ what a peer gets

-- a copy of the member for a peer: a COLOSSEUM+ peer gets it as it is (+ lx);
-- any other peer gets the ORDINARY POKeMON (each Light move back to the move it
-- replaced, no Light data). Returns copy, lx (nil for an ordinary copy).
function L.forPeer(m, peerPlus, lineOf)
  local copy = {}
  for k, v in pairs(m) do copy[k] = v end
  if type(m.moves) == "table" then copy.moves = {}; for i, v in pairs(m.moves) do copy.moves[i] = v end end
  if peerPlus and peerPlus.light then return copy, L.pack(m, lineOf) end
  copy.light = nil
  if type(m.light) == "table" then
    for _, s in ipairs(type(m.light.swaps) == "table" and m.light.swaps or {}) do
      local slot = int(s.slot, 1, 4)
      if slot and copy.moves and copy.moves[slot] == s.light and int(s.orig, 1, L.MAX_MOVE) then copy.moves[slot] = s.orig end
    end
  end
  return copy, nil
end

-- what goes on the wire for any peer (the c_party goes out before the peer's
-- hello is read): the ORDINARY member (codec fields) plus lx when the flag is
-- on. A vanilla build drops lx; a COLOSSEUM+ build restores from it (L.restore).
function L.wireMember(m, lineOf)
  local copy = L.forPeer(m, nil, lineOf)
  return copy, L.pack(m, lineOf)
end

-- ------------------------------------------------------------ the ledger (save.plus.lightLedger)

-- a send to a peer that cannot carry Light: remember it. ledger = { rows = { [key] = row }, order = { key... } }
function L.record(ledger, m, lineOf, when)
  if type(ledger) ~= "table" or type(m) ~= "table" or type(m.light) ~= "table" then return nil end
  local lx = L.pack(m, lineOf, true)
  if not (lx and lx.k) then return nil end
  ledger.rows = type(ledger.rows) == "table" and ledger.rows or {}
  ledger.order = type(ledger.order) == "table" and ledger.order or {}
  if not ledger.rows[lx.k] then ledger.order[#ledger.order + 1] = lx.k end
  ledger.rows[lx.k] = { lx = lx, at = tonumber(when) or os.time() }
  while #ledger.order > L.LEDGER_MAX do
    local old = table.remove(ledger.order, 1)
    ledger.rows[old] = nil
  end
  return lx.k
end

-- a member arrived (packet lx first, else this save's ledger): restore its Light
-- data. Returns "packet" | "ledger" | nil. Moves it learned elsewhere are kept:
-- the Light moves are only listed (member.lightOffer) for a forget-move choice.
function L.restore(ledger, m, lx, lineOf)
  if type(m) ~= "table" then return nil end
  local src
  if lx ~= nil and L.check(lx) then src = "packet"
  else
    local k = L.key(m, lineOf)
    local row = k and type(ledger) == "table" and type(ledger.rows) == "table" and ledger.rows[k]
    if row then lx, src = row.lx, "ledger" end
  end
  if not src or not L.apply(m, lx) then return nil end
  -- the wire always carries the ORDINARY moves (L.wireMember); a slot that still
  -- holds the move a Light move replaced gets the Light move back, any other
  -- Light move is offered
  local offer = {}
  for _, s in ipairs(m.light.swaps) do
    local has = false
    for _, id in pairs(m.moves or {}) do if id == s.light then has = true end end
    if not has and type(m.moves) == "table" and m.moves[s.slot] == s.orig then m.moves[s.slot] = s.light; has = true end
    if not has then offer[#offer + 1] = s.light end
  end
  m.lightOffer = #offer > 0 and offer or nil
  if src == "ledger" then
    local k = L.key(m, lineOf)
    if k and ledger.rows then ledger.rows[k] = nil end
    for i, ok in ipairs(ledger.order or {}) do if ok == k then table.remove(ledger.order, i) break end end
  end
  return src
end

-- ------------------------------------------------------------ battles

-- the link hellos' plus blocks (ColoPlus9.hello / clean) and the room rules
function L.battleLight(mine, theirs, rules)
  if not (type(mine) == "table" and mine.light and type(theirs) == "table" and theirs.light) then return false end
  if type(rules) == "table" and (rules.classic or rules.light == false) then return false end
  return true
end

return L
