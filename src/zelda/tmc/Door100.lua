-- Round 100: BOSS_DOOR ($39, bossDoor.c) type2 1 -- the door that shuts behind Link.
--
-- PORT GAP: Dungeon:bossDoorInit hid a type-2 = 1 door (types 4 - 7) and Dungeon:updateObject49 never ran boss doors,
-- so these doors never shut.  They are the doors at the far side of Dark Hyrule Castle's bridge ($8D:00, (136,280)
-- type 6) and at 3F $06 TRIPLE_DARKNUT's south doorway ((168,216) type 6, loaded with the three Dark Nuts by the
-- fight manager): on the cartridge Link is shut in with the Dark Nuts; in the port he could be knocked back out
-- through the open doorway (round 100: knocked to y 252, out of the fight).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/object/bossDoor.c)
--   * BossDoor_Init: flags2 (paramC low half) set -> deleted; flag (paramC high half) != 0 and set -> deleted;
--     type2 = type >> 2, unk_76 = type & 3 (the doorway's side), speed $300; type2 1 -> action 4, not drawn.
--   * BossDoor_Action4: sub_08083734(unk_76) -- Link past the doorway (side 0: y > door y + 13; 1: x < door x - 11;
--     2: y < door y - 8; 3: x > door x + 10) -> action 5, timer 12, drawn, direction = unk_76 * 8 ^ $10, the door
--     moved out by gUnk_081214F4[unk_76] ((0,-36) (36,0) (0,36) (-36,0)) and the three doorway tiles set to
--     SPECIAL_TILE_34 (sub_0808C500: solid).
--   * BossDoor_Action5: LinearMoveUpdate at $300 (3 px a frame) for 12 frames -> action 6: back on its spot, two FX_DASH,
--     SFX_10B.
--   * BossDoor_Action6: waits for its flag -> action 2 (the opening animation, SFX_185 every 4th frame) -> action 3:
--     moves 12 frames away and deletes itself; the doorway tiles back (sub_0808C5D0).
--   SIMPLIFIED: the two FX_DASH puffs and the opening animation's frames are not drawn (the door just leaves).
--
-- Hook: Dungeon.updateObject49 wrapped (guard Dungeon.door100Installed); Dungeon:bossDoorInit's object is used as it
-- is (e.dir, e.kind2, e.tx / e.ty, e.flag).  Listed in R27A.MODULES.  No game data here.
local bit = require("bit")
local bxor, lshift = bit.bxor, bit.lshift

local M = {}
M.OUT = { [0] = { 0, -36 }, [1] = { 36, 0 }, [2] = { 0, 36 }, [3] = { -36, 0 } } -- gUnk_081214F4
M.SPEED = 3 -- $300
M.SFX_SHUT, M.SFX_OPEN = 0x10B, 0x185
local DV = { [0] = { 0, -1 }, [8] = { 1, 0 }, [16] = { 0, 1 }, [24] = { -1, 0 } }

-- sub_08083734
function M.passed(e, p)
  local x, y = e.homeX100 or e.x, e.homeY100 or e.y
  if e.dir == 0 then return y + 13 - p.y < 0 end
  if e.dir == 1 then return p.x - (x - 11) < 0 end
  if e.dir == 2 then return p.y - (y - 8) < 0 end
  return x + 10 - p.x < 0
end

local function span(e)
  local dx, dy = (e.dir == 0 or e.dir == 2) and 1 or 0, (e.dir == 1 or e.dir == 3) and 1 or 0
  return { { e.tx - dx, e.ty - dy }, { e.tx, e.ty }, { e.tx + dx, e.ty + dy } }
end

-- one frame of a type2-1 boss door
function M.update(d, e)
  local p = d.field.player
  e.act100 = e.act100 or 4
  if not e.homeX100 then e.homeX100, e.homeY100 = e.x, e.y end
  local a = e.act100
  if a == 4 then
    if p and M.passed(e, p) then
      e.act100, e.timer100 = 5, 12
      e.hidden = false
      e.dir100 = bxor(lshift(e.dir, 3), 0x10)
      local o = M.OUT[e.dir]
      e.x, e.y = e.homeX100 + o[1], e.homeY100 + o[2]
      e.span = span(e)
      for _, t in ipairs(e.span) do d:block(t[1], t[2], e.layer, true) end
      e.closed = true
    end
  elseif a == 5 then
    local v = DV[e.dir100]
    e.x, e.y = e.x + v[1] * M.SPEED, e.y + v[2] * M.SPEED
    e.timer100 = e.timer100 - 1
    if e.timer100 == 0 then
      e.act100 = 6
      e.x, e.y = e.homeX100, e.homeY100
      d.field:sound(M.SFX_SHUT)
    end
  elseif a == 6 then
    if e.flag and d:check(e.flag) then
      e.act100, e.timer100 = 3, 12
      d.field:sound(M.SFX_OPEN)
    end
  elseif a == 3 then
    local v = DV[e.dir * 8] or DV[0]
    e.x, e.y = e.x + v[1] * M.SPEED, e.y + v[2] * M.SPEED
    e.timer100 = e.timer100 - 1
    if e.timer100 == 0 then
      for _, t in ipairs(e.span or {}) do d:block(t[1], t[2], e.layer, false) end
      e.closed = false
      e.deleted = true
    end
  end
end

function M.install()
  local D = require("src.zelda.tmc.Dungeon")
  if D.door100Installed then return end
  D.door100Installed = true
  local up0 = D.updateObject49
  function D.updateObject49(self, e, input)
    if e.door and e.bossDoor and e.kind2 == 1 and not e.deleted then return M.update(self, e) end
    return up0(self, e, input)
  end
end

M.install()

return M
