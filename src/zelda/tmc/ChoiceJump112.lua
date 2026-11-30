-- Round 112: a message choice that names a next text, and CheckMessageEqual.  Found while porting the Bomb Minish's
-- refill (script_BombMinish: CallWithArg CheckMessageEqual) and the Great Fairies (script_GreatFairyBombs /
-- Arrows / Rupees ask TEXT_ITEM_GET $80 and test CheckMessageEqual $582): the choice's own next text was dropped
-- (the window closed on the choice) and CheckMessageEqual ($0807F970) was not ported, so the scripts read a stale
-- condition.  A scan of the player's messages (scratch probe) found 101 messages with such choices.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/text.c, src/message.c, src/script.c):
--   * Control code $05: a choice; the next byte $FF = no next text, else hi, lo: the choice's next text index
--     (token._6) -> gMessageChoices.unk_10[choiceCount] (TextDispEnquiry's setup).
--   * TextDispEnquiry, A / START on a choice: unk_10[choice] 0 -> the window ends as before (gUnk_08107C14);
--     else message.textIndex = next and sub_0805EEB4(curToken, next): the next text runs in the same window
--     (gUnk_08107C0F: a new page).  The choice index is kept (gUnk_02000040.unk_01: CheckTextboxResult).
--   * sub_0805EEB4 sets curToken.textIndex for every text loaded: the first one, a $07 $05 hi lo continuation and a
--     choice's next text.  CheckMessageEqual: condition = intVariable == gTextRender.curToken.textIndex.
-- PORT: TextBox.parse is wrapped to record each $05's next text in order (following $07 continuations through
-- opts.continue, as the parse does); TextBox.update is wrapped: A on a choice with a next text loads that text into
-- the same window (result kept).  Field.message records the index (M.textIndex).  Listed in R27A.MODULES.
-- No game data here: the texts are the player's own (Assets:message).
-- SIMPLIFIED: B in a choice keeps the port's rule (the last choice, no next text).
local bit = require("bit")

local M = {}

M.CHECK_MESSAGE_EQUAL = 0x0807F970
M.textIndex = nil

-- the $05 next texts of a message, in order (0 = none); $07 continuations are followed as TextBox.parse does
function M.scan(bytes, continue)
  local jumps, last = {}, nil
  local b, i, n = bytes or "", 1, #(bytes or "")
  local guard = 0
  while i <= n do
    local c = b:byte(i); i = i + 1
    if c == 0x02 or c == 0x01 or c == 0x09 or c == 0x0F or c == 0x06 or c == 0x08 or c == 0x0C then i = i + 1
    elseif c == 0x07 then
      local id = (b:byte(i) or 0) * 256 + (b:byte(i + 1) or 0)
      i = i + 2
      local nb = continue and continue(id)
      guard = guard + 1
      if nb and guard < 16 then b, i, n, last = nb, 1, #nb, id end
    elseif c == 0x03 then i = i + 2
    elseif c == 0x04 then local a = b:byte(i) or 0; i = i + (a == 0x10 and 2 or 1)
    elseif c == 0x05 then
      local a = b:byte(i) or 0
      if a == 0xFF then jumps[#jumps + 1] = 0; i = i + 1
      else jumps[#jumps + 1] = a * 256 + (b:byte(i + 1) or 0); i = i + 2 end
    end
  end
  return jumps, last
end

-- A on a choice with a next text: that text in the same window
function M.jump(tb, press)
  if not (press and press.a) or tb.done then return false end
  if (tb.scale or 8) < 8 or tb.shown < tb.pageChars or not tb:hasChoice() then return false end
  local jumps = tb.choices and tb.choices.jumps112
  local nextId = jumps and jumps[tb.cursor]
  if not nextId or nextId == 0 then return false end
  local A = tb.assets
  local nb = A and A.message and A:message(nextId)
  if not nb then return false end
  local TextBox = require("src.zelda.tmc.TextBox")
  local nt = TextBox.new(nb, tb.opts112 or { assets = A })
  local result = tb.cursor - 1
  tb.pages, tb.page, tb.shown, tb.choices, tb.cursor = nt.pages, 1, 0, nt.choices, 1
  tb.pageChars = tb:countChars()
  tb.typeSpeed = 0
  tb.result = result
  M.textIndex = M.lastLoaded or nextId
  return true
end

do
  local TextBox = require("src.zelda.tmc.TextBox")
  if not TextBox.choiceJump112 then
    TextBox.choiceJump112 = true
    local parse0, new0, update0 = TextBox.parse, TextBox.new, TextBox.update
    TextBox.parse = function(bytes, playerName, opts)
      local lines, choices = parse0(bytes, playerName, opts)
      local jumps, last = M.scan(bytes, opts and opts.continue)
      if choices and #jumps > 0 then choices.jumps112 = jumps end
      M.lastLoaded = last
      return lines, choices
    end
    TextBox.new = function(bytes, opts)
      M.lastLoaded = nil
      local tb = new0(bytes, opts)
      tb.opts112 = opts
      if M.lastLoaded then M.textIndex = M.lastLoaded end
      return tb
    end
    TextBox.update = function(self, press)
      if M.jump(self, press) then return end
      return update0(self, press)
    end
  end
  local Field = require("src.zelda.tmc.Field")
  if not Field.choiceJump112 then
    Field.choiceJump112 = true
    local message0 = Field.message
    Field.message = function(self, index, ...)
      M.textIndex = index
      return message0(self, index, ...)
    end
  end
  local N = require("src.zelda.tmc.Native").N
  if not N[M.CHECK_MESSAGE_EQUAL] then
    N[M.CHECK_MESSAGE_EQUAL] = function(f, e, ctx)
      ctx.condition = (M.textIndex ~= nil and M.textIndex == bit.band(ctx.intVariable or 0, 0xFFFF)) and 1 or 0
    end
  end
end

return M
