-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 124, read off the player's ROM for field.gen2RomTables
-- (registered into src/import/Gen2RomTables.lua's `readers`).  Each reader
-- checks the routine's instruction shape first; a cartridge laid out another
-- way contributes nothing and the runtime keeps its previous path.
--
--   sprite124   the Magnet Train rider: the anim index the jumptable hands
--               InitSpriteAnimStruct (`ld a, n` -- or Crystal's `ld b, n`
--               male / female pair), that index's row in the anim object
--               table (`ld hl, table / add hl, de` x3 in _InitSpriteAnimStruct:
--               the first byte is the frameset), and the frameset's frames
--               out of the frame-data pointer table GetSpriteAnimFrame reads
--               (`ld hl, table / add hl, de / add hl, de`): oam set, duration
--               (bits 0-5) and the flip bits (6 = X, 7 = Y), up to the
--               restart / end command.  The engine shows a frame for its
--               duration + 1 frames (`and a / jr z, .next / dec [hl]`).
--   yen124      the money sign PrintNum writes: `bit 5, b|d` (PRINTNUM_MONEY)
--               and then `ld a, n / ld [hl+], a` in _PrintNum (Polished:
--               PrintHLNum).  GSC and Prism print $F0, Polished $EA -- and
--               Polished's charmap the port carries has no "¥" at all
--   evBerry124  Polished's LowerEVBerry: which items _DoItemEffect sends to
--               it, the EV it takes away (`sub n`) and the text label it
--               prints (`ld hl, text / call PrintText`)
--   prismBuf124 Prism's two string-buffer rules: ConvertMemToText (`cp n /
--               jr c / xor a / ld hl, base / ld bc, size`) puts the name in
--               buffer `base + n * size` (n below the cap, else 0), while
--               GetNthStringBuffer counts from its own base; and each
--               Script_* that ends in ConvertMemToText copies from the
--               `ld de, src` it loads first.  As slot numbers counted from
--               GetNthStringBuffer's base (slot 1).
-- Nothing here holds cartridge data.
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function sym(x, name)
  local ok, v = pcall(x.symbol, x, name)
  return ok and v or nil
end
local function symAny(x, names)
  for _, n in ipairs(names) do
    local s = sym(x, n)
    if s then return s, n end
  end
  return nil
end
local ANY = false
local function code(x, bank, a, want)
  for i, v in ipairs(want) do
    if v ~= false and byte(x, bank, a + i - 1) ~= v then return false end
  end
  return true
end
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then return from + i end
  end
  return nil
end
local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

-- the label at (bank, address), a text label preferred
local function labelAt(x, bank, a)
  local best
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[1]) == bank and tonumber(loc[2]) == a then
      if not best or (name:find("Text$") and not best:find("Text$"))
         or (best:sub(1, 1) == "_" and name:sub(1, 1) ~= "_") then
        best = name
      end
    end
  end
  return best
end

-- ------------------------------------------------- the train's rider
local function animIndices(x)
  local j = symAny(x, { "MagnetTrain_Jumptable.InitPlayerSpriteAnim", "MagnetTrain_Jumptable" })
  if not j then return nil end
  -- `ld d, y / ld a, [x] / ld e, a`, then the index
  local k = find(x, j.bank, j.address, 0x40, { 0x16, ANY, 0xFA, ANY, ANY, 0x5F })
  if not k then return nil end
  local p = k + 6
  for _ = 1, 24 do
    local op = byte(x, j.bank, p)
    if op == 0x3E and byte(x, j.bank, p + 2) == 0xCD then
      return { male = byte(x, j.bank, p + 1) }
    end
    if op == 0x06 then
      -- Crystal: `ld b, male ... ld b, female ... ld a, b / call`
      local f = find(x, j.bank, p + 2, 0x14, { 0x06, ANY })
      local call = f and find(x, j.bank, f + 2, 0x08, { 0x78, 0xCD })
      if call then return { male = byte(x, j.bank, p + 1), female = byte(x, j.bank, f + 1) } end
      return nil
    end
    p = p + 1
  end
  return nil
end

local function objectTable(x)
  for _, n in ipairs({ "_InitSpriteAnimStruct", "InitSpriteAnimStruct" }) do
    local s = sym(x, n)
    if s then
      -- `ld e, a / ld d, 0 / ld hl, table / add hl, de` x3
      local k = find(x, s.bank, s.address, 0x40, { 0x5F, 0x16, 0x00, 0x21, ANY, ANY, 0x19, 0x19, 0x19 })
      if k then return s.bank, word(x, s.bank, k + 4) end
    end
  end
  return nil
end

local function frameTable(x)
  local g = sym(x, "GetSpriteAnimFrame")
  if not g then return nil end
  local k = find(x, g.bank, g.address, 0x80, { 0x21, ANY, ANY, 0x19, 0x19, 0x5E, 0x23, 0x56 })
    or find(x, g.bank, g.address, 0x80, { 0x21, ANY, ANY, 0x19, 0x19, 0x2A, 0x56, 0x5F })
  if not k then return nil end
  return g.bank, word(x, g.bank, k + 1)
end

local function frameset(x, bank, framesAt, fs)
  local p = word(x, bank, framesAt + fs * 2)
  if not p or p < 0x4000 or p >= 0x8000 then return nil end
  local out = { frames = {} }
  for i = 0, 31 do
    local oam, d = byte(x, bank, p + i * 2), byte(x, bank, p + i * 2 + 1)
    if oam == nil then return nil end
    if oam >= 0xFC then
      out.command = oam
      out.restart = oam == 0xFE or nil
      break
    end
    if d == nil then return nil end
    out.frames[#out.frames + 1] = {
      oam = oam, duration = d % 0x40,
      xflip = math.floor(d / 0x40) % 2 == 1 or nil,
      yflip = d >= 0x80 or nil,
    }
  end
  if #out.frames == 0 or not out.command then return nil end
  return out
end

local function sprite124(x)
  local idx = animIndices(x)
  local ob, objects = objectTable(x)
  local fb, frames = frameTable(x)
  if not (idx and objects and frames and ob == fb) then return nil end
  local out = {}
  for _, who in ipairs({ "male", "female" }) do
    local n = idx[who]
    if n then
      local fs = byte(x, ob, objects + n * 3)
      local set = fs and frameset(x, fb, frames, fs)
      if set then
        set.anim, set.frameset = n, fs
        out[who] = set
      end
    end
  end
  if not out.male then return nil end
  return out
end

-- ------------------------------------------------------- money sign
local function yen124(x)
  for _, n in ipairs({ "_PrintNum", "PrintHLNum", "PrintNum" }) do
    local s = sym(x, n)
    if s then
      for i = 0, 0xE0 do
        local a = s.address + i
        if byte(x, s.bank, a) == 0xCB and (byte(x, s.bank, a + 1) == 0x68 or byte(x, s.bank, a + 1) == 0x6A) then
          local k = find(x, s.bank, a + 2, 0x10, { 0x3E, ANY, 0x22 })
          if k then return { code = byte(x, s.bank, k + 1) } end
        end
      end
    end
  end
  return nil
end

-- ------------------------------------------------- Polished EV berries
local function effectTable(x)
  local s = sym(x, "_DoItemEffect")
  if not s then return nil end
  local k = find(x, s.bank, s.address, 0x20, { 0x3D, 0x21, ANY, ANY, 0xEF })
  if k then return s.bank, word(x, s.bank, k + 2), 1 end
  local sj = sym(x, "StackJumpTable")
  if sj then
    k = find(x, s.bank, s.address, 0x20, { 0xCD, lo(sj.address), hi(sj.address) })
    if k then return s.bank, k + 3, 0 end
  end
  return nil
end

local function evBerry124(x)
  local b = sym(x, "LowerEVBerry")
  if not b then return nil end
  local bank, t, base = effectTable(x)
  if not (t and bank == b.bank) then return nil end
  local items = {}
  for item = 1, 255 do
    local p = word(x, bank, t + (item - base) * 2)
    if p == nil or p < 0x4000 or p >= 0x8000 then break end
    if p == b.address then items[#items + 1] = item end
  end
  if #items == 0 then return nil end
  -- `ld a, [hl] / sub n / jr nc / xor a`
  local k = find(x, b.bank, b.address, 0x30, { 0x7E, 0xD6, ANY, 0x30, ANY, 0xAF })
  if not k then return nil end
  local out = { items = items, amount = byte(x, b.bank, k + 2) }
  local pt = sym(x, "PrintText")
  if pt then
    local tk = find(x, b.bank, k, 0x30, { 0x21, ANY, ANY, 0xCD, lo(pt.address), hi(pt.address) })
    if tk then out.text = labelAt(x, b.bank, word(x, b.bank, tk + 1)) end
  end
  -- the refusals: `ld hl, text` at WontHaveAnyEffectMessage / CantUseOnEggMessage
  for key, label in pairs({ noEffectText = "WontHaveAnyEffectMessage", eggText = "CantUseOnEggMessage" }) do
    local s = sym(x, label)
    if s and byte(x, s.bank, s.address) == 0x21 then out[key] = labelAt(x, s.bank, word(x, s.bank, s.address + 1)) end
  end
  return out
end

-- ------------------------------------------------ Prism's string buffers
local SCRIPTS = {
  "Script_pokenamemem", "Script_itemtotext", "Script_mapnametotext", "Script_landmarktotext",
  "Script_trainertotext", "Script_name", "Script_trainerclassname", "Script_readmoney",
  "Script_readcoins", "Script_stringtotext",
}
local function prismBuf124(x)
  local c = sym(x, "ConvertMemToText")
  local n = sym(x, "GetNthStringBuffer")
  if not (c and n) then return nil end
  local k = find(x, c.bank, c.address, 0x10, { 0xFE, ANY, 0x38, ANY, 0xAF, 0x21, ANY, ANY, 0x01, ANY, ANY })
  local nk = find(x, n.bank, n.address, 0x08, { 0x21, ANY, ANY, 0x01, ANY, ANY })
  if not (k and nk) then return nil end
  local cap, base, size = byte(x, c.bank, k + 1), word(x, c.bank, k + 6), word(x, c.bank, k + 9)
  local nbase, nsize = word(x, n.bank, nk + 1), word(x, n.bank, nk + 4)
  if size ~= nsize or size == 0 or (base - nbase) % size ~= 0 then return nil end
  local function slot(addr) return (addr - nbase) % size == 0 and math.floor((addr - nbase) / size) + 1 or nil end
  local out = { cap = cap, dest = slot(base), sources = {} }
  for _, label in ipairs(SCRIPTS) do
    local s = sym(x, label)
    if s and s.bank == c.bank then
      -- the last `ld de, src` before the jump / fall-through into ConvertMemToText
      local src
      for i = 0, 0x28 do
        local a = s.address + i
        if a >= c.address and a <= c.address + 2 and src then break end
        if code(x, s.bank, a, { 0x11, ANY, ANY }) then
          local v = word(x, s.bank, a + 1)
          local nx = a + 3
          local op = byte(x, s.bank, nx)
          local into = false
          if (op == 0xC3 or op == 0xCD) and word(x, s.bank, nx + 1) == c.address then into = true end
          if op == 0x18 then
            local r = byte(x, s.bank, nx + 1)
            if nx + 2 + (r >= 128 and r - 256 or r) == c.address then into = true end
          end
          if nx == c.address then into = true end
          if into then src = v break end
        end
      end
      if src and slot(src) then out.sources[label] = slot(src) end
    end
  end
  if not (out.dest and next(out.sources)) then return nil end
  return out
end

-- ------------------------------------------------------ the status healers
-- GetItemHealingAction: GSC / Prism `ld a, [item] / ld hl, table / ld bc, 3`
-- over (item, party-menu text, status mask) rows to $FF; Polished `call
-- CheckItemParam` -- the item's own param IS the mask -- for the items
-- _DoItemEffect sends to HealStatusEffect
local function cures124(x)
  local g = sym(x, "GetItemHealingAction")
  if not g then return nil end
  local k = find(x, g.bank, g.address, 0x10, { 0x21, ANY, ANY, 0x01, 0x03, 0x00 })
  if k then
    local t, masks = word(x, g.bank, k + 1), {}
    for i = 0, 63 do
      local item = byte(x, g.bank, t + i * 3)
      if item == nil or item == 0xFF then break end
      masks[item] = byte(x, g.bank, t + i * 3 + 2)
    end
    if not next(masks) then return nil end
    return { mode = "table", masks = masks }
  end
  local cp = sym(x, "CheckItemParam")
  local h = sym(x, "HealStatusEffect")
  if cp and h and find(x, g.bank, g.address, 0x10, { 0xCD, lo(cp.address), hi(cp.address) }) then
    local bank, t, base = effectTable(x)
    if not (t and bank == h.bank) then return nil end
    local items = {}
    for item = 1, 255 do
      local p = word(x, bank, t + (item - base) * 2)
      if p == nil or p < 0x4000 or p >= 0x8000 then break end
      if p == h.address then items[#items + 1] = item end
    end
    if #items == 0 then return nil end
    return { mode = "param", items = items }
  end
  return nil
end

-- ------------------------------------------------------------- vitamins
-- VitaminEffect (Prism: _VitaminItem): `ld a, [hl] / cp cap / jr nc / add
-- a, n / ld [hl], a` on the stat exp's HIGH byte -- the refusal ceiling and
-- the gain, x 256.  (Polished's EV model is Gen2PolishedStats', not this.)
local function vitamin124(x)
  local s = symAny(x, { "VitaminEffect", "_VitaminItem" })
  if not s then return nil end
  local k = find(x, s.bank, s.address, 0x30, { 0x7E, 0xFE, ANY, 0x30, ANY, 0xC6, ANY, 0x77 })
  if not k then return nil end
  return { cap = byte(x, s.bank, k + 2) * 256, add = byte(x, s.bank, k + 6) * 256 }
end

-- ------------------------------------------------- the mart's money box
-- PlaceMoneyTopRight: `ld hl, MoneyTopRightMenuHeader / call CopyMenuHeader`;
-- the header's flags, then top / left / bottom / right in tiles.  Polished's
-- box starts a column further left than GSC's, room for seven digits.
local function moneyBox124(x)
  local s = sym(x, "PlaceMoneyTopRight")
  if not (s and byte(x, s.bank, s.address) == 0x21) then return nil end
  local h = word(x, s.bank, s.address + 1)
  local y1, x1, y2, x2 = byte(x, s.bank, h + 1), byte(x, s.bank, h + 2), byte(x, s.bank, h + 3), byte(x, s.bank, h + 4)
  if not (y1 and x1 and y2 and x2) or x2 < x1 or y2 < y1 or x2 > 19 or y2 > 17 then return nil end
  return { top = y1, left = x1, bottom = y2, right = x2 }
end

function M.register(T)
  T.readers.moneyBox124 = moneyBox124
  T.readers.vitamin124 = vitamin124
  T.readers.cures124 = cures124
  T.readers.sprite124 = sprite124
  T.readers.yen124 = yen124
  T.readers.evBerry124 = evBerry124
  T.readers.prismBuf124 = prismBuf124
end

M._sprite124, M._yen124, M._evBerry124, M._prismBuf124 = sprite124, yen124, evBerry124, prismBuf124
M._cures124, M._vitamin124, M._moneyBox124 = cures124, vitamin124, moneyBox124

return M
