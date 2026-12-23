-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 20'S MENU PARITY HUB (XD-MENUS). Read from start.dol (docs/xd/FORMATS.md
-- "Round 20"); everything game-side comes from the player's cache at run time.
--
--   * THE WINDOW ELEMENTS. XD's windows are data: the window table (0x802FC8F0, 0x1C-byte
--     rows: +0x01 high nibble = the window's SOUND SET, +0x06 the first element) and the
--     element table (0x803123B0, 0x1C-byte rows: +0x00 flags (0x4000 = the window's last),
--     +0x04 the picture part, +0x06 x, +0x08 y, +0x0A w, +0x0C h on the 640 x 480 frame,
--     +0x12 a text id of start.dol's table, +0x14 a callback, +0x18 the next element).
--     M.EL keeps the places this round draws by (kit tools/el20.py prints any window).
--   * THE SOUND SETS (common_rel slot 0x804E88C4, 12-byte rows; 0x8010FCA0 plays the set's
--     u16 for a window event: 4 = opened (0x80115FAC, the window's creation) -> +0x00,
--     5 = closed -> +0x02, 1 = cursor -> +0x04, 2 = decide -> +0x06, 3 = cancel -> +0x08).
--     The START menu (windows 0x57 / 0x58), the party's action window (0x4F) and the item
--     window (0x5D) use set 1: open 0x14, close 0x15, cursor 0x10, decide 0x11, cancel 0x12.
--   * THE IVs (0x801413A4, a new POKeMON): two 16-bit draws, the first's three 5-bit fields
--     -> HP / ATTACK / DEFENSE, the second's -> SPEED (low) / SP. ATK / SP. DEF (the record
--     +0xA8.. bytes HP ATK DEF SPA SPD SPE). A deck POKeMON (DPKM +0x08..+0x0D) carries its
--     own six IVs and +0x0E..+0x13 its EVs. Stats: Battle20.statsFor (Gen 3 with nature).
--   * THE TRAINER MEMO (0x80035088): "<nature> nature, Lv <met level>," (pocket_menu 15073)
--     then "<place> (met)." (15083; the place = the met floor's name, floor row +0x18,
--     0x801204F0 / 0x80123010; "met in a distant land." 15098 when the floor has none);
--     a Shadow POKeMON's memo is its heart line 15085 + level (0x8013EBD0: the gauge's share
--     >= 99.9 % -> 0, >= 80 -> 1, >= 60 -> 2, >= 40 -> 3, >= 20 -> 4, > 0 -> 5, else 6).
--   * THE SAVE (0x80037CAC): 15346 "Would you like to save your progress?" with the YES / NO
--     window at (0x1C2, 0xC0) cursor on YES (0x80065180); the card code 0x801CDE8C then
--     shows 144 "Saving to the Memory Card in Slot A..." and 145 "Your progress has been
--     saved!" (151 "Save failed!"); 15337 when saving is not possible.
-- RECONSTRUCTED where marked.

local M = { stats = { ivs = 0, gives = 0, takes = 0, saves = 0, sounds = 0, opens = 0, closes = 0, memos = 0 } }

-- ---- the disc's window elements (start.dol, kit tools/el20.py) ----------------------------------
M.EL = {
  -- windows 0x57 / 0x58: capsule 0xAF x 416 w 200 h 34 from y 81 every 36; the red capsule 0xAC
  -- x 450 y 85 156 x 26; the dot 0xB4 x 421 y 85 26 x 26; the arrow 0x2E5 x 428 y 89 13 x 18;
  -- the label box x 482 y 87 92 x 22; the plate 0xAE x 489 y 65 w 151
  START = { row = { 416, 81, 200, 34 }, sel = { 450, 85, 156, 26 }, dot = { 421, 85, 26 }, label = { 482, 87, 92, 22 }, plate = { 489, 65, 151 }, pitch = 36 },
  START_TEXT = { POKEMON = 17047, PDA = 17049, ITEMS = 17048, SAVE = 17229, EXIT = 17051 },
  -- window 0x4F (SUMMARY / SWITCH / ITEM / CANCEL): frame x 384..619, y 300..442; capsules 0xC3
  -- x 409 w 185 h 28 from y 312 every 30; the cursor 0xC2 x 415 (16 x 16); labels x 434
  ACTION = { win = 0x4F, frame = { 384, 300, 235, 142 }, row = { 409, 312, 185, 28 }, csr = { 415, 318, 16 }, label = { 434, 317 }, pitch = 30,
    texts = { 15011, 15012, 17053, 17045 } },
  -- window 0x5D (GIVE / TAKE / CANCEL): frame x 384..619, y 330..442
  ITEM = { win = 0x5D, frame = { 384, 330, 235, 112 }, row = { 409, 342, 185, 28 }, csr = { 415, 348, 16 }, label = { 434, 347 }, pitch = 30,
    texts = { 17043, 17041, 17045 } },
  -- window 0x35 (the YES / NO of 0x80065180; the window row's +0x08 / +0x0A = its spot 0x1C2, 0xC0):
  -- a 9-slice frame 159 x 89, capsules 0xBD x 21 w 117 h 28 at y 10 / 47, labels (17004 / 17005)
  -- x 52 y 15 / 52, the cursor 0x7D x 28 y 17 / 54 (18 x 18) - all relative to the spot
  YESNO = { frame = { 0, 0, 159, 89 }, row = { 21, 10, 117, 28 }, label = { 52, 15 }, csr = { 28, 17, 18 }, pitch = 37, texts = { 17004, 17005 } },
  SAVE_AT = { 450, 192 },
}
M.SET1 = { open = 0x14, close = 0x15, cursor = 0x10, decide = 0x11, cancel = 0x12 }
M.SAVE_TEXT = { question = 15346, saving = 144, saved = 145, failed = 151, cannot = 15337 }
M.SAVE_SECONDS = 2.25 -- xd46m: measured on Dolphin (kit menus46 frames/s46: "Saving..." f615 .. f750) -- RECONSTRUCTED: how long "Saving..." stays (the card write's time is not modelled)

-- ---- text ---------------------------------------------------------------------------------------
local function loadT(f, key, path)
  f._t20 = f._t20 or {}
  if f._t20[key] == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, path)
    f._t20[key] = ok and type(v) == "table" and v or false
  end
  return f._t20[key] or nil
end
-- start.dol's message table (Xd13Import: xd_r13.text)
function M.sys(f, id)
  local d = loadT(f, "r13", "data/generated/xd_r13.lua")
  local v = d and d.text and d.text[id]
  return type(v) == "string" and v or nil
end
function M.pm(f, id)
  local d = loadT(f, "pm", "data/generated/xd_text/pocket_menu.lua")
  local v = d and d[id]
  return type(v) == "string" and v or nil
end
function M.common(f, id)
  local d = loadT(f, "common", "data/generated/colosseum_text/common.lua")
  local v = d and d[id]
  return type(v) == "string" and v or nil
end

-- a message's pages of lines (pure): "\1" + code; vars by code letter ("2" a POKeMON, "-" an item,
-- "." a second item, "/" a number, "K" money, "+" the player, "4" a level, "7" a place, "U" a
-- nature); 0x00 a new line, 0x03 a new page, 0x02 the end; the speaker mark "\1Y: " is dropped
-- (the box has no name tab here); other codes (0x07 / 0x38 colours ...) are dropped
function M.fmt(raw, vars)
  vars = vars or {}
  local pages, line, lines = {}, {}, {}
  local i, n = 1, #(raw or "")
  local function endLine() lines[#lines + 1] = table.concat(line); line = {} end
  local function endPage() endLine(); pages[#pages + 1] = lines; lines = {} end
  while i <= n do
    local c = raw:sub(i, i)
    if c == "\1" then
      local k = raw:sub(i + 1, i + 1)
      i = i + 2
      if k == "\0" then endLine()
      elseif k == "\3" then endPage()
      elseif k == "\2" then break
      elseif k == "Y" or k == "," then
        if vars.Y then line[#line + 1] = vars.Y elseif raw:sub(i, i + 1) == ": " then i = i + 2 end
      elseif vars[k] ~= nil then line[#line + 1] = tostring(vars[k]) end
    else
      line[#line + 1] = c
      i = i + 1
    end
  end
  endPage()
  -- drop empty trailing lines / pages
  for p = #pages, 1, -1 do
    local L = pages[p]
    while #L > 0 and L[#L]:match("^%s*$") do L[#L] = nil end
    if #L == 0 then table.remove(pages, p) end
  end
  return pages
end
function M.flat(raw, vars)
  local out = {}
  for _, p in ipairs(M.fmt(raw, vars)) do for _, l in ipairs(p) do out[#out + 1] = l end end
  return table.concat(out, " ")
end
function M.label(f, id, fallback)
  local s = M.sys(f, id) or M.pm(f, id)
  if not s then return fallback end
  local v = M.flat(s)
  return v ~= "" and v or fallback
end

-- ---- IVs, stats, the memo -------------------------------------------------------------------------
-- (pure) 0x801413A4's six IVs from its two 16-bit draws: HP ATK DEF SPA SPD SPE
function M.rollIvs(r1, r2)
  local function b(v, sh) return math.floor(v / 2 ^ sh) % 32 end
  return { b(r1, 0), b(r1, 5), b(r1, 10), b(r2, 5), b(r2, 10), b(r2, 0) }
end
-- (pure) a deck row's raw hex from +0x04 (XdBattleImport) -> IVs (+0x08..), EVs (+0x0E..)
function M.deckIvs(raw)
  if type(raw) ~= "string" or #raw < 32 then return nil end
  local function byte(k) return tonumber(raw:sub(2 * k + 1, 2 * k + 2), 16) or 0 end
  local iv, ev = {}, {}
  for k = 0, 5 do iv[k + 1] = math.min(31, byte(4 + k)); ev[k + 1] = byte(10 + k) end
  return iv, ev
end
-- (pure) the heart line's level (0x8013EBD0)
function M.heartLevel(gauge, max)
  if not gauge then return 0 end
  local pct = 100 * gauge / math.max(1, max or 1)
  if pct >= 99.9 then return 0 elseif pct >= 80 then return 1 elseif pct >= 60 then return 2
  elseif pct >= 40 then return 3 elseif pct >= 20 then return 4 elseif pct > 0 then return 5 end
  return 6
end

local function battleData(f) local ok, d = pcall(require("src.xd.XdBattle").data, f); return ok and d or nil end
local function speciesRow(f, sp) local d = battleData(f); return d and d.xd and d.xd.species and d.xd.species[sp] end

-- a Shadow member's deck row (the Shadow deck's row -> the Story deck's DPKM row)
function M.shadowRaw(f, mem)
  local d = battleData(f)
  local decks = d and d.xd and d.xd.decks
  if not (decks and mem and mem.shadow) then return nil end
  local dark = decks.DarkPokemon
  local r = dark and dark.shadow and dark.shadow[mem.shadow]
  local story = decks.Story
  if not story then for name, dk in pairs(decks) do if tostring(name):find("Story") then story = dk end end end
  local m = r and r.mon and story and story.mons and story.mons[r.mon]
  return m and m.raw or nil
end

-- give a member its IVs / EVs / nature / met data once (the save keeps them); rand(n) -> 0..n-1
function M.ensure(f, mem, rand, room)
  if type(mem) ~= "table" or not mem.species then return false end
  rand = rand or function(n) if love and love.math and love.math.random then return love.math.random(0, n - 1) end return math.random(0, n - 1) end -- xd20 (r30 menus): love.math's generator (seeded from the clock at boot; LuaJIT's math.random starts from one fixed seed every run)
  local changed = false
  if not mem.ivs then
    local iv, ev = M.deckIvs(M.shadowRaw(f, mem))
    if not iv then iv = M.rollIvs(rand(65536), rand(65536)) end
    mem.ivs, mem.evs = iv, mem.evs or ev or { 0, 0, 0, 0, 0, 0 }
    changed = true
    M.stats.ivs = M.stats.ivs + 1
  end
  if not mem.nature then mem.nature = rand(25); changed = true end -- RECONSTRUCTED: the personality's roll is not modelled
  if mem.gender == nil then -- xd20 (r29 menus): the member's gender, as the game derives it from the personality value (Gen 3 rule: female when (pid & 0xFF) < the species' ratio; 255 none, 254 female, 0 male); the port keeps no PID, so the low byte is rolled once (RECONSTRUCTED)
    local sp = speciesRow(f, mem.species)
    local r = sp and sp.r
    if r ~= nil then
      if r == 255 then mem.gender = false elseif r == 254 then mem.gender = "f" elseif r == 0 then mem.gender = "m" else mem.gender = (rand(256) < r) and "f" or "m" end
      changed = true
    end
  end
  if not mem.metLv then mem.metLv = mem.level or 5; changed = true end
  if changed then
    -- the maximum HP from the record (the HP lost kept)
    local st = M.statsOf(f, mem)
    if st and st.hp then
      local lost = math.max(0, (mem.max or st.hp) - (mem.hp or st.hp))
      mem.max = st.hp
      mem.hp = math.max((mem.hp or 0) > 0 and 1 or 0, st.hp - lost)
    end
  end
  return changed
end

function M.statsOf(f, mem)
  local sp = speciesRow(f, mem.species)
  if not (sp and sp.b) then return nil end
  local B20 = require("src.colosseum.battle.Battle20")
  return B20.statsFor(sp.b, mem.level or 5, mem.nature, mem.ivs, mem.evs)
end

-- the member's place name: the met room's area name (Xd20MenuData.placeName)
function M.place(f, room)
  if not room then return nil end
  local ok, D = pcall(require, "src.xd.Xd20MenuData")
  if not ok then return nil end
  local okN, name = pcall(D.placeName, f, room)
  return okN and name or nil
end

-- the TRAINER MEMO's lines
function M.memo(f, mem)
  M.stats.memos = M.stats.memos + 1
  if mem.shadow and not mem.purified then
    local lv = M.heartLevel(mem.heart, mem.heartMax)
    local s = M.pm(f, 15085 + lv)
    if s then return M.fmt(s)[1] or {} end
  end
  local nat = mem.nature and M.common(f, 3201 + mem.nature)
  local out = {}
  local l1 = M.pm(f, 15073)
  if l1 then out[#out + 1] = M.flat(l1, { U = nat and M.flat(nat) or "", ["4"] = mem.metLv or mem.level or "" }) end
  local room = mem.metRoom
  if not room and mem.shadow then -- a snagged POKeMON: the room of its Snag (Xd6Field's record)
    local st = f.scripts and f.scripts.state
    local r = st and st.snags and st.snags[mem.shadow]
    room = r and r.room
  end
  local place = M.place(f, room) -- the starter has none: its record's place 0xD7 is no floor (0x801CECF0) -> "met in a distant land."
  local l2 = place and M.pm(f, 15083) or M.pm(f, 15098)
  if l2 then out[#out + 1] = M.flat(l2, { ["7"] = place or "" }) end
  return out
end

-- ---- party ITEM: GIVE / TAKE (pocket_menu 15050 .. 15055) -----------------------------------------
local function shopOf(bag) return bag and bag.shop and bag:shop() or nil end
function M.itemName(bag, id) local sh = shopOf(bag); return sh and sh:itemName(id) or ("ITEM " .. tostring(id)) end
function M.give(bag, k, id)
  local party = bag:party()
  local m, sh = party[k], shopOf(bag)
  if not (m and sh and id) then return nil end
  local f = bag.f
  if m.item and m.item ~= 0 then
    -- swapped (the game first asks 15050's question; RECONSTRUCTED: answered YES)
    local old = m.item
    sh:add(old, 1); sh:add(id, -1); m.item = id
    M.stats.gives = M.stats.gives + 1
    return M.fmt(M.pm(f, 15051) or "", { ["-"] = M.itemName(bag, old), ["."] = M.itemName(bag, id) })[1]
  end
  sh:add(id, -1); m.item = id
  M.stats.gives = M.stats.gives + 1
  return M.fmt(M.pm(f, 15052) or "", { ["2"] = m.name or "?", ["-"] = M.itemName(bag, id) })[1]
end
function M.take(bag, k)
  local party = bag:party()
  local m, sh = party[k], shopOf(bag)
  if not (m and sh) then return nil end
  local f = bag.f
  if not m.item or m.item == 0 then return M.fmt(M.pm(f, 15054) or "", { ["2"] = m.name or "?" })[1] end
  local id = m.item
  sh:add(id, 1); m.item = nil
  M.stats.takes = M.stats.takes + 1
  return M.fmt(M.pm(f, 15053) or "", { ["2"] = m.name or "?", ["-"] = M.itemName(bag, id) })[1]
end

-- ---- the window sounds (Xd19Audio.wrapInput's pick, Xd7Ui's open / close) ---------------------------
local function audio() local ok, A = pcall(require, "src.xd.Xd19Audio"); return ok and A or nil end
function M.play(f, id)
  local A = audio()
  if A and f and f.cache and id then M.stats.sounds = M.stats.sounds + 1; pcall(A.play, f.cache, id) end
end
-- (pure-ish) the id a key's effect plays on the bag, false = none, nil = Xd19's own
function M.pick(obj, what, tag)
  if tag ~= "bag" or type(obj) ~= "table" then return nil end
  if rawget(obj, "_open20") then obj._open20 = nil; return false end -- the open sound already played
  local u = obj.ui
  if not u then return M.SET1[what] end -- closed: B / EXIT
  if u.kind == "options22" then return false end -- xd20 (r22 menus): the OPTIONS screen plays its own (Xd22Options)
  if u.kind == "menu" or u.kind == "save12" or (u.kind == "party" and (u.sub or u.item20 or u.msg20)) then return M.SET1[what] end
  if u.kind == "mart20" or u.kind == "pc20" then return M.SET1[what] end
  if u.kind == "summary" then local ok38, id38 = pcall(function() return require("src.xd.Xd38Summary").sound(u, what) end); if ok38 then return id38 or false end end -- xd38m: window 0x5E's sound set 6
  return nil
end
function M.installSounds(bag)
  if rawget(bag, "_snd20") then return end
  rawset(bag, "_snd20", true)
  local A = audio()
  if A and not A._pick20 then
    A._pick20 = true
    A.pick20 = M.pick
  end
  local oOpen, oClose = bag.open, bag.close
  bag.open = function(b, ...)
    local r = oOpen(b, ...)
    if r and b.ui and b.ui.kind == "menu" then rawset(b, "_open20", true); M.stats.opens = M.stats.opens + 1; M.play(b.f, M.SET1.open) end
    return r
  end
  bag.close = function(b, ...)
    local was = b.ui
    local r = oClose(b, ...)
    if was then M.stats.closes = M.stats.closes + 1; M.play(b.f, M.SET1.close) end
    return r
  end
end

-- ---- the field hook (Xd7Ui.install / skinBag) ------------------------------------------------------
function M.install(field)
  if not field then return end
  if field.bag then pcall(M.installSounds, field.bag) end
  local okN, N = pcall(require, "src.xd.Xd20MenuNat")
  if okN then pcall(N.install, field) end
end

-- keys (Xd7Ui's bag.keypressed chain): the round's screens first
function M.key(bag, key)
  local u = bag.ui
  if not u then return false end
  if u.kind == "mart20" then return require("src.xd.Xd20MenuMart").key(bag, key) end
  if u.kind == "pc20" then return require("src.xd.Xd20MenuPc").key(bag, key) end
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  if u.kind == "party" and u.msg20 then -- a GIVE / TAKE line: any press goes on
    if A or B then u.msg20 = nil end
    return true
  end
  if u.kind == "party" and u.item20 then -- the item window (0x5D)
    local w = u.item20
    if up then w.sel = (w.sel - 2) % 3 + 1; return true end
    if down then w.sel = w.sel % 3 + 1; return true end
    if B then u.item20 = nil; return true end
    if A then
      u.item20 = nil
      if w.sel == 1 then bag.ui = { kind = "bag", tab = 1, sel = 1, back = u, give20 = u.sel }
      elseif w.sel == 2 then u.msg20 = M.take(bag, u.sel) end
    end
    return true
  end
  if u.kind == "bag" and u.give20 and A then -- GIVE: the picked item to the member
    local list = bag:tabItems(u.tab or 1)
    local id = list[u.sel or 1]
    local back = u.back
    if id then back.msg20 = M.give(bag, u.give20, id) end
    bag.ui = back
    return true
  end
  if u.kind == "bag" and u.give20 and B then bag.ui = u.back; return true end
  return false
end

-- draws (Xd7Ui.drawBag): the round's screens; true = drawn
function M.draw(ui, bag, L)
  local u = bag.ui
  if not u then return false end
  if u.kind == "mart20" then return require("src.xd.Xd20MenuMart").draw(ui, bag, L) end
  if u.kind == "pc20" then return require("src.xd.Xd20MenuPc").draw(ui, bag, L) end
  return false
end

-- ---- shared drawing: a grey-rimmed dark window, a capsule row with the cursor ------------------------
function M.frame(s, x, y, w, h, r)
  local g = love.graphics
  r = r or 10
  g.setColor(0.36, 0.36, 0.38, 0.95); g.rectangle("fill", x, y, w, h, r * s, r * s)
  g.setColor(0.08, 0.08, 0.08, 0.95); g.rectangle("fill", x + 6 * s, y + 6 * s, w - 12 * s, h - 12 * s, (r - 3) * s, (r - 3) * s)
end
-- xd20 (r21 menus): a window drawn FROM ITS OWN DATA (Xd21Win: start.dol's elements, picture parts and
-- animations; the 9-slice frame = parts 0x64 .. 0x69 of the resident texture 0x16BF, the cursor = the
-- cursor row's part chain of 0x16C1). st (a table the screen keeps) holds the instance; labels[k] replace
-- the k-th text element's own text when given; the selected row's capsule (picture kind 2, not drawn from
-- data: an outline capsule as round 20) shows on the selected row only (0x800143A4 / 0x800646F4). nil when
-- the cache has no window tables (an older import): the caller draws its round-20 stand-in.
M.WIN21 = { ACTION = 0x4F, ITEM = 0x5D, YESNO = 0x35 }
function M.window21(ui, f, id, st, sel, labels, ox, oy, s, opts)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(f and f.cache)
  if not (doc and st) then return nil end
  local inst = st.win21
  if not inst or inst.id ~= id then
    inst = W.open(doc, id)
    if not inst then return nil end
    W.byPart(inst)
    st.win21 = inst
  end
  W.setCursor(inst, sel)
  W.clock(inst, love.timer.getTime())
  local g = love.graphics
  local tk = 0
  local textRow = {}
  for _, el in ipairs(inst.els) do if el.e.part == 0 and el.e.text and el.e.text ~= 0 then tk = tk + 1; textRow[el] = tk end end
  local capRow = {}
  local ck = 0
  for _, el in ipairs(inst.els) do local p = el.e.part ~= 0 and doc.parts[el.e.part]; if p and p.ttype ~= 0x12 and p.ttype ~= 0x30 then ck = ck + 1; capRow[el] = ck end end
  return W.draw(f, inst, ox, oy, s, {
    text = function(el, x, y, w, h, a)
      local k = textRow[el]
      local t = (labels and labels[k]) or M.label(f, el.e.text) or ""
      local sc = (h >= 22 and 1.05 or 0.95)
      ui.g:text(0, t, ox + x * s, oy + (y + (h - 22 * sc) / 2) * s, { scale = sc * s, color = { 1, 1, 1, a } })
    end,
    other = function(el, x, y, w, h, a)
      if capRow[el] ~= sel then return end
      if W.capsuleOf and W.capsuleOf(doc, el.e.part) and W.drawCapsule(f, doc, el.e.part, x, y, w, a * 255, true, love.timer.getTime(), ox, oy, s) then return end -- xd20 (r22 menus): the kind-2 capsule (0x800643D8, 3-slice + the top window's pulse)
      g.setColor(0.85, 0.85, 0.85, a); g.setLineWidth(1.5 * s)
      g.rectangle("line", ox + x * s, oy + y * s, math.abs(w) * s, math.abs(h) * s, math.abs(h) / 2 * s, math.abs(h) / 2 * s)
      g.setLineWidth(1)
    end })
end

-- a window of rows per the elements (M.EL.ACTION / ITEM shape) at the 640 x 480 origin ox, oy
function M.rowsWindow(ui, E, labels, sel, ox, oy, s, st)
  local g = love.graphics
  if E.win and st and #labels == #E.texts then -- xd20 (r21 menus): from the window's own data
    local okW, drawn = pcall(M.window21, ui, ui.f, E.win, st, sel, labels, ox, oy, s)
    if okW and drawn then return end
  end
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  M.frame(s, X(E.frame[1]), Y(E.frame[2]), E.frame[3] * s, E.frame[4] * s, 12)
  for i, t in ipairs(labels) do
    local dy = (i - 1) * E.pitch
    if i == sel then
      g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s)
      g.rectangle("line", X(E.row[1]), Y(E.row[2] + dy), E.row[3] * s, E.row[4] * s, E.row[4] / 2 * s, E.row[4] / 2 * s)
      g.setLineWidth(1)
      require("src.xd.Xd10Menu").cursor(ui, X(E.csr[1]), Y(E.csr[2] + dy - 2), (E.csr[3] + 4) * s)
    end
    ui.g:text(0, t, X(E.label[1]), Y(E.label[2] + dy - 2), { scale = 0.95 * s, color = { 1, 1, 1, 1 } })
  end
end

-- the YES / NO window (0x35) at the SAVE spot (0x1C2, 0xC0); the game's frame v1 shows it the same
function M.yesNo(ui, f, yes, ox, oy, s, st)
  local g = love.graphics
  if st then -- xd20 (r21 menus): window 0x35 from its own data (its fade-in 0x24, the cursor part 0x7D)
    local okW, drawn = pcall(M.window21, ui, f, M.WIN21.YESNO, st, yes and 1 or 2, nil, ox, oy, s)
    if okW and drawn then return end
  end
  local at, Y = M.EL.SAVE_AT, M.EL.YESNO
  local function X(v) return ox + (at[1] + v) * s end
  local function Yp(v) return oy + (at[2] + v) * s end
  local fr = Y.frame
  g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", X(fr[1]), Yp(fr[2]), fr[3] * s, fr[4] * s, 8 * s, 8 * s)
  g.setColor(ui.col.body); g.rectangle("fill", X(fr[1] + 5), Yp(fr[2] + 5), (fr[3] - 10) * s, (fr[4] - 10) * s, 6 * s, 6 * s)
  for i = 1, 2 do
    local dy = (i - 1) * Y.pitch
    if (i == 1) == (yes == true) then
      g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s)
      g.rectangle("line", X(Y.row[1]), Yp(Y.row[2] + dy), Y.row[3] * s, Y.row[4] * s, Y.row[4] / 2 * s, Y.row[4] / 2 * s); g.setLineWidth(1)
      require("src.xd.Xd10Menu").cursor(ui, X(Y.csr[1]), Yp(Y.csr[2] + dy), Y.csr[3] * s)
    end
    ui.g:text(0, M.label(f, Y.texts[i], i == 1 and "YES" or "NO"), X(Y.label[1]), Yp(Y.label[2] + dy - 1), { scale = 1.05 * s, color = { 1, 1, 1, 1 } })
  end
end

-- a talk box with lines at the bottom (the field's box place, Xd7Ui.BOX)
function M.talk(ui, lines, ox, oy, s)
  local B = require("src.xd.Xd7Ui").BOX
  local g = love.graphics
  local hh = math.max(B.h, 26 + #(lines or {}) * B.line) -- grown upward for a fourth line
  local x, y, w, h = ox + B.x * s, oy + (B.y + B.h - hh) * s, B.w * s, hh * s
  g.setColor(ui.col.body); g.rectangle("fill", x, y, w, h, B.r * s, B.r * s)
  g.setColor(ui.col.line); g.setLineWidth(2 * s); g.rectangle("line", x, y, w, h, B.r * s, B.r * s); g.setLineWidth(1)
  for i, l in ipairs(lines or {}) do ui.g:text(0, l, x + B.pad * s, y + (14 + (i - 1) * B.line) * s, { scale = s, color = { 1, 1, 1, 1 } }) end
end

-- (pure) a tap on the MART / PC as a key: the left edge = back, the top / bottom bands move the
-- cursor, elsewhere = A (RECONSTRUCTED: the screens' touch rows are not separate)
function M.touchKey(L, x, y)
  local v = L.view
  local fx, fy = (x - v.x) / v.w, (y - v.y) / v.h
  if fx < 0.12 then return "escape" end
  if fy < 0.22 then return "up" end
  if fy > 0.78 then return "down" end
  return "return"
end

-- the 640 x 480 frame's origin and scale in the view
function M.view(L)
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  return vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2, s
end

return M
