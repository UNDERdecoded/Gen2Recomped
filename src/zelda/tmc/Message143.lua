-- Round 143: the field's message window as message.c runs it (the picture is round 1's TextBox:cartDraw):
--   * MsgOpen: SoundReq(SFX_TEXTBOX_OPEN) as the window starts to grow (the port was silent).
--   * TextDispUpdate: typeSpeed -= 8 while B is HELD (1 otherwise); A does nothing while the letters come
--     (the port showed the whole page on an A or B press).
--   * TextDispWait: any of A / B / R / the d-pad (MESSAGE_ADVANCE_KEYS, a new press) turns the page with
--     SFX_TEXTBOX_SWAP; TextDispDie: the same keys close the last page.
--   * TextDispEnquiry: only LEFT / RIGHT move the choice, wrapping round ((i + n) % n), SFX_TEXTBOX_CHOICE;
--     A (or START) picks it with SFX_TEXTBOX_SELECT; B and UP / DOWN do nothing (the port: up / down moved
--     it, clamped, and B picked the last choice).
--   * MsgClose: SoundReq(SFX_TEXTBOX_CLOSE), MsgChangeLine(0) (the text is cleared) and ChangeWindowSize(-1)
--     each frame -- the window shrinks over 8 frames and the message stays active until MsgDie.
-- Only windows opened by Field:message are changed (they carry the field); code constants only.
-- OFF = the round-142 behaviour.
local M = { OFF = false, stats = { opened = 0, closed = 0, swaps = 0 } }

M.SFX_OPEN, M.SFX_CLOSE, M.SFX_SWAP, M.SFX_CHOICE, M.SFX_SELECT = 0x65, 0x66, 0x68, 0x69, 0x6A
M.B_HELD = 8 -- TextDispUpdate's speedModifier with B held

local function snd(tb, id)
  local f = tb.field143
  if f and f.sound then f:sound(id) end
end

local function held(tb, k)
  local f = tb.field143
  local inp = f and f.game and f.game.input
  return inp and inp.down and inp.down(k) or false
end

local function pressedStart(tb)
  local f = tb.field143
  local inp = f and f.game and f.game.input
  return inp and inp.pressed and inp.pressed("start") or false
end

function M.step(tb, press, up0)
  if M.OFF or not tb.field143 then return up0(tb, press) end
  if (tb.scale or 8) < 8 and not tb.closing143 then
    -- MsgOpen
    if not tb.opened143 then tb.opened143 = true; M.stats.opened = M.stats.opened + 1; snd(tb, M.SFX_OPEN) end
    return up0(tb, press)
  end
  if tb.closing143 then
    -- MsgClose: ChangeWindowSize(-1) a frame
    tb.ticks = (tb.ticks or 0) + 1
    tb.scale = (tb.scale or 8) - 1
    if tb.scale <= 0 then tb.scale = 0; tb.closing143 = nil; tb.done = true; M.stats.closed = M.stats.closed + 1 end
    return
  end
  if tb.done then return end
  local none = { a = false, b = false, left = false, right = false, up = false, down = false }
  local r
  if tb.shown < tb.pageChars then
    -- TextDispUpdate
    if tb.msgSpeed and held(tb, "b") then tb.typeSpeed = (tb.typeSpeed or 0) - (M.B_HELD - 1) end
    r = up0(tb, none)
  elseif tb:hasChoice() then
    -- TextDispEnquiry
    local n = #tb.choices
    local c = tb.cursor
    if press.a or pressedStart(tb) then
      snd(tb, M.SFX_SELECT)
      r = up0(tb, { a = true, b = false, left = false, right = false, up = false, down = false })
    else
      if press.left then c = c - 1 elseif press.right then c = c + 1 end
      c = (c - 1 + n) % n + 1
      if c ~= tb.cursor then tb.cursor = c; snd(tb, M.SFX_CHOICE) end
      r = up0(tb, none)
    end
  else
    -- TextDispWait / TextDispDie
    local adv = press.a or press.b or press.left or press.right or press.up or press.down
    if adv then
      if tb.page < #tb.pages then snd(tb, M.SFX_SWAP); M.stats.swaps = M.stats.swaps + 1 end
      r = up0(tb, { a = true, b = false, left = false, right = false, up = false, down = false })
    else
      r = up0(tb, none)
    end
  end
  if tb.done and not tb.closing143 then
    -- MsgClose
    tb.done, tb.closing143 = false, true
    tb.shown = 0
    snd(tb, M.SFX_CLOSE)
  end
  return r
end

function M.install()
  local TextBox = require("src.zelda.tmc.TextBox")
  if not TextBox.r143 then
    TextBox.r143 = true
    local up0 = TextBox.update
    TextBox.update = function(self, press) return M.step(self, press, up0) end
  end
  local Field = package.loaded["src.zelda.tmc.Field"]
  if type(Field) == "table" and not Field.message143 then
    Field.message143 = true
    local message0 = Field.message
    Field.message = function(self, ...)
      local r = message0(self, ...)
      if self.textbox and self.textbox.field143 == nil and self.textbox.assets then self.textbox.field143 = self end
      return r
    end
  end
end

M.install()
return M
