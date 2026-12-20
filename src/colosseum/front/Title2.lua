-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TITLE'S "vs" PICTURES, PRESS START AND ITS TIMER (front round 2), read from
-- start.dol (USA) - the numbers below are code constants, not disc data. No love.* here.
--
-- * Window 0x13's element callback 0x8001F304 switches on the element number (+0x06):
--   elements 3835..3853 each belong to ONE of four sets; an element is shown (flag 2)
--   only when the set word r13 - 0x7FA8 equals its set, at x = its table x (0x802EF0A8
--   + n * 0x1C + 2) + (int) one of six slide offsets (0x803A1F88 + 0x10 .. + 0x24).
--   The set word starts at 3 (sdata) and the title scene's init (0x8002049C) adds 1
--   (mod 4) on every visit: the first title shows set 0 (Wes, Rui, Umbreon, Espeon).
-- * The same init puts the offsets at +300 / +400 / +500 (right-hand slots +0x10 /
--   +0x14 / +0x18) and -300 / -400 / -500 (left-hand +0x1C / +0x20 / +0x24), targets 0.
--   Every frame from state 0x1E on (0x8001EF78): step = 4 * (target - pos) * dt clamped
--   to [-6, 6] px; pos += step; when |target - pos| <= |step| or < 1, pos = target.
--   dt = ticks / tick rate (0x800D3088 / 0x800D37CC): 1/60 s a field frame.
-- * PRESS START (window 0x15): element 708 (the words) shown in states 0x1E..0x20;
--   element 3834 (the light outline words on menu_018) the same, alpha =
--   clamp(200 + 128 sin(pi * p * k), 0, 255), p += dt / 2 wrapping at 1 (r13 - 0x64E8),
--   k = 4 in state 0x1F (the second after START), else 2. No scaling: the scale pulse
--   1.1 + 0.1 sin (0x8002092C / 0x800209BC / 0x80020A4C) belongs to the OPTIONS page's
--   three rows (its controller 0x80020618), not to the title (round 1 had it there).
-- * The attract movie: from state 0x1E on, the title music 0x46A is polled
--   (0x801666BC); when it is no longer playing the state becomes 0x28 -> scene 0x39C.
--   There is no idle timer.
-- * A / START / B during the logo animation (states < 4, 0x8001F1E8: raw pad bits
--   0x1100 or 0x200): sound 0x46E, state 4 = fade kind 5 (to white) 0.5 s, 6 = wait,
--   7 = clip 2 looping + cam_logo_demo_stop + fade kind 4 (from white) 0.5 s -> 0x1E.
-- * START on PRESS START (state >= 4, menu pad bits 0x810): sound 0x4C2, the window's
--   task returns -> state 0x1F: one second (r13 - 0x64D8 += dt to 1.0) -> 0xC8 (the
--   memory card check) -> the top menu.

local T = {}

-- slot -> the offset word (0x803A1F88 + ...)
T.SLOT = { R1 = 0x10, R2 = 0x14, R3 = 0x18, L1 = 0x1C, L2 = 0x20, L3 = 0x24 }
T.START = { [0x10] = 300, [0x14] = 400, [0x18] = 500, [0x1C] = -300, [0x20] = -400, [0x24] = -500 }
-- element -> { set, offset word } (0x8001F304's cases 0xEFB..0xF0D)
T.VS = {
  [3835] = { 0, 0x1C }, [3836] = { 0, 0x20 }, [3837] = { 0, 0x10 }, [3838] = { 0, 0x14 },
  [3839] = { 1, 0x1C }, [3840] = { 1, 0x20 }, [3841] = { 1, 0x24 }, [3842] = { 1, 0x10 }, [3843] = { 1, 0x14 }, [3844] = { 1, 0x18 },
  [3845] = { 2, 0x1C }, [3846] = { 2, 0x20 }, [3847] = { 2, 0x10 }, [3848] = { 2, 0x14 }, [3849] = { 2, 0x18 },
  [3850] = { 3, 0x10 }, [3851] = { 3, 0x14 }, [3852] = { 3, 0x1C }, [3853] = { 3, 0x20 },
}
T.SET_START = 3
T.STEP_K, T.STEP_MAX, T.SNAP = 4, 6, 1
T.BAND_EL, T.WORDS_EL, T.COPY_EL = 3834, 708, 707
T.BAND_BASE, T.BAND_AMP, T.BAND_RATE = 200, 128, 0.5
T.SND_SKIP, T.SND_START = 0x46E, 0x4C2
T.AFTER_START = 1.0 -- seconds of state 0x1F
T.FADE = 0.5

-- the set word after one more visit
function T.nextSet(cur) cur = cur == nil and T.SET_START or cur; return (cur + 1) % 4 end

function T.newSlides()
  local s = {}
  for k, v in pairs(T.START) do s[k] = v end
  return s
end

-- one frame of 0x8001EF78's loop (dt in seconds)
function T.stepSlides(s, dt)
  if type(s) ~= "table" then return s end -- story r68: never pairs(nil) (see FrontEnd.update's title loop)
  for k, pos in pairs(s) do
    if pos ~= 0 then
      local step = T.STEP_K * (0 - pos) * dt
      if step > T.STEP_MAX then step = T.STEP_MAX elseif step <= -T.STEP_MAX then step = -T.STEP_MAX end
      pos = pos + step
      local rem = math.abs(0 - pos)
      if rem <= math.abs(step) or rem < T.SNAP then pos = 0 end
      s[k] = pos
    end
  end
  return s
end

-- (int) like fctiwz: toward zero
local function trunc(v) if v >= 0 then return math.floor(v) end; return -math.floor(-v) end
T.trunc = trunc

-- the elements of a set: { [element] = x offset }
function T.shown(set, slides)
  local out = {}
  for el, r in pairs(T.VS) do if r[1] == set then out[el] = trunc((slides and slides[r[2]]) or 0) end end
  return out
end

-- the band's phase and alpha (0..255)
function T.stepPhase(p, dt)
  p = (p or 0) + dt * T.BAND_RATE
  if p >= 1 then p = 0 end
  return p
end
function T.bandAlpha(p, afterStart)
  local k = afterStart and 4 or 2
  local a = T.BAND_BASE + T.BAND_AMP * math.sin(math.pi * p * k)
  if a > 255 then a = 255 end
  if a < 0 then a = 0 end
  return trunc(a)
end

return T
