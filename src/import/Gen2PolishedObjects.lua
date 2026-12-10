-- POLISHED CRYSTAL'S OBJECT KINDS AND IN-GAME TRADES, read off the cartridge.
--
-- Called from RomExtractorGen2 for version 'polishedcrystal' only, so Gold,
-- Silver, Crystal and Prism never reach this file.
--
-- TryObjectEvent (25:$53eb) dispatches on the object's kind through a table
-- of seven arms -- script, item ball, trainer, generic trainer, Pokemon,
-- command, script -- after `cp 8 / ret nc`.  Kind 7 indexes one entry past
-- the table, which is the `ret` at $000f: an object that answers nothing.
-- That is the shape of Rock Tunnel 2F's boulder pits, and the importer used to
-- hand each of them a text constant nothing ever resolved.
--
-- Two shared scripts in the home bank stand for "nothing to say" as well:
--   DoNothingScript (00:$2135)  `end` -- Snowtop Mountain's sailboats
--   ObjectEvent     (00:$2130)  `faceplayer / farjumptext _ObjectEventText`
-- The second really does speak: the cutscene-only actors (Silver in Victory
-- Road, the Navel Rock trio...) answer with that far line if reached.  Prism
-- names the line ObjectEventText and RomExtractorGen2 links it by symbol;
-- this build's symbol is `_ObjectEventText`, so the far pointer is read out
-- of ObjectEvent's own bytes instead.
--
-- A command object (kind 5) IS its own four-byte script.  `end` there is the
-- Pokecom Center's ice boulder, and `trade <n>` is an in-game trade NPC --
-- Violet's Onix house, Olivine's Tim, Blackthorn's Emy, Pewter and Route 14 --
-- which had neither a script nor a line and stood mute.
local M = {}

M.KIND_INERT = 7
M.KIND_SCRIPT = 0

function M.classify(x, kind, scriptAddress)
  if kind == M.KIND_INERT then return "silent" end
  if kind ~= M.KIND_SCRIPT then return nil end
  local nothing = x:symbol("DoNothingScript")
  if nothing and nothing.address == scriptAddress and scriptAddress < 0x4000 then
    return "silent"
  end
  local objectEvent = x:symbol("ObjectEvent")
  if objectEvent and objectEvent.address == scriptAddress and scriptAddress < 0x4000
     and not x:symbol("ObjectEventText") then
    local ok, bank, address = pcall(function()
      local at = objectEvent.address
      local op = x.rom:byte(0, at)
      if op == x:opcode("faceplayer") then
        at = at + 1
        op = x.rom:byte(0, at)
      end
      if op ~= x:opcode("farjumptext") then return nil end
      return x.rom:byte(0, at + 1), x.rom:word(0, at + 2)
    end)
    if ok and bank and address and address >= 0x4000 and address < 0x8000 then
      return "far", bank, address
    end
  end
  return nil
end

-- The pool script a command object's `trade <n>` runs: the command and the
-- `end` TryObjectEvent.command appends.  No faceplayer -- the cartridge's
-- NPCTrade does not turn the trader either.
function M.commandScript(x, pool, op, operand)
  if op ~= x:opcode("trade") or type(operand) ~= "number" then return nil end
  local label = string.format("POLISHED_TRADE_%02X", operand)
  if not pool.scripts[label] then
    pool.scripts[label] = { { "trade", operand }, { "end" } }
  end
  return label
end

-- The sprite byte GetMonSprite sends to .GrottoMon: the `cp n` whose `jr z`
-- lands on that label (05:$41c8 `cp $f4 / jr z, .GrottoMon` on this build).
function M.grottoSpriteByte(x)
  if x._grottoSpriteByte ~= nil then return x._grottoSpriteByte or nil end
  x._grottoSpriteByte = false
  local s, target = x:symbol("GetMonSprite"), x:symbol("GetMonSprite.GrottoMon")
  if s and target then
    for at = s.address, s.address + 0x30 do
      if x.rom:byte(s.bank, at) == 0xFE and x.rom:byte(s.bank, at + 2) == 0x28 then
        local rel = x.rom:byte(s.bank, at + 3)
        if at + 4 + (rel >= 128 and rel - 256 or rel) == target.address then
          x._grottoSpriteByte = x.rom:byte(s.bank, at + 1)
          break
        end
      end
    end
  end
  return x._grottoSpriteByte or nil
end

-- An overworld Pokemon whose text pointer is ClearText (a bare terminator in
-- the home bank): TryObjectEvent.pokemon builds `showcrytext <ptr>, species,
-- form`, so the cry is what the player gets.  Species and form are the map
-- object's radius and sight bytes (MAPOBJECT offsets 5 and 9).
function M.cryScript(x, pool, species, form)
  if type(species) ~= "number" or species == 0 then return nil end
  local label = string.format("POLISHED_CRY_%02X_%02X", species, form or 0)
  if not pool.scripts[label] then
    pool.scripts[label] = { { "cry", species }, { "end" } }
  end
  return label
end

-- NPCTrades (3F:$53af), THIRTY-THREE bytes a row: GetTradeAttribute is
-- `ld bc, $21 / rst AddNTimes`.  Field offsets are the `e` values NPCTrade,
-- DoNPCTrade and GetTradeMonNames pass in:
--   $00 dialog set           $01 wanted species, $02 its form byte
--   $03 offered species, $04 its form byte ($20 = species above 255)
--   $05 nickname, 11 bytes   $10 DVs, three bytes (one nibble per stat)
--   $13 personality, 2 bytes $15 held item
--   $16 OT ID, low byte first (Trade_CopyTwoBytesReverseEndian from $17)
--   $18 OT name, 8 bytes     $20 the gender the wanted mon must be
-- NPCTrade itself never calls a gender check on this build, so the last byte
-- is kept but the runtime reads it the same way it reads Crystal's.
-- TradeTexts is Crystal's shape (`kind * 8 + set * 2`), so the lines are read
-- exactly as for Crystal.
local ROW = 0x21
local EXT_SPECIES = 0x20

local function speciesId(byte, form)
  local id = byte + ((math.floor((form or 0) / EXT_SPECIES) % 2 == 1) and 256 or 0)
  return string.format("SPECIES_%03d", id)
end

local function name(x, bank, at, len, charmap)
  local bytes = {}
  for i = 0, len - 1 do
    local b = x.rom:byte(bank, at + i)
    if b == 0x53 or b == 0x50 then break end
    bytes[#bytes + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes, charmap)
  return ok and type(s) == "string" and s or ""
end

function M.npcTrades(x)
  local sym = x:symbol("NPCTrades")
  local textSym = x:symbol("TradeTexts")
  if not (sym and textSym and x.rom) then return nil end
  if textSym.bank ~= sym.bank or textSym.address <= sym.address then return nil end
  local count = math.floor((textSym.address - sym.address) / ROW)
  if count < 1 or count > 16 then return nil end
  local charmap = x:readSourceTable("charmap")
  local out = { trades = {}, texts = {}, layout = "polished" }
  local ok = pcall(function()
    local sets = 1
    for index = 0, count - 1 do
      local at = sym.address + index * ROW
      local r = x.rom:bytes(sym.bank, at, ROW)
      local dv1, dv2, dv3 = r[0x10 + 1], r[0x11 + 1], r[0x12 + 1]
      out.trades[index + 1] = {
        dialog = r[1],
        give = speciesId(r[2], r[3]),
        giveForm = r[3],
        get = speciesId(r[4], r[5]),
        getForm = r[5],
        nickname = name(x, sym.bank, at + 0x05, 11, charmap),
        -- Polished packs a DV per nibble across three bytes (HP/Atk, Def/Spe,
        -- SAt/SDf); `dvs` is rebuilt in Crystal's (Atk/Def, Spe/Spc) shape the
        -- runtime reads, and `rawDvs` keeps the cartridge's three bytes
        dvs = { (dv1 % 16) * 16 + math.floor(dv2 / 16), (dv2 % 16) * 16 + math.floor(dv3 / 16) },
        rawDvs = { dv1, dv2, dv3 },
        personality = { r[0x13 + 1], r[0x14 + 1] },
        item = r[0x15 + 1] ~= 0 and string.format("ITEM_%03d", r[0x15 + 1]) or nil,
        otId = r[0x16 + 1] + r[0x17 + 1] * 256,
        ot = name(x, sym.bank, at + 0x18, 8, charmap),
        gender = 0,
        wantGender = r[0x20 + 1],
      }
      sets = math.max(sets, r[1] + 1)
    end
    sets = math.min(sets, 4)
    local kinds = { "offer", "declined", "wrongMon", "thanks", "afterTrade" }
    for kind, key in ipairs(kinds) do
      local lines = {}
      for set = 0, sets - 1 do
        local pointer = x.rom:word(textSym.bank, textSym.address + (kind - 1) * 8 + set * 2)
        local text = x:decodeGen2TextAt(textSym.bank, pointer, charmap, true)
        lines[set + 1] = type(text) == "string" and text or ""
      end
      out.texts[key] = lines
    end
    for key, names in pairs({ cable = { "ConnectLinkCableText", "NPCTradeCableText" },
                              tradedFor = { "TradedForText" } }) do
      for _, n in ipairs(names) do
        local s = x:symbol(n)
        if s then
          local text = x:decodeGen2TextAt(s.bank, s.address, charmap, true)
          if type(text) == "string" then out.texts[key] = text end
          break
        end
      end
    end
  end)
  if not ok or not out.trades[1] then return nil end
  return out
end

-- ---------------------------------------------------------------------------
-- FIELD TABLES the hack's own routines read, gathered for the runtime
-- (Gen2HackParity).  Every value comes off the cartridge; a routine whose
-- bytes do not look the way this build's do contributes nothing.
-- ---------------------------------------------------------------------------

local function code(x, symbolName, offset, expect)
  local s = x:symbol(symbolName)
  if not s then return nil end
  local ok, b = pcall(function() return x.rom:byte(s.bank, s.address + offset) end)
  if not ok then return nil end
  if expect and b ~= expect then return nil end
  return b, s
end

local function bytesBetween(x, from, to, max)
  local a, b = x:symbol(from), x:symbol(to)
  if not (a and b) or a.bank ~= b.bank then return nil end
  local n = b.address - a.address
  if n < 1 or n > (max or 1024) then return nil end
  local ok, list = pcall(function() return x.rom:bytes(a.bank, a.address, n) end)
  return ok and list or nil
end

-- an event flag tested as `ld hl, <byte> / bit n, [hl]`
local function eventAt(x, address, bitOp)
  local base = x:symbol("wEventFlags")
  if not (base and address and bitOp) then return nil end
  if bitOp < 0x40 or bitOp > 0x7F then return nil end
  local bit = math.floor((bitOp - 0x40) / 8)
  return (address - base.address) * 8 + bit
end

-- VERMILION GYM'S TRASH CANS.  SampleVermilionGymTrashCans (10:$74d6) draws
-- the first can from the low nibble of Random (1..15, minus one) and the
-- second from AdjacencyTable[can * 4 + (high nibble & 3)];
-- CheckVermilionGymTrashCan turns the faced tile into a can index as
-- `(x - xBias) / 2 + (y - yBias) / 2 * 5` and reads the first-switch event
-- off `ld hl, wEventFlags + n / bit b, [hl]`.
local function trashCans(x)
  local adjacency = bytesBetween(x, "SampleVermilionGymTrashCans.AdjacencyTable",
                                 "CheckVermilionGymTrashCan", 64)
  if not adjacency then return nil end
  local xBias = code(x, "CheckVermilionGymTrashCan.ConvertCoordsToTrashCan", 2)
  local subX = code(x, "CheckVermilionGymTrashCan.ConvertCoordsToTrashCan", 1, 0xD6)
  local yBias = code(x, "CheckVermilionGymTrashCan.ConvertCoordsToTrashCan", 8)
  local subY = code(x, "CheckVermilionGymTrashCan.ConvertCoordsToTrashCan", 7, 0xD6)
  local ldhl, s = code(x, "CheckVermilionGymTrashCan", 7, 0x21)
  if not (subX and subY and ldhl) then return nil end
  local event = eventAt(x, x.rom:word(s.bank, s.address + 8), x.rom:byte(s.bank, s.address + 11))
  if not event then return nil end
  return { adjacency = adjacency, xBias = xBias, yBias = yBias,
           -- GetFacingTileCoord answers in wXCoord + 4 units
           border = 4, firstEvent = event }
end

function M.fieldTables(x)
  local out = {}
  local ok, v = pcall(trashCans, x)
  if ok and v then out.trashCans = v end
  M.extend(x, out)
  return next(out) and out or nil
end

-- later sections append themselves here
M.extenders = {}

local function hex(bank, address) return string.format("%02X:%04X", bank, address) end

-- THE LAYERED BRIDGES (Route 24, Yellow Forest, Rugged Road, Cerulean Cave).
--
-- `<Map>_OverheadBridgeAsm` / `_UnderfootBridgeAsm` are nothing but block
-- pokes -- `ld hl, wOverworldMapBlocks + n / ld [hl], block`, a dozen times,
-- then `jp BufferScreen` -- swapping the bridge column between the version
-- the player walks UNDER and the one they walk ON.  The map's tile callback
-- picks one off the map's scene, and the trigger strips at each end run the
-- other routine and then an inline `xor a` / `ld a, 1` that falls into
-- `<Map>_FinishBridge`: `ld [wWalkingOnBridge], a / ld [w<Map>SceneID], a`.
-- Offsets are kept raw; the runtime turns them into block coordinates with
-- the map's own width (the buffer is width + 6 blocks wide, 3 of border).
-- Route 47 spells it a little differently: its pokes are local labels
-- (`Route47TileScript.overhead_asm`) and each trigger's inline block is the
-- pokes AND the finish in one -- `ld hl, ... / ld [hl], ...` then `xor a` or
-- `ld a, 1` into Route47_FinishBridge.  `allowTail` returns where the pokes
-- stopped so the caller can read that tail.
local function blockPokes(x, bank, address, allowTail)
  local base = x:symbol("wOverworldMapBlocks")
  if not base then return nil end
  local out, at = {}, address
  for _ = 1, 64 do
    local op = x.rom:byte(bank, at)
    if op == 0x21 and x.rom:byte(bank, at + 3) == 0x36 then
      local target = x.rom:word(bank, at + 1)
      local off = target - base.address
      if off < 0 or off > 0x600 then return nil end
      out[#out + 1] = { off, x.rom:byte(bank, at + 4) }
      at = at + 5
    elseif op == 0xC3 or op == 0xC9 then
      return #out > 0 and out or nil
    elseif allowTail and #out > 0 and (op == 0xAF or op == 0x3E) then
      return out, at
    elseif allowTail and #out > 0 and op == 0x18 then
      -- `jr Route47_Finish<Overhead|Underfoot>Bridge`: the `xor a` / `ld a,
      -- 1` is over there
      local rel = x.rom:byte(bank, at + 1)
      return out, at + 2 + (rel >= 128 and rel - 256 or rel)
    else
      return nil
    end
  end
  return nil
end

local function bridgeFinish(x, bank, address)
  local onBridge = x:symbol("wWalkingOnBridge")
  if not onBridge then return nil end
  local at = address
  local value
  local op = x.rom:byte(bank, at)
  if op == 0xAF then value, at = 0, at + 1
  elseif op == 0x3E then value, at = x.rom:byte(bank, at + 1), at + 2
  else return nil end
  if x.rom:byte(bank, at) == 0x18 then
    local rel = x.rom:byte(bank, at + 1)
    at = at + 2 + (rel >= 128 and rel - 256 or rel)
  end
  local out = { value = value }
  for _ = 1, 4 do
    if x.rom:byte(bank, at) ~= 0xEA then break end
    local target = x.rom:word(bank, at + 1)
    if target == onBridge.address then out.onBridge = value
    else out.scene = value end
    at = at + 3
  end
  if out.scene == nil and out.onBridge == nil then return nil end
  return out
end

-- HIDDEN GROTTOES (engine/events/hidden_grottoes.asm on the cartridge).
--
--   HiddenGrottoData         11 bytes a grotto: the warp back on the map it
--                            sits on, its rare item, its level, then four
--                            (species, form) pairs
--   HiddenGrottoPokemonIndexes / HiddenGrottoItems / HiddenGrottoHiddenItems
--                            `db total` then (weight, value) pairs walked by
--                            GetHiddenGrottoTableEntry; item $FF = the rare one
--   wHiddenGrottoContents    3 bytes a grotto (kind, value, form), cleared by
--                            TryResetHiddenGrottoes once a day -- its `ld bc,
--                            n` is the table size, so n / 3 is the count
--   the first-visit event    `ld hl, wEventFlags + n / bit b, [hl]`: until it
--                            is set the grotto always holds a Pokemon
--   BadgeBaseLevels          SetBadgeBaseLevel's row per badge count, which
--                            AdjustLevelForBadges adds to a level >= $65
local function weighted(x, name)
  local s = x:symbol(name)
  if not s then return nil end
  local total = x.rom:byte(s.bank, s.address)
  local out, at, sum = { total = total }, s.address + 1, 0
  for _ = 1, 32 do
    local w = x.rom:byte(s.bank, at)
    out[#out + 1] = { w, x.rom:byte(s.bank, at + 1) }
    sum = sum + w
    at = at + 2
    if sum >= total then break end
  end
  return out
end

local function grottoes(x)
  local dataSym = x:symbol("HiddenGrottoData")
  local reset, rs = code(x, "TryResetHiddenGrottoes", 10, 0x01)
  local first, fs = code(x, "InitializeHiddenGrotto", 0x14, 0x21)
  if not (dataSym and reset and first) then return nil end
  local size = x.rom:word(rs.bank, rs.address + 11)
  local count = math.floor(size / 3)
  if count < 1 or count > 64 then return nil end
  local rows = {}
  for i = 0, count - 1 do
    rows[i + 1] = x.rom:bytes(dataSym.bank, dataSym.address + i * 11, 11)
  end
  local event = eventAt(x, x.rom:word(fs.bank, fs.address + 0x15),
                        x.rom:byte(fs.bank, fs.address + 0x18))
  local base = bytesBetween(x, "BadgeBaseLevels", "AdjustLevelForBadges", 32)
  local store = x:symbol("_HiddenGrottoInitScript.StoreCurHiddenGrotto")
  local backup = x:symbol("_HiddenGrottoBackupMap")
  return {
    rows = rows,
    mons = weighted(x, "HiddenGrottoPokemonIndexes"),
    items = weighted(x, "HiddenGrottoItems"),
    hiddenItems = weighted(x, "HiddenGrottoHiddenItems"),
    firstEvent = event,
    badgeBase = base,
    -- the callasm operands that reach them: a dotted label arrives as
    -- BB:AAAA, a top-level one by name
    store = store and { hex(store.bank, store.address), "_HiddenGrottoInitScript.StoreCurHiddenGrotto" } or nil,
    backup = backup and { hex(backup.bank, backup.address), "_HiddenGrottoBackupMap" } or nil,
  }
end

M.extenders[#M.extenders + 1] = function(x) return "grottoes", grottoes(x) end

-- THE ITEM MANIACS: Get<X>ManiacPrice walks `<X>ManiacItemRewards`, three
-- bytes a row -- the item, then the price low byte first (`ld a, [hl+] / ldh
-- [hMoneyTemp + 2], a / ld a, [hl] / ldh [hMoneyTemp + 1], a`) -- until $FF.
M.extenders[#M.extenders + 1] = function(x)
  local out = {}
  for _, kind in ipairs({ "Fossil", "Gourmet", "Ore" }) do
    local s = x:symbol(kind .. "ManiacItemRewards")
    if s then
      local rows = {}
      for i = 0, 63 do
        local item = x.rom:byte(s.bank, s.address + i * 3)
        if item == 0xFF then break end
        rows[#rows + 1] = { item, x.rom:word(s.bank, s.address + i * 3 + 1) }
      end
      out[kind] = rows
    end
  end
  if next(out) then return "maniacs", out end
end

-- CheckForLures: `ld a, <key item> / ld [wCurKeyItem], a / call CheckKeyItem`
-- three times, the answer's bits 0, 1, 2 in that order
M.extenders[#M.extenders + 1] = function(x)
  local list = {}
  for _, off in ipairs({ 3, 0x11, 0x20 }) do
    local op, s = code(x, "CheckForLures", off, 0x3E)
    if not op then return nil end
    list[#list + 1] = x.rom:byte(s.bank, s.address + off + 1)
  end
  return "lures", list
end

-- FLAG ROUTINES: straight-line code that only flips and tests flags.
-- RespawnOneOffs (03:$43d0) is a hundred-odd bytes of `ld hl, wEventFlags +
-- n / res b, [hl]`, each guarded by `ld de, ENGINE_<caught X> / farcall
-- EngineFlagAction / jr nz` -- the one-off legendaries coming back after the
-- League, unless caught.  It is translated op for op (the runtime walks the
-- list); a byte outside this vocabulary refuses the whole routine.
local function flagRoutine(x, name, stopName)
  local s, stop = x:symbol(name), x:symbol(stopName)
  local efa = x:symbol("EngineFlagAction")
  local base = x:symbol("wEventFlags")
  if not (s and stop and efa and base) or stop.bank ~= s.bank then return nil end
  local ops, at = {}, s.address
  local function rel(r) return r >= 128 and r - 256 or r end
  while at < stop.address do
    local op = x.rom:byte(s.bank, at)
    local o = { at = at }
    if op == 0x21 then o.op, o.v, at = "hl", x.rom:word(s.bank, at + 1), at + 3
    elseif op == 0x11 then o.op, o.v, at = "de", x.rom:word(s.bank, at + 1), at + 3
    elseif op == 0x06 then o.op, o.v, at = "b", x.rom:byte(s.bank, at + 1), at + 2
    elseif op == 0xCB then
      local c = x.rom:byte(s.bank, at + 1)
      if c % 8 ~= 6 or c < 0x40 then return nil end
      o.op = ({ "bit", "res", "set" })[math.floor(c / 64)]
      o.bit = math.floor(c / 8) % 8
      at = at + 2
    elseif op == 0xD7 then
      if x.rom:word(s.bank, at + 1) % 0x8000 ~= efa.address
         or x.rom:byte(s.bank, at + 3) ~= efa.bank then return nil end
      o.op, at = "engine", at + 4
    elseif op == 0x18 or op == 0x20 or op == 0x28 then
      o.op = "jr"
      o.cond = op == 0x20 and "nz" or op == 0x28 and "z" or nil
      o.to = at + 2 + rel(x.rom:byte(s.bank, at + 1))
      at = at + 2
    elseif op == 0xC9 or op == 0xC0 or op == 0xC8 then
      o.op = "ret"
      o.cond = op == 0xC0 and "nz" or op == 0xC8 and "z" or nil
      at = at + 1
    elseif op == 0x7E then o.op, at = "lda", at + 1
    elseif op == 0xA7 then o.op, at = "anda", at + 1
    elseif op == 0xCC then o.op, at = "callz", at + 3     -- roamer respawns: not modelled
    else return nil end
    ops[#ops + 1] = o
  end
  return { ops = ops, eventBase = base.address }
end

-- THE ODD EGG AND THE MYSTRI EGG.  GiveOddEgg (1A:$5915) is `RandomRange
-- 100` walked against OddEggProbabilities -- one cumulative byte per egg --
-- and GiveSpecialEgg reads a TEN-byte record: species, form, four moves,
-- three DV bytes, one personality byte (Crystal's were 59-byte party
-- structs, so its reader came back with garbage here).
M.extenders[#M.extenders + 1] = function(x)
  local probs, eggs = x:symbol("OddEggProbabilities"), x:symbol("OddEggs")
  local mystri = x:symbol("MystriEgg")
  if not (probs and eggs) or probs.bank ~= eggs.bank then return nil end
  local count = eggs.address - probs.address
  if count < 1 or count > 32 then return nil end
  local function record(bank, at) return x.rom:bytes(bank, at, 10) end
  local out = { probabilities = x.rom:bytes(probs.bank, probs.address, count), eggs = {} }
  for i = 0, count - 1 do out.eggs[i + 1] = record(eggs.bank, eggs.address + i * 10) end
  if mystri then out.mystri = record(mystri.bank, mystri.address) end
  -- round 114: what GiveSpecialEgg writes besides the record -- `ld hl,
  -- wTempMonHappiness / ld a, CYCLES / ld [hl+], a / xor a / ld [hl+], a /
  -- ld a, BALL / ld [hl+], a / xor a / ld [hl+], a / ld [hl+], a / inc a /
  -- ld [hl], a` (egg cycles, pokerus, caught ball, level, location, level 1)
  -- -- and GiveOddEgg's `call Random / and MASK / ld [wCurForm], a`, the
  -- random gender bit only the Odd Egg gets
  local give, odd = x:symbol("GiveSpecialEgg"), x:symbol("GiveOddEgg")
  if give and odd then
    local function b(s, o) return x.rom:byte(s.bank, s.address + o) end
    local okG = pcall(function()
      if b(give, 0x24) == 0x21 and b(give, 0x27) == 0x3E and b(give, 0x29) == 0x22 and b(give, 0x2C) == 0x3E
         and b(give, 0x32) == 0x3C and b(give, 0x33) == 0x77 then
        out.cycles, out.caughtBall = b(give, 0x28), b(give, 0x2D)
      end
      if b(odd, 0x17) == 0xCD and b(odd, 0x1A) == 0xE6 and b(odd, 0x1C) == 0xEA then out.genderMask = b(odd, 0x1B) end
    end)
    if not okG then out.cycles, out.caughtBall, out.genderMask = nil, nil, nil end
  end
  return "oddEggs", out
end

M.extenders[#M.extenders + 1] = function(x)
  local r = flagRoutine(x, "RespawnOneOffs", "RespawnRoamingRaikou")
  if r then return "respawnOneOffs", r end
end

-- WRAM addresses a few specials talk to the script through (the script
-- `writemem`s a menu answer there and the special reads it back)
M.extenders[#M.extenders + 1] = function(x)
  local out = {}
  for _, name in ipairs({ "wMintTeaLikedFlavor", "wMintTeaDislikedFlavor",
                          "wMintTeaPartyMon", "wCurPartySpecies", "wCurPartyMon",
                          "hMoneyTemp", "wCurItem", "wCurKeyItem" }) do
    local s = x:symbol(name)
    if s then out[name] = s.address end
  end
  if next(out) then return "wram", out end
end

M.extenders[#M.extenders + 1] = function(x)
  local pokes, finish = {}, {}
  for name, sym in pairs(x.symbols or {}) do
    local bank = type(sym) == "table" and (sym.bank or sym[1])
    local address = type(sym) == "table" and (sym.address or sym[2])
    if type(name) == "string" and bank and address and address >= 0x4000 and address < 0x8000 then
      if (name:match("BridgeAsm$") and not name:find(".", 1, true))
         or name:match("^%w+TileScript%.overhead_asm$")
         or name:match("^%w+TileScript%.underfoot_asm$") then
        local list = blockPokes(x, bank, address)
        if list then
          if not name:find(".", 1, true) then pokes[name] = list end
          pokes[hex(bank, address)] = list
        end
      elseif name:match("^%w+Bridge%w*Trigger%.thisasm") then
        local f = bridgeFinish(x, bank, address)
        if f then
          finish[hex(bank, address)] = f
        else
          local list, tail = blockPokes(x, bank, address, true)
          f = tail and bridgeFinish(x, bank, tail)
          if list and f then
            pokes[hex(bank, address)] = list
            finish[hex(bank, address)] = f
          end
        end
      end
    end
  end
  if next(pokes) then
    return "bridges", { pokes = pokes, finish = finish }
  end
end
-- round 109's tables (Kurt's apricorns, rock items, the Rugged Road and
-- Snowtop Mountain callbacks...): src/import/Gen2PolishedField.lua
require("src.import.Gen2PolishedField").register(M)
-- round 110's stat tables (EV yields, option defaults, trainer class DVs,
-- Hyper Training): src/import/Gen2PolishedStatTables.lua
require("src.import.Gen2PolishedStatTables").register(M)
-- round 111: the inverse battle and Hidden Power's type rule
-- (field.polished.battle111): src/import/Gen2PolishedBattle.lua
require("src.import.Gen2PolishedBattle").register(M)
-- round 111: the EV / IV judge (field.polished.judge111):
-- src/import/Gen2PolishedJudge.lua
require("src.import.Gen2PolishedJudge").register(M)
-- round 112: the judge's sparkle / bottle-cap marks and VaryColorsByDVs
-- (field.polished.judge112): src/import/Gen2PolishedJudgeExtras.lua
require("src.import.Gen2PolishedJudgeExtras").register(M)
-- round 113: badge-scaled wild levels, headbutt / rock rows, fishing
-- (field.polished.wild113): src/import/Gen2PolishedWild.lua
require("src.import.Gen2PolishedWild").register(M)
-- round 113: abilities / Expert Belt in the damage multiply
-- (field.polished.battle113): src/import/Gen2PolishedAbilities.lua
require("src.import.Gen2PolishedAbilities").register(M)
-- round 114: the battery save's layout (field.polished.save114):
-- src/import/Gen2PolishedSave.lua
require("src.import.Gen2PolishedSave").register(M)
-- round 116: contact / Sheer Force / Reckless / Mold Breaker tables
-- (field.polished.battle116): src/import/Gen2PolishedDamage116.lua
require("src.import.Gen2PolishedDamage116").register(M)
-- round 118: burn / crit / held-item steps on the damage product and
-- Neutralizing Gas (field.polished.held118): src/import/Gen2PolishedHeld118.lua
require("src.import.Gen2PolishedHeld118").register(M)
-- round 119: Flash Fire / stat stages on the product, the Metronome count,
-- the Life Orb's recoil (field.polished.held119)
require("src.import.Gen2PolishedHeld119").register(M)

function M.extend(x, out)
  for _, f in ipairs(M.extenders) do
    local ok, k, v = pcall(f, x)
    if ok and k and v then out[k] = v end
  end
end

return M
