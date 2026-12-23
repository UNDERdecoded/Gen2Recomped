-- BATTLE UI INSIDE THE GAMECUBE GAMES, round 3: what the donor's screen does
-- beyond standing still (src/battle/BattleStyle2D.lua draws the screen; this
-- module is called from its puppet, sync and draw).  -- battlestyle3
--
--  * SHADOW POKeMON. A Shadow POKeMON's picture pulses toward a dark purple (the
--    2D screens have no aura of their own, so the colour is RECONSTRUCTED: the
--    hue of Colosseum's aura, washed the way the GBA's BlendPalettes washes a
--    battler -- the same tint path a move animation uses). In HYPER MODE
--    (Colosseum, m.hyper) / REVERSE MODE (XD, m.reverse7) the pulse turns red
--    and quicker, and a tag in the donor's font sits over the picture.
--    The hidden "????" moves (Battle20: move 357, 0 PP, unusable) show PP
--    "--/--" instead of a count, in every donor's move window and touch strip.
--  * MOVE ANIMATIONS. When the host performs a move (its "msg" naming the move,
--    then the user's attack / special motion), the donor's own animation engine
--    plays it on the puppet: Gen 2's bytecode player (Crystal), Emerald's
--    particle program (Gen3MoveAnim), Platinum's / Black's effect players
--    (Gen4MoveAnimPlayer / Gen5MoveAnimPlayer) -- for moves 1-354, which the
--    GameCube games number as the cartridges do. A move the donor has no
--    animation for (the Shadow moves, 355+) flashes the target instead: white,
--    or the Shadow purple for a Shadow move. Silent: the sounds stay the host's.
--  * THE BALL. A throw (front/Snag1's steps, every ball) plays the donor's own
--    throw on its screen -- Emerald's Gen3BallAnim, the DS's Gen4 / Gen5 ball,
--    Crystal's throw script -- with the host's ball, shakes and result; a
--    SNAG (a trainer's POKeMON) is never swatted away and its ball is drawn in
--    the Snag Machine's purple and black (RECONSTRUCTED colours, a palette
--    swap of the donor's own ball).
--
-- Everything here is presentation: the host's battle never waits on it.

local F = {}

F.SHADOW = { 0.30, 0.06, 0.44 }  -- the aura's purple (RECONSTRUCTED)
F.HYPER = { 0.92, 0.10, 0.22 }   -- Hyper / Reverse Mode red (RECONSTRUCTED)
F.WHITE = { 1, 1, 1 }
F.HIDDEN_MOVE = 357               -- Battle20Import.HIDDEN_MOVE ("????")
F.PP_SENTINEL = 999               -- the hidden move's PP in the donor's move table (no HP or PP is 999): drawn as "--/--"
F.LAST_MOVE = 354                 -- moves past this are the GameCube games' own
F.stats = { anims = 0, flashes = 0, balls = 0, snags = 0, noAnim = 0 }

local function BS() return require("src.battle.BattleStyle") end
local function log(fmt, ...)
  local args = { ... }
  pcall(function() require("src.core.Logger").info("battle style 2D fx: " .. fmt, unpack(args)) end)
  F.lastLog = (fmt):format(unpack(args))
end

-- ---------------------------------------------------------------------------
-- pure pieces (tests/battle_style2d_test.lua)
-- ---------------------------------------------------------------------------

-- the PP strings the donors format for the hidden move ("PP %2d/%2d", "%2d/%2d",
-- "PP %d/%d", "%d/%d" of 0 / 999) -> "PP --/--" / "--/--"; anything else as is
function F.dashPP(s)
  if type(s) ~= "string" or not s:find("0/" .. F.PP_SENTINEL, 1, true) then return s end
  local n = tostring(F.PP_SENTINEL)
  if s:match("^PP%s*0/" .. n .. "$") then return "PP --/--" end
  if s:match("^%s*0/" .. n .. "$") then return "--/--" end
  return s
end

-- is the host POKeMON a Shadow one / in Hyper (Reverse) Mode?
function F.isShadow(m) return type(m) == "table" and (m.shadowId ~= nil or m.shadow == true) and not m.purified and true or false end
function F.isHyper(m) return type(m) == "table" and (m.hyper == true or m.reverse7 == true) and true or false end
function F.modeTag(m, host)
  if not F.isHyper(m) then return nil end
  return (m.reverse7 or host == "xd") and "REVERSE" or "HYPER"
end

-- the wash for a Shadow POKeMON at time t: r, g, b, amount (or nil)
function F.auraTint(m, t)
  if not F.isShadow(m) then return nil end
  t = t or 0
  if F.isHyper(m) then
    local c = 0.30 + 0.25 * (0.5 + 0.5 * math.sin(t * 9))
    return F.HYPER[1], F.HYPER[2], F.HYPER[3], c
  end
  local c = 0.26 + 0.24 * (0.5 + 0.5 * math.sin(t * 3.2))
  return F.SHADOW[1], F.SHADOW[2], F.SHADOW[3], c
end

-- the hit flash at age seconds: amount (or nil when over); three blinks
function F.flashAmount(age)
  if not age or age < 0 or age >= 0.42 then return nil end
  return (math.floor(age * 14) % 2 == 0) and 0.85 or 0.0
end

-- the donor's key for the host's move id (nil = the donor has no such move)
function F.donorMoveKey(ctx, id, cache)
  id = tonumber(id)
  if not id or id < 1 or id > F.LAST_MOVE then return nil end
  local fam = ctx.family
  if fam == "ds4" or fam == "ds5" then return id end
  if fam == "gb1" and id > 165 then return nil end
  if fam == "gb2" and id > 251 then return nil end
  cache = cache or ctx
  if not cache.moveKeys then
    local map = {}
    local ok, moves = pcall(ctx.get, "moves")
    for k, def in pairs(ok and type(moves) == "table" and moves or {}) do
      if type(def) == "table" then
        local n = tonumber(def.index) or tonumber(def.num)
          or (type(def.source) == "string" and tonumber(def.source:match("%[(%d+)%]") or ""))
          or (type(k) == "number" and k or nil)
        if n and map[n] == nil then map[n] = k end
      end
    end
    cache.moveKeys = map
  end
  return cache.moveKeys[id]
end

-- the steps after a snag ATTACK step in the host's queue: caught, shakes
function F.throwResult(queue, mon)
  local shakes, caught = 0, false
  for _, e in ipairs(queue or {}) do
    if e.t == "snagseq" and (mon == nil or e.mon == mon) then
      if e.step == "shake" then shakes = shakes + 1 end
      if e.step == "caught" then caught = true end
    elseif e.t == "command" then
      break
    end
  end
  return caught, math.min(3, shakes)
end

-- the host's ball item -> Gen 2 ball key (Gen 3 / 4 share the item ids 1-12)
F.GB_BALL = { [1] = "MASTER_BALL", [2] = "ULTRA_BALL", [3] = "GREAT_BALL", [4] = "POKE_BALL" }

-- ---------------------------------------------------------------------------
-- the puppet's extra organs
-- ---------------------------------------------------------------------------

local function muted(fn, ...)
  local S = require("src.core.Sound")
  local saved = {}
  for _, k in ipairs({ "play", "playId", "playMove", "playMoveCry", "playCry" }) do
    if type(S[k]) == "function" then saved[k] = S[k]; S[k] = function() end end
  end
  local res = { pcall(fn, ...) }
  for k, v in pairs(saved) do S[k] = v end
  if not res[1] then error(res[2], 0) end
  return unpack(res, 2, table.maxn(res))
end
F._muted = muted

-- called inside the donor's scope once the puppet exists
function F.attach(st, ba, p)
  st.fx = { t = 0, acc = 0, picRect = setmetatable({}, { __mode = "k" }) }
  local BattleState = require("src.battle.BattleState")
  -- the animation players read the DONOR's moves (their scripts); the rest of
  -- the puppet's view as the screen reads it
  local okM, donorMoves = pcall(st.ctx.get, "moves")
  local ad = setmetatable({ moves = okM and donorMoves or {} }, { __index = st.data })
  st.fx.animData = ad
  local fam = st.ctx.family
  pcall(function()
    if fam == "gb1" or fam == "gb2" then
      local ba2 = ad.battle_anims
      if type(ba2) == "table" then
        if ba2.gen2 then p.animPlayer = require("src.battle.Gen2AnimPlayer").new(ad)
        else p.animPlayer = require("src.battle.AnimPlayer").new(ba2) end
      end
    elseif fam == "gba" then
      p.gen3Anim = require("src.battle.Gen3MoveAnim").new(ad)
    else
      local ok4, P4 = pcall(require, "src.battle.Gen4MoveAnimPlayer")
      p.gen4Anim = ok4 and P4 and P4.new(ad) or nil
      if not p.gen4Anim then
        local ok5, P5 = pcall(require, "src.battle.Gen5MoveAnimPlayer")
        p.gen4Anim = ok5 and P5 and P5.new(ad) or nil
      end
    end
  end)
  -- silent: the sounds stay the host's
  p.playAnimSound = function() end
  -- the battlers' pictures: where they were drawn (canvas space), for the tags
  local oPic = BattleState.drawBattlerPic
  -- ...and the wash (the hit flash, else the Shadow aura) laid over the picture just drawn: a
  -- second pass of the same picture in one colour at the wash's strength, through its own alpha
  -- (= lerp(pixel, colour, c), BlendPalettes' look). Drawn here rather than through the screens'
  -- own tint hook because the DS screens draw their pictures through a palette shader that
  -- ignores the vertex colour (the hook's wash never showed on Platinum / Black)
  p.drawBattlerPic = function(self, battler, x, y, scale)
    F.stats.picDraws = (F.stats.picDraws or 0) + 1
    local okI, img = pcall(self.battlerPic, self, battler)
    local res = { oPic(self, battler, x, y, scale) }
    if okI and img and img.getWidth then
      local g = love.graphics
      local x1, y1 = g.transformPoint(x, y)
      local x2, y2 = g.transformPoint(x + img:getWidth() * (scale or 1), y + img:getHeight() * (scale or 1))
      st.fx.picRect[battler] = { x = x1, y = y1, w = x2 - x1, h = y2 - y1, frame = self.frame }
      if not F.picCovered(self, battler) then
        local r, gg, b, c = F.tintFor(st, battler)
        local sh = c and c > 0 and F.washShader()
        if sh then
          local oldSh = g.getShader()
          local oldBlend, oldAlpha = g.getBlendMode()
          local cr, cg, cb, ca = g.getColor()
          g.setShader(sh)
          sh:send("wash", { r, gg, b, c })
          g.setBlendMode("alpha")
          g.setColor(1, 1, 1, 1)
          local sx, sy = 0, 0
          local okS, dx, dy = pcall(self.gen3AnimShake, self, battler)
          if okS and type(dx) == "number" then sx, sy = dx, dy or 0 end
          g.draw(img, x + sx, y + sy, 0, scale or 1, scale or 1)
          g.setColor(cr, cg, cb, ca)
          g.setBlendMode(oldBlend, oldAlpha)
          g.setShader(oldSh)
          F.stats.auras = (F.stats.auras or 0) + 1
        end
      end
    end
    return unpack(res)
  end
  -- a snag's ball in the Snag Machine's colours
  local wrapBall = function(fn)
    return function(...)
      local sh = st.fx.ball and st.fx.ball.snag and F.snagShader()
      if not sh then return fn(...) end
      local g = love.graphics
      local old = g.getShader()
      g.setShader(sh)
      local res = { pcall(fn, ...) }
      g.setShader(old)
      if not res[1] then error(res[2], 0) end
      return unpack(res, 2, table.maxn(res))
    end
  end
  p.drawAnimLayer = wrapBall(BattleState.drawAnimLayer)
  st.fx.wrapBall = wrapBall
end

function F.tintFor(st, battler)
  local fx = st.fx
  if not fx then return nil end
  F.stats.tintAsks = (F.stats.tintAsks or 0) + 1
  local fl = fx.flash
  if fl and fl.b == battler then
    local c = F.flashAmount(fx.t - fl.t0)
    if c == nil then fx.flash = nil
    elseif c > 0 then return fl.col[1], fl.col[2], fl.col[3], c end
  end
  local m = st.placed and st.placed[battler]
  local r, g, b, c = F.auraTint(m, fx.t)
  if c then return r, g, b, c end
  return nil
end

-- is the picture just drawn not the plain picture (hidden, faint slide, in a ball, a move's own
-- wash or transform)? then no wash over it
function F.picCovered(p, battler)
  if not battler or battler.hide2d or battler.fainted then return true end
  local pf = p.picFx and p.picFx[battler]
  if pf and (pf.hidden or pf.kind or pf.minimized or pf.fade) then return true end
  if p.gen3Ball and p.gen3BallFor and p:gen3BallFor(battler) then return true end
  if p.gen4Ball and p.gen4Ball.absorbFor and p.gen4Ball:absorbFor(battler == p.player) then return true end
  if p.gen4Ball and p.gen4Ball.hidesMon and p.gen4Ball:hidesMon(battler == p.player) then return true end
  local ok, _, _, _, c = pcall(require("src.battle.BattleState").gen3AnimTint, p, battler)
  if ok and c and c > 0 then return true end
  local okR, ang = pcall(p.gen3AnimRotate, p, battler)
  if okR and ang then return true end
  local okQ, sq = pcall(p.gen3AnimSquash, p, battler)
  if okQ and sq then return true end
  return false
end

-- one colour through the picture's own alpha
local washShader
function F.washShader()
  if washShader ~= nil then return washShader or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
    extern vec4 wash;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p = Texel(t, uv);
      return vec4(wash.rgb, p.a * wash.a * c.a);
    }
  ]])
  washShader = ok and sh or false
  return washShader or nil
end

-- ---------------------------------------------------------------------------
-- events from the host (BattleApp:next, wrapped by BattleStyle2D.install)
-- ---------------------------------------------------------------------------

-- the host's "WES threw a SNAG BALL!" line (Battle19.TEXT.SNAG)
function F.isThrowLine(id)
  local ok, B19 = pcall(require, "src.colosseum.battle.Battle19")
  return ok and id ~= nil and B19.TEXT and id == B19.TEXT.SNAG or false
end

local function battlerOf(st, m) return m and st.battlers[m] and st.battlers[m].b or nil end

function F.onEvent(ba, e)
  local st = ba.battleStyle2D
  if not (st and st.fx and type(e) == "table") then return end
  if e.t == "msg" and type(e.vars) == "table" and type(e.vars[0x28]) == "table" and e.vars[0x28].move then
    st.fx.pending = { mon = e.vars[0x0F], id = e.vars[0x28].move }
  elseif e.t == "motion" and (e.motion == "attack" or e.motion == "special") then
    local pend = st.fx.pending
    st.fx.pending = nil
    if pend and (pend.mon == nil or pend.mon == e.mon) then
      local okS, err = pcall(F.startMove, st, ba, e.mon, e.targets and e.targets[1], pend.id)
      if not okS then log("move %s: %s", tostring(pend.id), tostring(err)) end
    end
  elseif e.t == "msg" and F.isThrowLine(e.id) then
    st.fx.throwLine = true
  elseif e.t == "motion" and e.motion == "damage" and st.fx.throwLine then
    -- a throw with no sequence steps (Snag1 found no ball row: the old "damage" stand-in stays):
    -- the donor's throw from here, the result read from the host's queue
    st.fx.throwLine = nil
    local caught, shakes = false, 0
    local ok19, B19 = pcall(require, "src.colosseum.battle.Battle19")
    for _, q in ipairs(ba.queue or {}) do
      if q.t == "faint" and q.caught and q.mon == e.mon then caught = true end
      if q.t == "msg" and ok19 then for k, id in ipairs(B19.TEXT.ALMOST or {}) do if q.id == id then shakes = k - 1 end end end
      if q.t == "command" then break end
    end
    if caught then shakes = 3 end
    local okB, err = pcall(F.startBall, st, ba, e.mon, caught, shakes)
    if not okB then log("ball: %s", tostring(err)) end
  elseif e.t == "snagseq" and e.step == "land" and not (st.fx.ball and st.fx.ball.mon == e.mon and not st.fx.ball.done) then
    st.fx.throwLine = nil
    -- from the host's LAND step (the ball reaches the POKeMON; the host's ATTACK / SNATCH steps
    -- before it are Wes's throw on the GameCube's own timeline): the donor's whole throw then runs
    -- beside the host's shakes and result instead of finishing before them
    local caught, shakes = F.throwResult(ba.queue, e.mon)
    local okB, err = pcall(F.startBall, st, ba, e.mon, caught, shakes)
    if not okB then log("ball: %s", tostring(err)) end
  end
end

function F.startMove(st, ba, user, target, id)
  local p = st.puppet
  local atk, def = battlerOf(st, user), battlerOf(st, target)
  if not atk then return end
  local isPlayer = (user.side == 1) or (ba.b and ba.b.sides[1] and (function()
    for _, m in ipairs(ba.b.sides[1].active or {}) do if m == user then return true end end
    return false end)()) or false
  local key = F.donorMoveKey(st.ctx, id, st)
  local tgtPos = def and def.position or (isPlayer and 1 or 0)
  local started = false
  require("src.battle.BattleStyle2D")._scope(st, muted, function()
    if not key then return end
    if p.gen4Anim then
      if p.gen4Anim.setLayout then pcall(p.gen4Anim.setLayout, p.gen4Anim, p.double and "double" or "single", atk.position, tgtPos) end
      local okD, n = pcall(p.gen4Anim.duration, p.gen4Anim, key, isPlayer)
      if okD and (n or 0) > 0 then
        p.gen4AnimPlaying, p.gen4AnimAttackerIsPlayer = true, isPlayer
        started = true
      end
    elseif p.gen3Anim then
      if p.gen3AnimPlaying then pcall(p.gen3Anim.release, p.gen3Anim); p.gen3AnimPlaying = false end
      if p.gen3Anim:has(key) and p.gen3Anim:start(key, isPlayer, atk.position, tgtPos, nil, p) then
        p.gen3AnimPlaying = true
        started = true
      end
    elseif p.animPlayer then
      local ok, r = pcall(p.animPlayer.start, p.animPlayer, key, isPlayer)
      if ok and r ~= false then
        p.animPlaying, p.animName, p.animAttackerIsPlayer = true, key, isPlayer
        p:resetPicFx()
        F.pollGb(p)
        started = true
      end
    end
  end)
  if started then
    F.stats.anims = F.stats.anims + 1
    log("%s plays %s's animation of move %s (%s)", tostring(st.ctx.donor), tostring(st.ctx.donor), tostring(id), tostring(key))
  else
    -- no animation of its own: the target flashes (white; purple for a Shadow move)
    F.stats.noAnim = F.stats.noAnim + 1
    local to = def or atk
    st.fx.flash = { b = to, t0 = st.fx.t, col = (tonumber(id) or 0) > F.LAST_MOVE and F.SHADOW or F.WHITE }
    F.stats.flashes = F.stats.flashes + 1
  end
end

function F.pollGb(p)
  if not (p.animPlayer and p.animPlayer.pollEffects) then return end
  for _, ev in ipairs(p.animPlayer:pollEffects()) do
    local e2 = {}
    for k, v in pairs(ev) do e2[k] = v end
    e2.sound, e2.cry = nil, nil
    pcall(p.applyAnimEffect, p, e2)
  end
end

-- the donor's throw: the host's ball (item id), result and shakes
function F.startBall(st, ba, mon, caught, shakes)
  local p = st.puppet
  local snag = not (ba.isWild or ba.xdWild or (ba.plusSpec and ba.plusSpec.kind == "wild") or (ba.opts and ba.opts.wild))
  local item = tonumber(ba.bs2BallItem) or 4
  st.fx.ball = { mon = mon, snag = snag, t0 = st.fx.t }
  local fam = st.ctx.family
  local okRun = false
  require("src.battle.BattleStyle2D")._scope(st, muted, function()
    local kind = p.kind
    p.kind = "wild" -- a Snag is never swatted away
    if fam == "ds4" or fam == "ds5" then
      okRun = p:gen4BallChain(caught, shakes, item) and true or false
    elseif fam == "gba" then
      okRun = F.gen3Ball(p, caught, shakes, item)
    elseif p.animPlayer then
      local name = F.GB_BALL[item] or "POKE_BALL"
      local anim = p:tossAnimFor(name)
      local def = p:itemDef(name) or {}
      local ok, r = pcall(p.animPlayer.start, p.animPlayer, anim, true,
        { shakes = shakes, ball = name, caught = caught, ballIndex = def.index, ballFlicker = p:ballFlicker(name) })
      if ok and r ~= false then
        p.animPlaying, p.animName, p.animAttackerIsPlayer = true, anim, true
        okRun = true
      end
    end
    p.kind = kind
    p.queue = {}
    p.nextInsert = nil
  end)
  F.stats.balls = F.stats.balls + (okRun and 1 or 0)
  if snag and okRun then F.stats.snags = F.stats.snags + 1 end
  if not okRun then st.fx.ball = nil end
  log("%s's ball throw (item %s, %s, shakes %d, %s): %s", tostring(st.ctx.donor), tostring(item), caught and "caught" or "breaks out",
    shakes or 0, snag and "snag" or "wild", okRun and "playing" or "not available")
end

-- Emerald's capture throw (BattleState:gen3BallChain with the host's item id)
function F.gen3Ball(p, caught, shakes, item)
  local record = (p.data.constants or {}).gen3BallAnim
  if type(record) ~= "table" then return false end
  local Gen3BallAnim = require("src.battle.Gen3BallAnim")
  local Gen3Battle = require("src.battle.Gen3Battle")
  local to = { x = 176, y = 40 }
  local okC, cx, cy = pcall(Gen3Battle.battlerCentre, p, p.enemy)
  if okC and type(cx) == "number" and type(cy) == "number" then to = { x = cx, y = cy } end
  local okP, spots = pcall(Gen3Battle.platforms, p)
  local ground = okP and type(spots) == "table" and spots.opponent and tonumber(spots.opponent.y) or nil
  local sheet = (record.itemToBall and record.itemToBall[item]) or 0
  local anim = Gen3BallAnim.new(p.data, { ball = sheet, caught = caught, shakes = shakes, blocked = false, to = to, ground = ground })
  if not anim then return false end
  p.gen3Ball, p.gen3BallPlaying = anim, true
  return true
end

-- one frame of the donor's timelines (60 a second, inside the scope, silent)
function F.tick(st, dt)
  local fx, p = st.fx, st.puppet
  if not fx then return end
  fx.t = fx.t + (dt or 0)
  fx.acc = math.min(0.1, fx.acc + (dt or 0))
  local n = 0
  while fx.acc >= 1 / 60 and n < 6 do
    fx.acc = fx.acc - 1 / 60
    n = n + 1
    if p.gen3AnimPlaying and p.gen3Anim then
      p.gen3Anim:update()
      if p.gen3Anim:isDone() then p.gen3AnimPlaying = false; pcall(p.gen3Anim.release, p.gen3Anim) end
    end
    if p.gen4AnimPlaying and p.gen4Anim then
      if not p.gen4Anim:update() then p.gen4AnimPlaying = false end
    end
    if p.gen3BallPlaying and p.gen3Ball then
      local anim = p.gen3Ball
      anim:update()
      if anim:isDone() then
        p.gen3BallPlaying = false
        if not anim.caught then p.gen3Ball = nil end
      end
    end
    if p.gen4Ball then pcall(p.updateGen4Ball, p) end
    if p.animPlaying and p.animPlayer then
      p.animPlayer:update()
      F.pollGb(p)
      if p.animPlayer:isDone() then
        p.animPlaying = false
        if p.fx then p.fx.bgp = nil end
        pcall(p.restoreHiddenPics, p)
      end
    end
  end
  -- the throw is over when the donor's timeline is
  if fx.ball and not (p.gen3BallPlaying or (p.gen4Ball and not p.gen4Ball:isDone()) or p.animPlaying) then
    fx.ball.done = true
  end
end

-- does the donor's screen keep this POKeMON in place? While the donor's own
-- throw runs (its ball takes it in and lets it out by the donor's timeline),
-- and while the host's own snag steps for it are still playing (the host hides
-- its model from the ball's landing to the break-out)
function F.holdsMon(st, m, ba)
  local b = st.fx and st.fx.ball
  if not (b and b.mon == m) then return false end
  if not b.done then return true end
  local cur = ba and ba.cur
  if cur and cur.t == "snagseq" and cur.mon == m then return true end
  for _, e in ipairs(ba and ba.queue or {}) do
    if e.t == "snagseq" and e.mon == m then return true end
  end
  return false
end

-- is the host in the middle of a throw at this POKeMON? (then its hiding the model is the ball's)
function F.snagHidden(ba, m)
  local cur = ba and ba.cur
  if cur and cur.mon == m and (cur.t == "snagseq" or (cur.t == "faint" and cur.caught)) then return true end
  for _, e in ipairs(ba and ba.queue or {}) do
    if e.t == "snagseq" and e.mon == m then return true end
  end
  return false
end

-- after the puppet's frame, on its canvas (inside the scope): the mode tags
function F.overlay(st)
  local fx = st.fx
  if not (fx and st.placed) then return end
  local Font = require("src.render.Font")
  local g = love.graphics
  local host = require("src.battle.BattleStyle2D").hostVersion()
  for b, m in pairs(st.placed) do
    local tag = F.modeTag(m, host)
    local r = fx.picRect[b]
    if tag and r and not b.hide2d and r.frame == st.puppet.frame then
      local okW, w = pcall(Font.width, tag)
      w = okW and w or #tag * 6
      local h = (Font.glyphHeight and Font.glyphHeight()) or 8
      local x = math.floor(r.x + r.w / 2 - w / 2)
      local y = math.floor(math.max(1, r.y + r.h * 0.42)) -- over the body (the pictures' tops are empty margin)
      local a = 0.75 + 0.25 * math.sin(fx.t * 9)
      g.setColor(F.HYPER[1] * 0.55, F.HYPER[2] * 0.4, F.HYPER[3] * 0.5, 0.85)
      g.rectangle("fill", x - 3, y - 1, w + 6, h + 2, 2, 2)
      g.setColor(1, 1, 1, a)
      pcall(Font.draw, tag, x, y)
      g.setColor(1, 1, 1, 1)
    end
  end
end

-- the Snag Machine's ball: every saturated hue of the donor's ball -> purple / black
local snagShader
function F.snagShader()
  if snagShader ~= nil then return snagShader or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p = Texel(t, uv) * c;
      float mx = max(p.r, max(p.g, p.b));
      float mn = min(p.r, min(p.g, p.b));
      if (mx - mn > 0.22) {
        float l = mx;
        p.rgb = vec3(0.40, 0.14, 0.56) * (0.35 + 0.75 * l);
      } else if (mx < 0.45) {
        p.rgb = p.rgb * 0.6;
      }
      return p;
    }
  ]])
  snagShader = ok and sh or false
  return snagShader or nil
end

return F
