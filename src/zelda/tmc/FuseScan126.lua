-- Round 126: which scripted fusers run their fusion from their own script (Natives114.callsScriptFuse), done by the
-- script's control flow instead of a straight walk through the script region.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc, src/script.c): a script runs from its start; ScriptCommand_Jump ($03) and
-- ScriptCommand_JumpAbsolute ($07) always leave, the conditional jumps ($04 / $05 / $08 / $09) and the jump tables
-- ($06 relative, $0A absolute) may leave or fall through, the end word $FFFF stops the script.  A scripted fuser
-- fuses through its script only when a command it can reach is Call / CallWithArg sub_0807F650 (round 114).
-- PORT GAP: Natives114.callsScriptFuse walked command headers from the script's start for up to 400 commands, past
-- the end word and past every unconditional jump, so it read the scripts stored after the NPC's own one: a Call
-- sub_0807F650 in a later script made the NPC "script-fused" -- L then ran its talk branch and the fusion it offers
-- never opened.  Round 125 met it with Gina (NPC $43, script_Gina only talks; special-cased in Valley125).
-- FIX: the scan follows the script's flow (every reachable command, jump targets included, nothing past $FFFF or an
-- unconditional jump); Gina keeps Valley125's rule (gina.c fuses natively, before her script).  The command numbers
-- and the Call header layout are code constants (src/script.c gScriptCommands), not ROM data.
-- Listed in R27A.MODULES after Valley125.
local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = {}

M.A_FUSE = 0x0807F650
M.NPC_GINA = 0x43
M.CAP = 4000 -- commands visited per script at most (the scan answers false and logs when it gives up)
M.gaveUp = 0

local CALL, CALL_ARG = 0x0B, 0x0C
local JUMP, JUMP_IF, JUMP_IF_NOT, JUMP_TABLE = 0x03, 0x04, 0x05, 0x06
local JABS, JABS_IF, JABS_IF_NOT, JABS_TABLE = 0x07, 0x08, 0x09, 0x0A

local function s16(v) if v >= 0x8000 then return v - 0x10000 end return v end
local function trunc2(off) -- C's (s16) off / 2, in halfwords -> bytes
  local q = off >= 0 and math.floor(off / 2) or -math.floor(-off / 2)
  return q * 2
end

-- does a command reachable from `start` Call sub_0807F650?  (mem: Script.memory; returns found, visited, whether an
-- end word $FFFF is reachable)
function M.reaches(mem, start, target)
  target = target or M.A_FUSE
  if not (mem and start and start ~= 0) then return false, 0 end
  local seen, stack, n, ended = {}, { start }, 0, false
  while #stack > 0 do
    local ip = table.remove(stack)
    while ip and not seen[ip] do
      if n >= M.CAP then
        M.gaveUp = M.gaveUp + 1
        print(string.format("FuseScan126: gave up after %d commands from %X", n, start))
        return false, n, ended
      end
      if not mem:valid(ip) then break end
      seen[ip] = true
      n = n + 1
      local cmd = mem:u16(ip)
      if cmd == 0xFFFF then ended = true break end
      local op, size = band(cmd, 0x3FF), rshift(cmd, 10)
      if size == 0 then size = 1 end
      local nextIp = ip + 2 * size
      if (op == CALL or op == CALL_ARG) and size >= 3 and band(mem:u32(ip + 2), 0x7FFFFFFE) == target then
        return true, n, ended
      end
      if op == JUMP or op == JUMP_IF or op == JUMP_IF_NOT then
        stack[#stack + 1] = ip + 2 + trunc2(s16(mem:u16(ip + 2)))
        if op == JUMP then nextIp = nil end
      elseif op == JABS or op == JABS_IF or op == JABS_IF_NOT then
        stack[#stack + 1] = mem:u32(ip + 2)
        if op == JABS then nextIp = nil end
      elseif op == JUMP_TABLE then
        for i = 0, size - 2 do
          local at = ip + 2 + 2 * i
          stack[#stack + 1] = at + trunc2(s16(mem:u16(at)))
        end
      elseif op == JABS_TABLE then
        local i = 0
        while 2 * i + 1 < size do
          stack[#stack + 1] = mem:u32(ip + 2 + 4 * i)
          i = i + 1
        end
      end
      ip = nextIp
    end
  end
  return false, n, ended
end

function M.callsScriptFuse(f, e)
  if e.callsF650 ~= nil then return e.callsF650 end
  if e.kind == 7 and e.id == M.NPC_GINA then e.callsF650 = false return false end
  local ip = e.data and e.data.paramC
  local found = M.reaches(f and f.mem, ip)
  e.callsF650 = found and true or false
  return e.callsF650
end

function M.install()
  local N = require("src.zelda.tmc.Natives114")
  if N._s126 then return end
  N._s126 = true
  M.linear0 = N.callsScriptFuse -- the old walk (with Valley125's Gina rule when it loaded first)
  N.callsScriptFuse = M.callsScriptFuse
end

M.install()

return M
