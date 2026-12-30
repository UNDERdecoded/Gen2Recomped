-- e3ds25: Emerald 3DS's IDLE TAUNTS and SLOW FAINT (3ds_port/src/3ds_battle_taunt.c,
-- 3410f93; OPTIONS rows battle_taunt 0-3 default FOE, battle_slow_faint 0/1
-- default on; patches/pokeemerald/0106-slow-faint.patch).  Cosmetic only: its
-- own random sequence, never the battle's.
--
--   * IDLE TAUNTS: every 2.5 to 3.5 s of real time at an untouched action menu
--     (not the Safari Zone's) one Pokemon moves: half the time its picture
--     alone (the species' own two-frame animation, the foe's front picture
--     only), a quarter of the time that and its entrance movement, a quarter
--     a taunt: its cry and full entrance, and with BOTH the other side's
--     answer 0.9-1.5 s later.  Who taunts first leans to the side that is
--     ahead (HP, level, typing, status).  The player's back picture plays its
--     species' back animation (e3ds27: lib/BackAnim.lua over the imported
--     sSpeciesToBackAnimSet; on an older cache a player-side MOVE passes and
--     a player-side TAUNT is its cry alone).  Taunt cries pan left for the
--     player, right for the foe (e3ds27, E3DS_CRYPAN27=0 centres them).
--   * SLOW FAINT: while a fainting foe's cry plays, before it slides down, its
--     front picture plays its species' frames three times slower (at most 84
--     frames, cut by the slide).  The engine starts the cry and the slide
--     together; Emerald's script is playfaintcry, pause, dofaintanimation, so
--     with SLOW FAINT on (and a picture that has frames) the cry comes first
--     and the slide waits FAINT_PAUSE frames, as the cartridge's pause.
-- A/B: E3DS_TAUNT25=off|foe|yours|both and E3DS_SLOWFAINT25=0|1 pin the rows;
-- E3DS_BT25=0 drops all of it.
local V = ...

local BattleTaunt = {}
local floor, min, max = math.floor, math.min, math.max

BattleTaunt.KEY_TAUNT, BattleTaunt.DEFAULT_TAUNT = "battletaunt", "foe"   -- battle_taunt TAUNT_FOE
BattleTaunt.KEY_FAINT, BattleTaunt.DEFAULT_FAINT = "slowfaint", "on"      -- battle_slow_faint 1
BattleTaunt.MODES = { off = 0, foe = 1, yours = 2, both = 3 }

local IDLE_MIN_MS, IDLE_SPREAD_MS = 2500, 1001
local FAINT_SLOW, FAINT_MAX_FRAMES, FAINT_STEPS = 3, 84, 12
BattleTaunt.FAINT_PAUSE = 64                              -- pause B_WAIT_TIME_LONG

local okBit, bit = pcall(require, "bit")
if not okBit then bit = nil end

local function option(key, default)
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(key)
  return value or default
end

function BattleTaunt.enabled() return os.getenv("E3DS_BT25") ~= "0" end

function BattleTaunt.mode()
  local env = os.getenv("E3DS_TAUNT25")
  local v = env or option(BattleTaunt.KEY_TAUNT, BattleTaunt.DEFAULT_TAUNT)
  return BattleTaunt.MODES[v] or BattleTaunt.MODES[BattleTaunt.DEFAULT_TAUNT]
end

function BattleTaunt.slowFaintOn()
  local env = os.getenv("E3DS_SLOWFAINT25")
  if env then return env ~= "0" end
  return option(BattleTaunt.KEY_FAINT, BattleTaunt.DEFAULT_FAINT) ~= "off"
end

-- xorshift32 stirred with the frame count (Next)
local seed = 0x3d5
function BattleTaunt.next(frame)
  if not bit then return math.random(0, 0x7fffffff) end
  seed = bit.bxor(seed, floor(frame or 0) % 0x100000000)
  if seed == 0 then seed = 0x3d5 end
  seed = bit.bxor(seed, bit.lshift(seed, 13))
  seed = bit.bxor(seed, bit.rshift(seed, 17))
  seed = bit.bxor(seed, bit.lshift(seed, 5))
  local u = seed % 0x100000000
  if u < 0 then u = u + 0x100000000 end
  return u
end

local function nowMs()
  return floor(((love and love.timer and love.timer.getTime()) or os.clock()) * 1000)
end

local function isEmeraldBattle(battle)
  if not (battle and battle.gen3Layout) then return false end
  local okL, gen3 = pcall(battle.gen3Layout, battle)
  if not (okL and gen3) then return false end
  local okV, GameVersion = pcall(require, "src.core.GameVersion")
  return okV and GameVersion.get and GameVersion.get() == "emerald" or false
end
BattleTaunt.isEmeraldBattle = isEmeraldBattle

local function picAnimClass()
  local ok, PicAnim = pcall(require, "src.pokemon.PicAnim")
  return ok and PicAnim or nil
end

-- the species' own two-frame front animation (HasFrame): a Gen 3 PicAnim,
-- foe side, whose play script shows a second picture
local function hasFrame(b)
  if not b or b.isPlayer then return false end
  local a = b.picAnim
  local PicAnim = picAnimClass()
  if not (a and PicAnim and getmetatable(a) == PicAnim and type(a.anim) == "table") then return false end
  if a.anim.liveMultiCell then return false end
  for _, s in ipairs(type(a.anim.play) == "table" and a.anim.play or {}) do
    if (s.frame or 0) > 0 then return true end
  end
  return false
end
BattleTaunt.hasFrame = hasFrame

-- transformed: TRANSFORM swaps `sprite` with the species kept; the picture
-- first seen for this Pokemon is its own
local seen = setmetatable({}, { __mode = "k" })
local function transformed(b)
  local s = seen[b]
  if not s or s.mon ~= b.mon then
    seen[b] = { mon = b.mon, sprite = b.sprite }
    return false
  end
  return s.sprite ~= b.sprite
end

-- CanTaunt: standing there as itself, doing nothing
local function canAct(battle, b)
  if not (b and b.mon) or b.fainted or (b.mon.hp or 0) <= 0 then return false end
  if b.invulnerable or b.substituteHP then return false end
  if transformed(b) then return false end
  if battle.fxFaintActive and battle:fxFaintActive(b) then return false end
  local pf = battle.picFx and battle.picFx[b]
  if pf and pf.hidden then return false end
  return true
end
BattleTaunt.canAct = canAct

local function battlers(battle)
  local out = {}
  if battle.activeBattlers then
    for _, b in battle:activeBattlers() do out[#out + 1] = b end
  end
  return out
end

-- one eligible battler of a side (PickIdle), from a random place
local function pickIdle(battle, playerSide, frame)
  local list = {}
  for _, b in ipairs(battlers(battle)) do
    if (b.isPlayer and true or false) == playerSide then list[#list + 1] = b end
  end
  if #list == 0 then return nil end
  local first = BattleTaunt.next(frame) % #list
  for i = 0, #list - 1 do
    local b = list[(first + i) % #list + 1]
    if canAct(battle, b) then return b end
  end
  return nil
end

-- a's best type against d, x10 (BestEffect)
local function bestEffect(a, d)
  local okT, TypeChart = pcall(require, "src.battle.TypeChart")
  local defTypes = d.curTypes or {}
  local best = 10
  local any = false
  for _, t in ipairs(a.curTypes or {}) do
    local ok, e = false, nil
    if okT and TypeChart.effectiveness then ok, e = pcall(TypeChart.effectiveness, t, defTypes) end
    e = ok and tonumber(e) or 10
    if not any or e > best then best, any = e, true end
  end
  return best
end

local function clamp(v, lo, hi) return v < lo and lo or (v > hi and hi or v) end

-- how far a is ahead of d, points on a coin toss's 50 (Ahead, -35..35)
function BattleTaunt.ahead(a, d)
  local function pct(b)
    local m = b.mon
    local maxHP = m.stats and m.stats.hp or m.maxHP or 0
    return maxHP > 0 and floor((m.hp or 0) * 100 / maxHP) or 0
  end
  local function status(b) local s = b.mon.status return s ~= nil and s ~= "" and s ~= false and s ~= 0 end
  local score = floor((pct(a) - pct(d)) / 4)
    + clamp(((a.mon.level or 0) - (d.mon.level or 0)) * 2, -15, 15)
    + clamp(bestEffect(a, d) - bestEffect(d, a), -15, 15)
    + (status(d) and 8 or 0) - (status(a) and 8 or 0)
  return clamp(score, -35, 35)
end

local cry
local function cryPlaying()
  if not cry then return false end
  local ok, playing = pcall(cry.isPlaying, cry)
  return ok and playing or false
end

-- e3ds27: TAUNT CRY PAN.  The cartridge pans the player's taunt cry left
-- (PlayCry_Normal(species, -25)) and the foe's right (pan mode 1 = +25), as
-- the track panpot C_V +/- 25.  The engine's Gen 3 cries are stereo m4a
-- renders (M4ASynth.renderCry), which a LOVE Source cannot pan, so the
-- render is copied once per species and side with the engine's own m4a pan
-- law (M4ASynth: left *= 1 - max(0, p), right *= 1 + min(0, p), p = pan / 64)
-- and kept; its volume is the engine's cry volume, read off an isolated play
-- of the ordinary cry that is stopped the same frame.  Not a Gen 3 m4a cry,
-- or E3DS_CRYPAN27=0: the ordinary centred cry.
BattleTaunt.PAN_PLAYER, BattleTaunt.PAN_FOE = -25, 25
local panned = {}
function BattleTaunt.panGains(pan)
  local p = (pan or 0) / 64
  return 1 - max(0, p), 1 + min(0, p)
end
local function pannedCry(data, species, pan)
  if os.getenv("E3DS_CRYPAN27") == "0" or not pan or pan == 0 then return nil end
  local def = data and data.audio and data.audio.cries and data.audio.cries[species]
  if not (type(def) == "table" and def.m4a and love and love.sound and love.audio) then return nil end
  local key = tostring(species) .. "|" .. pan
  local src = panned[key]
  if src == nil then
    local ok, made = pcall(function()
      local sd = require("src.core.M4ASynth").renderCry(data, def.m4a)
      if not sd or sd:getChannelCount() ~= 2 then return false end
      local gl, gr = BattleTaunt.panGains(pan)
      for i = 0, sd:getSampleCount() - 1 do
        sd:setSample(i, 1, sd:getSample(i, 1) * gl)
        sd:setSample(i, 2, sd:getSample(i, 2) * gr)
      end
      return love.audio.newSource(sd, "static")
    end)
    src = ok and made or false
    panned[key] = src
  end
  return src or nil
end

local function playCry(battle, b, pan)
  local data, species = battle.data, b.mon.species
  local mine = pannedCry(data, species, pan)
  if mine then
    local ok = pcall(function()
      local Sound = require("src.core.Sound")
      local ref = Sound.playCry(data, species, { isolated = true })
      if not ref then error("no cry") end
      local vol = ref:getVolume()
      ref:stop()
      mine:stop()
      mine:setVolume(vol)
      mine:play()
      require("src.core.Music").duckForCry(data, mine)
    end)
    if ok then cry = mine return end
  end
  local ok, src = pcall(function() return require("src.core.Sound").playCry(data, species) end)
  if ok and src then cry = src end
end

-- e3ds27: the player's back animation player (lib/BackAnim.lua), kept on the
-- battler as its monAnim (BattleState draws and ticks it like the foe's
-- front one), rebuilt when another Pokemon stands there; nil when the cache
-- has no back sets, E3DS_BACKANIM27=0, or something else owns monAnim
function BattleTaunt.backAnimOf(battle, b)
  if os.getenv("E3DS_BACKANIM27") == "0" or not (b and b.isPlayer and b.mon) then return nil end
  local okB, BackAnim = pcall(V.require, "BackAnim")
  if not okB or not BackAnim then return nil end
  -- g3send1: the core's own rule (src/pokemon/Gen3BackAnim.lua forBattler),
  -- the same player the send-out started, so a taunt never builds a second one
  return BackAnim.forBattler(battle.data, b)   -- g3send1
end

-- the front picture's frames from the start (StartSpriteAnim 1)
local function startFrames(b)
  local a = b.picAnim
  a.paused = false
  a:restart("play")
end

-- the entrance movement, no delay (DoMonFrontSpriteAnimation)
local function startMove(b)
  local m = b.monAnim
  if not (m and m.restart) then return end
  m:restart()
  m.clock = (m.rec and m.rec.delay) or 0
end

BattleTaunt.log = {}
local function note(kind, b)
  local log = BattleTaunt.log
  log[#log + 1] = { kind = kind, player = b.isPlayer and true or false, at = nowMs() }
  if #log > 64 then table.remove(log, 1) end
  if os.getenv("E3DS_TIMING") then V.log("[e3ds25] taunt: %s %s", kind, b.isPlayer and "player" or "foe") end
end

local function act(battle, b, kind)
  note(kind, b)
  if kind == "frame" then
    if hasFrame(b) then startFrames(b) end
    return
  end
  if b.isPlayer then
    -- BattleAnimateBackSprite (e3ds27: lib/BackAnim.lua over the imported
    -- sets; an older cache without them: the cry alone); PlayCry_Normal(-25)
    local ba = BattleTaunt.backAnimOf(battle, b)
    if ba then ba:restart() end
    if kind == "taunt" then playCry(battle, b, BattleTaunt.PAN_PLAYER) end
    return
  end
  -- DoMonFrontSpriteAnimation(sprite, species, !cry, 1): pan mode 1 = +25
  if kind == "taunt" then playCry(battle, b, BattleTaunt.PAN_FOE) end
  if hasFrame(b) then startFrames(b) end
  startMove(b)
end

-- CtrBattleTaunt_Waiting: once a frame while the action menu is up
local states = setmetatable({}, { __mode = "k" })
function BattleTaunt.waiting(battle)
  if not BattleTaunt.enabled() or not isEmeraldBattle(battle) then return end
  local st = states[battle]
  if not st then st = { last = -10, previous = -1 } states[battle] = st end
  local frame = battle.frame or 0
  local now = nowMs()
  local idle = battle.phase == "menu" and not battle.safari and not (battle.queue or {})[1]
  if not idle then return end
  local mode = BattleTaunt.mode()
  local input = battle.game and battle.game.input
  local touched = false
  if input then
    for _, v in pairs(input.state or {}) do if v then touched = true break end end
    if not touched then for _, v in pairs(input.pressed or {}) do if v then touched = true break end end end
  end
  local reset = st.previous ~= mode or frame - st.last > 1 or touched
  st.previous, st.last = mode, frame
  if reset or mode < 1 or mode > 3 or (battle.animationsOn and not battle:animationsOn()) then
    st.reply, st.due = nil, nil
    return
  end
  if not st.due then st.due = now + IDLE_MIN_MS + BattleTaunt.next(frame) % IDLE_SPREAD_MS end
  if now < (st.reply and st.answer or st.due) then return end
  if st.reply then
    -- a long cry may delay the answer briefly; never another answer queued
    local b = st.reply
    if now <= st.expires and cryPlaying() then return end
    st.reply = nil
    if now <= st.expires and b.mon and b.mon.species == st.species and canAct(battle, b) then act(battle, b, "taunt") end
    return
  end
  st.due = now + IDLE_MIN_MS + BattleTaunt.next(frame) % IDLE_SPREAD_MS
  if cryPlaying() then return end
  local roll = BattleTaunt.next(frame) % 4
  local kind = roll < 2 and "frame" or (roll == 2 and "move" or "taunt")
  local playerSide
  if mode ~= 3 then
    playerSide = mode == 2
  elseif kind ~= "taunt" then
    playerSide = BattleTaunt.next(frame) % 2 == 1
  else
    local mine, theirs = pickIdle(battle, true, frame), pickIdle(battle, false, frame)
    if not (mine and theirs) then return end
    playerSide = (BattleTaunt.next(frame) % 100) < 50 + BattleTaunt.ahead(mine, theirs)
  end
  local lead = pickIdle(battle, playerSide, frame)
  -- the back picture has no second frame: with BOTH the foe takes the turn
  if kind == "frame" and mode == 3 and (not lead or not hasFrame(lead)) then lead = pickIdle(battle, false, frame) end
  if not lead or (kind == "frame" and not hasFrame(lead)) then return end
  -- a player-side MOVE has no back animation to play (header): it passes
  -- e3ds27: unless the cache carries the back animation sets (BackAnim)
  if kind == "move" and lead.isPlayer and not BattleTaunt.backAnimOf(battle, lead) then return end
  if kind == "taunt" and mode == 3 then
    local reply = pickIdle(battle, not playerSide, frame)
    if reply then
      st.reply, st.species = reply, reply.mon.species
      st.answer = now + 900 + BattleTaunt.next(frame) % 601
      st.expires = now + 2500
    end
  end
  act(battle, lead, kind)
end

-- ── SLOW FAINT ────────────────────────────────────────────────────────────
-- the species' play script as slowed steps (CtrBattleTaunt_FaintCry), or nil
function BattleTaunt.slowSteps(play)
  if type(play) ~= "table" then return nil end
  local steps, at, started = {}, 0, false
  for _, s in ipairs(play) do
    if #steps >= FAINT_STEPS - 1 or at >= FAINT_MAX_FRAMES then break end
    local f = s.frame or 0
    if started or f ~= 0 then
      started = true
      local d = max(1, floor(s.dur or 1)) * FAINT_SLOW
      steps[#steps + 1] = { frame = f > 1 and 0 or f, dur = d }
      at = at + d
    end
  end
  if #steps == 0 then return nil end
  steps[#steps + 1] = { frame = 0, dur = 1 }     -- the end, on the first frame
  return steps, at
end

local function slowWanted(battle, b)
  return BattleTaunt.enabled() and BattleTaunt.slowFaintOn() and isEmeraldBattle(battle)
    and not b.isPlayer and hasFrame(b) and not b.substituteHP and not transformed(b)
end
BattleTaunt.slowWanted = slowWanted

function BattleTaunt.startSlow(battle, b)
  if not (hasFrame(b) and not b.substituteHP) then return false end
  local steps, frames = BattleTaunt.slowSteps(b.picAnim.anim.play)
  if not steps then return false end
  local a = b.picAnim
  a.paused, a.which, a.steps, a.index, a.left, a.clock = false, "slowfaint25", steps, 1, steps[1].dur, 0
  b.e3dsSlow25 = frames
  if os.getenv("E3DS_TIMING") then V.log("[e3ds25] slow faint: %d pictures over %d frames", #steps, frames) end
  return true
end

-- the slide begins: the picture back to its first frame (FaintEnd cut)
function BattleTaunt.endSlow(b)
  local a = b and b.picAnim
  if a and a.which == "slowfaint25" then a.steps, a.index, a.left, a.which = nil, 1, 0, "play" end
end

-- onFaint queued [fn: cry + slide][wait]: make it [fn: cry + slow frames]
-- [wait FAINT_PAUSE][fn: slide, its cry already played][wait]
local function reshape(battle, b, before)
  local q = battle.queue
  local at
  for i = 1, #q - 1 do
    local e, w = q[i], q[i + 1]
    if not before[e] and not before[w] and e.fn and w.wait and not e.e3ds25 then
      if not at then at = i end
      e.e3ds25 = b
    end
  end
  if not at or not slowWanted(battle, b) then return false end
  local orig = q[at].fn
  local species = b.mon.species
  q[at] = { e3ds25 = b, fn = function()
    playCry(battle, b)
    BattleTaunt.startSlow(battle, b)
    BattleTaunt.faints = (BattleTaunt.faints or 0) + 1
  end }
  table.insert(q, at + 1, { wait = BattleTaunt.FAINT_PAUSE })
  table.insert(q, at + 2, { e3ds25 = b, fn = function()
    BattleTaunt.endSlow(b)
    local Sound = require("src.core.Sound")
    local real = Sound.playCry
    Sound.playCry = function(data, sp, ...)
      if sp == species then Sound.playCry = real return nil end
      return real(data, sp, ...)
    end
    local ok, err = pcall(orig)
    Sound.playCry = real
    if not ok then error(err, 0) end
  end })
  if (battle.nextInsert or 0) >= at then battle.nextInsert = battle.nextInsert + 1 end
  return true
end

-- ── the seams (Battle.install) ───────────────────────────────────────────
function BattleTaunt.install(BattleState)
  if rawget(BattleState, "__e3ds25Taunt") then return end
  local innerUpdate = BattleState.update
  BattleState.update = function(self, ...)
    local r1, r2, r3 = innerUpdate(self, ...)
    local ok, err = pcall(BattleTaunt.waiting, self)
    if not ok and not BattleTaunt.warned then BattleTaunt.warned = true V.log("taunt failed: %s", tostring(err)) end
    return r1, r2, r3
  end
  local innerFaint = BattleState.onFaint
  BattleState.onFaint = function(self, battler, ...)
    if not (battler and not battler.faintQueued and type(self.queue) == "table" and isEmeraldBattle(self)) then
      return innerFaint(self, battler, ...)
    end
    local before = {}
    for _, e in ipairs(self.queue) do before[e] = true end
    local r1, r2, r3 = innerFaint(self, battler, ...)
    local ok, err = pcall(reshape, self, battler, before)
    if not ok then V.log("slow faint failed: %s", tostring(err)) end
    return r1, r2, r3
  end
  BattleState.__e3ds25Taunt = true
end

return BattleTaunt
