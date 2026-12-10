-- Round 138: the Gust Jar's grab rules per enemy (OnGrabbed subaction 0 and gustJarFlags) for the Keese.
--
-- PORT GAP: GustJar's CATCH list held KEESE ($08) -- the port caught a Keese at the jar's mouth and fired it.
-- keese.c: Keese_Initialize sets gustJarFlags = 1 (PL_JAR_SUCK) and Keese_OnGrabbed's subaction 0 (sub_08021DCC)
-- goes straight to subaction 2 -- no gustJarTolerance, no wiggle -- so the Keese is pulled at once and, at the
-- mouth (sub_0806F3E4), swallowed (SFX_EF) -> GenericDeath (Death138's swallowed row).  wisp.c and beetle.c's
-- subaction 0 also go straight to 2 (DIRECT below); their gustJarFlags are 1, which the port already had.
-- PORT: two anchored calls in GustJar (the CATCH test and grabbedUpdate's subaction 0).  Code constants only (the
-- enemy ids of include/enemy.h).
local M = {}

M.OFF = false -- tests / harness before-after runs: true = the round-137 rules
M.KEESE, M.WISP, M.BEETLE = 0x08, 0x34, 0x07
M.NOT_CAUGHT = { [M.KEESE] = true }                               -- gustJarFlags 1 (swallowed), not 2
M.DIRECT = { [M.KEESE] = true, [M.WISP] = true, [M.BEETLE] = true } -- subaction 0 -> 2

-- GustJar's CATCH test: caught (gustJarFlags 2) or swallowed
function M.catch(e, CATCH)
  if not M.OFF and M.NOT_CAUGHT[e.id] then return false end
  return CATCH[e.id] and true or false
end

-- grabbedUpdate's subaction 0: true = go straight to the pull (subaction 2)
function M.direct(e)
  return not M.OFF and M.DIRECT[e.id] == true
end

return M
