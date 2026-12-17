-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S SPRITE RECTANGLES AT RUN TIME (round 10), for field/GameUi.
--
-- Round 9 found the menu pieces as islands of pixels on their atlases
-- (UiAssets) and named them by a point. Round 10 reads the game's own
-- sprite table (UiSprites, start.dol: every menu piece's rectangle by
-- sprite id) and snaps each piece to it:
--
--   GameUi:piece(tex, fx, fy): the island at that point as before, then the
--     SPRITE of that atlas holding the point (the smallest one); when the
--     two rectangles mostly agree (intersection over union >= SNAP) the
--     sprite's rectangle is used - the game's exact piece (a label the
--     island search split at a gap comes back whole). An island the game
--     builds from several sprites (the field menu's frame), or a sprite
--     much bigger than the island, keeps the island.
--   GameUi:sprite(id): a sprite by the game's id -> texture name, piece.
--
-- Counted in stats.snapped / stats.kept (the menus' pieces: how many are
-- the game's rectangles).

local Sp = {}
Sp.PATH = "data/generated/colosseum_sprites.lua"
Sp.SNAP = 0.45

-- overlap of two rectangles: intersection over union (0..1)
function Sp.iou(a, b)
  local w = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
  local h = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
  if w <= 0 or h <= 0 then return 0 end
  local i = w * h
  return i / (a.w * a.h + b.w * b.h - i)
end
Sp.DISABLE = false -- harnesses: round 9's islands (side-by-side shots)

function Sp.install(G)
  local oPiece = G.piece

  -- the sprites, by texture (loaded once)
  function G:sprites()
    if self.spriteDoc == nil then
      local ok, doc = pcall(self.field.cache.loadLua, self.field.cache, Sp.PATH)
      self.spriteDoc = ok and type(doc) == "table" and doc or false
      self.spritesByTex = {}
      if self.spriteDoc then
        for id, s in pairs(self.spriteDoc) do
          local l = self.spritesByTex[s.t] or {}
          self.spritesByTex[s.t] = l
          l[#l + 1] = { x = s.x, y = s.y, w = s.w, h = s.h, sid = id }
        end
      end
      self.snapCache = {}
      self.stats.snapped, self.stats.kept = 0, 0
    end
    return self.spriteDoc or nil
  end

  function G:sprite(id)
    local doc = self:sprites()
    local s = doc and doc[id]
    if not s then return nil end
    return s.t, { x = s.x, y = s.y, w = s.w, h = s.h, sid = id }
  end

  function G:piece(tex, fx, fy)
    local p = oPiece(self, tex, fx, fy)
    if Sp.DISABLE or not self:sprites() then return p end
    local key = tex .. ":" .. fx .. ":" .. fy
    local c = self.snapCache[key]
    if c ~= nil then return c or p end
    local t = self.doc.textures[tex]
    local list = self.spritesByTex[tex]
    local best
    if t and list and p then
      local px, py = fx * t.w, fy * t.h
      for _, s in ipairs(list) do
        if px >= s.x and py >= s.y and px < s.x + s.w and py < s.y + s.h then
          if not best or s.w * s.h < best.w * best.h then best = s end
        end
      end
    end
    if best and Sp.iou(best, p) >= Sp.SNAP then
      c = { x = best.x, y = best.y, w = best.w, h = best.h, c = p.c, sid = best.sid, island = p }
      self.stats.snapped = self.stats.snapped + 1
    else
      c = false
      self.stats.kept = self.stats.kept + 1
    end
    self.snapCache[key] = c
    return c or p
  end
end

return Sp
