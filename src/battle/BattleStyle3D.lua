-- BATTLE UI = COLOSSEUM: a Game Boy / GBA / DS battle drawn as Pokemon
-- Colosseum's 3D battle scene (OPTIONS -> BATTLE UI, src/battle/BattleStyle.lua).
--
-- The HOST's BattleState runs the whole battle -- rules, AI, the queue, the
-- text it prints, the menus' choices and the pushed party / bag screens. This
-- module only DRAWS it, with the pieces of Colosseum's own battle
-- (src/colosseum/battle/BattleApp.lua and its installs) and none of its
-- rules: a presenter table with BattleApp's metatable, fed every frame from
-- the host battle, so its camera, stage, models, HP boxes, message window and
-- command / move windows are the ones a Colosseum battle uses.
--
-- WHAT IT NEEDS FROM THE COLOSSEUM RUNTIME, and the stand-in that gives it:
-- BattleApp reads `f.cache` (ColosseumCache, read only), `f.index` (the
-- import's archive index), `f.texCache` (TexCache over the cache), `f.models`
-- (FieldActor's per-file model cache) and `f.scaleIx`; GameWindows / GameUi
-- hang their documents off the same table. Nothing of the Colosseum runtime
-- is booted: no field, no scripts, no audio, no save. The cache must be the
-- current cacheVersion (src/colosseum isReady) or Colosseum is not offered.
--
-- SPECIES: Colosseum numbers its POKeMON the GBA games' INTERNAL way -- 1-251
-- are the national numbers, then Hoenn from 277 in index order -- so a
-- national number past 251 is found by its NAME among the disc's own species
-- names (src/colosseum/online/ColoGen3.lua does the same for link trades).
--
-- RECONSTRUCTED here (said so it is not mistaken for the disc's): which
-- motion plays when (an attack motion on the side whose HP did not drop when
-- the other side's did, the damage motion on the one that dropped, the faint
-- motion at 0 HP), the stage per battle kind (a wild battle on the first
-- outdoor battle field the disc lists, a trainer battle in the Colosseum
-- arena), and the trainer models in the intro (the player's own model; a
-- generic opponent). Move effects (Colosseum's particle FX) are not played.

local S3 = {}

S3.SURFACE_W, S3.SURFACE_H = 640, 480 -- the GameCube's own window space (GameUi)

-- THE PICTURE'S SIZE: the window's, in its own pixels, so it is as wide as the
-- screen and as sharp; its short side is at most MAX_LINES (a phone: PHONE_LINES,
-- a 3D scene at a phone's full 1440 lines is four times the work).  -- battleui1
S3.MAX_LINES, S3.PHONE_LINES = 1080, 720
function S3.pictureSize(pw, ph, phone)
  pw, ph = math.max(64, tonumber(pw) or 640), math.max(64, tonumber(ph) or 480)
  local k = math.max(1, math.min(pw, ph) / (phone and S3.PHONE_LINES or S3.MAX_LINES))
  return math.floor(pw / k + 0.5), math.floor(ph / k + 0.5)
end

-- A WINDOW NARROWER THAN 4:3 (an upright phone) keeps the 4:3 picture's width:
-- the shots are composed for it, so what grows is what is seen above and below.
-- `vp` was made for 4:3; its y row is taken down by the difference.
function S3.tallView(vp, aspect)
  local out = {}
  for i = 1, 16 do out[i] = vp[i] end
  local r = aspect / (4 / 3)
  for i = 5, 8 do out[i] = out[i] * r end
  return out
end
S3.DEX_MAX = 386

local function log(fmt, ...)
  local args = { ... }
  pcall(function() require("src.core.Logger").info("battle style 3D: " .. fmt, unpack(args)) end)
end

-- ---------------------------------------------------------------------------
-- the cache, read only
-- ---------------------------------------------------------------------------

local readyCache = {}

-- is `version`'s Colosseum (or, round 3, XD) cache imported and current?
-- XD's battle scene is XD's own: its stages, models, sequences and windows
-- (src/xd/XdBattle's data, Xd17Battle's camera / sequences, XdBattleHud).  -- battlestyle3
function S3.imported(version)
  if version ~= "colosseum" and version ~= "xd" then return false end
  if readyCache[version] ~= nil then return readyCache[version] end
  local ok, res = pcall(function()
    local Cache = require("src.colosseum.ColosseumCache")
    local cache = Cache.open(version)
    if version == "xd" then -- battlestyle3
      if not require("src.xd").isReady(cache) then return false end
      local doc = cache:loadLua(require("src.xd.XdBattle").PATH)
      return type(doc) == "table" and type(doc.species) == "table" and type(doc.moves) == "table"
    end
    local ready = require("src.colosseum").isReady(cache)
    if not ready then return false end
    return type(cache:loadLua(require("src.colosseum.PkxImport").PATH)) == "table"
  end)
  readyCache[version] = ok and res and true or false
  return readyCache[version]
end

function S3.invalidate() readyCache = {} end

-- the Colosseum field stand-in for a donor context (built once, kept)
function S3.field(ctx)
  if ctx.f3 ~= nil then return ctx.f3 or nil end
  local ok, f = pcall(function()
    local Cache = require("src.colosseum.ColosseumCache")
    local Import = require(ctx.donor == "xd" and "src.xd.XdImport" or "src.colosseum.ColosseumImport") -- battlestyle3
    local cache = Cache.open(ctx.donor)
    local index = cache:loadLua(Import.INDEX)
    assert(type(index) == "table", "no Colosseum / XD index")
    local phone = love and love.system and (love.system.getOS() == "Android" or love.system.getOS() == "iOS")
    local f = { cache = cache, index = index, quality = phone and "half" or "full", scaleIx = 1,
                fonts = {}, models = {}, battleStyle3D = true }
    f.texCache = require("src.colosseum.render.TexCache").new(cache, index, { quality = f.quality })
    return f
  end)
  if not ok then log("no Colosseum field stand-in: %s", tostring(f)) end
  ctx.f3 = ok and f or false
  return ctx.f3 or nil
end

-- BattleApp's data doc for the stand-in
function S3.data(ctx)
  local f = S3.field(ctx)
  if not f then return nil end
  local BA = require("src.colosseum.battle.BattleApp")
  local ok, d = pcall(ctx.donor == "xd" and require("src.xd.XdBattle").data or BA.data, f) -- battlestyle3: XD's battle doc
  return ok and d or nil
end

-- ROUND 3: XD AS THE DONOR. XD's trainer models for the classes the table
-- above picks (Colosseum archive -> XD archive, the disc's own names: rinto =
-- Michael, gba_emr = the Advance-style pair, ippan = the passers-by, ...),
-- RECONSTRUCTED as that table is; a model the disc lacks takes the gender
-- fallback.  -- battlestyle3
S3.XD_MODELS = {
  pkx_ojo_a1 = "pkx_ippan_f_0101", pkx_ojo_a4 = "pkx_ippan_f_0101", pkx_traner_f_a1 = "pkx_trainer_f_0101",
  pkx_traner_m_a1 = "pkx_trainer_m_0101", pkx_sport_f_a1 = "pkx_trainer_f_0101", pkx_sport_m_a1 = "pkx_trainer_m_0101",
  pkx_baba_a_a1 = "pkx_baba1_0101", pkx_jiji_a_a1 = "pkx_jiji1_0101", pkx_grandpa_a1 = "pkx_jiji2_0101",
  pkx_niku_m_a1 = "pkx_niku_m_0101", pkx_rider_m_a1 = "pkx_rider_m_0101", pkx_hunter_m_a1 = "pkx_hunter_m_0101",
  pkx_kenkyuin_a1 = "pkx_research2_0101", pkx_thief_m_a1 = "pkx_thief_m_0101", pkx_agent_m_a1 = "pkx_agent1_m_0101",
  pkx_agent_f_a1 = "pkx_agent1_f_0101", pkx_ojisan_a1 = "pkx_ojisan1_0101", pkx_gym_a_a1 = "pkx_gyma_m_1101",
  pkx_boss_s_a1 = "pkx_bigboss_0101", pkx_agb_m_a1 = "pkx_gba_emr_m_0101", pkx_agb_f_a1 = "pkx_gba_emr_f_0101",
  pkx_warugaki_a1 = "pkx_ippan_m_0101", pkx_battleyama_a1 = "pkx_niku_m_1101", pkx_mania_a1 = "pkx_ippan_m_0101",
  pkx_obo_a1 = "pkx_ippan_m_0101", pkx_geinin_a1 = "pkx_ippan_m_0101", pkx_sensei_a1 = "pkx_jiji1_0101",
  pkx_boss555_a1 = "pkx_bigboss_0101", pkx_ippan_f_a1 = "pkx_ippan_f_0101", pkx_ken_a1 = "pkx_rinto_0101",
}
S3.XD_PLAYER = { m = "pkx_rinto_0101", f = "pkx_gba_emr_f_0101" }
S3.XD_FALLBACK = { m = "pkx_trainer_m_0101", f = "pkx_trainer_f_0101" }
function S3.donorModel(ctx, archive, gender)
  if ctx.donor ~= "xd" then return archive end
  return S3.XD_MODELS[archive or ""] or S3.XD_FALLBACK[gender or "m"] or S3.XD_FALLBACK.m
end

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
local function norm(s)
  if type(s) ~= "string" then return nil end
  return clean(s):upper():gsub("\195\169", "E"):gsub("\195\137", "E"):gsub("[%s%-%.'_]", "")
end
S3.norm = norm

-- the disc's species index for a national number (and the host's name for it)
function S3.speciesFor(ctx, nat, name)
  nat = tonumber(nat)
  if not nat or nat < 1 or nat > S3.DEX_MAX then return nil end
  if nat <= 251 then return nat end
  local d = S3.data(ctx)
  if not d then return nil end
  if not ctx.colByName then
    local byName = {}
    for sp, row in pairs(d.party and d.party.species or {}) do
      local n = norm(d.common and d.common[row.n])
      if n and type(sp) == "number" and sp > 251 then byName[n] = sp end
    end
    ctx.colByName = byName
  end
  local key = norm(name)
  return key and ctx.colByName[key] or nil
end

-- can Colosseum draw `mon` (national `nat`, host name `name`)?
function S3.canDraw(ctx, mon, nat, name)
  nat = tonumber(nat)
  if not nat or nat > S3.DEX_MAX then return false, ("species %s is past Colosseum's dex (386)"):format(tostring(nat)) end
  local form = tonumber(mon and mon.form) or 0
  if form > 0 and nat ~= 201 then return false, ("species %d form %d is not drawn by Colosseum"):format(nat, form) end
  local sp = S3.speciesFor(ctx, nat, name)
  if not sp then return false, ("species %d (%s) has no Colosseum model"):format(nat, tostring(name)) end
  local d = S3.data(ctx)
  local Sum = require("src.colosseum.field.FieldSummary17")
  local archive = d and Sum.archiveFor(d.pkx, sp, 0)
  if not archive or (d.pkx and archive == d.pkx.fallback and sp ~= 1) then
    return false, ("species %d has no Colosseum model"):format(nat)
  end
  return true
end

-- ---------------------------------------------------------------------------
-- the presenter: one per battle, BattleApp's metatable over the host's state
-- ---------------------------------------------------------------------------

local function firstFieldArchive(d, f, pred)
  local BA = require("src.colosseum.battle.BattleApp")
  local ids = {}
  for k in pairs(d.b18 and d.b18.fields or {}) do ids[#ids + 1] = k end
  table.sort(ids)
  for _, k in ipairs(ids) do
    local row = d.b18.fields[k]
    if row and row.archive and pred(row.archive) and BA.findRec(f, row.archive) then return row.archive end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- WHO STANDS FOR THE HOST'S TRAINERS (round 3). Colosseum has no model for a
-- Game Boy / GBA / DS trainer, so the host trainer's CLASS picks a Colosseum
-- trainer model of the same kind and gender (the archive names are the disc's
-- own: ojo = young lady, baba = old woman, warugaki = brat, niku = muscle,
-- battleyama = mountain man, kenkyuin = researcher, agb = the Advance-style
-- trainers ...). Matched by the first keyword found in the class name; a class
-- with no match takes the gender fallback. RECONSTRUCTED (a table, not code).
-- ---------------------------------------------------------------------------
S3.CLASS_MODELS = {
  -- female classes
  { "LASS", "pkx_ojo_a1", "f" }, { "LADY", "pkx_ojo_a1", "f" }, { "BEAUTY", "pkx_ojo_a4", "f" },
  { "PARASOL", "pkx_ojo_a4", "f" }, { "TWINS", "pkx_ojo_a1", "f" }, { "YOUNG COUPLE", "pkx_ojo_a1", "f" },
  { "COOLTRAINER F", "pkx_traner_f_a1", "f" }, { "COOLTRAINERF", "pkx_traner_f_a1", "f" },
  { "ACE TRAINER F", "pkx_traner_f_a1", "f" }, { "COOLTRAINER_F", "pkx_traner_f_a1", "f" },
  { "PICNICKER", "pkx_sport_f_a1", "f" }, { "AROMA", "pkx_sport_f_a1", "f" }, { "BATTLE GIRL", "pkx_sport_f_a1", "f" },
  { "SWIMMER F", "pkx_sport_f_a1", "f" }, { "SWIMMERF", "pkx_sport_f_a1", "f" }, { "TRIATHLETE", "pkx_sport_f_a1", "f" },
  { "HEX MANIAC", "pkx_baba_a_a1", "f" }, { "CHANNELER", "pkx_baba_a_a1", "f" }, { "MEDIUM", "pkx_baba_a_a1", "f" },
  { "OLD COUPLE", "pkx_baba_a_a1", "f" }, { "KIMONO", "pkx_ojo_a4", "f" }, { "TEACHER", "pkx_ippan_f_a1", "f" },
  { "NURSE", "pkx_ippan_f_a1", "f" }, { "BREEDER", "pkx_ippan_f_a1", "f" }, { "SKIER", "pkx_sport_f_a1", "f" },
  { "MAGMA ADMIN", "pkx_agent_f_a1", "f" }, { "AQUA ADMIN", "pkx_agent_f_a1", "f" },
  -- male classes
  { "YOUNGSTER", "pkx_warugaki_a1", "m" }, { "BUG CATCHER", "pkx_warugaki_a1", "m" }, { "SCHOOL KID", "pkx_warugaki_a1", "m" },
  { "TUBER", "pkx_warugaki_a1", "m" }, { "NINJA BOY", "pkx_warugaki_a1", "m" },
  { "HIKER", "pkx_battleyama_a1", "m" }, { "RUIN MANIAC", "pkx_battleyama_a1", "m" },
  { "FISHERMAN", "pkx_ojisan_a1", "m" }, { "SAILOR", "pkx_niku_m_a1", "m" }, { "BLACK BELT", "pkx_niku_m_a1", "m" },
  { "BLACKBELT", "pkx_niku_m_a1", "m" }, { "BATTLER", "pkx_niku_m_a1", "m" }, { "GUITARIST", "pkx_rider_m_a1", "m" },
  { "BIKER", "pkx_rider_m_a1", "m" }, { "CUE BALL", "pkx_rider_m_a1", "m" }, { "ROUGHNECK", "pkx_rider_m_a1", "m" },
  { "COOLTRAINER M", "pkx_traner_m_a1", "m" }, { "COOLTRAINERM", "pkx_traner_m_a1", "m" }, { "COOLTRAINER_M", "pkx_traner_m_a1", "m" },
  { "ACE TRAINER", "pkx_traner_m_a1", "m" }, { "GENTLEMAN", "pkx_jiji_a_a1", "m" }, { "SAGE", "pkx_jiji_a_a1", "m" },
  { "SCIENTIST", "pkx_kenkyuin_a1", "m" }, { "SUPER NERD", "pkx_mania_a1", "m" }, { "POKEMANIAC", "pkx_mania_a1", "m" },
  { "MANIAC", "pkx_mania_a1", "m" }, { "BIRD KEEPER", "pkx_sport_m_a1", "m" }, { "CAMPER", "pkx_sport_m_a1", "m" },
  { "SWIMMER", "pkx_sport_m_a1", "m" }, { "BOARDER", "pkx_sport_m_a1", "m" }, { "RICH BOY", "pkx_obo_a1", "m" },
  { "POKEFAN", "pkx_ojisan_a1", "m" }, { "JUGGLER", "pkx_geinin_a1", "m" }, { "CLOWN", "pkx_geinin_a1", "m" },
  { "GRUNT", "pkx_agent_m_a1", "m" }, { "ROCKET", "pkx_agent_m_a1", "m" }, { "BURGLAR", "pkx_thief_m_a1", "m" },
  { "OLD MAN", "pkx_grandpa_a1", "m" }, { "ELDER", "pkx_grandpa_a1", "m" }, { "EXPERT", "pkx_sensei_a1", "m" },
  { "PKMN RANGER", "pkx_hunter_m_a1", "m" }, { "POKEMON RANGER", "pkx_hunter_m_a1", "m" }, { "COLLECTOR", "pkx_mania_a1", "m" },
  -- the big names (by class): leaders, the League, rivals
  { "LEADER", "pkx_gym_a_a1", nil }, { "ELITE", "pkx_boss_s_a1", nil }, { "CHAMPION", "pkx_boss_s_a1", nil },
  { "RIVAL", "pkx_agb_m_a1", nil }, { "MAGMA LEADER", "pkx_boss555_a1", "m" }, { "AQUA LEADER", "pkx_boss555_a1", "m" },
}
S3.GENDER_FALLBACK = { m = "pkx_traner_m_a1", f = "pkx_traner_f_a1" }
-- female leaders / rivals keep their gender: these classes' female model
S3.FEMALE_OF = { pkx_gym_a_a1 = "pkx_traner_f_a1", pkx_boss_s_a1 = "pkx_agent_f_a1", pkx_agb_m_a1 = "pkx_agb_f_a1" }
-- the player: a female player is never WES
S3.PLAYER_MODELS = { m = "pkx_ken_a1", f = "pkx_agb_f_a1" }
-- host trainers known to be women whose class name does not say so
S3.FEMALE_NAMES = { ROXANNE = true, FLANNERY = true, WINONA = true, TATE = false, LIZA = true, PHOEBE = true,
  GLACIA = true, MISTY = true, ERIKA = true, SABRINA = true, WHITNEY = true, JASMINE = true, CLAIR = true,
  KAREN = true, LORELEI = true, AGATHA = true, MAY = true, LEAF = true, KRIS = true, LYRA = true, DAWN = true,
  GARDENIA = true, FANTINA = true, CANDICE = true, CYNTHIA = true, BERTHA = true, ROXIE = false, JANINE = true }

-- the Colosseum model for the host's opposing trainer: archive, gender, why
function S3.trainerModel(trainer)
  local t = type(trainer) == "table" and trainer or {}
  local class = tostring(t.className or t.class or t.trainerClass or t.id or t.name or ""):upper():gsub("_", " ")
  local name = tostring(t.name or ""):upper()
  local female = t.female == true or t.gender == "female" or t.gender == 1 or S3.FEMALE_NAMES[name] == true
  if t.female == false then female = false end
  for _, row in ipairs(S3.CLASS_MODELS) do
    if class:find(row[1], 1, true) then
      local g = row[3] or (female and "f" or "m")
      if row[3] == nil and female then return S3.FEMALE_OF[row[2]] or S3.GENDER_FALLBACK.f, "f", "class " .. row[1] .. " (female)" end
      if row[3] == "f" or female and row[3] == nil then return row[2], "f", "class " .. row[1] end
      if female then return S3.GENDER_FALLBACK.f, "f", "class " .. row[1] .. " but a woman" end
      return row[2], g, "class " .. row[1]
    end
  end
  if female then return S3.GENDER_FALLBACK.f, "f", "gender fallback" end
  return S3.GENDER_FALLBACK.m, "m", "gender fallback"
end

function S3.playerModel(save)
  local g = save and save.player and save.player.gender
  local female = g == "girl" or g == "female" or g == 1
  return female and S3.PLAYER_MODELS.f or S3.PLAYER_MODELS.m, female and "f" or "m"
end

-- a move past the disc's 354: a move of the same type that it has (generic)
S3.TYPE_MOVE = { NORMAL = 33, FIGHTING = 2, FLYING = 64, POISON = 40, GROUND = 189, ROCK = 88, BUG = 141,
  GHOST = 122, STEEL = 232, FIRE = 52, WATER = 55, GRASS = 22, ELECTRIC = 84, PSYCHIC = 93, ICE = 181,
  DRAGON = 82, DARK = 44, MYSTERY = 33, FAIRY = 186 }
function S3.coloMove(hostData, id)
  local def = hostData and hostData.moves and hostData.moves[id]
  local n = (def and tonumber(def.index)) or tonumber(id)
  if n and n >= 1 and n <= 354 then return n end
  local BS = require("src.battle.BattleStyle")
  return S3.TYPE_MOVE[BS.canonType(def and def.type) or "NORMAL"] or 33
end

-- the ball row index (Catch39: 1 MASTER .. 12 PREMIER) of a host ball item
S3.BALL_INDEX = { MASTER = 1, ULTRA = 2, GREAT = 3, POKE = 4, SAFARI = 5, NET = 6, DIVE = 7, NEST = 8,
  REPEAT = 9, TIMER = 10, LUXURY = 11, PREMIER = 12 }
function S3.ballIndex(hostData, ball)
  local def = hostData and hostData.items and hostData.items[ball]
  local nm = tostring(def and def.name or ball):upper():gsub("[^A-Z]", "")
  for k, v in pairs(S3.BALL_INDEX) do if nm:find(k, 1, true) == 1 then return v end end
  return 4
end

function S3.presenter(battle)
  local st = battle.battleStyle
  if st.p3 ~= nil then return st.p3 or nil end
  local ok, p = pcall(function()
    local BA = require("src.colosseum.battle.BattleApp")
    -- ROUND 3: Colosseum's renderer passes (render/gfx: the stage's own lights
    -- and fog through Gfx.bind(self, "battle"), materials, TEV) and its move /
    -- ball effects (battle/fx/Fx1 and the rounds it chains: sequences,
    -- particles, shakes, the send-out run, the snag / catch steps of
    -- front/Snag1). Not Battle Mode's intro / camera wrappers.
    pcall(function() require("src.colosseum.render.gfx.Gfx").installGlobal() end)
    pcall(function() require("src.colosseum.battle.Wzx33").install() end)
    pcall(function() require("src.colosseum.battle.Ps35Battle").install() end)
    pcall(function() require("src.colosseum.battle.Cam36Battle").install() end)
    pcall(function() require("src.colosseum.battle.Cam37Battle").install() end)
    pcall(function() require("src.colosseum.battle.fx.Fx1").install() end)
    pcall(function() require("src.colosseum.front.Snag1").install() end)
    local ctx = st.ctx
    local f = assert(S3.field(ctx), "no field stand-in")
    local d = assert(S3.data(ctx), "no Colosseum battle data")
    local p = setmetatable({ f = f, d = d, id = 0, row = {}, opts = {}, t = 0, queue = {}, actors = {}, monActors = {},
      phase = "intro", log = {}, stats = { turns = 0, lines = 0, motions = 0, drawMs = 0, poseMs = 0 },
      b = { sides = { { active = {}, party = {} }, { active = {}, party = {} } } }, trainers = {} }, BA)
    p.ctx = { fight = d.fight, common = d.common, moveName = function(id) return (p.xdNames and p.xdNames[id]) or S3.hostMoveName(battle, id) end } -- battlestyle3: xdNames
    -- THE STAGE: the Colosseum arena for a trainer, the first open field for a wild one
    local wantArena = battle.kind == "trainer" or battle.kind == "link"
    local isXd = ctx.donor == "xd" -- battlestyle3: XD's own stage rows (a Poke Spot for a wild battle)
    p.xd = isXd or nil
    p.noEmptyLine = isXd or nil -- battleui1: no empty line bubble between the host's lines
    local archive = (isXd and not wantArena) and firstFieldArchive(d, f, function(a) return a:find("^esaba") ~= nil end) or nil
    archive = archive or wantArena and firstFieldArchive(d, f, function(a) return a:find("colo", 1, true) ~= nil end)
      or firstFieldArchive(d, f, function(a) return a:find("colo", 1, true) == nil end)
      or firstFieldArchive(d, f, function() return true end)
    p.stageName = archive
    local rec = archive and BA.findRec(f, archive)
    if rec then
      local okM, mesh = pcall(require("src.colosseum.render.CmdlMesh").load, f.cache, rec.file, f.texCache)
      if okM and mesh then p.stage = mesh; p.stageRec = rec end
    end
    -- THE TRAINERS (round 3): the player's model by the host player's gender,
    -- the foe's by the host trainer's class and gender (S3.CLASS_MODELS)
    local game = st.realGame or battle.game
    local pArch, pG = S3.playerModel(game and game.save)
    if isXd then pArch = S3.XD_PLAYER[pG] or S3.XD_PLAYER.m end -- battlestyle3: Michael / the Advance-style girl
    p.trainers[1] = p:actorFor(pArch, 0, BA.TRAINER_Z, 180) or p:actorFor(isXd and S3.XD_PLAYER.m or "pkx_ken_a1", 0, BA.TRAINER_Z, 180)
    p.playerModel = pArch
    if battle.kind == "trainer" then
      local fArch, fG, why = S3.trainerModel(battle.trainer)
      fArch = S3.donorModel(ctx, fArch, fG) -- battlestyle3
      local fb = isXd and S3.XD_FALLBACK or S3.GENDER_FALLBACK -- battlestyle3
      p.trainers[2] = p:actorFor(fArch, 0, -BA.TRAINER_Z, 0) or p:actorFor(fb[fG] or fb.m, 0, -BA.TRAINER_Z, 0)
      p.foeModel = fArch
      log("trainer %s / %s -> %s (%s); player %s -> %s", tostring(battle.trainer and battle.trainer.className),
        tostring(battle.trainer and battle.trainer.name), fArch, why, pG, pArch)
    end
    -- the stage's camera clip test (field/CameraOcclusion over its render triangles)
    pcall(function()
      local Cmdl = require("src.colosseum.CmdlFormat")
      local bytes = rec and Cmdl.decompress(f.cache:read(rec.file) or "")
      p.occ = bytes and require("src.colosseum.field.CameraOcclusion").new(bytes) or nil
    end)
    -- THE STAGE AS A COLOSSEUM BATTLE LOADS IT (models/StageAnim.load, what
    -- BattleApp:loadScene runs): the moving parts and the small sets -- one of
    -- them the SKY dome on the outdoor stages -- drawn in the stage's pass
    pcall(require("src.colosseum.models.StageAnim").load, p)
    local SkyFar = require("src.colosseum.models.SkyFar")
    -- XD: its own sequences, particles and battle camera (Xd17Battle: what an
    -- XD battle attaches; the arena's fly-over too)  -- battlestyle3
    if isXd then
      local okX, errX = pcall(require("src.xd.Xd17Battle").attach, p)
      if not okX then log("XD sequences not attached: %s", tostring(errX)) end
      p.camera = function(self, vw, vh)
        local vp, view = BA.camera(self, vw, vh)
        if vp and view and not SkyFar.OFF then
          local okE, vp2 = pcall(SkyFar.extend, vp, view, SkyFar.FAR)
          if okE and vp2 then return vp2, view end
        end
        return vp, view
      end
      log("battle on %s (%s), XD's scene", tostring(archive), tostring(battle.kind))
      return p
    end
    p.camera = function(self, vw, vh)
      local Cam36 = require("src.colosseum.battle.Cam36Battle")
      local MM = require("src.colosseum.render.ModelMesh")
      local okV, vp, view = pcall(Cam36.view, self, vw, vh)
      -- A SHOT INSIDE OR BEHIND THE SCENERY is replaced by the nearest clear
      -- standard shot (BattleApp's own fixed view, then its mirror)
      local c = self.cam36
      if okV and vp and c and c.eye and c.at and self.occ then
        local hit = self.occ:firstHit(c.at[1], c.at[2] + 4, c.at[3], c.eye[1], c.eye[2], c.eye[3])
        if hit and hit < 0.97 then
          self.stats.clipped = (self.stats.clipped or 0) + 1
          if self.stats.clipped % 120 == 1 then
            log("camera shot inside / behind %s's scenery (hit %.2f): standard shot instead (%d frames so far)",
              tostring(self.stageName), hit, self.stats.clipped)
          end
          vp = nil
        end
      end
      -- ...AND A SHOT WHOSE EYE IS INSIDE A POKeMON (a close-up on a big model:
      -- the camera stood inside Onix / Wailord) is replaced the same way  -- battlestyle2
      if okV and vp and c and c.eye and S3.eyeInsideModel(self, c.eye) then
        self.stats.inModel = (self.stats.inModel or 0) + 1
        if self.stats.inModel % 120 == 1 then log("camera shot inside a POKeMON model: standard shot instead (%d frames so far)", self.stats.inModel) end
        vp = nil
      end
      if not (okV and vp) then
        local std = S3.clearStandardShot(self)
        if std then
          view = MM.lookAt(std.eye[1], std.eye[2], std.eye[3], std.at[1], std.at[2], std.at[3])
          vp = MM.mul4(MM.perspective(math.rad(std.fov or 40), vw / vh, 2, 4000), view)
        else
          vp, view = BA.camera(self, vw, vh)
        end
      end
      -- ...and the sky lies past the battle camera's 4,000 far plane, so the
      -- projection's far plane moves out to SkyFar.FAR as in Colosseum's own
      -- battles (models/SkyFar.attachBattle)
      if vp and view and not SkyFar.OFF then
        local okE, vp2 = pcall(SkyFar.extend, vp, view, SkyFar.FAR)
        if okE and vp2 then return vp2, view end
      end
      return vp, view
    end
    log("battle on %s (%s)", tostring(archive), tostring(battle.kind))
    return p
  end)
  if ok and p.camera and not p.tall then -- battleui1: an upright window
    p.tall = true
    local cam = p.camera
    p.camera = function(self, vw, vh, ...)
      if vw / vh >= 4 / 3 - 0.01 then return cam(self, vw, vh, ...) end
      local vp, view = cam(self, math.floor(vh * 4 / 3 + 0.5), vh, ...)
      return vp and S3.tallView(vp, vw / vh), view
    end
  end
  if not ok then log("presenter failed: %s", tostring(p)) end
  st.p3 = ok and p or false
  return st.p3 or nil
end

-- is the eye inside a standing POKeMON / trainer model? (its bounds from the
-- model record, a little margin)  -- battlestyle2
function S3.eyeInsideModel(p, eye)
  local function inside(a)
    if not a or a.hidden then return false end
    local rec = a.m and a.m.rec
    local hw = 6
    if rec and rec.bmax and rec.bmin then
      hw = math.max(math.abs(rec.bmax[1] - rec.bmin[1]), math.abs(rec.bmax[3] - rec.bmin[3])) * 0.5
    end
    local h = tonumber(a.height) or 17
    local dx, dz = eye[1] - (a.x or 0), eye[3] - (a.z or 0)
    return dx * dx + dz * dz < (hw + 2) * (hw + 2) and eye[2] < (a.y or 0) + h + 2
  end
  for _, a in pairs(p.actors or {}) do if inside(a) then return true end end
  for _, a in pairs(p.trainers or {}) do if inside(a) then return true end end
  return false
end

-- BattleApp's fixed view and its mirror, the first whose sight line is clear
function S3.clearStandardShot(p)
  local BA = require("src.colosseum.battle.BattleApp")
  local c = BA.CAM
  local shots = {
    { eye = c.eye, at = c.at, fov = c.fov },
    { eye = { -c.eye[1], c.eye[2], c.eye[3] }, at = { -c.at[1], c.at[2], c.at[3] }, fov = c.fov },
    { eye = { c.eye[1] * 0.6, c.eye[2] * 1.4, c.eye[3] * 0.7 }, at = c.at, fov = c.fov + 6 },
  }
  for _, sh in ipairs(shots) do
    local hit = p.occ and p.occ:firstHit(sh.at[1], sh.at[2] + 4, sh.at[3], sh.eye[1], sh.eye[2], sh.eye[3])
    if (not hit or hit >= 0.97) and not S3.eyeInsideModel(p, sh.eye) then return sh end -- battlestyle2: not inside a model either
  end
  return shots[1]
end

-- hold3d1: is the move still being shown? h = { n = frames without anything new }: never longer than HOLD_MAX on one thing
S3.HOLD_MAX = 600
function S3.holds(st, h)
  local p = st.p3
  if not p then return false end
  local waiting = st.ev3 and #st.ev3 or 0
  local drains = p.fxDrains and #p.fxDrains or 0
  if waiting == 0 and drains == 0 and p.cur == nil and #(p.queue or {}) == 0 then return false end
  local key = #(p.queue or {}) + 100 * waiting
  if h.cur ~= p.cur or h.key ~= key then h.cur, h.key, h.n = p.cur, key, 0 end
  h.n = h.n + 1
  local falls = waiting == 0 and drains == 0
  local function fall(e) return not (e.t == "msg" or e.t == "hp" or e.t == "motion" and e.motion ~= "faint") end -- (falls, and who steps up after them)
  if p.cur and not fall(p.cur) then falls = false end
  for _, e in ipairs(p.queue or {}) do if not fall(e) then falls = false end end
  return h.n <= S3.HOLD_MAX, falls
end

-- a hit of such a move starts: its bar goes down with it
function S3.hitDrain(p)
  local e = p.cur
  if not (p.spread3 and e and e.t == "motion" and e.motion == "damage" and e.mon and not e.drain3) then return end
  e.drain3 = true
  local m = e.mon
  local to = p.real3 and p.real3[m]
  if to and to < (m.hp or 0) then
    m.drain3 = { from = m.hp, to = to, t0 = p.t, secs = require("src.colosseum.battle.fx.KoOrder1").drainSeconds(m.hp, to, m.max) }
  end
end

S3.SPREAD_S = 10 -- spread3d1: seconds a move's later targets are waited for

-- expbar1: the host's EXP as the box shows it: fills in the original's time (battle/ExpBar1), a level's top first, then the next level
function S3.expShown(p, m, level, frac)
  local X = require("src.colosseum.battle.ExpBar1")
  local v = m.exp3
  if not v or level < v.lv or (level == v.lv and frac < v.f - 1e-6) or level > v.lv + 5 then v = { lv = level, f = frac }; m.exp3 = v; return v.lv, v.f end
  if v.to == nil and (level > v.lv or frac > v.f + 1e-6) then
    v.from, v.to, v.t0 = v.f, level > v.lv and 1 or frac, p.t
    v.secs = X.seconds(v.from, v.to, 1)
    X.stats.bars = X.stats.bars + 1
    if not p.xd then pcall(function() require("src.colosseum.ColosseumAudio").play(X.SOUND, p.f and p.f.cache) end) end -- (Colosseum's sound number)
  end
  if v.to then
    local k = math.min(1, math.max(0, (p.t - v.t0) / v.secs))
    v.f = v.from + (v.to - v.from) * k
    if k >= 1 then
      v.to = nil
      if level > v.lv then v.lv, v.f = v.lv + 1, 0 end
    end
  end
  return v.lv, v.f
end

function S3.hostMoveName(battle, id)
  local st = battle.battleStyle
  local data = st and st.hostData or battle.data
  local def = data and data.moves and data.moves[id]
  return def and def.name or tostring(id)
end

-- the presenter's POKeMON record for a host battler (one per battler table)
local function monFor(p, b, isPlayer, st)
  p.monOf = p.monOf or setmetatable({}, { __mode = "k" })
  local m = p.monOf[b]
  if not m then m = {}; p.monOf[b] = m end
  local mon = b.mon
  local BS = require("src.battle.BattleStyle")
  local nat = BS.nationalOf(st.hostData, b.species or mon.species)
  local hdef = st.hostData and st.hostData.pokemon and st.hostData.pokemon[b.species or mon.species]
  m.name = b.name or (hdef and hdef.name) or "?"
  m.level = mon.level
  m.hp = math.max(0, math.floor(tonumber(b.shownHP) or tonumber(mon.hp) or 0))
  -- hold3d1: a move on several targets: each bar drops at its own hit (the host drains them later, all at once)
  local d3 = m.drain3
  if d3 then
    local v = math.max(d3.to, math.floor(d3.from + (d3.to - d3.from) * math.min(1, (p.t - d3.t0) / d3.secs) + 0.5))
    if m.hp <= d3.to or p.t - d3.t0 > 30 then m.drain3 = nil else m.hp = math.min(m.hp, v) end
  end
  m.shown = m.hp
  m.max = math.max(1, tonumber(mon.stats and mon.stats.hp) or tonumber(mon.maxHp) or 1)
  -- the host's status ("PAR", "SLP" ...) in the HP box's own sprite codes
  -- (battle/Battle19 STATUS_SPRITE: psn tox par brn frz slp)
  local stt = b.shownStatus or mon.status
  stt = type(stt) == "string" and stt:lower():sub(1, 3) or nil
  if stt == "" then stt = nil end
  m.status = stt
  local okG, gnd = pcall(require("src.pokemon.Pokemon").genderOf, st.hostData, mon)
  m.gender = okG and (gnd == "male" and 0 or (gnd == "female" and 1 or nil)) or nil
  m.species = S3.speciesFor(st.ctx, nat, hdef and hdef.name)
  -- THE EXP BAR: the host's fraction of this level (its own growth curve),
  -- laid on the box's Gen 3 table (battle/Battle19 expProgress, growth 0)
  if isPlayer and hdef then
    pcall(function()
      local Growth = require("src.pokemon.Growth")
      local base = Growth.expForLevel(hdef.growthRate, mon.level, st.hostData.growth_rates)
      local nxt = Growth.expForLevel(hdef.growthRate, mon.level + 1, st.hostData.growth_rates)
      local frac = nxt > base and math.max(0, math.min(1, ((mon.exp or 0) - base) / (nxt - base))) or 0
      local I = require("src.colosseum.SummaryImport")
      local lvS = mon.level
      lvS, frac = S3.expShown(p, m, mon.level, frac) -- expbar1
      m.level = lvS
      local lo, hi = I.expFor(0, lvS), I.expFor(0, lvS + 1)
      m.growth, m.exp = 0, lo + frac * (hi - lo)
    end)
  end
  m.side = isPlayer and 1 or 2
  return m
end

-- the 3D actor for a record (rebuilt when its species changes)
local function actorFor(p, m, slot)
  local a = p.actors[m]
  if a and a.sp == m.species then return a end
  local BA = require("src.colosseum.battle.BattleApp")
  local Sum = require("src.colosseum.field.FieldSummary17")
  local archive = Sum.archiveFor(p.d.pkx, m.species, 0)
  local k = m.side
  local x = (slot == 1 and -1 or 1) * BA.MON_X * (k == 1 and 1 or -1)
  if slot == 0 then x = 0 end
  local z = k == 1 and BA.MON_Z or -BA.MON_Z
  a = p:actorFor(archive, x, z, k == 1 and 180 or 0) or false
  if a then a.sp = m.species; a.mon = m end
  p.actors[m] = a
  return a or nil
end

local GOLD = { 1, 0.86, 0.35, 1 }

-- one frame: the host battle -> the presenter -> Colosseum's draw
function S3.draw(battle)
  local st = battle.battleStyle
  local p = S3.presenter(battle)
  local g = love.graphics
  local Renderer = require("src.render.Renderer")
  local phone = love.system and (love.system.getOS() == "Android" or love.system.getOS() == "iOS")
  local pw, ph = Renderer:pixelSize()
  local W, H = S3.pictureSize(pw, ph, phone)
  if not st.back or st.back:getWidth() ~= W or st.back:getHeight() ~= H then
    if st.back then st.back:release() end
    st.back = g.newCanvas(W, H, { dpiscale = 1 })
    st.back:setFilter("linear", "linear")
  end
  g.push("all")
  g.origin()
  g.setScissor()
  g.setShader()
  g.setCanvas({ st.back, stencil = true }) -- (XD's face pictures are cut round with a stencil)
  g.clear(0, 0, 0, 1)
  local ok, err = true, nil
  if p then ok, err = pcall(S3.paint, battle, p, W, H) end
  g.pop()
  Renderer.sceneBack = st.back
  if not ok then error(err, 0) end
end

function S3.covered(battle) return require("src.battle.BattleStyle").covered(battle) end

function S3.paint(battle, p, W, H)
  local st = battle.battleStyle
  local now = love.timer.getTime()
  local dt = math.min(0.1, now - (p.lastT or now))
  p.lastT = now
  -- the two sides' battlers, as Colosseum records
  local sides = { {}, {} }
  local function add(b, isPlayer)
    if type(b) == "table" and b.mon then sides[isPlayer and 1 or 2][#sides[isPlayer and 1 or 2] + 1] = b end
  end
  local seen = {}
  for _, side in pairs(battle.sides or {}) do
    for _, b in pairs(side.battlers or {}) do if not seen[b] then seen[b] = true; add(b, b.isPlayer) end end
  end
  if not seen[battle.player or false] then add(battle.player, true) end
  if not seen[battle.enemy or false] then add(battle.enemy, false) end
  local intro = (battle.introSlide or 0) > 0 or battle.showEnemyTrainer
  -- ROUND 3: the host's battle is fed to Colosseum's own event queue
  -- (BattleApp:next / eventDone and the fx rounds wrapped around them), so the
  -- send-outs, recalls, moves, hits, falls and catches play Colosseum's
  -- sequences, particles, camera shots and motions in its own order and timing.
  local busy = p.cur ~= nil or #p.queue > 0
  local catching = p.cur and p.cur.t == "snagseq"
  local later = {}
  local appeared = {}
  for k = 1, 2 do
    local active = {}
    for i, b in ipairs(sides[k]) do
      local m = monFor(p, b, k == 1, st)
      local a = m.species and actorFor(p, m, #sides[k] == 1 and 0 or i)
      if a then
        -- (a switch stands the new one on its double-battle mark; alone, the side's middle)
        if #sides[k] == 1 and math.abs(a.x or 0) == require("src.colosseum.battle.BattleApp").MON_X then a.x = 0 end
        local hostHidden = false
        if k == 2 and (battle.enemyHidden or battle.showEnemyTrainer or battle.enemySendingOut) then hostHidden = true end
        if k == 1 and (battle.sendingOut or battle.playerHidden) then hostHidden = true end
        if (battle.introSlide or 0) > 0 and battle.kind == "trainer" then hostHidden = true end
        if k == 2 and battle.result == "caught" then hostHidden = true end
        p.onField = p.onField or setmetatable({}, { __mode = "k" })
        -- (one place per battler: in a double battle one place per SIDE saw the
        -- two partners replace each other every frame, and neither was shown)
        local place = k * 10 + i
        local was = p.onField[place]
        if not hostHidden and was ~= m then
          -- a send-out (or a switch: the one before is recalled into its ball)
          if was and p.actors[was] and (was.hp or 0) > 0 then
            p:push({ t = "switch", out = was, mon = m, side = k, slot = i })
          else
            a.hidden = true
            if not appeared[k] then appeared[k] = true; p:push({ t = "appear", side = k }) end
          end
          p.onField[place] = m
        end
        if not hostHidden and not catching and not busy and a.hidden and p.onField[place] == m and (m.hp or 0) > 0 then
          a.hidden = false
        end
        if hostHidden and not catching and not busy then a.hidden = true end
        -- a drop in HP is the hit (Colosseum's damage motion + its move's damage
        -- sequence); 0 HP the fall, then the faint (the ball's down-in)
        p.lastHp = p.lastHp or setmetatable({}, { __mode = "k" })
        -- (the battler's real HP, which changes once per hit; the box shows the draining one)
        local real = math.max(0, math.floor(tonumber(b.mon.hp) or 0))
        local last = p.lastHp[b]
        if last and real < last and last > 0 then
          later[#later + 1] = { t = "motion", mon = m, motion = "damage" }
          p.real3 = p.real3 or setmetatable({}, { __mode = "k" }); p.real3[m] = real
          if real <= 0 then
            later[#later + 1] = { t = "motion", mon = m, motion = "faint" }
            later[#later + 1] = { t = "faint", mon = m }
          end
        end
        p.lastHp[b] = real
        active[#active + 1] = m
      end
    end
    p.b.sides[k].active = active
  end
  -- the host's moves and throws, as recorded by the hooks (S3.noteMove / noteCatch)
  for _, ev in ipairs(st.ev3 or {}) do
    if ev.kind == "move" then
      local um = p.monOf and p.monOf[ev.user]
      local tm = ev.target and p.monOf and p.monOf[ev.target]
      if um then
        p:push({ t = "msg", silent3 = true, vars = { [0x0F] = um, [0x28] = { move = ev.move } } })
        -- spread3d1 (user: "the camera only showed the first pokemon hit by the self destruct move, you can hear it go off on the others")
        local all = { tm }
        for _, tb in ipairs(ev.targets or {}) do local o = p.monOf[tb]; if o and o ~= tm and o ~= um then all[#all + 1] = o end end
        p.spread3 = #all > 1 and { at = p.t } or nil
        p:push({ t = "motion", mon = um, motion = ev.special and "special" or "attack", targets = all, keepPend = #all > 1 or nil })
      end
    elseif ev.kind == "catch" then
      local tm = ev.target and p.monOf and p.monOf[ev.target]
      local okR, steps = pcall(function()
        local Snag1 = require("src.colosseum.front.Snag1")
        local doc = require("src.colosseum.front.Front1Import").load(p.f.cache)
        local row = doc and doc.balls and (doc.balls[ev.ballIndex] or doc.balls[4] or doc.balls[0])
        return Snag1.steps(row, ev.caught, ev.shakes)
      end)
      if okR and type(steps) == "table" and tm then
        for _, e in ipairs(steps) do e.mon = tm; p:push(e) end
        if ev.caught then p:push({ t = "faint", mon = tm, caught = true }) end
      end
    end
  end
  st.ev3 = {}
  S3.hitDrain(p)
  if p.spread3 and #later > 1 then -- hold3d1: every hit first, then the falls
    local hits, falls = {}, {}
    for _, e in ipairs(later) do local l = e.motion == "damage" and hits or falls; l[#l + 1] = e end
    for _, e in ipairs(falls) do hits[#hits + 1] = e end
    later = hits
  end
  for _, e in ipairs(later) do p:push(e) end
  if p.spread3 and p.t - p.spread3.at > S3.SPREAD_S and not p.cur and #p.queue == 0 then p.spread3, p.cam36pend, p.fx4move = nil, nil, nil end -- (a target it missed: poison later in the turn is no hit of it)
  -- the trainers stand during the intro (and the thrower stands for a catch)
  for k, a in pairs(p.trainers) do
    if a then
      a.hidden = not intro
      if k == 2 then a.hidden = not (battle.showEnemyTrainer or (intro and battle.kind == "trainer")) end
      if k == 1 and catching then a.hidden = false end
    end
  end
  -- a queue that stops moving is dropped (logged): the host's battle never waits on it
  if p.cur and p.cur.t0 and p.t - p.cur.t0 > 8 or #p.queue > 24 then
    log("Colosseum event queue reset (%s, %d queued)", tostring(p.cur and p.cur.t), #p.queue)
    p.queue, p.cur = {}, nil
  end
  -- a Colosseum "msg" event carries no line of its own here (the host's line is
  -- shown): it only names the move for the fx, and ends at once
  if not p.msg then p.msg = { text = "", t = 0 } end
  if p.cur and p.cur.t == "msg" and p.cur.silent3 then p.msg.skip, p.msg.full = true, true end
  p.statT = (p.statT or 0) + dt
  if p.statT > 10 then
    p.statT = 0
    pcall(function()
      local MF = package.loaded["src.colosseum.battle.fx.MoveFx1"]
      local W3 = package.loaded["src.colosseum.battle.Wzx33"]
      local sn = package.loaded["src.colosseum.front.Snag1"]
      log("fx stats: MoveFx1 attack %s damage %s missing %s live %s; Wzx33 started %s missing %s; snag steps %s gaveUp %s; clipped %s",
        tostring(MF and MF.stats.attack), tostring(MF and MF.stats.damage), tostring(MF and MF.stats.missing), tostring(MF and MF.stats.live),
        tostring(W3 and W3.stats.started), tostring(W3 and W3.stats.missing), tostring(sn and sn.stats.steps), tostring(sn and sn.stats.gaveUp),
        tostring(p.stats.clipped or 0))
    end)
  end
  local okU, errU = pcall(p.update, p, dt)
  if not okU and not st.updErr then st.updErr = true; log("Colosseum update: %s", tostring(errU)) end
  if p.cur and p.cur.t == "msg" and p.cur.silent3 then p.cur = nil end
  -- the windows
  p.cmd, p.msg = nil, nil
  p.phase = "message"
  -- the host's first command menu ends XD's opening (src/xd/Xd40Go waits for its
  -- own "command" event, which never comes here: one side's HP box stayed off for
  -- the whole battle)  -- battleui1
  if p.xd and (battle.phase == "menu" or battle.phase == "moveSelect") then p.go22done, p.go22show = true, nil end
  if battle.phase == "menu" then
    p.phase = "command"
    local acts = battle:menuActions()
    local MAP = { fight = 1, item = 2, pkmn = 3, run = 4 }
    local chooser = battle.menuBattler and battle:menuBattler() or battle.player
    p.cmd = { stage = "cmd", fourth = S3.hostFourth(battle), sel = MAP[acts[battle.menuIndex or 1]] or 1,
      prompt = ("What will %s do?"):format(chooser and chooser.name or "") }
  elseif battle.phase == "moveSelect" then
    p.phase = "command"
    local chooser = battle.menuBattler and battle:menuBattler() or battle.player
    local moves = {}
    for i, mv in ipairs(chooser and chooser.curMoves or {}) do
      local def = st.hostData.moves and st.hostData.moves[mv.id]
      local max = def and def.pp and (def.pp + (mv.ppUps or 0) * math.floor(def.pp / 5)) or (mv.pp or 0)
      moves[i] = { id = mv.id, pp = mv.pp or 0, max = max }
    end
    p.cmd = { stage = "moves", sel = battle.moveIndex or 1, mon = { moves = moves } }
    p.hostMoves = st.hostData.moves
    if p.xd then -- battlestyle3: XD's windows read BattleApp's stage names; a move the disc shares is named by its number (its type icon)
      p.cmd.stage = "move"
      p.cmd.mon.name = chooser and chooser.name or ""
      p.xdNames = p.xdNames or {}
      for _, mv in ipairs(moves) do
        local n = S3.coloMove(st.hostData, mv.id)
        local def = st.hostData.moves and st.hostData.moves[mv.id]
        if n and ((def and tonumber(def.index)) or tonumber(mv.id)) == n then
          p.xdNames[n] = S3.hostMoveName(battle, mv.id)
          mv.id = n
        end
      end
    end
  elseif battle.current and battle.current.text then
    -- the host's line, typed as far as the host has typed it
    local text = tostring(battle.current.text):gsub("\v", "\n"):gsub("\f", "\n")
    local typed = (battle.charIndex or 0)
    local out, n = {}, 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
      if n >= typed then break end
      local take = math.min(#line, typed - n)
      -- never half a letter: the host counts its own glyphs, and a name's
      -- accented letter cut in two raised in XD's text (its windows vanished)
      while take > 0 and take < #line and (line:byte(take + 1) or 0) >= 0x80 and line:byte(take + 1) < 0xC0 do take = take - 1 end
      out[#out + 1] = line:sub(1, take)
      n = n + take
    end
    p.msg = { text = table.concat(out, "\n"), full = true, t = 0 }
  end
  pcall(require("src.colosseum.models.StageAnim").update, p, dt)
  local L = { view = { x = 0, y = 0, w = W, h = H } }
  local okD, err = pcall(p.draw3d, p, L)
  if not okD then
    st.draw3dErrors = (st.draw3dErrors or 0) + 1
    if st.draw3dErrors == 1 then log("3D draw failed: %s", tostring(err)) end
  end
  -- A WHOLE SCREEN OVER THE BATTLE (the host's party list, its bag) that leaves
  -- room beside itself on a wide window: the scene goes on there, without the
  -- HP boxes cut in half by the screen's edge.  -- battleui1
  if S3.covered(battle) then return end
  -- XD: its own HP boxes, ball rows, line bubble and command / move windows (XdBattleHud)  -- battlestyle3
  if p.xd then
    if battle.phase == "menu" and p.cmd then
      local chooser = battle.menuBattler and battle:menuBattler() or battle.player
      p.cmd.mon = { name = chooser and chooser.name or "", moves = {} }
    end
    for k = 1, 2 do
      local party = {}
      local src = k == 1 and (battle.playerParty or (st.realGame or battle.game or {}).save and (st.realGame or battle.game).save.party) or battle.enemyParty
      for i, mon in ipairs(type(src) == "table" and src or {}) do party[i] = { hp = tonumber(type(mon) == "table" and (mon.hp or (mon.mon and mon.mon.hp))) or 0 } end
      if #party == 0 then party = p.b.sides[k].active end
      p.b.sides[k].party = party
    end
    -- the command window's 4th entry is the HOST's (its RUN), as every donor shows it
    local X21 = package.loaded["src.xd.Xd21Battle"] or select(2, pcall(require, "src.xd.Xd21Battle"))
    local oLabels = type(X21) == "table" and X21.labels
    if oLabels then
      X21.labels = function(...)
        local out = oLabels(...)
        if type(out) == "table" then out[4] = S3.hostFourth(battle) end
        return out
      end
    end
    local okH, errH = pcall(require("src.xd.XdBattleHud").draw, p, L)
    if oLabels then X21.labels = oLabels end
    if not okH and not st.hudErr then st.hudErr = true; log("XD windows: %s", tostring(errH)) end
    return
  end
  local GameWindows = require("src.colosseum.field.GameWindows")
  local GameUi = require("src.colosseum.field.GameUi")
  local Wn, ui = GameWindows.get(p.f), GameUi.get(p.f)
  if Wn and ui then
    ui:begin(L)
    -- the HP boxes keep their distance to the screen's edges on a wide window,
    -- as in Colosseum's own battles (render/gfx/GfxHud10 reads the view there)
    local okW, Hud10 = pcall(require, "src.colosseum.render.gfx.GfxHud10")
    if okW then Hud10._view = L.view end
    pcall(p.hpBoxes, p, Wn, ui)
    if p.phase == "command" then
      local okC, errC = pcall(S3.commandWindows, p, Wn, ui, L)
      if not okC and not st.cmdErr then st.cmdErr = true; log("command window: %s", tostring(errC)) end
    else
      pcall(p.messageBox, p, Wn, ui)
    end
    ui:finish()
  end
end

-- the command / move windows (BattleApp's round-18 version: all four entries live)
function S3.commandWindows(p, Wn, ui, L)
  local BA = require("src.colosseum.battle.BattleApp")
  local P = require("src.colosseum.field.FieldPdaScreen")
  local c = p.cmd
  local WHITE, SHADOW = { 1, 1, 1, 1 }, { 0, 0, 0, 0.6 }
  if c.stage == "cmd" then
    local id = BA.WIN.CMD
    Wn:drawWindow(ui, id, P.windowOpts(Wn, ui, id, { label = function(el, k)
      local e = el.e
      -- (the fourth entry is the HOST's RUN, not Colosseum's CALL)
      if e.m and e.m > 0 then return k == 4 and c.fourth or clean(p.d.common[e.m] or ""), k == c.sel and GOLD or WHITE, 1 end
      return nil
    end }))
    local pe = Wn.doc.elements[BA.CMD_EL.prompt]
    if pe then ui:text(1, c.prompt or "", pe.x, pe.y - 8, { color = WHITE, shadow = SHADOW, scale = 0.9 }) end
  else
    local id = BA.WIN.MOVES
    Wn:drawWindow(ui, id, P.windowOpts(Wn, ui, id, { label = function(el, k, x, y)
      for i, n in ipairs(BA.MOVE_EL.names) do
        if el.i == n then
          local s = c.mon.moves[i]
          local col = (i == c.sel) and GOLD or ((s and s.pp > 0) and WHITE or { 0.55, 0.55, 0.55, 1 })
          local nm = s and S3.hostMoveNameOf(p, s.id) or "-"
          -- the name fitted to its own entry: the disc's names are at most 12
          -- letters in this window; a wider host name is set smaller instead of
          -- running into the next entry
          local w = math.abs(el.e.w or 120)
          local tw = ui:textWidth(1, nm) or w
          local sc = tw > w - 4 and math.max(0.6, (w - 4) / tw) or 1
          local th = ui:lineHeight(1)
          ui:text(1, nm, x, y + math.floor(((el.e.h or th) - th * sc) / 2), { color = col, shadow = SHADOW, scale = sc, align = "center", w = w })
          return nil
        end
      end
      return nil
    end }))
    local cur = c.mon.moves[c.sel]
    local pe = Wn.doc.elements[BA.MOVE_EL.pp]
    if cur and pe then
      ui:text(1, ("%d/%d"):format(cur.pp, cur.max), pe.x, pe.y - 2, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "center", w = pe.w })
    end
    local te = Wn.doc.elements[BA.MOVE_EL.type]
    if cur and te then
      local BS = require("src.battle.BattleStyle")
      local hostMoves = p.hostMoves
      local def = hostMoves and hostMoves[cur.id]
      local tn = def and BS.canonType(def.type)
      if tn then ui:text(1, tn, te.x, te.y + 4, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "center", w = te.w }) end
    end
  end
end

function S3.hostMoveNameOf(p, id) return p.ctx.moveName(id) end

-- the host's fourth command word (RUN), for XD's window  -- battlestyle3
function S3.hostFourth(battle)
  local ok, s = pcall(function() return require("src.core.Strings").lookup("RUN") end)
  s = ok and type(s) == "string" and s ~= "" and s or "RUN"
  return s:upper()
end

return S3
