-- Round 105: Vaati's Wrath's tennis balls and the Four Sword clones (v3TennisBallProjectile.c sub_080ACB40).
--
-- Why: the four eyes serve together (VaatiWrathType0Action9 sets all four eyes' timers), the balls fall 16 px apart
-- at 2 px a frame, and unk_7b must reach $F0 (all four sent back onto their eyes) before the first eye comes back:
-- the four Links of the split, one under each eye, swing together.  sub_080ACB40 sends a ball straight north only
-- when no other eye's ball has the same contactedEntity; on the cartridge each clone swings its own
-- PLAYER_ITEM_SWORD, so four Links make four different contactedEntities.  The port's clone swords are Link's box
-- at each clone (FourSword cloneSwords), and V:tennisHit took Link's swing (p.swordProbed) as the contacted entity
-- for every one of them: the second to fourth balls went off along their knockback direction, never back to their
-- eyes, so the split could not beat the second phase.
--
-- CARTRIDGE BEHAVIOUR (ported): the contacted entity of a clone's hit is that clone's sword for this swing (one token
-- per clone and per swing); Link's own hits keep his swing.  Two balls struck by the same Link (or clone) in one
-- swing still fly off sideways.
local M = {}

-- the contactedEntity for a ball the sword (Link's or a clone's) touches now
function M.contacted(f, p)
  local c = f and f.swordClone105
  local swing = p.swordProbed or p
  if not c then return swing end
  c.swordTok105 = c.swordTok105 or setmetatable({}, { __mode = "k" })
  local t = c.swordTok105[swing]
  if not t then t = { clone = c }; c.swordTok105[swing] = t end
  return t
end

do
  local V3 = require("src.zelda.tmc.BossVaati3")
  local V = V3.V
  if V and not V._tennis105 then
    V._tennis105 = true
    local hit0 = V.tennisHit
    V.tennisHit = function(self, s, box)
      local f = self.field
      local p = f.player
      local keep = p.swordProbed
      local tok = M.contacted(f, p)
      if tok ~= (keep or p) then p.swordProbed = tok end
      local ok, r = pcall(hit0, self, s, box)
      p.swordProbed = keep
      if not ok then error(r, 0) end
      return r
    end
  end
end

return M
