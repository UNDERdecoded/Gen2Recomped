-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 117: THE OVERWORLD OVERLAY PAST AN AREA'S EDGE IN A WIDE VIEW (OURS;
-- no ROM reads; Overlay111's own selection).
--
-- On the cartridge the overlay BG (rain, the Death Mountain clouds, the
-- woods' canopy / fog) fills the whole 240 x 160 screen, and the camera never
-- leaves the area. A wider view (widescreen / zoomed out) also shows the
-- neighbouring areas; Overlay111 drew the overlay only over the area Link is
-- in, so the rain stopped dead at an area's edge, as did the clouds between
-- two Death Mountain areas. Now the neighbouring areas on the view whose own
-- overlay (Overlay111.select / mode, as if Link stood there) is the same
-- overlay in the same mode get it too, from the same scroll -- one continuous
-- BG, as the cartridge's would be had its screen been wider. Areas with
-- another overlay or none stay clear, as before. The seamless edge's two
-- overlays (game.ov111prev) keep Overlay111's own drawing.

local bit = require("bit")
local band = bit.band

local M = { NAME = "overlay117" }

function M.extract() return {} end

local function O111() return require("src.zelda.alttp.Overlay111") end

local function evOf(game)
  local e = game.progress and game.progress.owEvents or {}
  return function(a) return tonumber(e[tostring(a)]) or 0 end
end
local function progressOf(game)
  if game.storyProgress then return game:storyProgress() end
  return game.progress and game.progress.escaped and 2 or 0
end

local function sameMode(a, b)
  return a and b and a.prio == b.prio and a.blend == b.blend and a.eva == b.eva and a.evb == b.evb
end

-- the area rectangles on the view (x0, y0, w, h world pixels) sharing st's overlay
function M.rects(game, t, st, vx, vy, w, h)
  local out = { st.rect }
  local ow = game.ow
  local world = game.link and game.link.world
  if not (ow and st.rect) or (world ~= "lw" and world ~= "dw") then return out end
  local base = world == "dw" and 0x40 or 0
  local seen = { [st.area or -1] = true }
  local ev, prog = evOf(game), progressOf(game)
  local O = O111()
  for sy = math.floor(vy / 512), math.floor((vy + h - 1) / 512) do
    for sx = math.floor(vx / 512), math.floor((vx + w - 1) / 512) do
      if sx >= 0 and sy >= 0 and sx < 8 and sy < 8 then
        local a = ow:area(base + sy * 8 + sx)
        if a and not seen[a.parent] then
          seen[a.parent] = true
          local ov = O.select(t, a.parent, 0, ev, prog)
          if ov == st.ov and sameMode(O.mode(t, ov, a.parent, ev, world == "dw"), st.mode) then
            out[#out + 1] = { x = a.x, y = a.y, w = a.w, h = a.h }
            game.ovNeighbours117 = (game.ovNeighbours117 or 0) + 1
          end
        end
      end
    end
  end
  return out
end

-- the rain's flash (as Overlay111's rainLevel)
local function rainLevel(game, t, st)
  if not (st.ov == t.rain or st.ov == t.mireRain) then return nil end
  local okR, R72 = pcall(require, "src.zelda.alttp.Rain72")
  local rt = okR and R72.tab(game)
  if not rt then return nil end
  if game.raining and not game:raining() then return nil end
  local v = R72.level(rt, game.frame % 256)
  game.rainFlash72 = v
  return v
end

-- Overlay111's drawOne for a wide view, over each shared rectangle
function M.drawWide(game, st, which)
  local O = O111()
  local t = O.T(game)
  if not (st and t and st.mode) then return false end
  local md = st.mode
  if (which == "front") ~= (md.prio == t.prioFront) then return false end
  local scr = st.screen or (game.area and game:screen()) or nil
  if not scr then return false end
  local pic = O.image(game, st.ov, scr)
  if not pic then return false end
  local core = game.coreCam or game.cam
  local ox = st.x + (game.cam.x - core.x)
  local oy = st.y + (game.cam.y - core.y)
  local w, h = game.viewW or 240, game.viewH or 160
  local lv = rainLevel(game, t, st)
  local drawn = false
  for _, a in ipairs(M.rects(game, t, st, game.cam.x, game.cam.y, w, h)) do
    local ax, ay = a.x - game.cam.x, a.y - game.cam.y
    local rx, ry = math.max(0, ax), math.max(0, ay)
    local rw, rh = math.min(w, ax + a.w) - rx, math.min(h, ay + a.h) - ry
    if rw > 0 and rh > 0 then
      O.blit(pic.im, ox + rx, oy + ry, rw, rh, md, lv, lv, rx, ry)
      drawn = true
    end
  end
  if drawn then
    game.ov111Draws = (game.ov111Draws or 0) + 1
    game.ov111Last = { ov = st.ov, x = st.x, y = st.y, prio = md.prio, eva = lv or md.eva, evb = lv or md.evb, frame = game.frame }
    game.ovWide117 = (game.ovWide117 or 0) + 1
  end
  return drawn
end

function M.install(G)
  if G.overlay117Installed then return end
  G.overlay117Installed = true
  local O = O111()
  local draw0 = O.draw
  function O.draw(game, which)
    local st = game.ov111
    local w, h = game.viewW or 240, game.viewH or 160
    if M.disabled or O.disabled or game.ov111prev or not st or not st.rect or (w <= 240 and h <= 160) then
      return draw0(game, which)
    end
    local ok, r = pcall(M.drawWide, game, st, which)
    if not ok then return draw0(game, which) end
    return r
  end
end

return M
