-- Round 114: four of the nine script natives the round-113 scan left (Native.N), and the scripted fusers' own fusion path.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * roomInit.c sub_0804E864 (script_CutsceneOrchestratorLinksHouseBed: Ezlo's "rest?" by the bed in Link's room, YES,
--     the fade): Link at room + ($90, $38), sub_080751E8(1, 6, script_PlayerWakeAfterRest) -- PLAYER_SLEEP with the
--     a1 = 1 bed (BED_COVER type 0 running script_BedAtSimons, the capped animations, Bed104.lua) -- and ModHealth($A0).
--     script_PlayerWakeAfterRest waits for sync 2 (the orchestrator), fades in, wakes (DoPostScriptAction $14), sets
--     sync 1 (the orchestrator's last Ezlo line).  Its address follows the orchestrator's script in the ROM's script
--     block (data/scripts.s order: ...LinksHouseBed, PlayerWakeAfterRest, unused 08009E80, PlayerWakingUpInHyruleCastle
--     ($08009E88, Bed104.lua)).
--   * script.c sub_0807F650 (script_GoronPunching, script_Farmer): InitializeFuseInfo(entity, gUnk_08001A7C[fuserId]'s
--     three texts), controlMode = CONTROL_DISABLED.  On the cartridge an ENT_SCRIPTED fuser answers L itself: the
--     player code sets interactType 2 and the script's CheckInteractType jump table runs its fusion branch (FacePlayer,
--     sub_0807F650, UpdateFusion, then the NPC's own follow-up: the Goron's sub_0806948C / _0807E9DC, the farmer
--     Eenie's Farmers_MarkEenieFuserDoner).  The port's Fusers.tryFuse ran its own InitializeNPCFusion for every fuser
--     with a fuser id, so those scripts' follow-ups never ran (Eenie was never marked done).  Here a scripted fuser
--     whose script Calls sub_0807F650 gets interactType 2 instead and its script runs the fusion.
--   * script.c sub_0807FBB4 (script_CutsceneOrchestratorAfterToD, every frame until Link is PLAYER_NORMAL):
--     gPlayerState.mobility |= $80 -- the next frame's sub_080171F0 resets the active items and IsAbleToUseItem is
--     false while it is set: no item can start during that wait (Player:useItem refuses for that frame here).
--   * fourElements.c sub_080A0464 (script_PlayerGetElement): FindEntityByID(OBJECT, FOUR_ELEMENTS, 6) -> LookAt(Link,
--     its x, its y + $18) (the MoveTowardsTarget that follows walks Link under the element).
-- Already ported, not missing: sub_0807FBD4 (Takkuri72.lua registers it when the graveyard's crows load -- the scan
-- ran without that module).  Left: the intro's cutscene.c natives $08053634 / 648 / 67C / 68C (the port plays its own
-- intro, Legend94 / Story90).
-- Listed in R27A.MODULES.
local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = {}

M.A_BED, M.A_FUSE, M.A_MOBILITY, M.A_ELEMENT = 0x0804E864, 0x0807F650, 0x0807FBB4, 0x080A0464
M.SCRIPT_WAKE_AFTER_REST = 0x08009E58 -- script_PlayerWakeAfterRest
M.BED_X, M.BED_Y, M.BED_HEAL = 0x90, 0x38, 0xA0
M.FOUR_ELEMENTS = 0xAC
M.CALL_HEADER = 0x0C0B -- Call: 3 halfwords, command $0B

local N = require("src.zelda.tmc.Native").N
local function reg(addr, fn) if not N[addr] then N[addr] = fn end end

-- sub_0804E864
do
  local B = require("src.zelda.tmc.Bed104")
  B.SCRIPTS[M.SCRIPT_WAKE_AFTER_REST] = 6        -- a2
  B.AT_SIMONS[M.SCRIPT_WAKE_AFTER_REST] = true   -- a1 = 1: BED_COVER type 0, the capped animations
end
function M.bedRest(f)
  f:startIntro(M.SCRIPT_WAKE_AFTER_REST, M.BED_X, M.BED_Y)
  f:modStat("health", M.BED_HEAL)
end
reg(M.A_BED, function(f) M.bedRest(f) end)

-- sub_0807F650
function M.scriptFuse(f, e)
  local Fz = require("src.zelda.tmc.Fusers")
  local KM = require("src.zelda.tmc.KinstoneMenu")
  local a, b, c = Fz.texts(f.assets, e.fuserId or 0)
  KM.initFuse(f, e, a, b, c)
  f.fuseInfo.kinstoneId = e.fuser or 0
  f.fuseInfo.name = Fz.name(f.assets, e.fuserName)
end
reg(M.A_FUSE, function(f, e) M.scriptFuse(f, e) end)

-- does the entity's script Call sub_0807F650? (walks the command headers from the script's start)
function M.callsScriptFuse(f, e)
  if e.callsF650 ~= nil then return e.callsF650 end
  local mem = f.mem
  local ip = e.data and e.data.paramC
  local found = false
  if mem and ip and ip ~= 0 then
    for _ = 1, 400 do
      if not mem:valid(ip) then break end
      local cmd = mem:u16(ip)
      if cmd == M.CALL_HEADER and band(mem:u32(ip + 2), 0x7FFFFFFE) == M.A_FUSE then found = true break end -- a Thumb address (bit 0 set)
      local size = rshift(cmd, 10)
      if cmd == 0xFFFF or size == 0 then size = 1 end
      ip = ip + 2 * size
    end
  end
  e.callsF650 = found
  return found
end

do
  local Fz = require("src.zelda.tmc.Fusers")
  if not Fz._t114 then
    Fz._t114 = true
    local t0 = Fz.tryFuse
    Fz.tryFuse = function(field, e)
      local k = e.fuser
      if e.fuserId and e.script and not e.script.stopped and k and k >= 1 and k <= 100
         and #field.kinstone:pieces() > 0 and M.callsScriptFuse(field, e) then
        e.interactType = 2 -- the script's CheckInteractType -> its fusion branch -> sub_0807F650
        return true
      end
      return t0(field, e)
    end
  end
end

-- sub_0807FBB4
reg(M.A_MOBILITY, function(f)
  local p = f.player
  if p then p.mobility = bor(p.mobility or 0, 0x80); p.mobilityFrame = f.frame end
end)
do
  local P = require("src.zelda.tmc.Player")
  if not P._m114 then
    P._m114 = true
    local u0 = P.useItem
    P.useItem = function(self, item, button, input)
      local f = self.field
      if band(self.mobility or 0, 0x80) ~= 0 then
        if f and self.mobilityFrame and f.frame - self.mobilityFrame <= 1 then return false end
        self.mobility, self.mobilityFrame = 0, nil -- sub_080171F0: gPlayerState.mobility = 0
      end
      return u0(self, item, button, input)
    end
  end
end

-- sub_080A0464
local DIR_TABLE = require("src.zelda.tmc.RomTables").t("Script.DIR_TABLE")
function M.lookAt(e, ctx, x, y)
  local S = require("src.zelda.tmc.Script")
  ctx.unk19 = 8
  ctx.postScriptActions = bor(ctx.postScriptActions or 0, 2)
  ctx.condition = 0
  ctx.tx, ctx.ty = x, y
  local d = S.angleTo(x - e.x, y - e.y)
  e.angle = d
  e.animationState = bor(band(e.animationState or 0, 0x80), (DIR_TABLE and DIR_TABLE[rshift(d, 4)]) or 0)
end
reg(M.A_ELEMENT, function(f, e, ctx)
  for _, x in ipairs(f.entities or {}) do
    if x.kind == 6 and x.id == M.FOUR_ELEMENTS and not x.deleted then
      M.lookAt(e, ctx, x.x, x.y + 0x18)
      return
    end
  end
end)

return M
