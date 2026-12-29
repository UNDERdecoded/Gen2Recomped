-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 28 XD-STORY (-- xd28s): THE POST-GAME'S ORRE COLOSSEUM DESK (D7_out talk_101_info, story 980 -> 990).
-- Installed by Xd24Story. FROM CODE (start.dol's class-40 table 0x8040BF38, row = native - 16):
--   * 40.23 (k) = 0x801C2E18 -> 0x80065104: a system menu of THREE rows whose labels are rows 0x34 / 0x35 / 0x36 of
--     resource 0x13 (0x8007CB7C (0x13, row) +0x10), at (0x32, 0x32), cursor 0; the pick is returned (0 = the first row).
--     The desk reads 0 = ENTER (-> colo_before_check), 1 = INFO, else leave. RECONSTRUCTED: the labels are the room's
--     own 35511 .. 35513 (ENTER / INFO / CANCEL, the three lines next to the desk's question 35510) - resource 0x13 is
--     not read.
--   * 40.29 (name, array, n, x, y, cursor) = 0x801C32C0: n >= 0x80 -> 0; else a menu of the n message ids held by the
--     script array (elements read as 40.59's are), the cursor's row first; B = -1 (the desk tests n - 1 and -1).
--   * 0.151 (array, index) = the array's element (the desk copies 0x207's set names into 0x208 with it).
-- The arrays are the port's runtime ones (Xd6Field: 7.16 / 7.17, s.arr6). No game data here.

local M = { ON = true }
M.DESK_LABELS = { 35511, 35512, 35513 }
M.stats = { n4023 = 0, n4029 = 0, n0151 = 0 }

local function A(n, k) local v = n and n.top and n.top(k); if v and type(v.v) == "number" then return v.v end; return 0 end

-- (pure) the runtime array behind a ref value
function M.arrayOf(s, v)
  s.arr6 = s.arr6 or {}
  local k = type(v) == "number" and v or 0
  s.arr6[k] = s.arr6[k] or {}
  return s.arr6[k]
end

-- (pure) a menu's labels from message ids
function M.labels(s, ids)
  local out = {}
  for i, id in ipairs(ids) do
    local t = (s.text and s:text(id)) or ""
    t = t:gsub("\1.", ""):gsub("\n.*", "")
    out[i] = t ~= "" and t or tostring(id)
  end
  return out
end

-- (pure) the n ids of a runtime array (elements 0 .. n - 1)
function M.idsOf(arr, n)
  local ids = {}
  for i = 0, math.max(0, math.min(n, 0x7F)) - 1 do ids[#ids + 1] = arr[i] or 0 end
  return ids
end

local function menu(s, th, opts, cursor, onB)
  return s:wait(th, "menu", function(w)
    local ev = s.f and s.f.events
    if not ev or #opts == 0 then w.result = 0; w.closed = true; return end
    local sel = math.max(1, math.min(#opts, (cursor or 0) + 1))
    ev.choiceBox = { sel = sel, opts = opts, cb = function(pick) w.result = pick or onB; w.closed = true end }
  end, function(w) return w.closed end)
end

function M.natives(s, nat)
  nat[40] = nat[40] or {}
  nat[0] = nat[0] or {}
  nat[40][23] = function(_, th)
    M.stats.n4023 = M.stats.n4023 + 1
    return menu(s, th, M.labels(s, M.DESK_LABELS), 0, #M.DESK_LABELS - 1)
  end
  nat[40][29] = function(_, th, n)
    M.stats.n4029 = M.stats.n4029 + 1
    -- the window ref is the receiver: (array, n, x, y, cursor) from the top; without one, the 40.59 layout
    local o = n.recv and 0 or 1
    local cnt = A(n, 2 + o)
    if cnt >= 0x80 then return 0 end
    local ar = n.top(1 + o)
    local ids = M.idsOf(M.arrayOf(s, ar and ar.v), cnt)
    return menu(s, th, M.labels(s, ids), A(n, 5 + o), -1)
  end
  -- the party checks (D7_out colo_before_check), on 43.44's members (Xd8Field.member):
  --   37.28 (0x801BC78C -> 0x801470C4) the record's +0 u16 = the species; 37.32 (0x801BC7FC -> 0x80146D60) +2 u16 =
  --   the held item; 43.35 (0x801C2004 -> 0x801C8D2C) the party's unpurified Shadow POKeMON (0x801468B0, 37.24's
  --   test); 43.53 (0x801C23C4 -> 0x80152CF0) the members passing 0x8014AC54 and 0x8014AB50 - RECONSTRUCTED as the
  --   members with a species (the two tests are not read)
  local X8 = require("src.xd.Xd8Field")
  local function party() return s.state and s.state.party or {} end
  nat[37] = nat[37] or {}
  nat[43] = nat[43] or {}
  nat[37][28] = function(_, _, n) local m = X8.member(party(), n.recv); return m and (m.species or 0) or 0 end
  nat[37][32] = function(_, _, n) local m = X8.member(party(), n.recv); return m and (m.item or 0) or 0 end
  nat[43][35] = function() local c = 0; for _, m in ipairs(party()) do c = c + X8.isShadow(m) end; return c end
  nat[43][53] = function() local c = 0; for _, m in ipairs(party()) do if (m.species or 0) ~= 0 then c = c + 1 end end; return c end
  nat[0][151] = function(_, _, n)
    M.stats.n0151 = M.stats.n0151 + 1
    local ar = n.recv or n.top(1)
    local idx = n.recv and A(n, 1) or A(n, 2)
    return M.arrayOf(s, ar and ar.v)[idx] or 0
  end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if M.ON then pcall(M.natives, s, nat) end
    return nat
  end
  pcall(function() require("src.xd.Xd29Colo").install(XS) end) -- xd29s: the ORRE COLOSSEUM's battles (43.39, 40.72 / 40.74, 40.70 / 40.71)
  pcall(function() require("src.xd.XdPg1Mt").install(XS) end) -- xdpost1: MT. BATTLE's 100-win run (43.37 gifts, 43.52, 43.55 / 43.56 party snapshot, 43.60 ribbons)
  pcall(function() require("src.xd.XdGift1").install(XS) end) -- xdgift1: the gift / trade POKeMON 43.37 ids 7 .. 14 (TOGEPI, HORDEL's ELEKID, DUKING's trades), 43.45 own-OT test, 43.69 clear slot (XDGIFTS1=0 off)
  pcall(function() require("src.xd.XdPost2").install(XS) end) -- xdpost2: missed Shadows (state 2), MIROR B.'s teams (115 / 423) + rounds, 43.64 = the Shadow rows (XDPOST2=0 off)
  pcall(function() require("src.xd.XdPost4").install(XS) end) -- xdpost4: the battle record 42.27-42.35 (GREEVIL's snagged Shadow slots -> trainer 201's POKeMON; XDPOST4=0 off)
  pcall(function() require("src.xd.XdPost5").install(XS) end) -- xdpost5: the BATTLE CD player 38.51 / 38.52 / 38.53 / 38.60 (xd_bcd41.lua; XDPOST5=0 off)
  pcall(function() require("src.xd.XdPost6").install(XS) end) -- xdpost6: the knockout prize total 43.31 / 43.32 / 43.33 = value 793 (XDPOST6=0 off)
  pcall(function() require("src.xd.XdPost7").install(XS) end) -- xdpost7: 43.67 the give with a kind (BATTLE CD 35; XDPOST7=0 off)
end

return M
