-- The default PC box names, read from the routine that writes them (round 115).
--
-- A new game names its boxes in code: SetDefaultBoxNames (InitializeBoxes on
-- a cartridge that keeps its boxes in SRAM) points `ld de` at a short prefix
-- string, CopyName2s it into each name, backs over the terminator and prints
-- the box number after it.  The prefix is the cartridge's own text (case and
-- trailing space differ between cartridges), so it is read here and the
-- runtime writes `prefix .. n` -- the PC and a fresh save export then name
-- the boxes the way the cartridge would.
--
-- field.gen2BoxNames = { prefix = <decoded string> }, or nothing when the
-- routine is not this shape.
local M = {}

M.ROUTINES = { "SetDefaultBoxNames", "InitializeBoxes" }
M.SCAN_BYTES = 0x20
M.MAX_CHARS = 8          -- BOX_NAME_LENGTH - 1

local function byte(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  if ok and type(b) == "number" then return b end
  return nil
end

local function charmap(x)
  local ok, t = pcall(function() return x:readSourceTable("charmap") end)
  return ok and type(t) == "table" and t or nil
end

function M.read(x)
  if not (x and x.rom and x.symbol and x.textGlyph) then return nil end
  for _, label in ipairs(M.ROUTINES) do
    local s = x:symbol(label)
    if s then
      for i = 0, M.SCAN_BYTES - 3 do
        if byte(x, s.bank, s.address + i) == 0x11 then        -- ld de, nn
          local lo, hi = byte(x, s.bank, s.address + i + 1), byte(x, s.bank, s.address + i + 2)
          local addr = lo and hi and lo + hi * 256
          if addr and addr < 0x8000 then
            local bank = addr >= 0x4000 and s.bank or 0
            local cm, out = charmap(x), {}
            for k = 0, M.MAX_CHARS - 1 do
              local b = byte(x, bank, addr + k)
              if b == nil then return nil end
              local g = x:textGlyph(cm, b)
              -- the terminator, or any control code, ends the prefix
              if type(g) ~= "string" or g == "" or g == "@" or g:find("^{") then break end
              out[#out + 1] = g
            end
            local prefix = table.concat(out)
            if prefix ~= "" and prefix:find("%a") then return { prefix = prefix } end
            return nil
          end
        end
      end
    end
  end
  return nil
end

return M
