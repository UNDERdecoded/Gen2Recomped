-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-12 (-- xdcut12): MT. BATTLE's class-40 talk natives - the MOVE DELETER (40.35) and the
-- MEW TUTOR's quiz (40.77 / 40.78) - and 35.64's real two-clip cross-fade (XdCut12 played clip b alone). Installed from
-- XdCut1.install after XdCut13. Env XDCUT12=0 = before (the three natives missing -> the VM's 0; b alone).
-- FROM CODE (start.dol USA; class 40 table 0x8040BF38, entry = fn - 16):
--   * 40.35 (member) = case 0x801C3584 -> 0x800378C0: member < 6 and a POKeMON there -> the POKeMON screen
--     0x80037390 (mode 0x11 = pick one of its moves): the move SLOT 0..3, -1 = backed out / no member.
--     D2_pc_1F talk_109_jiji2: 37.25 (slot) names it (40.28 code 57), 37.17 (slot) forgets it.
--   * 40.77 () = case 0x801C3DD4 -> 0x802A4A08 -> 0x802A5DCC (the record 0x804E0CC8): FIVE questions, each a
--     message (0x801172CC) + a two-answer box (0x80064A08; B asks again):
--       Q1 50939 (C6FB), two of answers t[0..2] at random:   0: s0 += 2, s4 = r3 + 1 | 1: s0 += 3, s4 = 1 |
--          2: s0 += 4, s4 = 1 - r3                                            (rN = a random 0..N-1)
--       Q2 a random "next question" line (0x802FBAC8, five) + 50943 (C6FF), two of t[3..6]:
--          0: s2 += 2 | 1: s2 -= 2 | 2: s6 += 3 | 3: s2 = r7 - 3
--       Q3 (0x802A5BA8) line + 50948 (C704), two of t[7..10]: 0: s2 += 2 | 1: s2 += r3 + 1 | 2: s4 += r3 + 1 |
--          3: r10 < 5 -> s2 -= 2, else s4 += r5 - 1
--       Q4 (0x802A58EC) line + question v = t[11 + r3], answers t[19 + 2v], t[20 + 2v] in that order:
--          answer 0: s6 -= d, s0 *= 2 | answer 1: s6 += d, s0 *= r3 + 1   (d = 3 / r3 + 2 / r4 + 1 for v 0 / 1 / 2)
--       Q5 (0x802A5260) question v = t[14 + r5], answers t[25 + 2v], t[26 + 2v]; m = rMOD + ADD (v: 487+153,
--          384+179, 308+204, 204+256, 51+307): answer 0: s0 = s0 * m >> 8 | answer 1: the largest of |s2| |s4| |s6|
--          (ties -> the later one) * m >> 8; v 0 also sets k8 = 1 (answer 0) / 2 (answer 1).
--       then s6 > 0 -> s0 += r(2 s6 + 1) - s6 (>= 0); the CATEGORY (0x802A5034): A = s2, S = s4, B = s6 sorted high
--       first (swap only when lower): S top and unique -> 0, B -> 1, A -> (third B, second > third, third <= 0) ? 2 : 3;
--       else two tied on top above the third: third S -> 3, B -> 2, A -> 4; else s0 += |s2| + |s4| + |s6|, 5.
--       The ROW (0x802A4D68): category 0's tier = s2 > s6 and s2 >= 0 -> 3, s2 >= 0 -> 2, else 1 (k8 1 / 2: 30%
--       a random row of 11..13 / 8..10); the others tier 1 with a chance 60 / 100 / 70 / 70 / 100: r100 < chance
--       -> a random row OF that tier, else NOT of it. Its group moves (0x802A4BF4 / 0x802A4A74) from the group
--       list starting at entry 48 - 4 s0 (s0 > 12: 0, the excess eats the picks); then 50977 (C721), the moves
--       window (0x800A6138: "1: \1M".."4: \1M", 50989..92) and 50978 "These! You like?" YES / NO -> the answer
--       (0 = YES); -1 when no row. The record keeps the moves: 40.78 (k) = 0x802A49F0 = move k (u16).
--     Floor != 0x15 also loads archive 0x9EF (0x8019DF78, released 0x801059C0 after) and sets message value 0x59 =
--     6002 (0x80155144 = the message-value table 40.28 fills; 0x59 = the \1Y speaker, 6002 = the mark) - NOT a music
--     swap (xdcut16). D2_pc_1F is rid 0x15: the branch is not taken there; elsewhere the quiz's \1Y = the mark.
-- RECONSTRUCTED: the windows' look (the field's text box + choice box; the moves listed in one box before the
--   YES / NO); B on a quiz answer picks the second answer (the field's choice box) where the game asks again.
-- The tables are disc data: data/generated/xd_mew12.lua (XdMew12Import; in the cache since v42 -- xdre42). The MOVE TUTOR's
-- rows (40.65 / 40.66 / 40.69 / 40.79, not ported yet) are in data/generated/xd_tutor42.lua (XdTutor42Import.load, cache 42).
-- xdcut13 (XD-CUTSCENES-13): B on a quiz answer re-asks (FROM CODE, M.reaskKeys; XDCUT13REASK=0 = before); 35.17 /
--   35.18 / 35.77 end a running 35.64 cross-fade (FROM CODE 0x8029D950; XDCUT13CANCEL=0 = before).

local M = { ON = os.getenv("XDCUT12") ~= "0" }
M.stats = { n35 = 0, n77 = 0, n78 = 0, rows = 0, notab = 0 }
M.Q1, M.Q2, M.Q3, M.RESULT, M.LIKE, M.LINE1 = 50939, 50943, 50948, 50977, 50978, 50989
M.Q5 = { { 487, 153 }, { 384, 179 }, { 308, 204 }, { 204, 256 }, { 51, 307 } }
M.CHANCE = { [1] = 60, [2] = 100, [3] = 70, [4] = 70, [5] = 100 }

local function s16(v) v = math.floor(v) % 65536; return v >= 32768 and v - 65536 or v end
local function shr8(v) return math.floor(v / 256) end
local function rng(n)
  n = math.max(1, math.floor(n))
  local L = love
  local r = (L and L.math and L.math.random) and L.math.random() or math.random()
  return math.floor(r * n) % n
end
M.rng = rng

-- ---- pure: the quiz's scores ---------------------------------------------------------------------------------
function M.newState() return { s0 = 0, s2 = 0, s4 = 0, s6 = 0, k8 = 0 } end

function M.q1(st, a, r)
  r = r or rng
  if a == 0 then st.s0 = s16(st.s0 + 2); st.s4 = s16(r(3) + 1)
  elseif a == 1 then st.s0 = s16(st.s0 + 3); st.s4 = 1
  elseif a == 2 then st.s0 = s16(st.s0 + 4); st.s4 = s16(1 - r(3)) end
end
function M.q2(st, a, r)
  r = r or rng
  if a == 0 then st.s2 = s16(st.s2 + 2)
  elseif a == 1 then st.s2 = s16(st.s2 - 2)
  elseif a == 2 then st.s6 = s16(st.s6 + 3)
  elseif a == 3 then st.s2 = s16(r(7) - 3) end
end
function M.q3(st, a, r)
  r = r or rng
  if a == 0 then st.s2 = s16(st.s2 + 2)
  elseif a == 1 then st.s2 = s16(st.s2 + r(3) + 1)
  elseif a == 2 then st.s4 = s16(st.s4 + r(3) + 1)
  elseif a == 3 then
    if r(10) < 5 then st.s2 = s16(st.s2 - 2) else st.s4 = s16(st.s4 + r(5) - 1) end
  end
end
function M.q4(st, v, a, r)
  r = r or rng
  local d = (v == 0 and 3) or (v == 1 and r(3) + 2) or (r(4) + 1)
  if a == 0 then st.s6 = s16(st.s6 - d); st.s0 = s16(st.s0 * 2)
  else st.s6 = s16(st.s6 + d); st.s0 = s16(st.s0 * (r(3) + 1)) end
end
function M.q5(st, v, a, r)
  r = r or rng
  local p = M.Q5[v + 1] or M.Q5[1]
  local m = r(p[1]) + p[2]
  if a == 0 then st.s0 = s16(shr8(st.s0 * m))
  else
    local a2, a4, a6 = math.abs(st.s2), math.abs(st.s4), math.abs(st.s6)
    if a2 > a4 and a2 > a6 then st.s2 = s16(shr8(st.s2 * m))
    elseif a4 > a2 and a4 > a6 then st.s4 = s16(shr8(st.s4 * m))
    else st.s6 = s16(shr8(st.s6 * m)) end
  end
  if v == 0 then st.k8 = (a == 0) and 1 or 2 end
end
function M.jitter(st, r)
  r = r or rng
  if st.s6 > 0 then
    st.s0 = s16(st.s0 + r(2 * st.s6 + 1) - st.s6)
    if st.s0 < 0 then st.s0 = 0 end
  end
end

-- the category 0..5 (may raise s0 for 5)
function M.category(st)
  local v = { st.s2, st.s4, st.s6 }
  local l = { "A", "S", "B" }
  for i = 1, 2 do
    for j = i + 1, 3 do
      if v[i] < v[j] then v[i], v[j] = v[j], v[i]; l[i], l[j] = l[j], l[i] end
    end
  end
  if l[1] == "S" and v[1] ~= v[2] then return 0 end
  if l[1] == "B" and v[1] ~= v[2] then return 1 end
  if l[1] == "A" and v[1] ~= v[2] then
    if l[3] == "B" and v[2] > v[3] and v[3] <= 0 then return 2 end
    return 3
  end
  if v[1] == v[2] and v[1] > v[3] then
    if l[3] == "S" then return 3 end
    if l[3] == "B" then return 2 end
    if l[3] == "A" then return 4 end
  end
  st.s0 = s16(st.s0 + math.abs(st.s2) + math.abs(st.s4) + math.abs(st.s6))
  return 5
end

-- the row for a category (rows = the category's list), or nil
function M.pickRow(cat, st, rows, r)
  r = r or rng
  if type(rows) ~= "table" or #rows == 0 then return nil end
  local tier, chance = 1, M.CHANCE[cat] or 100
  if cat == 0 then
    tier = (st.s2 > st.s6 and st.s2 >= 0) and 3 or (st.s2 >= 0 and 2 or 1)
    chance = 100
    if st.k8 == 1 and r(100) < 30 then return rows[11 + r(3)] end
    if st.k8 == 2 and r(100) < 30 then return rows[8 + r(3)] end
  end
  local same = chance == 100 or r(100) < chance
  local list = {}
  for _, row in ipairs(rows) do
    if (row.tier == tier) == same then list[#list + 1] = row end
  end
  if #list == 0 then return nil end
  return list[r(#list) + 1]
end

-- does a group entry's flags match a placeholder (0x802A4A74)
function M.matches(ph, flags)
  flags = flags or 0
  local function bit(b) return math.floor(flags / b) % 2 == 1 end
  if ph == 0x800F then return true end
  if ph == 0x8001 then return bit(1) end
  if ph == 0x8002 then return bit(2) end
  if ph == 0x8004 then return bit(4) end
  if ph == 0x8008 then return bit(8) end
  if ph == 0x800C then return bit(4) or bit(8) end
  if ph == 0x8102 then return not bit(2) end
  return false
end
-- 0x802A4A74: from entry `from` (1-based) to the list's end, the entries matching ph whose move is not in
-- moves[1..nprev]; want 0 -> the count, else the want-th one's move (the count if there are fewer)
function M.resolve(grp, from, ph, moves, nprev, want)
  local n = 0
  for e = math.max(1, from), #grp do
    local g = grp[e]
    if not g or not g[1] or g[1] == 0 then break end
    if M.matches(ph, g[2]) then
      local dup = false
      for k = 1, nprev do if moves[k] == g[1] then dup = true; break end end
      if not dup then
        n = n + 1
        if want ~= 0 and n == want then return g[1] end
      end
    end
  end
  return n
end
-- 0x802A4BF4: the row's moves with every group placeholder replaced (a new list)
function M.fill(row, s0, grp, r)
  r = r or rng
  local mv = { row[1] or 0, row[2] or 0, row[3] or 0, row[4] or 0 }
  local base, excess
  if s0 > 12 then base, excess = 1, s0 - 12 else base, excess = 49 - 4 * math.max(0, s0), 0 end
  local cur, tries = base, 0
  for k = 1, 4 do
    local guard = 0
    while mv[k] >= 0x8000 and guard < 200 do
      guard = guard + 1
      local cnt = M.resolve(grp, cur, mv[k], mv, k - 1, 0)
      if cnt > 0 then
        local pick = r(math.floor(cnt / 2) + math.floor(cnt / 8) + 1)
        if pick >= cnt then pick = 0 end
        if excess ~= 0 then
          if excess > pick then excess, pick = excess - pick, 0 else excess, pick = 0, pick - excess end
        end
        mv[k] = M.resolve(grp, cur, mv[k], mv, k - 1, pick + 1)
        cur = cur + pick + 1
        break
      elseif tries < 2 then
        cur, tries = base, tries + 1
      else
        mv[k] = 0x800F
        if base <= 1 then break end
        base = base - 1; cur = base
      end
    end
    if mv[k] >= 0x8000 then mv[k] = 0 end
  end
  return mv
end

-- the whole result from a finished quiz (pure given r): moves or nil, the category
function M.result(st, T, r)
  M.jitter(st, r)
  local cat = M.category(st)
  local row = M.pickRow(cat, st, T.cats[cat + 1], r)
  if not row then return nil, cat end
  return M.fill(row, st.s0, T.grp, r), cat
end

-- ---- the run side --------------------------------------------------------------------------------------------
local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut12: " .. line) end end
function M.tables(s)
  local f = s and s.f
  if f and f.mew12 ~= nil then return f.mew12 or nil end
  local t = f and require("src.xd.XdMew12Import").load(f.cache)
  if f then f.mew12 = t or false end
  return t
end

local function moveName(s, id) return require("src.xd.Xd10Field").moveName(s.f, id) end

-- 40.35: the move-slot picker
function M.pickMove(s, th, member)
  local mem = s.state and s.state.party and s.state.party[member + 1]
  if member < 0 or member >= 6 or not mem then return -1 end
  local ids = require("src.xd.Xd10Field").ids(mem)
  if #ids == 0 then return -1 end
  if M.PICK14 and s.f then return M.pickScreen14(s, th, mem, ids) end -- xdcut14: the POKeMON screen, mode 0x11
  return s:wait(th, "menu", function(w)
    local ev = s.f and s.f.events
    if not ev then w.result = -1; w.closed = true; return end
    local opts = {}
    for i, id in ipairs(ids) do opts[i] = moveName(s, id) end
    opts[#opts + 1] = "CANCEL"
    ev.choiceBox = { sel = 1, opts = opts, cb = function(pick)
      w.result = (type(pick) == "number" and pick >= 0 and pick < #ids) and pick or -1
      w.closed = true; s.choice8 = (s.choice8 or 0) + 1
    end }
  end, function(w) return w.closed end)
end

-- xdcut14 (XD-CUTSCENES-14): 40.35's real picker. FROM CODE: 0x800378C0 -> 0x80037390 (0x11, 0, member record):
--   the record 0x804297C8 (+0 mode, +1 state, +2 cursor, +4 result = -1, +0x18 new move = 0); mode bit 0x01 -> the
--   summary as floor screen 0x39D (0x80125BC4 / 0x80125D58); 0x80036FC0: mode bit 0x04 clear -> page 2 (MOVES) and
--   state 7, cursor 0; +0x18 = 0 -> the normal four rows under the MOVES header (cursor frame 0x205 at (sel + 1) * 0x2C,
--   0x80034170) and the DESCRIPTION panel; state 7's A capsule = 0x3C3B (15419 SET, 0x800361D4), B CANCEL; up / down
--   (0x80036CB8) clamp at the ends, only onto a slot with a move (0x80034EA8), cursor sound 0x8010FCA0; no page turn
--   (the left / right table 0x80322CC0 has no state-7 case); A (0x80036974): mode bit 0x10 -> close, result = the
--   cursor slot; B (0x800369D4): close, result -1; neither plays a sound. Mode bit 0x40 (the HM check 0x8013D4DC + line
--   15100) is not in 0x11 - the script decides. PORT: f.evo30Pick { xd35, del14 } (Xd35Learn routes its keys / draw
--   here) drawn as Xd38Summary's MOVES page with info38 = the cursor and A SET (u.pick14); the XD field's draw / keys
--   are wrapped per instance while it is up. RECONSTRUCTED: floor screen 0x39D's fades (the summary's own open fade is
--   used). XDCUT14PICK=0 = before (the field's list box).
M.PICK14 = os.getenv("XDCUT14PICK") ~= "0"
M.stats.pick14 = 0
function M.pickUi14(p)
  local u = p.bag and p.bag.ui
  if not u then return end
  u.learn35 = nil; u.info38 = p.sel; u.pick14 = true; u.canSwitch38 = false; u.page = 3
end
-- (pure) the cursor after up / down: clamp, skip to a slot that has a move (0x80036CB8)
function M.step14(sel, dir, n)
  local v = sel + dir
  if v > n then v = n end
  if v < 1 then v = 1 end
  return v
end
function M.pickKey14(f, p, key)
  local n = math.max(1, p.n or 4)
  if key == "up" or key == "w" or key == "down" or key == "s" then
    local v = M.step14(p.sel, (key == "up" or key == "w") and -1 or 1, n)
    if v ~= p.sel then p.sel = v; pcall(function() require("src.xd.Xd20Menu").play(f, 0x10) end) end
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then
    f.evo30Pick = nil; p.cb(p.sel - 1)
  elseif key == "escape" or key == "backspace" or key == "x" then
    f.evo30Pick = nil; p.cb(-1)
  end
  return true
end
local function hookField14(f)
  if rawget(f, "_pick14") then return end
  rawset(f, "_pick14", true)
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local oDraw, oKey, oPad = f.draw or F.draw, f.keypressed or F.keypressed, f.gamepadpressed or F.gamepadpressed
  local function mine(self) local p = rawget(self, "evo30Pick"); return p and p.del14 and p end
  local oTouch = f.touchpressed or F.touchpressed
  rawset(f, "draw", function(self, ...)
    local r = oDraw and oDraw(self, ...)
    if mine(self) then pcall(function() require("src.xd.Xd35Learn").drawPick(self, self:layout()) end) end
    local nm = rawget(self, "name14") -- 40.36: the name entry floor 0x390 over everything
    if nm and nm.scr then
      pcall(nm.scr.update, nm.scr, love.timer and love.timer.getDelta() or 1 / 60)
      love.graphics.setColor(1, 1, 1, 1); pcall(nm.scr.draw, nm.scr); love.graphics.setColor(1, 1, 1, 1)
    end
    return r
  end)
  rawset(f, "keypressed", function(self, key, ...)
    local nm = rawget(self, "name14")
    if nm and nm.scr then pcall(nm.scr.keypressed, nm.scr, key); return true end
    if mine(self) then return require("src.xd.Xd35Learn").pickKey(self, key) end
    if oKey then return oKey(self, key, ...) end
  end)
  rawset(f, "touchpressed", function(self, id, x, y, ...)
    local nm = rawget(self, "name14")
    if nm and nm.scr then pcall(nm.scr.touchpressed, nm.scr, id, x, y); return true end
    if oTouch then return oTouch(self, id, x, y, ...) end
  end)
  rawset(f, "gamepadpressed", function(self, j, b, ...)
    local nm = rawget(self, "name14")
    if nm and nm.scr then pcall(nm.scr.gamepadpressed, nm.scr, j, b); return true end
    if mine(self) then
      local map = { a = "return", b = "escape", dpup = "up", dpdown = "down" }
      return require("src.xd.Xd35Learn").pickKey(self, map[b] or b)
    end
    if oPad then return oPad(self, j, b, ...) end
  end)
end
function M.pickScreen14(s, th, mem, ids)
  return s:wait(th, "menu", function(w)
    local f = s.f
    hookField14(f)
    M.stats.pick14 = M.stats.pick14 + 1
    log(s, ("40.35: the POKeMON screen, mode 0x11 (%d moves)"):format(#ids))
    f.evo30Pick = { m = mem, sel = 1, n = #ids, xd35 = true, del14 = true,
      t0 = love and love.timer and love.timer.getTime() or 0,
      cb = function(slot)
        w.result = (type(slot) == "number" and slot >= 0 and slot < #ids) and slot or -1
        w.closed = true; s.choice8 = (s.choice8 or 0) + 1
        log(s, "40.35 -> " .. tostring(w.result))
      end }
  end, function(w) return w.closed end)
end

-- xdcut14: 40.36 (kind, index, flag) = the NAME RATER (M3_houseD_1F talk_127_jiji1: 40.36 (2, member, 1); a nonzero
--   result -> 50807 "Done! ... known as \0012", 0 -> 50805 "That is the same nickname as before"). FROM CODE: case ->
--   0x80033360 (kind, index): hides windows 0x37 / 0x40 / 0x38 / 0x41 (table 0x802EA9D8, 0x8010EB18 (w, 0)), then
--   0x80033290: 0x8003312C checks the target (kind 2 = party slot via 0x8014D6E0 (0, 3, i), kind 3 = 0..7, kind 4 =
--   0x801F1AB8, kinds 0 / 1 / 5 / 6 always; else 0), fills the record 0x80429794 (+0x18 kind, +0x1C index, +0x20 result
--   = 0, +0x24 flag) and runs FLOOR 0x390 = THE NAME ENTRY (0x80125BC4 / 0x80125D58; the other callers: 0x8002FA34
--   (0, 0) the new game's player name, 0x80218FB0 (4, 0) the caught POKeMON's nickname = Xd72Nick, 0x800459E4 (6, ..)),
--   returns +0x20 and shows the 4 windows again. PORT: kind 2 opens XdName (the caught-nickname screen's text, title
--   15122 via XdRun.nickText) over the field; result 1 when the name typed differs, else 0. RECONSTRUCTED: +0x20's
--   rule (written by the floor's code, not traced: "changed" fits 50805 / 50807). Other kinds: logged, 0.
--   XDCUT14NAME=0 = before (the VM's 0 = always "same nickname").
M.NAME14 = os.getenv("XDCUT14NAME") ~= "0"
M.stats.name14 = 0
-- (pure) the result of the name entry: 1 = a new nickname, 0 = kept
function M.nameResult14(old, new)
  if type(new) ~= "string" or new == "" or new == old then return 0 end
  return 1
end
-- xdcut14 (pure): the member 37.22 read (Xd8Field.member: recv = the party slot), kept only when its species is r
function M.memberOf14(s, n, r)
  local m = require("src.xd.Xd8Field").member(s.state and s.state.party, n and n.recv)
  if m and m.species == r then return m end
  return nil
end
-- (pure) the nickname 40.28 (50, v) prints for that member, nil = the species name as before
function M.nick14(mem, v)
  if type(mem) ~= "table" or mem.species ~= v then return nil end
  if type(mem.name) ~= "string" or mem.name == "" then return nil end
  return mem.name
end
function M.nameScreen14(s, th, kind, idx)
  local mem = kind == 2 and s.state and s.state.party and s.state.party[idx + 1]
  if kind ~= 2 or not mem then log(s, ("40.36 kind %d index %d: not ported -> 0"):format(kind, idx)); return 0 end
  local f = s.f
  if not (f and f.cache) then return 0 end
  return s:wait(th, "menu", function(w)
    hookField14(f)
    M.stats.name14 = M.stats.name14 + 1
    local N = require("src.xd.XdName")
    local okT, txt = pcall(f.cache.loadLua, f.cache, N.TEXT)
    local okR, XR = pcall(require, "src.xd.XdRun")
    if okT and type(txt) == "table" and okR and XR.nickText then txt = XR.nickText(txt, mem) end
    local old = tostring(mem.name or "")
    log(s, "40.36: floor 0x390 (name entry) for member " .. idx .. " " .. old)
    local ok, scr = pcall(N.new, { text = type(txt) == "table" and txt or {}, defaults = { old }, done = function(name)
      rawset(f, "name14", nil)
      w.result = M.nameResult14(old, name)
      if w.result == 1 then mem.name = name; if s.state then s.state.dirty = true end end
      log(s, "40.36 -> " .. w.result .. " " .. tostring(name))
      w.closed = true
    end })
    if not ok or not scr then w.result = 0; w.closed = true; return end
    pcall(scr.loadArt, scr, f.cache, nil)
    rawset(f, "name14", { scr = scr })
  end, function(w) return w.closed end)
end

-- xdcut14: THE QUIZ ANSWER BOX in XD's window art. FROM CODE 0x802A5E7C..0x802A5E9C: 0x80064A08 (0, {id a, id b}, 2,
--   0x34, 0xD1, 0, 2, 1) = window 0xAE built from the two message ids (0x8010EEAC, style 6), moved to (0x34, 0xD1) =
--   (52, 209) by 0x8010EFEC, run modal (0x801157D4 / 0x801156A8). Window 0xAE has no static elements in the cache (its
--   rows are made at run time by 0x8010EEAC - not decoded). RECONSTRUCTED: the frame / capsule / cursor of window 0x35
--   (the field's YES / NO, the same window family) widened to the longer answer, its top-left at (52, 209).
--   XDCUT14QUIZ=0 = before (the field's list box).
M.QUIZ14 = os.getenv("XDCUT14QUIZ") ~= "0"
M.QUIZ_AT = { 0x34, 0xD1 }
M.stats.quiz14 = 0
-- (pure) one element of window 0x35 widened by dw: the right column moves, the middle pieces / capsules / texts grow
function M.widen14(e, dw)
  local x, w = e.x or 0, e.w or 0
  if x >= 127 then return x + dw, w end
  if math.abs(w) >= 69 then return x, (w < 0 and w - dw or w + dw) end
  return x, w
end
function M.drawQuiz14(ui, f, c, ox, oy, s)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(f and f.cache)
  local ch = doc and W.chain(doc, 0x35)
  if not (ch and ui and ui.g) then return false end
  local tw = 0
  for _, t in ipairs(c.opts or {}) do
    local ok, v = pcall(ui.g.textWidth, ui.g, 0, t)
    if ok and type(v) == "number" then tw = math.max(tw, v * 1.05) end
  end
  local dw = math.max(0, math.ceil(tw) + 8 - 69)
  local X0, Y0 = M.QUIZ_AT[1], M.QUIZ_AT[2]
  local sel = c.sel or 1
  local tk, ck = 0, 0
  local now = love.timer.getTime()
  for _, it in ipairs(ch) do
    local e = it.e
    local x, w = M.widen14(e, dw)
    local p = e.part ~= 0 and doc.parts[e.part]
    if p and p.ttype == 0x12 then
      W.drawPart(f, doc, e.part, X0 + x, Y0 + e.y, w, e.h, { 255, 255, 255, 255 }, ox, oy, s)
    elseif p then
      ck = ck + 1
      if ck == sel then W.drawCapsule(f, doc, e.part, X0 + x, Y0 + e.y, w, 255, true, now, ox, oy, s) end
    elseif e.text and e.text ~= 0 then
      tk = tk + 1
      local t = c.opts and c.opts[tk] or ""
      ui.g:text(0, t, ox + (X0 + x) * s, oy + (Y0 + e.y + (e.h - 22 * 1.05) / 2) * s, { scale = 1.05 * s, color = { 1, 1, 1, 1 } })
    end
  end
  -- the cursor spots (0x4F / 0x50: x 28, y 17 / 54, 18 x 18)
  require("src.xd.Xd10Menu").cursor(ui, ox + (X0 + 28) * s, oy + (Y0 + 17 + (sel - 1) * 37) * s, 18 * s)
  return true
end
function M.quizBox14(ev, field)
  if not M.QUIZ14 or type(ev) ~= "table" or rawget(ev, "_quiz14") then return end
  local inner = ev.drawMenus
  if type(inner) ~= "function" then return end
  rawset(ev, "_quiz14", true)
  rawset(ev, "drawMenus", function(e, L, ...)
    local c = e.choiceBox
    if c and c.quiz14 then
      local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
      if okU and ui and ui.g then
        ui.g:begin(L)
        if e.lastPage and not e.box then pcall(require("src.xd.Xd24Msg").drawTalk, ui, { pages = { e.lastPage }, page = 1, shown = 1e9 }, 0, 0, 1, { alpha = 255, arrow = false }) end
        local ok, drawn = pcall(M.drawQuiz14, ui, field, c, 0, 0, 1)
        ui.g:finish()
        if ok and drawn then M.stats.quiz14 = M.stats.quiz14 + 1; return end
      end
    end
    return inner(e, L, ...)
  end)
end

local function strip(t) return (tostring(t or ""):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
function M.text(s, id)
  local ok, v = pcall(s.text, s, id)
  return ok and v or nil
end

-- xdcut13: FROM CODE 0x802A5E9C / 0x802A603C (each question's 0x80064A08 two-answer box): r3 < 0 (B) branches back
-- to the box call (0x802A5E78 / 0x802A6018) - the box opens again with the question still asked; only A answers.
-- PORT: a choice box tagged reask13 swallows the field's cancel keys (FieldMenus maps them to the LAST option), so
-- the same box stays up. Per-instance override on this XD field's events only (Colosseum's boxes never carry
-- reask13). XDCUT13REASK=0 = before (B picked the second answer).
M.REASK = os.getenv("XDCUT13REASK") ~= "0"
M.stats.reask = 0
M.CANCEL_KEYS = { escape = true, backspace = true, x = true }
function M.reaskKeys(ev)
  if not M.REASK or type(ev) ~= "table" or rawget(ev, "_reask13") then return end
  local inner = ev.menuKey
  if type(inner) ~= "function" then return end
  rawset(ev, "_reask13", true)
  rawset(ev, "menuKey", function(self, key, ...)
    local c = self.choiceBox
    if c and c.reask13 and M.CANCEL_KEYS[key] then
      M.stats.reask = M.stats.reask + 1
      return true
    end
    return inner(self, key, ...)
  end)
end

-- 40.77: the quiz (one wait; the boxes chain through their callbacks)
function M.quiz(s, th)
  local T = M.tables(s)
  if not T then
    M.stats.notab = M.stats.notab + 1
    log(s, "40.77: no MEW tutor tables (data/generated/xd_mew12.lua - NEXT CACHE) -> -1")
    return -1
  end
  return s:wait(th, "menu", function(w)
    local ev = s.f and s.f.events
    if not ev then w.result = -1; w.closed = true; return end
    -- xdcut16: 0x802A4A08: floor (0x80125AE4) != 0x15 -> archive 0x9EF loaded + message value 0x59 = 6002 (the
    -- speaker mark, not music) for the quiz, released after; D2_pc_1F IS rid 0x15, so its quiz keeps the speaker's name
    local rid16 = s.rec and s.rec.field and s.rec.field.rid
    log(s, ("40.77: the MEW tutor's quiz (floor %s%s)"):format(tostring(rid16), (rid16 and rid16 ~= 0x15) and ": \\1Y = the mark (0x59 = 6002)" or ""))
    local st = M.newState()
    local name = s.spk12
    if rid16 and rid16 ~= 0x15 and os.getenv("XDCUT16") ~= "0" then name = nil end -- xdcut16: 0x59 = 6002 -> the mark (Xd47Talk)
    local function say(id, after)
      ev.msgCodes = s.codes
      ev.speaker = name and { xdName = name } or nil
      if not ev:openText(id, nil, after) then after() end
    end
    M.reaskKeys(ev) -- xdcut13: B on a quiz answer box re-asks (0x80064A08 < 0 -> back to 0x802A5E78)
    local function choose(optIds, onPick)
      local opts = {}
      for i, id in ipairs(optIds) do opts[i] = strip(M.text(s, id) or ("#" .. tostring(id))) end
      M.quizBox14(ev, s.f) -- xdcut14: the answer box in XD's window art (0x80064A08 at 0x34, 0xD1)
      ev.choiceBox = { sel = 1, opts = opts, reask13 = M.REASK, quiz14 = M.QUIZ14, cb = function(pick) -- xdcut13: reask13; xdcut14: quiz14
        s.choice8 = (s.choice8 or 0) + 1
        if type(pick) ~= "number" or pick < 0 or pick >= #optIds then pick = #optIds - 1 end
        onPick(pick)
      end }
    end
    local function t(i) return T.text[i + 1] end
    local function intro(after) local ids = T.intro or {}; local id = ids[rng(#ids) + 1]; if id then say(id, after) else after() end end
    -- two of n answers at random (first, second distinct); the answer index of the one picked
    local function two(first, n, q, apply, after)
      local a = rng(n); local b = a
      while b == a do b = rng(n) end
      say(q, function() choose({ t(first + a), t(first + b) }, function(p) apply(p == 0 and a or b); after() end) end)
    end
    local function finish()
      local moves = M.result(st, T)
      log(s, ("40.77 scores s0 %d s2 %d s4 %d s6 %d k8 %d"):format(st.s0, st.s2, st.s4, st.s6, st.k8))
      if not moves then log(s, "40.77: no row -> -1"); w.result = -1; w.closed = true; return end
      s.mew12 = moves
      M.stats.rows = M.stats.rows + 1
      local names = {}
      for k = 1, 4 do names[k] = moveName(s, moves[k]) end
      log(s, "40.77 moves " .. table.concat(names, " / "))
      say(M.RESULT, function()
        local lines = {}
        for k = 1, 4 do
          local raw = M.text(s, M.LINE1 + k - 1) or (k .. ": \1M")
          lines[k] = strip((raw:gsub("\1M", names[k])))
        end
        ev.box = { pages = { lines }, page = 1, shown = 0, id = M.LINE1, onClose = function()
          say(M.LIKE, function()
            ev:openChoice(function(pick) s.choice8 = (s.choice8 or 0) + 1; w.result = (pick == 0) and 0 or 1; w.closed = true end)
          end)
        end }
      end)
    end
    -- Q1 .. Q5
    two(0, 3, M.Q1, function(a) M.q1(st, a) end, function()
      intro(function() two(3, 4, M.Q2, function(a) M.q2(st, a) end, function()
        intro(function() two(7, 4, M.Q3, function(a) M.q3(st, a) end, function()
          intro(function()
            local v = rng(3)
            say(t(11 + v), function() choose({ t(19 + 2 * v), t(20 + 2 * v) }, function(p) M.q4(st, v, p)
              local v5 = rng(5)
              say(t(14 + v5), function() choose({ t(25 + 2 * v5), t(26 + 2 * v5) }, function(p5) M.q5(st, v5, p5); finish() end) end)
            end) end)
          end)
        end) end)
      end) end)
    end)
  end, function(w) return w.closed end)
end

-- ---- 35.64's two-clip blend (item 3) ----------------------------------------------------------------------------
-- FROM CODE (XdCut12's 35.64 notes, 0x8029D828 / 0x800F2774 / 0x800F32D0): weight from 0 by 1/n a frame; clip a held
-- at its end - 1.5, clip b from frame 0 (XdCut12's handler starts b through 35.17). PORT: a.blend12 = { clip a, its
-- held frame, weight, step }; the pose = a * (1 - w) + b * w per joint channel (rotations by the short way round),
-- through the skeleton's chanHook while that actor poses. XD only: nothing sets blend12 outside these natives, so
-- the FieldActor wrappers below are no-ops for Colosseum. XDCUT12BLEND=0 = before (b alone).
M.BLEND = os.getenv("XDCUT12BLEND") ~= "0"
M.stats.blends = 0; M.stats.blendDrawn = 0
M.GAME_HZ = 60

local TWO_PI = math.pi * 2
-- (pure) a channel value from a toward b by w; channels 1..3 are angles (radians)
function M.mix(ch, a, b, w)
  if ch <= 3 then
    local d = (b - a) % TWO_PI
    if d > math.pi then d = d - TWO_PI end
    return a + d * w
  end
  return a + (b - a) * w
end
-- (pure) a blend record for clip a (frames) over n game frames
function M.newBlend(clipA, n)
  if not clipA or not n or n < 1 then return nil end
  local fr = math.max(0, (clipA.frames or 1) - 1.5)
  return { clip = clipA, frame = fr, w = 0, step = 1 / n, chanA = {} }
end
-- (pure) advance by dt seconds; true when done
function M.stepBlend(b, dt)
  b.w = b.w + (dt or 0) * M.GAME_HZ * b.step
  return b.w >= 1
end
-- the chanHook body: chan (clip b's channels, already evaluated) mixed with clip a's at its held frame
function M.blendChan(skel, chan, b)
  local An = require("src.colosseum.HsdAnim")
  local w = math.max(0, math.min(1, b.w))
  local ca = b.chanA
  for i = 1, skel.n do
    local j = skel.joints[i]
    local c = ca[i]; if not c then c = {}; ca[i] = c end
    c[1], c[2], c[3] = j.r[1], j.r[2], j.r[3]
    c[4], c[5], c[6] = j.t[1], j.t[2], j.t[3]
    c[7], c[8], c[9] = j.s[1], j.s[2], j.s[3]
  end
  for ji, tracks in pairs(b.clip.tracks or {}) do
    local c = ca[ji]
    if c then
      for ch, tr in pairs(tracks) do
        local v = An.evaluate(tr.keys, b.frame + (tr.start or 0))
        if v and v == v then c[ch] = v end
      end
    end
  end
  for i = 1, skel.n do
    local cb, c = chan[i], ca[i]
    if cb and c then for ch = 1, 9 do cb[ch] = M.mix(ch, c[ch], cb[ch], w) end end
  end
end

function M.installBlend()
  local A = require("src.colosseum.field.FieldActor")
  if A._xdcut12 then return end
  A._xdcut12 = true
  local oU, oD = A.update, A.draw
  A.update = function(self, dt)
    local b = rawget(self, "blend12")
    if b and M.stepBlend(b, dt) then rawset(self, "blend12", nil) end
    return oU(self, dt)
  end
  A.draw = function(self, vp, view, opts)
    local b = rawget(self, "blend12")
    local skel = b and self.m and self.m.mesh and self.m.mesh.skin and self.m.mesh.skin.skeleton
    if not skel then return oD(self, vp, view, opts) end
    local prev = skel.chanHook
    skel.chanHook = function(sk, chan, clip, frame)
      if prev then prev(sk, chan, clip, frame) end
      M.blendChan(sk, chan, b)
    end
    M.stats.blendDrawn = M.stats.blendDrawn + 1
    local ok, r = pcall(oD, self, vp, view, opts)
    skel.chanHook = prev
    if not ok then error(r, 0) end
    return r
  end
end

function M.natives(s, nat)
  if not M.ON then return end
  if M.BLEND then
    nat[35] = nat[35] or {}
    local o64 = nat[35][64]
    if type(o64) == "function" then
      nat[35][64] = function(vm, th, n)
        local r = o64(vm, th, n)
        if r == 1 then pcall(function()
          local a = s.actorOf and (s:actorOf(n.recv))
          local function arg(k) local v = n.top and n.top(k); local x = v and type(v.v) == "number" and v.v or 0; return x >= 0 and math.floor(x) or -math.floor(-x) end
          local clipA = a and a.m and require("src.colosseum.field.FieldActor").clip(a.m, arg(1))
          local b = M.newBlend(clipA, arg(3))
          if a and b then rawset(a, "blend12", b); M.stats.blends = M.stats.blends + 1; log(s, ("35.64 blend clip %d -> %d over %d frames drawn"):format(arg(1), arg(2), arg(3))) end
        end) end
        return r
      end
    end
    -- xdcut13: FROM CODE 35.17 / 35.77 -> 0x8029D950: 0x800F26D0 gives (clip +0x78, second clip +0x94 while flag 0x80 =
    -- blending, else -1); restart unless same clip AND no second -> during a blend it ALWAYS restarts through
    -- 0x8029DAD4 -> 0x802A3D44 -> 0x800F399C (one clip) = the cross-fade ends at once. 35.18 goes to 0x8029DAD4
    -- directly. D1_labo_B1 lovelina_battle: 35.64 (3, 79, 5) then 35.17 (78) at once -> no blend drawn there.
    -- XDCUT13CANCEL=0 = before (blend12 kept mixing the held clip a into the new clip).
    if os.getenv("XDCUT13CANCEL") ~= "0" then
      for _, k in ipairs({ 17, 18, 77 }) do
        local o = nat[35][k]
        if type(o) == "function" then
          nat[35][k] = function(vm, th, n, ...)
            pcall(function()
              local a = s.actorOf and n and s:actorOf(n.recv)
              if a and rawget(a, "blend12") then
                rawset(a, "blend12", nil); M.stats.cancel = (M.stats.cancel or 0) + 1
                log(s, ("35.%d ends the 35.64 cross-fade (0x8029D950 -> 0x800F399C)"):format(k))
              end
            end)
            return o(vm, th, n, ...)
          end
        end
      end
    end
  end
  nat[40] = nat[40] or {}
  local c = nat[40]
  local function A(n, k) local v = n and n.top and n.top(k); return v and type(v.v) == "number" and v.v or 0 end
  c[35] = function(_, th, n) M.stats.n35 = M.stats.n35 + 1; return M.pickMove(s, th, math.floor(A(n, 1)) % 256) end
  if M.NAME14 then c[36] = function(_, th, n) return M.nameScreen14(s, th, math.floor(A(n, 1)), math.floor(A(n, 2)) % 256) end end -- xdcut14: 40.36 the NAME RATER
  -- xdcut14: 37.22 (member) -> 40.28 (50, species) names the MEMBER: its nickname when it has one (the NAME RATER's
  -- "\0012, is it? That is quite a fine name" / "known as \0012" only read right with the nickname). RECONSTRUCTED
  -- (code 0x32's source is not traced; Xd8Field printed the species name). XDCUT14NICK=0 = before.
  if os.getenv("XDCUT14NICK") ~= "0" then
    nat[37] = nat[37] or {}
    local o22, o28 = nat[37][22], c[28]
    if type(o22) == "function" and type(o28) == "function" then
      nat[37][22] = function(vm, th, n, ...)
        local r = o22(vm, th, n, ...)
        s.mem14 = nil
        pcall(function() s.mem14 = M.memberOf14(s, n, r) end)
        return r
      end
      c[28] = function(vm, th, n, ...)
        local nm = (math.floor(A(n, 1)) == 50) and M.nick14(s.mem14, A(n, 2))
        if nm then s.codes = s.codes or {}; s.codes[50] = nm; return 0 end
        return o28(vm, th, n, ...)
      end
    end
  end
  c[77] = function(_, th) M.stats.n77 = M.stats.n77 + 1; return M.quiz(s, th) end
  c[78] = function(_, _, n)
    M.stats.n78 = M.stats.n78 + 1
    local k = math.floor(A(n, 1))
    return (s.mew12 and s.mew12[k + 1]) or 0
  end
end

function M.install(XS)
  if XS._xdcut12 then return end
  XS._xdcut12 = true
  if M.ON and M.BLEND then pcall(M.installBlend) end
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oM = XS.message
  if oM then
    XS.message = function(s, th, id, speaker, choice, name) -- the last speaker's name: the quiz's \1Y
      if name then s.spk12 = name end
      return oM(s, th, id, speaker, choice, name)
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut12: 40.35 %d 40.77 %d (rows %d, no table %d) 40.78 %d | 35.64 blends %d drawn %d cancelled %d | reask %d"):format(t.n35, t.n77, t.rows, t.notab, t.n78, t.blends, t.blendDrawn, t.cancel or 0, t.reask or 0) -- xdcut13: reask, cancel
end

return M
