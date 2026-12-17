-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 111: THE OVERWORLD OVERLAYS (the fog, the mist, the canopy, the
-- clouds, the waterfall's front, the rain), traced with the r111 kit.
--
--   Overworld_LoadOverlays2 (0x08072F1C) picks the overlay by the area
--   (overworld_screen_index +0x9C6) and the room (+0x9DA):
--     area > 0x7F (`cmp r2, #0x7f` 0x08072F9A): room 0x180 (`movs r0, #0xc0;
--       lsls #1`) -> 0x97 unless save_ow_event_info[0x80] (`=0x02002300`) &
--       0x40 (no overlay); room 0x181 (`=0x181`) -> 0x94; 0x189 (`adds #8`)
--       -> 0x93; any other (0x182 / 0x183) none;
--     area & 0x3F == 0 -> 0x9D, in the Light World (area & 0x40 clear) 0x9E
--       when [0x80] & 0x40, else 0x9D;
--     areas 3 / 5 / 7 -> 0x95; 0x43 / 0x45 / 0x47 -> 0x9C; 0x70 -> 0x9C while
--       save_ow_event_info[0x70] (`=0x020022F0`) != 0, else 0x9F; any other
--       -> 0x9F while sram_progress_indicator (+0x165E) <= 1, else 0x96.
--   The overlay's map is the BG2 map of that number (0x08077D48: the
--   owBgMap table 0x0814FCC0, LZ77 to 0x02028000, CpuFastSet 0x800 words to
--   0x0600E000 = BG3's screen base) over the area's own tiles and palette
--   (BG3CNT char base 0). 0x97 / 0x94 / 0x93 / 0x9D / 0x9E / 0x9F are drawn
--   (`cmp r4` list 0x08073196..) at BG3CNT `=0xFC40` (priority 0, over Link
--   and the BGs) with BLDCNT `=0x3648` (alpha: BG3 over BG1 / BG2 / OBJ / BD);
--   0x95 / 0x9C at `=0xFC43` (priority 3, behind BG2) with BLDCNT 0x3F (no
--   blend); 0x96 is off (+0x9B5 = 0) except in area 0x5B (BG3CNT | 3, the
--   blend kept). BLDALPHA (+0x998 EVA / +0x999 EVB): 0x94 -> 8 / 8; the rest
--   0x08072D8C: [0x80] & 0x40 ? (Dark World (+0x165C) 13 / 13 : 0 / 12) :
--   (Dark World 13 / 13 : 10 / 10); 0x95 / 0x9C 0 / 0.
--   The scroll (Overworld_OperateCameraScroll 0x080718D4): the frame's
--   camera step d moves the overlay by d for 0x97 / 0x9D, by d / 4
--   (`lsrs #0x12`, the remainder << 14 in +0xB9E / +0xB9C) for 0x95 / 0x9E,
--   else by d / 2 (`lsrs #0x11`); then every frame 0x97 / 0x9D drift (+0x2000
--   to both subpixels, the carries to BG3 V / H), 0x9C: V subpixel - 0x2000,
--   V + 1 on the borrow (`lsrs #0x10; ands #1`), H = BG2's; room 0x181: V =
--   BG2 V | 0x100, H = BG2's. During an area scroll (0x08072254) the overlay
--   follows BG2 (except areas 0x1B / 0x5B); a new area starts it at BG2's.
--   The rain (0x9F): Rain72's flash levels are +0x998 / +0x999 themselves.
--
-- OURS: the blend is done in 8 bits (EVA * overlay + EVB * below, clamped);
-- area 0x1B's 0x96 kept on in submodules 0x23 / 0x2C, the castle's V clamp
-- and the overlay sound (+0xA3E) are not ported; the overlay is reset at
-- BG2's whenever the port's area changes (entrances included).

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "overlay111" }

-- (thumb halfword address, opcode bits) -> the 8-bit immediate
M.IMM = {
  spMax = { 0x08072F9A, 0x2A00 }, grove = { 0x08072F9E, 0x2400 }, groveRoom = { 0x08072FA8, 0x2000 },
  swordBit = { 0x08072FB4, 0x2000 }, zora = { 0x0807300C, 0x2400 }, tri = { 0x08073014, 0x2400 },
  triAdd = { 0x08073016, 0x3000 }, mask = { 0x08073058, 0x2000 },
  dm = { 0x08073060, 0x2400 }, dm1 = { 0x08073062, 0x2A00 }, dm2 = { 0x08073066, 0x2A00 }, dm3 = { 0x0807306A, 0x2A00 },
  dwdm = { 0x0807306E, 0x2400 }, dw1 = { 0x08073070, 0x2A00 }, dw2 = { 0x08073074, 0x2A00 }, dw3 = { 0x08073078, 0x2A00 },
  mire = { 0x0807307C, 0x2A00 }, mireRain = { 0x08073088, 0x2400 },
  other = { 0x08073090, 0x2400 }, progCmp = { 0x08073098, 0x2800 }, rain = { 0x0807309C, 0x2400 },
  woods = { 0x080730A4, 0x2400 }, dwBit = { 0x080730A6, 0x2200 }, canopy = { 0x080730B0, 0x2400 },
  f1 = { 0x08073196, 0x2C00 }, f2 = { 0x0807319A, 0x2C00 }, f3 = { 0x0807319E, 0x2C00 },
  f4 = { 0x080731A2, 0x2C00 }, f5 = { 0x080731A6, 0x2C00 }, f6 = { 0x080731AA, 0x2C00 },
  b1 = { 0x080731AE, 0x2C00 }, b2 = { 0x080731B2, 0x2C00 },
  pyramid = { 0x080731C2, 0x2C00 }, castle = { 0x080731C6, 0x2C00 },
  backBld = { 0x08073230, 0x2000 }, zoraEv = { 0x08073142, 0x2100 },
  evBit = { 0x08072D92, 0x2000 }, dwEv = { 0x08072DAA, 0x2100 }, lwPulledEvb = { 0x08072DCE, 0x2000 },
  lwEv = { 0x08072E04, 0x2100 },
  fogA = { 0x080719D2, 0x2900 }, fogB = { 0x080719D6, 0x2900 }, qA = { 0x080719E8, 0x2900 }, qB = { 0x080719EC, 0x2900 },
  drift = { 0x08071BFC, 0x2300 }, scroll9c = { 0x08071C48, 0x2800 }, orV = { 0x08071C88, 0x2100 },
  tr1 = { 0x080722B4, 0x2800 }, tr2 = { 0x080722B8, 0x2800 },
}
-- whole halfwords that must be there (shifts)
M.WORD = {
  groveSh = { 0x08072FAA, 0x0040 },     -- lsls r0, r0, #1
  halfSh = { 0x080719E2, 0x0C53 },      -- lsrs r3, r2, #0x11
  quarterSh = { 0x080719F4, 0x0C93 },   -- lsrs r3, r2, #0x12
  driftSh = { 0x08071BFE, 0x019B },     -- lsls r3, r3, #6
  orVSh = { 0x08071C8A, 0x0049 },       -- lsls r1, r1, #1
}
-- pc-relative ldr sites -> the literal they load
M.LIT = {
  swordEv = 0x08072FB0, zoraRoom = 0x0807300E, mireEv = 0x08073080, canopyEv = 0x080730B2,
  prio0 = 0x0807312E, prio3 = 0x08073246, bld = 0x08073136, sub9c = 0x08071C52, zoraScroll = 0x08071C7C,
  evLit = 0x08072D8E, halfFix = 0x08071A14, quarterFix = 0x080719F6,
}

local function off(a) return a - 0x08000000 end

local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u32(off(la))
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local v = {}
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]) end
  local ok = true
  for k in pairs(M.IMM) do if v[k] == nil then ok = false end end
  for _, s in pairs(M.WORD) do if rom:u16(off(s[1])) ~= s[2] then ok = false end end
  local L = {}
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  if not ok then check(false, "overlay111: Overworld_LoadOverlays2 / OperateCameraScroll code") return {} end
  -- the event bytes: the base from the Mire's literal and area, the sword's area from it
  local base = L.mireEv - v.mire
  local t = {
    spMax = v.spMax, grove = v.grove, groveRoom = v.groveRoom * 2, swordArea = L.swordEv - base,
    swordBit = v.swordBit, zora = v.zora, zoraRoom = L.zoraRoom, tri = v.tri, triRoom = L.zoraRoom + v.triAdd,
    mask = v.mask, dm = v.dm, dmAreas = { v.dm1, v.dm2, v.dm3 }, dwdm = v.dwdm, dwAreas = { v.dw1, v.dw2, v.dw3 },
    mire = v.mire, mireRain = v.mireRain, other = v.other, progCmp = v.progCmp, rain = v.rain,
    woods = v.woods, dwBit = v.dwBit, canopy = v.canopy,
    front = { v.f1, v.f2, v.f3, v.f4, v.f5, v.f6 }, back = { v.b1, v.b2 },
    pyramid = v.pyramid, castle = v.castle,
    prioFront = band(L.prio0, 3), prioBack = band(L.prio3, 3), bld = L.bld, backBld = v.backBld,
    zoraEv = v.zoraEv, evBit = v.evBit, dwEv = v.dwEv, lwPulledEvb = v.lwPulledEvb, lwEv = v.lwEv,
    fog = { v.fogA, v.fogB }, quarter = { v.qA, v.qB }, driftStep = v.drift * 64, scroll9c = v.scroll9c,
    sub9c = L.sub9c, zoraScrollRoom = L.zoraScroll, orV = v.orV * 2, transKeep = { v.tr1, v.tr2 },
    half = 1, quarterShift = 2, fix = { [1] = L.halfFix, [2] = L.quarterFix },
  }
  ok = L.canopyEv == L.swordEv and L.evLit == L.swordEv and v.evBit == v.swordBit and L.zoraScroll == L.zoraRoom
       and band(L.bld, 0x40) ~= 0 and band(L.bld, 0x0F) ~= 0 and band(L.prio0, 0xFFFC) == band(L.prio3, 0xFFFC)
       and t.prioBack > t.prioFront and t.swordArea > 0 and t.swordArea < 0x100 and band(L.sub9c, 0xFFFF) == 0x10000 - t.driftStep
       and t.spMax < t.swordArea + 0x80 and L.halfFix < 0x8000 and L.quarterFix < L.halfFix and true or false
  check(ok, "overlay111: the overlay selection / blend / scroll (immediates and literals)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.grove and t
end
M.T = T

local function has(list, x) for _, v in ipairs(list) do if v == x then return true end end return false end
M.has = has

-- ------------------------------------------------------------ the selection
-- ev(area) -> the event byte; progress = sram_progress_indicator
function M.select(t, area, room, ev, progress)
  if area > t.spMax then
    if room == t.groveRoom then
      if band(ev(t.swordArea), t.swordBit) ~= 0 then return nil end
      return t.grove
    end
    if room == t.zoraRoom then return t.zora end
    if room == t.triRoom then return t.tri end
    return nil
  end
  if band(area, t.mask) == 0 then
    if band(area, t.dwBit) ~= 0 then return t.woods end
    if band(ev(t.swordArea), t.dwBit) ~= 0 then return t.canopy end
    return t.woods
  end
  if has(t.dmAreas, area) then return t.dm end
  if has(t.dwAreas, area) then return t.dwdm end
  if area == t.mire then
    if ev(t.mire) ~= 0 then return t.dwdm end
    return t.mireRain
  end
  if progress > t.progCmp then return t.other end
  return t.rain
end

-- how an overlay is shown: nil (off) or { prio, blend, eva, evb }
function M.mode(t, ov, area, ev, dark)
  if ov == nil then return nil end
  local front, back = has(t.front, ov), has(t.back, ov)
  if not front and not back and area ~= t.pyramid then return nil end
  if back then return { prio = t.prioBack, blend = false, eva = 16, evb = 0 } end
  local eva, evb
  if ov == t.zora then eva, evb = t.zoraEv, t.zoraEv
  elseif band(ev(t.swordArea), t.evBit) ~= 0 then
    if dark then eva, evb = t.dwEv, t.dwEv else eva, evb = 0, t.lwPulledEvb end
  else
    if dark then eva, evb = t.dwEv, t.dwEv else eva, evb = t.lwEv, t.lwEv end
  end
  return { prio = front and t.prioFront or t.prioBack, blend = true, eva = eva, evb = evb }
end

-- ------------------------------------------------------------ the scroll
local function s16(v) v = band(v, 0xFFFF) return v >= 0x8000 and v - 0x10000 or v end

-- one axis of the camera step d (GBA: (d << (32 - sh)) >> 16 to the
-- subpixel, d >> sh with the sign fix to the scroll, the carry added)
function M.parallax(pos, sub, d, sh, fix)
  if d == 0 then return pos, sub end
  local dd = band(d, 0xFFFF)
  local lo = band(dd, 2 ^ sh - 1) * 2 ^ (16 - sh)
  local q = rshift(dd, sh)
  if q > (fix or rshift(0x7FFF, sh)) then q = bor(q, 0xF000) end   -- the GBA's sign fix (its literal)
  sub = sub + lo
  local carry = sub >= 0x10000 and 1 or 0
  return pos + s16(q) + carry, band(sub, 0xFFFF)
end

-- the frame's step of the overlay state st (x, y, sx, sy) with camera step dx, dy
-- and the BG2 scroll (cx, cy)
function M.step(t, st, dx, dy, cx, cy, room)
  local ov = st.ov
  if has(t.fog, ov) then
    st.y, st.x = st.y + dy, st.x + dx
  else
    local sh = has(t.quarter, ov) and t.quarterShift or t.half
    local fx = t.fix and t.fix[sh]
    st.y, st.sy = M.parallax(st.y, st.sy, dy, sh, fx)
    st.x, st.sx = M.parallax(st.x, st.sx, dx, sh, fx)
  end
  if has(t.fog, ov) then
    st.sy = st.sy + t.driftStep
    if st.sy >= 0x10000 then st.sy = st.sy - 0x10000; st.y = st.y + 1 end
    st.sx = st.sx + t.driftStep
    if st.sx >= 0x10000 then st.sx = st.sx - 0x10000; st.x = st.x + 1 end
  elseif ov == t.scroll9c then
    if st.sy < t.driftStep then st.y = st.y + 1; st.sy = st.sy + 0x10000 end
    st.sy = st.sy - t.driftStep
    st.x = cx
  end
  if room == t.zoraScrollRoom then
    st.y = bor(band(cy, 0xFFFF), t.orV)
    st.x = cx
  end
end

-- ------------------------------------------------------------ the game
local function evOf(game)
  local e = game.progress and game.progress.owEvents or {}
  return function(a) return tonumber(e[tostring(a)]) or 0 end
end
local function progressOf(game)
  if game.storyProgress then return game:storyProgress() end
  return game.progress and game.progress.escaped and 2 or 0
end
local function roomOf(game, area)
  if not (game.link and game.link.world == "sp") then return 0 end
  local ok, Grove = pcall(require, "src.zelda.alttp.Grove")
  if not ok then return 0 end
  local okI, i = pcall(Grove.idxOf, game.data, area)
  return Grove.ROOM + ((okI and i) or (area - Grove.AREA))
end

-- the overlay of the area Link is in now: { ov, mode, area, room, key }
function M.current(game)
  local t = T(game)
  if not t or not game.area or game.state ~= "play" then return nil end
  local area = game.area.parent
  local room = roomOf(game, area)
  local ev = evOf(game)
  local ov = M.select(t, area, room, ev, progressOf(game))
  local md = M.mode(t, ov, area, ev, game.link and game.link.world == "dw")
  if not md then return nil end
  return { ov = ov, mode = md, area = area, room = room,
           key = tostring(game.link.world) .. ":" .. area .. ":" .. ov }
end

-- one frame of an overlay state: the camera step, the drift, the rain's jumps
local function advance(game, t, st)
  local cam = game.cam
  local dx, dy = cam.x - st.cx, cam.y - st.cy
  st.cx, st.cy = cam.x, cam.y
  M.step(t, st, dx, dy, cam.x, cam.y, st.room)
  -- the rain's own drift (kDrawBadWeather every 4th frame, Escape.lua's tables)
  if st.ov == t.rain or st.ov == t.mireRain then
    local fc = game.frame % 256
    if fc % 4 == 0 then
      local okR, RT = pcall(require, "src.zelda.alttp.RomTables")
      local okX, rx = pcall(RT.get, "escape.rainX")
      local okY, ry = pcall(RT.get, "escape.rainY")
      if okR and okX and okY and rx and ry then
        st.rc = ((st.rc or 0) + 1) % 4
        st.x = (st.x + (rx[st.rc] or 0) * 256) % 512
        st.y = (st.y + (ry[st.rc] or 0) * 256) % 512
      end
    end
  end
end

local function seamless(game)
  return game.seamless and game:seamless() and true or false
end

-- is an area rectangle on the (zoomed) view?
local function onView(game, r)
  if not r then return false end
  local w, h = game.viewW or 240, game.viewH or 160
  local cx, cy = game.cam.x - (w - 240) / 2, game.cam.y - (h - 160) / 2
  if game.zoomView151 then cx, cy = game.zoomView151.x, game.zoomView151.y end   -- zoom fix: the zoomed view's own spot (ZoomFix151)
  return r.x < cx + w and r.x + r.w > cx and r.y < cy + h and r.y + r.h > cy
end

function M.frame(game)
  local t = T(game)
  if not t or M.disabled then game.ov111, game.ov111prev = nil, nil return end
  local cam = game.cam
  local st = game.ov111
  -- an area scroll: the old overlay follows BG2 until the new area loads its own
  if game.scroll and st and game.state == "play" then
    if not has(t.transKeep, st.area) then st.x, st.y = cam.x, cam.y end
    st.cx, st.cy = cam.x, cam.y
    return
  end
  local cur = M.current(game)
  if not st or not cur or st.key ~= cur.key then
    -- OURS (the port's seamless edge): the area left keeps its overlay while it is on the view
    if st and seamless(game) and st.key ~= (cur and cur.key) then game.ov111prev = st end
    st = nil
    if cur then
      local a = game.area
      st = { key = cur.key, ov = cur.ov, x = cam.x, y = cam.y, sx = 0, sy = 0, cx = cam.x, cy = cam.y,
             screen = game:screen(), rect = a and a.w and { x = a.x, y = a.y, w = a.w, h = a.h } or nil }
      game.ov111Loads = (game.ov111Loads or 0) + 1
    end
    game.ov111 = st
  end
  if st then
    st.mode, st.area, st.room = cur.mode, cur.area, cur.room
    advance(game, t, st)
  end
  local pv = game.ov111prev
  if pv then
    if (st and pv.key == st.key) or not seamless(game) or not onView(game, pv.rect) then game.ov111prev = nil
    else advance(game, t, pv) end
  end
end

-- ------------------------------------------------------------ the pictures
local SHADER_SRC = [[
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (p.a < 0.5) discard;
  return vec4(color.rgb, 1.0);
}
]]
local function shader()
  if M.shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SHADER_SRC)
    M.shader = ok and sh or false
  end
  return M.shader or nil
end

local function lru(cache, order, key, keep)
  for i = #order, 1, -1 do if order[i] == key then table.remove(order, i) break end end
  order[#order + 1] = key
  while #order > keep do
    local old = table.remove(order, 1)
    local o = cache[old]
    if o and o.im then pcall(o.im.release, o.im) end
    cache[old] = nil
  end
end

-- the overlay's BG2 map over the tiles / palette of `screen`
function M.image(game, ov, screen)
  local view = game.view
  if not view then return nil end
  local phase = view.phase or 0
  local key = ov .. ":" .. game.ow:parent(screen) .. ":" .. phase
  view.ov111 = view.ov111 or {}
  view.ov111o = view.ov111o or {}
  local hit = view.ov111[key]
  if hit then lru(view.ov111, view.ov111o, key, 3) return hit end
  local O = require("src.zelda.alttp.Overworld")
  local View = require("src.zelda.alttp.View")
  local AT = require("src.zelda.alttp.AnimTiles")
  local ow = game.ow
  local vram = ow:vramFor(screen)
  local fake = setmetatable({ data = game.data, vramFor = function() return vram end }, { __index = O })
  local cells = {}
  local ok, idx = pcall(O.decodeLayer, fake, ov, "bg2", cells)
  if not ok or not idx then return nil end
  local pal = ow:palette(screen, phase)
  local img = love.image.newImageData(512, 512)
  View.fill(img, 512, 512, idx, pal, nil)
  local im = love.graphics.newImage(img)
  im:setFilter("nearest", "nearest")
  im:setWrap("repeat", "repeat")
  pcall(AT.register, im, img, cells, AT.owFrames(game.data, ow:parent(screen)), AT.OW_BASE, pal, nil)
  hit = { im = im }
  view.ov111[key] = hit
  lru(view.ov111, view.ov111o, key, 3)
  game.ov111Images = (game.ov111Images or 0) + 1
  return hit
end

-- a screen's BG2 with its colour 0 left transparent (redrawn over a
-- priority-3 overlay)
function M.bg2Clear(game, s)
  local view = game.view
  local src = require("src.zelda.alttp.View").screen(view, s)
  view.bg2t111 = view.bg2t111 or {}
  view.bg2t111o = view.bg2t111o or {}
  local key = tostring(s) .. ":" .. tostring(view.phase or 0)
  local hit = view.bg2t111[key]
  if hit and hit.src == src then lru(view.bg2t111, view.bg2t111o, key, 6) return hit.im end
  local View = require("src.zelda.alttp.View")
  local AT = require("src.zelda.alttp.AnimTiles")
  local cells = {}
  local idx = game.ow:decodeLayer(s, "bg2", cells)
  local pal = game.ow:palette(s, view.phase or 0)
  local img = love.image.newImageData(512, 512)
  View.fill(img, 512, 512, idx, pal, nil)
  local im = love.graphics.newImage(img)
  im:setFilter("nearest", "nearest")
  pcall(AT.register, im, img, cells, AT.owFrames(game.data, game.ow:parent(s)), AT.OW_BASE, pal, nil)
  if hit and hit.im then pcall(hit.im.release, hit.im) end
  view.bg2t111[key] = { im = im, src = src }
  lru(view.bg2t111, view.bg2t111o, key, 6)
  return im
end

-- draw the overlay over the view at (ox, oy) of its 512 x 512 map with the
-- GBA's alpha blend (EVA * overlay + EVB * below where the overlay has a
-- pixel) or none
function M.blit(im, ox, oy, w, h, md, eva, evb, dx, dy)
  local lg = love.graphics
  dx, dy = dx or 0, dy or 0
  M.quad = M.quad or lg.newQuad(0, 0, 1, 1, 512, 512)
  M.quad:setViewport(ox % 512, oy % 512, w, h, 512, 512)
  if not md.blend then
    lg.setColor(1, 1, 1, 1)
    lg.draw(im, M.quad, dx, dy)
    return
  end
  eva, evb = math.min(16, eva or md.eva), math.min(16, evb or md.evb)
  if evb < 16 then
    local sh = shader()
    if sh then
      lg.setShader(sh)
      lg.setBlendMode("multiply", "premultiplied")
      lg.setColor(evb / 16, evb / 16, evb / 16, 1)
      lg.draw(im, M.quad, dx, dy)
      lg.setShader()
    end
  end
  if eva > 0 then
    lg.setBlendMode("add", "alphamultiply")
    lg.setColor(1, 1, 1, eva / 16)
    lg.draw(im, M.quad, dx, dy)
  end
  lg.setBlendMode("alpha")
  lg.setColor(1, 1, 1, 1)
end

local function viewSize(game)
  return game.viewW or 240, game.viewH or 160
end

-- the rain's flash: Rain72's +0x998 / +0x999 level
local function rainLevel(game, st)
  local t = T(game)
  if not (st.ov == t.rain or st.ov == t.mireRain) then return nil end
  local okR, R72 = pcall(require, "src.zelda.alttp.Rain72")
  local rt = okR and R72.tab(game)
  if not rt then return nil end
  if game.raining and not game:raining() then return nil end
  local v = R72.level(rt, game.frame % 256)
  game.rainFlash72 = v
  return v
end

local function drawOne(game, st, which, clip)
  local t = T(game)
  if not (st and t and st.mode) then return false end
  local md = st.mode
  if (which == "front") ~= (md.prio == t.prioFront) then return false end
  local scr = st.screen or (game.area and game:screen()) or nil
  if not scr then return false end
  local pic = M.image(game, st.ov, scr)
  if not pic then return false end
  local core = game.coreCam or game.cam
  local ox = st.x + (game.cam.x - core.x)
  local oy = st.y + (game.cam.y - core.y)
  local w, h = viewSize(game)
  -- a zoomed / widescreen view can reach past the area: the overlay only over it
  local rx, ry, rw, rh = 0, 0, w, h
  local a = st.rect
  if a and (clip or w > 240 or h > 160) then
    local ax, ay = a.x - game.cam.x, a.y - game.cam.y
    rx, ry = math.max(0, ax), math.max(0, ay)
    rw, rh = math.min(w, ax + a.w) - rx, math.min(h, ay + a.h) - ry
    if rw <= 0 or rh <= 0 then return false end
  end
  local lv = rainLevel(game, st)
  M.blit(pic.im, ox + rx, oy + ry, rw, rh, md, lv, lv, rx, ry)
  game.ov111Draws = (game.ov111Draws or 0) + 1
  game.ov111Last = { ov = st.ov, x = st.x, y = st.y, prio = md.prio, eva = lv or md.eva, evb = lv or md.evb, frame = game.frame }
  return true
end

function M.draw(game, which)
  if M.disabled then return false end
  local pv, st = game.ov111prev, game.ov111
  local clip = pv ~= nil
  local a = pv and drawOne(game, pv, which, clip) or false
  local b = st and drawOne(game, st, which, clip) or false
  return a or b
end

-- ------------------------------------------------------------ the ending's scenes
-- Credits_LoadScene_Overworld runs Overworld_LoadOverlays2 (`bl` at
-- 0x080B8272) with the scene's area and room (+0x9DA from the scene table;
-- the special areas' rooms through 0x08078274, as in play): the Death
-- Mountain scenes get 0x95, the Lost Woods 0x9E.
-- OURS: the scene's overlay starts at the scene's start scroll and follows
-- its scroll steps with the play parallax (the ending's own scroll code
-- 0x080BAEE0 keeps it in +0x950 / +0x956, not traced to the registers).
function M.sceneState(game, e)
  local t = T(game)
  local s = e and e.s104
  if not (t and s and s.kind == "ow" and game.ow) or M.disabled then return nil end
  if e.ov111k ~= e.scene or e.ov111s ~= s then
    e.ov111k, e.ov111s, e.ov111 = e.scene, s, nil
    local area = game.ow:parent(s.screen)
    local room = 0
    if area > t.spMax then
      local okG, Grove = pcall(require, "src.zelda.alttp.Grove")
      local okI, i = pcall(Grove.idxOf, game.data, area)
      room = okG and Grove.ROOM + ((okI and i) or (area - Grove.AREA)) or 0
    end
    local ev = evOf(game)
    local ov = M.select(t, area, room, ev, progressOf(game))
    local md = M.mode(t, ov, area, ev, band(area, t.dwBit) ~= 0 and area <= t.spMax)
    if md then
      e.ov111 = { ov = ov, mode = md, x = s.sx, y = s.sy, sx = 0, sy = 0, cx = s.sx, cy = s.sy, screen = s.screen }
      game.ov111Scenes = (game.ov111Scenes or 0) + 1
    end
  end
  return e.ov111
end

function M.sceneStep(game, e)
  local st = M.sceneState(game, e)
  local s = e and e.s104
  if not (st and s) then return end
  local dx, dy = s.sx - st.cx, s.sy - st.cy
  st.cx, st.cy = s.sx, s.sy
  M.step(T(game), st, dx, dy, s.sx, s.sy, 0)
end

local function sceneBlit(game, st, which)
  local t = T(game)
  if (which == "front") ~= (st.mode.prio == t.prioFront) then return false end
  local pic = M.image(game, st.ov, st.screen)
  if not pic then return false end
  M.blit(pic.im, st.x, st.y, 240, 160, st.mode)
  game.ov111SceneDraws = (game.ov111SceneDraws or 0) + 1
  return true
end

function M.installEnding()
  local okE, E104 = pcall(require, "src.zelda.alttp.Ending104")
  if not okE or E104.overlay111Hooked then return end
  E104.overlay111Hooked = true
  local ss0 = E104.scrollStep
  E104.scrollStep = function(game, e, ...)
    local r = ss0(game, e, ...)
    pcall(M.sceneStep, game, e)
    return r
  end
  local ds0 = E104.drawScene
  E104.drawScene = function(game, e, ...)
    local st = (not M.disabled) and select(2, pcall(M.sceneState, game, e)) or nil
    if type(st) ~= "table" or not game.view then return ds0(game, e, ...) end
    local t = T(game)
    if st.mode.prio ~= t.prioFront then
      -- behind BG2: the backdrop, the overlay, then the scene with BG2's colour 0 clear
      local pal = game.ow:palette(st.screen, game.view.phase or 0)
      local r, g2, b = require("src.zelda.alttp.Palette").rgb(pal[0] or 0)
      love.graphics.setColor(r, g2, b, 1); love.graphics.rectangle("fill", 0, 0, 240, 160); love.graphics.setColor(1, 1, 1, 1)
      sceneBlit(game, st, "back")
      local view = game.view
      local scr0 = view.screen
      view.screen = function(vw, s)
        local v = scr0(vw, s)
        local ok, im = pcall(M.bg2Clear, game, s)
        if ok and im and v then return { bg2 = im, bg1 = v.bg1 } end
        return v
      end
      local ok, r2 = pcall(ds0, game, e, ...)
      view.screen = nil
      if not ok then error(r2) end
      return r2
    end
    local r2 = ds0(game, e, ...)
    if r2 then sceneBlit(game, st, "front") end
    return r2
  end
end

function M.install(G)
  if G.overlay111Installed then return end
  G.overlay111Installed = true
  M.installEnding()

  local up0 = G.update
  function G:update(dt, ...)
    local busy = self.textBox or self.menu or self.owmap or self.gameOver
    local r = up0(self, dt, ...)
    if self.state ~= "play" then self.ov111, self.ov111prev = nil, nil
    elseif not busy and not self.textBox then pcall(M.frame, self) end
    return r
  end

  -- priority 0: over the field, Link and BG1 (the rain's place)
  local rain0 = G.drawRain
  function G:drawRain(...)
    if not T(self) or M.disabled then return rain0(self, ...) end
    M.draw(self, "front")
  end

  -- priority 3: behind BG2 (Game.lua calls this after the BG2 pass)
  function G:drawOverlayBack(vis)
    if not T(self) or M.disabled then return end
    if not M.draw(self, "back") then return end
    love.graphics.setColor(1, 1, 1, 1)
    for _, v in ipairs(vis or {}) do
      local ok, im = pcall(M.bg2Clear, self, v.s)
      if ok and im then love.graphics.draw(im, v.x, v.y) end
    end
  end
end

return M
