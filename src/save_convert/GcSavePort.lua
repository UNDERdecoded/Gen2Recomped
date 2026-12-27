-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM / XD: THE PORT'S SAVE FILES <-> GcSave's RECORD (-- gcsave1).
-- No love.* at load; the file functions take a filesystem object
-- ({ read(path) -> string|nil, write(path, s) -> ok, getInfo(path) }), love.filesystem by default.
--
-- The port keeps each game in small Lua documents in its save folder:
--   XD          xd_save/xd_state.lua (XdState: party, boxes = { { mons } } x 8, items, money,
--               coupons, name, playSeconds, snags, flags / vals, at) + xd_save/colosseum_card.lua (tid)
--   Colosseum   colosseum_field_state.lua (FieldShop: party, bag, money, coupons, flags),
--               colosseum_pc33.lua (boxes[b][i]), colosseum_card.lua (tid, seconds),
--               colosseum_names60.lua (player, partner), colosseum_memo2.lua (seen, caught)
--   Colosseum+  the same names under colosseum_plus/slot<N>/ (PlusSave's redirect); its own
--               plus_state.lua is never touched here.
--
-- IMPORT (real save -> port): trainer name / ids, money, coupons, play time, party,
-- boxes, bag, Shadow state (heart gauge, purified, snagged), the Strategy Memo (Colosseum).
-- A member that is already in the port's save (same personality + species) keeps every
-- port-only key (Colosseum+ light / relic state, made6, faceImg, ability, gender ...).
-- XD story flags / values + the room both ways when ctx.story (GcStory rows from the
-- cache's xd_story3.lua) / ctx.rooms (the cache index) are given (-- gcsave3).
-- gcsave8: PC item storage, the P*DA e-mails (Colosseum with read marks; XD saves none) and XD's POKe SPOTS
-- convert both ways too. Every port document that is rewritten is
-- first copied to <name>.gcbak.
-- EXPORT (port -> real save): the same fields written over a BASE real save (the one
-- imported earlier, kept as gc_base.gci, or one the player picks), so story progress
-- and everything else the port does not model stay as in that save.

local GcSave = require("src.save_convert.GcSave")
local Card = require("src.save_convert.GcMemCard")

local M = {}

M.FILES = {
  xd = { state = "xd_save/xd_state.lua", card = "xd_save/colosseum_card.lua", base = "xd_save/gc_base.gci" },
  colo = { field = "colosseum_field_state.lua", pc = "colosseum_pc33.lua", card = "colosseum_card.lua",
    names = "colosseum_names60.lua", memo = "colosseum_memo2.lua", base = "colosseum_gc_base.gci",
    place = "colosseum_field22.lua" }, -- gcsave3: CONTINUE's room + spot (field/Field22 at = { room, x, y, z, f })
}
M.FILES.xd.options = "xd_save/xd_options.lua" -- gcsave7: ColoOptionsSettings' document (Xd22Settings.OPTIONS_PATH): VIBRATION <-> the save's RUMBLE
M.FILES.colo.options = "colosseum_options.lua" -- gcsave7: (ColoOptionsSettings.PATH; Colosseum+ slots under their prefix)
M.FILES.colo.pcitems = "colosseum_pc_items.lua" -- gcsave8: FieldShop17.PC_FILE { version, items = { [id] = n } }
M.FILES.colo.mail = "colosseum_mail27.lua" -- gcsave8: Mail27.SAVE_FILE { list = { ids }, unread = { [id] = true } }

-- gcsave8: the record's PC items / e-mails <-> the port's keys
local function itemsCopy(src)
  local out = {}
  for id, n in pairs(type(src) == "table" and src or {}) do
    if type(id) == "number" and type(n) == "number" and n > 0 then out[id] = math.floor(n) end
  end
  return out
end
M._itemsCopy = itemsCopy
M.MAX_SPECIES, M.MAX_MOVE = 412, 354 -- what a Gen 3 GameCube save can hold
-- gcsave4: the Shadow moves each game keeps in a member's move slots (the struct holds them as move ids):
-- XD 0x164..0x175 (SHADOW BLITZ .. SHADOW HALF, Xd40Shadow / 0x8013D03C), Colosseum 0x164 SHADOW RUSH (Hyper45)
M.SHADOW_MOVES = { xd = { 0x164, 0x175 }, colo = { 0x164, 0x164 } } -- gcsave4
function M.isShadowMove(game, id) -- gcsave4
  local r = M.SHADOW_MOVES[game]
  return r ~= nil and type(id) == "number" and id >= r[1] and id <= r[2]
end
M.EXTRA = "gcx" -- the member key that keeps save-only fields for the next export
M.SAVE_OK = 990 -- gcsave5: XD story id 990 = saving allowed (start.dol 0x80037FFC; see the export)

-- gcsave8: XD's POKe SPOTS live in game values (docs/xd/FORMATS.md round 35: the spot rows [r13 - 0x7494] hold value
-- ids, read in Dolphin RAM; widths from the save's descriptor rows: snacks 4 bits, the timers / species 16, the
-- personality 32, closed 1), id = base + spot (0 esaba_A, 1 esaba_B, 2 esaba_C). The port keeps them in
-- XdState.spots20[k] = { snacks, wait, check, species, pid, closed, level } (Xd35Spot); level is port-only.
M.SPOTS = 3
M.SPOT_IDS = { snacks = 1248, wait = 1251, check = 1281, species = 1407, pid = 2299, closed = 1412 }
function M.spotsFromStory(st, flags, vals) -- gcsave8: the card's values -> XdState.spots20; returns spots with snacks
  local n = 0
  local old = type(st.spots20) == "table" and st.spots20 or {}
  local out = {}
  for k = 0, M.SPOTS - 1 do
    local I = M.SPOT_IDS
    local function v(base) return tonumber(vals[base + k]) or (flags[base + k] and 1 or 0) end
    local sp = {}
    local o = type(old[k]) == "table" and old[k] or nil
    if o then for key, x in pairs(o) do sp[key] = x end end
    sp.snacks, sp.wait, sp.check, sp.species, sp.pid = v(I.snacks), v(I.wait), v(I.check), v(I.species), v(I.pid)
    sp.closed = (flags[I.closed + k] or (tonumber(vals[I.closed + k]) or 0) ~= 0) and true or nil
    if not (o and o.species == sp.species and o.pid == sp.pid) then sp.level = nil end -- another visitor: no port level
    out[k] = sp
    if sp.snacks > 0 then n = n + 1 end
  end
  st.spots20 = out
  return n
end
function M.spotsToStory(st, flags, vals) -- gcsave8: XdState.spots20 -> the values (in place); no spots20 = untouched
  if type(st.spots20) ~= "table" then return false end
  local I = M.SPOT_IDS
  for k = 0, M.SPOTS - 1 do
    local sp = st.spots20[k]
    if type(sp) == "table" then
      local function put(base, x, max) x = math.max(0, math.min(max, math.floor(tonumber(x) or 0))); vals[base + k] = x ~= 0 and x or nil; flags[base + k] = nil end
      put(I.snacks, sp.snacks, 15); put(I.wait, sp.wait, 65535); put(I.check, sp.check, 65535)
      put(I.species, sp.species, 65535); put(I.pid, sp.pid, 4294967295)
      vals[I.closed + k] = nil; flags[I.closed + k] = sp.closed and true or nil
    end
  end
  return true
end

-- ---- documents ----------------------------------------------------------------------------------
function M.decode(src)
  if type(src) ~= "string" then return nil end
  local chunk = (loadstring or load)(src)
  if not chunk then return nil end
  if setfenv then setfenv(chunk, {}) end
  local ok, doc = pcall(chunk)
  return ok and type(doc) == "table" and doc or nil
end

local function ser(v, out, depth)
  local t = type(v)
  if t == "number" then
    if v == math.floor(v) and math.abs(v) < 2 ^ 53 then out[#out + 1] = ("%d"):format(v) else out[#out + 1] = ("%.17g"):format(v) end
  elseif t == "string" then out[#out + 1] = ("%q"):format(v)
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" and depth < 40 then
    out[#out + 1] = "{"
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
      if type(a) == type(b) then return a < b end
      return type(a) == "number"
    end)
    for _, k in ipairs(keys) do
      if type(k) == "number" then out[#out + 1] = ("[%d]="):format(k)
      else out[#out + 1] = ("[%q]="):format(tostring(k)) end
      ser(v[k], out, depth + 1)
      out[#out + 1] = ","
    end
    out[#out + 1] = "}"
  else out[#out + 1] = "nil" end
end
function M.serialize(t) local out = { "return " }; ser(t, out, 0); return table.concat(out) .. "\n" end

local function fsOf(fs) return fs or (love and love.filesystem) end
local function readDoc(fs, path)
  local ok, src = pcall(fs.read, path)
  if not ok then return nil, nil end
  return M.decode(src), src
end

-- prefix: "" (vanilla Colosseum / XD) or "colosseum_plus/slot<N>/" (a Colosseum+ run)
function M.loadDocs(game, fs, prefix)
  fs, prefix = fsOf(fs), prefix or ""
  local docs, raw = {}, {}
  for k, path in pairs(M.FILES[game]) do
    if k ~= "base" then docs[k], raw[k] = readDoc(fs, prefix .. path) end
  end
  return docs, raw
end

function M.saveDocs(game, docs, raw, fs, prefix)
  fs, prefix = fsOf(fs), prefix or ""
  local wrote = {}
  for k, path in pairs(M.FILES[game]) do
    if k ~= "base" and docs[k] ~= nil then
      if raw and raw[k] then pcall(fs.write, prefix .. path .. ".gcbak", raw[k]) end
      local ok = pcall(fs.write, prefix .. path, M.serialize(docs[k]))
      if ok then wrote[#wrote + 1] = prefix .. path end
    end
  end
  return wrote
end

-- ---- members --------------------------------------------------------------------------------------
local SAVE_KEYS = { "species", "name", "level", "exp", "hp", "max", "ivs", "evs", "moves", "item",
  "friendship", "pid", "nature", "otId", "otSid", "ball", "metLevel" }

local function copyList(t) if type(t) ~= "table" then return nil end local c = {}; for i, v in ipairs(t) do c[i] = v end; return c end

-- record member -> port member (old = the port's own copy of the same POKeMON, or nil)
function M.toPortMember(game, rm, old)
  local m = {}
  if type(old) == "table" then for k, v in pairs(old) do m[k] = v end end
  for _, k in ipairs(SAVE_KEYS) do
    local v = rm[k]
    if type(v) == "table" then v = copyList(v) end
    m[k] = v
  end
  if game == "colo" then
    m.stats = copyList(rm.stats)
    m.pp, m.ppFor = copyList(rm.pp), copyList(rm.moves)
    if rm.shadow then
      if rm.purified then m.purified, m.shadow, m.heart = rm.shadow, nil, nil
      else m.shadow, m.heart, m.purified = rm.shadow, rm.heart, nil end
    else m.shadow, m.heart, m.purified = nil, nil, nil end
  else
    m.shadow = rm.shadow
    if rm.shadow then
      m.heart = rm.purified and 0 or rm.heart
      m.purified = rm.purified or nil
    else m.heart, m.heartMax, m.purified = nil, nil, nil end
  end
  m[M.EXTRA] = { ab = rm.abilityBit, ppUps = copyList(rm.ppUps), metLoc = rm.metLoc, otName = rm.otName,
    otGender = rm.otGender, egg = rm.egg }
  -- the port keeps the ability id and the gender (0 male / 1 female): from the species data when
  -- the caller has it (ctx.abilities(species) -> { a1, a2 }, ctx.genderRatio(species) -> 0..255)
  local ctx = M._ctx
  if ctx and ctx.abilities and (old == nil or m.ability == nil) then
    local a = ctx.abilities(rm.species)
    if type(a) == "table" then m.ability = (rm.abilityBit == 1 and a[2] and a[2] ~= 0) and a[2] or a[1] end
  end
  if ctx and ctx.genderRatio and (old == nil or m.gender == nil) then
    local ratio = tonumber(ctx.genderRatio(rm.species))
    if ratio and ratio ~= 255 then
      m.gender = (ratio == 254 and 1) or (ratio == 0 and 0) or (((rm.pid or 0) % 256) < ratio and 1 or 0)
    end
    -- XD's members keep the gender as a word (Xd20Menu.ensure: "m" / "f", false = genderless)
    if game == "xd" and ratio then -- gcsave2
      if ratio == 255 then m.gender = false elseif m.gender == 0 then m.gender = "m" elseif m.gender == 1 then m.gender = "f" end -- gcsave2
    end -- gcsave2
  end
  if game == "xd" then m.metLv = rm.metLevel or m.metLv end -- gcsave2: XD's member key for the met level (Xd20Menu)
  return m
end

-- gcsave2: a personality for a member the port never gave one (XD keeps none): from the seed h, the
-- nearest value whose nature (pid % 25) is the member's and, when the species ratio is known, whose
-- gender (Gen 3: pid & 0xFF < ratio = female) is the member's. Steps of 25 keep the nature and walk
-- every low byte (25 and 256 are coprime).
function M.pidFor(h, pm, ctx) -- gcsave2
  h = h % 4294967296
  local nat = tonumber(pm.nature)
  if nat and nat >= 0 and nat < 25 then h = h - h % 25 + nat; if h >= 4294967296 then h = h - 25 end end
  local g = pm.gender
  local female = (g == 1 or g == "f") and true or ((g == 0 or g == "m") and false or nil)
  local ratio = ctx and ctx.genderRatio and tonumber(ctx.genderRatio(pm.species)) or nil
  if female ~= nil and ratio and ratio > 0 and ratio < 254 then
    for _ = 1, 256 do
      if ((h % 256) < ratio) == female then break end
      h = (h + 25) % 4294967296
      if nat and h % 25 ~= nat then h = h - h % 25 + nat end
    end
  end
  return h
end

-- port member -> record member; ctx = { tid, sid, name, abilities(species) -> { a1, a2 } }
function M.fromPortMember(game, pm, ctx)
  ctx = ctx or {}
  local x = type(pm[M.EXTRA]) == "table" and pm[M.EXTRA] or {}
  local rm = {}
  for _, k in ipairs(SAVE_KEYS) do local v = pm[k]; if type(v) == "table" then v = copyList(v) end; rm[k] = v end
  rm.stats = copyList(pm.stats)
  rm.otId = rm.otId or ctx.tid
  rm.otSid = rm.otSid or (rm.otId == ctx.tid and ctx.sid) or 0
  rm.otName = x.otName or ((rm.otId == ctx.tid) and ctx.name) or nil
  rm.otGender, rm.metLoc, rm.egg = x.otGender, x.metLoc, x.egg
  rm.ppUps = copyList(x.ppUps)
  -- pp: Colosseum keeps it with the move ids it belongs to
  if type(pm.pp) == "table" then
    local pp = {}
    for i, id in ipairs(pm.moves or {}) do
      local k = i
      if type(pm.ppFor) == "table" then for j, mid in ipairs(pm.ppFor) do if mid == id then k = j end end end
      pp[i] = pm.pp[k]
    end
    rm.pp = pp
  end
  rm.abilityBit = x.ab
  if rm.abilityBit == nil and pm.ability and ctx.abilities then
    local a = ctx.abilities(pm.species)
    if type(a) == "table" and a[2] and a[2] ~= 0 and a[2] == pm.ability and a[1] ~= pm.ability then rm.abilityBit = 1 else rm.abilityBit = 0 end
  end
  if game == "colo" then
    if pm.shadow then rm.shadow, rm.heart = pm.shadow, pm.heart or 0
    elseif type(pm.purified) == "number" then rm.shadow, rm.purified = pm.purified, true end
  else
    if pm.shadow then rm.shadow, rm.heart, rm.purified = pm.shadow, pm.heart or 0, pm.purified and true or nil end
  end
  if rm.pid == nil then
    -- a member the port never gave a personality (should not happen after ColoMake): a stable one
    local h = 2166136261
    local s = ("%s|%s|%s|%s"):format(tostring(pm.species), tostring(pm.name), tostring(pm.level), tostring(pm.metLevel))
    for i = 1, #s do h = ((h % 16777216) * 16777619 + s:byte(i) * 7919) % 4294967296 end
    rm.pid = M.pidFor(h, pm, ctx) -- gcsave2: a personality that keeps the port's nature and gender
  end
  if rm.metLevel == nil then rm.metLevel = pm.metLv end -- gcsave2: XD's key
  rm.nature = rm.pid % 25
  return rm
end

-- can a real save hold this member? nil or the reason (game: "xd" / "colo" - its Shadow moves are fine) -- gcsave4
function M.unfit(rm, game)
  if type(rm.species) ~= "number" or rm.species < 1 or rm.species > M.MAX_SPECIES then return "species not in the GameCube games" end
  for _, id in ipairs(rm.moves or {}) do
    if type(id) ~= "number" or id < 0 or (id > M.MAX_MOVE and not M.isShadowMove(game, id)) then return "a move the GameCube games do not have" end -- gcsave4
  end
  return nil
end

-- gcsave4: a PURIFIED member that still knows Shadow moves (port saves from before Xd21Story.restoreMoves; the
-- port mends them at a room's load, Xd22Story.repair) gets its own moves on export, as the game gives them at the
-- purification - ctx.ownMoves(shadowId) -> { ids } (the battle data's DarkPokemon / Story decks). Without it, or
-- for a Shadow (not purified) member, the moves go out as they are (the real struct holds the Shadow move ids).
function M.mendMoves(game, rm, pm, ctx) -- gcsave4
  if not (pm and pm.purified and rm.moves and ctx and ctx.ownMoves) then return end
  local sid = (game == "colo" and type(pm.purified) == "number") and pm.purified or pm.shadow
  local any = false
  for _, id in ipairs(rm.moves) do if M.isShadowMove(game, id) then any = true end end
  if not (any and sid) then return end
  local ok, own = pcall(ctx.ownMoves, sid)
  if not (ok and type(own) == "table" and #own > 0) then return end
  local out = {}
  for i = 1, math.min(4, #own) do out[i] = own[i] end
  rm.moves = out
  rm.pp, rm.ppUps = nil, nil -- the old moves' PP bytes: fillPP gives the new ones full PP
  return true
end

-- gcsave4: a member with no PP list (XD's port members) -> full PP per move from ctx.movePP(id) (the disc's move
-- row +0x02), PP Ups (x 1.2 each, Gen 3 rule) when kept. No ctx.movePP: unchanged (GcSave keeps the base's bytes).
function M.fillPP(rm, ctx) -- gcsave4
  if rm.pp ~= nil or not (ctx and ctx.movePP and rm.moves) then return end
  local pp = {}
  for i, id in ipairs(rm.moves) do
    local ok, v = pcall(ctx.movePP, id) -- gcsave4
    local base = ok and tonumber(v) or 0
    local ups = rm.ppUps and tonumber(rm.ppUps[i]) or 0
    pp[i] = math.min(255, math.floor(base + math.floor(base / 5) * ups))
  end
  rm.pp = pp
end

-- index of the port's members by personality + species
local function portIndex(game, docs)
  local idx = {}
  local function add(m) if type(m) == "table" and m.pid and m.species then idx[m.pid .. ":" .. m.species] = m end end
  if game == "xd" then
    local st = docs.state or {}
    for _, m in pairs(st.party or {}) do add(m) end
    for _, b in pairs(st.boxes or {}) do for _, m in pairs(b.mons or {}) do add(m) end end
  else
    for _, m in pairs((docs.field or {}).party or {}) do add(m) end
    for _, b in pairs((docs.pc or {}).boxes or {}) do for _, m in pairs(b) do add(m) end end
  end
  return idx
end

-- ---- import ------------------------------------------------------------------------------------------
-- record -> the port documents (in place). Returns a summary { party, boxed, items, kept = { what } }.
function M.importRecord(r, docs, ctx)
  M._ctx = ctx
  local game = r.game
  local idx = portIndex(game, docs)
  local function conv(rm) return rm and M.toPortMember(game, rm, idx[(rm.pid or -1) .. ":" .. rm.species]) or nil end
  local sum = { party = #r.party, boxed = 0, items = 0 }
  local items = {}
  for id, n in pairs(r.items) do items[id] = n; sum.items = sum.items + 1 end
  if game == "xd" then
    local st = docs.state or { version = 1, flags = {}, vals = {} }
    docs.state = st
    st.name = r.trainer.name
    st.money, st.coupons, st.playSeconds = r.money, r.coupons, r.playSeconds
    st.party = {}
    for i, rm in ipairs(r.party) do st.party[i] = conv(rm) end
    st.boxes = {}
    for b, box in ipairs(r.boxes) do
      st.boxes[b] = { mons = {}, name = box.name }
      for i = 1, 30 do local m = conv(box.mons[i]); if m then st.boxes[b].mons[i] = m; sum.boxed = sum.boxed + 1 end end
    end
    st.items = items
    if r.pcItems then st.pcItems = itemsCopy(r.pcItems); sum.pcItems = 0; for _ in pairs(st.pcItems) do sum.pcItems = sum.pcItems + 1 end end -- gcsave8
    if r.mail then -- gcsave8: XdState.mail = { { id, new } } in arrival order (a kept row keeps its port-only keys)
      local old = {}
      for _, m in ipairs(type(st.mail) == "table" and st.mail or {}) do if type(m) == "table" and m.id then old[m.id] = m end end
      local list = {}
      for _, id in ipairs(r.mail.list) do
        local m = {}
        for k, v in pairs(old[id] or {}) do m[k] = v end
        m.id, m.new = id, (not r.mail.read[id]) or nil
        if r.mail.noRead then m.new = old[id] and old[id].new or nil end -- gcsave8: XD's save has no read state: the port's own mark (a mail new to the port counts as read)
        list[#list + 1] = m
      end
      st.mail = list; sum.mail = #list
    end -- gcsave8
    st.snags = st.snags or {}
    -- gcsave2: a snag the imported save does not have is dropped (the save screen's SHADOW / purified counts are the save's)
    for id, s in pairs(st.snags) do -- gcsave2
      local row = (r.shadow or {})[id] -- gcsave2
      if type(s) == "table" and s.snagged and not (row and row.snagged) then s.snagged, s.purified = nil, nil end -- gcsave2
    end -- gcsave2
    for id, row in pairs(r.shadow or {}) do
      if row.snagged then
        local s = st.snags[id] or {}
        s.species, s.snagged, s.seen = row.species, true, true
        s.purified = row.purified or nil
        if row.from then s.from = row.from end -- gcsave9: "Snagged from" (the trainer's name the game wrote at the snag)
        local spotArch = row.spotRoom and ctx and ctx.rooms and ctx.rooms.byRid and ctx.rooms.byRid[row.spotRoom] -- gcsave10: "Spotted:" room
        if spotArch then s.room = spotArch end -- gcsave10: the port's snags[id].room (archive name, Xd6Field)
        st.snags[id] = s
      elseif row.state == 0 and type(st.snags[id]) == "table" and not st.snags[id].snagged then -- gcsave11: the card never met it
        st.snags[id] = nil
      elseif row.state == 1 or row.state == 2 then -- gcsave11: spotted (1) / met in battle (2), not snagged
        local s = type(st.snags[id]) == "table" and st.snags[id] or {}
        s.species = s.species or row.species
        if row.state == 2 then s.seen = true end -- XdPda: "snagFail" line; state 1 = "spotted" (no seen)
        local spotArch = row.spotRoom and ctx and ctx.rooms and ctx.rooms.byRid and ctx.rooms.byRid[row.spotRoom]
        if spotArch and not s.room then s.room = spotArch end
        st.snags[id] = s
      end -- gcsave11
    end
    docs.card = docs.card or { version = 1, seconds = 0 }
    docs.card.tid, docs.card.sid = r.trainer.tid, r.trainer.sid
    -- gcsave3: story flags / values (ids the descriptor table has come from the save; port-only ids >= its count stay)
    local story = ctx and ctx.story
    if story and (r.flags or r.vals) then
      local fl, vl = {}, {}
      for id, v in pairs(st.flags or {}) do if type(id) ~= "number" or id >= story.count then fl[id] = v end end
      for id, v in pairs(st.vals or {}) do if type(id) ~= "number" or id >= story.count then vl[id] = v end end
      for id, v in pairs(r.flags or {}) do fl[id] = v end
      for id, v in pairs(r.vals or {}) do vl[id] = v end
      st.flags, st.vals = fl, vl
      if story.count > M.SPOT_IDS.pid + M.SPOTS - 1 then sum.spots = M.spotsFromStory(st, fl, vl) end -- gcsave8: POKe SPOTS
      sum.story = r.vals and r.vals[964] or 0 -- 964 = the story value
      st.snag = require("src.save_convert.GcXdField").snagFromCard(r.snag, sum.story) -- xdmich1: the card's +0x959 (nil = derive from the story; XdMich1)
      -- gcsave4: a world-map place the save has TRAVELLED to (unlock value 2) counts as entered (XdState.visited:
      -- Xd23Map's valFn and the old world-map rules read it); the save's values themselves came over above
      local un = ctx.unlocks
      if type(un) == "table" then -- gcsave4
        st.visited = type(st.visited) == "table" and st.visited or {}
        for v, area in pairs(un) do if vl[v] == 2 then st.visited[area] = true; sum.unlocks = (sum.unlocks or 0) + 1 end end
      end -- gcsave4
    end
    -- gcsave3: the room (the save has no coordinates: the port opens the room at its own spot; same room keeps the port's spot)
    local rooms = ctx and ctx.rooms
    local arch = rooms and r.room and rooms.byRid[r.room]
    if arch then
      if not (type(st.at) == "table" and st.at.room == arch) then st.at = { room = arch } end
      if type(r.spot) == "table" and r.spot.x and r.spot.z then st.at.x, st.at.y, st.at.z, st.at.f = r.spot.x, r.spot.y or 0, r.spot.z, tonumber(r.spot.f) end -- xdnpc1: the save DOES hold CONTINUE's spot (sub-block 1 +0x93C, GcXdField); gcsave5: + facing (+0x93A degrees = the port's)
      sum.room = arch
    end
  else
    local f = docs.field or { version = 1, flags = {}, bag = {} }
    docs.field = f
    f.money, f.coupons = r.money, r.coupons
    f.party = {}
    for i, rm in ipairs(r.party) do f.party[i] = conv(rm) end
    f.bag = items
    if r.pcItems then -- gcsave8: PC item storage (FieldShop17's file; the field state's copy too, as FieldShop keeps it)
      docs.pcitems = { version = 1, items = itemsCopy(r.pcItems) }
      if f.pcItems ~= nil then f.pcItems = itemsCopy(r.pcItems) end
      sum.pcItems = 0; for _ in pairs(docs.pcitems.items) do sum.pcItems = sum.pcItems + 1 end
    end
    if r.mail then -- gcsave8: Mail27's received list (unread = not READ in the save)
      local m = { list = {}, unread = {} }
      for _, id in ipairs(r.mail.list) do m.list[#m.list + 1] = id; if not r.mail.read[id] then m.unread[id] = true end end
      docs.mail = m; sum.mail = #m.list
    end -- gcsave8
    docs.pc = docs.pc or { version = 1 }
    docs.pc.boxes = {}
    for b, box in ipairs(r.boxes) do
      docs.pc.boxes[b] = {}
      for i = 1, 30 do local m = conv(box.mons[i]); if m then docs.pc.boxes[b][i] = m; sum.boxed = sum.boxed + 1 end end
    end
    docs.card = docs.card or { version = 1 }
    docs.card.tid, docs.card.sid, docs.card.seconds = r.trainer.tid, r.trainer.sid, r.playSeconds
    docs.names = docs.names or {}
    docs.names.player = r.trainer.name
    docs.memo = docs.memo or {}
    docs.memo.seen, docs.memo.caught = docs.memo.seen or {}, docs.memo.caught or {}
    for sp, e in pairs(r.memo or {}) do
      docs.memo.seen[sp] = true
      if e.owned then docs.memo.caught[sp] = true end
    end
    -- gcsave3: Colosseum story flags (one store { [id] = number }; ids past the table stay) + the room
    local story = ctx and ctx.story
    if story and (r.flags or r.vals) then
      local v = {}
      for id, x in pairs(f.flags or {}) do if type(id) ~= "number" or id >= story.count then v[id] = x end end
      for id in pairs(r.flags or {}) do v[id] = 1 end
      for id, x in pairs(r.vals or {}) do v[id] = x end
      f.flags = v
      local okP, p = pcall(function() return require("src.colosseum.StoryFlags").new(v):storyPoint() end)
      sum.story = okP and p or 0
    end
    local rooms = ctx and ctx.rooms
    local arch = rooms and r.room and rooms.byRid[r.room]
    if arch then
      f.room = arch; sum.room = arch
      -- CONTINUE reads field/Field22's file: the save's room at the room's own spot (no coordinates in the save)
      local pl = docs.place or {}
      if not (type(pl.at) == "table" and pl.at.room == arch) then
        pl.at = { room = arch }
        -- gcsave9: a Colosseum+ record's + room (PlusContinue.installWrite: plus = { room, entry }) rides on its BASE
        -- disc room (the room the export wrote); a card saved in another room was saved there in the real game, so the
        -- + room must not win on CONTINUE (PlusContinue.decide's "record" branch)
        if pl.plus ~= nil then sum.plusLeft = type(pl.plus) == "table" and pl.plus.room or true end -- gcsave9
        pl.plus = nil -- gcsave9
      elseif type(pl.plus) == "table" and type(pl.plus.room) == "string" then
        sum.plusRoom = pl.plus.room -- gcsave9: the same base room as exported: CONTINUE goes back into the + room
      end
      docs.place = pl
    end
  end
  if r.rumble ~= nil then -- gcsave7: OPTIONS > RUMBLE -> VIBRATION (a missing document is only made for OFF: else the
    -- first XD run's seed from Colosseum's options, Xd22Settings.seed, still happens)
    if type(docs.options) == "table" then docs.options.vibration = r.rumble
    elseif r.rumble == false then docs.options = { vibration = false } end
    sum.options = r.rumble and "rumble on" or "rumble off"
  end -- gcsave7
  sum.kept = { "story progress", "map position", "PC items", "options" }
  do -- gcsave3: what came over vs what stayed as in the launcher's save (both games)
    sum.kept = { sum.options and "the other options" or "options" } -- gcsave7: (rumble came over); gcsave8: PC items come over
    if sum.pcItems == nil then table.insert(sum.kept, 1, "PC items") end -- gcsave8
    if sum.story == nil then table.insert(sum.kept, 1, "story progress") end
    if sum.room == nil then table.insert(sum.kept, 2, "map position") end
  end
  return sum
end

-- ---- export ------------------------------------------------------------------------------------------
-- the port documents -> record; ctx = { sid, abilities }. Returns record, skipped = { "NAME: why" }
function M.exportRecord(game, docs, ctx)
  ctx = ctx or {}
  local r = { game = game, trainer = {}, party = {}, boxes = {}, items = {}, skipped = {} }
  local card = docs.card or {}
  local name
  if game == "xd" then name = (docs.state or {}).name else name = (docs.names or {}).player end
  r.trainer = { name = name, tid = card.tid, sid = card.sid or ctx.sid }
  local mctx = { tid = r.trainer.tid, sid = r.trainer.sid, name = name, abilities = ctx.abilities, genderRatio = ctx.genderRatio } -- gcsave2: (genderRatio for pidFor)
  local function conv(pm)
    if type(pm) ~= "table" or not pm.species then return nil end
    local rm = M.fromPortMember(game, pm, mctx)
    if M.mendMoves(game, rm, pm, ctx) then r.mended = (r.mended or 0) + 1 end -- gcsave4
    M.fillPP(rm, ctx) -- gcsave4: XD's members keep no PP: full PP from the move rows (else the base slot's stale bytes)
    local why = M.unfit(rm, game) -- gcsave4: the game's Shadow moves fit
    if why then r.skipped[#r.skipped + 1] = ("%s: %s"):format(tostring(pm.name), why); return nil end
    return rm
  end
  local partyIn, boxesIn
  if game == "xd" then
    local st = docs.state or {}
    r.money, r.coupons, r.playSeconds = st.money, st.coupons, st.playSeconds
    partyIn = st.party or {}
    boxesIn = {}
    for b = 1, 8 do local box = (st.boxes or {})[b]; boxesIn[b] = box and box.mons or {} end
    for id, n in pairs(st.items or {}) do r.items[id] = n end
    if type(st.pcItems) == "table" then r.pcItems = itemsCopy(st.pcItems) end -- gcsave8 (no key: the base's rows stay)
    if type(st.mail) == "table" then -- gcsave8
      r.mail = { list = {}, read = {} }
      for _, m in ipairs(st.mail) do if type(m) == "table" and type(m.id) == "number" then r.mail.list[#r.mail.list + 1] = m.id; if not m.new then r.mail.read[m.id] = true end end end
    end -- gcsave8
    -- shadow rows from the members (the heart gauge lives in the save's table in XD)
    r.shadow = {}
    local function row(pm) if type(pm) == "table" and pm.shadow then r.shadow[pm.shadow] = { heart = pm.purified and 0 or pm.heart, purified = pm.purified and true or false, snagged = true } end end
    for _, pm in pairs(partyIn) do row(pm) end
    for _, b in pairs(boxesIn) do for _, pm in pairs(b) do row(pm) end end
    -- gcsave11: Shadow POKeMON met but not snagged: seen (battled / missed) = state 2, else spotted = state 1 (GcSave)
    for id, rec in pairs(type(st.snags) == "table" and st.snags or {}) do
      if type(id) == "number" and id >= 1 and id <= 127 and type(rec) == "table" and not rec.snagged and not r.shadow[id] then
        r.shadow[id] = { snagged = false, seenState = rec.seen and 2 or 1 }
      end
    end -- gcsave11
    -- gcsave9: "Snagged from" = the record's trainer name (+0x28, GcSave): the name a card brought in (snags[id].from), else
    -- the snagging battle's foe trainer (snags[id].battle -> ctx.snagFrom, the disc's deck + common text)
    for id, sr in pairs(r.shadow) do
      local rec = type(st.snags) == "table" and st.snags[id] or nil
      local from = type(rec) == "table" and rec.from or nil
      if from == nil and type(rec) == "table" and ctx.snagFrom then local okF, nm = pcall(ctx.snagFrom, rec, id); if okF then from = nm end end
      if type(from) == "string" and from ~= "" then sr.from = from end
      -- gcsave10: "Spotted:" = the room the port recorded at the snag battle (snags[id].room) -> its room id (+0x16)
      local spotArch = type(rec) == "table" and rec.room or nil
      local byArch = ctx.rooms and ctx.rooms.byArchive
      if type(spotArch) == "string" and byArch and byArch[spotArch] then sr.spotRoom = byArch[spotArch] end -- gcsave10
    end -- gcsave9
    -- gcsave3: story flags / values (written only with ctx.story) + the room (only with ctx.rooms)
    if ctx.story then r.flags, r.vals = st.flags or {}, st.vals or {} end
    if type(st.snag) == "number" then r.snagPort = st.snag end -- xdmich1: XdState.snag (43.65) -> +0x959 (GcSave.patch)
    -- gcsave4: world-map unlocks - the port keeps a place opened by a scene as 1 and counts it travelled once its area
    -- was entered (Xd23Map valFn, XdState.visited); the game wants 2 (travelled) there, else its marker is "?".
    -- ctx.unlocks = { [unlock value id] = area prefix } (the disc's destination rows, xd_r23 dests + the room index)
    if ctx.story and type(ctx.unlocks) == "table" then -- gcsave4
      local vals, visited = {}, type(st.visited) == "table" and st.visited or {}
      for id, v in pairs(r.vals) do vals[id] = v end
      for v, area in pairs(ctx.unlocks) do
        local x = vals[v]
        if x == nil then x = r.flags[v] and 1 or 0 end
        if x == 1 and visited[area] then vals[v] = 2; r.travelled = (r.travelled or 0) + 1 end
      end
      r.vals = vals
    end -- gcsave4
    -- gcsave5: id 990 = SAVING ALLOWED. start.dol 0x80037FFC (the pause menu's SAVE) shows "It doesn't appear possible
    -- to save now..." (msg 15337) unless 990 is set; 0x800087C4 (every story-progress write) sets it back to 1. The port
    -- never models it, so every exported card had it 0 and could not be saved in the game (Dolphin, any room). A port
    -- save is a field save the player could make, so the export writes it set (an explicit false from the port stays).
    if ctx.story and r.flags[M.SAVE_OK] == nil and r.vals[M.SAVE_OK] == nil then -- gcsave5
      local fl = {}; for id, v in pairs(r.flags) do fl[id] = v end
      fl[M.SAVE_OK] = true; r.flags = fl
    end -- gcsave5
    if ctx.story and type(st.spots20) == "table" then -- gcsave8: POKe SPOTS -> their game values
      local fl, vl = {}, {}
      for id, v in pairs(r.flags) do fl[id] = v end
      for id, v in pairs(r.vals) do vl[id] = v end
      M.spotsToStory(st, fl, vl); r.flags, r.vals = fl, vl
    end -- gcsave8
    local rooms = ctx.rooms
    local here = type(st.at) == "table" and st.at.room
    if rooms and here and rooms.byArchive[here] then
      r.room = rooms.byArchive[here]
      r.areaRoom = require("src.save_convert.GcStory").areaRoom(rooms, here)
      if tonumber(st.at.x) and tonumber(st.at.z) then r.spot = { x = st.at.x, y = tonumber(st.at.y) or 0, z = st.at.z, f = tonumber(st.at.f) } end -- xdnpc1: CONTINUE's spot (GcSave.patch -> sub-block 1 +0x93C); gcsave5: + facing (+0x93A)
    end
  else
    local f = docs.field or {}
    r.money, r.coupons, r.playSeconds = f.money, f.coupons, card.seconds
    partyIn = f.party or {}
    boxesIn = {}
    for b = 1, 3 do boxesIn[b] = ((docs.pc or {}).boxes or {})[b] or {} end
    for id, n in pairs(f.bag or {}) do r.items[id] = n end
    local pcDoc = type(docs.pcitems) == "table" and docs.pcitems.items or nil -- gcsave8: FieldShop17's file first
    if type(pcDoc) == "table" then r.pcItems = itemsCopy(pcDoc) elseif type(f.pcItems) == "table" then r.pcItems = itemsCopy(f.pcItems) end
    if type(docs.mail) == "table" and type(docs.mail.list) == "table" then -- gcsave8: Mail27's list
      r.mail = { list = {}, read = {} }
      local un = type(docs.mail.unread) == "table" and docs.mail.unread or {}
      for _, id in ipairs(docs.mail.list) do if type(id) == "number" then r.mail.list[#r.mail.list + 1] = id; if not un[id] then r.mail.read[id] = true end end end
    end -- gcsave8
    -- gcsave3: Colosseum story flags (one store) + the room
    if ctx.story then r.flags, r.vals = {}, f.flags or {} end
    local rooms = ctx.rooms
    local pl = docs.place
    local here = (type(pl) == "table" and type(pl.at) == "table" and pl.at.room) or f.room -- CONTINUE's room first
    if rooms and type(here) == "string" and rooms.byArchive[here] then
      r.room = rooms.byArchive[here]
      r.areaRoom = require("src.save_convert.GcStory").areaRoom(rooms, here)
    end
  end
  if type(docs.options) == "table" and docs.options.vibration ~= nil then r.rumble = docs.options.vibration and true or false end -- gcsave7: VIBRATION -> the save's RUMBLE
  for i = 1, 6 do local rm = conv(partyIn[i]); if rm then r.party[#r.party + 1] = rm end end
  for b, mons in ipairs(boxesIn) do
    r.boxes[b] = { mons = {} }
    for i = 1, 30 do r.boxes[b].mons[i] = conv(mons[i]) end
  end
  return r
end

-- ---- whole flows (file bytes in, file bytes out) --------------------------------------------------------
-- choices from a picked file (a card may hold several saves); wantGame filters
function M.choices(bytes, wantGame)
  local list, why = GcSave.read(bytes)
  if not list then return nil, why end
  local out = {}
  for _, c in ipairs(list) do if not wantGame or c.game == wantGame then out[#out + 1] = c end end
  if #out == 0 then return nil, ("no %s save in this file"):format(wantGame == "xd" and "POKEMON XD" or "POKEMON COLOSSEUM") end
  return out
end

-- import one choice into the port's documents and keep the save as the export base.
-- Returns summary or nil, why.
function M.import(choice, fs, prefix, opts)
  opts = opts or {}
  local bad = GcSave.regionProblem(choice, choice.game)
  if bad then return nil, bad end
  local r, why = GcSave.parse(choice.data, choice.game, { story = opts.story }) -- gcsave3: XD story rows (GcStory.layout)
  if not r then return nil, why end
  fs, prefix = fsOf(fs), prefix or ""
  local docs, raw = M.loadDocs(choice.game, fs, prefix)
  local sum = M.importRecord(r, docs, opts)
  M._ctx = nil
  sum.wrote = M.saveDocs(choice.game, docs, raw, fs, prefix)
  pcall(fs.write, prefix .. M.FILES[choice.game].base, Card.buildGci(choice.entry, choice.data))
  sum.trainer, sum.region = r.trainer, r.region
  return sum
end

-- the export base: an explicit .gci / card choice, else the kept gc_base.gci
function M.baseFor(game, fs, prefix, baseBytes)
  fs, prefix = fsOf(fs), prefix or ""
  local bytes = baseBytes
  if not bytes then local ok, s = pcall(fs.read, prefix .. M.FILES[game].base); bytes = ok and s or nil end
  if not bytes then
    return nil, "no base save: import a save from Dolphin first, or pick a save of this game to write over (a new game saved once in Dolphin is enough)"
  end
  local list, why = M.choices(bytes, game)
  if not list then return nil, why end
  return list[1]
end

-- export: returns gciBytes, fileName, skipped (members a real save can't hold) or nil, why
function M.export(game, fs, prefix, opts)
  opts = opts or {}
  local base, why = opts.base or nil, nil
  if not base then base, why = M.baseFor(game, fs, prefix, opts.baseBytes) end
  if not base then return nil, why end
  local bad = GcSave.regionProblem(base, game)
  if bad then return nil, bad end
  local docs = M.loadDocs(game, fs, prefix)
  local r = M.exportRecord(game, docs, opts)
  local data, err = GcSave.patch(base.data, r, { stats = opts.stats, story = opts.story }) -- gcsave3
  if not data then return nil, err end
  local gci, fname = GcSave.toGci(base.entry, data, opts.now)
  return gci, fname, r.skipped, data, base
end

return M
