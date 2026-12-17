-- Round 150: the Cave of Flames' steam overlay (Steam31, STEAM_OVERLAY_MANAGER's BG3) over the whole widescreen field.
--
-- Steam31.draw drew the cartridge's 240 x 160 screen only: in the 1280 x 720 app (View.lua's wide / zoomed field)
-- the steam covered a 240 x 160 box at the field's top-left and the rest of the room ($50:17's lava room, $50:00,
-- $50:08, $50:09) was drawn without it -- a hard edge through the picture.  On the cartridge BG3 is a 256 x 256
-- wrapping map over the whole screen.
-- Now: the same per-line draw over View.screen's whole field: field line i is the cartridge's screen line
-- i + dy (dy = the field's offset from the cartridge's camera), its source row (line + yOffset) & $FF and its
-- x = sub_0805A114's x for that line (Steam31.lineX) + dx -- exactly Steam31.draw when the field is the
-- cartridge's screen (w 240, h 160, dx = dy = 0).
-- OURS (not the cartridge's code): the lines outside the cartridge's 160 use sub_0805A114's formula as if the
--   HBlank table went on (the cartridge has no such lines).
-- Installed when required (R27A.MODULES); exports no R27A hook names.
local bit = require("bit")
local band = bit.band

local M = { OFF = false, stats = { wide = 0 } }

-- the rows to draw: { fieldY, sourceX, sourceY } for a field of w x h at offset (dx, dy) from the cartridge's camera
function M.rows(s, h, dx, dy, lineX)
  lineX = lineX or require("src.zelda.tmc.Steam31").lineX
  local yo = math.floor(s.offY / 65536)
  local t = {}
  for i = 0, h - 1 do
    local line = i + dy
    t[#t + 1] = { i, lineX(s, line) + dx, (line + yo) % 256 }
  end
  return t
end

local function image(S, f)
  local r = f.room
  if r.steam31Img == nil then
    local ok, img = pcall(require("src.zelda.tmc.Bg3").build, r, S.MANAGER, 0)
    r.steam31Img = ok and img or false
  end
  return r.steam31Img or nil
end

function M.drawSteam(S, f, draw0)
  local s = f.steam31
  if not s or not f.room then return end
  local vw, vh, vdx, vdy = require("src.zelda.tmc.View").screen(f)
  if M.OFF or (vw <= 240 and vh <= 160 and vdx == 0 and vdy == 0) then return draw0(f) end
  local eva = band(s.blend, 0x1F)
  if eva == 0 then return end
  local img = image(S, f)
  if not img then return end
  M.stats.wide = M.stats.wide + 1
  local g = love.graphics
  s.quad = s.quad or g.newQuad(0, 0, 1, 1, 256, 256)
  g.push("all")
  g.setColor(1, 1, 1, math.min(16, eva) / 16)
  for _, r in ipairs(M.rows(s, vh, vdx, vdy, S.lineX)) do
    s.quad:setViewport(r[2], r[3], vw, 1, 256, 256)
    g.draw(img, s.quad, 0, r[1])
  end
  g.pop()
end

function M.install()
  local S = require("src.zelda.tmc.Steam31")
  if S._steam150 then return end
  S._steam150 = true
  local draw0 = S.draw
  S.draw = function(f) return M.drawSteam(S, f, draw0) end
end
M.install()

return M
