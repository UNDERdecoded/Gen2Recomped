-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SNAG LIST'S DETAIL PAGE (story r95): A on a Snag List row opens the game's page for that Shadow POKeMON
-- (Dolphin references: scratch colosseum/r90 dol90 shots snag93d = MAKUHITA snagged, snag95b = BAYLEEF met).
--
-- FROM CODE (start.dol): the page is windows 0x33 (the frame: the portrait's four corner sprites 355, the panels
-- 357 - 362, the name plate 349) and 0x34 (labels TRAINER / STATS = messages 340 / 342; callback elements). The
-- element callbacks, by element id:
--   3480 (the portrait box, 0x8003AFDC): the POKeMON's model, only when the +0x16 flag (met in battle) is set.
--   789 (0x8003AFDC's other branch): the STATS line - +0x16 clear: 14056 "Not snagged yet"; +0x14 (purified)
--        set: 14055 "Purified"; else 14054 "Heart closed" - and the ball beside the name plate: snagged and not
--        purified = sprite 0x161 (353), purified = sprite 0x160 (352), not snagged = none.
--   791 (0x8003B2D8): the trainer - the message row's state byte 0 = 0x371F "?????", else class + name.
--   793 (0x8003B478): the gender of the personality kept in the save's Shadow record (+8): 0x0D67 / 0x0D68.
--   794 (0x8003B6D0): the species name.
--   795 (0x8003AEF0): the message 0x801EE544 picks (the Shadow row's +0x1E run of the message table:
--        Shadow22Import r95) with variable 0x31 = the place name of the FLOOR kept in the save's Shadow record
--        (+0xC; 0x8011396C -> the floor table's +0x24 = colosseum_floor21's `place`); no floor = 6355 PHENAC CITY.
-- THE SAVE'S SHADOW RECORD (12 bytes by Shadow id, save section 0xF): 0x801EE958 (met in a battle) and 0x801EEB34
-- (snagged) store the current floor (value 0x4A) at +0xC; the met one also the personality at +8. The port keeps
-- { room = the field room's archive, g = gender } per id in the shop state (`st.snag95`, saved with field_state).
-- RECONSTRUCTED: the portrait's purple cloud + sparkles (the game plays an effect there: not decoded), the text
-- positions (measured on the Dolphin frames), the ball's size; an old save with no record gets the game's own
-- no-floor answer (PHENAC CITY) and the member's / species' gender.

local M = {}
M.ON = true
M.FRAME, M.TEXT = 0x33, 0x34
M.EL = { portrait = 3480, stats = 789, trainer = 791, gender = 793, name = 794, msg = 795 }
M.MSG = { snagged = 6350, failed = 6351, none = 6353, noFloor = 6355, closed = 14054, purified = 14055, notYet = 14056,
  male = 3431, female = 3432, unknown = 14111 }
-- measured on Dolphin snag93d / snag95b (960 x 720 -> 640 x 480)
M.POS = { ball = { 529, 108, 29, 29 }, tname = 465, msgX = 117, msgY = 326, msgStep = 32, portrait = { 66, 110, 196, 170 } }
M.BALL_RECT = { 231, 187, 22, 22 } -- the purple ball's ink in sprite 353 (SnagList1.GAME.ballRect)
M.MALE, M.FEMALE = { 0.25, 0.55, 1, 1 }, { 1, 0.35, 0.35, 1 }
M.stats = { opened = 0, drawn = 0, recorded = 0 }

local function flagsOf(f) return f and ((f.scripts and f.scripts.flags) or f.flags) or nil end
local function shopSt(f) local s = f and f.scripts and f.scripts.shop; return s and s.st end

-- ---- the save's Shadow record ------------------------------------------------------------------------------
function M.record(f, sid)
  local st = shopSt(f)
  local t = st and st.snag95
  return t and t[sid] or nil
end

-- r96: the save's met counter (section 0xF +0): one past the highest order kept (the game's counter only grows)
function M.nextOrder(st)
  local n = 0
  for _, r in pairs(st and type(st.snag95) == "table" and st.snag95 or {}) do
    if type(r) == "table" and type(r.order) == "number" and r.order >= n then n = r.order + 1 end
  end
  return n
end

-- keep = the met call: the game reuses the personality kept at the first meeting (0x801EE8F4 -> 0x801EE750), so the
-- gender stays; the snag (keep false) stores the snagged POKeMON's own
function M.remember(f, sid, gender, keep)
  local st = shopSt(f)
  if not (st and sid and f and f.rec and f.rec.archive) then return false end
  st.snag95 = st.snag95 or {}
  local r = st.snag95[sid] or {}
  r.room = f.rec.archive
  if (gender == 0 or gender == 1) and not (keep and r.g ~= nil) then r.g = gender end
  if keep and r.order == nil then r.order = M.nextOrder(st) end -- r96: the met order (0x801EE958 +0x4A4: first meeting only)
  st.snag95[sid] = r
  M.stats.recorded = M.stats.recorded + 1
  return true
end

-- the place name (message id) of a room archive: colosseum_floor21's `place` (the floor table's +0x24)
function M.placeOf(f, archive)
  if not (f and f.cache and archive) then return nil end
  if f._floor95 == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_floor21.lua")
    local map = {}
    if ok and type(d) == "table" then for _, r in pairs(d.floors or {}) do if type(r) == "table" and r.archive and r.place then map[r.archive] = r.place end end end
    f._floor95 = map
  end
  return f._floor95[archive]
end

-- pure: the message row 0x801EE544 keeps. rows = { { v, state, flag, msg } }, get(flag) -> value. Returns msg, state.
function M.pick(rows, get)
  local msg, state = nil, 0
  for _, r in ipairs(rows or {}) do
    if r[3] == 0 or get(r[3]) == r[1] then msg, state = r[4], r[2] end
  end
  return msg, state
end

-- pure: the page's facts for one Shadow id. row = colosseum_shadow22 flags row, get(flag) -> value,
-- listState = SnagList1's row state, rec = the save record. Returns a table.
function M.facts(row, get, listState, rec)
  row = row or {}
  local function on(id) return id and id > 0 and (get(id) or 0) ~= 0 end
  local snag = listState == "snagged" or listState == "purified" or on(row.snag)
  local met = snag or on(row.gate) or on(row.met)
  local pur = listState == "purified" or on(row.pur)
  local msg, state
  if row.msgs and #row.msgs > 0 then msg, state = M.pick(row.msgs, get) end
  if not msg then -- a cache imported before r95: the three lines the table gives every row
    msg = snag and M.MSG.snagged or (met and M.MSG.failed or M.MSG.none)
    state = met and 2 or 0
  end
  -- every run ends with its snag flag's row (6350): a POKeMON the list holds as snagged without the flag (an old
  -- save's party / PC member) reads the same
  if snag then msg = M.MSG.snagged; if state == 0 then state = 2 end end
  return { snag = snag, met = met, pur = pur, msg = msg, state = state,
    heart = not met and M.MSG.notYet or (pur and M.MSG.purified or M.MSG.closed),
    ball = snag and (pur and "purified" or "snagged") or nil, room = rec and rec.room, g = rec and rec.g }
end

-- a raw message with its line breaks (\1\0) kept and variable 0x31 filled
function M.lines(raw, place)
  if type(raw) ~= "string" then return {} end
  local s = raw:gsub("\1%z", "\n"):gsub("\0011", function() return place or "" end):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
  local out = {}
  for l in (s .. "\n"):gmatch("(.-)\n") do if l ~= "" then out[#out + 1] = l end end
  return out
end

-- ---- keys / draw ---------------------------------------------------------------------------------------------
function M.open(u, entry)
  if not (u and entry) then return false end
  u.snag1.detail = { id = entry.id, species = entry.species, state = entry.state, t0 = love and love.timer and love.timer.getTime() or 0 }
  M.stats.opened = M.stats.opened + 1
  return true
end

-- the detail page's keys: B (and A, as the game's page has no other action here) back to the list
function M.key(u, key, AK, BK)
  local s = u.snag1
  if not (s and s.detail) then return false end
  if BK[key] then s.detail = nil end
  return true
end

local function gender(f, d, entry, facts, member)
  local g = facts.g
  if g == nil and member then g = member.gender end
  if g == nil then
    if f._ratio95 == nil then
      local ok, m = pcall(function() local R41 = require("src.colosseum.Round41Import"); return R41.genderMap(R41.load(f.cache)) end)
      f._ratio95 = ok and m or false
    end
    local ratio = f._ratio95 and f._ratio95[entry.species]
    if ratio == 0 then g = 0 elseif ratio == 0xFE then g = 1 end -- (one-gender species; else unknown: not drawn)
  end
  return g
end

local function memberOf(st, sid)
  local SL = require("src.colosseum.field.SnagList1")
  for _, m in ipairs(SL.members(st)) do if m.shadow == sid or m.purified == sid then return m end end
  return nil
end

-- the portrait's purple cloud and sparkles (RECONSTRUCTED look of the game's effect)
-- Dolphin snag93d: a very dark violet haze close round the body (about (15..30, 5..12, 20..50)), black beyond, small
-- violet / white sparkles over the box
local blob
local function blobImage()
  if blob then return blob end
  local n = 64
  local id = love.image.newImageData(n, n)
  for y = 0, n - 1 do for x = 0, n - 1 do
    local dx, dy = (x + 0.5) / n * 2 - 1, (y + 0.5) / n * 2 - 1
    local k = math.max(0, 1 - math.sqrt(dx * dx + dy * dy))
    id:setPixel(x, y, 1, 1, 1, k * k)
  end end
  blob = love.graphics.newImage(id)
  blob:setFilter("linear", "linear")
  return blob
end

-- r96: Dolphin snag96a (BAYLEEF, frames 378..470): the haze builds up over ~0.6 s after the page opens, then stays: dark
-- violet smoke rising round the whole body (purple pixels over the box: 17 % of it, p10 (10, 4, 14), p50 (18, 6, 27),
-- p90 (36, 19, 39)) with no bright core, and a few tiny orange / violet sparkles. r95's look (12 blobs close round the
-- centre: p90 (70, 27, 106), a bright core, 10 % cover) is kept as M.aura95. RECONSTRUCTED: the game's effect is
-- not decoded; puffs drift up and recycle.
M.HAZE = { n = 64, rx = 0.30, ry = 0.34, rise = 8, life = 3.2, size = { 30, 54 }, col = { 0.062, 0.03, 0.078 }, build = 0.6, sparks = 22 } -- (s96a: 46 puffs, col 0.045 / 0.016 / 0.07 read p90 (17, 6, 28): too faint)
M.HAZE_ON = true
function M.aura(box, t, age)
  if not M.HAZE_ON then return M.aura95(box, t) end
  local g = love.graphics
  local H = M.HAZE
  local cx, cy = box[1] + box[3] / 2, box[2] + box[4] / 2
  local img = blobImage()
  local iw = img:getWidth()
  local k0 = math.min(1, math.max(0, (age or 99) / H.build))
  g.setBlendMode("add")
  for k = 1, H.n do
    -- a puff: a fixed spot in the ellipse (golden angle), rising for `life` s, fading in and out
    local ph = ((k * 0.618034) % 1)
    local u = (t / H.life + ph) % 1
    local ang = k * 2.399963
    local rr = math.sqrt(((k * 0.37) % 1))
    local x = cx + math.cos(ang) * rr * box[3] * H.rx
    local y = cy + math.sin(ang) * rr * box[4] * H.ry - u * H.rise * H.life + H.rise * H.life * 0.35
    local fade = math.sin(u * math.pi)
    local sz = (H.size[1] + (k * 17) % (H.size[2] - H.size[1])) / iw
    local c = H.col
    local w = fade * k0
    g.setColor(c[1] * w, c[2] * w, c[3] * w, 1)
    g.draw(img, x, y, 0, sz, sz * 1.15, iw / 2, iw / 2)
  end
  for k = 1, H.sparks do
    local px = cx + (((k * 73) % 97) / 97 - 0.5) * box[3] * 0.8
    local py = cy + (((k * 41) % 89) / 89 - 0.5) * box[4] * 0.85
    local tw = math.max(0, math.sin(t * (1.1 + (k % 5) * 0.35) + k * 1.7))
    local warm = k % 3 == 0
    g.setColor((warm and 0.75 or 0.5) * tw * k0, (warm and 0.4 or 0.25) * tw * k0, (warm and 0.2 or 0.75) * tw * k0, 1)
    g.rectangle("fill", px, py, 1.3, 1.3)
  end
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
end

function M.aura95(box, t)
  local g = love.graphics
  local cx, cy = box[1] + box[3] / 2, box[2] + box[4] / 2 + 4
  local img = blobImage()
  local iw = img:getWidth()
  g.setBlendMode("add")
  for k = 1, 12 do
    local a = k * 2.399 + t * 0.25
    local r = 10 + (k * 7) % 26
    local x, y = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.9
    local sz = (70 + (k * 13) % 40) / iw
    g.setColor(0.1, 0.04, 0.15, 1)
    g.draw(img, x, y, 0, sz, sz, iw / 2, iw / 2)
  end
  for k = 1, 40 do
    local px = box[1] + 6 + ((k * 73) % 97) / 97 * (box[3] - 12)
    local py = box[2] + 6 + ((k * 41) % 89) / 89 * (box[4] - 12)
    local tw = 0.5 + 0.5 * math.sin(t * (1.3 + (k % 5) * 0.4) + k)
    local near = math.abs(px - cx) < 60 and math.abs(py - cy) < 60
    local warm = k % 9 == 0
    g.setColor(warm and 0.8 or 0.55, warm and 0.45 or 0.3, warm and 0.3 or 0.85, (near and 0.8 or 0.45) * tw)
    g.rectangle("fill", px, py, 1.2, 1.2)
  end
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
end

-- the Shadow POKeMON's colour on the page (measured: Dolphin's body / hands vs the plain model: about x0.8 red,
-- x0.6 green, blue kept + a little): RECONSTRUCTED as a multiply + an added blue pass
M.TINT, M.TINT_ADD = { 0.8, 0.6, 1.0 }, { 0, 0, 0.15 }
M.MODEL_SCALE = 1.2 -- the model's box over the portrait (Dolphin's MAKUHITA ~93 units tall, the summary framing ~75)

function M.draw(bag, W, ui, u, a)
  local s = u.snag1
  local entry = s and s.detail
  if not entry then return false end
  local f = bag.f
  local SL = require("src.colosseum.field.SnagList1")
  local Memo2 = require("src.colosseum.field.Memo2")
  local fl = flagsOf(f)
  local get = function(id) return fl and fl.get and fl:get(id) or 0 end
  local row = SL.shadowFlags(f)[entry.id]
  local st = shopSt(f)
  local facts = M.facts(row, get, entry.state, M.record(f, entry.id))
  local member = memberOf(st, entry.id)
  local d = Memo2.data(f)
  local white = { 1, 1, 1, a }
  local P = M.POS
  local t = love.timer.getTime()
  -- the portrait (element 3480's callback): drawn when the Shadow POKeMON was met in battle
  local function portrait()
    if not facts.met then return end
    if s.noPortrait then return end -- r98: the open fade's first frames (SnagList1.PORTRAIT_IN; Dolphin snag96a f375..f377)
    local box = P.portrait
    if not facts.pur then M.aura(box, t, t - (entry.t0 or 0)) end -- r96: age = time since the page opened (the haze builds up)
    pcall(function()
      local S17 = require("src.colosseum.field.FieldSummary17")
      local vst = S17.view(bag, { species = entry.species, pid = member and member.pid or 0 })
      if vst and vst.model and vst.cam then
        local sc = math.min(S17.MAX_SCALE, ui.s or 1)
        local k = M.MODEL_SCALE
        local bw, bh = box[3] * k, box[4] * k
        local cv = S17.render(vst, math.floor(bw * sc), math.floor(bh * sc))
        if cv then
          local g = love.graphics
          local x, y = box[1] + (box[3] - bw) / 2, box[2] + (box[4] - bh) / 2
          local T, TA = facts.pur and { 1, 1, 1 } or M.TINT, not facts.pur and M.TINT_ADD
          local pa = 1 -- r97: the portrait stays up with its frame while the text fades (Dolphin snag96a f486; SnagList1.fadeSplit)
          g.setColor(T[1], T[2], T[3], pa); g.draw(cv, x, y, 0, bw / cv:getWidth(), bh / cv:getHeight())
          if TA then g.setBlendMode("add"); g.setColor(TA[1], TA[2], TA[3], pa); g.draw(cv, x, y, 0, bw / cv:getWidth(), bh / cv:getHeight()); g.setBlendMode("alpha") end
        end
      end
    end)
    love.graphics.setColor(1, 1, 1, 1)
  end
  local labels = function(el) if el.e.m and el.e.m > 0 then return W:label(el.e.m, ui, 1), white, 1, "left" end end
  W:drawWindow(ui, M.FRAME, { label = function(el)
    if el.i == M.EL.portrait then portrait() end
    return labels(el)
  end })
  W:drawWindow(ui, M.TEXT, { label = function(el)
    local i = el.i
    if i == M.EL.name then return d and Memo2.name(d, entry.species) or ("#" .. entry.species), white, 1, "left" end
    if i == M.EL.stats then return W:label(facts.heart, ui, 1), white, 1, "left" end
    if i == M.EL.gender then
      local g = gender(f, d, entry, facts, member)
      if g == 0 then return W:label(M.MSG.male, ui, 1), { M.MALE[1], M.MALE[2], M.MALE[3], a }, 1, "left" end
      if g == 1 then return W:label(M.MSG.female, ui, 1), { M.FEMALE[1], M.FEMALE[2], M.FEMALE[3], a }, 1, "left" end
      return nil
    end
    if i == M.EL.trainer then
      local e = el.e
      local fz = SL.GAME.font
      local ty = e.y + (e.h - ui:lineHeight(fz)) / 2
      if facts.state == 0 then ui:text(fz, W:label(M.MSG.unknown, ui, fz) or "?????", e.x, ty, { color = white }); return nil end
      local tr = SL.trainerOf(f, entry.id)
      if tr then
        if tr.cls then ui:text(fz, tr.cls, e.x, ty, { color = white }) end
        if tr.name then ui:text(fz, tr.name, tr.cls and P.tname or e.x, ty, { color = white }) end
      end
      return nil
    end
    if i == M.EL.msg then
      local pm = facts.room and M.placeOf(f, facts.room)
      local place = W:label(pm or M.MSG.noFloor, ui, 1) or ""
      for k, line in ipairs(M.lines(W:text(facts.msg), place)) do
        ui:text(1, line, P.msgX, P.msgY + (k - 1) * P.msgStep, { color = white })
      end
      return nil
    end
    return labels(el)
  end })
  -- the ball beside the name plate (snagged: sprite 353's purple ball; purified: sprite 352)
  if facts.ball then
    local b = P.ball
    love.graphics.setColor(1, 1, 1, a)
    if facts.ball == "snagged" then
      local tex = W:sprite(SL.GAME.ballSprite)
      local r = M.BALL_RECT
      if tex then ui:drawRect(tex, r[1], r[2], r[3], r[4], b[1], b[2], b[3], b[4]) end
    else
      local tex, sp = W:sprite(352)
      if tex and sp then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, b[1], b[2], b[3], b[4]) end
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  M.stats.drawn = M.stats.drawn + 1
  return true
end

-- ---- the record: met in a battle (the foes' Shadow POKeMON), snagged ------------------------------------------
function M.install()
  if M.installed then return end
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okA and BA and BA.update and okB and B19 and B19.snagged) then return end
  M.installed = true
  local oUp = BA.update
  BA.update = function(self, dt, ...)
    local r = oUp(self, dt, ...)
    if M.ON and not self._snag95met and self.f and not self.f.battleMode5 and self.b then
      self._snag95met = true
      pcall(function()
        local SL = require("src.colosseum.field.SnagList1")
        local flags = SL.shadowFlags(self.f)
        local fl = flagsOf(self.f)
        for _, mon in ipairs(self.b.sides[2] and self.b.sides[2].party or {}) do
          local row = mon.shadowId and flags[mon.shadowId]
          if row then
            -- 0x801EE958: the +0x16 flag (met in battle) and the floor / personality record
            if row.gate and row.gate > 0 and fl and fl.set and not fl:test(row.gate) then fl:set(row.gate, 1) end
            M.remember(self.f, mon.shadowId, mon.gender, true)
          end
        end
      end)
    end
    return r
  end
  local oSnag = B19.snagged
  B19.snagged = function(self, m, item, ...)
    local r = oSnag(self, m, item, ...)
    if M.ON and m and m.shadowId and self.f then pcall(M.remember, self.f, m.shadowId, m.gender) end -- 0x801EEB34: the floor snagged in
    return r
  end
end

return M
