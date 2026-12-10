-- PRISM: tables its own field routines read, gathered off the cartridge for
-- the runtime (src/script/Gen2HackParity.lua).  Called from RomExtractorGen2
-- for version 'prism' only.
local M = {}

M.extenders = {}

function M.fieldTables(x)
  local out = {}
  for _, f in ipairs(M.extenders) do
    local ok, k, v = pcall(f, x)
    if ok and k and v then out[k] = v end
  end
  return next(out) and out or nil
end

-- `varblocks <data>` (Script_varblocks -> VariableBlocks, 09:$64a2): a count,
-- then per entry
--   dw pos       low byte x, high byte y, in steps; the low BIT of each is
--                stolen: n = (y & 1) << 1 | (x & 1) is how many flags follow
--   n x dw flag  event flags, bit 15 negating; each adds one bit to an index,
--                first flag highest (`rl c`)
--   2^n x db     the block for each index ($FF leaves the block alone)
-- n = 0 is the list form: (dw flag, db block) pairs until a flag word whose
-- high byte is $FF, its low byte the default block.  GetBlockLocation turns
-- the step position into the block (x / 2, y / 2).
function M.varBlocks(x, bank, ptr)
  if type(ptr) ~= "number" or ptr < 0x4000 or ptr >= 0x8000 then return nil end
  local ok, out = pcall(function()
    local at = ptr
    local function byte()
      local v = x.rom:byte(bank, at)
      at = at + 1
      return v
    end
    local function flag(lo, hi)
      local v = lo + hi * 256
      return { flag = v % 0x8000, neg = v >= 0x8000 or nil }
    end
    local count = byte()
    if count < 1 or count > 64 then return nil end
    local entries = {}
    for i = 1, count do
      local l, h = byte(), byte()
      local n = (h % 2) * 2 + (l % 2)
      local e = { bx = math.floor(l / 2), by = math.floor(h / 2) }
      if n == 0 then
        e.list = {}
        for _ = 1, 32 do
          local lo, hi = byte(), byte()
          if hi == 0xFF then e.default = lo break end
          local f = flag(lo, hi)
          f.block = byte()
          e.list[#e.list + 1] = f
        end
      else
        e.flags = {}
        for k = 1, n do e.flags[k] = flag(byte(), byte()) end
        e.blocks = {}
        for k = 1, 2 ^ n do e.blocks[k] = byte() end
      end
      entries[i] = e
    end
    return { varblocks = entries }
  end)
  return ok and out or nil
end

local function str(x, from, to)
  local a, b = x:symbol(from), x:symbol(to)
  if not (a and b) or a.bank ~= b.bank then return nil end
  local n = b.address - a.address
  if n < 1 or n > 16 then return nil end
  local bytes = x.rom:bytes(a.bank, a.address, n)
  local cut = {}
  for _, v in ipairs(bytes) do
    if v == 0x50 then break end
    cut[#cut + 1] = v
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, cut, x:readSourceTable("charmap"))
  return ok and type(s) == "string" and s or nil
end

-- RemoveSecondPartyMember compares party mon 2's OT against this name
M.extenders[#M.extenders + 1] = function(x)
  local ot = str(x, "LaurelForestOTName", "LaurelForestOTNameEnd")
  if ot then return "laurelOt", ot end
end

-- CheckAsh (45:$7820): `ld bc, hScriptHalfwordVar / ld a, n / ld de, wAsh /
-- call CompareFunds` -- the counter's address and width, off the code
M.extenders[#M.extenders + 1] = function(x)
  local s = x:symbol("CheckAsh")
  if not s then return nil end
  if x.rom:byte(s.bank, s.address) ~= 0x01 or x.rom:byte(s.bank, s.address + 3) ~= 0x3E
     or x.rom:byte(s.bank, s.address + 5) ~= 0x11 then return nil end
  return "ash", { width = x.rom:byte(s.bank, s.address + 4),
                  address = x.rom:word(s.bank, s.address + 6) }
end

-- RespawnableEventMonFlags: one event flag per respawnable event mon, `dw`,
-- ended by $FFFF; DoRespawnableEventMonFlagAction indexes it by (id - 1)
M.extenders[#M.extenders + 1] = function(x)
  local s = x:symbol("RespawnableEventMonFlags")
  if not s then return nil end
  local list = {}
  for i = 0, 63 do
    local v = x.rom:word(s.bank, s.address + i * 2)
    if v == 0xFFFF then break end
    list[#list + 1] = v
  end
  if #list > 0 then return "respawnable", list end
end


-- round 110: the tables of the asm blocks Gen2PrismAsmBlocks ports
require("src.import.Gen2PrismAsmTables").register(M)
-- round 116: the happiness tutor's move table, threshold and texts
require("src.import.Gen2PrismTutor").register(M)
-- round 118: the park minigame, the QR code signs and smelting
require("src.import.Gen2PrismField118").register(M)
-- round 119: the park's catch / flee / START-menu timer rules, Prism's flee list
require("src.import.Gen2PrismField119").register(M)

return M
