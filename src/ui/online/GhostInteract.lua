-- WALK UP TO A PLAYER, PRESS A (docs/online-design.md 2.8).
--
--   GhostInteract.open(game, pid)       TRADE / BATTLE / CANCEL, then "Waiting
--                                        for NAME..." until they answer
--   GhostInteract.openInvite(game, ev)  the other end: "NAME wants to TRADE."
--                                        ACCEPT / DECLINE
--
-- Both are small windows over the field (the world keeps drawing and
-- moving under them).  An accepted invite becomes a w_session, and
-- OnlineWorld opens the link screen on it (src/online/world/WorldLink.lua),
-- popping these windows first.

local WorldUi = require("src.ui.online.WorldUi")
local P = require("src.online.world.WorldProtocol")

local GhostInteract = {}
GhostInteract.__index = GhostInteract
GhostInteract.isOpaque = false
GhostInteract.isWorldUi = true

local REASONS = {
  declined = "%s said no.", busy = "%s is busy right now.", ["too far"] = "%s is too far away.",
  ["not here"] = "%s is not here.", ["no answer"] = "%s didn't answer.",
  ["too soon"] = "Wait a moment first.", ["already asking"] = "You already asked someone.",
  left = "%s left.", cancelled = "Cancelled.",
  ["mods differ"] = "%s has other gameplay mods: you can trade, but not battle.", -- onlmods1
  ["seed differs"] = "%s plays another randomizer seed: trades and battles need the same SEED CODE (OPTIONS, RANDOMIZER).", -- onlmods3; onlmods6: no ">" (the Game Boy font has none: it drew a blank)
}
GhostInteract.REASONS = REASONS -- onlmods3: tests read the lines

-- onlmods3: do this player and `pid` play different randomizer DATA? (roster `rs`; nil = vanilla data)
function GhostInteract.seedDiffers(c, pid)
  local me, them = c and c.members[c.you], c and c.members[pid]
  if not (me and them) then return false end
  return (me.rs or "") ~= (them.rs or "")
end

-- onlmods1: do this player and `pid` run different GAMEPLAY mod sets? (the host's
-- w_join / roster carry each member's ModSets.shortKey as `mk`; cosmetic mods never count)
function GhostInteract.modsDiffer(c, pid)
  local me, them = c and c.members[c.you], c and c.members[pid]
  if not (me and them) then return false end
  return (me.mk or "") ~= (them.mk or "")
end

local function world() return require("src.online.world.OnlineWorld") end

function GhostInteract.new(game, opts)
  local self = setmetatable({}, GhostInteract)
  self.game = game
  self.opts = opts
  self.index = 1
  self.width, self.height = WorldUi.surface()
  self.style = WorldUi.style(game)
  return self
end

function GhostInteract:uiSize() return self.width, self.height end

function GhostInteract.open(game, pid)
  local c = world().client()
  if not (c and c.members[pid]) then return nil end
  local self = GhostInteract.new(game, {})
  self.kind = "ask"
  self.pid = pid
  self.name = c:nameOf(pid)
  self.rows = { { label = "TRADE", mode = "trade" }, { label = "BATTLE", mode = "battle" },
                { label = "CANCEL" } }
  if GhostInteract.modsDiffer(c, pid) then -- onlmods1: say it up front; the host refuses the battle invite anyway
    self.modsDiffer = true
    self.rows[2].label = "BATTLE (MODS)"
  end
  game.stack:push(self)
  -- onlinebusy1: a player talking to someone, in a scene, a battle or a
  -- menu is not asked: one short line, no menu
  if c.members[pid].busy then
    self.kind = "busy"
    self:say(require("src.online.world.WorldBusy").line(self.name))
    GhostInteract.stats.refused = GhostInteract.stats.refused + 1
  end
  return self
end
GhostInteract.stats = { refused = 0, closedBusy = 0 }

function GhostInteract.openInvite(game, ev)
  local self = GhostInteract.new(game, {})
  self.kind = "invite"
  self.ev = ev
  self.name = ev.name or "?"
  self.rows = { { label = "ACCEPT", ok = true }, { label = "DECLINE", ok = false } }
  game.stack:push(self)
  WorldUi.sound(game, "Select")
  return self
end

function GhostInteract:close()
  if self.game.stack:top() == self then self.game.stack:pop() end
end

function GhostInteract:say(text, seconds)
  self.message = text
  self.messageLeft = math.max(seconds or 1.6, #tostring(text or "") / 18) -- onlmods6: long refusals stay up long enough to read (A / B still close)
  self.rows = nil
end

function GhostInteract:update(dt)
  dt = dt or 1 / 60
  local W = world()
  W.tick(dt)
  local s = W.current()
  local c = s and s.client
  if not (c and c.state == "in") then self:close() return end
  local input = self.game.input
  if self.message then
    self.messageLeft = self.messageLeft - dt
    if self.messageLeft <= 0 or (input and (input:wasPressed("a") or input:wasPressed("b"))) then
      self:close()
    end
    return
  end
  if self.kind == "waiting" then
    local ans = s.lastAnswer
    if ans and ans ~= self.seenAnswer and not ans.ok then
      s.lastAnswer = nil
      self:say((REASONS[ans.reason] or ("%s: " .. tostring(ans.reason))):format(self.name))
      return
    end
    if not c.pendingInvite and not (ans and ans.ok) then
      -- answered and the session is opening (OnlineWorld pops us), or gone
      self.waitGone = (self.waitGone or 0) + dt
      if self.waitGone > 3 then self:close() end
    end
    if input and input:wasPressed("b") then
      c:cancelInvite()
      self:say("Cancelled.", 0.8)
    end
    return
  end
  if self.kind == "invite" then
    if s.withdrawn and s.withdrawn[self.ev.iid] then
      self:say(("%s gave up asking."):format(self.name))
      return
    end
    if not c.incoming[self.ev.iid] then self:close() return end
  end
  -- onlinebusy1: they became busy (an NPC, a scene, a menu) while this
  -- window was up: the window says so and closes
  if self.kind == "ask" then
    local m = c.members[self.pid]
    if m and m.busy then
      self.kind = "busy"
      GhostInteract.stats.closedBusy = GhostInteract.stats.closedBusy + 1
      self:say(require("src.online.world.WorldBusy").line(self.name))
      return
    end
  end
  self.index = WorldUi.nav(self.game, self.index, self.rows)
  if not input then return end
  if input:wasPressed("a") then
    local row = self.rows[self.index]
    if self.kind == "ask" then
      if not row.mode then self:close() return end
      local m = c.members[self.pid]
      if not m then self:say(("%s left."):format(self.name)) return end
      if m.busy then self:say(require("src.online.world.WorldBusy").line(self.name)) return end
      if row.mode == "battle" and GhostInteract.modsDiffer(c, self.pid) then self:say(REASONS["mods differ"]:format(self.name), 2.6) return end -- onlmods1
      if (row.mode == "battle" or row.mode == "trade") and GhostInteract.seedDiffers(c, self.pid) then self:say(REASONS["seed differs"]:format(self.name), 3.2) return end -- onlmods3
      if c:invite(self.pid, row.mode) then
        self.kind, self.mode = "waiting", row.mode
        self.seenAnswer = s.lastAnswer
        self.rows = {}
      else
        self:say("You already asked someone.")
      end
    elseif self.kind == "invite" then
      c:answer(self.ev.iid, row.ok)
      if row.ok then
        self.kind = "waiting"
        self.rows = {}
        self.accepted = true
      else
        self:close()
      end
    end
  elseif input:wasPressed("b") then
    if self.kind == "invite" then c:answer(self.ev.iid, false) end
    self:close()
  end
end

function GhostInteract:draw()
  local st = self.style
  local W, H = self.width, self.height
  local lh = st:lineHeight()
  local boxW = math.min(W - 8, 152)
  local x = math.floor((W - boxW) / 2)
  -- onlmods6: a long line (the SEED CODE / mods refusals) grows the box upward and stays on screen;
  -- short ones keep the old 3-line spot
  local function textY(text)
    local h = WorldUi.textHeight and WorldUi.textHeight(st, boxW, text) or (lh * 3 + 12)
    return math.max(2, math.min(H - (lh * 3 + 16), H - h - 4))
  end
  if self.message then
    WorldUi.drawText(st, x, textY(self.message), boxW, self.message) -- onlmods6
    return
  end
  if self.kind == "waiting" then
    local text = self.accepted and "Linking up..." or
      require("src.core.Strings")("Waiting for %s...\n(B: cancel)", self.name)
    WorldUi.drawText(st, x, textY(text), boxW, text) -- onlmods6
    return
  end
  local title
  if self.kind == "invite" then
    title = ("%s: %s?"):format(self.name, self.ev.mode == "battle" and "BATTLE" or "TRADE")
  else
    title = self.name
  end
  local h = (#self.rows) * (lh + 2) + lh + 14
  WorldUi.drawList(st, x, H - h - 4, boxW, self.rows, self.index, title)
end

return GhostInteract
