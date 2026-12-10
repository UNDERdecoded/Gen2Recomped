-- How many TMs, HMs and move tutors a Gen 2 cartridge has, read out of its
-- own code at import time.
--
-- The TM/HM pocket's drawing routine, TMHM_DisplayPocketItems, says both of
-- the first two numbers as immediates:
--
--   .loop2  inc c / ld a, c / cp NUM_TMS + NUM_HMS + 1 / jr nc, .NotTMHM
--   ...     ld a, [number] / cp NUM_TMS + 1 / jr nc, .HM
--
-- (Prism tests the counter before the `inc c` instead of after, with the
-- same `cp total + 1 / jr nc`.)  So the first `cp n / jr nc` in the routine
-- is the machine total and the second is the TM count.  TMHMMoves then lists
-- every machine and after them the tutor moves, closed by a zero byte
-- (CanLearnTMHMMove's `and a / jr z, .end`), which gives the tutor count.
--
-- A manifest constant stood in for this before, and one cartridge's was
-- wrong (its pocket has five more TMs than the constant said): five HMs
-- were named TMs, the HM moves came in as tutor slots, and the forget gate
-- protected the wrong moves.  Nothing here is a game's number -- every count
-- is read from the ROM, and nil comes back when the code is not the shape
-- described above, so the caller keeps its old defaults.
local M = {}

local OP_CP, OP_JR_NC = 0xFE, 0x30
M.SCAN_BYTES = 0x80   -- the two compares sit within the routine's first ~60

local function byte(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  if ok and type(b) == "number" then return b end
  return nil
end

-- every `cp n / jr nc, e` in the first SCAN_BYTES of the routine, in order
local function compares(x, s)
  local out = {}
  for i = 0, M.SCAN_BYTES - 3 do
    local a = byte(x, s.bank, s.address + i)
    if a == nil then break end
    if a == OP_CP and byte(x, s.bank, s.address + i + 2) == OP_JR_NC then
      out[#out + 1] = byte(x, s.bank, s.address + i + 1)
    end
  end
  return out
end

-- { tm = n, hm = n, tutor = n } or nil
function M.read(x)
  if not (x and x.rom and x.symbol) then return nil end
  local s = x:symbol("TMHM_DisplayPocketItems")
  local list = x:symbol("TMHMMoves")
  if not (s and list) then return nil end
  local cps = compares(x, s)
  if #cps < 2 then return nil end
  local total, tm = cps[1] - 1, cps[2] - 1
  if not (tm > 0 and total > tm and total < 0x100) then return nil end
  local entries = 0
  while entries < 0xFF do
    local b = byte(x, list.bank, list.address + entries)
    if b == nil or b == 0 then break end
    entries = entries + 1
  end
  if entries < total then return nil end
  return { tm = tm, hm = total - tm, tutor = entries - total }
end

-- cached on the extractor; `false` remembers a miss
function M.get(x)
  if x._gen2MachineCounts == nil then x._gen2MachineCounts = M.read(x) or false end
  return x._gen2MachineCounts or nil
end

return M
