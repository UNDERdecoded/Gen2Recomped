-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A SAVE BETWEEN TWO SCENES OF ONE ROOM VISIT, RESUMED THE DISC'S OWN WAY (pt_h2, playtest 2026-12-28: a soft lock).
-- PHENAC'S ARRIVAL (M1_out). The room's main loop runs, in order (read from the room's script by the kit's dumper, the
-- numbers only - no disc bytes here):
--   992 & !993 -> the arrival scene (Folly's battle sets 995 part-way; the scene sets 993 at its very end; it resumes:
--                 994 set skips its opening, 995 set skips the battle)
--   992 & !996 -> once Wes steps on the gate plane: the gate scene (sets 996 / 997) - its people are the arrival's
-- The room's SETUP places the gate's people only in its "992 & !993" branch (the arrival under way) or "!992" (a fresh
-- arrival); with 993 set and 996 clear it falls to the default town (no gate people). On the GameCube that state never
-- reaches a load (no save point, the exit is shut until 997). The port autosaves at rest (field/SaveRules43): after
-- the battle, a save + CONTINUE reloaded Phenac with 993 set, 996 clear - the gate scene began ("Please! We need your
-- help!") with nobody there, Wes held in the gate strip forever (exit, CORRA and 997 unreachable).
-- THE RULE (on the room's load, before the setup reads the flags; in memory, the next save keeps it): such a state is
-- rolled back to the disc's own resume point - 993 cleared. The setup then takes its "arrival under way" branch (the
-- gate's people placed), the arrival resumes past the battle (995 set: never fought twice; only its closing talk
-- plays again) and sets 993, and the gate scene runs as on the disc. Nothing is given or taken.
-- Idempotent: a state in order (993 clear, or 996 set) changes nothing. One log line per repair (room, flags).

local M = {}
M.ON = true
-- { room, all = flags that must be set, none = flags that must be clear, clear = flags rolled back }
M.RULES = {
  { id = "phenac_gate", room = "M1_out", all = { 992, 993 }, none = { 996, 997 }, clear = { 993 } },
}
M.stats = { rooms = 0, repaired = 0 }
M.log = {}

local function test(flags, id) local ok, v = pcall(flags.test, flags, id); return ok and v and true or false end

-- PURE: the rules that apply to this room under these flags
function M.plan(room, flags)
  local out = {}
  for _, r in ipairs(M.RULES) do
    if r.room == room then
      local ok = true
      for _, id in ipairs(r.all) do if not test(flags, id) then ok = false end end
      for _, id in ipairs(r.none) do if test(flags, id) then ok = false end end
      if ok then out[#out + 1] = r end
    end
  end
  return out
end

-- FieldScripts:loadRoom (after SceneChain2, before the setup)
function M.onRoomLoad(scripts, rec)
  if not M.ON then return nil end
  local flags = scripts and scripts.flags
  local room = rec and (rec.archive or rec.name)
  if not (flags and room) then return nil end
  M.stats.rooms = M.stats.rooms + 1
  local plan = M.plan(room, flags)
  for _, r in ipairs(plan) do
    for _, id in ipairs(r.clear) do flags:set(id, 0) end
    M.stats.repaired = M.stats.repaired + 1
    local line = ("%s %s: %s cleared - the scene resumes the disc's way"):format(room, r.id, table.concat(r.clear, " "))
    M.log[#M.log + 1] = line
    pcall(function() require("src.core.Logger").info("scene resume: %s", line) end)
  end
  return plan
end

return M
