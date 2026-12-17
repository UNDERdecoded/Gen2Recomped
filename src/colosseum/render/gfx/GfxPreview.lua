-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE MENUS' 3D PICTURES THROUGH THE GRAPHICS SETTINGS (graphics round 3).
--
-- The P*DA gadget (field/FieldGadget Gd:render) and the POKeMON pictures of
-- the summary, the storage boxes, the evolution and the name entry
-- (field/FieldSummary17 S.render) draw into their own small canvases, made
-- without MSAA. Each render is wrapped (no file edits): when 3D PREVIEWS AA
-- asks for MSAA, the canvas the original is about to make is made first, at
-- the same size, with the MSAA count (clamped to the GPU) - the original then
-- finds a canvas of the right size and draws into it. The GameCube material
-- colour rules (GfxMaterial) and the texture filtering already apply to these
-- draws through the CmdlMesh wrappers.
--
-- Not done: the next-gen lighting on these pictures (they have no frame of
-- their own: no depth texture, no room).

local M = {}
M.stats = { made = 0, renders = 0 }
local mine = setmetatable({}, { __mode = "k" }) -- canvas -> its MSAA count (LOVE objects take no fields)

local function msaaWanted()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or Gfx.disabled then return 0 end
  local n = Gfx.eff().previewAa or 0
  local cap = Gfx.caps().msaa or 0
  n = math.min(n, cap)
  return n >= 2 and n or 0
end
M.msaaWanted = msaaWanted

-- obj[field] made as a w x h canvas with MSAA n (when it is missing, the
-- wrong size or the wrong MSAA)
function M.prepare(obj, field, w, h, n)
  if not (obj and w and h) or n < 2 then
    local c = obj and obj[field]
    -- MSAA turned off: drop our canvas so the original makes its plain one
    if c and mine[c] then
      obj[field] = nil
      mine[c] = nil
      pcall(c.release, c)
    end
    return false
  end
  local c = obj[field]
  if c and c:getWidth() == w and c:getHeight() == h and (mine[c] == n or (c.getMSAA and c:getMSAA() or 0) == n) then return false end
  local ok, made = pcall(love.graphics.newCanvas, w, h, { dpiscale = 1, msaa = n })
  if not ok then return false end
  pcall(made.setFilter, made, "linear", "linear")
  mine[made] = n
  obj[field] = made
  if c then pcall(c.release, c) end
  if obj.dirty ~= nil then obj.dirty = true end
  M.stats.made = M.stats.made + 1
  return true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local okG, Gd = pcall(require, "src.colosseum.field.FieldGadget")
  if okG and type(Gd) == "table" and type(Gd.render) == "function" then
    local o = Gd.render
    Gd.render = function(self, w, h, ...)
      pcall(M.prepare, self, "canvas", w, h, msaaWanted())
      M.stats.renders = M.stats.renders + 1
      return o(self, w, h, ...)
    end
  end
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  if okS and type(S) == "table" and type(S.render) == "function" then
    local o = S.render
    S.render = function(st, w, h, ...)
      pcall(M.prepare, st, "canvas", w, h, msaaWanted())
      M.stats.renders = M.stats.renders + 1
      return o(st, w, h, ...)
    end
  end
end

return M
