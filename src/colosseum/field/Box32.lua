-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SNAGGED POKeMON PAST A FULL PARTY ARE KEPT (round 32).
-- Battle19.snagged puts a snag made with six in the party into st.box19 (the
-- PC's POKeMON storage is not ported); the field save (FieldShop:save) only
-- wrote the party, so such a POKeMON was gone after a reload (played: round
-- 32's PILOSWINE). The list goes to its own small file next to the field
-- state, as round 17's PC items do. Not the game's PC storage (still a gap).

local M = {}
M.FILE = "colosseum_box32.lua"
M.stats = { saved = 0, loaded = 0 }

function M.install(S)
  if not S or S._box32 then return end
  S._box32 = true
  local oSave, oLoad = S.save, S.load
  function S:save(...)
    local ok = oSave(self, ...)
    if love and love.filesystem and self.st then
      local w = pcall(love.filesystem.write, M.FILE, S.serialize({ version = 1, box = self.st.box19 or {} }))
      if w then M.stats.saved = M.stats.saved + 1 end
    end
    return ok
  end
  function S:load(...)
    local r = oLoad(self, ...)
    M.loadBox(self)
    return r
  end
end

-- read the kept list into a shop instance (once per load; the first room's install may come after the load)
function M.loadBox(shop)
  if not (shop and shop.st and love and love.filesystem) then return end
  shop._box32 = shop.st
  local ok, src = pcall(love.filesystem.read, M.FILE)
  local chunk = ok and type(src) == "string" and loadstring(src)
  if not chunk then return end
  setfenv(chunk, {})
  local ok2, doc = pcall(chunk)
  if ok2 and type(doc) == "table" and type(doc.box) == "table" then
    local list = {}
    for _, m in ipairs(doc.box) do if type(m) == "table" and type(m.species) == "number" then list[#list + 1] = m end end
    shop.st.box19 = #list > 0 and list or nil
    M.stats.loaded = M.stats.loaded + #list
  end
end

return M
