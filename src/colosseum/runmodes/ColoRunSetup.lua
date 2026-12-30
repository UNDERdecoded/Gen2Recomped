-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- RUN MODES FOR A COLOSSEUM NEW GAME (the RunSetup screen of the Gen 1-5
-- engine, src/ui/RunSetup.lua, in Colosseum's own window art: ColoPanel).
-- Shown after the front end's NEW GAME YES (before the opening movie), and on
-- the field's first frame of a new game that skipped the front end (the
-- launcher's quick start, a COLOSSEUM+ NEW GAME slot).
--
--   M.panel(onDone(choice), onCancel|nil) -> ColoPanel
--   choice = { nuzlocke, giftsCount, nicknames, levelCap, noItems, random = { [key] = true } }
--
-- M.view(rm, opts) is the same rows for a running save (the P*DA's RUN RULES
-- page): the Nuzlocke rows are fixed once the run started, the randomizer's
-- may still be switched (its picks follow the save's seed, so OFF and ON again
-- brings the same POKeMON back).

local Panel = require("src.colosseum.runmodes.ColoPanel")
local Rnd = require("src.colosseum.runmodes.ColoRandom")
local Rules = require("src.colosseum.runmodes.ColoNuzRules")

local M = {}

M.NUZ_ROWS = {
  { key = "nuzlocke", label = "NUZLOCKE", help = "Keep one POKeMON per area. Fainted = gone for good." },
  { key = "giftsCount", label = "  GIFTS COUNT TOWARD THE AREA", help = "ON: a gift uses up its area like a snag. OFF: gifts are free." },
  { key = "nicknames", label = "  NICKNAMES", help = "Name every POKeMON you snag." },
  { key = "levelCap", label = "  LEVEL CAP", help = "EXP stops at the highest level on the foe's side." },
  { key = "noItems", label = "  NO ITEMS IN BATTLE", help = "The bag's items can't be used in battle (balls still can)." },
}

function M.defaultChoice()
  local c = { nuzlocke = false, random = {} }
  for k, v in pairs(Rules.DEFAULT_OPTS) do c[k] = v end
  return c
end

local function onoff(v) return v and "ON" or "OFF" end

-- the rows over a choice table c; fixedNuz = the Nuzlocke rows can't change (a running save)
function M.rows(c, fixedNuz, extra)
  local rows = {}
  for _, r in ipairs(M.NUZ_ROWS) do
    local key = r.key
    rows[#rows + 1] = { label = r.label, help = r.help,
      value = function() return onoff(c[key]) end,
      grey = function() return fixedNuz or (key ~= "nuzlocke" and not c.nuzlocke) end,
      run = function() c[key] = not c[key] end }
  end
  for _, e in ipairs(Rnd.CATALOG) do
    local key = e.key
    rows[#rows + 1] = { label = "RANDOM: " .. e.label, help = e.help,
      value = function() return onoff(c.random[key]) end,
      run = function() c.random[key] = not c.random[key] or nil end }
  end
  rows[#rows + 1] = { label = "RANDOMIZER: FULL", help = "Every randomizer option on.",
    run = function() c.random = Rnd.full() end }
  rows[#rows + 1] = { label = "RANDOMIZER: ALL OFF", help = "Every randomizer option off.",
    run = function() c.random = {} end }
  for _, r in ipairs(M.seedRows(c, fixedNuz, M.COLO_KEYS)) do rows[#rows + 1] = r end -- onlmods4
  for _, r in ipairs(extra or {}) do rows[#rows + 1] = r end
  return rows
end

-- onlmods4: PLAY WITH A FRIEND - the SEED CODE (seed + randomizer switches, SeedCode.encodeOrre) is copied
-- with A; PASTE SEED CODE reads a friend's code from the clipboard (NEW GAME only: a running save keeps
-- its seed). Same code = the same POKeMON; trades / battles / seeing each other never need it (only a
-- randomizer option that changes shared data would, SeedCode.ORRE_DATA_KEYS). Shared with XdRun.choiceRows.
-- allowed = the game's randomizer KEYS (a Colosseum code pasted into XD and the other way keep the rest).
M.COLO_KEYS = {} -- Colosseum's own switches (ColoRandom.KEYS also lists XD's "spots" for the link gate)
for _, e in ipairs(Rnd.CATALOG) do M.COLO_KEYS[e.key] = true end

function M.seedCodeOf(c)
  if type(c) ~= "table" then return nil end
  if c.seed == nil then c.seed = require("src.colosseum.runmodes.ColoRun").newSeed() end
  return require("src.runmodes.SeedCode").encodeOrre(c)
end

function M.copySeed(c)
  local code = M.seedCodeOf(c)
  local okC = code and love and love.system and love.system.setClipboardText and pcall(love.system.setClipboardText, code)
  c._seedNote = code and (okC and ("Copied " .. code .. ". Send it to a friend: same code = the same POKeMON.") or ("SEED CODE: " .. code)) or "No seed yet."
  return code
end

-- text = the clipboard (or a test's text); returns ok
function M.pasteSeed(c, allowed, text)
  local SC = require("src.runmodes.SeedCode")
  if text == nil then
    local okG, t = pcall(function() return love and love.system and love.system.getClipboardText and love.system.getClipboardText() end)
    text = okG and t or nil
  end
  local dec, why = SC.findInText(text or "", SC.decodeOrre)
  if not dec then c._seedNote = why or "No seed code found in the clipboard."; return false end
  SC.applyOrre(c, dec, allowed)
  c._seedNote = "Seed code set: " .. (SC.encodeOrre(c) or "?") .. ". Same code = the same POKeMON."
  return true
end

function M.seedRows(c, fixedNuz, allowed)
  return {
    { key = "seedcode", label = "SEED CODE", help = "Copy this save's SEED CODE (seed + randomizer switches) to play the same randomizer with a friend.",
      value = function() return M.seedCodeOf(c) or "-" end,
      run = function() M.copySeed(c) end },
    { key = "pasteseed", label = "PASTE SEED CODE", help = "Use a friend's SEED CODE from the clipboard (NEW GAME only).",
      value = function() return fixedNuz and "FIXED" or "PASTE" end,
      grey = function() return fixedNuz end,
      run = function() if not fixedNuz then M.pasteSeed(c, allowed) end end },
  }
end

function M.panel(onDone, onCancel)
  local c = M.defaultChoice()
  local rows = M.rows(c, false, {
    { label = "START", help = "Begin with these rules.", run = function(p) p:close(); onDone(c) end },
  })
  local p = Panel.new({
    title = "NEW GAME: RUN MODES",
    lines = function()
      local out = { "Choose the rules for this save. Nothing is ever deleted: the fallen stay in the record." }
      if c.nuzlocke then out[#out + 1] = "NUZLOCKE ON: one POKeMON of your choice per area; a fainted one is gone." end
      if Rnd.any(c.random) then out[#out + 1] = "RANDOMIZER ON: picks follow this save's seed." end
      if c._seedNote then out[#out + 1] = c._seedNote end -- onlmods4
      return out
    end,
    rows = rows,
    modal = onCancel == nil,
    onBack = function() if onCancel then onCancel() end end,
  })
  -- the cursor starts on START (A A A goes through as before)
  p.sel = #rows
  p.choice = c
  return p
end

-- a running save's page (P*DA RUN RULES): the record's lines (LEFT / RIGHT scroll them) and a few rows;
-- RUN OPTIONS... opens the switches (the Nuzlocke ones shown fixed, the randomizer's live).
-- opts = { lines = fn, spoiler = fn(panel), revive = fn(panel) | nil, push = fn(panel), onClose = fn }
function M.view(rm, opts)
  opts = opts or {}
  local c = { random = rm.random or {}, seed = rm.seed } -- onlmods4: the SEED CODE row shows the save's own seed
  for _, k in ipairs(Rules.OPTS) do c[k] = rm.opts and rm.opts[k] end
  c.nuzlocke = rm.nuzlocke
  local function sync() rm.random = next(c.random) and c.random or nil end
  local record
  local rows = {}
  rows[#rows + 1] = { label = "RUN OPTIONS...", help = "The rules of this save. The randomizer can still be switched; the NUZLOCKE rules are fixed.",
    run = function(p)
      local sub
      sub = Panel.new({ title = "RUN OPTIONS",
        lines = function() return { "NUZLOCKE rows are fixed once the run started. Randomizer picks follow the save's seed.", c._seedNote } end, -- onlmods4
        rows = M.rows(c, true, { { label = "BACK", run = function(q) q:close(); sync(); if opts.push then opts.push(record) end end } }),
        onBack = function() sync(); if opts.push then opts.push(record) end end })
      sub.sel = #M.NUZ_ROWS + 1
      if opts.push then opts.push(sub) end
    end }
  if opts.spoiler then rows[#rows + 1] = { label = "WRITE SPOILER LOG", help = "The randomized picks, into a text file in the save folder.", run = function(p) opts.spoiler(p) end } end
  if opts.revive then rows[#rows + 1] = { label = "KEEP PLAYING, NO RULES", help = "Every fallen POKeMON comes back; the rules are off for this save.", run = function(p) opts.revive(p) end } end
  rows[#rows + 1] = { label = "BACK", run = function(p) p:close(); sync(); if opts.onClose then opts.onClose() end end }
  record = Panel.new({
    title = rm.nuzlocke and "RUN RULES: NUZLOCKE" or "RUN RULES",
    lines = function() return opts.lines and opts.lines() or {} end,
    rows = rows,
    onBack = function() sync(); if opts.onClose then opts.onClose() end end,
  })
  record.choice = c
  return record
end

return M
