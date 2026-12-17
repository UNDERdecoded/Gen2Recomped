-- Round 143: the pause menu, its save / sleep screens and the Kinstone fusion window as the cartridge runs them
-- around the pictures (src/menu/pauseMenu.c, src/menu/figurineMenu.c InitPauseMenu / sub_080A4DB8,
-- src/menu/kinstoneMenu.c, src/subtask.c MenuFadeIn / Subtask_Exit / Subtask_FadeOut, src/common.c
-- StoreKeyInput, src/main.c SetSleepMode, src/object/kinstoneSpark.c).
--
-- CARTRIDGE BEHAVIOUR (what rounds 5 .. 142 left out):
--   * Opening: CheckInitPauseMenu -> InitPauseMenu: MenuFadeIn(1, 0) = SetFade(FADE_IN_OUT | FADE_INSTANT, $20) --
--     the frozen field fades to black over 8 frames, no sound -- SetBgmVolume($80); then PauseMenu_Variant0 builds
--     the page and SetFade(FADE_INSTANT, $20) fades it in from black; Variant1 waits for the fade (no input, the
--     page's update returns early through sub_080A51F4, so no description yet).
--   * Closing: START through the page's table -> SoundReq(SFX_TEXTBOX_OPEN) (the port played SFX_TEXTBOX_CLOSE);
--     the next frame unk11 6: SetBgmVolume($100), Subtask_Exit (black over 8 frames), Subtask_FadeOut restores the
--     field and SetFadeInverted($20) fades it back in.
--   * The item page: a bottle shows and describes its contents (sub_080A5F48 / PauseMenu_ItemMenu_Draw /
--     _Update: gSave.stats.bottles[item - ITEM_BOTTLE1]); the SAVE button's cursor is MENU_SLOT_SAVE_BUTTON_JP's
--     entry (type 5) whenever gSaveHeader->language != 0 (the USA game is LANGUAGE_EN = 1).
--   * The item and quest pages move the cursor by gInput.menuScrollKeys (a new press, then every 4 frames after
--     20 frames of the same keys); the quest page moves by gUnk_08128C14 and draws by gUnk_08128C94 (USA).
--   * Save screens 10 / 11: after OK (or NO, which already played SFX_MENU_CANCEL) sub_080A5A90 goes back at
--     once (transitionTimer 255) with no second sound.
--   * Sleep (screen 9) YES: SetFade(FADE_IN_OUT | FADE_BLACK_WHITE | FADE_INSTANT, $20) (white over 8 frames),
--     then SetSleepMode: forced blank (a white screen), the CPU stopped (no sound) until L + R + SELECT; then
--     SetFade(FADE_BLACK_WHITE | FADE_INSTANT, 8) (back from white over 32 frames) while the menu returns to
--     the quest page (screen2 2, unk16 16: Variant3 -> 4 -> 5).
--   * The Kinstone fusion window: Fuse_Action1's MenuFadeIn(4, 0) (black over 8 frames) before KinstoneMenu_Type0;
--     the wheel moves by menuScrollKeys; KinstoneMenu_Type2's Subtask_Exit (black over 8 frames, the field back
--     through SetFadeInverted) unless a world-event subtask follows; Type5_Overlay2's CreateObject(KINSTONE_SPARK,
--     1, 0): at ($78, $50), animation 0 in the fused Kinstone's OBJ palette, SFX_136 and 2.5 px a frame upward
--     once its frame byte has $40.
-- Code constants only (sound / object ids, speeds, slots, the two table addresses' names); every picture, table
-- and animation is read from the import at run time.  OFF = the round-142 behaviour (tests, before / after).
local bit = require("bit")
local band, bor, bnot = bit.band, bit.bor, bit.bnot

local M = { OFF = false, stats = { opened = 0, closed = 0, sparks = 0, sleeps = 0 } }

M.FADE_SPEED = 0x20                -- MenuFadeIn / Subtask_Exit / SetFadeInverted
M.BGM_PAUSE, M.BGM_FULL = 0x80, 0x100
M.SLOT_SAVE, M.SLOT_SAVE_EN = 16, 17
M.ITEM_BOTTLE1, M.ITEM_BOTTLE4 = 0x1C, 0x1F
M.QUEST_MOVE = 0x08128C14          -- gUnk_08128C14 (pauseData)
M.SFX_TEXTBOX_OPEN, M.SFX_136 = 0x65, 0x136
M.OBJ_KINSTONE_SPARK = 0xB3
M.SPARK_X, M.SPARK_Y, M.SPARK_RISE = 0x78, 0x50, 2.5
M.SCROLL_DELAY, M.SCROLL_RATE = 20, 4
M.KM_PRE = 10                      -- MenuFadeIn's 8 frames + Subtask_FadeIn / Subtask_Init
M.KM_POST = 8                      -- Subtask_Exit's 8 frames
M.SLEEP_IN, M.SLEEP_OUT = 0x20, 8  -- the white fade speeds
-- GBA KEYINPUT bit order
M.BITS = { a = 1, b = 2, select = 4, start = 8, right = 16, left = 32, up = 64, down = 128, r = 256, l = 512 }
local DIRS = { up = true, down = true, left = true, right = true }

-- StoreKeyInput: menuScrollKeys from the held keys (st keeps heldKeys / the timer)
function M.scrollKeys(st, input)
  local mask, newp = 0, 0
  for k, b in pairs(M.BITS) do
    local d = input.down and input.down(k)
    local p = input.pressed and input.pressed(k)
    if d or p then mask = bor(mask, b) end
    if p then newp = bor(newp, b) end
  end
  local held = st.held143 or 0
  local diff = bor(band(mask, bnot(held)), newp)
  local out
  if mask == held and newp == 0 then
    st.timer143 = (st.timer143 or M.SCROLL_DELAY) - 1
    if st.timer143 <= 0 then st.timer143 = M.SCROLL_RATE; out = mask else out = 0 end
  else
    st.timer143 = M.SCROLL_DELAY
    out = diff
  end
  st.held143 = mask
  st.scroll143 = out
  return out
end

-- the d-pad through menuScrollKeys (switch on the exact value), every other key as it was
function M.proxy(input, scroll)
  return setmetatable({
    pressed = function(k) if DIRS[k] then return scroll == M.BITS[k] end return input.pressed(k) end,
  }, { __index = input })
end
local NONE = { pressed = function() return false end, down = function() return false end }
M.NONE = NONE

function M.bgmVolume(f, v)
  local au = f and f.game and f.game.audio
  if not au then return end
  au.bgmScale143 = v / 0x100
  if au.source and au.source.setVolume then au.source:setVolume((au.musicVol or 1) * au.bgmScale143) end
end

-- the bottle's contents (gSave.stats.bottles), or the item itself
function M.bottle(f, item)
  if item and item >= M.ITEM_BOTTLE1 and item <= M.ITEM_BOTTLE4 then
    local b = f.save and f.save.bottles
    local c = b and b[item - M.ITEM_BOTTLE1 + 1]
    if c and c ~= 0 then return c end
  end
  return item
end

local function overlay(c, a)
  if a <= 0 or not (love and love.graphics and love.graphics.rectangle) then return end
  local g = love.graphics
  g.setColor(c, c, c, math.min(1, a))
  g.rectangle("fill", 0, 0, 240, 160)
  g.setColor(1, 1, 1, 1)
end
M.overlay = overlay

-- ---------------------------------------------------------------------------
-- the pause menu
-- ---------------------------------------------------------------------------
function M.wrapMenu(Menu)
  if Menu.r143 then return end
  Menu.r143 = true
  local o = { toggle = Menu.toggle, update = Menu.update, draw = Menu.draw, itemFrame = Menu.itemFrame,
              describe = Menu.describe, itemsDraw = Menu.itemsDraw, questEntry = Menu.questEntry,
              questUpdate = Menu.questUpdate }
  M.orig = o

  function Menu:toggle()
    if M.OFF then return o.toggle(self) end
    if self.phase143 then return end
    local f = self.field
    if not self.open then
      -- InitPauseMenu: MenuFadeIn(1, 0), SetBgmVolume($80); no sound
      self.open, self.phase143 = true, "open"
      self.mapHint = nil
      f:fade("out", false, M.FADE_SPEED)
      M.bgmVolume(f, M.BGM_PAUSE)
      M.stats.opened = M.stats.opened + 1
    else
      -- Variant2: SoundReq(SFX_TEXTBOX_OPEN), unk11 6 next frame
      f:sound(M.SFX_TEXTBOX_OPEN)
      self.phase143 = "close0"
    end
  end

  function Menu:update(input)
    if M.OFF then return o.update(self, input) end
    local f = self.field
    local sc = M.scrollKeys(self, input)
    local ph = self.phase143
    if ph == "open" then
      if (f.fadeLevel or 1) >= 1 then
        self:openMenu()
        f:fade("in", false, M.FADE_SPEED) -- Variant0: SetFade(FADE_INSTANT, $20)
        self.phase143 = "fadein"
      end
      return
    elseif ph == "fadein" then
      -- Variant1: the page is drawn, nothing reads the keys
      self.ticks = (self.ticks or 0) + 1
      if self.ui then
        self.ui.hideFlags = 0
        self.ui:update({ equipped = { a = f:equipped("a"), b = f:equipped("b") }, health = f.save.stats.health })
      end
      if (f.fadeLevel or 0) <= 0 then self.phase143 = nil end
      return
    elseif ph == "close0" then
      M.bgmVolume(f, M.BGM_FULL)
      f:fade("out", false, M.FADE_SPEED) -- Subtask_Exit
      self.phase143 = "close"
      return
    elseif ph == "close" then
      if (f.fadeLevel or 1) >= 1 then
        self.open, self.phase143 = false, nil
        f:fade("in", false, M.FADE_SPEED) -- Subtask_FadeOut: SetFadeInverted($20)
        M.stats.closed = M.stats.closed + 1
      end
      return
    end
    if self.sleep143 then return M.sleepFrame(self, input) end
    if self.screen == 1 or self.screen == 2 then input = M.proxy(input, sc) end
    return o.update(self, input)
  end

  function Menu:draw(font)
    if M.OFF then return o.draw(self, font) end
    if self.phase143 == "open" then return end
    if self.sleep143 and self.sleep143.phase == "sleep" then overlay(1, 1) return end
    o.draw(self, font)
    if self.white143 and self.white143 > 0 then overlay(1, self.white143) end
  end

  function Menu:itemFrame(item)
    if not M.OFF and self.screen == 1 then item = M.bottle(self.field, item) end
    return o.itemFrame(self, item)
  end

  function Menu:describe(text)
    if not M.OFF and self.screen == 1 and text >= 0x400 + M.ITEM_BOTTLE1 and text <= 0x400 + M.ITEM_BOTTLE4 then
      text = 0x400 + M.bottle(self.field, text - 0x400)
    end
    return o.describe(self, text)
  end

  function Menu:itemsDraw()
    if M.OFF or self.cursor ~= M.SLOT_SAVE then return o.itemsDraw(self) end
    -- language != 0: the cursor on SAVE is MENU_SLOT_SAVE_BUTTON_JP's entry
    self.cursor = M.SLOT_SAVE_EN
    local ok, err = pcall(o.itemsDraw, self)
    self.cursor = M.SLOT_SAVE
    if not ok then error(err, 0) end
  end

  function Menu:questEntry(i)
    if not M.OFF and self.qmove143 then
      local t, a = self.data, M.QUEST_MOVE + 8 * i
      return { t.u8(a), t.u8(a + 1), t.u8(a + 2), t.u8(a + 3), t.u8(a + 4), t.u8(a + 5), t.u8(a + 6), t.u8(a + 7) }
    end
    return o.questEntry(self, i)
  end

  function Menu:questUpdate(input)
    self.qmove143 = true
    local ok, err = pcall(o.questUpdate, self, input)
    self.qmove143 = nil
    if not ok then error(err, 0) end
  end
end

-- ---------------------------------------------------------------------------
-- the save / sleep screens
-- ---------------------------------------------------------------------------
function M.sleepFrame(m, input)
  local s, f = m.sleep143, m.field
  if s.phase == "white" then
    m.white143 = math.min(1, (m.white143 or 0) + M.SLEEP_IN / 256)
    if m.white143 >= 1 then
      s.phase = "sleep"
      M.bgmVolume(f, 0) -- Stop(): nothing runs, nothing sounds
      M.stats.sleeps = M.stats.sleeps + 1
    end
  elseif s.phase == "sleep" then
    -- REG_KEYCNT = KEY_AND_INTR | L | R | SELECT
    if input.down("l") and input.down("r") and input.down("select") then
      s.phase = "wake"
      M.bgmVolume(f, M.BGM_PAUSE)
      -- sub_080A5BB8: SetFade(FADE_BLACK_WHITE | FADE_INSTANT, 8), screen2 2, unk16 16
      m.nextScreen, m.state, m.fade = 2, 3, 16
    end
  end
  if s.phase == "wake" then
    m.sleep143 = nil
    m.wake143 = true
    return M.orig.update(m, NONE)
  end
end

function M.wrapSave(SM)
  if SM.r143 then return end
  SM.r143 = true
  local up = SM.update
  M.origSave = up
  function SM.update(m, input)
    if M.OFF then return up(m, input) end
    local n, sv = m.screen, m.sv
    if sv and (n == 10 or n == 11) and sv.menuType == 3 then
      -- sub_080A5A90 with transitionTimer 255: back to the page at once, no sound
      m.nextScreen, m.state = (n == 10) and 2 or 1, 3
      return true
    end
    if sv and n == 9 and sv.menuType == 2 then
      sv.white, sv.timer = nil, 0
      m.sleep143 = { phase = "white" }
      m.white143 = 0
      return M.sleepFrame(m, input) or true
    end
    return up(m, input)
  end
end

-- the white fade back after the wake (32 frames), over whatever page shows
function M.wakeStep(m)
  if m.white143 and m.white143 > 0 and not m.sleep143 then
    m.white143 = math.max(0, m.white143 - M.SLEEP_OUT / 256)
  end
end

-- ---------------------------------------------------------------------------
-- the Kinstone fusion window
-- ---------------------------------------------------------------------------
function M.sparkNew(w)
  local f = w.field
  local id = w.fusedId or w.target
  local sp = { x = M.SPARK_X, y = M.SPARK_Y, action = 0, id = id }
  local O = f.objects and f:objects()
  local def = O and O.def and O:def(M.OBJ_KINSTONE_SPARK, 1)
  if def and def.sprite then
    local A = f.assets
    sp.def = def
    sp.spr = A.sprite and A:sprite(def.sprite)
    local events = A.manifest and A.manifest.kinstones and A.manifest.kinstones.events or {}
    local ev = events[id] or {}
    sp.pal = ev.objPalette or 0 -- ChangeObjPalette(this, gKinstoneWorldEvents[id].objPalette): the window's OBJ bank
  end
  sp.anim = require("src.zelda.tmc.Anim").new()
  M.stats.sparks = M.stats.sparks + 1
  return sp
end

-- KinstoneSpark type 1, one frame (gUnk_08124A20 + GetNextFrame)
function M.sparkStep(w)
  local sp = w.spark143
  if not sp then return end
  if sp.action == 0 then
    sp.x, sp.y = M.SPARK_X, M.SPARK_Y
    if sp.spr then sp.anim:set(sp.spr, 0, true) end
    sp.action = 1
  elseif sp.action == 1 then
    if band(sp.anim.flags or 0, 0x40) ~= 0 then sp.action = 2; w.field:sound(M.SFX_136) end
  else
    sp.y = sp.y - M.SPARK_RISE
  end
  sp.anim:update(1)
end

-- the spark's OAM in the window's own picture: its fixed VRAM slot (gfxType 2), OAM priority 0
-- (spritePriority.b0 = 0), the Kinstone's OBJ palette bank
function M.sparkOam(w, p)
  local sp = w.spark143
  if not (sp and sp.def and sp.spr) then return false end
  local fr = sp.anim.frame
  if not fr or fr == 0xFF then return false end
  local a6 = 0
  if sp.anim:hflip() then a6 = bor(a6, 0x1000) end
  if sp.anim:vflip() then a6 = bor(a6, 0x2000) end
  p:drawDirect(sp.def.sprite, fr, { x = math.floor(sp.x), y = math.floor(sp.y), _4 = 0, _6 = a6,
                                    _8 = bor(bit.lshift(sp.pal or 0, 12), band(sp.def.gfx or 0, 0x3FF)) })
  return true
end

local function viewStarted(f)
  return f.fusion32 ~= nil or f.aux107 ~= nil or f.isAux107 == true
end

function M.wrapKinstone(KM)
  if KM.r143 then return end
  KM.r143 = true
  local kNew, kUpdate, kDraw, kExit = KM.new, KM.update, KM.draw, KM.exit
  M.origKM = { new = kNew, update = kUpdate, draw = kDraw, exit = kExit }

  function KM.new(field, opts)
    local w = kNew(field, opts)
    if not M.OFF then w.pre143 = 0 end -- MenuFadeIn(4, 0)
    return w
  end

  function KM:update(input)
    if M.OFF then return kUpdate(self, input) end
    local sc = M.scrollKeys(self, input)
    if self.pre143 then
      self.pre143 = self.pre143 + 1
      if self.pre143 >= M.KM_PRE then self.pre143 = nil end
      return
    end
    if self.post143 then
      local p = self.post143
      p.t = p.t + 1
      if p.t >= M.KM_POST then
        self.post143 = nil
        self.postDone143 = true
        local f = self.field
        local before = viewStarted(f)
        kExit(self, p.state)
        if not viewStarted(f) or before then
          f.fadeLevel = 1
          f:fade("in", false, M.FADE_SPEED) -- Subtask_FadeOut: SetFadeInverted($20)
        end
      end
      return
    end
    local r = kUpdate(self, M.proxy(input, sc))
    if self.menuType == 5 and self.overlay == 3 and not self.spark143 then self.spark143 = M.sparkNew(self) end
    M.sparkStep(self)
    return r
  end

  function KM:exit(state)
    if M.OFF or self.postDone143 then return kExit(self, state) end
    if not self.post143 then self.post143 = { state = state, t = 0 } end -- Subtask_Exit's black first
  end

  function KM:draw()
    if M.OFF then return kDraw(self) end
    if self.pre143 then return overlay(0, self.pre143 / 8) end
    local p = self.ppu
    if self.spark143 and p then
      local r0 = p.render
      p.render = function(pp, ...) pp.render = nil; M.sparkOam(self, pp); return r0(pp, ...) end
    end
    local ok, err = pcall(kDraw, self)
    if p then p.render = nil end
    if not ok then error(err, 0) end
    if self.post143 then overlay(0, self.post143.t / 8) end
  end
end

-- Field:bgmVolume (Figurines already asks for it) and the scale kept through the audio's own restarts
function M.wrapAudio()
  local Audio = package.loaded["src.zelda.tmc.Audio"]
  if type(Audio) == "table" and not Audio.r143 then
    Audio.r143 = true
    local au, sv = Audio.update, Audio.setVolumes
    function Audio:update(...)
      local r = au(self, ...)
      if self.bgmScale143 and self.bgmScale143 ~= 1 and self.source and self.source.setVolume then
        self.source:setVolume((self.musicVol or 1) * self.bgmScale143)
      end
      return r
    end
    function Audio:setVolumes(...)
      local r = sv(self, ...)
      if self.bgmScale143 and self.source and self.source.setVolume then self.source:setVolume((self.musicVol or 1) * self.bgmScale143) end
      return r
    end
  end
  local Field = package.loaded["src.zelda.tmc.Field"]
  if type(Field) == "table" and Field.bgmVolume == nil then
    Field.bgmVolume = function(self, v) if not M.OFF then M.bgmVolume(self, v) end end
  end
end

function M.install()
  M.wrapMenu(require("src.zelda.tmc.Menu"))
  M.wrapSave(require("src.zelda.tmc.SaveMenu"))
  M.wrapKinstone(require("src.zelda.tmc.KinstoneMenu"))
  M.wrapAudio()
end

-- the wake's white fade runs on the menu's own frames (Menu:update -> o.update)
do
  local okM, Menu = pcall(require, "src.zelda.tmc.Menu")
  if okM and type(Menu) == "table" then
    M.install()
    local up = Menu.update
    function Menu:update(input)
      local r = up(self, input)
      if not M.OFF and self.wake143 then
        M.wakeStep(self)
        if not self.white143 or self.white143 <= 0 then self.wake143 = nil; self.white143 = nil end
      end
      return r
    end
  end
end

return M
