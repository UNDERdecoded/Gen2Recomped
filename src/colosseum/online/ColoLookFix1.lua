-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MY LOOK'S PREVIEW, ALWAYS THE EDITED LOOK (look-fix round 1, user bug
-- 2026-12-22: "the preview often doesn't update until I cycle or press right
-- then left; sometimes it jumps back to the original look; hair colour
-- doesn't always work").
--
-- THE CAUSE.  Round 8 (ColoDress8) moved dressing into a per-frame queue and
-- wrapped ColoPresence.dressed: a look whose painted images are not cached
-- yet is QUEUED and the caller gets the undressed model + the whole-model
-- fallback tint, to be swapped in later by ColoDress8.swap.  The swap knows
-- the ghosts and Wes - not MY LOOK's preview (ColoOnline:drawLookPreview),
-- which cached that undressed result under the new look's key and never
-- dressed again.  So every NEW combination showed the fallback (one colour
-- over the whole model: the TOP colour hides a HAIR change; a SKIN-only look
-- has no fallback at all = the ORIGINAL model), and only a combination met
-- before (already painted: "press right, then left, then right again")
-- showed its real colours.
--
-- THE FIX.  The preview dresses STRAIGHT THROUGH (the unwrapped dresser: the
-- part map is built once per model, the paint is one model's textures), so
-- every press shows exactly the rows.  Only when a queued job is in the
-- middle of building that model's part map in slices (a ghost or Wes asked
-- first) does the preview wait - and it re-dresses for the CURRENT rows the
-- frame that map is done (previewStale); a result for rows that changed in
-- the meantime is never shown (the key is the rows' own signature).
-- No game data in this file.

local LF = {}

LF.stats = { sync = 0, waited = 0, redressed = 0, orphans = 0 }
LF.PENDING = "dressing"

local function LP() return require("src.colosseum.online.ColoLookParts") end
local function Pr() return require("src.colosseum.online.ColoPresence") end
local function D() return package.loaded["src.colosseum.online.ColoDress8"] end

-- is a queued job (ColoDress8) building or painting this model right now?
local function jobFor(file)
  local Dm = D()
  for _, j in ipairs(Dm and Dm.jobs or {}) do
    if j.m and j.m.rec and j.m.rec.file == file then return j end
  end
  return nil
end

-- the model's part map is being built in slices by a job (not done yet)
function LF.planBusy(f, m)
  if not (f and m and m.rec) then return false end
  local st = LP().state(f)
  local plan = st.plans[m.rec.file]
  if not plan or plan.done then return false end
  if jobFor(m.rec.file) then return true end
  -- a half-built map nobody is finishing (its job was dropped): start over
  st.plans[m.rec.file] = nil
  LF.stats.orphans = LF.stats.orphans + 1
  return false
end

-- the preview's dressing: model, colour, why-undressed (LF.PENDING = wait)
function LF.previewDress(f, m, parts)
  local P = Pr()
  local dress = P._dress8 or P.dressed -- the unwrapped one: no queue
  local clean = LP().clean(parts)
  if clean and LF.planBusy(f, m) then
    LF.stats.waited = LF.stats.waited + 1
    return m, LP().fallbackTint(clean), LF.PENDING
  end
  LF.stats.sync = LF.stats.sync + 1
  return dress(f, m, parts, nil)
end

-- after each preview dressing: a generation per result, and whether it is
-- the waiting stand-in (PENDING) for the rows `key` describes
function LF.noteResult(co, key, why)
  co.pvGen = (co.pvGen or 0) + 1
  co.pvPending = (why == LF.PENDING) and { key = key, gen = co.pvGen } or nil
end

-- a preview that waited for a part map: dress it again now that the map is
-- done -- only for the rows still on screen (a wait for rows the player has
-- already left is dropped: the new rows were dressed when they changed)
function LF.previewStale(co, f, m, key)
  local w = co and co.pvPending
  if not w then return false end
  if w.gen ~= co.pvGen or (key and w.key ~= key) then co.pvPending = nil return false end
  if LF.planBusy(f, m) then return false end
  LF.stats.redressed = LF.stats.redressed + 1
  return true
end

-- LOOK-FIX 2 (user, 2026-12-22): SAVING A LOOK SHOWS IT ON YOU.  Until now
-- MY LOOK only changed what the other players saw; Wes himself kept his own
-- model unless COLOSSEUM OPTIONS > WES WEARS was switched to MY LOOK as a
-- second step.  Now SAVE sets that switch: a look of your own (another person
-- or any part colour) -> WES WEARS = MY LOOK; Wes in his own colours (ALL
-- ORIGINAL + SAVE) -> HIS OWN.  The switch stays, so a player can still keep
-- the disc's Wes after saving a look.  ColoSelfLook asks the switch every
-- frame, so the field changes at once (no restart).
--
-- WHAT KEEPS WES (unchanged, ColoSelfLook's own rules): a scene that hides
-- the player hides the look with him; event rooms (rides) and battles draw
-- the disc's Wes (his battle / cutscene models and clips are the story's);
-- followers are their own actors and are not touched.

-- is this look anything but Wes as he is?
function LF.isOwnLook(look)
  if type(look) ~= "table" then return false end
  local Look = require("src.colosseum.online.ColoLook")
  local row = tonumber(look.c) or Look.PLAYER_ROW
  return row ~= Look.PLAYER_ROW or LP().clean(look.p) ~= nil
end

-- after MY LOOK's SAVE: WES WEARS follows the look; returns the new setting
function LF.afterSave(look)
  local on = LF.isOwnLook(look)
  pcall(function()
    local O = require("src.colosseum.online.ColoOptions")
    local o = O.online()
    if o.coloSelfLook ~= on then
      o.coloSelfLook = on
      O.save()
    end
  end)
  LF.stats.autoWear = on
  return on
end

return LF
