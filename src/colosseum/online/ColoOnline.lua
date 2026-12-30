-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM ONLINE (online round 1): the one door.
--
-- ColosseumRuntime.boot calls install(host) once (one hook line, marked
-- "-- online"). Colosseum does not run on Game.lua -- no state stack, no
-- Runtime hook buses, no Game:load -- so the seams the other games use
-- (LauncherHub.installGame, OnlineWorld's input.step / render.hud hooks,
-- HotActions, OnlineGate's screen.pushed) are taken here instead, on the
-- runtime host OBJECT: its update / draw / input methods are wrapped per
-- instance. Nothing in src/colosseum/field is edited:
--
--   * the launcher's Online Hub: the pending action (LauncherHub.pending:
--     host / join / world) runs once the field is up; LauncherHub.poll keeps
--     the hub thread's status fresh while Colosseum plays
--   * the world session (ColoWorld) ticks every frame, whatever is open
--   * other players: ColoPresence ghosts in the field's 3D pass, name tags
--     and chat bubbles over them
--   * LINK: a row in the P*DA's entries (FieldPdaScreen.rows wrapped at run
--     time) and the L key on a keyboard; chat: T (typed line), pad LT /
--     the CHAT button (quick chat); A facing a player: the ask window
--   * the online windows (ui/online/colosseum/ColoScreens) over the field,
--     the field still moving underneath (Wes stands still while one is up)
--
-- Gate: Platform.online() (the same verdict OnlineGate uses for every game):
-- when online play is not available here, LINK says why and offers only
-- SETTINGS.

local CO = {}
CO.__index = CO

CO.PENDING_DELAY = 0.75     -- seconds on the field before a pending action runs
CO.LINK_M = 990001          -- the P*DA's LINK entry (not a disc message id)
CO.LINK_DESC_M = 990002
CO.LINK_LABEL = "Online Link"
CO.LINK_DESC = "Meet other trainers online: worlds, chat, your look."
CO.CHAT_LINES = 5
CO.CHAT_SECONDS = 10

local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

local function now() return love.timer.getTime() end

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum online: %s", msg) end)
end

local function CW() return require("src.colosseum.online.ColoWorld") end
local function Pres() return require("src.colosseum.online.ColoPresence") end
local function Screens() return require("src.ui.online.colosseum.ColoScreens") end
local function U() return require("src.ui.online.colosseum.ColoUi") end
local function Direct() return require("src.colosseum.online.ColoDirect") end
local function LinkScreens() return require("src.ui.online.colosseum.ColoLinkScreens") end

-- ------------------------------------------------------------------ install

function CO.install(host)
  if not host or host._coloOnline then return host and host._coloOnline end
  local self = setmetatable({ host = host, stack = {}, t = 0, fieldT = 0 }, CO)
  host._coloOnline = self
  CO.current = self
  require("src.colosseum.online.ColoCompat").register()
  -- round 2: invites / trades / link battles (ColoLink) come here
  CW().linkHandler = function(ev) return self:onLinkEvent(ev) end
  -- round 3: a direct link (no world) hands its session here too
  Direct().handler = function(ev) return self:startDirect(ev) end
  self:wrapHost()
  -- round 7: any pad (raw sticks too) / keyboard alone; click or tap a player to talk (ColoInput7)
  pcall(function() require("src.colosseum.online.ColoInput7").install(self) end)
  -- round 8: generic pads' stick clicks (raw 11 / 12) through PadInput41 (ColoInput8);
  -- Colosseum <-> Gen 3 players in one world (ColoCross8); dressing in slices (ColoDress8)
  pcall(function() require("src.colosseum.online.ColoInput8").install() end)
  pcall(function() require("src.colosseum.online.ColoCross8").install(self) end)
  pcall(function() require("src.colosseum.online.ColoDress8").install(self) end)
  -- round 9: why a link ended, Gen 3 visitors as the disc's GBA trainers, COLOSSEUM+ (ColoRound9)
  pcall(function() require("src.colosseum.online.ColoRound9").install(self) end)
  pcall(function() require("src.colosseum.online.ColoRound10").install(self) end) -- online r10: disc stage list, stacked bubbles, keep-alive in SaveQueue42's wait
  pcall(function() require("src.colosseum.online.ColoCoop11").install(self) end) -- online r11: CO-OP teams + co-op story battles
  self:wrapPda()
  pcall(function() require("src.online.discord.Discord").attachColo(self) end) -- upd1: Discord presence / invites / joins know Colosseum (and XD) is running
  log("installed")
  return self
end

function CO:wrapHost()
  local h = self.host
  local me = self
  local o = {}
  for _, k in ipairs({ "update", "draw", "keypressed", "textinput", "gamepadpressed", "gamepadaxis",
                       "touchpressed", "touchmoved", "touchreleased", "quit" }) do o[k] = h[k] end
  self.orig = o
  h.update = function(hh, dt)
    me:preUpdate(dt)
    if me:modal() then
      -- a window is up: the field keeps moving but Wes does not walk and the
      -- typed letters do not turn the camera
      local f = me:field()
      local kd = love.keyboard.isDown
      local saved = f and f.autoMove
      if f then f.autoMove = { 0, 0, 0, false } end
      love.keyboard.isDown = function() return false end
      local ok, err = pcall(o.update, hh, dt)
      love.keyboard.isDown = kd
      if f and f.autoMove and f.autoMove[3] == 0 then f.autoMove = saved end
      if not ok then error(err, 0) end
    else
      o.update(hh, dt)
    end
    me:postUpdate(dt)
  end
  h.draw = function(hh)
    o.draw(hh)
    local ok, err = pcall(me.drawOver, me)
    if not ok and not me.drawWarned then me.drawWarned = true; log("draw failed: %s", tostring(err)) end
  end
  h.keypressed = function(hh, key)
    if me:onKey(key) then return end
    return o.keypressed(hh, key)
  end
  h.textinput = function(hh, t)
    if me:onText(t) then return end
    return o.textinput(hh, t)
  end
  h.gamepadpressed = function(hh, j, b)
    if me:onPad(b) then return end
    return o.gamepadpressed(hh, j, b)
  end
  h.gamepadaxis = function(hh, j, a, v)
    me:onAxis(a, v)
    return o.gamepadaxis(hh, j, a, v)
  end
  h.touchpressed = function(hh, id, x, y)
    if me:onTouch(id, x, y) then return end
    return o.touchpressed(hh, id, x, y)
  end
  h.touchreleased = function(hh, id, x, y)
    if me.touchEaten and me.touchEaten[id] then me.touchEaten[id] = nil return end
    return o.touchreleased(hh, id, x, y)
  end
  h.quit = function(hh, ...)
    pcall(function() CW().leave() end)
    pcall(function() require("src.online.discord.Discord").leftGame("colo") end) -- upd1
    return o.quit(hh, ...)
  end
end

-- the field screen, when the app shows it
function CO:field()
  local app = self.host and self.host.game
  if not app then return nil end
  if app.mode == "field" and app.screen and app.screen.player then return app.screen end
  if app.screen and app.screen.player and app.screen.rec then return app.screen end
  return nil
end

function CO:world() return CW() end

-- ------------------------------------------------------------------ who I am

function CO:playerName(f)
  local O = require("src.colosseum.online.ColoOptions")
  local P = require("src.online.world.WorldProtocol")
  local shown = P.cleanName(O.online().displayName)
  if shown then return shown end
  f = f or self:field()
  local okN, N = pcall(function() return require("src.colosseum.field.FieldNames").get(f) end)
  local name = okN and N and N.player or nil
  return P.cleanName(name) or "WES"
end

function CO:ctx()
  if self.ctxObj then return self.ctxObj end
  local me = self
  local Look = require("src.colosseum.online.ColoLook")
  self.ctxObj = {
    name = require("src.ui.online.colosseum.ColoOnlineOptions").worldName(self:playerName()), -- round 6: MY NAME HIDDEN
    look = Look.wire(),
    pos = function()
      local f = me:field()
      if not f then return me.lastPos end
      local p = require("src.colosseum.online.ColoPos").ofField(f)
      if p then me.lastPos = p end
      return p or me.lastPos
    end,
  }
  return self.ctxObj
end

-- Platform.online(): nil when online play is open here, else why not
function CO:blocked()
  local ok, Platform = pcall(require, "src.core.Platform")
  if not (ok and Platform.online) then return nil end
  local okO, o = pcall(Platform.online)
  if okO and type(o) == "table" and o.available == false then
    return o.reason or "Online play isn't available on this device."
  end
  return nil
end

-- ------------------------------------------------------------------ actions

function CO:hostWorld()
  if self:blocked() then return false, self:blocked() end
  self.ctxObj = nil
  local s, why = CW().hostWorld(self:ctx(), {})
  if not s then self:say("Couldn't open a world:\n" .. tostring(why)) return false, why end
  self:note("Your world is open. Share the CODE row.")
  log("hosting a world")
  return true
end

function CO:joinWorld(code)
  if self:blocked() then return false, self:blocked() end
  self.ctxObj = nil
  local s, why = CW().joinWorld(self:ctx(), code)
  if not s then return false, why end
  self:note("Joining the world...")
  log("joining a world")
  return true
end

-- ------------------------------------------------------------------ direct links (round 3)

-- a code typed / pasted / handed over by the launcher: a world joins the
-- world, a session code (a friend's LINK > TRADE / BATTLE) links directly
function CO:enterCode(code)
  if self:blocked() then return false, self:blocked() end
  local okL, LH = pcall(require, "src.online.LauncherHub")
  local inv, what
  if okL then pcall(function() inv, what = LH.classify(code) end) end
  if what == "world" or (inv and inv.kind == "world") then
    local ok, why = self:joinWorld(code)
    if ok then self:openLink("code") end
    return ok, why
  end
  if what == "hub" then return false, "That is a Link Hub code: paste it in the launcher's JOIN FRIEND." end
  if what == "short" then return false, "Short codes (relay rooms) are not used by Colosseum." end
  return self:joinDirect(inv or code)
end

function CO:hostDirect(mode, format)
  if self:blocked() then return false, self:blocked() end
  if self.link then return false, "A link is already open." end
  self.ctxObj = nil
  local s, why = Direct().host(self:ctx(), mode, format)
  if not s then return false, why end
  if self.directScreen then self:pop(self.directScreen) end
  self.directScreen = self:push(LinkScreens().direct())
  log("hosting a direct %s", tostring(mode))
  return true
end

function CO:joinDirect(code)
  if self:blocked() then return false, self:blocked() end
  if self.link then return false, "A link is already open." end
  self.ctxObj = nil
  local s, why = Direct().join(self:ctx(), code)
  if not s then return false, why end
  if self.directScreen then self:pop(self.directScreen) end
  self.directScreen = self:push(LinkScreens().direct())
  log("joining a direct link")
  return true
end

function CO:cancelDirect()
  Direct().cancel()
  if self.directScreen then self:pop(self.directScreen); self.directScreen = nil end
end

-- the direct link is up: ColoLink takes it (the host's mode / format)
function CO:startDirect(ev)
  if self.link or not self:field() then error("busy") end
  if self.directScreen then self:pop(self.directScreen); self.directScreen = nil end
  -- the LINK menu under it closes (the link's windows take the screen)
  for i = #self.stack, 1, -1 do if self.stack[i].kind == "link" or self.stack[i].kind == "host" then table.remove(self.stack, i) end end
  if ev.mode == "battle" and ev.role == "host" then self.pendingFormat = ev.format or "double" end
  if ev.gen3 then return self:startGen3(ev) end -- round 5: a Gen 3 cartridge on the other end
  self:startLink(ev)
end

-- round 5: a trade with a Gen 3 cartridge game (ColoGen3Link speaks its link protocol)
function CO:startGen3(ev)
  local f = self:field()
  local G3 = require("src.colosseum.online.ColoGen3")
  local ctx, why = G3.ctxFromCache(function(p) return f.cache:loadLua(p) end)
  if not ctx then pcall(ev.channel.close, ev.channel); Direct().done(); self:say(tostring(why)) return end
  local name = self:playerName(f)
  ctx.ids = G3.myIds(f, name)
  local me = self
  local lines = {}
  do
    local Lobby = require("src.colosseum.online.ColoLobby")
    local t = Lobby.TEXT.shadowTrade
    local raw = t and self:discLineRaw(t[1], t[2])
    lines.shadowTrade = raw and Lobby.clean(raw) or nil
  end
  if ev.mode == "battle" then return self:startGen3Battle(ev, ctx, name) end -- round 6: a cartridge host's battle
  local link = require("src.colosseum.online.ColoGen3Link").new({
    channel = ev.channel, role = ev.role, name = name, peerHello = ev.hello, ctx = ctx, ids = ctx.ids, lines = lines,
    helloSent = ev.helloSent,
    party = function() return me:linkParty() end,
    save = function()
      local shop = f and f.scripts and f.scripts.shop
      -- round 9: off the frame (ColoRound9.saveShop: SaveQueue42's worker) - a 3-9 s save froze the world link
      if shop and shop.save then require("src.colosseum.online.ColoRound9").saveShop(shop) end
    end })
  self.link = link
  if self.waiting then self:pop(self.waiting); self.waiting = nil end
  self.linkScreen = self:push(LinkScreens().trade(link))
  log("gen 3 trade with %s (%s, %s)", tostring(link.peerName), tostring(ev.hello and ev.hello.game), tostring(ev.role))
end

-- round 6: a link battle hosted by a Gen 3 cartridge game (ColoGen3Battle joins
-- its host-authoritative battle; the game's own 3D scene shows it)
function CO:startGen3Battle(ev, ctx, name)
  local f = self:field()
  local BA = require("src.colosseum.battle.BattleApp")
  local d = f and BA.data(f)
  if not d then pcall(ev.channel.close, ev.channel); Direct().done(); self:say("The battle data is missing (import the disc again).") return end
  local LBm = require("src.colosseum.online.ColoLinkBattle")
  local GB = require("src.colosseum.online.ColoGen3Battle")
  local me = self
  local lines = {}
  do
    local Lobby = require("src.colosseum.online.ColoLobby")
    local t = Lobby.TEXT.shadowBattle
    local raw = t and self:discLineRaw(t[1], t[2])
    lines.shadowBattle = raw and Lobby.clean(raw) or nil
  end
  local function stats(m)
    local s = m.stats
    if type(s) ~= "table" or not s[1] then return nil end
    return { hp = s[1], atk = s[2], def = s[3], spa = s[4], spd = s[5], spe = s[6] }
  end
  local battle = { data = { moves = d.battle.moves, types = d.b18.types },
    src = function(m)
      return BA.src(d, m.species, m.level or 5, m.moves, { nature = m.nature, name = m.name, hp = m.hp, max = m.max,
        stats = stats(m), status = m.status, gender = m.gender })
    end }
  local link = GB.new({ channel = ev.channel, name = name, peerHello = ev.hello, helloSent = ev.helloSent, ctx = ctx,
    ids = ctx.ids, lines = lines, battle = battle, stage = LBm.defaultStage(d.b18.fields),
    peerModel = GB.peerModel(d.b18.models, ev.hello),
    party = function() return me:linkParty() end })
  link.opts.trainerModel = LBm.myModel(f, d)
  self.link = link
  if self.waiting then self:pop(self.waiting); self.waiting = nil end
  local BT = require("src.colosseum.battle.BattleText")
  local textCtx = { fight = d.fight, common = d.common, moveName = function(id) return BT.moveName(d.battle.moves, d.common, id) end }
  self.linkScreen = self:push(LinkScreens().battle(link, textCtx))
  log("gen 3 battle with %s (%s)", tostring(link.peerName), tostring(ev.hello and ev.hello.game))
end

function CO:leave()
  CW().leave()
  self:note(nil)
end

-- a Colosseum world on the launcher's hub (this device's own, or the
-- friend's it remembers): code, name
function CO:hubWorldCode()
  local okL, LH = pcall(require, "src.online.LauncherHub")
  if not okL then return nil end
  local okS, st = pcall(LH.status)
  local worlds = {}
  if okS and type(st) == "table" and LH.running() then
    -- (the thread's snapshot: hub.worlds = one per game, world = the first's)
    for _, w in ipairs((st.hub and st.hub.worlds) or st.worlds or {}) do worlds[#worlds + 1] = w end
    if #worlds == 0 and st.world then worlds[1] = st.world end
  end
  local okC, cfg = pcall(LH.config)
  local fr = okC and cfg and cfg.friend
  if fr then
    for _, w in ipairs(LH.hubWorlds(fr)) do worlds[#worlds + 1] = w end
  end
  local myGame = require("src.colosseum.online.ColoCompat").worldGame() -- hubw1: XD joins the hub's XD world
  for _, w in ipairs(worlds) do
    if w.code and (w.game == myGame or w.game == nil and #worlds == 1) then
      return w.code, w.name or "HUB"
    end
  end
  return nil
end

function CO:copyCode(code)
  if not code then return end
  local ok = love.system and love.system.setClipboardText and pcall(love.system.setClipboardText, code)
  self:note(ok and ("Copied " .. code) or ("Code: " .. code))
end

function CO:clipboard()
  if not (love.system and love.system.getClipboardText) then return nil end
  local ok, t = pcall(love.system.getClipboardText)
  return ok and type(t) == "string" and t or nil
end

-- a line under the open window, for a few seconds
CO.NOTE_SECONDS = 5
function CO:note(text) self.noteMsg, self.noteAt = text, now() end
function CO:noteText()
  if self.noteMsg and now() - (self.noteAt or 0) < CO.NOTE_SECONDS then return self.noteMsg end
  return nil
end

function CO:say(text)
  if text and require("src.colosseum.online.ColoCoopScene1").holdSay(self, text) then return end -- cpcoopscene1: never over a scene (held, shown when the field is free)
  if text then self:push(Screens().info("LINK", text)) end
end

function CO:lookChanged()
  local Look = require("src.colosseum.online.ColoLook")
  local look = Look.wire()
  if self.ctxObj then self.ctxObj.look = look end
  CW().setLook(look)
end

function CO:sound(what)
  local f = self:field()
  if not f then return end
  pcall(function()
    local MF = require("src.colosseum.field.FieldMenuFlow")
    local doc = MF.tables(f)
    local set = doc and doc.soundSets and doc.soundSets[MF.SOUND_SET] or nil
    local id = set and set[what] or 0
    if id and id > 0 then require("src.colosseum.ColosseumAudio").play(id, f.cache) end
  end)
end

-- ------------------------------------------------------------------ trades and link battles (round 2)


-- a line of the disc's own text (a room's text file in the cache), cleaned
function CO:discLine(id, file)
  local f = self:field()
  if not f then return nil end
  local ok, t = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/" .. tostring(file) .. ".lua")
  local s = ok and type(t) == "table" and t[id]
  if type(s) ~= "string" then return nil end
  s = s:gsub("\1[%z\2\3]", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""):gsub("  +", " ")
  return s
end

-- round 4: a line as the cache has it (control codes kept: ColoLobby / ColoTradeScene fill them)
function CO:discLineRaw(id, file)
  local f = self:field()
  if not f then return nil end
  self.textFiles = self.textFiles or {}
  local key = tostring(file)
  local t = self.textFiles[key]
  if t == nil or self.textField ~= f then
    if self.textField ~= f then self.textFiles, self.textField = {}, f end
    local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/" .. key .. ".lua")
    t = ok and type(v) == "table" and v or false
    self.textFiles[key] = t
  end
  local s = t and t[id]
  return type(s) == "string" and s or nil
end

-- ask a player (pid) to trade / battle; format for a battle; rules (round 4,
-- the lobby): { stage = battle-field row, lv = 50 | 100 }
function CO:invite(pid, name, mode, format, rules)
  local c = CW().client()
  if not (c and c.state == "in") then self:note("You're not in a world.") return false end
  if self.link then self:note("A link is already open.") return false end
  self.pendingFormat = mode == "battle" and (format or "double") or nil
  self.pendingRules = mode == "battle" and type(rules) == "table" and rules or nil
  if not c:invite(pid, mode) then self:note("You already asked someone.") return false end
  self.waiting = self:push(LinkScreens().waiting(name, mode))
  log("invite %s to %s", tostring(name), tostring(mode))
  return true
end

function CO:cancelInvite(scr)
  local c = CW().client()
  if c then pcall(c.cancelInvite, c) end
  self:pop(scr)
  self.waiting = nil
end

function CO:answerInvite(scr, ok)
  local c = CW().client()
  if c then pcall(c.answer, c, scr.iid, ok) end
  self:pop(scr)
  if ok then self:note(("Linking with %s..."):format(tostring(scr.name))) end
end

-- the party a link reads / writes, and the field's save
function CO:linkParty()
  local f = self:field()
  -- round 6: a member made since the field loaded (a snag, a gift) gets its values before it links
  if f then pcall(function() require("src.colosseum.online.ColoMake").ensureField(f, self:playerName(f)) end) end
  local shop = f and f.scripts and f.scripts.shop
  return shop and shop.st and shop.st.party or {}
end

function CO:startLink(ev)
  local f = self:field()
  local Link = require("src.colosseum.online.ColoLink")
  local Codec = require("src.colosseum.online.ColoMonCodec")
  local me = self
  local opts = { channel = ev.channel, mode = ev.mode, role = ev.role, name = self:playerName(f),
                 peerName = ev.peerName, party = function() return me:linkParty() end,
                 data = Codec.fieldData(f), format = self.pendingFormat }
  -- round 3: the escrow trade's ids (ColoEscrow)
  local okE, E = pcall(require, "src.colosseum.online.ColoEscrow")
  if okE then opts.playerId = E.playerId() end
  -- round 5: the OT's trainer id / secret id on the wire (ColoMonCodec tid / sid)
  pcall(function() local ids = require("src.colosseum.online.ColoGen3").myIds(f, opts.name); opts.tid, opts.sid = ids.tid, ids.sid end)
  opts.speciesName = function(sp)
    local okN, name = pcall(function()
      local d = require("src.colosseum.field.FieldParty").data(f)
      local row = d and d.species and d.species[sp]
      local common = f.cache:loadLua("data/generated/colosseum_text/common.lua")
      local s = row and common and common[row.n]
      return type(s) == "string" and (s:gsub("[%z\1-\31]", "")) or nil
    end)
    return okN and name or nil
  end
  opts.save = function()
    local shop = f and f.scripts and f.scripts.shop
    -- round 9: off the frame (ColoRound9.saveShop)
    if shop and shop.save then require("src.colosseum.online.ColoRound9").saveShop(shop) end
  end
  local textCtx
  if ev.mode == "battle" then
    local BA = require("src.colosseum.battle.BattleApp")
    local d = f and BA.data(f)
    if not d then pcall(ev.channel.close, ev.channel); self:say("The battle data is missing (import the disc again).") return end
    opts.battle = { data = { moves = d.battle.moves, types = d.b18.types },
                    src = function(p) return BA.src(d, p.sp, p.lv, p.mv, { nature = p.nat, name = p.nm, gender = p.gen }) end }
    -- round 3: the 3D scene's stage (the host's pick rides in c_rules) and this player's battle model
    local LBm = require("src.colosseum.online.ColoLinkBattle")
    opts.stage = LBm.defaultStage(d.b18.fields)
    -- round 4: the lobby's stage + level rule (the host's picks; the guest takes c_rules)
    local pr = self.pendingRules
    if pr and LBm.stageOk(d.b18.fields, pr.stage) then opts.stage = pr.stage end
    if pr and require("src.colosseum.online.ColoLobby").validLevel(pr.lv) then opts.lv = pr.lv end
    opts.trainerModel = LBm.myModel(f, d)
    opts.knownModel = function(a) return LBm.knownModel(d.b18.models, a) end
    local BT = require("src.colosseum.battle.BattleText")
    textCtx = { fight = d.fight, common = d.common, moveName = function(id) return BT.moveName(d.battle.moves, d.common, id) end }
  end
  -- round 4: the disc's own refusal lines (Battle Mode / trade menu text) where the cache has them
  do
    local Lobby = require("src.colosseum.online.ColoLobby")
    opts.lines = {}
    for _, k in ipairs({ "shadowBattle", "shadowTrade", "levelRule" }) do
      local t = Lobby.TEXT[k]
      local raw = self:discLineRaw(t[1], t[2])
      opts.lines[k] = raw and Lobby.clean(raw) or nil
    end
  end
  local link = Link.new(opts)
  self.link = link
  self.pendingFormat, self.pendingRules = nil, nil
  if self.waiting then self:pop(self.waiting); self.waiting = nil end
  local scr = ev.mode == "battle" and LinkScreens().battle(link, textCtx) or LinkScreens().trade(link)
  self.linkScreen = self:push(scr)
  log("link %s started (%s, with %s)", tostring(ev.mode), tostring(ev.role), tostring(ev.peerName))
end

-- round 3: the link battle in the game's own 3D battle scene (ColoLinkBattle
-- over FieldBattle18's field hook, as a story battle runs); false = keep the
-- 2D window (no battle data / the scene failed). scr = the 2D window to close.
CO.BATTLE_3D = true
function CO:battle3d(link, scr)
  local f = self:field()
  if not (CO.BATTLE_3D and f and link and link.b) or f.battle then return false end
  local LBm = require("src.colosseum.online.ColoLinkBattle")
  local me = self
  local okN, lb, why = pcall(LBm.new, f, link, {
    myModel = link.opts and link.opts.trainerModel, peerModel = link.peerModel,
    onDone = function(result, b) me:battle3dDone(result, b) end })
  if not (okN and lb) then log("3D link battle failed: %s", tostring(okN and why or lb)); return false end
  require("src.colosseum.field.FieldBattle18").hookField(f)
  f.battle = lb
  pcall(function() require("src.colosseum.battle.fx.Trans9").link(f, lb) end) -- fx r9: the battle transition for a link battle
  self.linkBattle = lb
  if scr then self:pop(scr) end
  self.linkScreen = nil
  log("link battle in the 3D scene (stage %s, %s)", tostring(lb.stageName), lb.mirror and "guest view" or "host view")
  return true
end

function CO:battle3dDone(result, lb)
  local f = self:field()
  if f and f.battle == lb then f.battle = nil end
  pcall(lb.release, lb)
  local link = self.link
  local LBm = require("src.colosseum.online.ColoLinkBattle")
  local r = link and link.result or result
  local text = LBm.RESULT_TEXT[r] or LBm.RESULT_TEXT.cancelled
  if link and link.why and r ~= "won" and r ~= "lost" then text = link.why end
  if link then pcall(link.close, link) end
  self.link, self.linkBattle = nil, nil
  Direct().done()
  self.lastLinkBattle = { result = r, turns = lb.stats and lb.stats.turns, verified = link and link.verified, desync = link and link.desync }
  self:push(Screens().info("LINK BATTLE", text))
  log("link battle over: %s", tostring(r))
end

function CO:closeLink(scr)
  local link = self.link
  if link and link.phase ~= "over" then link:cancel("The other player left.") end
  if link then pcall(link.close, link) end
  self.link = nil
  Direct().done() -- round 3: a direct link's session ends with its link
  self:pop(scr)
  self.linkScreen = nil
end

-- ColoWorld's link events (invite / answer / withdrawn / session)
function CO:onLinkEvent(ev)
  if ev.kind == "invite" then
    local c = CW().client()
    if self.link or not self:field() then
      if c then pcall(c.answer, c, ev.iid, false) end
      return
    end
    -- pt_o1: a trade / battle invite that lands as Wes starts a talk / scene (the busy flag is debounced: the host's busy
    -- gate can miss it) waits until the field is free; the invite's own TTL (w_withdrawn) still takes it back
    local CS1 = require("src.colosseum.online.ColoCoopScene1")
    if CS1.PT_O1 and not CS1.mayOpen(self, self:field()) then self._ptInv = self._ptInv or {}; self._ptInv[#self._ptInv + 1] = ev; return end
    self:push(LinkScreens().invite(ev))
  elseif ev.kind == "withdrawn" then
    for i = #(self._ptInv or {}), 1, -1 do if self._ptInv[i].iid == ev.iid then table.remove(self._ptInv, i) end end -- pt_o1
    for i = #self.stack, 1, -1 do
      local s = self.stack[i]
      if s.kind == "invite" and s.iid == ev.iid then table.remove(self.stack, i) end
    end
    self:note("The invite was taken back.")
  elseif ev.kind == "answer" then
    if not ev.ok then
      if self.waiting then self:pop(self.waiting); self.waiting = nil end
      self.pendingFormat = nil
      local why = ev.reason == "busy" and "is busy right now." or "said no."
      if ev.reason == "mods differ" then why = "plays with other gameplay mods: you can trade, but not battle." end -- onlmods1; onlmods2: COLOSSEUM+ vs the original now battle (original rules), only other mods differ here
      self:say(("%s %s"):format(tostring(CW().client() and CW().client():nameOf(ev.to) or "They"), why))
    end
  elseif ev.kind == "session" then
    if self.link or not ev.channel then
      if ev.channel then pcall(ev.channel.close, ev.channel) end
      return
    end
    -- round 8: a Gen 3 member of the world on the other end (ColoCross8 runs the cartridge handshake)
    local okX, took = pcall(function() return require("src.colosseum.online.ColoCross8").takeSession(self, ev) end)
    if okX and took then return end
    self:startLink(ev)
  end
end

-- ------------------------------------------------------------------ the window stack

function CO:push(scr)
  self.stack[#self.stack + 1] = scr
  if scr.typing and love.keyboard.setTextInput then pcall(love.keyboard.setTextInput, true) end
  return scr
end

function CO:pop(scr)
  for i = #self.stack, 1, -1 do
    if self.stack[i] == scr or scr == nil then table.remove(self.stack, i); break end
  end
  local top = self:top()
  if not (top and top.typing) and love.keyboard.setTextInput then pcall(love.keyboard.setTextInput, false) end
end

function CO:top() return self.stack[#self.stack] end
function CO:modal() local t = self:top() return t ~= nil and t.modal end

function CO:openLink(from)
  for _, s in ipairs(self.stack) do if s.kind == "link" then return s end end
  return self:push(Screens().link(from))
end

-- ------------------------------------------------------------------ the field is free?

function CO:fieldFree(f)
  if not f then return false end
  if f.battle then return false end -- round 3: a (link) battle is on screen
  if f.bag and f.bag.ui then return false end
  if f.events and f.events.blocksMove and f.events:blocksMove() then return false end
  if f._ev34 then return false end
  if f._nuzPanel and not f._nuzPanel.closed then return false end -- online r11: the NUZLOCKE agent's RUN MODES / run panels hold the field
  if f._plusTyping then return false end -- assets1: the COLOSSEUM+ editor's library search box takes the letters (L, T)
  local sh = f.scripts and f.scripts.shop
  if sh and sh.ui then return false end -- (FieldShop: ui while a mart / PC / heal is up)
  local cut = f.scripts and f.scripts.cut
  if cut and cut.drivesPlayer and cut:drivesPlayer(true) then return false end
  local CS1 = require("src.colosseum.online.ColoCoopScene1") -- pt_o1: a scene's watch (Wes hidden by the scene, a fade, a + camera shot) holds the field for EVERY online window / key (a co-op invite, L / T / Y, a tap on a player)
  if CS1.PT_O1 and CS1.watching(f) then return false end
  return true
end

-- ------------------------------------------------------------------ per frame

function CO:preUpdate(dt)
  self.t = self.t + (dt or 0)
  local okL, LH = pcall(require, "src.online.LauncherHub")
  if okL then pcall(LH.poll) end
  local f = self:field()
  if f ~= self.lastField then
    self.lastField = f
    self.fieldT = 0
    if f then Pres().attach(f) end
    -- round 3: a trade journal entry a crash left half-applied is applied to the party (idempotent)
    if f then pcall(function()
      local E = require("src.colosseum.online.ColoEscrow")
      local party = self:linkParty()
      if #E.load().trades > 0 and E.repairAll(party, require("src.colosseum.online.ColoMonCodec").fieldData(f)) then
        local shop = f.scripts and f.scripts.shop
        if shop and shop.save then shop:save() end
        log("trade journal applied to the party")
      end
    end) end
    -- round 6: members the port made get the game's personality / IVs / EVs (ColoMake; saved once)
    if f then pcall(function()
      local n = require("src.colosseum.online.ColoMake").ensureField(f, self:playerName(f))
      if n > 0 then log("ColoMake: %d party members given personality / IVs", n) end
    end) end
  end
  if f then self.fieldT = self.fieldT + (dt or 0) end
  -- the launcher's pending action, once the field has settled
  if okL and f and self.fieldT > CO.PENDING_DELAY and LH.pending() then self:runPending(LH) end
  CW().tick()
  Direct().tick()
end

function CO:postUpdate(dt)
  local f = self:field()
  local c = CW().client()
  if f then
    local members = c and c.state == "in" and CW().membersIn(require("src.colosseum.online.ColoPos").roomOf(f)) or {}
    local ok, err = pcall(Pres().update, f, members, dt)
    if not ok and not self.presWarned then self.presWarned = true; log("presence: %s", tostring(err)) end
    -- round 7: MY LOOK on Wes himself (COLOSSEUM OPTIONS > WES WEARS, default off)
    local okS, errS = pcall(require("src.colosseum.online.ColoSelfLook").step, f, dt)
    if not okS and not self.selfWarned then self.selfWarned = true; log("self look: %s", tostring(errS)) end
    local okR1, errR1 = pcall(require("src.colosseum.online.ColoRide1").step, f, dt) -- cpride1: MY LOOK on the road's bike
    if not okR1 and not self.ride1Warned then self.ride1Warned = true; log("ride look: %s", tostring(errR1)) end
    local okL1, errL1 = pcall(require("src.colosseum.online.ColoLiftView1").step, f, dt) -- pt_o1: the partner's lift ride opens / closes the capsule doors here too
    if not okL1 and not self.lift1Warned then self.lift1Warned = true; log("lift view: %s", tostring(errL1)) end
  end
  pcall(function() require("src.colosseum.online.ColoBusy").step(self, c) end) -- onlinebusy1: talk / scene / menu / battle = BUSY to the others
  local isIn = c ~= nil and c.state == "in"
  if isIn and not self.wasIn then
    self:note(("Joined %s."):format(tostring(c.world and c.world.name or "the world")))
  end
  self.wasIn = isIn
  local top = self:top()
  if top and top.update then top.update(top, self, dt) end
  -- a trade / battle keeps reading its channel under another window
  if self.link and top ~= self.linkScreen then pcall(self.link.update, self.link) end
  -- a world notice (kicked, closed, an invite we turned down) as a window
  -- (held while a battle is on screen: the battle says how its link ended)
  local CS1 = require("src.colosseum.online.ColoCoopScene1") -- cpcoopscene1: world / link notices wait while a scene / talk holds the field
  CS1.flush(self, function(t) self:push(Screens().info("LINK", t)) end)
  if self._ptInv and self._ptInv[1] and not self:top() and CS1.mayOpen(self, f) then -- pt_o1: a held trade / battle invite, once free
    local ev = table.remove(self._ptInv, 1)
    if self.link then local c0 = CW().client(); if c0 then pcall(c0.answer, c0, ev.iid, false) end else self:push(LinkScreens().invite(ev)) end
  end
  local note = not (f and f.battle) and CS1.mayOpen(self, f) and CW().popNotice() or nil
  if note then self:push(Screens().info("LINK", note)) end
  local dnote = not (f and f.battle) and CS1.mayOpen(self, f) and Direct().popNotice() or nil
  if dnote then
    if self.directScreen then self:pop(self.directScreen); self.directScreen = nil end
    self:push(Screens().info("LINK", dnote))
  end
  self:pdaLabels(f)
  -- round 5: the counter's camera while its windows are up (ColoLobbyCam)
  if f then pcall(function()
    local LC = require("src.colosseum.online.ColoLobbyCam")
    local open = false
    for _, w in ipairs(self.stack) do if w.lobby then open = true end end
    if open and self.lobbyNpc then LC.apply(f, self.lobbyNpc) else LC.release(f) end
  end) end
end

-- round 5: LINK > GO TO THE LOBBY / LEAVE THE LOBBY (ColoLobbyTrip)
function CO:goLobby()
  local f = self:field()
  local Trip = require("src.colosseum.online.ColoLobbyTrip")
  local me = self
  -- onlinebusy1: already in the hall: the counter becomes the lobby's in place
  if Trip.hereOffer and Trip.hereOffer(f) then
    Trip.enterHere(f)
    self:note("PYRITE COLOSSEUM's counter takes link entries. (LINK: LEAVE THE LOBBY)")
    return true
  end
  local trip, why = Trip.go(f, function() me:note("Back where you were.") end)
  if not trip then self:say("You can't go to the lobby now. (" .. tostring(why) .. ")") return false end
  self:note("To PYRITE COLOSSEUM's counter. (LINK: LEAVE THE LOBBY)")
  log("lobby trip from %s", tostring(trip.from))
  return true
end

function CO:leaveLobby()
  local ok, why = require("src.colosseum.online.ColoLobbyTrip").back(self:field())
  if not ok then self:note(tostring(why)) end
  return ok
end

function CO:runPending(LH)
  local a = LH.pending()
  LH.setPending(nil)
  if type(a) ~= "table" then return end
  log("launcher pending action: %s", tostring(a.kind))
  if a.kind == "world" then
    if a.relay then CW().nextJoinRelay = a.relay end -- upd6: a Discord invite's relay room
    local ok, why = self:joinWorld(a.code)
    if not ok then self:say("Can't join that world:\n" .. tostring(why)) else self:openLink("launcher") end
  elseif a.kind == "host" then
    -- round 3: HOST WITH FRIENDS > JUST PLAY NOW: a world, or a trade / battle code (no world)
    self:openLink("launcher")
    self:push(LinkScreens().host(true))
  elseif a.kind == "join" then
    -- round 3: a world code joins the world; a trade / battle (session) code links directly
    local ok, why = self:enterCode(a.code)
    if not ok then self:say("Can't use that code:\n" .. tostring(why)) end
  end
end

-- ------------------------------------------------------------------ input

local PADMAP = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", start = "start" }
local KEYMAP = { up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right" }

function CO:onKey(key)
  local top = self:top()
  if top then
    if top.key and top.key(top, self, key) then return true end
    if top.typing then return true end
    local b = KEYMAP[key] or (AK[key] and "a") or (BK[key] and "b") or nil
    if b and top.button then top.button(top, self, b) end
    return true
  end
  local f = self:field()
  if not (f and self:fieldFree(f)) then return false end
  -- a player in front + A: the ask window (before the NPC talk)
  if AK[key] and CW().isIn() then
    local g = self:ghostInFront(f)
    if g then self:push(Screens().ask(g.pid, g.name)); return true end
    -- round 4: Pyrite Colosseum's counter takes link entries while in a world (ColoLobby)
    local okL, took = pcall(function() return require("src.colosseum.online.ColoLobby").tryTalk(self, f) end)
    if okL and took then return true end
  end
  if key == "t" and CW().isIn() then self:push(Screens().chat()); return true end
  if key == "l" then self:openLink("key"); return true end
  return false
end

function CO:onText(t)
  local top = self:top()
  if top then
    if top.typing and top.text then top.text(top, self, t) end
    return true
  end
  return false
end

function CO:onPad(b)
  local top = self:top()
  if top then
    local m = PADMAP[b]
    if m and top.button then top.button(top, self, m) end
    return true
  end
  local f = self:field()
  if not (f and self:fieldFree(f)) then return false end
  if b == "a" and CW().isIn() then
    local g = self:ghostInFront(f)
    if g then self:push(Screens().ask(g.pid, g.name)); return true end
    local okL, took = pcall(function() return require("src.colosseum.online.ColoLobby").tryTalk(self, f) end)
    if okL and took then return true end
  end
  return false
end

-- LT (an axis on most pads) opens quick chat, on the press only
function CO:onAxis(a, v)
  if a ~= "triggerleft" then return end
  local down = (v or 0) > 0.6
  if down and not self.ltDown and not self:top() and CW().isIn() and self:fieldFree(self:field()) then
    self:push(Screens().quick())
  end
  self.ltDown = down
end

function CO:ghostInFront(f)
  local okE, E = pcall(require, "src.colosseum.field.FieldEvents")
  local reach = 20
  local angle = 60
  if okE and E.TALK_REACH then reach = (f.player.radius or 4) * 2 + E.TALK_REACH end
  if okE and E.TALK_ANGLE then angle = E.TALK_ANGLE end
  local g, gd = Pres().facing(f, reach, angle)
  if not g then return nil end
  -- an NPC nearer in front still wins (the story first)
  local npc = f.events and f.events.facingNpc and f.events:facingNpc()
  if npc then
    local dx, dz = npc.x - f.player.x, npc.z - f.player.z
    if math.sqrt(dx * dx + dz * dz) < gd then return nil end
  end
  if require("src.colosseum.online.ColoCoopScene1").yieldA(f) then return nil end -- cpcoopscene1: the story first (an NPC faced at any distance, a press-A / item spot in reach)
  return g
end

-- touch: the open window first (its rows), then the CHAT / LINK pills
function CO:onTouch(id, x, y)
  local top = self:top()
  self.touchEaten = self.touchEaten or {}
  if top then
    self.touchEaten[id] = true
    if top.tap and self.lastCtx then
      local sx, sy = U().toSpace(self.lastCtx, x, y)
      top.tap(top, self, sx, sy)
    end
    return true
  end
  for _, b in ipairs(self.pills or {}) do
    if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then
      self.touchEaten[id] = true
      b.fn()
      return true
    end
  end
  return false
end

-- ------------------------------------------------------------------ the P*DA's LINK entry

-- FieldPdaScreen.rows lists the P*DA's entries (the disc's window 0x72);
-- the wrap adds LINK before Cancel, one slot further down (the slots are
-- 56 units apart in the game's layout). The entry draws its text through
-- the field's GameWindows label (wrapped below for the two ids).
function CO:wrapPda()
  local okP, PdaS = pcall(require, "src.colosseum.field.FieldPdaScreen")
  if not okP or type(PdaS) ~= "table" or PdaS._coloOnline then return end
  local origRows = PdaS.rows
  if type(origRows) ~= "function" then return end
  PdaS._coloOnline = origRows
  PdaS.DESC = PdaS.DESC or {}
  PdaS.DESC[CO.LINK_M] = CO.LINK_DESC_M
  PdaS.rows = function(W, flags, ...)
    local out = origRows(W, flags, ...)
    local ok = pcall(CO.addLinkRow, out, PdaS)
    if not ok then return out end
    return out
  end
end

function CO.addLinkRow(out, PdaS)
  if type(out) ~= "table" or #out == 0 then return end
  for _, r in ipairs(out) do if r.m == CO.LINK_M then return end end
  local cancelIx = #out
  for i, r in ipairs(out) do if r.m == PdaS.CANCEL then cancelIx = i end end
  local last = out[#out]
  local gap = 56
  if #out >= 2 then gap = math.max(20, (out[#out].base or 0) - (out[#out - 1].base or 0)) end
  local cancel = out[cancelIx]
  local link = { el = cancel.el, m = CO.LINK_M, link = true }
  table.insert(out, cancelIx, link)
  -- the entries from LINK on move one slot down
  local base0 = out[1].base or 0
  for k, r in ipairs(out) do
    if k >= cancelIx then
      r.base = (k == cancelIx) and cancel.base or (out[k - 1].base + gap)
      r.y = r.base - (PdaS.LIFT or 6)
      r.slot = k
    end
  end
  local _ = base0 and last
end

-- the field's GameWindows labels for the two LINK ids, and the A press on
-- the entry (the bag's instance keypressed: the P*DA's own handler would
-- say "no mail yet")
function CO:pdaLabels(f)
  if not f or self.pdaField == f then return end
  local okW, GW = pcall(require, "src.colosseum.field.GameWindows")
  local W = okW and GW.get(f) or nil
  if W and not W._coloLink then
    local orig = W.label
    W._coloLink = true
    W.label = function(w, id, ...)
      if id == CO.LINK_M then return CO.LINK_LABEL end
      if id == CO.LINK_DESC_M then return CO.LINK_DESC end
      return orig(w, id, ...)
    end
  end
  local bag = f.bag
  if bag and not bag._coloLink then
    bag._coloLink = true
    local me = self
    local origKey = bag.keypressed
    bag.keypressed = function(b, key, ...)
      local u = b.ui
      local ps = u and u.kind == "pda" and u.pda
      if ps and ps.phase == "page" and not u.page and AK[key] then
        local sel = u.sel or ps.sel
        local r = ps.rows and ps.rows[sel or 0]
        if r and r.m == CO.LINK_M then
          ps.sel = sel
          me:openLink("pda")
          return true
        end
      end
      return origKey(b, key, ...)
    end
  end
  if W and W._coloLink and bag and bag._coloLink then self.pdaField = f end
end

-- ------------------------------------------------------------------ drawing

function CO:drawOver()
  local f = self:field()
  if not f then return end
  local L = f.layout and f:layout()
  if not L then return end
  local Ui = U()
  local ctx = Ui.begin(f, L)
  self.lastCtx = ctx
  local ok, err = pcall(function()
    local c = CW().client()
    -- (not over the field menu / P*DA / a talk, even with a LINK window up)
    local free = self:fieldFree(f)
    -- round 5: and on a ride (Event34's train: the others ride with Wes, tags by the event camera)
    local riding = f._ev34 ~= nil and not (f.bag and f.bag.ui) and not f.battle
    -- cpride1: riding a C+ road hides the field's Wes (the bike carries him) - not a reason to hide the others' tags
    -- (and the ride's own lock makes fieldFree false: on the bike the tags show unless a window / talk / battle is up)
    local ev = f.events
    local onBike = require("src.colosseum.online.ColoRide1").riding(f) and not f.battle and not (f.bag and f.bag.ui)
      and not (ev and (ev.box or ev.choiceBox)) and not self:modal()
    local hid = f.playerHidden; pcall(function() hid = require("src.colosseum.online.ColoCoopScene1").sceneHidden(f) end) -- pt_o1: first person (OutpostFirst16) keeps the others' name tags
    if c and c.state == "in" and (free or riding or onBike) and (not hid or onBike) then self:drawTags(ctx, f, L, c) end
    if c and free then self:drawChatLog(ctx, c) end
    if free then self:drawStatus(ctx, c) else
      self.pills = {}
      local HP = package.loaded["src.colosseum.plus.outpost.OutpostHudPos"]; if HP and HP.noPills then HP.noPills() end -- hud4
    end
    local top = self:top()
    if top and top.draw then top.draw(top, self, ctx) end
  end)
  Ui.finish(ctx)
  if not ok then error(err, 0) end
end

-- round 6: COLOSSEUM OPTIONS changed (the world name: the next world joined)
function CO:optionsChanged()
  self.ctxObj = nil
  if CW().current() then self:note("Your name changes the next time you join a world.") end
end

function CO:drawTags(ctx, f, L, c)
  local Ui = U()
  local g = love.graphics
  local tagsOn = require("src.ui.online.colosseum.ColoOnlineOptions").tagsOn() -- round 6: NAME TAGS OFF keeps the bubbles
  for _, t in ipairs(Pres().tags(f, L, c)) do
    local x, y = Ui.toSpace(ctx, t.x, t.y)
    local name = tostring(t.name or "?")
    local scale = 0.8
    local w = Ui.textWidth(ctx, name, scale) + 16
    local lh = Ui.lineHeight(ctx, scale)
    if tagsOn then
      g.setColor(0, 0, 0, 0.55)
      g.rectangle("fill", x - w / 2, y - lh - 4, w, lh + 4, 6, 6)
      Ui.text(ctx, name, x - w / 2, y - lh - 2, t.busy and Ui.DIM or Ui.GREEN, { align = "center", w = w, scale = scale })
    end
    local bubble = t.bubble or (t.emote and ("(" .. t.emote .. ")"))
    if bubble then
      -- up to two lines (a chat line is at most 60 characters)
      local lines = Ui.wrap(ctx, bubble, 300, scale)
      if #lines > 2 then lines = { lines[1], Ui.fit(ctx, table.concat(lines, " ", 2), 300, scale) } end
      local bw = 0
      for _, l in ipairs(lines) do bw = math.max(bw, Ui.textWidth(ctx, l, scale)) end
      bw = bw + 22
      local bh = #lines * lh + 8
      local by = y - lh - 14 - bh
      g.setColor(1, 1, 1, 0.92)
      g.rectangle("fill", x - bw / 2, by, bw, bh, 8, 8)
      g.polygon("fill", x - 6, by + bh, x + 6, by + bh, x, by + bh + 7)
      for i, l in ipairs(lines) do
        Ui.text(ctx, l, x - bw / 2, by + 3 + (i - 1) * lh, { 0.1, 0.12, 0.16, 1 }, { align = "center", w = bw,
                                                                                       scale = scale, shadow = { 0, 0, 0, 0 } })
      end
    end
  end
  g.setColor(1, 1, 1, 1)
end

function CO:drawChatLog(ctx, c)
  local Ui = U()
  local Chat = require("src.online.world.Chat")
  local lines = c.log:recent(CO.CHAT_LINES, c:now(), CO.CHAT_SECONDS)
  if #lines == 0 then return end
  local x0, _, x1, y1 = Ui.space(ctx)
  local scale = 0.85
  local lh = Ui.lineHeight(ctx, scale) + 2
  local w = math.min(560, x1 - x0 - 40)
  local h = #lines * lh + 14
  local y = math.min(480, y1) - 150 - h
  local g = love.graphics
  g.setColor(0, 0, 0, 0.45)
  g.rectangle("fill", x0 + 16, y, w, h, 8, 8)
  for i, e in ipairs(lines) do
    local col = e.kind == "chat" and Ui.WHITE or Ui.GOLD
    if e.kind == "chat" and e.pid == c.you then col = Ui.GREEN end
    Ui.text(ctx, Ui.fit(ctx, Chat.format(e), w - 24, scale), x0 + 28, y + 7 + (i - 1) * lh, col, { scale = scale })
  end
end

-- the corner pill: ONLINE n players / CHAT / LINK (touch targets)
function CO:drawStatus(ctx, c)
  local Ui = U()
  self.pills = {}
  do local HP = package.loaded["src.colosseum.plus.outpost.OutpostHudPos"]; if HP and HP.noPills then HP.noPills() end end -- hud4
  local x0, y0, x1 = Ui.space(ctx)
  local g = love.graphics
  local scale = 0.8
  local y = math.max(y0, 0) + 8
  local x = x1 - 12
  local items = {}
  if c and c.state == "in" then
    local n = 0
    for _ in pairs(c.members) do n = n + 1 end
    items[#items + 1] = { text = ("ONLINE %d"):format(n), col = Ui.GREEN }
    items[#items + 1] = { text = "CHAT", col = Ui.WHITE, fn = function() self:push(Screens().quick()) end }
  elseif c then
    items[#items + 1] = { text = "CONNECTING", col = Ui.GOLD }
  end
  local touchy = love.touch and #love.touch.getTouches() > 0 or (love.system.getOS() == "Android" or love.system.getOS() == "iOS")
  if touchy or c then
    items[#items + 1] = { text = "LINK", col = Ui.GOLD, fn = function() self:openLink("pill") end }
  end
  -- round 7: each pill names its pad / keyboard way too (nothing here is touch-only)
  local dev = self.lastDevice
  if dev == "pad" or dev == "key" then
    for _, it in ipairs(items) do
      -- coordinator 2026-12-18 (user): triggers only zoom; quick chat is L3, LINK is R3
      if it.text == "CHAT" then it.text = dev == "pad" and "L3 CHAT" or "Y CHAT"
      elseif it.text == "LINK" then it.text = dev == "pad" and "R3 LINK" or "L LINK" end
    end
  end
  if self:top() then return end
  -- hud4 (ROADS-16: with touch controls up the row sat under the R button in landscape): the row as a whole goes where
  -- outpost/OutpostHudPos.pillRow finds it clear of every touch control (no touch controls: the old place)
  do
    local okH, HP = pcall(require, "src.colosseum.plus.outpost.OutpostHudPos")
    if okH and type(HP) == "table" and HP.pillRow and #items > 0 then
      do -- townfit2 (HUD-4: the portrait LINK pill was a 35x13 px target): with touch controls up the pills grow to >= 30 px tall on screen
        local okS, sr = pcall(Ui.toScreen, ctx, 0, 0, 10, Ui.lineHeight(ctx, scale) + 8)
        -- small2 (SMALL-FIXES-2: with a pad / keys in phone portrait the row was 53x13 px, its text unreadable): a portrait
        -- screen grows the pills the same way whatever the input
        local portrait = love.graphics.getHeight() > love.graphics.getWidth() -- small2
        if self.touchPills ~= false and (portrait or (HP.touchLayout and HP.touchLayout())) and okS and sr and sr.h > 0 and sr.h < 30 then scale = math.min(scale * 2.5, scale * 30 / sr.h) end -- townfit2 / small2
      end
      local rw, rh = 0, Ui.lineHeight(ctx, scale) + 8
      for _, it in ipairs(items) do rw = rw + Ui.textWidth(ctx, it.text, scale) + 20 end
      rw = rw + 8 * (#items - 1)
      local r = Ui.toScreen(ctx, x - rw, y + 40, rw, rh)
      -- (the overlay's own live layout when there is one: vanilla Colosseum's profile, not only the + one)
      local lay = HP.touchLayout and HP.touchLayout()
      if lay then
        local I13 = package.loaded["src.colosseum.front.Input13"]
        local okL, live = pcall(function() return I13.current.touch:layout() end)
        if okL and type(live) == "table" and live.r then lay = live end
      end
      local okP, nx, ny = pcall(HP.pillRow, r.x, r.y, r.w, r.h, ctx.s, lay or false)
      if okP and nx then
        local sx, sy = Ui.toSpace(ctx, nx, ny)
        x, y = sx + rw, sy - 40
      end
    end
  end
  for i = #items, 1, -1 do
    local it = items[i]
    local w = Ui.textWidth(ctx, it.text, scale) + 20
    local h = Ui.lineHeight(ctx, scale) + 8
    x = x - w
    g.setColor(0, 0, 0, 0.55)
    g.rectangle("fill", x, y + 40, w, h, 8, 8)
    Ui.text(ctx, it.text, x, y + 44, it.col, { align = "center", w = w, scale = scale })
    if it.fn then
      local r = Ui.toScreen(ctx, x, y + 40, w, h)
      do local HP = package.loaded["src.colosseum.plus.outpost.OutpostHudPos"]; if HP and HP.tapRect then r = HP.tapRect(r) or r end end -- townfit2: a finger-sized tap rect with touch controls up (drawn pill unchanged)
      r.fn = it.fn
      self.pills[#self.pills + 1] = r
    end
    x = x - 8
  end
end

-- MY LOOK's preview: the chosen row's model, turning, in its own canvas
function CO:drawLookPreview(rowId, colour, sr, parts)
  local f = self:field()
  if not f or not sr or sr.w < 16 or sr.h < 16 then return end
  local g = love.graphics
  local cw, ch = math.floor(sr.w), math.floor(sr.h)
  if not self.pv or self.pv:getWidth() ~= cw or self.pv:getHeight() ~= ch then
    self.pv = g.newCanvas(cw, ch, { dpiscale = 1 })
  end
  local row = f:character(rowId)
  local rec = row and row.name and f:modelRec(row.name, "field_common")
  if not rec then return end
  local Actor = require("src.colosseum.field.FieldActor")
  local okM, m = pcall(Actor.model, f, rec)
  if not (okM and m and m.mesh) then return end
  -- round 2: the per-part colours (ColoPresence.dressed: the same proxy the ghosts wear)
  local LP = require("src.colosseum.online.ColoLookParts")
  local key = rec.file .. "|" .. LP.signature(parts)
  -- look-fix 1: dressed straight through for the rows on screen NOW, never a
  -- queued result for older rows (src/colosseum/online/ColoLookFix1.lua)
  local LF = require("src.colosseum.online.ColoLookFix1")
  if not self.pvActor or self.pvKey ~= key or self.pvModels ~= f.models or LF.previewStale(self, f, m, key) then
    local worn, tint, why = LF.previewDress(f, m, parts)
    self.pvActor = Actor.new(worn, row, 0, 0, 0, 0)
    self.pvKey, self.pvModels, self.pvTint = key, f.models, tint
    LF.noteResult(self, key, why)
  end
  colour = colour or self.pvTint
  local a = self.pvActor
  a.facing = (now() * 40) % 360
  a:setRole("idle")
  a:update(love.timer.getDelta())
  local MM = require("src.colosseum.render.ModelMesh")
  local hgt = math.max(10, a.height or 17)
  local view = MM.lookAt(0, hgt * 0.6, hgt * 2.6, 0, hgt * 0.5, 0)
  local vp = MM.mul4(MM.perspective(math.rad(35), cw / ch, 1, 400), view)
  g.push("all")
  g.setCanvas({ self.pv, depth = true })
  g.clear(0.08, 0.12, 0.14, 1, true, 1)
  if colour then g.setColor(colour[1], colour[2], colour[3], 1) else g.setColor(1, 1, 1, 1) end
  pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  -- the preview lands in screen space (outside the 640 space transform)
  g.push("all")
  g.origin()
  g.setColor(1, 1, 1, 1)
  g.draw(self.pv, sr.x, sr.y)
  g.pop()
end

return CO
