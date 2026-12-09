-- Round 118: PlayerItemBomb_Action1's remote check for every bomb lying on the ground, not only the remote ones.
--
-- CARTRIDGE BEHAVIOUR (src/playerItem/playerItemBomb.c, checked against the USA build's code):
--   * PlayerItemBomb_Action1 runs for every PLAYER_ITEM_BOMB in action 1 whatever its unk_68 (behaviour id):
--     IsItemEquipped(ITEM_REMOTE_BOMBS) -> the A / B mask; that button newly pressed -> timer 0, subtimer 1.
--     So a plain bomb placed before Belari's trade (its fuse still counting) goes off at once when the remote
--     button is pressed after the trade, and so does one already blinking (subtimer -> 1).
-- PORT: RemoteBombs117 runs the check from the remote bombs' own update; this module runs it, once a frame from
--   ItemsR26.frame (Player:update), for the other bombs (b.bomb, action 1, not remote117).  The bomb's next update
--   (Bombs.updateBomb: timer 0, subtimer 1 -> 0) sets it off, as the cartridge's update right after Action1 does.
--   Listed first in ItemsR26.MODULES so a module that owns the frame (swimming, the Boots ...) does not hide it;
--   it never returns true.
local M = {}

local function R117() return require("src.zelda.tmc.RemoteBombs117") end

-- the bombs the check runs for this frame
function M.plainBombs(f)
  local out = {}
  for _, e in ipairs(f.entities or {}) do
    if e.bomb and not e.deleted and e.action == 1 and not e.remote117 then out[#out + 1] = e end
  end
  return out
end

-- ItemsR26.frame hook
function M.frame(p, input)
  local f = p and p.field
  if not f or type(f.save) ~= "table" or not input or not input.pressed then return nil end
  if not R117().button(f) then return nil end
  for _, b in ipairs(M.plainBombs(f)) do R117().action1(f, b, input) end
  return nil
end

return M
