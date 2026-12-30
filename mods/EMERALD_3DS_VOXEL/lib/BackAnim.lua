-- e3ds27 / g3send1: EMERALD'S BACK ANIMATIONS now live in the base game,
-- src/pokemon/Gen3BackAnim.lua (the base battle plays them at every send-out,
-- with or without this mod).  This file only hands the IDLE TAUNTS
-- (lib/BattleTaunt.lua) that same module, so there is one copy of the port of
-- pokemon_animation.c.  On a launcher too old to have it: false, and the
-- taunts fall back to the cry alone, as on a cache without the back sets.   -- g3send1
local V = ...
local ok, core = pcall(require, "src.pokemon.Gen3BackAnim")
if ok and type(core) == "table" then return core end
if V and V.log then V.log("BackAnim: the launcher has no src/pokemon/Gen3BackAnim.lua (%s)", tostring(core)) end
return false
