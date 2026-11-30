-- Round 103: Vaati Reborn's eye hands the body its next action in the cartridge's update order.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc): UpdateEntities runs the enemy list first to last, i.e. in creation order --
-- VAATI_REBORN_ENEMY type 0 (the body) creates its eye (type 1) and then the six VAATI_BALLs in action 0, so each
-- frame runs body, eye, balls.  VaatiRebornEnemyType1PreAction (the eye's 72-frame open window ends) writes the body:
-- `parent->action = 1; parent->timer = 1; unk_74 = $F0 / $70` -- after the body's own update of that frame.  The
-- balls, later in the list, see action 1 that same frame (sub_080447E0: a ball in its teleport action 2 goes back to
-- action 1 only while the body is in action 1); on the next frame the body's action 1 turns $F0 / $70 into action 3
-- (the gather) and the balls follow it (sub_0804474C -> action 3, the spread draws the new balls).
-- PORT GAP: Field updates its entities last to first (a removal-safe loop), so the order was balls, eye, body: the
-- eye's write reached the body in the same frame, the body went 1 -> 3 at once, and balls still in action 2 never saw
-- action 1 -- they stayed hidden in action 2 for good while the body counted four balls (unk_80 4): the eye never
-- opened again and Vaati Reborn's third phase could not be finished.
-- Fix: what the eye writes into the body during its update (actions 1+, through a proxy parent) is held back and applied right after the body's own update
-- of that frame (as on the cartridge, where the body has already run); the balls see action 1 on the next frame.
-- No game data here.
--
-- Wraps BossVaati.update at require time (guard BossVaati.vaati103Installed); listed in R27A.MODULES.
local M = {}

M.REBORN = 0x4A
local NIL = {}

local function isBody(e) return e and e.id == M.REBORN and e.type == 0 and not e.vproj end
local function isEye(e) return e and e.id == M.REBORN and e.type == 1 and not e.vproj end
M.isBody, M.isEye = isBody, isEye

-- the eye's update sees its parent through a proxy: every write into the body is recorded (pa.pending103, in order)
-- and read back by the eye itself, the body keeps its values until its own update of this frame has run
function M.eyeUpdate(up0, E, e)
  local pa = e.parent
  if not isBody(pa) or pa.deleted or e.action == 0 then return up0(E, e) end
  local pend = pa.pending103 or { keys = {}, vals = {} }
  local proxy = setmetatable({}, {
    __index = function(_, k)
      local v = pend.vals[k]
      if v ~= nil then if v == NIL then return nil end return v end
      return pa[k]
    end,
    __newindex = function(_, k, v)
      if pend.vals[k] == nil then pend.keys[#pend.keys + 1] = k end
      if v == nil then pend.vals[k] = NIL else pend.vals[k] = v end
    end,
  })
  e.parent = proxy
  local ok, r = pcall(up0, E, e)
  if e.parent == proxy then e.parent = pa end
  if #pend.keys > 0 then pa.pending103 = pend end
  if not ok then error(r, 0) end
  return r
end

-- the body's update, then the eye's held-back writes of this frame
function M.bodyUpdate(up0, E, e)
  local r = up0(E, e)
  local pend = e.pending103
  if pend then
    e.pending103 = nil
    for _, k in ipairs(pend.keys) do local v = pend.vals[k] if v == NIL then e[k] = nil else e[k] = v end end
  end
  return r
end

function M.install()
  local ok, BV = pcall(require, "src.zelda.tmc.BossVaati")
  if not ok or type(BV) ~= "table" or BV.vaati103Installed then return end
  BV.vaati103Installed = true
  local up0 = BV.update
  BV.update = function(E, e)
    if isEye(e) then return M.eyeUpdate(up0, E, e) end
    if isBody(e) then return M.bodyUpdate(up0, E, e) end
    return up0(E, e)
  end
end
M.install()

return M
