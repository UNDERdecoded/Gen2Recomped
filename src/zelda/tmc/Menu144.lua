-- Round 144: a leftover of round 143's menu audit (src/subtask.c; src/message.c checked).
--
-- CARTRIDGE BEHAVIOUR:
--   * Closing the pause menu: Subtask_FadeOut restores the field and SetFadeInverted($20) fades it back in; while
--     that fade runs, Subtask_Die calls sub_080A74F4 each frame: SetInitializationPriority (event_priority =
--     PRIO_HIGHEST, so UpdateEntities moves nobody), gMain.pad = 0, then only draws.  When the fade is done it
--     puts gMain.substate back and ClearEventPriority.  The port let Link (and every entity) move and read the
--     pad during those 8 frames.  Now Field:update only steps the fade until it is over.
--   * KinstoneMenu_Type5_Overlay0: MessageAtHeight(TEXT_INDEX(TEXT_WINDCRESTS, 2), $E) -- the "fused" line ($0702)
--     sits at window row $E (textWindowPosY; MessageRequest's default is 12), whatever Link's place; the port used
--     Field:message's top / bottom rule.
--   * (checked, no change) TextDispEnquiry's `case START_BUTTON: case A_BUTTON:` -- round 143's Message143 already
--     picks a choice on START (it reads the game's pad); played in the harness and the real app at Stockwell's.
-- Code constants only.  OFF = the round-143 behaviour (tests, before / after).  No R27A hook names are exported
-- (round 142: an exported `frame` is run as a per-frame hook).
local M = { OFF = false, stats = { frozen = 0 } }

local function menuOff()
  local ok, m = pcall(require, "src.zelda.tmc.Menu143")
  return ok and type(m) == "table" and m.OFF
end

-- Field:update in front of the original: the frozen fade-in
function M.fieldUpdate(f, input, up0)
  if M.OFF then return up0(f, input) end
  if f.pauseFadeIn144 then
    if f.menu and f.menu.open then f.pauseFadeIn144 = nil
    else
      -- Subtask_Die: the fade steps, nothing else runs (no pad, no entity)
      f.frame = (f.frame or 0) + 1
      f:updateFade()
      M.stats.frozen = M.stats.frozen + 1
      if (f.fadeLevel or 0) <= 0 then f.pauseFadeIn144 = nil end
      return
    end
  end
  return up0(f, input)
end

-- Field:message: the fusion window's $0702 at MessageAtHeight's row
M.TEXT_FUSED, M.FUSED_ROW = 0x0702, 0x0E
function M.message(f, index, msg0, ...)
  local r = msg0(f, index, ...)
  if not M.OFF and index == M.TEXT_FUSED and f.textbox and f.kinstone and f.kinstone.window then
    f.textbox.posY, f.textbox.top = M.FUSED_ROW, false
  end
  return r
end

-- Menu:update behind round 143's wrapper: the frame the closing black ends (phase "close" -> closed) starts the
-- frozen fade-in
function M.menuUpdate(menu, input, mu0)
  local was = menu.phase143
  local r = mu0(menu, input)
  if not M.OFF and not menuOff() and was == "close" and not menu.open and menu.field then
    menu.field.pauseFadeIn144 = true
  end
  return r
end

function M.install()
  local okF, Field = pcall(require, "src.zelda.tmc.Field")
  if okF and type(Field) == "table" and not Field.r144menu then
    Field.r144menu = true
    local up0 = Field.update
    Field.update = function(self, input) return M.fieldUpdate(self, input, up0) end
    local msg0 = Field.message
    Field.message = function(self, index, ...) return M.message(self, index, msg0, ...) end
  end
  local okM, Menu = pcall(require, "src.zelda.tmc.Menu")
  if okM and type(Menu) == "table" and not Menu.r144 then
    Menu.r144 = true
    local mu0 = Menu.update
    Menu.update = function(self, input) return M.menuUpdate(self, input, mu0) end
  end
end

M.install()
return M
