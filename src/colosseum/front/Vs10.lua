-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE MODE VS CARD (front round 10): the stadium card before every
-- Battle Mode / BATTLE NOW battle - window 0xBA of scene 0x397
-- (toolbattle_menu; SCENES row: init 0x80075A34, main 0x8007581C, exit
-- 0x800757F0). FORMATS "Front end round 10".
--
-- FROM THE GAME'S CODE (start.dol):
--   * scene 0x397's main runs 0x8005E750 first: window 0xDF, then window 0xBA
--     in mode 0 (the pre-battle card; 0x80061F6C(mode)); after the battle
--     0x80062948 / 0x80063060 run window 0xBA again in mode 1 (the results
--     card, 0x80061028(1)). Nothing else opens window 0xBA: story battles
--     (the Phenac / Pyrite colosseums too) never show it;
--   * the scene's 3D background is menu_bg01 under its camera cam_menu_bg01
--     (init 0x80075A34 -> 0x80176E0C(0x5E0, 0x10821800));
--   * the card's state machine (window 0xBA's frame callback 0x8005DFC8, time
--     step = the frame's seconds): 0 / 1 wait for the pictures' load, 2 the
--     slides (0x80060A28), 3 the hold (4.0 s), 10 wait while the card's song
--     plays (0x801666BC), 11 the close animation 0x1C6, 100 done. From state
--     3 on, A or B ends the card at once (0x8005E690 -> 0x80102ED4);
--   * the slides (0x80062334 sets them, 0x80060A28 runs them): per side six
--     boxes (start x +640 for side 0, -640 for side 1; delays 0.1 / 0.2 / 0.3
--     by column, mirrored for side 1), the trainer panel per side (+-640,
--     delay 0.7), the two colour bands (band 0 from -640, band 1 from +640,
--     no delay); each step = clamp(10 x (target - x) x dt, -20, 20), snapped
--     within one step or 1 px;
--   * every element by its callback 0x8005E7F0 (a switch on the element id):
--     the colosseum's name pictures (0x80060EF4: the colosseum index; Mt.
--     Battle mode shows its own; the Lv 100 Orre colosseum (5) shows Orre's),
--     the round line under it (0x80060434: messages 0x3F39 "Battle n" up to
--     round 5, 0x3F3A, 0x3F3B; Mt. Battle 0x3F3C; BATTLE NOW none), the bands,
--     the box layouts (0x80061D34: three boxes when a side has fewer than four
--     members, else six; four trainers (style 2) a row of six each), each box
--     = the POKeMON's face + the box picture (sprite rows 749 / 748 / 747
--     counting down 0.1 s each during the hold: the box opens) + the frame
--     (sprite row 64 at -8, -8) (0x8006106C); a box without a POKeMON stays
--     closed; the trainer pictures (0x80061454: chara_big files by the
--     trainer's battle model through toolbattle_menu's rows (0x8025D364): side
--     0 the right picture (default chara_bigr001), side 1 the left one), the
--     names (0x800615F4 / 0x800617E0: side 0 the team's name (message 0x30E2,
--     right-aligned in its box), side 1 the trainer class (0xCF) over the
--     trainer's name (0xCE));
--   * the card's song (0x80061F6C): Colosseum by the round (0x802ED958), Mt.
--     Battle by the round mod 10 (0x802ED978), else 0x3CD, played at once;
--   * the slot order by member count (0x8005FFE4) and the box-open sprites:
--     Front1Import v11's doc.vs10 (front/Vs10Import).
-- RECONSTRUCTED (the port's choices):
--   * the scene change around the card (the team page fades to black over
--     0.5 s, the card fades in over 0.5 s; the game's scene-change fade and
--     its loading time are not read) and the 20 s cap on the song wait;
--   * the player's side in the Colosseum modes uses trainer 1 (Wes) for the
--     picture lookup (the registered team's trainer word is not read);
--   * after the card the battle starts (the game's member pick pages 0xC4 /
--     0xC6 - "Please choose POKeMON" - are not ported yet); the card's
--     background stays as the frame the battle's transition starts from.
-- COLOFRONT10_OFF=1 (or Vs10.on = false): no card (the battle starts at once).

local V = {}

V.on = not (os.getenv and os.getenv("COLOFRONT10_OFF") == "1")
V.WIN = 0xBA
V.CAM = 0x1082        -- cam_menu_bg01 (file id; 0x80075A34)
V.SCENE = "menu_bg01"
V.SONG_OTHER = 0x3CD  -- 0x80061F6C: modes 2 / 3 (BATTLE NOW)
V.CLOSE_ANIM = 0x1C6  -- 0x8005DFC8 state 11
V.FRAME_SPRITE = 0x40 -- 0x8006106C: the box frame at (-8, -8)
V.DEFAULT_RIGHT = 0x0F99 -- 0x8025D364: chara_bigr001 when the row has no right picture
V.FADE = 0.5          -- RECONSTRUCTED
V.SONG_CAP = 20       -- RECONSTRUCTED: real seconds the card waits for its song at most (0x801666BC has no cap)
V.FPS = 60
V.MSG = { ROUND = 0x3F39, SEMI = 0x3F3A, FINAL = 0x3F3B, MT = 0x3F3C, NAME0 = 0x30E2, NAME = 0xCE, CLASS = 0xCF }
-- 0x80060EF4's colosseum index per title element (-1 = Mt. Battle's)
V.TITLE = { [3057] = 6, [3058] = 6, [3059] = 6, [3060] = 6, [3061] = -1, [3062] = 3, [3063] = 3, [3064] = 4, [3065] = 4,
  [3066] = 2, [3067] = 2, [3068] = 1, [3069] = 1, [3070] = 0 }
V.EL = { ROUND = 4246, BAND0 = 3071, BAND1 = 3072, PIC = { [0] = 3539, [1] = 3538 }, CLASS = { [0] = 3535, [1] = 3534 },
  NAME = { [0] = 3536, [1] = 3537 } }
-- the face elements of the two-trainer layouts: FACE[set][side][slot 0..5] (the switch in 0x8005E7F0)
V.FACE = {
  [0] = { [0] = { 3510, 3511, 3512 }, [1] = { 3522, 3523, 3524 } },
  [1] = { [0] = { 3544, 3545, 3546, 3556, 3557, 3558 }, [1] = { 3568, 3569, 3570, 3580, 3581, 3582 } },
}
-- the elements the callbacks hide in mode 0 (the frames drawn with the face instead, HP bars / boxes of mode 1, the
-- results pictures, the four-trainer layout's elements and the elements without a picture)
V.stats = { shown = 0, skipped = 0, done = 0, songs = 0, errors = 0, lastError = nil, frames = 0 }

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- ---- pure parts ---------------------------------------------------------------------------------------
-- the numbers (doc.vs10.f) the slides / timers use
function V.nums(vs)
  local f = vs and vs.f or {}
  return { hold = f.hold, speed = f.speed, cap = f.cap, snap = f.snap, boxStep = f.boxStep, right = f.right, left = f.left,
    panelDelay = f.panelDelay, delays = { f.d1, f.d2, f.d3, f.d4, f.d5, f.d6 } }
end

-- one slide step (0x80060A28): s = { delay, x, to }; dt in seconds
function V.slide(s, dt, n)
  if s.delay > 0 then
    s.delay = s.delay - dt
    if s.delay < 0 then s.delay = 0 end
    return
  end
  if s.x == s.to then return end
  local step = clamp(n.speed * (s.to - s.x) * dt, -n.cap, n.cap)
  s.x = s.x + step
  local rest = s.to - s.x
  local st = rest > 0 and step or -step
  if math.abs(rest) <= st or math.abs(rest) < n.snap then s.x = s.to end
end

-- the slot order of a side (0x8005FFE4): data slot for box j (0..5)
function V.order(vs, style, count)
  local t = vs and vs.order and vs.order[style]
  local row = t and count and count >= 1 and t[count]
  local out = {}
  for j = 0, 5 do out[j] = row and row[j] or j end
  return out
end

-- the box layout of a side (0x80061D34): 0 = three boxes, 1 = six, 2 = the four-trainer rows
function V.layout(style, count)
  if style == 2 then return 2 end
  return (count or 0) >= 4 and 1 or 0
end

-- the card's song (0x80061F6C)
function V.song(vs, mode, round)
  round = round or 0
  if mode == 0 then return vs and vs.songColo and vs.songColo[clamp(round, 0, 7)] or nil end
  if mode == 1 then return vs and vs.songMt and vs.songMt[round % 10] or nil end
  return V.SONG_OTHER
end

-- a song's sequence length in seconds (pure on a MusyXSong.parse result: the tempo map at 384 ticks per beat). The card
-- waits while its song PLAYS (0x801666BC: the sequence's state, not its voices' release tails); the port's music thread
-- reports "ended" after the last voice too, so the card takes the earlier of the two
function V.seqSeconds(song)
  if not (song and song.tempo and song.length) then return nil end
  local secs = 0
  for k, r in ipairs(song.tempo) do
    local t0, bpm = r[1], r[2]
    local t1 = song.tempo[k + 1] and song.tempo[k + 1][1] or song.length
    if t1 > song.length then t1 = song.length end
    if t1 > t0 and bpm and bpm > 0 then secs = secs + (t1 - t0) / 384 * 60 / bpm end
  end
  return secs
end

function V.songSeconds(cache, id)
  local ok, secs = pcall(function()
    local M = require("src.colosseum.ColosseumMusic")
    local d = M.index()
    local row = d and d.rows and d.rows[id]
    if not (row and row.file) then return nil end
    local bytes = cache:read(require("src.colosseum.SoundImport").DIR .. "songs/" .. row.file .. ".son")
    local song = bytes and require("src.colosseum.MusyXSong").parse(bytes)
    if song and song.loopEnd then return nil end -- a looping song never ends
    return V.seqSeconds(song)
  end)
  return ok and secs or nil
end

-- the line under the title (0x80060434): message id, number (or nil)
function V.roundLine(mode, round)
  round = round or 0
  if mode == 0 then
    if round <= 5 then return V.MSG.ROUND, round + 1 end
    if round == 6 then return V.MSG.SEMI end
    if round == 7 then return V.MSG.FINAL end
    return nil
  end
  if mode == 1 then return V.MSG.MT, round + 1 end
  return nil
end

-- a title element shown? (0x80060EF4): idx the element's colosseum, colo the battle's
function V.titleShown(idx, mode, colo)
  if idx < 0 then return mode == 1 end
  if mode == 1 then return false end
  if colo == 5 then return idx == 3 end
  return idx == colo
end

-- the slides of a card (0x80062334, mode 0, two trainers): box j's delay (by its column) goes to its data slot
-- orders[side][j] (the slide, like the face, is kept per data slot)
function V.slides(n, orders)
  local s = { boxes = {}, panels = {}, bands = {} }
  for side = 0, 1 do
    s.boxes[side] = {}
    for j = 0, 5 do
      local col = j % 3
      local delay = side % 2 == 0 and n.delays[col + 1] or n.delays[3 - col]
      local dsl = orders and orders[side] and orders[side][j] or j
      s.boxes[side][dsl] = { delay = delay or 0, x = side % 2 == 0 and n.right or n.left, to = 0 }
    end
    for j = 0, 5 do s.boxes[side][j] = s.boxes[side][j] or { delay = 0, x = 0, to = 0 } end
    s.panels[side] = { delay = n.panelDelay or 0, x = side % 2 == 0 and n.right or n.left, to = 0 }
  end
  s.bands[0] = { delay = 0, x = n.left, to = 0 }
  s.bands[1] = { delay = 0, x = n.right, to = 0 }
  return s
end

function V.settled(s)
  for side = 0, 1 do
    for j = 0, 5 do if s.boxes[side][j].x ~= s.boxes[side][j].to then return false end end
    if s.panels[side].x ~= s.panels[side].to then return false end
  end
  return s.bands[0].x == s.bands[0].to and s.bands[1].x == s.bands[1].to
end

-- ---- the card -------------------------------------------------------------------------------------
local function vsDoc(bm) return bm and bm.fe and bm.fe.doc and bm.fe.doc.vs10 end

local function cleanText(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("\1[%z\2\3]", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""):gsub("^%s+", ""):gsub("%s+$", "")
  return s ~= "" and s or nil
end

-- the two sides' trainers / teams for this battle (as BattleMode5.startBattle builds them)
function V.sides(bm)
  local BM = require("src.colosseum.front.BattleMode5")
  local cfg = bm.cfg
  local d = require("src.colosseum.battle.BattleApp").data(bm.f)
  if not d then return nil end
  local foe, mine, team
  if cfg.mode == BM.MODE.NOW then
    foe, mine = cfg.foe, cfg.mine
    team = BM.trainerParty(d.tables, cfg.mine)
  else
    foe = cfg.mode == BM.MODE.MT_BATTLE and BM.mtTrainer(bm.doc, cfg.style, cfg.round) or BM.colosseumTrainer(bm.doc, cfg.colo, cfg.style, cfg.round)
    mine = 1 -- RECONSTRUCTED (see the header)
    team = bm:registered() or {}
  end
  local out = { [0] = { tid = mine, team = team or {} }, [1] = { tid = foe, team = BM.trainerParty(d.tables, foe) or {} } }
  local common = d.common or {}
  local okB, box = pcall(bm.f.cache.loadLua, bm.f.cache, "data/generated/colosseum_box25.lua")
  local okO, o4 = pcall(bm.f.cache.loadLua, bm.f.cache, "data/generated/colosseum_online4.lua")
  local classText = okO and type(o4) == "table" and require("src.colosseum.online.ColoImport4").classMap(o4) or nil
  for side = 0, 1 do
    local s = out[side]
    local tr = s.tid and d.tables and d.tables.trainers and d.tables.trainers[s.tid]
    s.model = tr and tr.c or nil
    s.name = tr and cleanText(common[tr.n]) or nil
    local cls = okB and type(box) == "table" and box.trainerClass and s.tid and box.trainerClass[s.tid]
    local cid = cls and classText and classText[cls]
    s.class = cid and cleanText(common[cid]) or nil
  end
  out[0].name = cfg.mode == BM.MODE.NOW and cfg.myName or (bm.save and bm.save.teamName) or (bm.playerName and bm:playerName()) or out[0].name
  return out
end

-- the picture texture name of a side (0x8025D364 through toolbattle_menu's rows)
function V.picture(fdoc, side, model)
  local vs = fdoc and fdoc.vs10
  if not (vs and vs.chara and model) then return nil end
  local row = vs.chara[model] or vs.chara[model % 256]
  local id
  if side == 0 then
    local r = row and row[2] or 0
    id = r ~= 0 and math.floor(r / 65536) or V.DEFAULT_RIGHT
  else
    local l = row and row[1] or 0
    id = l ~= 0 and math.floor(l / 65536) or nil
  end
  return id and fdoc.charaById and fdoc.charaById[id] or nil
end

-- the card's 3D background (FrontEnd:scene's steps) WITHOUT FrontEnd.texAlphaFix: menu_bg01's materials 1 / 3 pass
-- front round 2's alpha-from-texture test, yet their material alpha (the .cman track) is what keeps the pokeball layer
-- faint - with the fix the pattern was dark and solid, without it the card matches Dolphin (gfx9 b3 / fx10 b6)
-- (COLOFRONT10_TEXALPHA=1 puts the fix back)
V.TEX_ALPHA_FIX = os.getenv and os.getenv("COLOFRONT10_TEXALPHA") == "1" or false
function V.scene(fe)
  if V.TEX_ALPHA_FIX then return fe:scene(V.SCENE) end
  fe.scenes = fe.scenes or {}
  if fe.scenes[V.SCENE] ~= nil then return fe.scenes[V.SCENE] or nil end
  local FEm = require("src.colosseum.front.FrontEnd")
  local keep = FEm.texAlphaFix
  FEm.texAlphaFix = function() return 0 end
  local ok, s = pcall(fe.scene, fe, V.SCENE)
  FEm.texAlphaFix = keep
  return ok and s or nil
end

-- BattleMode5:startBattle's first line: true = the card runs first (the battle starts when it ends)
function V.begin(bm)
  if bm._vs10go then bm._vs10go = nil; return false end
  if not V.on then return false end
  local fdoc = bm.fe and bm.fe.doc
  local vs = fdoc and fdoc.vs10
  if not (vs and vs.f and vs.f.hold and bm.W and bm.W:window(V.WIN)) then V.stats.skipped = V.stats.skipped + 1; return false end
  bm.f = bm.f or bm:fieldStandIn()
  local okS, sides = pcall(V.sides, bm)
  if not (okS and sides) then V.stats.errors = V.stats.errors + 1; V.stats.lastError = tostring(sides); return false end
  local cfg = bm.cfg
  local style = cfg.style == 1 and 1 or 0
  local n = V.nums(vs)
  local c = { mode = cfg.mode or 0, round = cfg.round or 0, colo = cfg.colo or 0, style = style, sides = sides, n = n,
    state = "fadeout", t = 0, acc = 0, kind = {}, ktime = {}, alpha = 1 }
  if c.mode == 1 then c.colo = 6 end
  for side = 0, 1 do
    local cnt = #(sides[side].team or {})
    sides[side].count = cnt
    sides[side].set = V.layout(style, cnt)
    sides[side].order = V.order(vs, style, cnt)
    sides[side].pic = V.picture(fdoc, side, sides[side].model)
    c.kind[side], c.ktime[side] = {}, {}
    for j = 0, 5 do c.kind[side][j], c.ktime[side][j] = 3, 0 end
  end
  c.slides = V.slides(n, { [0] = sides[0].order, [1] = sides[1].order })
  bm.vs10 = c
  bm.fe:fadeKind(3, V.FADE)
  V.stats.shown = V.stats.shown + 1
  return true
end

local function finish(bm)
  local c = bm.vs10
  c.state, c.after = "after", true
  V.stats.done = V.stats.done + 1
  bm._vs10go = true
  if require("src.colosseum.front.Pick12").begin(bm) then return end -- front r12: the member pick page (window 0xC6, 0x80063D14) before the battle
  bm:startBattle()
  if not bm.battle then bm.vs10 = nil end -- the battle could not start: the pages come back
end

-- one game frame (60 Hz) of the card (0x8005DFC8)
local function frame(bm, c)
  local dt = 1 / V.FPS
  local n = c.n
  if c.bg then pcall(bm.fe.stepScene, bm.fe, c.bg, 1) end
  c.camT = (c.camT or 0) + 1
  V.stats.frames = V.stats.frames + 1
  if c.state == "slide" then
    for side = 0, 1 do
      for j = 0, 5 do V.slide(c.slides.boxes[side][j], dt, n) end
      V.slide(c.slides.panels[side], dt, n)
    end
    V.slide(c.slides.bands[0], dt, n)
    V.slide(c.slides.bands[1], dt, n)
    if V.settled(c.slides) then c.state, c.hold = "hold", 0 end
  elseif c.state == "hold" then
    c.hold = c.hold + dt
    -- 0x8006106C during state 3: each box with a POKeMON counts its picture down every 0.1 s
    for side = 0, 1 do
      for j = 0, 5 do
        local dsl = c.sides[side].order[j]
        if c.sides[side].team[dsl + 1] and c.kind[side][dsl] > 0 then
          c.ktime[side][dsl] = c.ktime[side][dsl] + dt
          if c.ktime[side][dsl] >= (n.boxStep or 0.1) then c.ktime[side][dsl] = 0; c.kind[side][dsl] = c.kind[side][dsl] - 1 end
        end
      end
    end
    if c.hold >= n.hold then c.state, c.wait = "song", 0 end
  elseif c.state == "song" then
    c.wait = c.wait + dt
    local M = require("src.colosseum.ColosseumMusic")
    local ended = c.song and M.endedId == c.song and (M.endedCount or 0) > (c.endedAt or 0)
    if c.songSecs and (c.songT or 0) >= c.songSecs then ended = true end
    if not c.song or ended or (c.real or 0) >= V.SONG_CAP then
      c.state = "close"
      local GW = require("src.colosseum.field.GameWindows")
      c.obj = GW.newObj(0, 0)
      c.player = GW.player(bm.W.doc, V.CLOSE_ANIM, c.obj)
      GW.step(c.player, c.obj)
    end
  elseif c.state == "close" then
    local GW = require("src.colosseum.field.GameWindows")
    GW.step(c.player, c.obj)
    c.closeN = (c.closeN or 0) + 1
    if (c.player.done and not (c.player.mv or c.player.col or c.player.sc)) or c.closeN > 240 then finish(bm) end
  end
end

function V.update(bm, dt)
  local c = bm.vs10
  if c and c.res then return require("src.colosseum.front.Res11").update(bm, dt) end -- front r11: the results card
  if c and c.after and bm.pick12 then return require("src.colosseum.front.Pick12").update(bm, dt) end -- front r12: the member pick page
  if not c or c.after then return false end
  local fe = bm.fe
  if c.state == "fadeout" then
    if fe:fadeDone() then
      c.state = "slide"
      -- the scene changed under the black: the team page's windows are gone (no close replays over the card)
      pcall(function() for _, s in pairs(require("src.colosseum.front.WinAnim7").st or {}) do s.dead = true end end)
      c.bg = V.scene(fe)
      if c.bg then fe:setClip(c.bg, 1, true) end
      fe:musicStop()
      local M = require("src.colosseum.ColosseumMusic")
      c.song = V.song(vsDoc(bm), c.mode, c.round)
      c.endedAt = M.endedCount or 0
      if c.song then fe:music(c.song); V.stats.songs = V.stats.songs + 1; c.songSecs = V.songSeconds(fe.cache, c.song); c.songT = 0 end
      fe:fadeKind(2, V.FADE)
    end
    return true
  end
  if c.state == "song" then c.real = (c.real or 0) + (dt or 0) end -- the song plays in real time
  if c.songSecs then c.songT = (c.songT or 0) + (dt or 0) end
  c.acc = c.acc + math.min(dt or 0, 0.1)
  local k = 0
  while c.acc >= 1 / V.FPS and k < 6 and bm.vs10 == c and not c.after do
    c.acc = c.acc - 1 / V.FPS
    k = k + 1
    frame(bm, c)
  end
  return true
end

-- A / B from state 3 on: the card ends at once (0x80102ED4 sets the window's done byte)
function V.action(bm, a)
  local c = bm.vs10
  if c and c.res then return require("src.colosseum.front.Res11").action(bm, a) end -- front r11: the results card
  if not c or c.after then return false end
  if (a == "a" or a == "b" or a == "start") and (c.state == "hold" or c.state == "song") then finish(bm) end
  return true
end

-- ---- drawing --------------------------------------------------------------------------------------
local function spriteRect(W, ui, s, x, y, w, h, a)
  local tex, sp = W:sprite(s)
  if not (tex and sp) then return false end
  love.graphics.setColor(1, 1, 1, a)
  ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, w or sp.w, h or sp.h)
  return true
end

-- THE ELEMENTS' BLEND KIND (every game window; from code): the element row's byte 0 bits 4-5 go to the element
-- object's +0x74 (0x80104A94 at 0x80104B4C); the object draw 0x80108C14 sets the blend by it through 0x800DA4C4
-- (factor table 0x803145A8): 0 = BLEND src alpha / inverse src alpha (normal), 1 = BLEND dst colour / zero (the
-- picture MULTIPLIED onto the screen: the VS card's colour bands 3071 / 3072, the OPTIONS rows' bars 1297-1302),
-- 2 = BLEND src alpha / one (ADDED: the OPTIONS rows' white stripes 1294-1296). GameWindows.drawWindow asks this
-- (one "-- front r10" line); V.BLEND_OFF = true draws everything as before.
V.MULTIPLY_FLAG = 0x10
V.BLEND_OFF = false
function V.blendKind(f) return math.floor((f or 0) / 16) % 4 end
-- the multiplied picture: its colour x the element's colour, towards white by its alpha x the element's alpha
-- (RECONSTRUCTED TEV: the window's colour stage is not read; with the alpha the faint rows of OPTIONS (element alpha
-- 66) only shade the background as Dolphin shows, the VS card's opaque bands multiply fully)
V.MUL_SHADER = "vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { vec4 p = Texel(t, uv); return vec4(mix(vec3(1.0), p.rgb * c.rgb, p.a * c.a), 1.0); }"
local function mulShader()
  if V.mulShader == nil then
    local ok, sh = pcall(love.graphics.newShader, V.MUL_SHADER)
    V.mulShader = ok and sh or false
  end
  return V.mulShader or nil
end
function V.blendBegin(e)
  if V.BLEND_OFF or not e then return nil end
  local k = V.blendKind(e.f)
  if k == 1 then
    local sh = mulShader()
    if not sh then return nil end
    V._prevShader = love.graphics.getShader()
    love.graphics.setShader(sh)
    love.graphics.setBlendMode("multiply", "premultiplied")
    return k
  end
  if k == 2 then love.graphics.setBlendMode("add", "alphamultiply"); return k end
  return nil
end
-- after the element: back to the normal blend
function V.blendEnd(k)
  if not k then return end
  love.graphics.setBlendMode("alpha")
  if k == 1 then love.graphics.setShader(V._prevShader); V._prevShader = nil end
end
local function elSprite(W, ui, e, x, a)
  if not (e.s and e.s > 0 and e.w ~= 0 and e.h ~= 0) then return end
  if math.floor((e.f or 0) / V.MULTIPLY_FLAG) % 2 == 1 then
    local g = love.graphics
    -- a fading window (the close animation 0x1C6) takes the multiplied picture towards white
    if a < 1 and not V.fadeShader then
      local okS, sh = pcall(g.newShader, "extern number amt; vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { vec4 p = Texel(t, uv); return vec4(mix(vec3(1.0), p.rgb, amt), 1.0); }")
      V.fadeShader = okS and sh or false
    end
    local sh = a < 1 and V.fadeShader or nil
    if sh then sh:send("amt", math.max(0, a)); g.setShader(sh) end
    g.setBlendMode("multiply", "premultiplied")
    spriteRect(W, ui, e.s, x or e.x, e.y, e.w, e.h, 1)
    g.setBlendMode("alpha")
    if sh then g.setShader() end
    return
  end
  spriteRect(W, ui, e.s, x or e.x, e.y, e.w, e.h, a * e.a / 255)
end

function V.draw(bm, L)
  local c = bm.vs10
  if not c then return false end
  local fe, W, ui = bm.fe, bm.W, bm.ui
  local g = love.graphics
  if c.state == "fadeout" then return false end -- the page under the fade
  if c.bg then fe:drawScene(c.bg, V.CAM, c.camT or 0, L) end
  if c.after then if bm.pick12 then require("src.colosseum.front.Pick12").draw(bm, L) end; return true end -- front r12: the member pick page over the card's background
  ui:begin(L)
  local okD, err = pcall(function()
    local a, dx, dy = 1, 0, 0
    if c.obj then a, dx, dy = c.obj.a / 255, c.obj.x - c.obj.hx, c.obj.y - c.obj.hy end
    g.push()
    g.translate(dx, dy)
    local E = W.doc.elements
    local faceSet = {}
    for side = 0, 1 do
      local set = c.sides[side].set
      for j, id in ipairs(V.FACE[set] and V.FACE[set][side] or {}) do faceSet[id] = { side = side, j = j - 1 } end
    end
    local face0 = {}
    for _, el in ipairs(W:elements(V.WIN)) do
      local i, e = el.i, el.e
      local ti = V.TITLE[i]
      if c.res and require("src.colosseum.front.Res11").element(bm, c, W, ui, el, a) then -- front r11: the results card's (mode 1) bars, fainted boxes, result pictures
      elseif ti then
        if V.titleShown(ti, c.mode, c.colo) then elSprite(W, ui, e, nil, a) end
      elseif i == V.EL.ROUND then
        local mid, num = V.roundLine(c.mode, c.round)
        if mid then
          local s = require("src.colosseum.front.BattleMode6").textv(fe, mid, { [0x2F] = num })
          if s and s ~= "" then ui:text(1, s, e.x, e.y + (e.h - ui:lineHeight(1)) / 2, { color = { 1, 1, 1, a }, align = "center", w = e.w }) end
        end
      elseif i == V.EL.BAND0 or i == V.EL.BAND1 then
        local b = c.slides.bands[i == V.EL.BAND0 and 0 or 1]
        elSprite(W, ui, e, e.x + math.floor(b.x), a)
      elseif faceSet[i] then
        local fs = faceSet[i]
        local side, j = fs.side, fs.j
        local dsl = c.sides[side].order[j]
        local x = e.x + math.floor(c.slides.boxes[side][dsl].x)
        local m = c.sides[side].team[dsl + 1]
        if m then
          local okF, img = pcall(function() return require("src.colosseum.battle.Battle19").faceImage({ f = bm.f }, m) end)
          if okF and img then
            g.setColor(1, 1, 1, a)
            g.draw(img, ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight())), x, e.y, 0, e.w / 42, e.h / 42)
          end
        end
        local kind = c.kind[side][dsl]
        local vs = vsDoc(bm)
        local bs = vs and vs.boxSprites and vs.boxSprites[kind]
        if kind > 0 and bs and bs > 0 then spriteRect(W, ui, bs, x, e.y, nil, nil, a) end
        spriteRect(W, ui, V.FRAME_SPRITE, x - 8, e.y - 8, nil, nil, a)
        face0[side] = true
      elseif i == V.EL.PIC[0] or i == V.EL.PIC[1] then
        local side = i == V.EL.PIC[0] and 0 or 1
        local pic = c.sides[side].pic
        local t = pic and ui.doc.textures[pic]
        if t then
          g.setColor(1, 1, 1, a * e.a / 255)
          ui:drawRect(pic, 0, 0, t.w, t.h, e.x + math.floor(c.slides.panels[side].x), e.y, e.w, e.h)
        end
      elseif i == V.EL.NAME[0] then
        local s = c.sides[0].name
        if s then ui:text(1, s, e.x + math.floor(c.slides.panels[0].x), e.y + (e.h - ui:lineHeight(1)) / 2, { color = { 1, 1, 1, a }, align = "right", w = e.w }) end
      elseif i == V.EL.NAME[1] then
        local s = c.sides[1].name
        if s then ui:text(1, s, e.x + math.floor(c.slides.panels[1].x), e.y + (e.h - ui:lineHeight(1)) / 2, { color = { 1, 1, 1, a } }) end
      elseif i == V.EL.CLASS[1] then
        local s = c.sides[1].class
        if s then ui:text(1, s, e.x + math.floor(c.slides.panels[1].x), e.y + (e.h - ui:lineHeight(1)) / 2, { color = { 1, 1, 1, a } }) end
      elseif i == 3226 then
        elSprite(W, ui, e, nil, a) -- the VS picture (no callback work: drawn as it is)
      end
      -- every other element is hidden by its callback in mode 0 (or has no picture)
    end
    g.pop()
  end)
  g.setColor(1, 1, 1, 1)
  ui:finish()
  if not okD then V.stats.errors = V.stats.errors + 1; V.stats.lastError = tostring(err) end
  return true
end

-- the battle ended: the card's state goes
function V.clear(bm) bm.vs10 = nil end

return V
