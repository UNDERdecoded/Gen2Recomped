-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-16 (-- xdcut16): the EEVEE gift window 0xAF drawn from its data + code (40.58), the GBA
-- TRADE's no-link outcome (40.42) and the BONSLY photo's clean continue (40.63). Installed from XdCut1.install after
-- XdCut15. Env XDCUT16=0 = before (XdCut15's reconstructed 0xAF rows; 40.42 / 40.63 missing -> the VM's 0).
-- FROM CODE (start.dol USA):
--   * M6_junk_1F talk_105_sailor3 gate (pc 1688-1696): 160 > story value 964 (op 0x31) -> the gift branch, else the
--     41360 "shop" lines; the gift branch ends with 0.131 (964, 160) - the story moves on to 160. Before it, flag
--     2278 (41192 once), 41149 YES / NO, 41183, then "an EEVEE in the party" (0.151 rows == 133) -> 41166 else
--     43.68 (133) (raised one before) -> 41188 / none -> 41185 and out.
--   * window 0xAF's callback 0x8005DB78 (element id - 1255 through the table 0x803C2530; sel = the window's +0x9C;
--     the species row 0x80146078 (table 0x802EB250: 134 135 136 197 196)):
--       1255 type 1's tag part (0x80117614 -> 0x80145CB0 +0x30 -> 0x80117A90), drawn 0x80114E2C;
--       1256 / 1257 / 1258 (parts 538 / 539: the bottom panel) and 1262 shown only for sel >= 3; 1262's text =
--         message 41172 with 0x2D = item 0x205 (sel 3) / 0x204, 0x4E = 0x85 (EEVEE) (0x80155144 = the message
--         values, the same table 40.28 fills);
--       1259 the picture = part (table 0x802EB25C: 544 542 543 540 541) at the element's rect (0x80114E2C);
--       1260 / 1274..1277 (capsules 0xC3) shown only for the selected row (table 0x802EB268);
--       1263 / 1266..1269 (0x8005DE84, table 0x802EB230 / 0x802EB23C) = messages 5078 5077 5076 5266 5265 = the
--         ITEM names (WATER STONE .. MOON SHARD) through 17015 - not the POKeMON names;
--       1264 "ABILITY:" (17080) coloured 0xD5AA33; 1265 the species name (0x80146060 via 17014);
--       1278 ability slot 0's name (0x80145C80 (row, 0) = +0x32 -> 0x80144298 row 0xC -> +4) via 17014;
--       1279 its description (+8) split at the last word that fits the element's width, the rest 0x12 lower.
--   * 40.42 = 0x80065440 -> 0x80098E20: 0x80098EE4 party check (<= 1 member -> 50306; nothing tradeable -> 50307
--     SHADOW / 50308 item / 50343 eggs / 50346 illegal), 50318 "I must save first" + YES / NO, the save
--     (0x80065290), then the GBA link task 0x801CE5AC (4, 2, 0); only its result 4 opens floor 0x394 (the trade).
-- RECONSTRUCTED: the no-link outcome = pokemonchange_menu's 157 (connect) -> 158 (checking) -> 160 (connection
--   failed) then back to the script (the link task's 51-state machine at 0x801CA424 is not traced: which of
--   159 / 160 it shows and the socket number "2" are not read); the party check's item / egg / illegal rules
--   (only SHADOW is checked); 41172's line pitch (26); the 0xAF text offsets.
--   * 40.63 = 0x8005EE2C: archive 0x923's photo in window 0xD9 - archive 0x923 is not in cache 42 (NEXT CACHE):
--     logged, the script goes on at once.
local M = {}

M.ON = os.getenv("XDCUT16") ~= "0"
M.stats = { stone = 0, trade = 0, tradeNo = 0, photo = 0, abil = 0, pic = 0, bottom = 0 }
M.GIFT_STORY = 160                                 -- talk_105_sailor3: 160 > story -> the gift
M.PICS = { 544, 542, 543, 540, 541 }                -- 0x802EB25C
M.ROW_MSG = { 5078, 5077, 5076, 5266, 5265 }        -- 0x802EB23C (item names)
M.ROW_EL = { [1263] = 1, [1266] = 2, [1267] = 3, [1268] = 4, [1269] = 5 } -- 0x802EB230
M.SEL_EL = { [1260] = 1, [1274] = 2, [1275] = 3, [1276] = 4, [1277] = 5 } -- 0x802EB268
M.SHARD_EL = { [1256] = true, [1257] = true, [1258] = true, [1262] = true } -- sel >= 3 only
M.EL = { tag = 1255, pic = 1259, abilLabel = 1264, name = 1265, abil = 1278, desc = 1279, bottom = 1262 }
M.GOLD = { 213 / 255, 170 / 255, 51 / 255 }
M.MSG_SHARD = 41172
M.DESC_DY, M.BOTTOM_PITCH = 0x12, 26
M.TRADE = { few = 50306, shadow = 50307, ask = 50318, connect = 157, check = 158, failed = 160 }
M.TRADE_TEXT = "data/generated/xd_text/pokemonchange_menu.system_tool.lua"
M.PHOTO_ARCHIVE = 0x923

local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut16: " .. line) end end
local function clean(t) return (tostring(t or ""):gsub("\1.", ""):gsub("[%z\2-\31]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end
local function data(f) local ok, d = pcall(require("src.xd.XdBattle").data, f); return ok and d or nil end

-- (pure) the gift gate: true when the sailor gives the item (story value < 160)
function M.giftOpen(story) return M.GIFT_STORY > (tonumber(story) or 0) end

-- (pure) window 0xAF: is element id shown at the 0-based selection (0x8005DB78's visibility calls 0x8010E6A4)
function M.shown(id, sel)
  if M.SHARD_EL[id] then return sel >= 3 end
  if M.SEL_EL[id] then return M.SEL_EL[id] == sel + 1 end
  return true
end

-- (pure) split a description at the last word that fits `fits(str)`; returns line 1, line 2 (or nil)
function M.split(text, fits)
  text = clean((tostring(text or ""):gsub("\1%z", " "))) -- a line break = a word break
  if fits(text) then return text, nil end
  local best
  for i = 1, #text do
    if text:sub(i, i) == " " and fits(text:sub(1, i - 1)) then best = i end
  end
  if not best then return text, nil end
  return text:sub(1, best - 1), text:sub(best + 1)
end

-- (pure) the trade's party check: returns nil (go on) or the message id
function M.tradeCheck(party, isShadow)
  local n, ok, shadow = 0, 0, 0
  for _, m in ipairs(party or {}) do
    if (m.species or 0) ~= 0 then
      n = n + 1
      if isShadow(m) then shadow = shadow + 1 else ok = ok + 1 end
    end
  end
  if n <= 1 then return M.TRADE.few end
  if ok == 0 then return M.TRADE.shadow end
  return nil
end

-- window 0xAF from its data + 0x8005DB78
function M.drawStone(field, L, p)
  local C15 = require("src.xd.XdCut15")
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(field.cache)
  if not doc then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
  if not (okU and ui and ui.g) then return false end
  local gu = require("src.xd.Xd24Msg").fontUi(ui)
  if not (gu and gu:font(0)) then return false end
  if not p.inst then
    p.inst = W.open(doc, C15.WIN58)
    if not p.inst then return false end
    W.byPart(p.inst)
  end
  local inst = p.inst
  W.setCursor(inst, p.sel + 1)
  W.clock(inst, love.timer.getTime())
  p.L = L
  local d = data(field) or {}
  local X = d.xd or {}
  local cm = d.common or {}
  local cur = C15.STONES[p.sel + 1]
  local row = cur and X.species and X.species[cur.sp]
  local function txt(t, x, y, a, col)
    col = col or { 1, 1, 1 }
    gu:text(0, t, x, y, { scale = 1, color = { col[1], col[2], col[3], a } })
  end
  local function itemLabel(k)
    local st = C15.STONES[k]
    local v = cm[M.ROW_MSG[k]]
    if type(v) == "string" and clean(v) ~= "" then return clean(v) end
    local okB, nm = pcall(require("src.xd.Xd20Menu").itemName, field.bag, st and st.item)
    return okB and nm or ""
  end
  ui.g:begin(L)
  local ok = pcall(W.draw, ui.f or field, inst, 0, 0, 1, {
    show = function(el) return M.shown(el.i, p.sel) end,
    text = function(el, x, y, w, h, a)
      local okS, sv = pcall(require("src.xd.Xd20Menu").sys, field, el.e.text)
      if not (okS and sv) then sv = field.scripts and field.scripts.text and field.scripts:text(el.e.text) or cm[el.e.text] end
      local t = clean(sv or "")
      txt(t, x, y - 2, a, el.i == M.EL.abilLabel and M.GOLD or nil)
    end,
    other = function(el, x, y, w, h, a)
      local i = el.i
      if M.SEL_EL[i] then
        W.drawCapsule(ui.f or field, doc, el.e.part, x, y, w, a * 255, true, love.timer.getTime(), 0, 0, 1)
      elseif M.ROW_EL[i] then
        txt(itemLabel(M.ROW_EL[i]), x, y - 2, a)
      elseif i == M.EL.name and cur then
        txt(require("src.xd.Xd8Field").speciesName(field, cur.sp) or "", x, y - 2, a)
      elseif i == M.EL.pic then
        if W.drawPart(ui.f or field, doc, M.PICS[p.sel + 1], x, y, math.abs(w), math.abs(h), { 255, 255, 255, math.floor(255 * a) }, 0, 0, 1) then M.stats.pic = M.stats.pic + 1 end
      elseif i == M.EL.tag then
        local tr = row and row.t and X.types and X.types[row.t[1]]
        local part = tr and require("src.xd.Xd38Summary").tagPart(tr)
        if part and doc.parts[part] then W.drawPart(ui.f or field, doc, part, x, y, math.abs(w), math.abs(h), { 255, 255, 255, math.floor(255 * a) }, 0, 0, 1) end
      elseif i == M.EL.abil or i == M.EL.desc then
        local ab = row and row.a and row.a[1]
        if ab and ab > 0 then
          if i == M.EL.abil then
            txt(clean(cm[3100 + ab]), x, y - 2, a); M.stats.abil = M.stats.abil + 1
          else
            local l1, l2 = M.split(cm[3300 + ab], function(t) return gu:textWidth(0, t) <= math.abs(w) end)
            txt(l1, x, y - 2, a)
            if l2 then txt(l2, x, y - 2 + M.DESC_DY, a) end
          end
        end
      elseif i == M.EL.bottom and cur and p.sel >= 3 then
        local raw = field.scripts and field.scripts.text and field.scripts:text(M.MSG_SHARD)
        if raw then -- (other = "": 0x07's colour argument draws nothing)
          local Msg = require("src.colosseum.MsgTable")
          local okNm, names = pcall(require("src.colosseum.field.FieldNames").get, field)
          names = okNm and type(names) == "table" and names or {}
          local pages = Msg.pages(raw, { player = names.player, other = "", codes = { [0x2D] = itemLabel(p.sel + 1), [0x4E] = require("src.xd.Xd8Field").speciesName(field, 133) } })
          for k, line in ipairs(pages[1] or {}) do txt(line, x, y + (k - 1) * M.BOTTOM_PITCH, a) end
          M.stats.bottom = M.stats.bottom + 1
        end
      end
    end })
  ui.g:finish()
  love.graphics.setColor(1, 1, 1, 1)
  if ok then C15.stats.drawn = C15.stats.drawn + 1; M.stats.stone = M.stats.stone + 1 end
  return ok
end

-- a system message (not in the room's text) in the field's text box
local function sayRaw(s, ev, str, codes, onClose)
  local Msg = require("src.colosseum.MsgTable")
  local vars = { player = s.f.names and s.f.names.player }
  local okN, v = pcall(require("src.colosseum.field.FieldNames").vars, s.f, nil, codes)
  if okN and v then vars = v end
  local pages = Msg.pages(str, vars)
  if #pages == 0 then onClose(); return end
  ev.box = { pages = pages, page = 1, shown = 0, id = 0, onClose = onClose }
end

-- 40.42: the GBA trade with no link
function M.trade(s, th)
  local f = s.f
  if not f then return 0 end
  return s:wait(th, "menu", function(w)
    M.stats.trade = M.stats.trade + 1
    local ev = f.events
    local function done(why) w.result = 0; w.closed = true; log(s, "40.42 -> " .. why) end
    if not ev then return done("no events") end
    local name = s.spk12
    local function say(id, after)
      ev.msgCodes = s.codes
      ev.speaker = name and { xdName = name } or nil
      if not ev:openText(id, nil, after) then after() end
    end
    local X8 = require("src.xd.Xd8Field")
    local bad = M.tradeCheck(s.state and s.state.party, function(m) return X8.isShadow(m) == 1 end)
    if bad then return say(bad, function() done("party check " .. bad) end) end
    say(M.TRADE.ask, function()
      ev:openChoice(function(pick)
        if pick ~= 0 then return done("NO") end
        pcall(function() s:save(true) end) -- 0x80065290: the save before the link
        local ok, T = pcall(f.cache.loadLua, f.cache, M.TRADE_TEXT)
        T = ok and type(T) == "table" and T or {}
        local codes = { [0x2F] = "2" }
        local seq = { M.TRADE.connect, M.TRADE.check, M.TRADE.failed }
        local k = 0
        local function nextMsg()
          k = k + 1
          local id = seq[k]
          if not id then M.stats.tradeNo = M.stats.tradeNo + 1; return done("no GBA link (157 / 158 / 160)") end
          if T[id] then sayRaw(s, ev, T[id], codes, nextMsg) else nextMsg() end
        end
        log(s, "40.42: saved; GBA link task 0x801CE5AC (4, 2, 0) with no link -> connection failed")
        nextMsg()
      end)
    end)
  end, function(w) return w.closed end)
end

-- 40.63: the BONSLY photo (archive 0x923 not in this cache)
function M.photo(s)
  M.stats.photo = M.stats.photo + 1
  log(s, ("40.63: BONSLY photo needs archive 0x%X (not in this cache - NEXT CACHE) -> 0"):format(M.PHOTO_ARCHIVE))
  return 0
end

function M.natives(s, nat)
  if not M.ON then return end
  nat[40] = nat[40] or {}
  nat[40][42] = function(_, th) return M.trade(s, th) end
  nat[40][63] = function() return M.photo(s) end
end

function M.install(XS)
  if XS._xdcut16 then return end
  XS._xdcut16 = true
  if not M.ON then return end
  local C15 = require("src.xd.XdCut15")
  C15.drawStone = M.drawStone
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut16: 0xAF drawn %d (pic %d abil %d bottom %d) 40.42 %d (no link %d) 40.63 %d"):format(t.stone, t.pic, t.abil, t.bottom, t.trade, t.tradeNo, t.photo)
end

return M
