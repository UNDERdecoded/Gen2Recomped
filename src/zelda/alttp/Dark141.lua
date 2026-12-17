-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 141: LINK'S HOUSE (ROOM 0x104) AS THE GBA LIGHTS IT, AND THE ROOM
-- OBJECT THAT COUNTS AS A LIT TORCH.
--
-- Traced on the GBA (all read at import, checked):
--   * The entrance load 0x080700F8 clears the room's lights-out byte +0xCF5
--     for room `movs r0, #n` / `lsls #0x11` (0x0807020A, 0x104) when
--     sram_progress_flags (+0x165F, the literal of 0x08070212) has bit
--     `movs r0, #n` (0x08070218, 0x10: set when the uncle walks out,
--     0x080F38CC) -- `movs r0, #0` / strb 0x08070224. Later in the same
--     load, with progress (+0x165E) `cmp r0, #0` (0x08070386) and that bit
--     clear (`movs r0, #n` 0x08070392) -- the opening -- it writes BLDCNT
--     the literal of 0x080703A0 (alpha, BG1 over BG2 / BG3 / OBJ /
--     backdrop), EVA +0x998 = `movs r0, #n` 0x080703A8, EVB = `movs r0, #n`
--     0x080703AC, BG1's priority `movs r3, #n` 0x080703BA, the shown BG
--     colour at the literal of 0x080703C0 (0x02000C00 + 2 * index) = the
--     literal of 0x080703C2, the fixed colour +0x9D6 = `movs r0, #n`
--     0x080703D2, and clears +0xCF5 again (0x080703E6). So the house is
--     never drawn as a lights-out room: at the opening BG1 (the room's lower
--     map, a solid map of that one colour index) tints the whole room, later
--     the room is lit.
--   * The uncle at home (state table 0x081792A8, the literal of 0x080F37E6):
--     state 0 shows Zelda's telepathy (message `movs r1, #n` 0x080F3830),
--     state 1 (0x080F3080) brightens the room -- on frames with +0x996 &
--     `movs r0, #n` (0x080F308E) clear: when +0x9D6 is `cmp r0, #n`
--     (0x080F309C) the next state, else +0x9D6 - 1, EVA - 1 unless
--     `cmp r0, #n` (0x080F3110), EVB + 1 unless `cmp r0, #n` (0x080F311E) --,
--     state 2 the uncle's "I'm going out" (`movs r1, #n` 0x080F386C).
--   * The room object loader 0x0807FD84 runs every object of the stream (the
--     table at the literal of 0x0807FEB6); a subtype-2 object (first byte &
--     `movs r1, #n` 0x0807FC36 == it) goes to the table at the literal of
--     0x0807FD52 by its third byte & `movs r0, #n` (0x0807FD42). One of its
--     routines only adds 1 to +0xB02 (the lit-torch count the dark load and
--     the torch level read); such objects are in rooms 0x55 (two: level 12,
--     which the torch level's one-room rule makes 14) and Ganon's room
--     (one), among others. The dark-room cone needs +0xB02 == 0 at the load
--     (0x0808AB60), so 0x55 has none.
--
-- Found: the port drew 0x104 as a lights-out 0xB0 room (Dark133, solid mask,
-- level 0: black at the opening and on a continue in the house), the
-- uncle's passage 0x55 black too (no object count: level 0 and the cone over
-- a solid mask), and Ganon's room's BLDY targets one torch short.
-- Now: 0x104's header is taken with the lights-out bit cleared when it is
-- loaded; the opening's tint (the colour at EVA over the room at EVB, BG1 at
-- its priority) is drawn from the opening's start and brightened after the
-- telepathy, the uncle's message after the steps; the object count is added
-- to the lit torches in Dark133's level / cone and Dark134's Ganon targets.
-- OURS: the port has no progress byte 0 / flag 0x10 pair, so 0x104 is always
-- taken lit outside the opening (the GBA keeps it dark only with progress
-- > 0 and the flag clear, which no game reaches); the telepathy keeps round
-- 8's screen (BG off).

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local M = { NAME = "dark141" }

M.SITES = {
  houseRoom = 0x0807020A, houseShift = 0x0807020C, flagLit = 0x08070212, flagBit = 0x08070218, clear1 = 0x08070224,
  progCmp = 0x08070386, openFlag = 0x08070392, openCnt = 0x080703A0, openEva = 0x080703A8, openEvb = 0x080703AC,
  openPrio = 0x080703BA, palLit = 0x080703C0, colLit = 0x080703C2, fixLit = 0x080703CE, fixStart = 0x080703D2, clear2 = 0x080703E6,
  uncleTab = 0x080F37E6, telMsg = 0x080F3830, leaveMsg = 0x080F386C,
  brMask = 0x080F308E, brEnd = 0x080F309C, brEvaCmp = 0x080F3110, brEvbCmp = 0x080F311E,
  brFixLit = 0x080F3096, brEvaLit = 0x080F310A, brEvbLit = 0x080F3118,
  streamLit = 0x0807FEB6, t2Test = 0x0807FC36, t2Cmp = 0x0807FC3A, t2Mask = 0x0807FD42, t2Tab = 0x0807FD52,
  coneB02 = 0x0808AB60,
}
M.FLAG_SETTER = 0x080F38CC   -- the uncle's last state: `movs r1, #0x10` / orrs into +0x165F

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

local function off(a) return a - 0x08000000 end

-- the room's object stream as the loader walks it: 2 header bytes, then three
-- layers of 3-byte objects, each ended by 0xFFFF or 0xFFF0 (+ the 0xFFFF
-- after it); returns the subtype-2 indexes seen
function M.walkStream(u8, p, t2Mask, t2Idx, limit)
  local out = {}
  local q = p + 2
  for _ = 1, 3 do
    local n = 0
    while true do
      local b0, b1 = u8(q), u8(q + 1)
      if b0 == 0xFF and b1 == 0xFF then q = q + 2 break end
      if b0 == 0xF0 and b1 == 0xFF then q = q + 4 break end   -- 0xFFF0, then the caller's + 2
      if band(b0, t2Mask) == t2Mask then out[#out + 1] = band(u8(q + 2), t2Idx) end
      q = q + 3
      n = n + 1
      if n > (limit or 512) then return nil end
    end
  end
  return out
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = true
  local function need(c, what) if not c then ok = false; check(false, "dark141: " .. what) end end
  local cmp, movs = 0x2800, 0x2000
  -- the house rule
  local r0 = imm8(rom, S.houseRoom, 0xFF00, movs)
  local sh = rom:u16(off(S.houseShift))
  need(r0 and band(sh, 0xF83F) == 0x0000 and band(rshift(sh, 6), 31) > 16, "the house room (movs / lsls)")
  if r0 then t.house = rshift(lshift(r0, band(rshift(sh, 6), 31)), 16) end
  need(lit(rom, S.flagLit) == 0x165F and lit(rom, S.fixLit) == 0x9D6, "the progress flags / fixed colour literals")
  t.flag = imm8(rom, S.flagBit, 0xFF00, movs)
  need(t.flag and imm8(rom, S.openFlag, 0xFF00, movs) == t.flag and imm8(rom, S.clear1, 0xFF00, movs) == 0, "the uncle flag / the clear")
  need(rom:u16(off(S.progCmp)) == 0x2800, "the opening's progress compare (cmp r0, #0)")
  need(lit(rom, S.clear2 ) == 0xCF5, "the opening's lights-out clear")
  -- the opening's colour math
  t.cnt = lit(rom, S.openCnt)
  need(t.cnt and band(rshift(t.cnt, 6), 3) == 1 and band(t.cnt, 2) ~= 0, "the opening's BLDCNT (alpha, BG1 first)")
  t.eva = imm8(rom, S.openEva, 0xFF00, movs)
  t.evb = imm8(rom, S.openEvb, 0xFF00, movs)
  local pr = rom:u16(off(S.openPrio))
  need(t.eva and t.evb and band(pr, 0xF800) == 0x2000, "the opening's EVA / EVB / BG1 priority")
  t.prio = band(pr, 0xFF)
  local pa, col = lit(rom, S.palLit), lit(rom, S.colLit)
  need(pa and col and pa >= 0x02000C00 and pa < 0x02000E00 and band(pa, 1) == 0 and col < 0x8000, "the opening's colour")
  if pa then t.colIndex = (pa - 0x02000C00) / 2 end
  t.colour = col
  t.fix = imm8(rom, S.fixStart, 0xFF00, movs)
  -- the uncle's brightening (state 1)
  local tab = lit(rom, S.uncleTab)
  need(tab and rom:u32(off(tab) + 4) == 0x080F3081, "the uncle's state table (state 1 the brightening)")
  t.mask = imm8(rom, S.brMask, 0xFF00, movs)
  t.fixEnd = imm8(rom, S.brEnd, 0xFF00, cmp)
  t.evaFloor = imm8(rom, S.brEvaCmp, 0xFF00, cmp)
  t.evbCap = imm8(rom, S.brEvbCmp, 0xFF00, cmp)
  need(t.mask and t.fixEnd and t.evaFloor and t.evbCap and t.fix and t.fix > t.fixEnd, "the brightening's mask / end / floor / cap")
  need(lit(rom, S.brFixLit) == 0x9D6 and lit(rom, S.brEvaLit) == 0x998 and lit(rom, S.brEvbLit) == 0x999, "the brightening's variables")
  t.telMsg = imm8(rom, S.telMsg, 0xFF00, 0x2100)
  t.leaveMsg = imm8(rom, S.leaveMsg, 0xFF00, 0x2100)
  need(t.telMsg and t.leaveMsg, "the uncle's two messages")
  -- the object that counts as a lit torch
  local st = lit(rom, S.streamLit)
  need(st and st == R.roomObjects + 0x08000000, "the room object table")
  t.t2Mask = imm8(rom, S.t2Test, 0xFF00, 0x2100)
  need(t.t2Mask and imm8(rom, S.t2Cmp, 0xFF00, cmp) == t.t2Mask, "the subtype-2 test")
  t.t2Idx = imm8(rom, S.t2Mask, 0xFF00, movs)
  local tt = lit(rom, S.t2Tab)
  need(t.t2Idx and tt and tt >= 0x08000000, "the subtype-2 table")
  t.counters = {}
  if tt and t.t2Idx then
    for i = 0, t.t2Idx do
      local a = band(rom:u32(off(tt) + i * 4), 0xFFFFFFFE)
      if a >= 0x08000000 and a < 0x08200000 and lit(rom, a) == 0x3002230 and lit(rom, a + 2) == 0xB02
         and rom:u16(off(a + 8)) == 0x3001 and rom:u16(off(a + 12)) == 0x4770 then
        t.counters[i] = true
      end
    end
  end
  need(next(t.counters) ~= nil, "the lit-torch counting object")
  need(lit(rom, S.coneB02 ) == 0xB02, "the cone's lit-torch read")
  t.objRooms = {}
  if ok then
    local u8 = function(p) return rom:u8(p) end
    for r = 0, R.roomCount - 1 do
      local p = rom:ptr(R.roomObjects + r * 4)
      local list = p and M.walkStream(u8, p, t.t2Mask, t.t2Idx)
      need(list ~= nil, "room object stream")
      local n = 0
      for _, i in ipairs(list or {}) do if t.counters[i] then n = n + 1 end end
      if n > 0 then t.objRooms[r] = n end
    end
  end
  if not ok then return {} end
  t.ok = true
  check(true, "dark141: the house's lights-out clear / opening tint / brightening, the lit-torch object")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the lit-torch objects in a room
function M.objCount(game, room)
  local t = T(game)
  if M.disabled or not (t and room) then return 0 end
  return t.objRooms[room] or 0
end

-- the house's header with the lights-out bit cleared (the entrance load's
-- +0xCF5 = 0); nil when the room is not the house
function M.houseHeader(t, room, hdr)
  if not (t and room == t.house and hdr and band(hdr[1] or 0, 1) == 1) then return nil end
  local h = {}
  for k, v in pairs(hdr) do h[k] = v end
  h[1] = band(h[1], 0xFE)
  return h
end

-- the opening's state (EVA / EVB / fixed colour as the entrance load sets them)
function M.openState(t)
  return { eva = t.eva, evb = t.evb, fix = t.fix, phase = "hold", steps = 0 }
end

-- one frame of the uncle's state 1; returns true when it moves on
function M.brighten(t, st, frame)
  if band(frame, t.mask) ~= 0 then return false end
  if st.fix == t.fixEnd then return true end
  st.fix = st.fix - 1
  if st.eva ~= t.evaFloor then st.eva = st.eva - 1 end
  if st.evb ~= t.evbCap then st.evb = st.evb + 1 end
  st.steps = st.steps + 1
  return false
end

local shader
local function tintShader()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, [[
      extern number k;
      extern vec3 col;
      extern number mode;
      vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
        float a = Texel(tex, tc).a;
        if (mode < 0.5) return vec4(mix(vec3(1.0), vec3(k), a), 1.0);
        return vec4(col * k * a, 1.0);
      }
    ]])
    shader = ok and s or false
  end
  return shader or nil
end

-- the tint over everything drawn so far: below * EVB / 16 + colour * EVA / 16
-- where the lower map has a pixel (it is solid in the house)
function M.applyTint(game, vx, vy)
  local t, st = T(game), game.open141
  local im = game.roomImages and game.roomImages.bg3
  if not (t and st and im) then return false end
  local sh = tintShader()
  if not sh then return false end
  local Palette = require("src.zelda.alttp.Palette")
  local cr, cg, cb = Palette.rgb(t.colour)
  local lg = love.graphics
  local vw, vh = game.viewW or 240, game.viewH or 160
  local ox, oy = -(vx % 512), -(vy % 512)
  lg.push("all")
  lg.setShader(sh)
  sh:send("k", math.min(st.evb, 16) / 16)
  sh:send("col", { cr, cg, cb })
  sh:send("mode", 0)
  lg.setBlendMode("multiply", "premultiplied")
  lg.setColor(1, 1, 1, 1)
  for y = oy - 512, vh + 512, 512 do
    for x = ox - 512, vw + 512, 512 do lg.draw(im, x, y) end
  end
  if st.eva > 0 then
    sh:send("k", math.min(st.eva, 16) / 16)
    sh:send("mode", 1)
    lg.setBlendMode("add", "premultiplied")
    for y = oy - 512, vh + 512, 512 do
      for x = ox - 512, vw + 512, 512 do lg.draw(im, x, y) end
    end
  end
  lg.setShader()
  lg.pop()
  game.dark141Tints = (game.dark141Tints or 0) + 1
  game.dark141Last = { eva = st.eva, evb = st.evb, fix = st.fix }
  return true
end

function M.install(G)
  if G.dark141Installed then return end
  G.dark141Installed = true
  -- the house's lights-out byte cleared at its load
  local I = require("src.zelda.alttp.Interior")
  local lr0 = I.loadRoom
  function I:loadRoom(room, ...)
    local r = lr0(self, room, ...)
    if not M.disabled then
      local t = self.data and self.data.t and self.data.t[M.NAME]
      local h = t and t.ok and M.houseHeader(t, room, self.hdr)
      if h then self.hdr = h; self.house141 = true end
    end
    return r
  end
  -- the opening: the tint from the start, brightened after the telepathy
  local so0 = G.startOpening
  if so0 then
    function G:startOpening(...)
      local r = so0(self, ...)
      local t = T(self)
      if t and not M.disabled and self.interior and self.interior.room == t.house then
        self.open141 = M.openState(t)
        self.open141.inside = self.interior
        local after = self.onTextDone
        self.onTextDone = function(g)
          if g.open141 then
            g.open141.phase = "brighten"
            g.open141.after = after
            g.opening = "brighten"
          elseif after then after(g) end
        end
      end
      return r
    end
  end
  local up0 = G.update
  function G:update(...)
    local r = up0(self, ...)
    local st = self.open141
    if st then
      local t = T(self)
      if not t or self.interior ~= st.inside or self.state ~= "room" then
        self.open141 = nil
      elseif st.phase == "brighten" and not self.textBox then
        if M.brighten(t, st, self.frame or 0) then
          st.phase = "done"
          local f = st.after
          st.after = nil
          self.dark141Brightened = (self.dark141Brightened or 0) + 1
          if f then f(self) else self.opening = nil end
        end
      end
    end
    return r
  end
  -- the tint at BG1's priority over the room (the lower map left out)
  local field0 = G.drawRoomField
  function G:drawRoomField(rooms, sprites, bgOff, ...)
    local st = self.open141
    if bgOff or not (st and self.roomImages and self.roomImages.bg3 and T(self)) then
      return field0(self, rooms, sprites, bgOff, ...)
    end
    local pm = T(self).prio
    local cur = rooms[#rooms]
    if cur and cur.im == self.roomImages then
      local pr = {}
      for kk, vv in pairs(cur.pr) do pr[kk] = vv end
      pr.bg3 = nil
      local c2 = {}
      for kk, vv in pairs(cur) do c2[kk] = vv end
      c2.pr = pr
      rooms[#rooms] = c2
    end
    local vx, vy = self.cam and self.cam.x or 0, self.cam and self.cam.y or 0
    local done = false
    local function spr(p)
      if not done and p <= pm then done = true; M.applyTint(self, vx, vy) end
      return sprites(p)
    end
    return field0(self, rooms, spr, bgOff, ...)
  end
  -- the lit-torch objects in Dark133's level / cone and Dark134's Ganon targets
  local D3 = require("src.zelda.alttp.Dark133")
  local cur = 0
  local tg0 = D3.target
  D3.target = function(t3, room, n, ...)
    return tg0(t3, room, (n or 0) + cur, ...)
  end
  local sy0 = D3.sync
  D3.sync = function(game, ...)
    local inside = game and game.interior
    cur = M.objCount(game, inside and inside.room)
    local fresh = not (game and game.dark133 and inside and game.dark133.inside == inside and game.dark133.room == inside.room)
    local ok, st = pcall(sy0, game, ...)
    cur = 0
    if not ok then error(st, 0) end
    if st and fresh and M.objCount(game, inside.room) > 0 then st.cone = false end
    return st
  end
  local D4 = require("src.zelda.alttp.Dark134")
  local gcur = 0
  local gt0 = D4.ganonTarget
  D4.ganonTarget = function(t3, n, ...) return gt0(t3, (n or 0) + gcur, ...) end
  for _, name in ipairs({ "ganonSync", "ganonStep" }) do
    local f0 = D4[name]
    D4[name] = function(game, ...)
      -- r142: kept across the nested call (ganonStep runs the wrapped
      -- ganonSync first; zeroing here left ganonStep's own targets one
      -- torch short: both torches out -> 31, not 8)
      local prevCur = gcur
      gcur = M.objCount(game, 0)
      local ok, r = pcall(f0, game, ...)
      gcur = prevCur
      if not ok then error(r, 0) end
      return r
    end
  end
end

return M
