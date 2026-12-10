-- Round 121: a captured Link cannot be hurt (collision.c sub_08017F40: COLLISION_OFF on Link), and the Rupee Like's
-- capture keeps the handler's own conditions.
--
-- Found in play (round 120, Veil Falls $0A:00): a Rupee Like held Link and the port went on hurting him -- the Rupee
-- Like's own body every few frames and the Rock ChuChus next to it -- 30 health lost inside it while the Rupees
-- drained; the bot died there twice.  An A/B run this round (r121 out/rlab.txt): 2 health lost on every capture.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/collision.c sub_08017F40, src/enemy/rupeeLike.c sub_080296D8, ghini.c
-- sub_0803F6EC, enemy50 / likeLike release; checked against the USA build's behaviour):
--   * The capture handler (matrix handler 7: Link's body against a revealed Rupee Like, hit type $8D, or a Ghini /
--     Enemy50 / Like Like) captures only when PlayerCanBeMoved, Link is not Minish and not swimming; then it sets
--     PL_CAPTURED, mobility $80, positions Link, does COLLISION_OFF(Link), Link's iframes -1, the captor's -8, and
--     returns RESULT_COLLISION without CollisionDefault: the capture itself does no damage.  Otherwise it returns
--     RESULT_NO_COLLISION: no OnCollision, no damage.
--   * While captured nothing collides with Link (ENT_COLLIDE off); the captors' own drains are direct writes
--     (the Rupee Like's ModRupees every $41 frames, the Ghini's / Enemy50's ModHealth(-4)).
--   * The release (sub_080296D8 and the others) sets ENT_COLLIDE again, with the release's iframes ($A6 for the
--     Rupee Like).
-- PORT: the captors mark Link (p.rupeeLike, p.ghini, p.e50) in state "ext"; Player:hurt ignored that and the contact
--   loop's default damage (the matrix entry is a handler, so DEFAULT_TOUCH) landed on him.  Player:hurt is wrapped here
--   (as Portal105 does) to refuse while a captor holds him, and EnemyCoF3.rupeeCollision is wrapped so that a
--   swimming or Minish Link is neither taken nor hurt by the revealed Rupee Like's body.  The captors' drains use
--   Field:modStat, which this does not touch.  Listed in R27A.MODULES.
-- SIMPLIFIED: PlayerCanBeMoved's other states are not tested; Link's other entity collisions (pushing objects,
--   pickups) are not gated by the capture; only damage is.
local M = {}

function M.captured(pl)
  if not pl or pl.state ~= "ext" then return false end
  return pl.rupeeLike ~= nil or pl.ghini ~= nil or pl.e50 ~= nil
end

-- sub_08017F40's own test (the part the port models)
function M.canCapture(pl)
  return pl ~= nil and not pl.minish and not pl.swimming
end

do
  local Player = require("src.zelda.tmc.Player")
  if not Player._capture121 then
    Player._capture121 = true
    local hurt0 = Player.hurt
    M.hurt0 = hurt0
    Player.hurt = function(self, damage, sx, sy, ...)
      local refused = self.capRefused121
      self.capRefused121 = nil
      if M.captured(self) then return false end
      if refused and refused.x == sx and refused.y == sy then return false end -- RESULT_NO_COLLISION
      return hurt0(self, damage, sx, sy, ...)
    end
  end
  local C = require("src.zelda.tmc.EnemyCoF3")
  if C.rupeeCollision and not C._capture121 then
    C._capture121 = true
    local col0 = C.rupeeCollision
    M.rupeeCollision0 = col0
    C.rupeeCollision = function(E, e, fl)
      local k = fl and fl % 0x80
      if e.hitType ~= 0x8E and (k == 0 or k == 1) then
        local p = E.field and E.field.player
        if p and not M.canCapture(p) then
          p.capRefused121 = e -- the contact loop's damage right after this is refused too
          return
        end
      end
      return col0(E, e, fl)
    end
  end
end

return M
