-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-15 (-- xdcut15): THE MOVE TUTOR (M3_cave_1F_2 talk_129_baba1, the "TEACHER LADY") - the
-- natives her script needs: 40.65 / 40.66 / 40.69 / 40.79 + 37.36 / 37.37 / 0.152. Installed from XdCut1.install after
-- XdCut14. Env XDCUT15=0 = before (the natives missing -> the VM's 0: "I've taught your POKeMON all the moves").
-- FROM CODE (start.dol USA; class 40 table 0x8040BF38, class 37 0x8040BB7C, class 0 0x8040BBD8 (fn - 0x81)):
--   * the rows: common_rel slot 0x804E87EC, 0xC bytes (data/generated/xd_tutor42.lua, cache 42: move, milestone, flag).
--   * 40.65 () -> 0x8005EC30: 0x8005E414 builds the list - every row whose milestone's story value (xd_r8 milestones
--     [row].story, [r13 - 0x74E4] + row * 0x20 + 8) <= story value 0x3C4 (964), with its taught byte (flag, 0x801A02F0);
--     when EVERY listed row is taught (or none is listed) -> 0 (the script: 51019 "I've taught ... all the moves");
--     else the rows + a last CANCEL row (move 0) open WINDOW 0xE5 (0x8010EEAC); CANCEL / B -> -1; a pick k -> the
--     TABLE row k's move (lhzx [r13 - 0x7634] + k * 0xC: the list is a prefix of the table - milestones ascend) and a
--     taught row sets byte r13 - 0x5533 = 1 (40.69 reads it; the script: 51004 "Haven't I taught that move already?").
--   * 40.66 (move) -> 0x8005EBBC: every row with that move -> its flag SET (0x801A0340).
--   * 40.69 () -> 0x8005ED40: that byte.
--   * 40.79 (move) -> 0x801C5F44 (move -> tutor index 0..11, -1) -> 0x80015358 (8, index, 0): the POCKET MENU party
--     screen, kind 8; -1 = backed out. The script checks the pick itself (37.24 SHADOW -> 51008, 37.36 -> 51009,
--     37.35 knows it -> 51010).
--   * 37.36 (move) member -> 0x80149764 (species, 0x801C5F44 (move)): the species row's byte +0x6E + index != 0.
--   * 37.37 (move) member -> 0x800377A0: the summary's move page in mode 0x59 (37.38's 0x19 + bit 0x40, the HM check)
--     - the four moves + the new one; 4 = the new one, -1 = backed out.
--   * 0.152 (move) -> 0x8013E514: the move row's byte +0x12 (an HM: 51013 "This move is deeply entrenched").
--   * window 0xE5 (start.dol's window row; Xd21Win): three framed panels (the list 13,43 .. 374,363 with 9 row capsules
--     part 0xC3 at 35, 65 + 31 k and cursor rows 0xC2 at 41, 71 + 31 k, scroll arrows part 0x237; the move panel
--     376,240 with TYPE / PP / POWER / ACCURACY (51020 .. 51023) and their values (el 1717 the type tag, 1743 PP,
--     1742 POWER, 1741 ACCURACY); the description panel 109,369 (el 1748)), the money plate (parts 0x2F9 / 0x2D2 /
--     0x2D1, el 1750 = message 0x434E's money) - its rows drawn by the callback 0x8005D248.
-- RECONSTRUCTED: the callback's text placement / colours (taught rows dimmed), the CANCEL row's label, "---" for a
--   zero power / accuracy, the cursor sounds (XD's menu 0x10 / 0x11 / 0x12), the kind-8 party screen = the field's
--   party picker titled 51007 (no ABLE / NOT ABLE tags). The species' tutor bytes (+0x6E) and the moves' HM byte
--   (+0x12) are NOT in cache 42 (NEXT CACHE: XDCUT15TUTOR=1 in XdBattleImport -> species[].tu, moves[].hm); until then
--   37.36 answers 1 (every species compatible) and 0.152 uses the eight HM move ids.

local M = { ON = os.getenv("XDCUT15") ~= "0" }
M.stats = { n65 = 0, n66 = 0, n79 = 0, n36 = 0, n37 = 0, hm = 0, noTu = 0, drawn = 0, picks = 0 }
M.WIN = 0xE5
M.STORY = 964
M.PROMPT = 51007
M.CANCEL_DESC = 51003
M.LABELS = { 51020, 51021, 51022, 51023 }
M.EL = { tag = 1717, pp = 1743, power = 1742, acc = 1741, desc = 1748, list = 1749, money = 1750, down = 1721, up = 1722 }
M.ROWS, M.PITCH = 9, 31
-- 0x801C5F44: move id -> tutor index (code constants)
M.TUTOR_IDX = { [34] = 0, [38] = 1, [69] = 2, [102] = 3, [138] = 4, [86] = 5, [164] = 6, [196] = 7, [207] = 8, [143] = 9, [120] = 10, [171] = 11 }
M.HM_FALLBACK = { [15] = true, [19] = true, [57] = true, [70] = true, [127] = true, [148] = true, [249] = true, [291] = true }

local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut15: " .. line) end end

-- ---- pure --------------------------------------------------------------------------------------------------------
-- the list rows: { { move, taught, row } ... } or nil when every listed row is taught / none listed (0x8005E414)
function M.rows(T, story, flagOf, msStory)
  if not (T and T.rows) then return nil end
  local out, taught = {}, 0
  for k, r in ipairs(T.rows) do
    local need = msStory(r.milestone)
    if need and (story or 0) >= need then
      local t = flagOf(r.flag) and true or false
      out[#out + 1] = { move = r.move, taught = t, row = k }
      if t then taught = taught + 1 end
    end
  end
  if taught == #out then return nil end
  return out
end
-- a pick (0-based; the CANCEL row = #rows) -> 40.65's result and the taught byte
function M.result(T, rows, pick)
  if type(pick) ~= "number" or pick < 0 or pick >= #rows then return -1, 0 end
  local tr = T.rows[pick + 1]
  return tr and tr.move or 0, rows[pick + 1].taught and 1 or 0
end
-- 37.36: 1 / 0 from the species row's tu string; nil when the cache has no bytes
function M.compatible(spRow, move)
  local k = M.TUTOR_IDX[move]
  if not k then return 0 end
  local tu = spRow and spRow.tu
  if type(tu) ~= "string" then return nil end
  return tu:sub(k + 1, k + 1) == "1" and 1 or 0
end
function M.isHm(moveRow, id)
  if moveRow and moveRow.hm ~= nil then return (moveRow.hm ~= 0) and 1 or 0 end
  return M.HM_FALLBACK[id] and 1 or 0
end
-- the list's first visible row for the cursor (0-based sel, n rows)
function M.top(top, sel, n)
  top = top or 0
  if sel < top then top = sel end
  if sel >= top + M.ROWS then top = sel - M.ROWS + 1 end
  return math.max(0, math.min(top, math.max(0, n - M.ROWS)))
end

-- ---- the run side ------------------------------------------------------------------------------------------------
function M.table(s)
  local f = s and s.f
  if f and f.tutor15 ~= nil then return f.tutor15 or nil end
  local t = f and require("src.xd.XdTutor42Import").load(f.cache)
  if f then f.tutor15 = t or false end
  return t
end
local function msStory(f)
  local ok, d = pcall(f.cache.loadLua, f.cache, "data/generated/xd_r8.lua")
  local ms = ok and type(d) == "table" and d.milestones or {}
  return function(row) local m = ms[row]; return m and m.story or nil end
end
local function xdData(f)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  return ok and d and d.xd or nil
end
local function moveName(f, id) return require("src.xd.Xd10Field").moveName(f, id) end
local function flat(t) return (tostring(t or ""):gsub("\1.", ""):gsub("[%z\2-\31]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end
local function sys(f, id)
  local ok, v = pcall(require("src.xd.Xd20Menu").sys, f, id)
  if ok and type(v) == "string" then return v end
  local s = f and f.scripts -- the room's own lines (51003 / 51007 are M3_cave_1F_2's)
  local ok2, v2 = pcall(function() return s:text(id) end)
  return ok2 and type(v2) == "string" and v2 or nil
end
local function snd(f, id) pcall(function() require("src.xd.Xd20Menu").play(f, id) end) end

-- the screen: field.list15 = { rows, sel (0-based), top, cb, inst }
function M.draw(field, L)
  local p = field and rawget(field, "list15")
  if not p then return false end
  if p.n then return M.drawStone(field, L, p) end
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(field.cache)
  if not doc then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
  if not (okU and ui and ui.g) then return false end
  local gu = require("src.xd.Xd24Msg").fontUi(ui)
  if not (gu and gu:font(0)) then return false end
  if not p.inst then
    p.inst = W.open(doc, M.WIN)
    if not p.inst then return false end
    W.byPart(p.inst)
  end
  local inst = p.inst
  local n = #p.rows + 1
  p.top = M.top(p.top, p.sel, n)
  W.setCursor(inst, p.sel - p.top + 1)
  W.clock(inst, love.timer.getTime())
  p.L = L
  local X = xdData(field) or {}
  local mv = p.rows[p.sel + 1] and p.rows[p.sel + 1].move
  local row = mv and X.moves and X.moves[mv]
  local capK = {}
  local ck = 0
  for _, el in ipairs(inst.els) do if el.e.part == 0xC3 then ck = ck + 1; capK[el] = ck end end
  local function txt(t, x, y, a, col, sc)
    col = col or { 1, 1, 1 }
    gu:text(0, t, x, y, { scale = sc or 1, color = { col[1], col[2], col[3], a } })
  end
  local function right(t, x, w, y, a)
    local tw = gu:textWidth(0, t)
    txt(t, x + math.abs(w) - tw, y, a)
  end
  ui.g:begin(L)
  local ok = pcall(W.draw, ui.f or field, inst, 0, 0, 1, {
    show = function(el)
      if el.i == M.EL.up then return p.top > 0 end
      if el.i == M.EL.down then return p.top + M.ROWS < n end
      return true
    end,
    text = function(el, x, y, w, h, a)
      local t = flat(sys(field, el.e.text) or "")
      txt(t, x, y + (h - 22) / 2, a)
    end,
    other = function(el, x, y, w, h, a)
      local i = el.i
      if capK[el] then
        if capK[el] == p.sel - p.top + 1 then W.drawCapsule(ui.f or field, doc, el.e.part, x, y, w, a * 255, true, love.timer.getTime(), 0, 0, 1) end
      elseif i == M.EL.list then
        for k = 0, M.ROWS - 1 do
          local r = p.top + k
          if r >= n then break end
          local e = p.rows[r + 1]
          local label = e and moveName(field, e.move) or "CANCEL"
          txt(label, x + 4, y - 3 + k * M.PITCH, a, (e and e.taught) and { 0.55, 0.55, 0.55 } or nil)
        end
      elseif i == M.EL.tag then
        local tr = row and X.types and X.types[row.type]
        local part = tr and require("src.xd.Xd38Summary").tagPart(tr)
        if part and doc.parts[part] then W.drawPart(ui.f or field, doc, part, x, y, math.abs(w), math.abs(h), { 255, 255, 255, math.floor(255 * a) }, 0, 0, 1) end
      elseif i == M.EL.pp then
        if row then right(tostring(row.pp or 0), x, w, y, a) end
      elseif i == M.EL.power then
        if row then right((row.power or 0) > 1 and tostring(row.power) or "---", x, w, y, a) end
      elseif i == M.EL.acc then
        if row then right((row.acc or 0) > 0 and tostring(row.acc) or "---", x, w, y, a) end
      elseif i == M.EL.desc then
        local d = row and sys(field, row.desc or (10500 + mv)) or (not mv and sys(field, M.CANCEL_DESC)) or ""
        local yy = y
        for line in ((tostring(d):gsub("\1\0", "\n"):gsub("[%z\1-\9\11-\31]", "")) .. "\n"):gmatch("([^\n]*)\n") do
          if line ~= "" then txt(line, x, yy, a, nil, 0.9); yy = yy + 22 end
        end
      elseif i == M.EL.money then
        local N9 = require("src.xd.XdNat9")
        local fnt, fsc, fdy = N9.textStyle(gu.fonts)
        local t, tx = N9.moneyText(field.scripts and field.scripts.state and field.scripts.state.money or 0, x, w, function(str) return gu:textWidth(fnt, str) * fsc end)
        gu:text(fnt, t, tx, y + fdy, { scale = fsc, color = { 1, 1, 1, a } })
      end
    end })
  ui.g:finish()
  love.graphics.setColor(1, 1, 1, 1)
  if ok then M.stats.drawn = M.stats.drawn + 1 end
  return ok
end

-- 40.58 (M6_junk_1F talk_105_sailor3, the EEVEE evolution gift). FROM CODE 0x8005F004: floor 0x97 -> archive 0x8CA
--   loaded (0x8019DF78), message 41167 left open (0x80117468 (3, 41167, 0, 1)), WINDOW 0xAF modal (0x8010EE54 /
--   0x8010ED88 / 0x8010ECC8) -> its answer; another floor -> message 61431, var 0x31 set, -1. The script maps the
--   answer: 0 WATER STONE (97) / VAPOREON, 1 THUNDERSTONE (96) / JOLTEON, 2 FIRE STONE (95) / FLAREON, 3 item 517 /
--   UMBREON, 4 item 516 / ESPEON (40.28 codes 45 / 78, then 41168 / 41169 YES -> the item). Window 0xAF (data): five
--   row capsules 0xC3 at 38, 47 + 26 k, cursor rows, text rows (64, 52 + 26 k), the right panel (picture el 1259,
--   name el 1265, "ABILITY:" 17080 el 1264, el 1278 / 1279), the bottom panel el 1262, arrows 0x21A, backdrop 0x21B;
--   its rows drawn by the callback 0x8005DB78. RECONSTRUCTED: the rows = the five POKeMON names, the right panel's
--   name, the bottom line = the item's name; the picture and the ability lines are not drawn; B = -1. The floor check
--   is not ported (only M6_junk_1F calls it).
local hookField -- xdcut16: forward declaration - M.stone (above hookField's body) called a nil global: 40.58 errored -> 0 (WATER STONE, no window)
M.STONES = { { item = 97, sp = 134 }, { item = 96, sp = 135 }, { item = 95, sp = 136 }, { item = 517, sp = 197 }, { item = 516, sp = 196 } }
M.WIN58, M.MSG58 = 0xAF, 41167
M.EL58 = { name = 1265, bottom = 1262, picture = 1259, abil = { [1278] = true, [1279] = true } }
function M.drawStone(field, L, p)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(field.cache)
  if not doc then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
  if not (okU and ui and ui.g) then return false end
  local gu = require("src.xd.Xd24Msg").fontUi(ui)
  if not (gu and gu:font(0)) then return false end
  if not p.inst then
    p.inst = W.open(doc, M.WIN58)
    if not p.inst then return false end
    W.byPart(p.inst)
  end
  local inst = p.inst
  W.setCursor(inst, p.sel + 1)
  W.clock(inst, love.timer.getTime())
  p.L = L
  local X8 = require("src.xd.Xd8Field")
  local cur = M.STONES[p.sel + 1]
  local rowEl, rk = {}, 0
  local capK, ck = {}, 0
  for _, el in ipairs(inst.els) do
    if el.e.part == 0xC3 then ck = ck + 1; capK[el] = ck end
    if el.e.part == 0 and (el.e.text or 0) == 0 and el.e.w == 152 then rk = rk + 1; rowEl[el] = rk end
  end
  local function txt(t, x, y, a) gu:text(0, t, x, y, { scale = 1, color = { 1, 1, 1, a } }) end
  ui.g:begin(L)
  local ok = pcall(W.draw, ui.f or field, inst, 0, 0, 1, {
    text = function(el, x, y, w, h, a) txt(flat(sys(field, el.e.text) or ""), x, y - 2, a) end,
    other = function(el, x, y, w, h, a)
      if capK[el] then
        if capK[el] == p.sel + 1 then W.drawCapsule(ui.f or field, doc, el.e.part, x, y, w, a * 255, true, love.timer.getTime(), 0, 0, 1) end
      elseif rowEl[el] then
        local st = M.STONES[rowEl[el]]
        if st then txt(X8.speciesName(field, st.sp) or ("#" .. st.sp), x, y - 2, a) end
      elseif el.i == M.EL58.name and cur then
        txt(X8.speciesName(field, cur.sp) or "", x, y - 2, a)
      elseif el.i == M.EL58.bottom and cur then
        local okB, nm = pcall(require("src.xd.Xd20Menu").itemName, field.bag, cur.item)
        txt(okB and nm or ("ITEM " .. cur.item), x, y, a)
      end
    end })
  ui.g:finish()
  love.graphics.setColor(1, 1, 1, 1)
  if ok then M.stats.drawn = M.stats.drawn + 1 end
  return ok
end
function M.stone(s, th)
  local f = s.f
  if not f then return -1 end
  return s:wait(th, "menu", function(w)
    hookField(f)
    M.stats.n58 = (M.stats.n58 or 0) + 1
    log(s, "40.58: window 0xAF (the EEVEE evolution gift) + message 41167")
    local ev = f.events
    rawset(f, "list15", { rows = M.STONES, n = #M.STONES, sel = 0, top = 0, cb = function(pick)
      w.result = (type(pick) == "number" and pick >= 0 and pick < #M.STONES) and pick or -1
      w.closed = true; s.choice8 = (s.choice8 or 0) + 1
      if ev then ev.box = nil end
      log(s, "40.58 -> " .. tostring(w.result))
    end })
    if ev and ev.openText then pcall(function() ev.msgCodes = s.codes; ev:openText(M.MSG58, nil, function() end) end) end
  end, function(w) return w.closed end)
end

function M.key(field, p, key)
  local n = p.n or (#p.rows + 1)
  if key == "up" or key == "w" then
    if p.sel > 0 then p.sel = p.sel - 1; snd(field, 0x10) end
  elseif key == "down" or key == "s" then
    if p.sel < n - 1 then p.sel = p.sel + 1; snd(field, 0x10) end
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then
    rawset(field, "list15", nil); snd(field, (p.sel == n - 1 and not p.n) and 0x12 or 0x11); p.cb(p.sel)
  elseif key == "escape" or key == "backspace" or key == "x" then
    rawset(field, "list15", nil); snd(field, 0x12); p.cb(-1)
  end
  return true
end
-- a tap: a row selects, the selected row answers; outside the list panel = B
function M.touch(field, p, sx, sy)
  local L = p.L
  local v = L and L.view
  if p.n then -- 40.58's window 0xAF: rows at 38, 47 + 26 k (185 x 28)
    if not v then return M.key(field, p, "return") end
    local sc0 = math.min(v.w / 640, v.h / 480)
    local x0, y0 = (sx - (v.x + (v.w - 640 * sc0) / 2)) / sc0, (sy - (v.y + (v.h - 480 * sc0) / 2)) / sc0
    local k0 = math.floor((y0 - 47) / 26)
    if x0 < 16 or x0 > 247 or k0 < 0 or k0 >= p.n then return M.key(field, p, "escape") end
    if k0 == p.sel then return M.key(field, p, "return") end
    p.sel = k0; snd(field, 0x10)
    return true
  end
  if not v then return M.key(field, p, "return") end
  local sc = math.min(v.w / 640, v.h / 480)
  local x, y = (sx - (v.x + (v.w - 640 * sc) / 2)) / sc, (sy - (v.y + (v.h - 480 * sc) / 2)) / sc
  if x < 13 or x > 374 or y < 43 or y > 363 then return M.key(field, p, "escape") end
  local k = math.floor((y - 65) / M.PITCH)
  if k < 0 or k >= M.ROWS then return true end
  local r = p.top + k
  if r > #p.rows then return true end
  if r == p.sel then return M.key(field, p, "return") end
  p.sel = r; snd(field, 0x10)
  return true
end

hookField = function(f) -- xdcut16: assigns the forward-declared local
  if rawget(f, "_xdcut15") then return end
  rawset(f, "_xdcut15", true)
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local oKey, oPad, oTouch = f.keypressed or F.keypressed, f.gamepadpressed or F.gamepadpressed, f.touchpressed or F.touchpressed
  rawset(f, "keypressed", function(self, key, ...)
    local p = rawget(self, "list15")
    if p then return M.key(self, p, key) end
    if oKey then return oKey(self, key, ...) end
  end)
  rawset(f, "gamepadpressed", function(self, j, b, ...)
    local p = rawget(self, "list15")
    if p then
      local map = { a = "return", b = "escape", dpup = "up", dpdown = "down" }
      return M.key(self, p, map[b] or b)
    end
    if oPad then return oPad(self, j, b, ...) end
  end)
  rawset(f, "touchpressed", function(self, id, x, y, ...)
    local p = rawget(self, "list15")
    if p then return M.touch(self, p, x, y) end
    if oTouch then return oTouch(self, id, x, y, ...) end
  end)
  local ev = f.events
  if ev and not rawget(ev, "_xdcut15") and type(ev.draw) == "function" then
    rawset(ev, "_xdcut15", true)
    local oDraw = ev.draw
    rawset(ev, "draw", function(e, L, ...)
      local r = oDraw(e, L, ...)
      pcall(M.draw, f, L)
      return r
    end)
  end
end

-- 40.65: the list window (one wait)
function M.list(s, th)
  local T = M.table(s)
  local f = s.f
  if not (T and f) then log(s, "40.65: no MOVE TUTOR table (xd_tutor42.lua, cache 42) -> 0"); return 0 end
  local St = require("src.xd.XdState")
  local st = s.state or {}
  local rows = M.rows(T, St.val(st, M.STORY), function(id) return St.flag(st, id) == 1 end, msStory(f))
  if not rows then s.taught15 = 0; log(s, "40.65: every listed move taught -> 0"); return 0 end
  -- (s:wait calls the native again each frame until it closes: only the setup below runs once)
  return s:wait(th, "menu", function(w)
    s.taught15 = 0
    log(s, ("40.65: window 0xE5, %d moves (story %d)"):format(#rows, St.val(st, M.STORY)))
    hookField(f)
    rawset(f, "list15", { rows = rows, sel = 0, top = 0, cb = function(pick)
      local r, t = M.result(T, rows, pick)
      s.taught15 = t
      w.result = r; w.closed = true; s.choice8 = (s.choice8 or 0) + 1
      M.stats.picks = M.stats.picks + 1
      log(s, ("40.65 -> %d (%s)%s"):format(r, r > 0 and moveName(f, r) or "cancel", t == 1 and " taught already" or ""))
    end })
  end, function(w) return w.closed end)
end

-- 40.79: the party screen (kind 8)
function M.pick(s, th, move)
  local X8 = require("src.xd.Xd8Field")
  local party = s.state and s.state.party or {}
  return s:wait(th, "menu", function(w)
    if #party == 0 then w.result = -1; w.closed = true; return end
    local function done(pick) w.result = X8.pickResult(party, pick); w.closed = true; s.choice8 = (s.choice8 or 0) + 1; log(s, "40.79 -> " .. tostring(w.result)) end
    if X8.openPicker(s, done) then
      local bag = s.f.bag
      local t = sys(s.f, M.PROMPT)
      if bag and bag.ui and t then bag.ui.prompt = flat(t) end
    else
      local ev = s.f and s.f.events
      if not ev then w.result = -1; w.closed = true; return end
      ev.choiceBox = { sel = 1, opts = X8.pickOptions(party), cb = done }
    end
    log(s, ("40.79 (%s): the party screen, kind 8 (tutor index %s)"):format(moveName(s.f, move), tostring(M.TUTOR_IDX[move])))
  end, function(w) return w.closed end)
end

function M.natives(s, nat)
  if not M.ON then return end
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  local function A(n, k) local v = n and n.top and n.top(k); return v and type(v.v) == "number" and math.floor(v.v) or 0 end
  local function party() return s.state and s.state.party or {} end
  local function member(n) return require("src.xd.Xd8Field").member(party(), n and n.recv) end
  local c40, c37, c0 = cls(40), cls(37), cls(0)
  c40[65] = function(_, th) M.stats.n65 = M.stats.n65 + 1; return M.list(s, th) end
  c40[69] = function() return s.taught15 or 0 end
  c40[58] = function(_, th) return M.stone(s, th) end
  c40[66] = function(_, _, n)
    M.stats.n66 = M.stats.n66 + 1
    local T = M.table(s)
    local mv = A(n, 1)
    local St = require("src.xd.XdState")
    for _, r in ipairs(T and T.rows or {}) do
      if r.move == mv and s.state then St.setFlag(s.state, r.flag, true); log(s, ("40.66 (%s): flag 0x%X set"):format(moveName(s.f, mv), r.flag)) end
    end
    return 0
  end
  c40[79] = function(_, th, n) M.stats.n79 = M.stats.n79 + 1; return M.pick(s, th, A(n, 1)) end
  c37[36] = function(_, _, n)
    M.stats.n36 = M.stats.n36 + 1
    local mem = member(n)
    if not mem then return 0 end
    local X = xdData(s.f)
    local v = M.compatible(X and X.species and X.species[mem.species], A(n, 1))
    if v == nil then M.stats.noTu = M.stats.noTu + 1; log(s, "37.36: no tutor bytes in this cache (NEXT CACHE) -> 1"); v = 1 end
    return v
  end
  local o38 = c37[38]
  if type(o38) == "function" then
    c37[37] = function(vm, th, n, ...) M.stats.n37 = M.stats.n37 + 1; return o38(vm, th, n, ...) end
  end
  c0[152] = function(_, _, n)
    local id = A(n, 1)
    local X = xdData(s.f)
    local v = M.isHm(X and X.moves and X.moves[id], id)
    if v == 1 then M.stats.hm = M.stats.hm + 1 end
    return v
  end
end

function M.install(XS)
  if XS._xdcut15 then return end
  XS._xdcut15 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut15: 40.65 %d (picks %d, drawn %d) 40.66 %d 40.79 %d 37.36 %d (no tu %d) 37.37 %d HM %d"):format(t.n65, t.picks, t.drawn, t.n66, t.n79, t.n36, t.noTu, t.n37, t.hm)
end

return M
