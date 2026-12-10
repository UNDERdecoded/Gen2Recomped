-- Round 105: the Dark Hyrule Castle bell timer (gSave.darknut_timer) as the cartridge runs it.
--
-- Why: the port counted the timer only in area $88 and never stopped it.  On the cartridge
-- script_CutsceneOrchestratorDarkNutsRoom starts it (StartDarkNutTimer: 10800 frames) and
-- sub_unk3_DarkHyruleCastleOutside_ZeldaStatuePlatform ($89:00) stops it on arrival (sub_080534AC).
-- In the port it ran on through Vaati Reborn / Vaati Transfigured and ran out in the 1F entrance
-- after the castle collapse: ResetTimerFlags cleared LV6_GUFUU1_GISHIKI $77 .. LV6_KANE_2ND $7E,
-- so the garden's VAATI3_START_MANAGER (needs $7B) deleted itself and Vaati's Wrath never came.
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * sub_080534AC (gameUtils.c), the statue platform's unk3 (room load, before the room's BGM):
--     LV6_KANE_START ($7C, FLAG_BANK_10) set -> clear it, darknut_timer = 0, SONG_STOP_BGM (the
--     room then starts its own song; R34.roomBgm no longer sees the bell).
--   * DarknutTimerHandler (UpdateTimerCallbacks, every GameMain_Update frame): counts down while
--     gArea.locationIndex == 29 -- every area of the castle ($88 .. $8D, $8F: gAreaMetadata's
--     location, read from the import) except the garden $89:01, whose StateChange sets
--     locationIndex 0; at 0 ResetTimerFlags (VaatiScripts' TIMER_FLAGS, unchanged).
-- SIMPLIFIED: the time-up MenuFadeIn(5, 6) (the aux cutscene of Zelda's statue) is not shown.
local M = {}

local LOCATION_DHC = 29
local BANK10, LV6_KANE_START = 10, 0x7C
local AREA_DHC_OUTSIDE = 0x89

local function bank10(f)
  local BANK = require("src.zelda.tmc.Field").BANK_OFFSET
  return BANK and BANK[BANK10 + 1]
end

-- gArea.locationIndex for the current room
function M.location(f)
  local r = f.room
  if not r then return 0 end
  if r.area == AREA_DHC_OUTSIDE and r.room == 1 then return 0 end -- sub_StateChange_DarkHyruleCastleOutside_Garden
  return (r.areaInfo and r.areaInfo.location) or 0
end

-- sub_080534AC
function M.stopTimer(f)
  local b = bank10(f)
  if not b or not f:flag("bank", LV6_KANE_START, b) then return false end
  f:setFlag("bank", LV6_KANE_START, false, b)
  f.save.darknutTimer = 0
  return true
end

-- R27A roomInit (the room's lists and code have run): the unk3 step for a room whose code
-- queued a song first (R34 fills only an empty one)
function M.roomInit(f)
  local r = f.room
  if r and r.area == AREA_DHC_OUTSIDE and r.room == 0 and M.stopTimer(f) then
    if f.queuedBgm == require("src.zelda.tmc.R34").BGM.FIGHT_THEME2 then f.queuedBgm = nil end
  end
end

do
  local R34 = require("src.zelda.tmc.R34")
  local bgm0 = R34.roomBgm
  if not R34._timer105 then
    R34._timer105 = true
    R34.roomBgm = function(f)
      local r = f.room
      if r and r.area == AREA_DHC_OUTSIDE and r.room == 0 and M.stopTimer(f) and f.bgm then
        pcall(f.bgm, f, nil) -- SoundReq(SONG_STOP_BGM)
      end
      return bgm0(f)
    end
  end
  local VS = require("src.zelda.tmc.VaatiScripts")
  local TIMER_FLAGS = VS.TIMER_FLAGS
  VS.darknutTick = function(f)
    local s = f.save
    if not s or not s.darknutTimer or s.darknutTimer <= 0 then return end
    if M.location(f) ~= LOCATION_DHC then return end
    s.darknutTimer = s.darknutTimer - 1
    if s.darknutTimer == 0 then
      if f:flag("bank", 0x79, 0x8C0) then f:setFlag("global", 0x1C, false) end -- LV6_ZELDA_DISCURSE -> ZELDA_CHASE
      for _, t in ipairs(TIMER_FLAGS) do
        if t[1] == 0 then f:setFlag("global", t[2], false) else f:setFlag("bank", t[2], false, t[1]) end
      end
    end
  end
end

return M
