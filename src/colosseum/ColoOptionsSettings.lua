-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM'S OTHER OPTIONS (graphics round 2): the SOUND, TEXT &
-- GAMEPLAY and CONTROLS pages of the in-game OPTIONS hub (src/ui/colosseum/
-- ColoOptions). The GRAPHICS page is GfxSettings.
--
-- Saved per user beside colosseum_gfx.lua: colosseum_options.lua (a plain
-- table, read back as data). The game's own options screen (title menu,
-- start.dol) offers SOUND STEREO / MONO and VIBRATION ON / OFF (its message
-- ids 6400 / 6401 and 1625): those two rows use the game's own words when the
-- cache has them (labelFromGame), the others are the port's.
--
-- What each row reaches at run time (apply()):
--   musicVol    ColosseumMusic.MASTER (x its default 0.75): the playing song
--               at once
--   sfxVol      ColosseumAudio.VOLUME (x its default 0.8): the next sound
--   cryVol      the cry bus (round 3, ColoAudioMix): a sound id that is a
--               species' cry plays at this volume instead of SOUND EFFECTS
--   soundMode   STEREO / MONO (round 3, ColoAudioMix): MONO folds the music's
--               stereo chunks to (L + R) / 2; the effects are mono already
--   textSpeed   FieldEvents.CPS (field messages) and BattleApp.TYPE_SPEED
--               (battle messages), at once
--   moveFx      battle move effects (Wzx33's sequences) on / off, next move
--   vibration   the pad's rumble (round 3, ColoRumble): the game's own rumble
--               calls (options screen, native 163, the mail notice)
--   camSpeed / camInvertX / camInvertY  the walking camera's turn speed and
--               directions (keys, stick, drag), at once
--
-- No love.graphics here (tests run it under plain Lua).

local S = {}
S.PATH = "colosseum_options.lua"
S.VERSION = 1

local ON_OFF = { [false] = "OFF", [true] = "ON" }

S.SCHEMA = {
  { section = "SOUND", id = "musicVol", label = "MUSIC VOLUME", values = { 0, 0.25, 0.5, 0.75, 1.0 }, works = true },
  { section = "SOUND", id = "sfxVol", label = "SOUND EFFECTS", values = { 0, 0.25, 0.5, 0.75, 1.0 }, works = true },
  { section = "SOUND", id = "cryVol", label = "POKEMON CRIES", values = { 0, 0.25, 0.5, 0.75, 1.0 }, works = true,
    note = "The POKeMON's cries on their own volume (the sound ids the species table names as cries)." },
  { section = "SOUND", id = "ambVol", label = "AMBIENCE", values = { 0, 0.25, 0.5, 0.75, 1.0 }, works = true, -- audio1
    note = "The looping background sounds (fountains, wind, machines, lava, crowds). 100% = the game's own mix." }, -- audio1
  { section = "SOUND", id = "soundMode", label = "SOUND", values = { "stereo", "mono" },
    labels = { stereo = "STEREO", mono = "MONO" }, gameText = { stereo = 6400, mono = 6401 },
    works = true, note = "The game's own option. MONO folds the music to one channel (the effects are mono already)." },
  { section = "TEXT & GAMEPLAY", id = "textSpeed", label = "TEXT SPEED", values = { 30, 60, 120, 1000 },
    labels = { [30] = "SLOW", [60] = "MID", [120] = "FAST", [1000] = "INSTANT" }, works = true,
    note = "Field and battle messages." },
  { section = "TEXT & GAMEPLAY", id = "moveFx", label = "BATTLE ANIMATIONS", values = { false, true }, labels = ON_OFF,
    works = true, note = "OFF skips the moves' effects (the POKeMON still play their motions)." },
  { section = "CONTROLS", id = "vibration", label = "VIBRATION", values = { false, true }, labels = ON_OFF,
    gameText = { [false] = 6403, [true] = 6402 }, gameLabel = 1625,
    works = true, note = "The game's own option: the pad rumbles where the game rumbles (pads that support it)." },
  { section = "CONTROLS", id = "camSpeed", label = "CAMERA SPEED", values = { 0.5, 0.75, 1.0, 1.25, 1.5, 2.0 }, works = true },
  { section = "CONTROLS", id = "camInvertX", label = "CAMERA LEFT / RIGHT", values = { false, true },
    labels = { [false] = "NORMAL", [true] = "INVERTED" }, works = true },
  { section = "CONTROLS", id = "camInvertY", label = "CAMERA UP / DOWN", values = { false, true },
    labels = { [false] = "NORMAL", [true] = "INVERTED" }, works = true },
  { section = "CONTROLS", id = "camWalls", label = "CAMERA WALLS", values = { "off", "side", "on" }, labels = { off = "OFF", side = "SIDE WALLS ONLY", on = "ON" }, works = true, note = "OFF: the game's own camera (it never moves in for a wall). SIDE WALLS ONLY: the room's near wall is ignored, walls to the sides still pull the camera in. ON: every wall between the camera and Wes pulls it in." }, -- front: field/CamWalls
}
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "questMarkers", label = "QUEST MARKERS", values = { false, true }, labels = ON_OFF, works = true, note = "HEART OF ORRE: a yellow \"!\" bubble over people with something for you in a side quest; it turns green when you face them close enough to talk." } -- plusux1: plus/ux/QuestMarkers -- cprename1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "questBeacon", label = "QUEST WAYPOINT", values = { false, true }, labels = ON_OFF, works = true, note = "HEART OF ORRE: the TRACKED quest (JOURNAL, A) shows where to go next in the field - on the person, or on the door / exit that leads there - seen through walls from any distance, with an arrow at the screen's edge when it is off screen." } -- qmark1: plus/ux/QuestBeacon
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "objectIcons", label = "OBJECT ICONS", values = { false, true }, labels = ON_OFF, works = true, note = "HEART OF ORRE: small icons over levers, valves, HM obstacles, puzzle sites and item boxes, seen from afar (what each one needs). The \"!\" / A prompt over Wes stays on." } -- plusux2: plus/ux/ObjectPrompts -- cprename1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "followers", label = "WALKING POKEMON", values = { "auto", "on", "off" }, labels = { auto = "AUTO", on = "ON", off = "OFF" }, works = true, note = "Your lead POKeMON walks behind Wes (and other players see it online). AUTO: on in HEART OF ORRE, off in the original game." } -- follow1: follow/Follow -- cprename1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "autosave", label = "AUTOSAVE", values = { false, true }, labels = ON_OFF, works = true, note = "ON: the game also saves by itself (entering a room, after a battle, a purchase, a gift) once nothing is going on. OFF: only a PC's SAVE (and the game's own save points) saves - quitting keeps the last save. COLOSSEUM and HEART OF ORRE." } -- fixcore1: field/SaveRules43 + plus/PlusSaveRules ask it -- cprename1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "snagList", label = "SNAG LIST", values = { "shadow", "dex" }, labels = { shadow = "SHADOW ONLY", dex = "FULL POKeDEX" }, works = true, note = "The P*DA's SNAG LIST. SHADOW ONLY: the game's list of the SHADOW POKeMON met / snagged / purified. FULL POKeDEX: every POKeMON seen or caught in this save (for randomized runs). HEART OF ORRE always shows the full POKeDEX." } -- fixcore2: field/SnagList1 -- cprename1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "dayCycle", label = "DAY/NIGHT CYCLE", values = { "normal", "real" }, labels = { normal = "NORMAL", real = "REAL CLOCK" }, works = true, note = "HEART OF ORRE: NORMAL - a game day of 24 hours passes in 3 real hours (it keeps running a little while the game is closed). REAL CLOCK - day and night follow your device's clock." } -- daynight2: plus/daynight/DayClock -- cprename1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "xpRate", label = "EXP RATE", values = { "normal", "fast" }, labels = { normal = "NORMAL", fast = "FAST" }, works = true, note = "HEART OF ORRE: NORMAL keeps your team near the trainers' levels. FAST is the old, quicker levelling." } -- cpxp1: plus/XpRate1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "expShare", label = "EXP SHARE", values = { "holder", "team" }, labels = { holder = "HOLDER ONLY", team = "WHOLE TEAM" }, works = true, note = "HOLDER ONLY: the original rule - only the POKeMON holding an EXP. SHARE gets a part. WHOLE TEAM: as in the newer games - every POKeMON that fought gets the full EXP and the rest of the team gets half, no item needed. Co-op battles use the original rule." } -- expteam1: battle/ExpTeam1
S.SCHEMA[#S.SCHEMA + 1] = { section = "TEXT & GAMEPLAY", id = "gameSpeed", label = "GAME SPEED", values = { 1, 2, 3, 4, 10 }, labels = { [1] = "NORMAL", [2] = "2X", [3] = "3X", [4] = "4X", [10] = "10X" }, works = true, note = "Walking, text, battles and scenes run this many times faster; music and sounds keep their own speed. A slower device may not reach the higher ones. Always NORMAL while you play online." } -- speed1: ColoSpeed
pcall(function() require("src.achievements.GcHost").optionRows(S) end) -- ach3: ACHIEVEMENTS + ACHIEVEMENT LIST (rows with live / run: not kept in this document)
S.BY_ID = {}
for i, e in ipairs(S.SCHEMA) do e.order = i; S.BY_ID[e.id] = e end

S.DEFAULTS = { musicVol = 1.0, sfxVol = 1.0, cryVol = 1.0, soundMode = "stereo", textSpeed = 60, moveFx = true,
  vibration = true, camSpeed = 1.0, camInvertX = false, camInvertY = false }
S.DEFAULTS.camWalls = "off" -- front: CAMERA WALLS (field/CamWalls: the game's camera has no wall pull-in)
S.DEFAULTS.ambVol = 1.0 -- audio1: AMBIENCE (ColoAmbience)
S.DEFAULTS.questMarkers = true -- plusux1: QUEST MARKERS on by default (plus/ux/QuestMarkers)
S.DEFAULTS.questBeacon = true -- qmark1: QUEST WAYPOINT on by default (plus/ux/QuestBeacon)
S.DEFAULTS.objectIcons = true -- plusux2: OBJECT ICONS on by default (plus/ux/ObjectPrompts)
S.DEFAULTS.followers = "auto" -- follow1: WALKING POKEMON (follow/Follow): on in COLOSSEUM+, off in the original game
S.DEFAULTS.autosave = true -- fixcore1: AUTOSAVE on by default (as before)
S.DEFAULTS.snagList = "shadow" -- fixcore2: SNAG LIST shadow only (the game's)
S.DEFAULTS.dayCycle = "normal" -- daynight2: DAY/NIGHT CYCLE - NORMAL (a 24 h game day = 3 real hours) by default (plus/daynight/DayClock)
S.DEFAULTS.expShare = "holder" -- expteam1: EXP SHARE - the original rule by default (battle/ExpTeam1)
S.DEFAULTS.gameSpeed = 1 -- speed1: GAME SPEED (ColoSpeed)
S.DEFAULTS.xpRate = "normal" -- cpxp1: EXP RATE - NORMAL by default (plus/XpRate1)

local function valid(e, v)
  for _, x in ipairs(e.values) do if x == v then return true end end
  return false
end
S.valid = valid

function S.defaults()
  local d = { version = S.VERSION }
  for k, v in pairs(S.DEFAULTS) do d[k] = v end
  return d
end

function S.normalize(doc)
  local d = S.defaults()
  if type(doc) ~= "table" then return d end
  for k in pairs(S.DEFAULTS) do
    local e = S.BY_ID[k]
    if e and doc[k] ~= nil and valid(e, doc[k]) then d[k] = doc[k] end
  end
  return d
end

function S.get(doc, id)
  local live = S.BY_ID[id] and S.BY_ID[id].live -- ach3
  if live then return live() end -- ach3
  local v = doc and doc[id]
  if v == nil then v = S.DEFAULTS[id] end
  return v
end

function S.set(doc, id, v)
  local e = S.BY_ID[id]
  if not e or not valid(e, v) then return doc, false end
  doc[id] = v
  return doc, true
end

function S.step(doc, id, dir)
  local e = S.BY_ID[id]
  if not e then return doc end
  local cur = S.get(doc, id)
  local at = 1
  for i, x in ipairs(e.values) do if x == cur then at = i; break end end
  at = ((at - 1 + (dir or 1)) % #e.values) + 1
  return (S.set(doc, id, e.values[at]))
end

-- the game's own word for a value when the cache's text has it
S.gameWords = nil -- function(msgId) -> string or nil (set by the hub)
function S.label(id, v)
  local e = S.BY_ID[id]
  if e and e.gameText and e.gameText[v] and S.gameWords then
    local w = S.gameWords(e.gameText[v])
    if w and w ~= "" then return w end
  end
  if e and e.labels and e.labels[v] ~= nil then return e.labels[v] end
  if type(v) == "number" and id == "ambVol" then return ("%d%%"):format(math.floor(v * 100 + 0.5)) end -- audio1
  if type(v) == "number" and (id == "musicVol" or id == "sfxVol" or id == "cryVol" or id == "camSpeed") then
    return ("%d%%"):format(math.floor(v * 100 + 0.5))
  end
  return tostring(v):upper()
end
function S.rowLabel(e)
  if e.gameLabel and S.gameWords then
    local w = S.gameWords(e.gameLabel)
    if w and w ~= "" then return w end
  end
  return e.label
end

-- ---- serialising ----
function S.encode(doc)
  local keys = {}
  for k in pairs(doc) do keys[#keys + 1] = k end
  table.sort(keys)
  local out = { "return {" }
  for _, k in ipairs(keys) do
    local v = doc[k]
    if type(v) ~= "table" then out[#out + 1] = ("  %s = %s,"):format(k, type(v) == "string" and ("%q"):format(v) or tostring(v)) end
  end
  out[#out + 1] = "}"
  return table.concat(out, "\n") .. "\n"
end

function S.decode(text)
  if type(text) ~= "string" then return nil end
  local fn = (loadstring or load)(text, "=colosseum_options", "t", {})
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  return ok and type(t) == "table" and t or nil
end

-- ---- the live document ----
local current
function S.fs() return love and love.filesystem end
function S.load(force)
  if current and not force then return current end
  local doc
  local f = S.fs()
  if f and f.getInfo and f.getInfo(S.PATH) then
    local ok, text = pcall(f.read, S.PATH)
    if ok then doc = S.decode(text) end
  end
  current = S.normalize(doc)
  return current
end
function S.save()
  local f = S.fs()
  if not (f and f.write and current) then return false end
  return (pcall(f.write, S.PATH, S.encode(current)))
end
function S.doc() return S.load() end
function S._reset(doc) current = doc end

function S.stepAndSave(id, dir)
  if S.BY_ID[id] and S.BY_ID[id].run then return S.BY_ID[id].run(dir) end -- ach3
  S.step(S.load(), id, dir)
  S.save()
  S.apply(id)
end

-- ---- applying (guarded run-time calls; nothing here edits other modules' files) ----
S.base = {}
local function mod(name)
  local m = package.loaded[name]
  if m == nil then
    local ok, r = pcall(require, name)
    m = ok and r or nil
  end
  return type(m) == "table" and m or nil
end

function S.apply(id)
  local doc = S.load()
  local function want(k) return id == nil or id == k end
  if want("musicVol") then
    local M = mod("src.colosseum.ColosseumMusic")
    if M then
      S.base.music = S.base.music or M.MASTER or 0.75
      M.MASTER = S.base.music * S.get(doc, "musicVol")
    end
  end
  if want("sfxVol") then
    local A = mod("src.colosseum.ColosseumAudio")
    if A then
      S.base.sfx = S.base.sfx or A.VOLUME or 0.8
      A.VOLUME = S.base.sfx * S.get(doc, "sfxVol")
    end
  end
  if want("textSpeed") then
    local E = mod("src.colosseum.field.FieldEvents")
    if E then S.base.cps = S.base.cps or E.CPS or 60; E.CPS = S.base.cps * S.get(doc, "textSpeed") / 60 end
    local BA = mod("src.colosseum.battle.BattleApp")
    if BA then S.base.type = S.base.type or BA.TYPE_SPEED or 50; BA.TYPE_SPEED = S.base.type * S.get(doc, "textSpeed") / 60 end
  end
  if want("moveFx") then S.installMoveFx() end
  -- round 3: the cry bus + mono (ColoAudioMix) and the rumble (ColoRumble)
  pcall(function() require("src.colosseum.ColoAudioMix").install() end)
  pcall(function() local B = require("src.colosseum.ColoAmbience"); B.install(); B.refresh() end) -- audio1: the ambience bus (AMBIENCE at once)
  pcall(function() require("src.colosseum.ColoRumble").install() end)
  if id == "vibration" and S.get(doc, "vibration") then
    -- 0x80020618: switching VIBRATION on rumbles once (strength 255, 30 frames)
    pcall(function() local R = require("src.colosseum.ColoRumble"); R.play(R.OPTION_ON, 255) end)
  elseif id == "vibration" then
    pcall(function() require("src.colosseum.ColoRumble").stop() end)
  end
  if id == nil then S.installCamera() end
end

-- BATTLE ANIMATIONS OFF: Wzx33's event hook starts no sequence
function S.installMoveFx()
  local W = mod("src.colosseum.battle.Wzx33")
  if not W or W._coloOpt then return end
  W._coloOpt = true
  local o = W.onEvent
  W.onEvent = function(self, e, ...)
    if S.get(S.load(), "moveFx") == false and e and e.t == "motion" then return end
    return o(self, e, ...)
  end
end

-- CAMERA SPEED / INVERT: the walking camera's turn this frame (keys, stick)
-- and per drag, scaled / mirrored after the field's own code ran; script
-- cameras are never touched
function S.installCamera()
  local F = mod("src.colosseum.field.Field")
  if not F or F._coloOpt then return end
  F._coloOpt = true
  local function adjust(self, y0, p0)
    local cut = self.scripts and self.scripts.cut
    if cut and cut.cam then return end
    local doc = S.load()
    local sp = S.get(doc, "camSpeed") or 1
    local ix = S.get(doc, "camInvertX") and -1 or 1
    local iy = S.get(doc, "camInvertY") and -1 or 1
    if type(self.camYaw) == "number" and y0 then
      local d = self.camYaw - y0
      if math.abs(d) < 0.6 and d ~= 0 then self.camYaw = y0 + d * sp * ix end
    end
    if type(self.camPitch) == "number" and p0 then
      local d = self.camPitch - p0
      if math.abs(d) < 0.6 and d ~= 0 then self.camPitch = p0 + d * sp * iy end
    end
  end
  F.camAdjust = adjust -- coordfix camground: Field.update calls it on the player's input, before the room's own camera moves
  for _, name in ipairs({ "touchmoved", "mousemoved" }) do
    local o = F[name]
    if type(o) == "function" then
      F[name] = function(self, ...)
        local y0, p0 = self.camYaw, self.camPitch
        local r = o(self, ...)
        pcall(adjust, self, y0, p0)
        return r
      end
    end
  end
end

pcall(function() require("src.colosseum.runmodes.Shiny1").options(S) end) -- shiny: the SHINY ODDS row (src/colosseum/runmodes/Shiny1)
pcall(function() require("src.battle.BattleStyle2D").options(S) end) -- battlestyle2: the BATTLE UI row (src/battle/BattleStyle2D)

return S
