-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 5 (COLOSSEUM_PLUS.md 43.37): THE OUTPOST MENU'S HUB TAB - the Link Hub's BLUEPRINT BOARD as the
-- same rotating card grid as BAG / CRAFT / BUILD (outpost/OutpostCards). -- build5
--   chips: NEWEST, TOP (most downloaded), MINE (what you published: TAKE DOWN), PUBLISH (your own library: PUBLISH sends it).
--   SEARCH (the grid's box: / or CTRL+F, or a tap) asks the hub (name, author or a six-letter share code).
--   a card: the WHOLE BLUEPRINT as a 3D picture (outpost/OutpostBpThumb; the code is fetched as a preview when the card is
--   drawn), its name, BY <author>, the piece count, downloads; the DETAIL panel turns it and holds DOWNLOAD (into your
--   library, then PLACE it from the editor's BLUEPRINTS section) / REPORT.
-- Online off / no hub: one card that says so (and turns it on).

local On = require("src.colosseum.plus.outpost.OutpostOnline")

local M = {}
M.stats = { items = 0, downloads = 0, published = 0 }

local function toast(t) local ok, s = pcall(function() return require("src.colosseum.plus.outpost.Outpost").session() end); if ok and s and s.toast then s:toast(On.mask(t), 4) end end
local function thumbOf(bp, key) return function(f, size, spin) return require("src.colosseum.plus.outpost.OutpostBpThumb").canvas(f, bp, size, spin, key) end end

function M.items(f, chip, g)
  M.stats.items = M.stats.items + 1
  local out = {}
  local q = g and g.search or ""
  if g and g.searching then q = g.lastQ or "" else g.lastQ = q end -- (the hub is asked once the search is entered, not per letter)
  if not On.enabled() then
    g.empty = nil
    out[1] = { title = "ONLINE IS OFF", icon = "OFF", tags = q, detail = { "Shared blueprints and other players' outposts come from " .. On.hubName() .. ". Your own outpost is shared too while it is on." },
      action = { label = "TURN ONLINE ON", ok = os.getenv("POKEPORT_OUTPOST_OFFLINE") == nil, fn = function() On.setOn(true) end } }
    return out
  end
  if chip == "PUBLISH" then
    local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
    for _, e in ipairs(Lib.list()) do
      if e.kind == "saved" then
        local bp = Lib.load(e)
        if bp then
          local done = e.published
          out[#out + 1] = { title = bp.name, tags = q, thumb = thumbOf(bp, e.id),
            info = { { kind = "text", text = #bp.pieces .. " PCS" } }, badge = done and ("CODE " .. done) or nil,
            detail = { "From your library. PUBLISH puts it on " .. On.hubName() .. "'s board for every player (name, your name, its pieces - nothing else).",
                       done and ("SHARE CODE " .. done .. ": friends can type it in the search box.") or nil },
            action = { label = done and "PUBLISHED" or "PUBLISH", ok = not done and not e.publishing, fn = function()
              e.publishing = true
              On.publish(bp, function(r, why)
                e.publishing = nil
                if r then e.published = r.code; M.stats.published = M.stats.published + 1; toast(("PUBLISHED %s - SHARE CODE %s"):format(bp.name, r.code))
                else toast("NOT PUBLISHED: " .. tostring(why)) end
              end)
            end } }
        end
      end
    end
    g.empty = "Your library has no blueprints of your own yet: save one in the editor (BLUEPRINTS > SAVE)."
    return out
  end
  local sort = chip == "TOP" and "top" or "new"
  local b = On.browse({ q = q ~= "" and q or nil, sort = sort, mine = chip == "MINE" or nil })
  g.empty = b.pending and "ASKING THE LINK HUB..." or (b.why and ("NO ANSWER: " .. On.mask(b.why)) or (chip == "MINE" and "You have not published a blueprint yet (PUBLISH)." or "No blueprints here yet."))
  for _, e in ipairs(b.list or {}) do
    local code = e.code
    local c = On.bps[code]
    local have = On.downloaded[code]
    local it = { title = tostring(e.name), tags = q,
      info = { { kind = "text", text = "BY " .. tostring(e.author or "?") }, { kind = "text", text = tostring(e.n or 0) .. " PCS" } },
      badge = (e.dl or 0) > 0 and (e.dl .. " DL") or "NEW",
      detail = { ("BY %s  -  %d PIECES  -  %d DOWNLOADS"):format(tostring(e.author or "?"), e.n or 0, e.dl or 0), "SHARE CODE " .. code },
      thumb = function(ff, size, spin)
        local cc = On.bps[code]
        if cc and cc.bp then return require("src.colosseum.plus.outpost.OutpostBpThumb").canvas(ff, cc.bp, size, spin, "hub:" .. code) end
        if not (cc and (cc.pending or cc.why)) then On.fetchBp(code) end
        return nil
      end }
    if c and c.why then it.detail[#it.detail + 1] = "PREVIEW: " .. On.mask(c.why) end
    if chip == "MINE" then
      it.action = { label = "TAKE DOWN", ok = true, fn = function() On.unpublish(code, function(r, why) toast(r and ("TAKEN DOWN: " .. e.name) or ("NOT TAKEN DOWN: " .. tostring(why))); On.browse({ mine = true }, true) end) end }
    else
      it.action = { label = have and "IN YOUR LIBRARY" or "DOWNLOAD", ok = not have, fn = function()
        On.download(code, function(id, why)
          if id then M.stats.downloads = M.stats.downloads + 1; toast(("DOWNLOADED %s - PLACE IT FROM THE EDITOR'S BLUEPRINTS"):format(e.name)) else toast("NOT DOWNLOADED: " .. tostring(why)) end
        end)
      end }
      it.detail[#it.detail + 1] = "Something wrong with it? REPORT (R, pad BACK) tells the hub's moderation."
      it.action2 = { label = "REPORT", fn = function() if not e.reported then e.reported = true; On.report("bp", code); toast("REPORTED. Thank you - the Link Hub hides what enough players report.") end end }
    end
    out[#out + 1] = it
  end
  return out
end

return M
