-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE MENU SCREENS' FILES AT IMPORT (round 4, cacheVersion 5). No love.* here.
--
-- The title's top menu, the name entry, the world map and the P*DA draw from
-- their archives' own 2D files: GTX textures (type 0x12, XdGtx decodes them at
-- run time), the 0x30 sets (XdSwf30) and camera DATs (type 0x18). They are kept
-- AS READ in the cache (the player's own disc; decoded where drawn):
--   data/generated/xd_ui4/<archive>/<name>.<type>
-- An entry with no name gets its position: "#<k>".
-- Written: xd_ui4.lua = { [archive] = { [name] = path }, order = { [archive] = { name, ... } } }

local U = {}

U.PATH = "data/generated/xd_ui4.lua"
U.DIR = "data/generated/xd_ui4/"
U.ARCHIVES = { title = true, name_entry_menu = true, worldmap = true, world_map = true, pda_menu = true }
U.ARCHIVES.fight_common = true -- xd5: the battle windows (uv_btl_* GTX, the 0x30 sets)
for _, a11 in ipairs({ "pocket_menu", "pcbox_menu", "waza_menu", "topmenu", "pcbox_pocket_menu" }) do U.ARCHIVES[a11] = true end -- xd11: the party / summary / bag, PC, move and top menus (their GTX, REL)
if os.getenv("XDRE42DISK") ~= "0" then U.ARCHIVES.battle_disk = true end -- xdre42 (cache 42, XD-POSTGAME-7): the BATTLE CD menu's files AS READ - GTX uv_str_disk_00/01 (the CD titles' pictures), uv_pkm_panel_02, the 0x30 sets disk_vs/clear/miss_00/01 (XDRE42DISK=0 = off)
U.TYPES = { [0x12] = "gtx", [0x30] = "p30", [0x18] = "cam", [0x1C] = "rel" } -- the world map's REL (its destination lists)

function U.collect(imp, fs, archive)
  if not U.ARCHIVES[archive] then return end
  imp.ui4 = imp.ui4 or { order = {} }
  local doc = imp.ui4
  doc[archive] = doc[archive] or {}
  doc.order[archive] = doc.order[archive] or {}
  for k, e in ipairs(fs.entries) do
    local ext = U.TYPES[e.fileType]
    if ext then
      local name = e.name
      if not name or name == "" or name == "(null)" then name = "#" .. k end
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then
        local rel = ("%s%s/%s.%s"):format(U.DIR, archive, name:gsub("[^%w_#%-]", "_"), ext)
        imp:_write(rel, s)
        doc[archive][name] = rel
        table.insert(doc.order[archive], name)
      end
    end
  end
end

function U.finish(imp)
  if not imp.ui4 then return end
  local Base = require("src.colosseum.ColosseumImport")
  imp:_write(U.PATH, "return " .. Base.serialize(imp.ui4) .. "\n")
end

return U
