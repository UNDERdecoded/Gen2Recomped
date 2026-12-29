-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: WEAPON / EXPLOSION EVENT HOOK (cptrail5). The cutscenes call M.emit at the moment a craft fires,
-- a projectile lands, a craft blows up, a tether snaps or a move sound cue plays, so a recorder (the trailer kit) can lay
-- matching sound effects under the rendered frames. In the game M.onFx is nil: M.emit returns at once (no allocation, no
-- state, nothing drawn or played) - exactly like CpcGait.onStep.
--   M.onFx = function(kind, sub, pos, size)   set by a recorder only
--     kind: "fire" (sub = missile|net|harpoon|torpedo|laser|cannon|pulse|shadow|volley), "impact" (sub = the same),
--           "explode" (sub = craft|drone|core|chain|far), "snap" (sub = tether), "se" (sub = the CpiAudio effect name)
--     pos : world position or nil; size: a rough scale (1 = a drone-sized blast)
--   M.emit(kind, sub, pos, size)
-- cptrail7: in the game M.live sends the events to CpcSfx7 (original synthesized effects, see below); kinds added by
--   cptrail7: "roar" / "special" / "faint" (sub = the legendary's species name: its attack / special move / faint),
--   "capture" (sub = the device: lattice|struggle|net|tether|pod|freeze), "burst", "lock", "lift", "thunder", "beam",
--   "whoosh", "mach" (press|cart), "steam", "debris" (rock|timber), "spark", "rumble".
-- Original code. -- cptrail5

local M = {}
M.onFx = nil
M.count = 0 -- (recorder runs / tests: events emitted while a hook was set)
-- cptrail7: THE GAME PLAYS THEM TOO. M.live (default on) sends every event to CpcSfx7 (original synthesized effects at the
-- game's SFX volume; "se" events skipped - the disc cue already plays). M.live = false silences it (tests / a recorder
-- that wants the hook only). Call sites test M.on() (true when a recorder hook or the game player wants events).
M.live = true
M.played = 0
function M.on() return M.onFx ~= nil or M.live == true end

function M.emit(kind, sub, pos, size)
  local f = M.onFx
  if f then
    M.count = M.count + 1
    pcall(f, kind, sub, pos, size or 1)
  end
  if M.live then -- cptrail7
    local Sfx = package.loaded["src.colosseum.plus.intro.CpcSfx7"]
    if Sfx == nil then local okR, mod = pcall(require, "src.colosseum.plus.intro.CpcSfx7"); Sfx = okR and mod or false; if not okR then package.loaded["src.colosseum.plus.intro.CpcSfx7"] = false end end
    if Sfx then local okP, r = pcall(Sfx.play, kind, sub, pos, size or 1); if okP and r then M.played = M.played + 1 end end
  end
end

return M
