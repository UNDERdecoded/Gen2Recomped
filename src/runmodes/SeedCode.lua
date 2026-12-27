-- SEED CODE: share a randomizer seed + its options with a friend, and the
-- link signature that decides who may trade / battle together.   -- onlmods3
--
-- USER (2026-12-26): "make sure the nuzlock and randomizer mods work too for
-- people that want to play that with their friends" + "even if they have
-- different settings they can still see each other".
--
--   SeedCode.encode(rm)        -> "ABCD-EFGH-JKMN-PQ" (14 symbols), or nil
--   SeedCode.decode(text)      -> { seed = n, options = { key = value } } | nil, why
--   SeedCode.applyTo(rm, dec)  -> writes seed + every option into a runModes-like table
--   SeedCode.linkSig(rm)       -> nil (no DATA-side option on: links like vanilla)
--                                 or 8 hex digits of RandomOptions.signature(rm)
--   SeedCode.linkOk(helloA, helloB) -> ok, reason   (reason "seed differs")
--
-- Seeing each other is never gated here (WorldHost admits every randomizer /
-- Nuzlocke / vanilla player of a family; the RoomShare map sig decides who is on
-- the same map).  Only trades and battles between two games whose DATA differs
-- (learnsets, types, base stats, move power ... -- RandomOptions.DATA_KEYS) are
-- refused: the two sides would compute different damage / legal moves and
-- desync, or show the other player's POKeMON with the wrong types and stats.
-- Options that only pick what you meet (wild, starters, trainer teams, marts)
-- change nothing on the wire, so they never split anyone.
--
-- The code uses the invite codes' 31-symbol alphabet (no 0 O 1 I L) and their
-- weighted mod-31 check symbol, so LongCodeEntry types it.  Layout:
--   [version 1][seed 7 symbols, base 31][options 5 symbols, mixed radix][check 1]
-- Pure Lua, no bit library.

local RandomOptions = require("src.runmodes.RandomOptions")

local SeedCode = {}

SeedCode.VERSION = 1
SeedCode.LENGTH = 14
SeedCode.ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
local A = SeedCode.ALPHABET
local VAL = {}
for i = 1, #A do VAL[A:sub(i, i)] = i - 1 end

-- the option order of code version 1 (never reorder: new options = version 2)
SeedCode.KEYS_V1 = { "randomWild", "randomStarters", "statics", "types", "abilities", "baseStats",
  "evolutions", "heldItems", "learnsets", "keepLv1", "startMoves", "tmCompat", "tutorCompat",
  "movePower", "moveAccuracy", "movePP", "moveType", "moveCategory", "relearner", "martItems",
  "martPrices", "fieldItems", "trainerTeams", "trainerNames" }

local function radixOf(key)
  local o = RandomOptions.BY_KEY[key]
  return (o and o.values) and #o.values or 2
end

local function valueIndex(key, v)
  local o = RandomOptions.BY_KEY[key]
  if o and o.values then
    for i, x in ipairs(o.values) do if x == (v or false) then return i - 1 end end
    return 0
  end
  return (v and v ~= false) and 1 or 0
end

local function valueAt(key, idx)
  local o = RandomOptions.BY_KEY[key]
  if o and o.values then return o.values[idx + 1] or false end
  return idx == 1
end

local function check(digits)
  local s = 0
  for i, d in ipairs(digits) do s = s + d * i end
  return s % 31
end

local function toDigits(n, count, out)
  local tmp = {}
  for i = 1, count do tmp[i] = n % 31; n = math.floor(n / 31) end
  for i = count, 1, -1 do out[#out + 1] = tmp[i] end -- most significant first
  return n == 0
end

local function fromDigits(digits, from, count)
  local n = 0
  for i = from, from + count - 1 do n = n * 31 + digits[i] end
  return n
end

function SeedCode.group(raw)
  local parts = {}
  for i = 1, #raw, 4 do parts[#parts + 1] = raw:sub(i, i + 3) end
  return table.concat(parts, "-")
end

-- the code of a runModes-like table (save.runModes or a NEW GAME choice); nil without a seed
function SeedCode.encode(rm)
  if type(rm) ~= "table" or tonumber(rm.seed) == nil then return nil end
  local seed = math.floor(tonumber(rm.seed)) % 0x7fffffff
  local opts = 0
  for _, k in ipairs(SeedCode.KEYS_V1) do opts = opts * radixOf(k) + valueIndex(k, RandomOptions.read(rm, k)) end
  local d = { SeedCode.VERSION }
  toDigits(seed, 7, d)
  if not toDigits(opts, 5, d) then return nil end
  d[#d + 1] = check(d)
  local s = {}
  for i, x in ipairs(d) do s[i] = A:sub(x + 1, x + 1) end
  return SeedCode.group(table.concat(s))
end

-- text -> the 14 digits (check symbol verified) | nil, why, kind   -- onlmods4: shared by both code kinds
local function parse(text)
  local digits = {}
  for ch in tostring(text or ""):upper():gmatch(".") do
    if not ch:match("[%s%-_%.]") then
      local v = VAL[ch]
      if v == nil then
        if ch == "0" or ch == "O" or ch == "1" or ch == "I" or ch == "L" then return nil, "Seed codes have no 0, O, 1, I or L.", "symbol" end
        return nil, ("%s is not part of a seed code."):format(ch), "symbol"
      end
      digits[#digits + 1] = v
    end
  end
  if #digits ~= SeedCode.LENGTH then
    return nil, ("A seed code has %d characters (this has %d)."):format(SeedCode.LENGTH, #digits), "length"
  end
  local body = {}
  for i = 1, SeedCode.LENGTH - 1 do body[i] = digits[i] end
  if check(body) ~= digits[SeedCode.LENGTH] then return nil, "That seed code has a typo (the check doesn't match).", "checksum" end
  return digits
end

-- text -> { seed, options } or nil, why (typed or pasted; spaces / dashes ignored, any case)
function SeedCode.decode(text)
  local digits, why, kind = parse(text) -- onlmods4
  if not digits then return nil, why, kind end
  if digits[1] == SeedCode.ORRE_VERSION then return nil, "That seed code is for COLOSSEUM / XD, not this game.", "kind" end -- onlmods4
  if digits[1] ~= SeedCode.VERSION then return nil, "That seed code is from a newer version. Update to use it.", "version" end
  local seed = fromDigits(digits, 2, 7)
  local opts = fromDigits(digits, 9, 5)
  local out = {}
  for i = #SeedCode.KEYS_V1, 1, -1 do
    local k = SeedCode.KEYS_V1[i]
    local r = radixOf(k)
    out[k] = valueAt(k, opts % r)
    opts = math.floor(opts / r)
  end
  if opts ~= 0 or seed >= 0x7fffffff then return nil, "That seed code is not valid.", "range" end
  return { seed = seed, options = out }
end

-- a code inside other text (a pasted chat line): decoded, raw symbols | nil, why
function SeedCode.findInText(text, decoder) -- onlmods4: decoder = SeedCode.decodeOrre for COLOSSEUM / XD
  decoder = decoder or SeedCode.decode
  local toks = {}
  for w in tostring(text or ""):gmatch("%S+") do toks[#toks + 1] = w:gsub("[%-_%.,;:!%?\"'%(%)]", ""):upper() end
  local firstWhy
  for i = 1, #toks do
    local acc = ""
    for j = i, math.min(#toks, i + 3) do -- groups typed with spaces: up to 4 tokens
      acc = acc .. toks[j]
      if #acc == SeedCode.LENGTH then
        local dec, why = decoder(acc) -- onlmods4
        if dec then return dec, acc end
        firstWhy = firstWhy or why
      end
      if #acc >= SeedCode.LENGTH then break end
    end
  end
  return nil, firstWhy or "No seed code found in the clipboard."
end

-- write a decoded code into a runModes-like table (keeps Nuzlocke / Soul Link keys)
function SeedCode.applyTo(rm, dec)
  if type(rm) ~= "table" or type(dec) ~= "table" then return false end
  rm.seed = dec.seed
  for _, k in ipairs(SeedCode.KEYS_V1) do RandomOptions.write(rm, k, dec.options[k] or false) end
  return true
end

local function hash32(s)
  local h = 2166136261
  for i = 1, #s do h = (h * 31 + s:byte(i) + 7) % 4294967291 end
  return ("%08x"):format(h)
end

-- the link signature: nil when nothing data-side is on (such a save links like vanilla)
function SeedCode.linkSig(rm)
  if type(rm) ~= "table" or not RandomOptions.anyData(rm) then return nil end
  return hash32(RandomOptions.signature(rm))
end

-- may two hellos trade / battle?  (hello.runSig; an older build sends none = vanilla data)
function SeedCode.linkOk(a, b)
  local sa = type(a) == "table" and a.runSig or nil
  local sb = type(b) == "table" and b.runSig or nil
  if sa == sb then return true end
  return false, "seed differs"
end

SeedCode.REFUSAL = "%s plays with other randomizer data (another seed or options): you can see each other, " ..
  "but trades and battles need the same SEED CODE (OPTIONS -> RANDOMIZER)."

-- ---- COLOSSEUM / XD (ColoRandom / XdRun: save.runModes.random = { [key] = true }) -------- onlmods4
-- Code version 2, same 14 symbols and check: [2][seed 7][random keys 5 symbols, one bit each][check].
-- A Game Boy / DS code is refused here and the other way round, with a clear message.
SeedCode.ORRE_VERSION = 2
SeedCode.ORRE_KEYS = { "shadow", "trainers", "gifts", "moves", "items", "marts", "bst", "keepLegends", "spots" } -- never reorder (new keys append)
-- The same rule as the cartridge games: only options that change SHARED data (types, learnsets, base stats,
-- move data ...) split trades / battles. Every COLOSSEUM / XD option only picks what you meet (trainer /
-- Shadow / gift / POKe SPOT species, random move sets carried by the POKeMON itself, items, marts), and a
-- traded or battling POKeMON carries its own species / moves / stats, so none of them is a DATA key today:
-- every COLOSSEUM / XD randomizer run sends runSig = nil and links with everyone. A future data-side option
-- is listed here and then gates like RandomOptions.DATA_KEYS.
SeedCode.ORRE_DATA_KEYS = {}

local function orreOn(rm, k)
  local r = type(rm) == "table" and not rm.rulesOffRandom and rm.random or nil
  return type(r) == "table" and r[k] == true
end

function SeedCode.encodeOrre(rm)
  if type(rm) ~= "table" or tonumber(rm.seed) == nil then return nil end
  local seed = math.floor(tonumber(rm.seed)) % 0x7fffffff
  local opts = 0
  for _, k in ipairs(SeedCode.ORRE_KEYS) do opts = opts * 2 + ((type(rm.random) == "table" and rm.random[k] == true) and 1 or 0) end
  local d = { SeedCode.ORRE_VERSION }
  toDigits(seed, 7, d)
  if not toDigits(opts, 5, d) then return nil end
  d[#d + 1] = check(d)
  local s = {}
  for i, x in ipairs(d) do s[i] = A:sub(x + 1, x + 1) end
  return SeedCode.group(table.concat(s))
end

-- text -> { seed = n, random = { [key] = true } } | nil, why, kind
function SeedCode.decodeOrre(text)
  local digits, why, kind = parse(text)
  if not digits then return nil, why, kind end
  if digits[1] == SeedCode.VERSION then return nil, "That seed code is for the Game Boy / DS games, not COLOSSEUM / XD.", "kind" end
  if digits[1] ~= SeedCode.ORRE_VERSION then return nil, "That seed code is from a newer version. Update to use it.", "version" end
  local seed = fromDigits(digits, 2, 7)
  local opts = fromDigits(digits, 9, 5)
  local random = {}
  for i = #SeedCode.ORRE_KEYS, 1, -1 do
    if opts % 2 == 1 then random[SeedCode.ORRE_KEYS[i]] = true end
    opts = math.floor(opts / 2)
  end
  if opts ~= 0 or seed >= 0x7fffffff then return nil, "That seed code is not valid.", "range" end
  return { seed = seed, random = random }
end

-- write a decoded COLOSSEUM / XD code into a choice / record (Nuzlocke keys untouched); allowed = KEYS set
-- of the game (Colosseum has no "spots": a code from XD keeps the rest)
function SeedCode.applyOrre(rm, dec, allowed)
  if type(rm) ~= "table" or type(dec) ~= "table" then return false end
  rm.seed = dec.seed
  local r = {}
  for k, v in pairs(dec.random or {}) do if v and (allowed == nil or allowed[k]) then r[k] = true end end
  rm.random = r
  return true
end

-- the link signature of a COLOSSEUM / XD record (nil = links like vanilla; see ORRE_DATA_KEYS)
function SeedCode.orreLinkSig(rm)
  local on = {}
  for _, k in ipairs(SeedCode.ORRE_DATA_KEYS) do if orreOn(rm, k) then on[#on + 1] = k end end
  if #on == 0 then return nil end
  return hash32(("orre|%s|%s"):format(tostring(math.floor(tonumber(rm.seed) or 0)), table.concat(on, ",")))
end

return SeedCode
