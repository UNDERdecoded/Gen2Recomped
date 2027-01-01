-- BATTLE STYLE (OPTIONS row "BATTLE UI"): one game's battles drawn with another imported game's battle UI.
--
-- The user's ask (2026-12-19): "add in a feature to all games in the options
-- that allows you to use the battle systems ui from any other game similar to
-- the menus feature ... so long as the pokemon exist in that other games
-- battle system". OPTIONS -> BATTLE STYLE, stored per game in the shared
-- options file as `options.battleUi[<version>] = <donor version>`, exactly
-- the way MENU STYLE stores its donor (src/ui/MenuStyle.lua). Unset (OWN) is
-- the default. (The key and the row label are not "battleStyle" / "BATTLE
-- STYLE": that is the Game Boy's SHIFT/SET option, already in every OPTIONS.)
-- Anything that does not check out -- a donor that is not a
-- Pokemon game, is not imported (any more), is the game itself, or has an
-- empty cache prefix (Red's root cache, which every other game's mounted tree
-- shadows) -- reads as OWN.
--
-- WHAT SWAPS AND WHAT DOES NOT.  The HOST game keeps its battle: rules,
-- damage, AI, the queue, the text it prints, its sounds and music, its
-- in-battle party/bag screens and level-up windows (those are pushed states
-- of their own and stay the host's this round). Only the BATTLE SCREEN's
-- presentation swaps: which layout family draws it (the Game Boy 160x144
-- arrangement, Emerald/FireRed's 240x160, the DS's 256x192 top screen with
-- the touch panel under it or on the second screen), its healthboxes, bars,
-- text box and font, command and move menus, intro, ball throws and move
-- animations where the donor has them, the backdrop/platforms, and the
-- POKeMON pictures -- every battler is drawn with the DONOR's own picture of
-- that species (shiny, gender and form included where the donor has them).
--
-- HOW, without forking BattleState (13k lines, owned by many rounds):
--   * the layout questions BattleState asks (gen3Layout / gen4Layout /
--     isWideBattleLayout) answer by the donor's family for a styled battle;
--   * the battle's `data` becomes a two-way view (updateData): the host's
--     modules for everything, except the presentation modules (the gen3/4/5
--     battle art, the move-animation scripts, the fonts, constants.gen3* /
--     gen4* layout tables), which come from the donor ONLY -- so a host's own
--     art can never leak into the donor's screen, and the host's rules never
--     see the donor's tables;
--   * every DRAW runs inside a scope: GameVersion answers the donor, the
--     battle's data and game read the donor's modules first (host as the
--     fallback), the font and theme are the donor's, each battler wears the
--     donor's picture, and a literal "assets/generated/..." path resolves into
--     the donor's folder when the donor has that file. All of it is restored
--     when the draw returns, error or not.
--   The donor's modules are read straight from its version folder and every
--   "assets/generated/..." string in them is re-pointed there, as MenuStyle
--   does: nothing of the donor is mounted.
--
-- THE PER-BATTLE CHECK.  A donor can only draw POKeMON it has pictures of.
-- When the battle starts every POKeMON on both sides (the whole party and the
-- whole enemy party, forms included) is looked up in the donor: species past
-- the donor's dex (Gen 1 = 151, Gen 2 = 251, Gen 3 = 386, Gen 4 = 493, Gen 5 =
-- 649), no front/back picture, or an alternate form the donor never drew ->
-- that battle is the game's OWN, logged once. A Pokemon that joins later
-- (a catch, a trade-in) is checked again on the switch; one the donor cannot
-- draw drops the rest of the battle back to OWN.
--
-- LINK / ONLINE BATTLES: presentation is local. Nothing here touches the
-- battle's wire state; each player sees their own style.
--
-- tests/battle_style_test.lua drives the pure parts headless with a stub
-- filesystem; docs/battle-style.md has the survey and the pair table.

local BattleStyle = {}

-- the dex each presentation family can draw (national numbers)
BattleStyle.DEX_MAX = { gb1 = 151, gb2 = 251, gba = 386, ds4 = 493, ds5 = 649, gc = 386 }

-- families offered as donors; the GameCube one (Colosseum's 3D battle,
-- src/battle/BattleStyle3D.lua) only when its cache is imported and current
BattleStyle.DONOR_FAMILIES = { gb1 = true, gb2 = true, gba = true, ds4 = true, ds5 = true, gc = true }

local function GV() return require("src.core.GameVersion") end

local function log(fmt, ...)
  local args = { ... }
  pcall(function() require("src.core.Logger").info("battle style: " .. fmt, unpack(args)) end)
end

-- "gb1" | "gb2" | "gba" | "ds4" | "ds5" | "gc" for a Pokemon version, else nil
function BattleStyle.familyOf(version)
  local ok, info = pcall(function() return GV().info(version) end)
  if not (ok and type(info) == "table") then return nil end
  if info.id == "colosseum" or info.id == "xd" or version == "colosseum" or version == "xd" then return "gc" end
  if info.engine ~= nil then return nil end
  local g = info.generation or 0
  if g == 1 then return "gb1" end
  if g == 2 then return "gb2" end
  if g == 3 then return "gba" end
  if g == 4 then return "ds4" end
  if g == 5 then return "ds5" end
  return nil
end

-- the generation a family draws as (what GameVersion answers inside the scope)
local FAMILY_GEN = { gb1 = 1, gb2 = 2, gba = 3, ds4 = 4, ds5 = 5, gc = 3 }
BattleStyle.FAMILY_GEN = FAMILY_GEN

-- the file reader; tests swap it for a table
BattleStyle.readFile = function(path)
  if not (love and love.filesystem and love.filesystem.read) then return nil end
  local ok, body = pcall(love.filesystem.read, path)
  return ok and type(body) == "string" and body or nil
end
BattleStyle.exists = function(path)
  if not (love and love.filesystem and love.filesystem.getInfo) then return false end
  local ok, info = pcall(love.filesystem.getInfo, path)
  return ok and info ~= nil
end

local function prefixOf(version)
  local ok, p = pcall(function() return GV().cachePrefix(version) end)
  return ok and type(p) == "string" and p or nil
end
BattleStyle.prefixOf = prefixOf

local function repoint(value, prefix, seen)
  if type(value) == "string" then
    if value:sub(1, 17) == "assets/generated/" then return prefix .. value end
    return value
  end
  if type(value) ~= "table" then return value end
  if seen[value] then return seen[value] end
  local out = {}
  seen[value] = out
  for k, v in pairs(value) do out[k] = repoint(v, prefix, seen) end
  return out
end
BattleStyle._repoint = repoint

local function loadDonorModule(version, name)
  local prefix = prefixOf(version)
  if not prefix or prefix == "" then return nil end
  local body = BattleStyle.readFile(prefix .. "data/generated/" .. name .. ".lua")
  if not body then return nil end
  local chunk = (loadstring or load)(body, "@" .. prefix .. name)
  if not chunk then return nil end
  if setfenv then setfenv(chunk, {}) end
  local ok, mod = pcall(chunk)
  if not ok or type(mod) ~= "table" then return nil end
  return repoint(mod, prefix, {})
end

-- is `version`'s cache there to borrow from? (one file probe, remembered)
local probeCache = {}
local function imported(version)
  if probeCache[version] == nil then
    local prefix = prefixOf(version)
    local fam = BattleStyle.familyOf(version)
    local okay = false
    if prefix and prefix ~= "" and fam then
      if fam == "gc" then
        local ok3, S3 = pcall(require, "src.battle.BattleStyle3D")
        okay = ok3 and type(S3) == "table" and S3.imported and S3.imported(version) or false
      else
        okay = BattleStyle.readFile(prefix .. "data/generated/pokemon.lua") ~= nil
      end
    end
    probeCache[version] = okay and true or false
  end
  return probeCache[version]
end
BattleStyle.imported = imported

function BattleStyle.invalidate()
  probeCache = {}
  BattleStyle._ctx = {}
end

-- every OTHER imported Pokemon game this one may borrow its battle screen from
function BattleStyle.choices(version)
  version = version or GV().get()
  local out = {}
  if not BattleStyle.familyOf(version) then return out end
  local ids = {}
  for id in pairs(GV().VERSIONS or {}) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b)
    local ia, ib = GV().info(a) or {}, GV().info(b) or {}
    local ga, gb = FAMILY_GEN[BattleStyle.familyOf(a) or ""] or 9, FAMILY_GEN[BattleStyle.familyOf(b) or ""] or 9
    if BattleStyle.familyOf(a) == "gc" then ga = 6 end
    if BattleStyle.familyOf(b) == "gc" then gb = 6 end
    if ga ~= gb then return ga < gb end
    return a < b
  end)
  for _, id in ipairs(ids) do
    local fam = BattleStyle.familyOf(id)
    if id ~= version and fam and BattleStyle.DONOR_FAMILIES[fam] and imported(id) then
      out[#out + 1] = id
    end
  end
  return out
end

-- the donor this game's battles borrow from right now, or nil (= OWN)
function BattleStyle.donor(game)
  local version = GV().get()
  local opts = game and game.save and game.save.options
  local map = opts and opts.battleUi
  local d = type(map) == "table" and map[version] or nil
  if type(d) ~= "string" or d == "" or d == "own" or d == version then return nil end
  if not BattleStyle.familyOf(version) then return nil end
  local fam = BattleStyle.familyOf(d)
  if not (fam and BattleStyle.DONOR_FAMILIES[fam]) then return nil end
  if not imported(d) then return nil end
  return d
end

-- ---------------------------------------------------------------------------
-- the donor's tables, loaded once per donor and kept
-- ---------------------------------------------------------------------------

BattleStyle._ctx = {}

local function donorCtx(donor)
  local ctx = BattleStyle._ctx[donor]
  if ctx then return ctx end
  ctx = { donor = donor, family = BattleStyle.familyOf(donor), mods = {} }
  ctx.gen = FAMILY_GEN[ctx.family]
  function ctx.get(name)
    local v = ctx.mods[name]
    if v == nil then
      v = loadDonorModule(donor, name) or false
      ctx.mods[name] = v
    end
    return v or nil
  end
  BattleStyle._ctx[donor] = ctx
  return ctx
end
BattleStyle.donorCtx = donorCtx

-- ---------------------------------------------------------------------------
-- WHICH MODULES ARE PRESENTATION.  These come from the donor only (never the
-- host's), during the whole styled battle.
-- ---------------------------------------------------------------------------

-- gen-prefixed modules that are RULES / world data, not the battle screen:
-- those stay the host's even while styled
local KEEP_HOST_PATTERNS = { "_ai$", "prize", "language", "version", "tower", "music",
  "forms$", "egg", "berry", "contest", "map_", "weather", "performance", "_dex",
  "area", "distortion", "terrain", "frontier", "subway", "trainers$", "trainer_messages",
  "scripts", "_text$", "items", "machine", "learnset", "evolution", "encounter_table",
  "swarm", "safari", "pal_park", "pokeathlon", "musical" }

local PRESENTATION = {
  font = true, battle_anims = true, subanims = true, tilesheets = true,
  battle_sprite_scales = true, screens = true, icons = true, palettes = true,
  balls = false,
}

function BattleStyle.isPresentationKey(k)
  if type(k) ~= "string" then return false end
  if PRESENTATION[k] then return true end
  if k:match("^gen[345]_") then
    for _, p in ipairs(KEEP_HOST_PATTERNS) do
      if k:find(p) then return false end
    end
    return true
  end
  return false
end

local function isPresentationConstant(k)
  return type(k) == "string" and (k:match("^gen3Battle") or k:match("^gen4Battle") or k:match("^gen5Battle")
    or k == "gen3Elevation" or k == "gen3BattlerCoords" or k == "gen3BallAnim"
    or k:match("^gen3Anim") or k:match("^gen4Anim")) and true or false
end
BattleStyle.isPresentationConstant = isPresentationConstant

local DERIVED = {
  isGen3Cache = function(ctx) return ctx.gen == 3 end,
  isGen4Cache = function(ctx) return (ctx.gen or 0) >= 4 end,
}

-- constants: host first, the presentation tables from the donor only
local function constantsView(host, ctx, donorFirst)
  local hc = host and host.constants
  local dc = ctx.get("constants")
  return setmetatable({}, {
    __index = function(_, k)
      if isPresentationConstant(k) then return dc and dc[k] end
      if donorFirst and dc and dc[k] ~= nil then return dc[k] end
      return hc and hc[k]
    end,
    __newindex = function(_, k, v) if hc then hc[k] = v end end,
    __pairs = function() return pairs(hc or {}) end,
  })
end

-- the view the battle's own update reads (host first)
function BattleStyle.updateData(host, ctx)
  local consts
  return setmetatable({ _battleStyleHost = host }, {
    __index = function(_, k)
      if k == "constants" then
        consts = consts or constantsView(host, ctx, false)
        return consts
      end
      if DERIVED[k] then return DERIVED[k](ctx) end
      if BattleStyle.isPresentationKey(k) then return ctx.get(k) end
      return host and host[k]
    end,
    __newindex = function(_, k, v) if host then host[k] = v end end,
  })
end

-- TYPE NAMES ARE NOT SPELLED THE SAME EVERYWHERE: Emerald's moves say
-- "ELECTR" / "PSYCHC" (the cartridge's six-letter names), Gen 2 "PSYCHIC_TYPE",
-- the DS games the full word plus a numeric `typeId`. A donor screen colours
-- its buttons and picks its type icon by its own spelling, so the draw view
-- of the host's move table speaks the full word and carries the id.
local TYPE_CANON = { ELECTR = "ELECTRIC", PSYCHC = "PSYCHIC", PSYCHIC_TYPE = "PSYCHIC",
  FIGHT = "FIGHTING", FIGHTG = "FIGHTING", POISN = "POISON", GROUND_TYPE = "GROUND",
  CURSE_TYPE = "MYSTERY", ["???"] = "MYSTERY", BIRD = "NORMAL", DRAGN = "DRAGON",
  FLYNG = "FLYING", STEEL_TYPE = "STEEL" }
local TYPE_ID = { NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5,
  BUG = 6, GHOST = 7, STEEL = 8, MYSTERY = 9, FIRE = 10, WATER = 11, GRASS = 12,
  ELECTRIC = 13, PSYCHIC = 14, ICE = 15, DRAGON = 16, DARK = 17, FAIRY = 18 }
BattleStyle.TYPE_ID = TYPE_ID

function BattleStyle.canonType(t)
  if type(t) == "number" then
    for name, id in pairs(TYPE_ID) do if id == t then return name end end
    return nil
  end
  if type(t) ~= "string" then return nil end
  local u = t:upper():gsub("^TYPE_", "")
  return TYPE_CANON[u] or u
end

local function movesView(hostMoves)
  if type(hostMoves) ~= "table" then return hostMoves end
  local wrapped = {}
  return setmetatable({}, {
    __index = function(_, id)
      local def = hostMoves[id]
      if type(def) ~= "table" then return def end
      local w = wrapped[def]
      if not w then
        local canon = BattleStyle.canonType(def.type)
        w = setmetatable({}, { __index = function(_, k)
          if k == "type" then return canon or def.type end
          if k == "typeId" then return def.typeId or (canon and TYPE_ID[canon]) end
          return def[k]
        end })
        wrapped[def] = w
      end
      return w
    end,
    __pairs = function() return pairs(hostMoves) end,
  })
end
BattleStyle._movesView = movesView

local DRAW_HOST = { moves = true, items = true, trainers = true, statuses = true,
  type_chart = true, rulesets = true, maps = true, move_effects = true, balls = true }

-- the view a DRAW reads (donor first, host as the fallback)
function BattleStyle.drawData(host, ctx)
  local consts, moves
  return setmetatable({ _battleStyleHost = host }, {
    __index = function(_, k)
      if k == "constants" then
        consts = consts or constantsView(host, ctx, true)
        return consts
      end
      if DERIVED[k] then return DERIVED[k](ctx) end
      if BattleStyle.isPresentationKey(k) then return ctx.get(k) end
      -- the HOST's ids: a battler's moves, held item and trainer are the
      -- host's keys ("QUICK_ATTACK" in Emerald, 98 in Platinum), so their
      -- tables stay the host's even on the donor's screen
      if k == "moves" then
        moves = moves or movesView(host and host.moves)
        return moves
      end
      if DRAW_HOST[k] then return host and host[k] end
      local v = ctx.get(k)
      if v ~= nil then return v end
      return host and host[k]
    end,
    __newindex = function(_, k, v) if host then host[k] = v end end,
  })
end

-- ---------------------------------------------------------------------------
-- THE PER-BATTLE CHECK
-- ---------------------------------------------------------------------------

-- SPECIES ARE NOT KEYED THE SAME WAY IN EVERY CACHE: Gen 1/2 write
-- "SPECIES_001", Emerald and FireRed "PIKACHU" (with `dex` = 25 inside),
-- the DS games the national number itself. The national number is the one
-- thing they share, so the check and the donor's picture go through it.
function BattleStyle.nationalOf(data, key)
  local pk = data and data.pokemon
  local def = pk and pk[key]
  if type(def) == "table" then
    local n = tonumber(def.dex) or tonumber(def.nationalDex) or tonumber(def.national)
    if n then return n end
  end
  if type(key) == "number" then return key end
  if type(key) == "string" then
    local n = tonumber(key:match("^SPECIES_(%d+)$") or key)
    if n then return n end
  end
  return nil
end

-- the donor's own key for a national number (built once per donor)
function BattleStyle.donorKey(ctx, nat)
  if not ctx.natIndex then
    local index = {}
    local pk = ctx.get("pokemon") or {}
    for k, def in pairs(pk) do
      if type(def) == "table" then
        local n = tonumber(def.dex) or tonumber(def.nationalDex) or tonumber(def.national)
        if not n and type(k) == "number" then n = k end
        if not n and type(k) == "string" then n = tonumber(k:match("^SPECIES_(%d+)$") or "") end
        if n and n > 0 and (index[n] == nil or type(k) == "number") then index[n] = k end
      end
    end
    ctx.natIndex = index
  end
  return ctx.natIndex[nat]
end

-- can the donor draw `mon`? true, or false + why. `hostData` names the
-- host's species keys (the mon's own `species` is one of them).
function BattleStyle.canDraw(ctx, mon, hostData)
  if type(mon) ~= "table" then return true end
  local sp = BattleStyle.nationalOf(hostData, mon.species)
  if not sp then return false, "no species (" .. tostring(mon.species) .. ")" end
  local max = BattleStyle.DEX_MAX[ctx.family] or 0
  if sp < 1 or sp > max then return false, ("species %d is past %s's dex (%d)"):format(sp, ctx.donor, max) end
  if ctx.family == "gc" then
    local ok3, S3 = pcall(require, "src.battle.BattleStyle3D")
    local hdef = hostData and hostData.pokemon and hostData.pokemon[mon.species]
    if ok3 and S3.canDraw then return S3.canDraw(ctx, mon, sp, hdef and hdef.name) end
    return false, "no 3D presentation"
  end
  local pk = ctx.get("pokemon")
  local dkey = BattleStyle.donorKey(ctx, sp)
  local def = pk and dkey ~= nil and pk[dkey]
  if type(def) ~= "table" then return false, ("species %d has no entry in %s"):format(sp, ctx.donor) end
  if not (def.spriteFront and def.spriteBack) then
    return false, ("species %d has no battle picture in %s"):format(sp, ctx.donor)
  end
  local form = tonumber(mon.form) or 0
  if form > 0 then
    local f = def.forms and def.forms[form]
    local bw = def.gen5FormSprites and def.gen5FormSprites[form]
    if not (f or bw) then
      return false, ("species %d form %d is not drawn by %s"):format(sp, form, ctx.donor)
    end
  end
  return true
end

local function partyOf(battle)
  local out = {}
  local save = battle.game and battle.game.save
  for _, m in ipairs((battle.playerParty) or (save and save.party) or {}) do out[#out + 1] = m end
  for _, m in ipairs(battle.enemyParty or {}) do out[#out + 1] = m end
  for _, side in pairs(battle.sides or {}) do
    for _, b in pairs(side.battlers or {}) do if b and b.mon then out[#out + 1] = b.mon end end
  end
  if battle.player and battle.player.mon then out[#out + 1] = battle.player.mon end
  if battle.enemy and battle.enemy.mon then out[#out + 1] = battle.enemy.mon end
  return out
end

-- the style this battle is drawn in, decided once at its start
function BattleStyle.decide(battle)
  local donor = BattleStyle.donor(battle.game)
  if not donor then return nil end
  local ctx = donorCtx(donor)
  for _, mon in ipairs(partyOf(battle)) do
    local ok, why = BattleStyle.canDraw(ctx, mon, battle.data)
    if not ok then
      log("%s battle drawn as OWN, not %s: %s", tostring(GV().get()), donor, tostring(why))
      battle.battleStyleFallback = why
      return nil
    end
  end
  log("%s battle drawn in %s's style", tostring(GV().get()), donor)
  return ctx
end

-- ---------------------------------------------------------------------------
-- THE DRAW SCOPE
-- ---------------------------------------------------------------------------

local function battlersOf(battle)
  local out, seen = {}, {}
  local function add(b) if type(b) == "table" and b.mon and not seen[b] then seen[b] = true; out[#out + 1] = b end end
  for _, side in pairs(battle.sides or {}) do
    for _, b in pairs(side.battlers or {}) do add(b) end
  end
  add(battle.player); add(battle.enemy)
  return out
end

local function themeSnapshot()
  local Theme = require("src.ui.Theme")
  local snap = {}
  local function copy(t, seen)
    if type(t) ~= "table" then return t end
    if seen[t] then return seen[t] end
    local o = {}
    seen[t] = o
    for k, v in pairs(t) do if type(v) ~= "function" then o[k] = copy(v, seen) end end
    return o
  end
  for k, v in pairs(Theme) do if type(v) ~= "function" then snap[k] = copy(v, {}) end end
  return snap
end

local function themeRestore(snap)
  local Theme = require("src.ui.Theme")
  for k, v in pairs(Theme) do if type(v) ~= "function" and snap[k] == nil then Theme[k] = nil end end
  for k, v in pairs(snap) do Theme[k] = v end
end

-- the donor's font + theme, built once per donor (inside a scope so the
-- loaders see the donor's version)
function BattleStyle.ensureLook(st)
  local ctx = st.ctx
  if ctx.fontSnap then return end
  local Font = require("src.render.Font")
  local hostFont = Font.captureState()
  local hostTheme = themeSnapshot()
  local V = GV()
  local was = V.current
  V.current = ctx.donor
  local ok, err = pcall(function()
    Font.load(st.draw)
    ctx.fontSnap = Font.captureState()
    pcall(function() require("src.ui.Theme").load(st.draw) end)
    ctx.themeSnap = themeSnapshot()
  end)
  V.current = was
  Font.restoreState(hostFont)
  themeRestore(hostTheme)
  if not ok then log("donor font for %s failed: %s", ctx.donor, tostring(err)); ctx.fontSnap = hostFont; ctx.themeSnap = hostTheme end
end

-- the donor's picture (and its animations) for one battler, kept per species
local function donorLook(battle, st, b)
  local mon = b.mon
  local nat = BattleStyle.nationalOf(st.hostData, b.species or mon.species)
  local sp = nat and BattleStyle.donorKey(st.ctx, nat)
  local shiny = false
  pcall(function() shiny = require("src.pokemon.Pokemon").isShiny(mon) and true or false end)
  local key = table.concat({ tostring(sp), tostring(shiny), tostring(mon.form or 0),
    tostring(mon.gender or ""), b.isPlayer and "B" or "F" }, ":")
  local per = st.looks[b]
  if per and per.key == key then return per end
  if sp == nil then
    per = { key = key }
    st.looks[b] = per
    return per
  end
  local view = setmetatable({ species = sp }, { __index = mon })
  local BattleState = require("src.battle.BattleState")
  -- THE DONOR'S OWN ART, NOT A MOD'S SIDE SWAP: the pokemon.sprite hook is
  -- where an arena mod (DRAMATIC_SHAPE's in-world battle) turns the player's
  -- back pic into a front one for its camera. A styled battle is the donor's
  -- flat screen, so its pictures are resolved without that hook.
  local Runtime = package.loaded["src.mods.Runtime"]
  local wants = Runtime and Runtime.wantsHook
  if wants then
    Runtime.wantsHook = function(name, ...)
      if name == "pokemon.sprite" then return false end
      return wants(name, ...)
    end
  end
  local ok, made = pcall(BattleState.makeBattler, st.draw, view, b.isPlayer, nil)
  if wants then Runtime.wantsHook = wants end
  per = { key = key, dkey = sp }
  if ok and type(made) == "table" then
    per.sprite, per.picAnim, per.monAnim = made.sprite, made.picAnim, made.monAnim
    log("%s picture: species %s (national %s), %s pic", st.ctx.donor, tostring(sp), tostring(nat),
      b.isPlayer and "back" or "front")
  else
    log("no donor picture for species %s: %s", tostring(sp), tostring(made))
  end
  st.looks[b] = per
  return per
end

-- run fn(...) with the donor's presentation in force
function BattleStyle.scope(battle, fn, ...)
  local st = battle.battleStyle
  if not st or st.inScope then return fn(...) end
  local Font = require("src.render.Font")
  local Assets = require("src.render.Assets")
  local V = GV()
  local saved = {
    version = V.current, data = battle.data, game = battle.game,
    font = Font.captureState(), theme = nil, resolve = Assets.resolve, swapped = {},
  }
  st.inScope = true
  V.current = st.ctx.donor
  battle.data = st.draw
  battle.game = st.drawGame
  -- (Colosseum draws its own windows and font: the host's stay in force)
  local gc = st.ctx.family == "gc"
  if not gc then
    BattleStyle.ensureLook(st)
    Font.restoreState(st.ctx.fontSnap)
    -- the donor's own HUD tiles, never the host's or another donor's -- battleui1
    local HT = require("src.render.HudTiles")
    if HT.captureState then
      saved.hud = HT.captureState()
      st.hudSnap = st.hudSnap or { font = st.draw and st.draw.font }
      HT.restoreState(st.hudSnap)
    end
    saved.theme = themeSnapshot()
    themeRestore(st.ctx.themeSnap)
  end
  -- literal "assets/generated/..." paths: the donor's file when it has one
  local prefix = st.prefix
  local inner = saved.resolve
  local known = st.knownPaths
  Assets.resolve = function(path)
    if type(path) == "string" and path:sub(1, 17) == "assets/generated/" then
      local hit = known[path]
      if hit == nil then
        hit = BattleStyle.exists(prefix .. path) and (prefix .. path) or false
        known[path] = hit
      end
      if hit then return inner(hit) end
    end
    return inner(path)
  end
  -- THE EXP BAR, MEASURED IN THE HOST'S CURVES: the donor's bar is drawn
  -- from the donor's tables, which name growth rates its own way (and the
  -- battle's `expShown` is in the host's bar pixels), so the Game Boy bar
  -- came out empty under every other host. The fraction is the host's, the
  -- length the donor's.
  local HudTiles = package.loaded["src.render.HudTiles"]
  local hostFam = BattleStyle.familyOf(st.hostVersion)
  local expPatch = HudTiles and BattleStyle.LAYOUT[st.ctx.family] == "classic" and hostFam ~= "gb1" and hostFam ~= "gb2"
  if expPatch then
    local fr = {}
    local Growth = require("src.pokemon.Growth")
    for _, b in ipairs(battlersOf(battle)) do
      local mon = b.mon
      local def = st.hostData and st.hostData.pokemon and st.hostData.pokemon[mon.species]
      if def then
        local okG, f = pcall(function()
          local base = Growth.expForLevel(def.growthRate, mon.level, st.hostData.growth_rates)
          local nxt = Growth.expForLevel(def.growthRate, mon.level + 1, st.hostData.growth_rates)
          if nxt - base <= 0 then return 0 end
          return math.max(0, math.min(1, ((mon.exp or 0) - base) / (nxt - base)))
        end)
        if okG then fr[mon] = f end
      end
    end
    saved.expPixels, saved.expShown = HudTiles.expBarPixels, battle.expShown
    battle.expShown = nil
    local inner = saved.expPixels
    HudTiles.expBarPixels = function(data, mon)
      local f = fr[mon]
      if f then return math.floor(f * HudTiles.geometry().expBarTiles * 8) end
      return inner(data, mon)
    end
  end
  if not st.noPics and not gc then
    for _, b in ipairs(battlersOf(battle)) do
      if not (battle.ghostReal and b == battle.enemy) then
        local look = donorLook(battle, st, b)
        if look.sprite then
          saved.swapped[#saved.swapped + 1] = { b, b.sprite, b.picAnim, b.monAnim, b.species, b.mon.species }
          b.sprite, b.picAnim, b.monAnim = look.sprite, look.picAnim, look.monAnim
          -- ...and the donor's own key for the species, which is what its
          -- screen looks pictures, offsets and genders up by
          if look.dkey ~= nil then b.species = look.dkey; b.mon.species = look.dkey end
        end
      end
    end
  end
  -- THE DONOR'S BACKDROP BY ITS OWN NUMBERS: Platinum picks its battle
  -- background from the map header's index, and another game's index means
  -- something else (a Black house read as an index with no picture, and the
  -- host's field showed through). A foreign host fights on the plain field,
  -- or on water while surfing.
  local G4B = package.loaded["src.battle.Gen4Battle"]
  local savedBg = G4B and G4B.backgroundFor
  if savedBg and BattleStyle.familyOf(st.hostVersion) ~= st.ctx.family then
    G4B.backgroundFor = function(game)
      local ow = game and game.overworld
      local player = ow and ow.player
      if player and player.surfing then return "water" end
      return "plain"
    end
  end
  local results = { pcall(fn, ...) }
  if savedBg then G4B.backgroundFor = savedBg end
  for i = #saved.swapped, 1, -1 do
    local s = saved.swapped[i]
    s[1].sprite, s[1].picAnim, s[1].monAnim = s[2], s[3], s[4]
    s[1].species, s[1].mon.species = s[5], s[6]
  end
  Assets.resolve = saved.resolve
  if saved.expPixels then HudTiles.expBarPixels = saved.expPixels; battle.expShown = saved.expShown end
  if saved.theme then themeRestore(saved.theme) end
  if saved.hud then
    local HT = require("src.render.HudTiles")
    st.hudSnap = HT.captureState()
    HT.restoreState(saved.hud)
  end
  Font.restoreState(saved.font)
  battle.data = saved.data
  battle.game = saved.game
  V.current = saved.version
  st.inScope = false
  if not results[1] then
    st.errors = (st.errors or 0) + 1
    if st.errors == 1 then log("donor draw raised (%s); this battle continues in its OWN style", tostring(results[2])) end
    if st.errors >= 3 then BattleStyle.detach(battle, "the donor's draw kept raising") end
    error(results[2], 0)
  end
  return unpack(results, 2, table.maxn(results))
end

-- ---------------------------------------------------------------------------
-- attach / detach
-- ---------------------------------------------------------------------------

function BattleStyle.attach(battle, ctx)
  ctx = ctx or BattleStyle.decide(battle)
  if not ctx then return nil end
  local hostData = battle.data
  local st = { ctx = ctx, hostData = hostData, prefix = prefixOf(ctx.donor) or "", hostVersion = GV().get(),
               looks = setmetatable({}, { __mode = "k" }), knownPaths = {} }
  st.draw = BattleStyle.drawData(hostData, ctx)
  st.update = BattleStyle.updateData(hostData, ctx)
  local real = battle.game
  st.realGame = real
  st.drawGame = setmetatable({ data = st.draw }, { __index = real, __newindex = real })
  battle.battleStyle = st
  battle.data = st.update
  battle.colorFxReady = nil
  return st
end

function BattleStyle.detach(battle, why)
  local st = battle.battleStyle
  if not st then return end
  battle.battleStyle = nil
  if battle.data == st.update then battle.data = st.hostData end
  battle.colorFxReady = nil
  battle.battleStyleFallback = why
  -- (its own style's surround again: see bgMode's answer for a GameCube donor)
  if battle.bgMode then battle.isOpaque = battle:bgMode() ~= "world" end
  log("battle back to its OWN style: %s", tostring(why))
end

-- a Pokemon that joins mid-battle (a send-out of one not checked yet)
function BattleStyle.recheck(battle)
  local st = battle.battleStyle
  if not st then return end
  for _, b in ipairs(battlersOf(battle)) do
    local ok, why = BattleStyle.canDraw(st.ctx, b.mon, st.hostData)
    if not ok then BattleStyle.detach(battle, why); return end
  end
end

-- ---------------------------------------------------------------------------
-- the hooks into BattleState (installed once, from the end of BattleState.lua)
-- ---------------------------------------------------------------------------

-- Does a whole screen of the host's (its party list, its bag) stand over this
-- battle? A YES/NO or a text box does not count.  -- battleui1
function BattleStyle.covered(battle)
  local game = battle.battleStyle and battle.battleStyle.realGame or battle.game
  local states = game and game.stack and game.stack.states or {}
  for i = #states, 1, -1 do
    local s = states[i]
    if s == battle then return false end
    if s and (s.isOpaque or (s.wantsFillScale and s:wantsFillScale())) then return true end
  end
  return false
end

local LAYOUT = {
  gb1 = "classic", gb2 = "classic", gba = "gen3", ds4 = "gen4", ds5 = "gen4", gc = "gen3",
}
BattleStyle.LAYOUT = LAYOUT

function BattleStyle.install(BattleState)
  if BattleState._battleStyleInstalled then return end
  BattleState._battleStyleInstalled = true

  local origEnter = BattleState.enter
  function BattleState:enter(...)
    if self.battleStyle == nil and not self._battleStyleDecided then
      self._battleStyleDecided = true
      local ok, err = pcall(BattleStyle.attach, self)
      if not ok then log("attach failed: %s", tostring(err)) end
    end
    return origEnter(self, ...)
  end

  local origWide = BattleState.isWideBattleLayout
  function BattleState:isWideBattleLayout()
    local st = self.battleStyle
    if not st then return origWide(self) end
    if LAYOUT[st.ctx.family] ~= "classic" then return false end
    if BattleStyle.covered(self) then return false end -- (see holdsUISurface below)
    local options = st.realGame and st.realGame.save and st.realGame.save.options
    return options and options.battleLayout == "wide" or false
  end

  local origG3 = BattleState.gen3Layout
  function BattleState:gen3Layout()
    local st = self.battleStyle
    if not st then return origG3(self) end
    if self:isWideBattleLayout() then return false end
    return LAYOUT[st.ctx.family] == "gen3"
  end

  local origG4 = BattleState.gen4Layout
  function BattleState:gen4Layout()
    local st = self.battleStyle
    if not st then return origG4(self) end
    return LAYOUT[st.ctx.family] == "gen4"
  end

  -- A MOD'S IN-WORLD BATTLE (DRAMATIC_SHAPE / STADIUM2_OVERWORLD_MODELS stage
  -- the fight on the live map and the battle paints no field of its own over
  -- it). A styled battle is the DONOR's screen, field included, so it paints
  -- its own backdrop; the mod's world stays the game's own battles' look.
  local origWorld = BattleState.worldBackdrop
  if type(origWorld) == "function" then
    function BattleState:worldBackdrop(...)
      if self.battleStyle then return false end
      return origWorld(self, ...)
    end
  end

  -- A GAME BOY DONOR ON A GBA / DS HOST: the SGB colour pipeline renders into
  -- a 160x144 pixel canvas and composites it through the host's own display
  -- scaling, which on a non-Game-Boy host is not the Game Boy's (the first
  -- Platinum + Crystal run drew the HUD at ~5x, "Pid" filling the screen).
  -- The flat path draws the same pre-coloured pictures straight onto the
  -- surface, so a Game Boy donor uses it on every host that is not one.
  local origColor = BattleState.colorMode
  function BattleState:colorMode(...)
    local st = self.battleStyle
    if st and LAYOUT[st.ctx.family] == "classic" then
      local hostFam = BattleStyle.familyOf(st.hostVersion)
      if hostFam ~= "gb1" and hostFam ~= "gb2" then return false end
    end
    return origColor(self, ...)
  end

  -- A GAME BOY DONOR'S CATCH ON A HOST THAT IS NOT ONE: the Game Boy screen
  -- loses the Pokemon into the ball (HIDEPIC / the RETURN_MON effect) and
  -- the host's own chain is another generation's, so nothing hid it -- the
  -- caught Pokemon stood on its slot through "was caught" (Platinum + Crystal).
  local origChain = BattleState.ballChain
  if type(origChain) == "function" then
    function BattleState:ballChain(tossAnim, caught, shakes, ball, ...)
      -- the chain measures where the ball lands (the foe's slot, its
      -- elevation, its picture's feet) from the screen it will be drawn on, so
      -- it is built inside the donor's scope: under a Black host Emerald's
      -- elevation table was asked for species 16 by Black's key and the ball
      -- came down on the player's healthbox row
      local res
      if self.battleStyle and not self.battleStyle.inScope then
        res = BattleStyle.scope(self, origChain, self, tossAnim, caught, shakes, ball, ...)
      else
        res = origChain(self, tossAnim, caught, shakes, ball, ...)
      end
      local st = self.battleStyle
      -- COLOSSEUM: the throw is played as Colosseum's ball steps (front/Snag1:
      -- throw, land, as many shakes as the host's roll gave, click or break-out)
      if st and st.ctx.family == "gc" then
        st.ev3 = st.ev3 or {}
        local okB, idx = pcall(function() return require("src.battle.BattleStyle3D").ballIndex(st.hostData, ball) end)
        st.ev3[#st.ev3 + 1] = { kind = "catch", target = self.enemy, caught = caught and true or false,
          shakes = tonumber(shakes) or 0, ballIndex = okB and idx or 4 }
      end
      if st and caught and LAYOUT[st.ctx.family] == "classic" then
        local hostFam = BattleStyle.familyOf(st.hostVersion)
        if hostFam ~= "gb1" and hostFam ~= "gb2" then
          self:actNext(function() self.enemyHidden = true end)
        end
      end
      return res
    end
  end

  -- COLOSSEUM / XD PAINT THE WINDOW, NOT THE UI SURFACE.  -- battleui1
  --
  -- The picture used to be drawn at 640x480 ON the UI surface. That put it in
  -- a 4:3 box on every wide window; and the surface is resized to the host's
  -- own 240x160 (160x144, 256x192) as soon as a party list, a bag or a YES/NO
  -- stands over the battle, so those frames showed one corner of the battle
  -- with the map or the menu in pieces around it. Now the battle is one
  -- picture the size of the window (Renderer.sceneBack, painted by
  -- paintWindow before the states draw), and the surface stays the host's own
  -- for everything the host lays over it.
  local function gcStyle(self)
    local st = self.battleStyle
    return st and st.ctx.family == "gc" and st or nil
  end
  function BattleState:paintsWindow() return gcStyle(self) ~= nil end
  function BattleState:paintWindow()
    if not gcStyle(self) then return end
    return BattleStyle.scope(self, require("src.battle.BattleStyle3D").draw, self)
  end
  -- A DONOR'S SURFACE IS LET GO UNDER THE HOST'S WHOLE SCREENS: a party list
  -- is 240x160 on a GBA host, and centred in a Game Boy donor's 304x144 or over
  -- a DS donor's touch strip it lost its first rows or the line at its bottom.
  -- The battle is behind it, out of sight, for as long as it is up.  -- battleui1
  for name, answer in pairs({ holdsUISurface = false, heldPanelRows = 0 }) do
    local orig = BattleState[name]
    if type(orig) == "function" then
      BattleState[name] = function(self, ...)
        if self.battleStyle and BattleStyle.covered(self) then return answer end
        return orig(self, ...)
      end
    end
  end
  for name, answer in pairs({ holdsUISurface = false, bgMode = "black" }) do
    local orig = BattleState[name]
    if type(orig) == "function" then
      BattleState[name] = function(self, ...)
        if gcStyle(self) then return answer end
        return orig(self, ...)
      end
    end
  end

  -- COLOSSEUM: each move the host performs is played as Colosseum's own (its
  -- move -> sequence table by the move's number; past 354 a move of its type)
  local origPerform = BattleState.performMove
  if type(origPerform) == "function" then
    function BattleState:performMove(user, target, moveInst, isCalled, suppressAnimation, ...)
      local st = self.battleStyle
      -- spread3d1: a move with several targets comes once for each, the later ones without an animation: the same move, one more target
      if st and st.ctx.family == "gc" and suppressAnimation and target and type(moveInst) == "table" then
        local e = st.lastMove3
        if e and e.user == user and e.id == moveInst.id then
          e.targets[#e.targets + 1] = target
          st.hold3 = st.hold3 or { n = 0 } -- hold3d1: the next lines wait for the hits (a move on one target runs on as before: waiting made every battle drag)
        end
      elseif st then st.lastMove3 = nil end
      if st and st.ctx.family == "gc" and not suppressAnimation and type(moveInst) == "table" then
        pcall(function()
          local S3 = require("src.battle.BattleStyle3D")
          local def = st.hostData.moves and st.hostData.moves[moveInst.id]
          local t = self.battleStyle and require("src.battle.BattleStyle").canonType(def and def.type)
          local special = ({ FIRE = 1, WATER = 1, GRASS = 1, ELECTRIC = 1, PSYCHIC = 1, ICE = 1, DRAGON = 1, DARK = 1 })[t or ""]
          st.ev3 = st.ev3 or {}
          st.ev3[#st.ev3 + 1] = { kind = "move", user = user, target = target, move = S3.coloMove(st.hostData, moveInst.id),
            special = special and (tonumber(def and def.power) or 0) > 0 or false, id = moveInst.id, targets = { target } }
          st.lastMove3 = st.ev3[#st.ev3]
        end)
      end
      return origPerform(self, user, target, moveInst, isCalled, suppressAnimation, ...)
    end
  end

  -- the presentation methods: each runs inside the donor's scope
  -- (touchpressed too: a tap is hit-tested against the DONOR's panel -- the DS
  -- strip under a Hoenn battle -- and the Gen 4 handler asks the version first)
  for _, name in ipairs({ "draw", "drawBattleField", "uiSize", "sgbPalettes", "colorMode", "windowStyle",
                          "touchpressed" }) do
    local orig = BattleState[name]
    if type(orig) == "function" then
      BattleState[name] = function(self, ...)
        local st = self.battleStyle
        if not st then return orig(self, ...) end
        -- COLOSSEUM: the whole screen is its 3D scene (src/battle/BattleStyle3D.lua)
        if st.ctx.family == "gc" then
          -- (painted before the states draw: paintWindow above)
          if name == "draw" then return nil end
          -- the HOST's own surface, for the boxes it opens over the battle
          if name == "uiSize" then
            local fam = BattleStyle.familyOf(st.hostVersion)
            if fam == "gba" then return 240, 160 end
            if fam == "ds4" or fam == "ds5" then return 256, 192 end
            return 160, 144
          end
          -- true colour: no zone may remap what a box over the battle inherits
          if name == "sgbPalettes" then
            local w, h = self:uiSize()
            return { { colors = false, x = 0, y = 0, w = w, h = h } }
          end
          if name == "colorMode" or name == "touchpressed" then return false end
          return nil
        end
        return BattleStyle.scope(self, orig, self, ...)
      end
    end
  end

  -- A MESSAGE IS ENCODED WHEN IT STARTS, into the glyph codes of the font in
  -- force -- and the donor's font numbers its glyphs its own way (Emerald's
  -- codes drawn through Platinum's charmap printed "eXZPRWj" for PIKACHU).
  -- So a styled battle encodes its lines in the donor's font.
  local origStart = BattleState.startMessage
  if type(origStart) == "function" then
    function BattleState:startMessage(...)
      local st = self.battleStyle
      if not st or st.inScope or st.ctx.family == "gc" then return origStart(self, ...) end
      local Font = require("src.render.Font")
      BattleStyle.ensureLook(st)
      local hostFont = Font.captureState()
      Font.restoreState(st.ctx.fontSnap)
      local res = { pcall(origStart, self, ...) }
      Font.restoreState(hostFont)
      if not res[1] then error(res[2], 0) end
      return unpack(res, 2, table.maxn(res))
    end
  end

  -- hold3d1 (user: the text and "Choose a POKeMON" ran ahead of the hits): with a Colosseum / XD screen the host's next step waits until
  -- the move's attack, every target's hit and the falls have been shown. A line on screen is typed and read as always.
  local origQueue = BattleState.updateQueue
  if type(origQueue) == "function" then
    function BattleState:updateQueue(...)
      local st = self.battleStyle
      local h = st and st.hold3
      if h then
        local S3 = require("src.battle.BattleStyle3D")
        if self.current then h.said = true end
        if not h.said then -- the "used" line comes first, as it always did: let the queue get to it
          local soon = false
          for i = 1, math.min(4, #(self.queue or {})) do if self.queue[i].text then soon = true break end end
          if soon then return origQueue(self, ...) end
          h.said = true
        end
        local holds, falls = S3.holds(st, h)
        if not (st.ctx.family == "gc" and holds) then st.hold3 = nil
        elseif falls and not (self.queue[1] and self.queue[1].ui) then return origQueue(self, ...) -- (only the falls are left: the "fainted!" lines go with them, a whole screen waits)
        elseif not (self.current or self.waitingUI or self.animPlaying or self.gen3AnimPlaying or self.gen4AnimPlaying or self.draining
          or self.expFilling or (self.waitFrames or 0) > 0) then return true end
      end
      return origQueue(self, ...)
    end
  end

  -- the donor's own picture animations tick with the battle
  local origUpdate = BattleState.update
  function BattleState:update(dt, ...)
    local st = self.battleStyle
    if st then
      for _, per in pairs(st.looks) do
        if per.picAnim and per.picAnim.update then pcall(per.picAnim.update, per.picAnim, dt) end
        if per.monAnim and per.monAnim.update then pcall(per.monAnim.update, per.monAnim, dt) end
      end
      if (self._battleStyleTick or 0) % 30 == 0 then BattleStyle.recheck(self) end
      self._battleStyleTick = (self._battleStyleTick or 0) + 1
    end
    return origUpdate(self, dt, ...)
  end
end

-- ---------------------------------------------------------------------------
-- OPTIONS -> BATTLE STYLE
-- ---------------------------------------------------------------------------

function BattleStyle.label(v, Strings)
  Strings = Strings or function(s) return s end
  if not v then return Strings("OWN") end
  local info = GV().info(v) or {}
  local name = tostring(info.displayName or info.name or v):gsub("^Pok%S* ", "")
  return Strings(name:upper())
end

-- step the stored choice for the running version; returns the new donor or nil
function BattleStyle.step(options, version, dir)
  local list = BattleStyle.choices(version)
  local map = {}
  if type(options.battleUi) == "table" then for k, v in pairs(options.battleUi) do map[k] = v end end
  local cur = map[version]
  local at = 0
  for i, v in ipairs(list) do if v == cur then at = i end end
  local n = #list + 1
  local by = (tonumber(dir) or 1) < 0 and -1 or 1
  local nxt = (at + by) % n
  map[version] = list[nxt]
  -- always a table: an options write folds keys in, so a nil here would
  -- leave the old choice on disk
  options.battleUi = map
  BattleStyle._ctx = {}
  return list[nxt]
end

-- Nil (no row) where there is nothing to choose: no other Pokemon game imported.
function BattleStyle.optionRow(game, Strings)
  Strings = Strings or function(s) return s end
  local version = GV().get()
  if not BattleStyle.familyOf(version) then return nil end
  if not BattleStyle.choices(version)[1] then return nil end
  return { id = "battleUi", label = Strings("BATTLE UI"),
    value = function(g) return BattleStyle.label(BattleStyle.donor(g), Strings) end,
    step = function(g, dir)
      BattleStyle.step(g.save.options, version, dir)
      return true
    end }
end

return BattleStyle
