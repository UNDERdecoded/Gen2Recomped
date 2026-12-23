-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 20 (STORY): THE PURIFY CHAMBER (38.39) - a functional screen.
--
-- READ: 38.39 (0x801C10D4) asks for floor 0x3A6 (0x80125BC4 -> 0x80125D58): floor 934 of the floor
-- table, area 14, no room records - the chamber is a module of its own (relivehall_menu.fsys:
-- the hologram cursor model relive_csr + its camera, uv_rlv_* pictures, the message table
-- 53519.. "SET", "TEMPO", "PURIFY", "FLOW", "PC/PARTY POKeMON", "PLACE", "There is another
-- POKeMON that is ready to open its heart!"). The script (M5_labo_1F ev_relive) opens it with
-- 38.39 and goes on when it is left (its global 3: 1 -> 2 -> after_relivedance -> story 370).
--
-- RECONSTRUCTED (the module's code is not read): the screen (nine SETS in a row, the chosen
-- SET's Shadow POKeMON in the middle and up to four POKeMON round it, the menu PC/PARTY
-- POKeMON / MOVE / PURIFY / Cancel with the disc's words), the party as the only source
-- (no PC boxes yet), and the rule: the TEMPO of a SET = the links round its ring (each
-- POKeMON's first type against the next one's: super effective 2, neutral 1, else 0), every
-- field step lowers each SET's Shadow POKeMON's heart by its TEMPO; a heart at 0 shows
-- PURIFY, which purifies it (Xd8Field.purify: state 4, the record) and puts it in the party.
-- No love.* in the pure parts.

local C = {}
C.__index = C
C.TEXT = "data/generated/xd_text/relivehall_menu.lua"
C.SETS, C.RING = 9, 4
C.FLOOR = 0x3A6
C.MSG = { rotate = 53522, toPc = 53598, set = 53532, tempo = 53534, purify = 53535, flow = 53536, pc = 53539, cancel = 53538, move = 53526, holding = 53531,
  ready = 53553 }
C.stats = { opened = 0, placed = 0, purified = 0, steps = 0 }

-- ---- the store (pure) --------------------------------------------------------------------------------
function C.store(st)
  st.chamber20 = st.chamber20 or { sets = {} }
  local ch = st.chamber20
  for i = 1, C.SETS do ch.sets[i] = ch.sets[i] or { normals = {} }; ch.sets[i].normals = ch.sets[i].normals or {} end
  return ch
end

local function isShadow(m) return m and m.shadow and not m.purified end

-- place a party member on SET k: a Shadow POKeMON in the middle (one), the others round it (four)
function C.place(st, k, i)
  local ch = C.store(st)
  local set = ch.sets[k]
  local m = st.party and st.party[i]
  if not (set and m) then return false, "none" end
  if #st.party <= 1 then return false, "last" end
  if isShadow(m) then
    if set.shadow then return false, "full" end
    set.shadow = m
  else
    if #set.normals >= C.RING then return false, "full" end
    set.normals[#set.normals + 1] = m
  end
  table.remove(st.party, i)
  st.dirty = true
  C.stats.placed = C.stats.placed + 1
  return true
end

-- take SET k's last placed POKeMON back to the party (the ring first, then the middle)
function C.take(st, k)
  local ch = C.store(st)
  local set = ch.sets[k]
  if not set or #(st.party or {}) >= 6 then return false end
  local m = table.remove(set.normals)
  if not m then m, set.shadow = set.shadow, nil end
  if not m then return false end
  st.party[#st.party + 1] = m
  st.dirty = true
  return true
end

-- xd20 (r26 story): THE CHAMBER'S STEP RULE FROM CODE (start.dol 0x8028D11C -> 0x8028D8B8 per set, 0x8028DDBC the tempo):
--   * every field step adds to each set's Shadow POKeMON's own step count (0x8014C010 / 0x8014C04C); when the count reaches
--     common_rel's chamber row's +0x02 (r13 - 0x75AC: 160 on the USA disc) the heart goes down by the set's TEMPO
--     (0x8013EF0C, never below 0) and the count by 160; the sets are walked in order and once one Shadow POKeMON's heart
--     is open (0x8014AE34) the later sets wait for the next step; species 249 (the last one's) never goes down there.
--   * TEMPO (0x8028DDBC): by the count n of POKeMON round the Shadow one (1..4), BASE[n] (0x8041A7B0: 0 5 14 27 48) plus,
--     round the ring (each with the next, the last with the first), a super-effective link (one of a's types against one
--     of b's, 0x80145CB0) SE[n] (0x8041A7C4: 0 6 6 6 12) or a neutral one NEUTRAL[n] (0x8041A7D8: 0 2 2 2 4); a set whose
--     FLOW is on adds FLOW[k] (0x8041A7EC: 0 0 1 5 10 ..) - RECONSTRUCTED: the flow (0x8028E1E8 / 0x8028D1AC: the sets'
--     alignment) is left out, and "super effective / neutral" is the best of the 2 x 2 type pairs (the loop's exact
--     choice between them is not read).
-- (The round-20 rule - every step, the heart down by 0..8 - purified about 50 x faster than the disc.)
C.STEPS_PER_DROP = 160
C.BASE = { [0] = 0, 5, 14, 27, 48 }
C.SE = { [0] = 0, 6, 6, 6, 12 }
C.NEUTRAL = { [0] = 0, 2, 2, 2, 4 }

-- -- xd27s: THE REST OF 0x8028DDBC (read in round 27):
--   * a LINK's level = the best over the 2 x 2 type pairs of the effectiveness code (0x80117A2C) found in the 4-entry
--     table r13 - 0x7788 = { x0, x0.5, x1, x2 } at index k -> level max(k - 1, 0): x0 / x0.5 -> 0, x1 -> 1, x2 -> 2;
--     a pair of type 0 with type 0 counts 2. Level 1 adds NEUTRAL[n], level 2 SE[n] (0x8041A7D8 / 0x8041A7C4).
--   * the sum S (BASE[n] + the links) is then MULTIPLIED by the Shadow POKeMON's FACING link: the set's byte +0x3D4 names
--     the POKeMON it faces (ROTATE), the level of the Shadow POKeMON against it picks { 1.0, 1.5, 2.0 } (0x802FAD00); no
--     POKeMON faced -> 0. TEMPO = floor(S x that).
--   * FLOW (0x8028E1E8): on when no type repeats among the set's POKeMON and the Shadow one (0x8028DA0C) and TEMPO is 192
--     (the BEST CIRCLE: 48 + 4 x 12, x 2.0); a flowing set adds FLOW[k] (0x8041A7EC: 0 0 1 5 10 15 25 35 50 100) -
--     RECONSTRUCTED: k = the number of flowing sets (0x8028D1AC's count is not read further).
C.MULT = { [0] = 1.0, 1.5, 2.0 }
C.BEST = 192
C.FLOW = { [0] = 0, 0, 1, 5, 10, 15, 25, 35, 50, 100 }

-- (pure) a link's level from eff's value (a level 0 / 1 / 2, or a type multiplier: the same cut)
function C.level(v) if not v then return 1 end; if v >= 2 then return 2 elseif v >= 1 then return 1 end; return 0 end

-- the TEMPO of a set (eff(a, b) -> the link's level or best multiplier; set.face = the POKeMON the Shadow one faces)
function C.tempo(set, eff)
  if not (set and set.shadow) then return 0 end
  local n = math.min(#set.normals, 4)
  if n == 0 then return 0 end
  local s = C.BASE[n]
  for i = 1, n do
    local l = C.level(eff(set.normals[i], set.normals[i % n + 1]))
    if l == 2 then s = s + C.SE[n] elseif l == 1 then s = s + C.NEUTRAL[n] end
  end
  if s == 0 then return 0 end
  local faced = set.normals[math.min(set.face or 1, n)]
  if not faced then return 0 end
  return math.floor(s * C.MULT[C.level(eff(set.shadow, faced))])
end

-- (pure) does the set flow? no type repeats (types(m) -> { t1, t2 }) and the BEST CIRCLE's TEMPO
function C.flows(set, eff, types)
  if not (set and set.shadow and types) then return false end
  if C.tempo(set, eff) ~= C.BEST then return false end
  local seen = {}
  local list = { set.shadow }
  for _, m in ipairs(set.normals) do list[#list + 1] = m end
  for _, m in ipairs(list) do
    local t = types(m) or {}
    local last
    for i = 1, 2 do
      local x = t[i]
      if x ~= nil and not (i == 2 and x == last) then
        if seen[x] then return false end
        seen[x] = true
      end
      last = x
    end
  end
  return true
end

-- ROTATE: the Shadow POKeMON faces the next POKeMON of the set
function C.rotate(st, k)
  local set = C.store(st).sets[k]
  local n = set and #set.normals or 0
  if n == 0 then return false end
  set.face = (set.face or 1) % n + 1
  st.dirty = true
  return set.face
end

-- n field steps: each set's Shadow POKeMON counts them; every 160 its heart goes down by the set's tempo
function C.step(st, eff, n)
  local ch = st and st.chamber20
  if not ch then return 0 end
  local moved = 0
  for _ = 1, (n or 1) do
    for _, set in ipairs(ch.sets or {}) do
      local m = set.shadow
      if isShadow(m) and (m.heart or 0) > 0 then
        m.steps20 = (m.steps20 or 0) + 1
        if m.steps20 >= C.STEPS_PER_DROP then
          m.steps20 = m.steps20 - C.STEPS_PER_DROP
          local t = C.tempo(set, eff)
          if t > 0 and C.typesOf then -- xd27s: FLOW
            local k = 0
            for _, s2 in ipairs(ch.sets or {}) do if C.flows(s2, eff, C.typesOf) then k = k + 1 end end
            if C.flows(set, eff, C.typesOf) then t = t + (C.FLOW[math.min(k, 9)] or 0) end
          end
          if t > 0 then m.heart = math.max(0, (m.heart or 0) - t); moved = moved + 1; st.dirty = true end
          if m.heart <= 0 then break end -- 0x8028D11C: the later sets wait for the next step
        end
      end
    end
  end
  C.stats.steps = C.stats.steps + (n or 1)
  return moved
end

-- PURIFY on SET k: the Shadow POKeMON whose heart is 0 (Xd8Field.purify), into the party
function C.purify(st, k)
  local ch = C.store(st)
  local set = ch.sets[k]
  local m = set and set.shadow
  if not (isShadow(m) and (m.heart or 0) <= 0) then return false end
  if #set.normals == 0 then return false, "ring" end -- 53597: at least one regular POKeMON on the SET
  local okP = pcall(require("src.xd.Xd8Field").purify, m, st)
  if not okP then m.purified = true end
  set.shadow = nil
  if #(st.party or {}) < 6 then st.party[#st.party + 1] = m else C.toBox(st, m) end -- xd27s: a full party: the PC (53598)
  st.dirty = true
  C.stats.purified = C.stats.purified + 1
  return true
end

-- the type multiplier from the battle data (XdBattle.data: xd.types[t].eff[t2], species[sp].t)
function C.effFor(f)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  local doc = ok and d and d.xd
  return function(a, b)
    if not (doc and doc.types and doc.species) then return 1 end
    local ta = doc.species[a.species] and doc.species[a.species].t
    local tb = doc.species[b.species] and doc.species[b.species].t
    local row = ta and doc.types[ta[1]]
    if not (row and row.eff and tb) then return 1 end
    local best = 0 -- xd20 (r26 story): the best of a's two types against each of b's (0x8028DDBC's 2 x 2 pairs)
    for _, x in ipairs({ ta[1], ta[2] }) do
      local r = doc.types[x]
      for _, y in ipairs({ tb[1], tb[2] }) do
        if x == 0 and y == 0 then best = math.max(best, 2) -- xd27s: a type-0 pair counts as level 2 (0x8028DDBC)
        elseif r and r.eff and y then best = math.max(best, r.eff[y] or 1) end
      end
    end
    C.typesOf = C.typesOf or function(m) local sp = doc.species[m.species]; return sp and sp.t end -- xd27s: FLOW's types
    return best
  end
end

-- ---- xd27s: THE PC BOXES AS A SOURCE (the game's chamber takes POKeMON from the PC: 53539 "PC/PARTY POKeMON") ------------
-- (pure) the members the chamber can place: the party (but its last member), then every box's
function C.sources(st)
  local out = {}
  for i, m in ipairs(st.party or {}) do out[#out + 1] = { m = m, party = i } end
  for b, box in ipairs(st.boxes or {}) do
    for i = 1, 30 do local m = box.mons and box.mons[i]; if m then out[#out + 1] = { m = m, box = b, slot = i } end end
  end
  return out
end
-- place a source on SET k (the party's last member stays)
function C.placeFrom(st, k, src)
  if not src then return false, "none" end
  if src.party then return C.place(st, k, src.party) end
  local set = C.store(st).sets[k]
  local m = src.m
  if isShadow(m) then
    if set.shadow then return false, "full" end
    set.shadow = m
  else
    if #set.normals >= C.RING then return false, "full" end
    set.normals[#set.normals + 1] = m
  end
  st.boxes[src.box].mons[src.slot] = nil
  st.dirty = true
  C.stats.placed = C.stats.placed + 1
  return true
end
-- a member into the first free box slot (53598)
function C.toBox(st, m)
  st.boxes = st.boxes or {}
  for b = 1, 8 do
    st.boxes[b] = st.boxes[b] or { mons = {} }
    st.boxes[b].mons = st.boxes[b].mons or {}
    for i = 1, 30 do if not st.boxes[b].mons[i] then st.boxes[b].mons[i] = m; return b, i end end
  end
  return nil
end

-- ---- the screen ---------------------------------------------------------------------------------------
function C.new(f, opts)
  local self = setmetatable({ f = f, opts = opts or {}, t = 0, k = 1, sel = 1, phase = "in", fade = 1 }, C)
  local ok, txt = pcall(f.cache.loadLua, f.cache, C.TEXT)
  self.text = ok and type(txt) == "table" and txt or {}
  self.st = require("src.xd.XdState").get()
  C.store(self.st)
  self.eff = C.effFor(f)
  C.stats.opened = C.stats.opened + 1
  if (opts or {}).x36 ~= false then local okX, X = pcall(require, "src.xd.Xd36Chamber"); if okX and X.ON and X.available(f) then local okN, x = pcall(X.new, self); if okN then self.x36 = x end end end -- xd36c: the chamber's own screen (Xd36Chamber)
  return self
end

local function plain(s) return ((s or ""):gsub("\1.", "")) end
function C:msg(id, fallback) local s = self.text[id]; s = s and plain(s) or ""; if s == "" then return fallback or "" end; return s end

function C:items()
  local set = self.st.chamber20.sets[self.k]
  local out = { { key = "pc", label = self:msg(C.MSG.pc, "PC/PARTY") } }
  if set.shadow or #set.normals > 0 then out[#out + 1] = { key = "move", label = self:msg(C.MSG.move, "MOVE") } end
  if set.shadow and #set.normals > 1 then out[#out + 1] = { key = "rotate", label = self:msg(C.MSG.rotate, "ROTATE") } end -- xd27s: ROTATE (53522): the Shadow POKeMON faces the next one
  if set.shadow and (set.shadow.heart or 0) <= 0 and not set.shadow.purified then out[#out + 1] = { key = "purify", label = self:msg(C.MSG.purify, "PURIFY") } end
  out[#out + 1] = { key = "cancel", label = self:msg(C.MSG.cancel, "Cancel") }
  return out
end

function C:update(dt)
  dt = math.min(dt or 0, 0.1)
  if self.x36 then self.x36:update(dt); return end -- xd36c
  if self.cer then self.cer:update(dt); return end -- xd27s
  self.t = self.t + dt
  if self.phase == "in" then self.fade = math.max(0, self.fade - dt / 0.3); if self.fade <= 0 then self.phase = "open" end
  elseif self.phase == "out" then
    self.fade = math.min(1, self.fade + dt / 0.3)
    if self.fade >= 1 and not self.closed then self.closed = true; if self.onClose then self.onClose(self) end end
  end
end

function C:close() if self.phase ~= "out" then self.phase = "out"; pcall(function() require("src.xd.XdState").save(self.st) end) end end

function C:a()
  if self.pick then -- xd27s: the PC / party list (party first, then the PC boxes): place the member
    local src = C.sources(self.st)[self.pick.sel]
    if not src then self.pick = nil; return end
    local ok, why = C.placeFrom(self.st, self.k, src)
    self.note = not ok and (why == "full" and self:msg(C.MSG.holding, "") or nil) or nil
    self.pick = nil
    return
  end
  local it = self:items()[self.sel]
  if not it then return end
  if it.key == "pc" then self.pick = { sel = 1 }
  elseif it.key == "move" then C.take(self.st, self.k)
  elseif it.key == "rotate" then C.rotate(self.st, self.k)
  elseif it.key == "purify" then -- xd27s: the ceremony first (Xd27Ceremony), then the purification
    local set = self.st.chamber20.sets[self.k]
    local okC, cer = pcall(require("src.xd.Xd27Ceremony").new, self.f, set.shadow, function()
      self.cer = nil
      C.purify(self.st, self.k)
      self.sel = math.min(self.sel, #self:items())
    end)
    if okC and cer then self.cer = cer else C.purify(self.st, self.k) end
  else self:close() end
  self.sel = math.min(self.sel, #self:items())
end

function C:keypressed(key)
  if self.x36 then return self.x36:press(key) end -- xd36c
  if self.phase ~= "open" then return true end
  if self.cer then return true end -- xd27s: the ceremony takes no keys
  local n = self.pick and (#C.sources(self.st) + 1) or #self:items()
  local cur = self.pick and self.pick.sel or self.sel
  if key == "up" or key == "w" then cur = (cur - 2) % n + 1
  elseif key == "down" or key == "s" then cur = cur % n + 1
  elseif key == "left" or key == "a" or key == "q" then if not self.pick then self.k = (self.k - 2) % C.SETS + 1; self.sel = 1; cur = 1 end
  elseif key == "right" or key == "d" or key == "e" then if not self.pick then self.k = self.k % C.SETS + 1; self.sel = 1; cur = 1 end
  elseif key == "return" or key == "space" or key == "z" then self:a(); return true
  elseif key == "escape" or key == "backspace" or key == "x" then if self.pick then self.pick = nil else self:close() end; return true end
  if self.pick then self.pick.sel = cur else self.sel = cur end
  return true
end
function C:gamepadpressed(b)
  local m = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", leftshoulder = "left", rightshoulder = "right", a = "return", b = "escape", start = "escape" }
  if self.x36 then m.leftshoulder, m.rightshoulder, m.x, m.y = "q", "e", "c", "c" end -- xd36c: L / R = the SETS, X / Y = the Z button (PC/PARTY)
  if m[b] then return self:keypressed(m[b]) end
  return true
end
function C:touchpressed(_, x, y)
  if self.x36 then return self.x36:touch(x, y) end -- xd36c
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
      if r.set then self.k = r.set; self.sel = 1; self.pick = nil
      elseif r.pick then if self.pick and self.pick.sel == r.pick then self:a() elseif self.pick then self.pick.sel = r.pick end
      elseif r.item then if self.sel == r.item then self:a() else self.sel = r.item end end
      return true
    end
  end
  return true
end
function C:mousepressed(x, y, b) if b == 1 then return self:touchpressed(nil, x, y) end end

function C:font(size)
  self.fonts = self.fonts or {}
  size = math.max(8, math.floor(size))
  if not self.fonts[size] then self.fonts[size] = love.graphics.newFont(size) end
  return self.fonts[size]
end
function C:xui() if self._ui == nil then local ok, u = pcall(function() return require("src.xd.Xd7Ui").get(self.f) end); self._ui = ok and u or false end; return self._ui or nil end
function C:tx(s, x, y, size, col, align, w)
  local ui = self:xui()
  s = s or ""
  if ui then
    local id = size >= 20 and 0 or 1
    local scale = size / (id == 0 and 22 or 18)
    local tw = ui.g:textWidth(id, s) * scale
    local xx = x
    if align == "center" and w then xx = x + (w - tw) / 2 elseif align == "right" and w then xx = x + w - tw end
    ui.g:text(id, s, xx, y, { scale = scale, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } })
    return
  end
  local g = love.graphics
  g.setFont(self:font(size)); g.setColor(col or { 1, 1, 1, 1 })
  if align and w then g.printf(s, x, y, w, align) else g.print(s, x, y) end
end

local CYAN, WHITE, DIM, PURPLE = { 0.55, 0.95, 1, 1 }, { 1, 1, 1, 1 }, { 0.6, 0.7, 0.75, 1 }, { 0.75, 0.45, 1, 1 }
function C:heartPct(m) return m.heartMax and m.heartMax > 0 and math.floor(100 * (m.heart or 0) / m.heartMax + 0.5) or 0 end

function C:draw(L)
  if self.x36 then self.x36.lastL = L; return self.x36:draw(L) end -- xd36c
  if self.cer then return self.cer:draw(L) end -- xd27s: the ceremony
  local g = love.graphics
  local u = L.u or 1
  local v = L.view
  self.rects = {}
  local a = 1 - (self.fade or 0)
  g.setColor(0.01, 0.03, 0.08, a); g.rectangle("fill", v.x, v.y, v.w, v.h)
  g.setColor(0.1, 0.4, 0.6, 0.25 * a)
  for yy = v.y, v.y + v.h, 6 * u do g.rectangle("fill", v.x, yy, v.w, u) end
  -- the nine SETS
  local bw = math.min(84 * u, (v.w - 40 * u) / C.SETS - 6 * u)
  local x0 = v.x + (v.w - (bw + 6 * u) * C.SETS) / 2
  for k = 1, C.SETS do
    local set = self.st.chamber20.sets[k]
    local x, y = x0 + (k - 1) * (bw + 6 * u), v.y + 20 * u
    g.setColor(k == self.k and 0.2 or 0.08, k == self.k and 0.55 or 0.2, k == self.k and 0.75 or 0.3, 0.9 * a)
    g.rectangle("fill", x, y, bw, 54 * u, 8 * u)
    self:tx(("%s %d"):format(self:msg(C.MSG.set, "SET"), k), x, y + 4 * u, 16 * u, WHITE, "center", bw)
    if set.shadow then
      local pct = self:heartPct(set.shadow)
      g.setColor(0.3, 0.1, 0.4, a); g.rectangle("fill", x + 6 * u, y + 34 * u, bw - 12 * u, 8 * u)
      g.setColor(PURPLE[1], PURPLE[2], PURPLE[3], a); g.rectangle("fill", x + 6 * u, y + 34 * u, (bw - 12 * u) * pct / 100, 8 * u)
    end
    self.rects[#self.rects + 1] = { x = x, y = y, w = bw, h = 54 * u, set = k }
  end
  -- the chosen SET: the Shadow POKeMON in the middle, the ring round it
  local set = self.st.chamber20.sets[self.k]
  local cx, cy, R = v.x + v.w * 0.38, v.y + v.h * 0.5, math.min(v.w, v.h) * 0.22
  g.setColor(0.2, 0.7, 0.9, 0.5 * a); g.setLineWidth(2 * u); g.circle("line", cx, cy, R)
  local function mon(m, x, y, shadow)
    g.setColor(shadow and 0.35 or 0.12, shadow and 0.15 or 0.3, shadow and 0.5 or 0.45, 0.95 * a)
    g.circle("fill", x, y, 30 * u)
    local nm = m and (m.name or "?") or "-"
    self:tx(nm, x - 70 * u, y - 9 * u, 16 * u, m and WHITE or DIM, "center", 140 * u)
    if m and shadow then self:tx(("%d%%"):format(self:heartPct(m)), x - 70 * u, y + 34 * u, 16 * u, PURPLE, "center", 140 * u) end
  end
  for i = 1, C.RING do
    local ang = -math.pi / 2 + (i - 1) * math.pi * 2 / C.RING
    mon(set.normals[i], cx + math.cos(ang) * R, cy + math.sin(ang) * R, false)
  end
  mon(set.shadow, cx, cy, true)
  self:tx(("%s  %d"):format(self:msg(C.MSG.tempo, "TEMPO"), C.tempo(set, self.eff)), cx - R, cy + R + 44 * u, 20 * u, CYAN)
  -- the menu (or the party list)
  local mx, my, mw = v.x + v.w * 0.66, v.y + v.h * 0.3, v.w * 0.3
  local rows = {}
  if self.pick then
    for _, src in ipairs(C.sources(self.st)) do local m = src.m; rows[#rows + 1] = (src.box and ("BOX%d  "):format(src.box) or "") .. (m.name or "?") .. ((m.shadow and not m.purified) and "  (SHADOW)" or "") end -- xd27s: the PC too
    rows[#rows + 1] = self:msg(C.MSG.cancel, "Cancel")
  else
    for _, it in ipairs(self:items()) do rows[#rows + 1] = it.label end
  end
  local cur = self.pick and self.pick.sel or self.sel
  for i, s in ipairs(rows) do
    local y = my + (i - 1) * 40 * u
    g.setColor(i == cur and 0.75 or 0.1, i == cur and 0.15 or 0.12, i == cur and 0.15 or 0.16, 0.92 * a)
    g.rectangle("fill", mx, y, mw, 34 * u, 14 * u)
    self:tx(s, mx + 16 * u, y + 6 * u, 20 * u, WHITE)
    self.rects[#self.rects + 1] = { x = mx, y = y, w = mw, h = 34 * u, pick = self.pick and i or nil, item = not self.pick and i or nil }
  end
  if self.note and self.note ~= "" then self:tx(self.note, v.x + 20 * u, v.y + v.h - 40 * u, 18 * u, WHITE) end
  g.setColor(1, 1, 1, 1)
end

function C:hudLine()
  local n = 0
  for _, set in ipairs(self.st.chamber20.sets) do if set.shadow then n = n + 1 end end
  return ("XD PURIFY CHAMBER: set %d, shadow sets %d, party %d"):format(self.k, n, #(self.st.party or {}))
end

function C:release() end

-- open over the field like the P*DA (f.battle holds the screen); done() when it closes
function C.open(s, done)
  local f = s.f
  if not f or f.battle then return false end
  local ok, scr = pcall(C.new, f, {})
  if not ok or not scr then if s.log then s:log("chamber: " .. tostring(scr)) end; return false end
  scr.onClose = function(me)
    f.battle = nil
    pcall(me.release, me)
    if done then done() end
  end
  pcall(function() require("src.colosseum.field.FieldBattle18").hookField(f) end)
  f.battle = scr
  return true
end

pcall(function() local F = require("src.xd.Xd46Font"); F.wrap(C, "draw") end) -- xd46m: the game's font (Xd46Font)
return C
