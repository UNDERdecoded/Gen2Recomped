-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CREDITS round 1 (cpcred1): THE NEW STORY ORDER's LINES. E13 THE COLLECTOR (Shadow MEW) and E14 (Shadow MEWTWO)
-- now come BEFORE the original story's credits (user 2026-12-26), so E13's lines may not lean on the post-game (E17's Umbral
-- Works and UMBRAL LENS, E2's Brask "again", the "remnant"). When the chapter was begun before the credits (the + flag
-- `e13.early`, set by quests/e13.lua) - or the credits have not rolled yet (the journal's hint before it starts) - these
-- lines replace the old ones; a save that reached E13 after the credits keeps the post-game lines. No data file's text is
-- edited: PlusContent.text is wrapped once at run time (CpiLore's pattern; a list row { index = n, line = s } replaces
-- one page, so CpiLore's own page swaps on the same keys still apply). All writing is ours. -- cpcred1

local M = {}
M.stats = { swapped = 0 }

M.LINES = {
  ["e13.offer_hint"] = "The AERIE's tracking log points at a sand-crawler west of R1's relay hut: the Collector has MEW aboard.", -- cpcred1: the wreck's log leads here
  ["e13.rui_flats"] = { index = 1, line = "That's it - the Collector's crawler. MEW is aboard. I can feel it." },
  ["e13.nix_bolt1"] = "Hey - you're the snag-machine kid! Not catching me!",
  ["e13.engine_brask"] = "And by the stair up: a CIPHER heavy in a grease-black coat.",
  ["e13.brask_intro"] = { index = 1, line = "So you're the kid knocking over CIPHER's carts." },
  ["e13.brask_intro#2"] = { key = "e13.brask_intro", index = 2, line = "Not here. The Collector pays CIPHER well for this crawler's cargo." },
  ["e13.brask_after"] = "CIPHER will hear about you. You'll see me again.",
  ["e13.vesk_intro"] = { index = 1, line = "The snag-machine thief. I told the Collector you would come." },
  ["e13.vesk_after"] = "The vault code is in the dark. You'll need a light.",
  ["e13.rui_keepers"] = { "The plates are too dark to read...", "Your SIGNAL LAMP, WES - shine it on them!" },
  ["e13.plate_lens"] = "In the SIGNAL LAMP's beam the grime thins, and letters show:",
  ["e13.thane_name"] = "QUARTERMASTER THANE",
  ["e13.thane_vault"] = "The Collector's guests don't usually get this far.",
  ["e13.tank_label"] = { "A plate on its base: 'AERIE SALVAGE - UNIT 150. CONTAINMENT FAILED.", "LAST SEEN: WEST, INTO THE GLASS STORMS.'" },
  ["e13.rui_done"] = { "He got away. But his crawler's dead in the sand,", "and MEW is safe with us. Now - SUBJECT 150." },
  ["lq17.thane_name"] = "QUARTERMASTER THANE",
  ["lq17.collector_intro"] = { index = 1, line = "Ah. The young man who stole a snag machine - and now stops my crawler." },
}

-- the swaps per full key (a key may carry several page swaps: "key#n" rows name their key)
local BY = nil
local function byKey()
  if BY then return BY end
  BY = {}
  for k, v in pairs(M.LINES) do
    local key = (type(v) == "table" and v.key) or k
    BY[key] = BY[key] or {}
    table.insert(BY[key], v)
  end
  return BY
end

-- pure: the line for (full key, original value)
function M.pick(full, orig)
  local list = byKey()[full]
  if not list then return orig end
  local out = orig
  for _, r in ipairs(list) do
    if type(r) == "string" then out = r
    elseif r.index then
      if type(out) == "table" then
        local copy = {}
        for i, v in ipairs(out) do copy[i] = v end
        copy[r.index] = r.line
        out = copy
      end
    else out = r end
  end
  return out
end

-- the new story's lines are on: E13 begun before the credits, or the credits not rolled yet (READ ONLY)
function M.on()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  local st = s and s.store
  if st then
    local ok, v = pcall(st.flag, st, "e13.early")
    if ok and v == true then return true end
  end
  local okT, ST = pcall(require, "src.colosseum.plus.PlusStoryText")
  if okT and ST.flag then return ST.flag(1144) == false end
  return false
end

function M.install()
  local C = require("src.colosseum.plus.PlusContent")
  if C._cpcred1 then return false end
  C._cpcred1 = true
  local orig = C.text
  C.text = function(c, ns, key, lang)
    local s, full = orig(c, ns, key, lang)
    if s ~= nil and full and byKey()[full] and M.on() then
      local alt = M.pick(full, s)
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
