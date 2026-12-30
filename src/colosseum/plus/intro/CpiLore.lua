-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro1): THE LORE LAYER (docs/colosseum/CPLUS_INTRO.md 2). Once a save has seen the
-- cinematic (or skipped it: the + flag `cpintro.lore`), the Mew / Mewtwo lines tell the AERIE story: Mewtwo and Mew were
-- caught by the Aerie's capture rig, turned Shadow aboard, brought the floating lab down into the deep desert; the
-- Collector salvaged Mew from the wreck; Captain VANE was the Aerie's own hunter. Saves that started before this keep
-- the old lines (the flag is clear there). No data file is edited: PlusContent.text is wrapped once at run time.
-- All writing is ours. -- cpintro1

local M = {}
M.FLAG = "cpintro.lore"
M.stats = { swapped = 0 }

-- ns.key -> new line (a list row: { index = n, line = s } replaces one page of a multi-page line)
M.LINES = {
  ["lq17.collector_intro"] = { index = 3, line = "Let me show you my finest piece - pulled from the wreck of the AERIE." },
  ["lq17.offer_hint"] = "The Collector keeps the SHADOW MEW from the AERIE's wreck in a glass case in his crawler's vault.",
  ["lq18.offer_hint"] = "Captain VANE - the AERIE's own hunter - has caged SHADOW MEWTWO in the Glass Labyrinth's heart.",
  ["lq18.vane_open"] = "SUBJECT 150 brought my AERIE down out of the sky. You want it? Fight it. Cage, release!",
  ["lq18.lq18_done"] = "SUBJECT 150 - MEWTWO - is free of the AERIE's people at last.",
  ["e14.rui_heart"] = "That's SUBJECT 150... MEWTWO. The one that brought down the AERIE. It's still dark, WES.",
  ["sq56.rui_dispatch"] = "A ship waiting out in a storm... Wes, it's the AERIE's people. The ones who made MEWTWO dark.",
}

-- pure: the line to show for (full key, original value, flag on?)
function M.pick(full, orig, on)
  if not on then return orig end
  local r = M.LINES[full]
  if r == nil then return orig end
  if type(r) == "table" then
    if type(orig) ~= "table" then return orig end
    local copy = {}
    for i, v in ipairs(orig) do copy[i] = v end
    copy[r.index] = r.line
    return copy
  end
  return r
end

local function flagOn()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  local st = s and s.store
  if not st then return false end
  local ok, v = pcall(st.flag, st, M.FLAG)
  return ok and v == true
end
M.flagOn = flagOn

function M.install()
  local C = require("src.colosseum.plus.PlusContent")
  if C._cpintro1 then return false end
  C._cpintro1 = true
  local orig = C.text
  C.text = function(c, ns, key, lang)
    local s, full = orig(c, ns, key, lang)
    if s ~= nil and full and M.LINES[full] and flagOn() then
      local alt = M.pick(full, s, true)
      if alt ~= s then
        M.stats.swapped = M.stats.swapped + 1
        local okG, PM = pcall(require, "src.colosseum.front.PlusMenu10")
        if okG and type(alt) == "string" and PM.gameText then alt = PM.gameText(alt) end
        s = require("src.colosseum.PlayerName").fix(alt) -- myname1
      end
    end
    return s, full
  end
  return true
end

return M
