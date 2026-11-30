-- Round 101: the Four Sword's spiral beam comes from the spin attack, not from the plain swing.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/item/itemSword.c)
--   * The plain swing (stateID 1, sub_080754B8): a frame with frameSpriteSettings & 1 makes PLAYER_ITEM_SWORD_BEAM1
--     only with SKILL_SWORD_BEAM / SKILL_PERIL_BEAM (GetSwordBeam) -- never a spiral beam.
--   * The spin (stateID 4, sub_08075738), outside the Great Spin (sword_state & $10): a frame with
--     frameSpriteSettings & 1, sword_state & $80 clear and SKILL_FOURSWORD (the Four Sword in the inventory,
--     playerUtils.c) makes PLAYER_ITEM_SPIRAL_BEAM with animationState = Link's (animationState & 6) | $80.
-- PORT GAP: VaatiScripts.spiralCheck made the spiral beam on the plain swing's flagged frame (every Four Sword swing
-- shot one) and never during the spin.
-- Fix: VaatiScripts.spiralCheck replaced: Link's spin (SwordSkills p.ss.mode "spin", not great) with the frame's flag
-- bit 0 -> VaatiScripts.spawnSpiral.  Guard VaatiScripts.spiral101Installed.  No game data here.
local bit = require("bit")
local band = bit.band

local M = {}

function M.check(V, f)
  local p = f and f.player
  if not p then return end
  local ss = p.ss
  if p.state ~= "ext" or not ss or ss.mode ~= "spin" or ss.great then return end
  local v = f:inventory(6)
  if not (v == true or (type(v) == "number" and v >= 1)) then return end
  if band(p.anim and p.anim.flip or 0, 1) ~= 0 then V.spawnSpiral(f, p) end
end

function M.install()
  local ok, V = pcall(require, "src.zelda.tmc.VaatiScripts")
  if not ok or type(V) ~= "table" or V.spiral101Installed then return end
  V.spiral101Installed = true
  V.spiralCheck = function(f) return M.check(V, f) end
end

M.install()

return M
