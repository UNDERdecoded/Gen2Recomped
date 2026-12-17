-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8 (user feedback 2026-12-16): a COLOSSEUM+ run starts with the GAME'S OWN FRONT END
-- (front/FrontEnd: the boot logos, the title, PRESS START, the top menu) as vanilla does, instead of
-- dropping straight into the field (front/FrontBoot lets a + host through when `session.front` is set;
-- the launcher's developer "START AT PHENAC" still skips it). The save files the top menu reads and writes
-- are already the + slot's (PlusSave's redirect).
-- On the title, a "+" stands beside the COLOSSEUM logo: ORIGINAL art drawn here (a bevelled gold plus with
-- a dark rim, the logo's warm metal tones), only in a + run; the vanilla title is untouched.

local M = {}
M.stats = { titles = 0 }
-- where the "+" sits, as fractions of the view (beside the logo's right end) and its size (of the view height)
M.POS = { 0.925, 0.245 }
M.SIZE = 0.08

function M.wants(req) return not (req and req.start == "phenac") end

-- the "+" (original art): rim, gold body, a light bevel on the upper / left edges
function M.drawPlus(cx, cy, s, a)
  local g = love.graphics
  local t = s * 0.34
  local function bar(ox, oy, w, h, r, gg, b, al) g.setColor(r, gg, b, (al or 1) * a); g.rectangle("fill", cx - w / 2 + ox, cy - h / 2 + oy, w, h, t * 0.25, t * 0.25) end
  -- the shadow + dark rim
  bar(s * 0.05, s * 0.06, s + t * 0.5, t * 1.5, 0, 0, 0, 0.45); bar(s * 0.05, s * 0.06, t * 1.5, s + t * 0.5, 0, 0, 0, 0.45)
  bar(0, 0, s + t * 0.4, t * 1.4, 0.28, 0.12, 0.04); bar(0, 0, t * 1.4, s + t * 0.4, 0.28, 0.12, 0.04)
  -- the gold body
  bar(0, 0, s, t, 0.93, 0.66, 0.18); bar(0, 0, t, s, 0.93, 0.66, 0.18)
  -- the bevel light (upper half of each bar)
  bar(0, -t * 0.22, s - t * 0.3, t * 0.36, 1, 0.9, 0.55, 0.85); bar(-t * 0.22, 0, t * 0.36, s - t * 0.3, 1, 0.9, 0.55, 0.85)
  g.setColor(1, 1, 1, 1)
end

-- the top menu's save files stay inside the + slot: FrontEnd lists the save-dir ROOT (getDirectoryItems is not
-- one of PlusSave's mapped calls) and NEW GAME copies into colosseum_front1/prev (a path PlusSave leaves alone),
-- which would have touched the vanilla run's backup - in a + run both work inside the slot folder instead
local function slotDir()
  local okS, Save = pcall(require, "src.colosseum.plus.PlusSave")
  return okS and Save.activeDir() or nil
end

function M.install(session)
  local ok, FE = pcall(require, "src.colosseum.front.FrontEnd")
  if not ok or type(FE) ~= "table" or FE._plusTitle then return false end
  FE._plusTitle = true
  local oRun, oNew = FE.runFiles, FE.newGameFiles
  function FE.runFiles()
    local dir = slotDir()
    if not dir then return oRun() end
    local out = {}
    for _, n in ipairs(love.filesystem.getDirectoryItems(dir) or {}) do
      local stem = n:match("^(colosseum_[%w_]+)%.lua$")
      if stem and not FE.KEEP[stem] and not stem:match("^colosseum_front") then out[#out + 1] = n end
    end
    table.sort(out)
    return out
  end
  function FE.newGameFiles()
    local dir = slotDir()
    if not dir then return oNew() end
    local fs = love.filesystem
    local prev = dir .. "/front_prev"
    fs.createDirectory(prev)
    for _, n in ipairs(fs.getDirectoryItems(prev) or {}) do fs.remove(prev .. "/" .. n) end
    local moved = 0
    for _, n in ipairs(FE.runFiles()) do
      local data = fs.read(n) -- (mapped: the slot's file)
      if data and fs.write(prev .. "/" .. n, data) then fs.remove(n); moved = moved + 1 end
    end
    return moved
  end
  local oTitle = FE.drawTitle
  function FE:drawTitle(L)
    local r = oTitle(self, L)
    local okB, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
    local s = okB and Boot.active
    local st = self.st
    if s and self.host and self.host.plus == s and st and st.phase and st.phase >= 30 then
      M.stats.titles = M.stats.titles + 1
      local v = L and L.view or { x = 0, y = 0, w = love.graphics.getWidth(), h = love.graphics.getHeight() }
      love.graphics.push("all")
      love.graphics.origin()
      M.drawPlus(v.x + v.w * M.POS[1], v.y + v.h * M.POS[2], v.h * M.SIZE, 1)
      love.graphics.pop()
    end
    return r
  end
  return true
end

return M
