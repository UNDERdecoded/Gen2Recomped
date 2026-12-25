-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 41 (XD-MENUS, -- xd41m): THE TRAINER BATTLE'S TEXT.
--
-- Dolphin (kit xd/open1 k1, battle 224): "SPY NAPS / would like to battle!", "SPY NAPS sent out TEDDIURSA!".
-- The port drew "NAPS / wants to battle!" and "NAPS sent out ...".
--   * THE LINE: fight 20301 = class (code 0x22) + " " + name (code 0x23) + "\n would like to battle!" (the engine's
--     Colosseum id 30317, mapped here). 20302 "<name> wants to battle!" is the classless form; kept when a trainer
--     has no class name.
--   * THE CLASS: the deck trainer row's +0x05 byte (the low byte of the import's `class` u16; +0x04 is the Shadow slot
--     mask, xd6). The class table (common_rel, 0x0C a row: u32 name id, u32, u16 payout - in Dolphin's RAM at
--     0x80B27804, row c = class c) names class c with common message 7000 + c - 3 for every row 4 .. 50 (rows 0 .. 3
--     name 0). Checked: GREEVIL class 4 = GRAND MASTER, ARDOS class 6 = CIPHER ADMIN, NAPS (battle 224) class 16 = SPY.
--     RECONSTRUCTED: the rule is read from the RAM rows (contiguous ids), not imported (the table is not in cache 28;
--     see PLAN "For the next cache bump").
--   * THE NAME in the other lines (code 0x25: "sent out", the win line): class + name, as Dolphin's "SPY NAPS sent out".

local M = {}

M.ON = true
M.WOULD, M.WANTS = 30317, 30318
M.XD_WOULD = 20301
M.CLASS_BASE, M.CLASS_FIRST, M.CLASS_LAST = 7000 - 3, 4, 50
M.stats = { named = 0, plain = 0 }

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

-- (pure) the class byte of a deck trainer row's `class` u16
function M.classOf(row)
  local c = row and tonumber(row.class)
  return c and c % 256 or nil
end

-- (pure) the class's name message id (nil = none)
function M.classNameId(c, classes)
  if c and type(classes) == "table" then -- xd46m: cache 29 READS the class table (xd_battle4 classes[c].name, slot 0x804E8954 +0x06)
    local r = classes[c]
    if r then return (tonumber(r.name) or 0) ~= 0 and r.name or nil end
  end
  if not c or c < M.CLASS_FIRST or c > M.CLASS_LAST then return nil end
  return M.CLASS_BASE + c
end

-- the class name for a deck trainer row through the common text (nil = none)
function M.className(common, row, classes)
  local id = M.classNameId(M.classOf(row), classes) -- xd46m: the read table first (cache 29), the rule without it
  local s = id and common and common[id]
  if type(s) ~= "string" then return nil end
  s = clean(s):gsub("^%s+", ""):gsub("%s+$", "")
  return s ~= "" and s or nil
end

-- THE CLASS FORMS of the send-out lines: XD's fight table has them beside the classless ones (Dolphin k1 545: "SPY NAPS /
-- sent out TEDDIURSA!" = 20304, not 20307 "<name> sent out / TEDDIURSA!"). Engine id -> the class form's XD id.
M.CLASS_FORM = { [30323] = 20304, [30324] = 20305, [30326] = 20306 }
-- (pure) a class form's text with its class / name codes (0x22 " " 0x23) as the one name code 0x25 (= class + name)
function M.asName(s)
  if type(s) ~= "string" then return s end
  return (s:gsub("\1\" \1#", "\1%%"))
end
function M.classLines(self)
  local ctx = self.ctx
  local base = ctx and ctx.fight
  if not base then return end
  ctx.fight = setmetatable({}, { __index = function(_, id)
    local x = M.CLASS_FORM[id]
    if x then local s = base[x]; if type(s) == "string" then return M.asName(s) end end
    return base[id]
  end })
end

-- xd42m: A BATTLE LINE THAT WAITS. A fight line ending in code 0x6D ("\1m": 20358 "sent to the PC", the wild "fled" /
-- "was defeated" lines, KRANE's 20484 / 20485) holds its printed page with the arrow until A (Dolphin k1: KRANE's pages);
-- every other line keeps BattleApp's timed advance (Dolphin k1 545 / 871 / 914: "sent out", "?! What is that?" show no
-- arrow and go on by themselves). WAIT_CAP: a give-up so no harness can soft-lock (the game has none).
M.WAIT_ON, M.WAIT_CAP = true, 20
function M.waits(raw) return type(raw) == "string" and (raw:find("\1m%s*$") ~= nil or (M.WAIT49 and raw:find("\1[\2\3]%s*$") ~= nil)) end
-- xd49m: the EXP / level / move lines end in 0x03 or 0x02 and wait for A too (Dolphin l49c .. l49g, l49n: "gained EXP. Points!",
-- "grew to", "is trying to learn", "can't learn more than four", "forgot", "And...", "learned", "did not learn" all held until A);
-- the arrow shows on the 0x03 (and 0x6D) pages only ("gained" / "forgot" show it, "trying" / "four" / "learned" do not).
M.WAIT49 = true
function M.arrowOf(raw) return type(raw) == "string" and (raw:find("\1m%s*$") ~= nil or (M.WAIT49 and raw:find("\1\3%s*$") ~= nil)) end
function M.installWait(self)
  if self._xd42w or not M.WAIT_ON then return end
  self._xd42w = true
  local BA = require("src.colosseum.battle.BattleApp")
  self.eventDone = function(me, e, dt)
    if e and e.t == "msg" and not e.done and me.msg then
      if e.w42 == nil then
        local okR, raw = pcall(function() return me.ctx and me.ctx.fight and me.ctx.fight[e.id] end)
        e.w42 = okR and M.waits(raw) or false
        e.a49 = okR and M.arrowOf(raw) or false -- xd49m
      end
      if e.w42 then
        local m = me.msg
        m.t = m.t + dt
        if math.floor(m.t * BA.TYPE_SPEED) >= #(m.text or "") then
          m.full, m.arrow41 = true, e.a49 and true or nil -- xd49m: the arrow on 0x03 / 0x6D pages only
          m.hold = (m.hold or 0) + dt
          return m.skip == true or m.hold >= M.WAIT_CAP
        end
        return false
      end
    end
    return BA.eventDone(me, e, dt)
  end
end

-- xd41s: THE WILD BATTLE'S LINE (XdBattle opts.wild: the POKe SPOT's battle 9). XD's fight text 20470 = "A wild
-- <code 0x16> appeared!"; the port queued the trainer line 30318 with an empty name ("wants to battle!"). The queue's
-- "wants" line becomes 20470 with the wild POKeMON's name. RECONSTRUCTED: the code 0x16 value = the species name.
M.WILD_LINE = 20470
function M.wildName(self, foe)
  local s2 = self and self.b and self.b.sides and self.b.sides[2]
  local m = s2 and s2.party and s2.party[1] or (foe and foe.party and foe.party[1])
  return m and (m.name or (m.src and m.src.name)) or nil
end
function M.wildIntro(self, foe)
  local name = M.wildName(self, foe)
  if not name then return false end
  local n = 0
  for _, e in ipairs(self.queue or {}) do
    if e.t == "msg" and e.id == M.WANTS then
      e.id = M.WILD_LINE
      e.vars = e.vars or {}
      e.vars[0x16] = name
      n = n + 1
    end
  end
  -- xd42s: no " sent out GLIGAR!" in a wild battle (Dolphin spb3: "A wild GLIGAR appeared!" -> "Go! EEVEE!"; the port
  -- queued the trainer's SENT1 / SENT2 line with an empty name)
  local BA = require("src.colosseum.battle.BattleApp")
  for i = #(self.queue or {}), 1, -1 do
    local e = self.queue[i]
    if e.t == "msg" and (e.id == BA.TEXT.SENT1 or e.id == BA.TEXT.SENT2) then table.remove(self.queue, i); M.stats.wildSent = (M.stats.wildSent or 0) + 1 end
  end
  return n > 0
end

-- XdBattle.new: the class into the names and the intro line (the queue's first "wants" line)
function M.apply(self, foe)
  if self and self.queue then pcall(M.installWait, self) end -- xd42m: lines ending \1m wait for A (wild battles too)
  if M.ON and self and self.xdWild then pcall(M.wildIntro, self, foe) end -- xd41s: a POKe SPOT battle opens on fight 20470 "A wild <species> appeared!", not "wants to battle!"
  if not (M.ON and self and foe and foe.row) or self.xdWild then return false end
  local XB = require("src.xd.XdBattle")
  XB.FIGHT_IDS[M.WOULD] = M.XD_WOULD
  local cls = M.className(self.d and self.d.common, foe.row, self.d and self.d.xd and self.d.xd.classes) -- xd46m
  if not cls then M.stats.plain = M.stats.plain + 1; return false end
  local name = self.foeName or foe.name or ""
  self.xd41Class, self.xd41Name = cls, name
  self.foeName = cls .. " " .. name
  for _, e in ipairs(self.queue or {}) do
    if e.t == "msg" and e.id == M.WANTS then
      e.id = M.WOULD
      e.vars = e.vars or {}
      e.vars[0x22], e.vars[0x23], e.vars[0x25] = cls, name, self.foeName
    elseif e.t == "msg" and e.vars and e.vars[0x25] == name then
      e.vars[0x25] = self.foeName
    end
  end
  if self.b and self.b.sides and self.b.sides[2] then self.b.sides[2].name = self.foeName end
  M.classLines(self)
  M.stats.named = M.stats.named + 1
  return true
end

-- xd46m: THE OPENING SIM BATTLE (row kind XB.SIM_KIND) goes straight to the first command in Dolphin (XD-OPENING's
-- open1 r40_sbs_sim_lab "sim: battle start"): no arena fly-over / "ORRE COLOSSEUM" banner (Xd17Battle's
-- wzx_colo_intro_*), no "would like to battle!", no send-out lines. RECONSTRUCTED: the rule is read off the frames
-- (the game's sim flow is not traced); the appear events stay (both POKeMON stand out at the start).
M.SIM_QUIET = true
function M.simIntro(self, row)
  local XB = require("src.xd.XdBattle")
  if not (M.SIM_QUIET and self and row and row.kind == XB.SIM_KIND) then return false end
  local out, before = {}, true
  for _, e in ipairs(self.queue or {}) do
    if e.t == "command" then before = false end
    if not (before and e.t == "msg") then out[#out + 1] = e end
  end
  self.queue = out
  local x17 = self.xd17
  if x17 and x17.intro then
    for i = #(self.fx1seqs or {}), 1, -1 do if self.fx1seqs[i] == x17.intro then table.remove(self.fx1seqs, i) end end
    x17.intro = nil
  end
  if M.SIM_OUT47 then pcall(M.simOut47, self) end -- xd47m
  M.stats.sim = (M.stats.sim or 0) + 1
  return true
end

-- xd47m: FILMED in the app against Dolphin (kit xd/menus47 out/r47_sim_intro_sbs.png: open1 o1 f2100 .. 2220 | port o47b):
-- Dolphin fades in on the stage with BOTH POKeMON already standing (no ball throws, no send-out close-ups) and NO HUD for
-- ~1.5 s, then the command with both HP boxes. The port still played both sides' send-outs (the trainer's throw, METAGROSS
-- / SALAMENCE close-ups) with the HUD up. Now the two "appear" events become one "sim47": both sides' actors shown at
-- once (fxRoster filled as the appears would - KoOrder1's boxes), held SIM_HOLD seconds with the HUD off (Xd26Hud), then
-- the command. RECONSTRUCTED: the game's slow pan over the stage in that hold (the port keeps its idle camera).
M.SIM_OUT47, M.SIM_HOLD = true, 85 / 60 -- xd53m: was 2.0 s; Dolphin s50c fade start f280 -> command f365 = 85 frames (1.42 s) -- (Dolphin o1: the stage from black at ~f2100, the command at f2220 = 2 s)
function M.simOut47(self)
  local out, put = {}, false
  for _, e in ipairs(self.queue or {}) do
    if e.t == "appear" and not put then out[#out + 1] = { t = "sim47" }; put = true
    elseif e.t == "appear" then -- (the second side: in the same event)
    else out[#out + 1] = e end
  end
  if not put then return false end
  self.queue = out
  local oNext, oDone = self.next, self.eventDone
  self.next = function(s, ...)
    local r = oNext(s, ...)
    local e = s.cur
    if e and e.t == "sim47" then
      s.sim47 = true
      for side = 1, 2 do
        local t = {}
        for i, m in ipairs(s.b and s.b.sides[side] and s.b.sides[side].active or {}) do
          t[i] = m
          local a = s.actors and s.actors[m]
          if a then a.hidden = false; a.fade = nil; a.fading = nil end
        end
        if s.fxRoster then s.fxRoster[side] = t end
      end
    end
    return r
  end
  self.eventDone = function(s, e, dt, ...)
    if e and e.t == "sim47" then
      if (s.t or 0) - (e.t0 or 0) >= M.SIM_HOLD then s.sim47 = nil; return true end
      return false
    end
    return oDone(s, e, dt, ...)
  end
  M.stats.simOut = (M.stats.simOut or 0) + 1
  return true
end
return M
