-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- USER-REPORTED BATTLE FIXES (front round 1), on the battle code without
-- editing it (STORY owns battle/*):
--
-- (b) THE SHADOW FACE FRAME. The HP box (windows 0x45-0x4A) draws the purple
--     frame around a Shadow POKeMON's face with sprite ROW 10, whose texture
--     word is 0 (a picture on the window's own atlas, menu001) - UiSprites
--     keeps only rows with a named texture, so row 10 never reached the cache
--     and Battle19's drawSprite found nothing. Front1Import reads such rows
--     (sprites0: row 10 = menu001 (3, 65, 58 x 58), the purple twin of row
--     64's grey frame) and they are added to the window tables here.

-- (a) THE MOVE NAMES ESCAPING THE MOVE WINDOW. Window 0x4C's four name
--     elements (and other text anchors) have width and height 0: they are the
--     text's ORIGIN (left edge, top) for the element's draw callback, not a box.
--     GameWindows' label path centres every label on the element's rectangle,
--     so a zero-width element got its text centred on its left edge - half of
--     a long name hung out of the window. Labels of zero-size elements are drawn
--     from the origin here (left-aligned, top at the element's y).

local M = {}
M.stats = { spritesAdded = 0, anchored = 0 }

function M.addSprites(W, doc)
  if not (W and W.doc and doc and doc.sprites0) or W._front1Sprites then return 0 end
  W._front1Sprites = true
  local n = 0
  for row, r in pairs(doc.sprites0) do
    if W.doc.sprites[row] == nil then
      W.doc.sprites[row] = { x = r.x, y = r.y, w = r.w, h = r.h, a = r.a or 255, f = r.f or 0 }
      n = n + 1
    end
  end
  M.stats.spritesAdded = M.stats.spritesAdded + n
  return n
end

-- front round 3: the rows on the DOL's own textures (Front1Import.dolTextures: 0x031A = the YES / NO frame), by sprite id
function M.addDolSprites(W, doc)
  if not (W and W.doc and doc and doc.dolSprites and doc.dolTex) or W._front3Dol then return 0 end
  W._front3Dol = true
  local n = 0
  for id, r in pairs(doc.dolSprites) do
    local sp = W.doc.sprites[id]
    if (sp == nil or type(sp.t) ~= "string") and doc.dolTex[r.file] then
      W.doc.sprites[id] = { t = ("doltex_%04X"):format(r.file), x = r.x, y = r.y, w = r.w, h = r.h, a = r.a or 255, f = r.f or 0 }
      n = n + 1
    end
  end
  M.stats.dolSprites = (M.stats.dolSprites or 0) + n
  return n
end

-- front round 3: the DOL's textures join the menu textures (GameUi's index) under "doltex_XXXX"
function M.addDolTex(ui, doc)
  if not (ui and ui.doc and ui.doc.textures and doc and doc.dolTex) or ui._front3DolTex then return 0 end
  ui._front3DolTex = true
  local n = 0
  for id, t in pairs(doc.dolTex) do
    local name = ("doltex_%04X"):format(id)
    if ui.doc.textures[name] == nil then
      ui.doc.textures[name] = { file = t.file, w = t.w, h = t.h, parts = { { x = 0, y = 0, w = t.w, h = t.h } } }
      n = n + 1
    end
  end
  return n
end

-- round 2: the room right of a zero-size text origin: the nearest element of the same window to its right whose
-- rows cover the origin's line (another origin on the same y, or an unstretched picture / cap starting near the
-- line - the move window: the second panel's left cap at x 380) minus a margin; nil = no limit
M.MARGIN = 8
M.NEAR = 50
function M.room(W, id, el, e)
  if not (W and id and e) then return nil end
  W._room2 = W._room2 or {}
  local key = id .. ":" .. tostring(el and el.i)
  local v = W._room2[key]
  if v ~= nil then return v or nil end
  local best
  for _, o in ipairs(W:elements(id)) do
    local f = o.e
    if o ~= el and f.x > e.x + 10 then
      -- a picture box or frame piece drawn at its sprite's own width (a cap / divider, not a stretched middle)
      -- whose top is near the line (not the panel frame that spans the whole window)
      local sp = f.s and f.s > 0 and W.doc and W.doc.sprites and W.doc.sprites[f.s]
      local unstretched = sp and sp.w and math.abs(math.abs(f.w) - sp.w) <= 2
      local onLine = (f.w == 0 and f.h == 0 and math.abs(f.y - e.y) < 4)
        or (unstretched and f.h > 0 and e.y >= f.y - 4 and e.y <= f.y + f.h and f.y >= e.y - M.NEAR)
      if onLine and (not best or f.x < best) then best = f.x end
    end
  end
  v = best and (best - e.x - M.MARGIN) or false
  W._room2[key] = v
  return v or nil
end

function M.install()
  local GW = require("src.colosseum.field.GameWindows")
  if GW._front1 then return end
  GW._front1 = true
  local oDraw = GW.drawWindow
  GW.drawWindow = function(self, ui, id, o)
    if o and o.label and not o._front1 then
      local lab = o.label
      o._front1 = true
      o.label = function(el, k, x, y, ...)
        local text, color, font, align = lab(el, k, x, y, ...)
        local e = el and el.e
        if text and e and e.w == 0 and e.h == 0 and x and y then
          local wo = o.win
          local a = (wo and wo.a or 255) / 255 * (e.a or 255) / 255
          local c = color or { 1, 1, 1, 1 }
          -- round 2: the text's room ends at the next element to its right on its line (the move window's right
          -- column: the type box at x 404; the left column: the right column's origin at 255); a longer text is
          -- condensed sideways to fit (RECONSTRUCTED fit: the game's text routine for code 0x07 is not read)
          local limit = M.room(self, id, el, e)
          local tw = limit and ui:textWidth(font or 1, text) or 0
          if limit and tw > limit and tw > 0 then
            local g = love.graphics
            g.push(); g.translate(x, y); g.scale(limit / tw, 1)
            ui:text(font or 1, text, 0, 0, { color = { c[1], c[2], c[3], (c[4] or 1) * a } })
            g.pop()
            M.stats.condensed = (M.stats.condensed or 0) + 1
          else
            ui:text(font or 1, text, x, y, { color = { c[1], c[2], c[3], (c[4] or 1) * a } })
          end
          M.stats.anchored = M.stats.anchored + 1
          return nil
        end
        return text, color, font, align
      end
    end
    return oDraw(self, ui, id, o)
  end
  local oGet = GW.get
  GW.get = function(field)
    local W = oGet(field)
    if W and not W._front1Sprites and field and field.cache then
      local doc = require("src.colosseum.front.Front1Import").load(field.cache)
      if doc then M.addSprites(W, doc) else W._front1Sprites = true end
      if doc then pcall(function() M.addDolSprites(W, doc); M.addDolTex(require("src.colosseum.field.GameUi").get(field), doc) end) end
    end
    return W
  end
end

return M
