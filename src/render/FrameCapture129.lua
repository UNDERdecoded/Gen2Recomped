-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 129: A FRAME CAPTURE THAT DOES NOT READ THE WINDOW BACK.
--
-- Game.capturePath used love.graphics.captureScreenshot, which reads the
-- backbuffer after present.  When the window is minimized (or otherwise not
-- composited) the driver hands back an all-black picture -- the "black
-- Polished screenshots" of round 128 were taken while the window was
-- minimized (love.window.isMinimized() true, every sampled pixel 0); the same
-- run restored gave the real frame.  Nothing in the frame was black.
--
-- So a capture frame is drawn into an offscreen canvas instead: for that one
-- frame every "draw to the screen" (setCanvas() / setCanvas(nil)) is routed
-- to the canvas (with a stencil, as the backbuffer has one), getCanvas()
-- still answers nil there so screen-vs-canvas checks behave as usual, and
-- afterwards the canvas is put on the screen 1:1 and encoded from its own
-- pixels.  Every other frame is untouched.
local M = {}

local cached

local function canvasFor(w, h)
  if cached and cached:getWidth() == w and cached:getHeight() == h then return cached end
  if cached then pcall(cached.release, cached) end
  cached = love.graphics.newCanvas(w, h)
  return cached
end

-- returns a token for M.finish, or nil when the canvas route is unavailable
-- (the caller then falls back to captureScreenshot)
function M.begin()
  local G = love and love.graphics
  if not (G and G.newCanvas and G.setCanvas and G.getCanvas) then return nil end
  if G.getCanvas() ~= nil then return nil end
  local w, h = G.getDimensions()
  local ok, cap = pcall(canvasFor, w, h)
  if not ok or not cap then return nil end
  local rawSet, rawGet = G.setCanvas, G.getCanvas
  local target = { cap, stencil = true }
  local okSet = pcall(rawSet, target)
  if not okSet then return nil end
  G.clear(G.getBackgroundColor())
  G.setCanvas = function(a, ...)
    if a == nil or a == cap then return rawSet(target) end
    return rawSet(a, ...)
  end
  G.getCanvas = function(...)
    local c = rawGet(...)
    if c == cap then return nil end
    return c
  end
  return { cap = cap, rawSet = rawSet, rawGet = rawGet }
end

-- restores the screen routing, shows the frame, writes the PNG.
-- Returns true when the file was written.
function M.finish(tok, path)
  local G = love.graphics
  G.setCanvas, G.getCanvas = tok.rawSet, tok.rawGet
  G.setCanvas()
  G.push("all")
  G.origin()
  G.setScissor()
  G.setShader()
  G.setColor(1, 1, 1, 1)
  G.setBlendMode("replace")
  G.draw(tok.cap, 0, 0)
  G.pop()
  local ok, data = pcall(function() return tok.cap:newImageData() end)
  if not ok or not data then return false end
  -- the window has no alpha: write the picture opaque, as a screenshot is
  pcall(function()
    data:mapPixel(function(_, _, r, g, b) return r, g, b, 1 end)
  end)
  local okE, fd = pcall(function() return data:encode("png") end)
  if not okE or not fd then return false end
  local f = io.open(path, "wb")
  if not f then return false end
  f:write(fd:getString())
  f:close()
  return true
end

return M
