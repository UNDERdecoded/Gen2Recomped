-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: SHADOW RAIDS - the RAID BEACON and its panels (COLOSSEUM_PLUS.md 19.42m).
--   * the RAID BEACON (a prop + trigger in a room; quests/raid.lua `beacon`: p.raidBeacon()) opens the LOBBY: today's boss
--     (RaidState.bossFor(DAYNIGHT's game day)), the SNAG RULE (ONE SNAGS / PURIFIED FOR EACH), the seats; CALL TEAM (in an
--     online world with a co-op team: the mates get the RAID CALL), START (alone: two AI partners), CANCEL;
--   * a mate's RAID CALL panel: JOIN / NO (25 s);
--   * the battle (plus/raid/RaidBattle) for every seat; a seat whose own battle ended before the raid did WATCHES the raid
--     (the RESULT panel in its live mode) until the host's last state;
--   * the RESULT panel: won / lost, every seat's damage (the MVP marked), this player's rewards - BP into the Hall's
--     points, items into the bag, the PURIFIED REWARD (the boss's species, ordinary, Lv 40, once per species) or the SNAG
--     CHANCE (three seeded throws; caught = the Shadow joins the party / the PC with its + Shadow id) - CLOSE.
-- Pad / keys / touch through plus/ui/PlusPanels (dpad + A / B, arrows + Enter / Esc, taps on the buttons).

local RS = require("src.colosseum.plus.raid.RaidState")
local RN = require("src.colosseum.plus.raid.RaidNet")
local RB = require("src.colosseum.plus.raid.RaidBattle")
local Panels = require("src.colosseum.plus.ui.PlusPanels")

local M = {}
M.stats = { lobbies = 0, starts = 0, results = 0, snags = 0, pure = 0, invites = 0, joined = 0 }
M.ui = nil       -- { kind = "lobby" | "invite" | "result", sel, rects, t }
M.ctx = nil      -- { f, store, content } (the field the raid runs on)
M.flags = {}     -- (no + store: the flags kept here)

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local SNDK = { [0x44] = "open", [0x45] = "close", [0x41] = "cursor", [0x47] = "refuse", [0x3CA] = "decide" }
local function sound(id) pcall(function() local f = M.ctx and M.ctx.f; require("src.colosseum.plus.outpost.OutpostSkin").sound(f, SNDK[id] or id) end) end -- legends32: the front end's menu sounds (OutpostSkin.SND)

-- ---- the context: the + session's field / store / content (or a harness's) ---------------------------------------------
function M.context()
  if M.forceCtx then return M.forceCtx end
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local sess = B and B.active
  local okF, f = pcall(function() return sess and sess.field and sess.field:field() end)
  local content
  pcall(function() content = sess and sess.field and sess.field.content end)
  return { f = okF and f or nil, store = sess and sess.store, content = content }
end
local function flag(k) local st = M.ctx and M.ctx.store; if st then return st:flag(k) and true or false end return M.flags[k] == true end
local function setFlag(k) local st = M.ctx and M.ctx.store; if st then st:setFlag(k, true); st.dirty = true else M.flags[k] = true end end

function M.day()
  local ok, R = pcall(require, "src.colosseum.plus.research.Research")
  if ok and R.dayIndex then return R.dayIndex() end
  return math.floor(os.time() / 86400)
end
function M.myName()
  local ok, n = pcall(function() return require("src.colosseum.online.ColoOptions").online().displayName end)
  return ok and n and tostring(n):upper():sub(1, 12) or "WES"
end
RN.myName = M.myName
RN.busy = function()
  local f = M.context().f
  return not f or f.battle ~= nil or (f.events and (f.events.box or f.events.choiceBox)) and true or false
end

-- the boss's own max HP (the party formula of the field: no IVs, same on every machine)
function M.bossHp(f, bossId)
  local b = RS.BY_ID[bossId]
  local ok, m = pcall(function() return require("src.colosseum.field.FieldParty").member(f, b.species, b.level) end)
  return ok and m and m.max or 230
end

-- ---- open the lobby (the beacon) ------------------------------------------------------------------------------------------
function M.openLobby(ctx)
  M.ctx = ctx or M.context()
  if RN.session then return false end
  local boss = RS.bossFor(M.day())
  RN.openLobby(boss.id, "one", M.myName(), RS.mix(os.time(), math.floor(now() * 1000)))
  M.ui = { kind = "lobby", sel = 1, rects = {}, t = 0 }
  M.stats.lobbies = M.stats.lobbies + 1
  sound(0x44)
  return true
end
function M.isOpen() return M.ui ~= nil end
function M.close() M.ui = nil end

-- the buttons of the lobby (by state)
function M.lobbyButtons()
  local out = {}
  local lb = RN.lobby
  if not lb then return out end
  out[#out + 1] = { id = "rule", label = "SNAG RULE: " .. (lb.rule == "one" and "ONE SNAGS (MVP)" or "PURIFIED FOR EACH") }
  if #RN.mates() > 0 then out[#out + 1] = { id = "call", label = lb.called and "CALL AGAIN" or "CALL MY CO-OP TEAM" } end
  local nj = #RN.lobbyJoined()
  out[#out + 1] = { id = "start", label = nj > 0 and ("START THE RAID (%d)"):format(nj + 1) or "START (AI PARTNERS)" }
  out[#out + 1] = { id = "cancel", label = "CANCEL" }
  return out
end

-- start this player's battle for the session
function M.startBattle(sess)
  local ctx = M.ctx or M.context()
  M.ctx = ctx
  local f = ctx.f
  if not f then return false, "no field" end
  if f.battle then M.pendingBattle = sess; return false, "busy" end
  local spec = RB.spec(sess.r.boss, {})
  local PB = require("src.colosseum.plus.PlusBattle")
  local ok, err = PB.start(f, spec, function(result) M.battleDone(sess, result) end, { store = ctx.store, content = ctx.content })
  if not ok then
    RN.log("battle start failed: %s", tostring(err))
    M.pendingBattle = sess
    M.startErr = tostring(err)
    return false, err
  end
  M.pendingBattle = nil
  local app = f.battle
  RB.attach(app, sess)
  -- the battle ticks the raid's wire too
  local oU = app.update
  app.update = function(self, dt) pcall(RN.tick); return oU(self, dt) end
  sess.battleAt = now()
  M.stats.starts = M.stats.starts + 1
  return true
end
RN.onStart = function(sess)
  M.ui = nil
  M.startBattle(sess)
end

function M.battleDone(sess, result)
  sess.myResult = result
  sess.battleOver = true
  M.ui = { kind = "result", sel = 1, rects = {}, t = 0 }
  M.stats.results = M.stats.results + 1
end

-- ---- rewards (once, when the raid's state is final) -------------------------------------------------------------------------
function M.applyRewards(sess)
  if sess.rewarded then return sess.rewards end
  local r = sess.r
  if r.state == "fight" then return nil end
  local b = RS.BY_ID[r.boss]
  local f = M.ctx and M.ctx.f
  local shop = f and f.scripts and f.scripts.shop
  local out = RS.rewards(r, sess.seat, { hasSnag = flag("shadow.snag_" .. b.sh), hadPure = flag("raid.pure_" .. b.id) })
  local st = M.ctx and M.ctx.store
  if out.bp > 0 and st then st:setVar("bt.bp", (tonumber(st:var("bt.bp")) or 0) + out.bp); st.dirty = true end
  for _, it in ipairs(out.items) do if shop then pcall(shop.add, shop, it.id, it.n) end end
  local function give(m)
    local party = shop and shop.st and shop.st.party
    if not (m and party) then return nil end
    if #party >= 6 then shop.st.box19 = shop.st.box19 or {}; shop.st.box19[#shop.st.box19 + 1] = m; pcall(shop.save, shop); return "pc" end
    party[#party + 1] = m
    pcall(shop.save, shop)
    return "party"
  end
  if out.pure then
    local okM, m = pcall(function() return require("src.colosseum.field.FieldParty").member(f, b.species, RS.PURE_LEVEL) end)
    if okM and m then
      pcall(function() require("src.colosseum.field.Gift26").fill(f, m) end)
      out.pureWhere = give(m)
      setFlag("raid.pure_" .. b.id)
      M.stats.pure = M.stats.pure + 1
    end
  end
  if out.snag then
    local k, rolls = RS.snagRolls(r, sess.seat)
    out.snagAt, out.rolls = k, rolls
    if k then
      local okM, m = pcall(function() return require("src.colosseum.field.FieldParty").member(f, b.species, b.level) end)
      if okM and m then
        pcall(function() require("src.colosseum.field.Gift26").fill(f, m) end)
        local okI, id = pcall(function() return require("src.colosseum.plus.PlusShadow").idOf(b.sh) end)
        m.shadow = okI and id or nil
        m.ball = 4
        out.snagWhere = give(m)
        setFlag("shadow.snag_" .. b.sh)
        M.stats.snags = M.stats.snags + 1
      end
    end
  end
  pcall(function() local R = require("src.colosseum.plus.research.Research"); if st and r.state == "won" then R.event(st, "raid_win", nil, 1) end end)
  sess.rewards, sess.rewarded = out, true
  return out
end

-- ---- input ----------------------------------------------------------------------------------------------------------------
local function lobbyPress(id)
  local lb = RN.lobby
  if not lb then M.close(); return end
  if id == "rule" then lb.rule = lb.rule == "one" and "all" or "one"; sound(0x41)
  elseif id == "call" then local n = RN.callTeam(); M.note = n > 0 and ("RAID CALL sent to %d team mate(s)."):format(n) or "No team mate to call."; sound(0x44)
  elseif id == "start" then
    local f = (M.ctx and M.ctx.f) or M.context().f
    local sess = RN.start(M.bossHp(f, lb.boss))
    if not sess then sound(0x47) end
  elseif id == "cancel" then RN.cancelLobby("cancelled"); M.close(); sound(0x45) end
end
local function resultDone()
  local sess = RN.session
  if sess and sess.r.state == "fight" then return false end
  if sess and not sess.rewarded then M.applyRewards(sess) end
  local snagging = sess and sess.rewards and sess.rewards.snag and not M.snagShown
  if snagging then M.snagShown = true; M.ui.snagT = 0; return false end
  RN.finish()
  M.close()
  M.snagShown = nil
  return true
end

function M.act(a)
  local ui = M.ui
  if not ui then return end
  if ui.kind == "lobby" then
    local bt = M.lobbyButtons()
    if a == "up" then ui.sel = (ui.sel - 2) % #bt + 1; sound(0x41)
    elseif a == "down" then ui.sel = ui.sel % #bt + 1; sound(0x41)
    elseif (a == "left" or a == "right") and bt[ui.sel] and bt[ui.sel].id == "rule" then lobbyPress("rule")
    elseif a == "a" then if bt[ui.sel] then lobbyPress(bt[ui.sel].id) end
    elseif a == "b" then lobbyPress("cancel") end
  elseif ui.kind == "invite" then
    if a == "left" or a == "right" or a == "up" or a == "down" then ui.sel = ui.sel == 1 and 2 or 1; sound(0x41)
    elseif a == "a" then RN.answer(ui.sel == 1); M.close(); M.stats.joined = M.stats.joined + (ui.sel == 1 and 1 or 0)
    elseif a == "b" then RN.answer(false); M.close() end
  elseif ui.kind == "result" then
    if a == "a" or a == "b" then resultDone() end
  end
end
function M.touch(x, y)
  local ui = M.ui
  if not ui then return end
  for i, r in pairs(ui.rects or {}) do
    if Panels.inside(r, x, y) then
      ui.sel = i
      M.act("a")
      return
    end
  end
end

-- a mate's RAID CALL arrives
RN.onInvite = function(iv)
  M.ctx = M.ctx or M.context()
  if M.ui then return end
  M.ui = { kind = "invite", sel = 1, rects = {}, t = 0, iv = iv }
  M.stats.invites = M.stats.invites + 1
  sound(0x44)
end

-- ---- drawing (legends32: BUILD r3's game-styled kit, outpost/OutpostSkin - the disc's window box, striped header, cards,
-- buttons, selection outline, pointing hand and menu font by reference; the same ids / colours as BUILD's and SUMMON's) ----
local function Sk() return require("src.colosseum.plus.outpost.OutpostSkin") end
local VIO = { 0.78, 0.55, 1, 1 }
local function fieldOf() return M.ctx and M.ctx.f end

-- the window: dim the view, the box sliding in, the header -> x, y, w, h, sc, the content's top
local function frame(L, w, h, title)
  local K = Sk()
  local g = love.graphics
  local f = fieldOf()
  local vx, vy, vw, vh
  if L and L.view then vx, vy, vw, vh = K.safe(L, 8) else vx, vy = 8, 8; vw, vh = g.getWidth() - 16, g.getHeight() - 16 end
  local ww, hh = math.min(vw, w), math.min(vh, h)
  local sc = math.min(ww / w, hh / h)
  local ui = M.ui
  ui.t = (ui.t or 0) + ((love.timer and love.timer.getDelta and love.timer.getDelta()) or 0.016)
  local off = K.slide(ui.t, 40)
  local x, y = vx + (vw - ww) / 2, vy + (vh - hh) / 2 + off
  g.setColor(0, 0, 0, 0.45); g.rectangle("fill", L and L.view.x or 0, L and L.view.y or 0, L and L.view.w or g.getWidth(), L and L.view.h or g.getHeight()); g.setColor(1, 1, 1, 1)
  K.window(f, x, y, ww, hh, ui.t)
  local hb = 34 * sc
  K.header(f, x + 10 * sc, y + 10 * sc, ww - 20 * sc, hb, title, sc) -- (the kit insets the title past the header art's swoosh)
  return x, y, ww, hh, sc, y + 20 * sc + hb
end
-- a column of buttons; the selected one gets the outline + the hand
local function buttons(rects, list, sel, x, y, w, h, gap, sc)
  local K = Sk()
  local f = fieldOf()
  for i, b in ipairs(list) do
    local r = K.button(f, x, y + (i - 1) * (h + gap), w, h, b.label, sc * 0.85, i == sel, b.dim)
    rects[i] = r
    if i == sel then K.outline(f, r[1] - 2, r[2] - 2, r[3] + 4, r[4] + 4); K.hand(f, r[1] - 2, r[2] + r[4] / 2, sc) end
  end
end

function M.drawLobby(L)
  local K = Sk()
  local f = fieldOf()
  local lb = RN.lobby
  if not lb then return end
  local ui = M.ui
  local x, y, w, h, sc, top = frame(L, 560, 420, "RAID BEACON")
  local b = RS.BY_ID[lb.boss]
  local tx = x + 22 * sc
  K.text(f, ("TODAY'S SHADOW:  SHADOW %s  Lv %d"):format(b.name, b.level), tx, top, { color = VIO, scale = sc * 0.95 })
  local lh = K.lineH(f, sc * 0.78)
  K.text(f, "1-4 trainers fight it together: one HP pool, round by round. A new Shadow answers every game day.", tx, top + lh * 1.4, { color = K.COL.dim, scale = sc * 0.72, w = w - 44 * sc, fit = true })
  -- the seats as cards
  local sy = top + lh * 3
  K.text(f, "SEATS", tx, sy, { color = K.COL.gold, scale = sc * 0.82 }); sy = sy + lh * 1.2
  local seats = { { lb.name, "HOST", K.COL.text } }
  for _, j in ipairs(RN.lobbyJoined()) do seats[#seats + 1] = { j.name, "JOINED", K.COL.green } end
  if #seats == 1 then
    seats[#seats + 1] = { require("src.colosseum.PlayerName").fix(RS.AI_NAMES[1]), "AI PARTNER (if nobody joins)", K.COL.dim }
    seats[#seats + 1] = { RS.AI_NAMES[2], "AI PARTNER (if nobody joins)", K.COL.dim }
  end
  for pid, a in pairs(lb.asked) do if not lb.joined[pid] then seats[#seats + 1] = { RN.nameOf(pid), a.no and "DECLINED" or "CALLED...", a.no and K.COL.red or K.COL.gold } end end
  local cw, ch = (w - 44 * sc - 8 * sc) / 2, 30 * sc
  for i, st in ipairs(seats) do
    if i > 6 then break end
    local cx = tx + ((i - 1) % 2) * (cw + 8 * sc)
    local cy = sy + math.floor((i - 1) / 2) * (ch + 6 * sc)
    K.card(f, cx, cy, cw, ch, false, st[3] == K.COL.dim)
    K.text(f, st[1], cx + 10 * sc, cy + (ch - K.lineH(f, sc * 0.78)) / 2, { scale = sc * 0.78 })
    K.text(f, st[2], cx, cy + (ch - K.lineH(f, sc * 0.62)) / 2, { scale = sc * 0.62, align = "right", w = cw - 10 * sc, color = st[3] })
  end
  -- the buttons
  local bt = M.lobbyButtons()
  ui.rects = {}
  local bh, gap = 30 * sc, 6 * sc
  local by = y + h - (#bt * (bh + gap)) - 12 * sc
  buttons(ui.rects, bt, ui.sel, tx, by, w - 44 * sc, bh, gap, sc)
  if M.note then K.text(f, M.note, tx, by - lh * 1.2, { color = K.COL.gold, scale = sc * 0.72 }) end
end

function M.drawInvite(L)
  local K = Sk()
  local f = fieldOf()
  local ui = M.ui
  local iv = ui.iv
  if not iv or not RN.invite then M.close(); return end
  local x, y, w, h, sc, top = frame(L, 480, 230, "RAID CALL")
  local b = RS.BY_ID[iv.boss]
  local tx = x + 22 * sc
  local lines = K.wrap(f, ("%s is calling the team to a SHADOW RAID against SHADOW %s (%s)."):format(iv.name, b and b.name or "?", iv.rule == "all" and "purified for each" or "one snags"), w - 44 * sc, sc * 0.8)
  local lh = K.lineH(f, sc * 0.8)
  for k, ln in ipairs(lines) do K.text(f, ln, tx, top + (k - 1) * lh, { scale = sc * 0.8 }) end
  local left = math.max(0, RN.CALL_WAIT - (now() - iv.at))
  K.text(f, ("Answer within %d s"):format(math.ceil(left)), tx, top + (#lines + 0.3) * lh, { color = K.COL.gold, scale = sc * 0.72 })
  ui.rects = {}
  local bw, bh = (w - 52 * sc) / 2, 32 * sc
  local by = y + h - bh - 14 * sc
  for k, lab in ipairs({ "JOIN", "NO" }) do
    local r = K.button(f, tx + (k - 1) * (bw + 8 * sc), by, bw, bh, lab, sc * 0.9, ui.sel == k, false)
    ui.rects[k] = r
    if ui.sel == k then K.outline(f, r[1] - 2, r[2] - 2, r[3] + 4, r[4] + 4); K.hand(f, r[1] - 2, r[2] + r[4] / 2, sc) end
  end
end

function M.drawResult(L)
  local K = Sk()
  local f = fieldOf()
  local g = love.graphics
  local ui = M.ui
  local sess = RN.session
  if not sess then M.close(); return end
  local r = sess.r
  local b = RS.BY_ID[r.boss]
  local title = r.state == "won" and "RAID CLEARED!" or (r.state == "lost" and "THE RAID FAILED" or "YOUR TEAM FIGHTS ON...")
  local x, y, w, h, sc, top = frame(L, 600, 450, title)
  local tx = x + 22 * sc
  local lh = K.lineH(f, sc * 0.78)
  K.text(f, ("SHADOW %s    ROUND %d / %d    POOL %d / %d"):format(b.name, math.min(r.round, RS.MAX_ROUNDS), RS.MAX_ROUNDS, r.hp, r.hpMax), tx, top, { color = VIO, scale = sc * 0.8 })
  -- the damage table: one card per seat
  local mvp = RS.mvp(r)
  local maxD = 1
  for i = 1, #r.seats do maxD = math.max(maxD, r.total[i] or 0) end
  local ty = top + lh * 1.5
  local cw, ch = w - 44 * sc, 26 * sc
  for i, seat in ipairs(r.seats) do
    local d = r.total[i] or 0
    K.card(f, tx, ty, cw, ch, false, seat.ai)
    local nm = seat.name .. (seat.ai and (seat.gone and "  (left, AI)" or "  (AI)") or "")
    K.text(f, nm, tx + 10 * sc, ty + (ch - lh) / 2, { scale = sc * 0.78, color = i == sess.seat and K.COL.gold or K.COL.text, w = cw * 0.36, fit = true })
    if r.state == "won" and i == mvp then K.text(f, "MVP", tx + cw * 0.36, ty + (ch - lh) / 2, { scale = sc * 0.78, color = K.COL.gold }) end
    local bx, bw2, bh2 = tx + cw * 0.46, cw * 0.4, 9 * sc
    local by = ty + (ch - bh2) / 2
    g.setColor(0.04, 0.07, 0.08, 0.9); g.rectangle("fill", bx, by, bw2, bh2, 3, 3)
    g.setColor(VIO); g.rectangle("fill", bx, by, bw2 * d / maxD, bh2, 3, 3)
    g.setColor(K.COL.edge); g.setLineWidth(1); g.rectangle("line", bx, by, bw2, bh2, 3, 3); g.setColor(1, 1, 1, 1)
    K.text(f, tostring(d), bx + bw2 + 8 * sc, ty + (ch - lh) / 2, { scale = sc * 0.78 })
    ty = ty + ch + 4 * sc
  end
  ty = ty + 6 * sc
  ui.rects = {}
  if r.state == "fight" then
    local msg = sess.myResult == "lost" and "Your POKeMON are out - watching the raid until it ends." or "Waiting for the raid's last round..."
    K.text(f, msg, tx, ty, { color = K.COL.dim, scale = sc * 0.78, w = cw, fit = true })
    pcall(RN.tick)
    return
  end
  local out = M.applyRewards(sess)
  K.text(f, "YOUR REWARDS", tx, ty, { color = K.COL.gold, scale = sc * 0.85 }); ty = ty + lh * 1.3
  local shop = f and f.scripts and f.scripts.shop
  local function iname(id) local ok, n = pcall(function() return shop and shop:itemName(id) end); return ok and n and tostring(n) or ("item " .. id) end
  local parts = { out.bp .. " BP" }
  for _, it in ipairs(out.items) do parts[#parts + 1] = iname(it.id) .. (it.n > 1 and (" x" .. it.n) or "") end
  K.text(f, table.concat(parts, "   "), tx + 8 * sc, ty, { scale = sc * 0.78, w = cw, fit = true }); ty = ty + lh * 1.4
  if out.pure then
    K.text(f, ("PURIFIED REWARD: %s (Lv %d) joins %s."):format(b.name, RS.PURE_LEVEL, out.pureWhere == "pc" and "the PC" or "your party"), tx + 8 * sc, ty, { color = K.COL.green, scale = sc * 0.78 }); ty = ty + lh * 1.3
  end
  if out.snag then
    if ui.snagT then
      ui.snagT = ui.snagT + ((love.timer and love.timer.getDelta and love.timer.getDelta()) or 0.016)
      local per = 1.6
      local shown = math.min(#out.rolls, math.floor(ui.snagT / per) + 1)
      for k = 1, shown do
        local caught = out.snagAt == k
        local done = ui.snagT > k * per - 0.4
        local dots = string.rep(".", math.min(3, math.floor((ui.snagT - (k - 1) * per) * 3)))
        K.text(f, ("THROW %d: the SNAG BALL shakes%s %s"):format(k, dots, done and (caught and "GOTCHA!" or "it broke free!") or ""), tx + 8 * sc, ty, { scale = sc * 0.78, color = (caught and done) and K.COL.green or K.COL.text })
        ty = ty + lh * 1.15
        if caught then break end
      end
      local last = out.snagAt or #out.rolls
      if ui.snagT > last * per then
        K.text(f, out.snagAt and ("SHADOW %s was snagged! (%s)"):format(b.name, out.snagWhere == "pc" and "sent to the PC" or "in your party")
          or ("SHADOW %s fled back into the beacon's light."):format(b.name), tx + 8 * sc, ty + 4 * sc, { scale = sc * 0.82, color = out.snagAt and K.COL.green or K.COL.red })
      end
    else
      K.text(f, "You dealt the most damage: the SNAG CHANCE is yours!", tx + 8 * sc, ty, { color = K.COL.gold, scale = sc * 0.8 })
    end
  end
  local rw = sess.rewards
  buttons(ui.rects, { { label = (rw and rw.snag and not ui.snagT) and "THROW" or "OK" } }, 1, x + w - 172 * sc, y + h - 44 * sc, 150 * sc, 30 * sc, 0, sc)
  if sess.note then K.text(f, sess.note, tx, y + h - 34 * sc, { color = K.COL.dim, scale = sc * 0.66, w = w - 220 * sc, fit = true }) end
end
function M.draw(s, f, L)
  local ui = M.ui
  if not ui then return end
  if ui.kind == "lobby" then M.drawLobby(L)
  elseif ui.kind == "invite" then M.drawInvite(L)
  elseif ui.kind == "result" then M.drawResult(L) end
end

-- every frame from the field panels: the wire, a member's pending battle, an invite that expired
function M.tick()
  pcall(RN.tick)
  if M.pendingBattle and RN.session == M.pendingBattle and not RN.busy() then M.startBattle(M.pendingBattle) end
  if M.ui and M.ui.kind == "invite" and not RN.invite then M.ui = nil end
  if M.ui and M.ui.kind == "lobby" and not RN.lobby and not RN.session then M.ui = nil end
end

Panels.register({ id = "raid_den", isOpen = M.isOpen, act = M.act, touch = M.touch, draw = M.draw, tick = M.tick })
return M
