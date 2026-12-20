-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 17: the effect-side start.dol addresses that differ from Colosseum's.
-- The effect SCALE function (Colosseum 0x801D9950, run by Fx2Import over its own instructions): XD's
-- counterpart is NOT FOUND this round (no fingerprint match; XD's effect code was rebuilt round the
-- sequence-index table) - nil = no size / move scale table (the players' scale 1).

local M = {}
M.SCALE_FN, M.SET_VEC, M.SCALE_VEC = nil, nil, nil
return M
