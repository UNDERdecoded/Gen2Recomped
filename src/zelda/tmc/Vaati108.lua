-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 108: VAATI_APPARATE_MANAGER (src/manager/vaatiAppearingManager.c), the ripple when Vaati appears / vanishes in
-- the story's Vaati scenes (Vaati_Apparate $08066C94 / Vaati_Evaporate $08066CA4, src/npc/vaati.c).  The scenes ran
-- with the sound only (Evaporate not even that).
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * CreateVaatiApparateManager(vaati, type): a manager whose parent is Vaati; SFX_APPARATE ($F7) / SFX_EVAPORATE
--     ($F6).  Init: action 1 (type 0, appear) / 2 (type 1, vanish); LoadGfxGroup(gUnk_08108D74[index]) with index by
--     the area (7 / other 0, $03 1, $81 2, $80 3, $88 4, $78 5, $38 6; each group a 32 x 32 BG3 map at
--     $0600F000); bg3.control $1E04 (priority 0, characters at $4000 = the room tileset, screen 30).
--   * Every frame: the action, then unk_24 = frameCount << 4; bg3 x / y offset = $80 / $8C - Vaati's screen x / y;
--     sub_0805DA08(amp unk_20, unk_28 0, unk_24): line i's BG3HOFS = (gSineTable[(unk_24 + i + $17 * i) & $FF] * amp
--     >> 8) + the x offset (an H-blank DMA; VOFS stays the y offset).
--   * Action 1 (appear): amp $80 (BG3 on), -1 a frame to $10, 45 frames, -1 a frame to 0, 60 frames, BG3 off, gone.
--     Action 2 (vanish): BG3 on with amp 1, 45 frames, +1 a frame for 20 frames, then +4 a frame past $80: off, gone.
--   * The map is a copy of the scenery round Vaati's spot (the room's own tiles): at amp 0 it lines up with the room,
--     hiding Vaati (OBJ priority 1 / 2) under BG3 priority 0; the ripple is the scenery bending over him.
-- PORT: the BG3 picture (map + the room tileset's characters at $4000 + the room's BG palettes) is drawn in the
--   priority-0 pass (Priority.compose -> R37.bgPass p 0: over the BGs and the priority 1 .. 3 sprites, under the
--   priority-0 ones), one 1-pixel line at a time with its own x offset (as R33's light rays).
-- SIMPLIFIED: sub_0801E104 at the end (the mosaic / blend reset) has no port state to reset.
local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = {}
M.MGR = 0x2E -- VAATI_APPARATE_MANAGER (only made by the natives below here)
-- gUnk_08108D74 is read from the player's ROM at import (RomTables "Vaati108.GROUPS"); nil when it cannot be read: no ripple
M.AREA_INDEX = { [0x07] = 0, [0x03] = 1, [0x81] = 2, [0x80] = 3, [0x88] = 4, [0x78] = 5, [0x38] = 6 }
M.SFX_APPARATE, M.SFX_EVAPORATE = 0xF7, 0xF6
M.FN_APPARATE, M.FN_EVAPORATE = 0x08066C94, 0x08066CA4

function M.groupFor(area)
  local ok, G = pcall(function() return require("src.zelda.tmc.RomTables").t("Vaati108.GROUPS") end)
  local g = ok and G and G[M.AREA_INDEX[area] or 0]
  if g == nil or g == 0 then return nil end
  return g
end

local function sine(i) return math.floor(math.sin(band(i, 0xFF) / 256 * 2 * math.pi) * 256 + 0.5) end
M.sine = sine

-- CreateVaatiApparateManager
function M.create(f, vaati, ty)
  local m = { type = ty, action = ty == 0 and 1 or 2, sub = 0, timer = 0, amp = 0, phase = 0, parent = vaati,
              room = f.room, group = M.groupFor(f.room and f.room.area), on = false }
  f.vaatiRipple108 = m
  return m
end

-- the manager's frame: VaatiAppearingManager_Main
function M.step(f, m)
  if m.action == 1 then
    if m.sub == 0 then m.sub, m.amp, m.on = 1, 0x80, true
    elseif m.sub == 1 then m.amp = m.amp - 1 if m.amp == 0x10 then m.sub, m.timer = 2, 45 end
    elseif m.sub == 2 then m.timer = m.timer - 1 if m.timer == 0 then m.sub = 3 end
    elseif m.sub == 3 then m.amp = m.amp - 1 if m.amp == 0 then m.sub, m.timer = 4, 60 end
    else m.timer = m.timer - 1 if m.timer == 0 then m.on, m.done = false, true end end
  elseif m.action == 2 then
    if m.sub == 0 then m.sub, m.timer, m.amp, m.on = 1, 45, 1, true
    elseif m.sub == 1 then m.timer = m.timer - 1 if m.timer == 0 then m.sub, m.timer = 2, 20 end
    elseif m.sub == 2 then m.amp = m.amp + 1 m.timer = m.timer - 1 if m.timer == 0 then m.sub = 3 end
    else m.amp = m.amp + 4 if m.amp > 0x80 then m.on, m.done = false, true end end
  end
  m.phase = band((f.frame or 0) * 16, 0xFFFFFFFF) -- unk_24 = gRoomTransition.frameCount << 4
  local v = m.parent
  if v and not v.deleted then
    local camX, camY = math.floor(f.camX or 0), math.floor(f.camY or 0)
    m.xo = 0x80 - (math.floor(v.x) - camX)
    m.yo = 0x8C - (math.floor(v.y) - camY)
  end
end

-- line i's BG3HOFS
function M.lineX(m, i)
  local idx = m.phase + i + 0x17 * i
  return math.floor(sine(idx) * m.amp / 256) + (m.xo or 0)
end

-- the BG3 picture: the group's 32 x 32 map over the room tileset ($4000) with the room's BG palettes
local function u16(s, o) return (s:byte(o + 1) or 0) + (s:byte(o + 2) or 0) * 256 end
function M.picture(f, g)
  local r = f.room
  r.vaati108 = r.vaati108 or {}
  local c = r.vaati108[g]
  if c ~= nil then return c or nil end
  local ok, img = pcall(function()
    local A = r.assets or f.assets
    local h = r.maps.header
    local info = A:area(r.area)
    local ts = info and info.tilesets and info.tilesets[h.ts]
    if not ts then return nil end
    local vram = A.store:read(ts.file) or ""
    A.gfxBlob = A.gfxBlob or A.store:read("gfxgroups.bin") or ""
    local map
    for _, it in ipairs(A.manifest.gfxGroups and A.manifest.gfxGroups[g] or {}) do
      if it[1] == 0x0600F000 then map = A.gfxBlob:sub(it[2] + 1, it[2] + it[3]) end
    end
    if not map or #map < 2048 then return nil end
    local pals = r.atlas and r.atlas.palettes or A:areaPalettes(r.area, h.ts)
    local imgd, ptr = A.newPixels(256, 256)
    for ty = 0, 31 do
      for tx = 0, 31 do
        local se = u16(map, (ty * 32 + tx) * 2)
        local tile = band(se, 0x3FF)
        local hf, vf = band(se, 0x400) ~= 0, band(se, 0x800) ~= 0
        local pal = pals[rshift(se, 12)]
        local tb = 0x4000 + tile * 32
        for py = 0, 7 do
          local sy = vf and (7 - py) or py
          for px = 0, 7 do
            local sx = hf and (7 - px) or px
            local byte = vram:byte(tb + sy * 4 + rshift(sx, 1) + 1) or 0
            local ci = (sx % 2 == 0) and band(byte, 15) or rshift(byte, 4)
            local col = ci ~= 0 and pal and pal[ci]
            if col then A.putPixel(imgd, ptr, 256, tx * 8 + px, ty * 8 + py, col[1], col[2], col[3], 255) end
          end
        end
      end
    end
    M.lastData = imgd
    local image = love.graphics.newImage(imgd)
    image:setFilter("nearest", "nearest")
    return image
  end)
  if not ok then f.game:log("vaati108: " .. tostring(img)) img = nil end
  r.vaati108[g] = img or false
  return img
end

-- the priority-0 pass
function M.draw(f)
  local m = f.vaatiRipple108
  if not (m and m.on and m.room == f.room and m.group) then return end
  local img = M.picture(f, m.group)
  if not img then return end
  local g = love.graphics
  local vw, vh, vdx, vdy = require("src.zelda.tmc.View").screen(f)
  vdx, vdy = vdx or 0, vdy or 0
  m.quad = m.quad or g.newQuad(0, 0, 1, 1, 256, 256)
  g.push("all")
  g.setColor(1, 1, 1, 1)
  for i = 0, vh - 1 do
    local line = i + vdy
    local x = M.lineX(m, band(line, 0xFF)) + vdx
    local y = line + (m.yo or 0)
    -- a text BG wraps: up to two pieces per line when the view is wider than 256
    local sx = 0
    while sx < vw do
      local bx = (x + sx) % 256
      local w = math.min(256 - bx, vw - sx)
      m.quad:setViewport(bx, y % 256, w, 1, 256, 256)
      g.draw(img, m.quad, sx, i)
      sx = sx + w
    end
  end
  g.pop()
end

-- the natives
do
  local N = require("src.zelda.tmc.Native").N
  require("src.zelda.tmc.VaatiScripts") -- the earlier Vaati_Apparate (sound) first
  pcall(require, "src.zelda.tmc.Ceremony") -- (Vaati_Evaporate's no-op)
  N[M.FN_APPARATE] = function(f, e)
    M.create(f, e, 0)
    f:sound(M.SFX_APPARATE)
  end
  N[M.FN_EVAPORATE] = function(f, e)
    M.create(f, e, 1)
    f:sound(M.SFX_EVAPORATE)
  end
end

-- R27A frame hook: the manager's update (it runs with the room's entities)
function M.frame(f)
  local m = f.vaatiRipple108
  if m then
    if m.room ~= f.room or m.done then f.vaatiRipple108 = nil
    else M.step(f, m) end
  end
  return nil
end

-- the priority-0 slot of Priority.compose
do
  local R37 = require("src.zelda.tmc.R37")
  if not R37._vaati108 then
    R37._vaati108 = true
    local bp0 = R37.bgPass
    R37.bgPass = function(f, r, p, camX, camY)
      bp0(f, r, p, camX, camY)
      if p == 0 and r == f.room then
        M.draw(f)
      end
    end
  end
end

return M
