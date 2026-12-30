-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BLACK BETWEEN ROOMS (round 67, start.dol USA + Dolphin captures).
--
-- User-visible bug: the port faded out (0.5 s), loaded the room inside one frame and faded straight back in - ~1
-- frame of black. The game stays black while the next floor loads: Dolphin e10 (Phenac, 30 captured frames a
-- second) walk-in M1_out -> M1_houseC_1F: fade out f5037-5050 (15), BLACK f5051-5119 (69), fade in f5120-5134 (15);
-- walk-out M1_houseC_1F -> M1_out: fade out f5399-5413, BLACK f5414-5496 (83), fade in f5497-5511.
--
-- FROM CODE (the floor task 0x800FF970, a coroutine that yields a frame with 0x800F0308):
--   * native 125 (0x8011388C) / native 95 (0x80113828) fill the transition record (0x80408378: +0 floor left, +4
--     floor, +8 pending, +0xC entry) and call 0x800FF58C: record +0x28 / +0x2C = common functions 8 / 9 (0x0596xxxx:
--     native 28 kind 2 / 3, a 0.5 s fade FROM / TO black), next mode 3;
--   * mode 2 (the running floor, 0x80100B24) runs +0x2C (fn 9, the fade to black, 0x80112780) before it returns;
--   * mode 3 tears the floor's tasks down (0x80112380, 0x8011274C ...), releases the floor's archive (0x8017B1CC: the
--     archive slot's count -1, freed at 0) and asks for the next one (0x8017B3E4 -> 0x8017E09C, the disc read);
--   * mode 1 waits a frame at a time until the archive slot says LOADED (0x8017B2CC: slot +0x48 == 1000), plus the
--     floor kind's shared archives (0x801123D4: 0x9A / 0x0C / 0x0B, each waited for the same way), then TWO more
--     frames (0x800FFA70 / 0x800FFA74), then mode 2: the floor's script phases (0x80100B24 states 1..3, each a frame or
--     more while their tasks run), and only at state 4 0x801127BC starts +0x28 = fn 8, the fade from black.
-- So the black lasts the disc read + decompression of what is not resident, + 2 frames + the floor's set-up phases:
-- not a constant in the code. MEASURED (two Dolphin points, e10): 69 / 83 captured frames. RECONSTRUCTED: the hold
-- in 30-a-second frames = M.BASE + M.PER_KB * the room archive's model kilobytes (the cache index's `bytes` of the
-- target archive's records - a size proxy: M1_houseC_1F 308 kB -> 69, M1_out 1020 kB -> 83), clamped to M.MIN..M.MAX.
-- Every room change taken through FieldEvents' fade (a door's walk-into row, a plane exit, a world-map arrival, a
-- scripted native 125 / 95, a lift) goes through the same floor task, so the same rule holds for all of them; the
-- 0.5 s fade each way stays (common fns 8 / 9). The port's own load runs inside the black (the first black frame),
-- and the room's set-up has run before the fade in starts, as in the game.
-- No game data here (the measured counts are frame counts of a capture). The switch: M.ON (false = round 66's one-frame black).

local M = {}
M.ON = true
M.FPS = 30          -- the field's captured frames a second (DoorHold66's time base)
-- story68: REFIT on three rooms (DOLPHIN r2's w_shop_run: M1_out -> M1_shop_1F black 31 frames - the model-kB rule of
-- round 67 said 68; w_hc_run: M1_out -> M1_houseC_1F 67, e10 69): the textures the archive's models name count too
-- (index `textures` w / h / mips / format at the GameCube's bits a texel = the bytes the floor reads in). Three
-- points, three constants, an exact fit (M1_out 1020 / 1434 kB -> 83, M1_houseC_1F 309 / 2183 -> 68 (69 / 67),
-- M1_shop_1F 242 / 808 -> 31). Checked on a FOURTH room not used in the fit: dolphin2 c54, M1_out -> M1_houseA_1F
-- (the mayor's house, Miror B.'s scene) black 77, the rule 76.2. RECONSTRUCTED.
M.BASE = -0.27      -- frames
M.PER_KB = 0.04703  -- frames per kB of the target archive's model records (the index's `bytes`)
M.PER_TEX_KB = 0.024617 -- frames per kB of those models' textures (GameCube sizes, every mip)
M.UNKNOWN = 61      -- frames for an archive without records in the index (the mean of the measured blacks)
M.BPP = { CMPR = 4, I4 = 4, C4 = 4, I8 = 8, IA4 = 8, C8 = 8, IA8 = 16, RGB565 = 16, RGB5A3 = 16, C14X2 = 16, RGBA8 = 32 }
M.MIN = 3           -- 2 frames after the load + the first set-up phase
M.MAX = 120
M.stats = { holds = 0, frames = 0, last = nil }

local sizeCache = setmetatable({}, { __mode = "k" })
local texCache = setmetatable({}, { __mode = "k" })

-- story68: the GameCube bytes of one texture record (w, h, mips, format)
function M.texBytes(d)
  if type(d) ~= "table" then return 0 end
  local bpp, t = M.BPP[d.f] or 16, 0
  for k = 0, math.max(1, d.mips or 1) - 1 do
    t = t + math.max(1, math.floor((d.w or 0) / 2 ^ k)) * math.max(1, math.floor((d.h or 0) / 2 ^ k)) * bpp / 8
  end
  return t
end

-- story68: the kilobytes of the textures the target archive's models name (each once); 0 when the index has none
function M.texKb(f, archive)
  local idx = f and f.index
  if not (archive and type(idx) == "table" and type(idx.textures) == "table") then return 0 end
  local per = texCache[idx]
  if not per then
    per = {}
    local seen = {}
    for _, list in pairs(idx) do
      if type(list) == "table" and list ~= idx.textures then
        for _, r in ipairs(list) do
          if type(r) == "table" and type(r.archive) == "string" and type(r.tex) == "table" then
            local a = r.archive
            seen[a] = seen[a] or {}
            for _, h in ipairs(r.tex) do
              if not seen[a][h] then seen[a][h] = true; per[a] = (per[a] or 0) + M.texBytes(idx.textures[h]) end
            end
          end
        end
      end
    end
    texCache[idx] = per
  end
  return (per[archive] or 0) / 1000
end

-- the target archive's model kilobytes (sum of the index records' `bytes`), nil when unknown
function M.kb(f, archive)
  if not (f and archive) then return nil end
  local idx = f.index
  if type(idx) ~= "table" then return nil end
  local per = sizeCache[idx]
  if not per then
    per = {}
    for _, list in pairs(idx) do
      if type(list) == "table" then
        for _, r in ipairs(list) do
          if type(r) == "table" and type(r.archive) == "string" and type(r.bytes) == "number" then
            per[r.archive] = (per[r.archive] or 0) + r.bytes
          end
        end
      end
    end
    sizeCache[idx] = per
  end
  local b = per[archive]
  return b and b / 1000 or nil
end

-- the black hold in seconds for a room change to `archive`
function M.seconds(f, archive)
  if not M.ON then return 0 end
  local kb = M.kb(f, archive)
  local frames = M.BASE + M.PER_KB * (kb or 0)
  if kb then frames = frames + M.PER_TEX_KB * M.texKb(f, archive) else frames = M.UNKNOWN end -- story68
  frames = math.max(M.MIN, math.min(M.MAX, frames))
  return frames / M.FPS
end

-- FieldEvents.updateFade, phase "in": true while the screen is held black (the floor still loading in the game)
function M.holding(ev, dt)
  local h = ev.black67
  if not h then return false end
  h.left = h.left - (type(dt) == "number" and dt or 0)
  M.stats.frames = M.stats.frames + 1
  if h.left > 1e-6 then ev.fade = 1; return true end
  ev.black67 = nil
  return false
end

-- cpflow1 (user 2026-12-28: "when I get to phenac I can't move the cutscene doesn't start"): the hold is counted only
-- by FieldEvents.updateFade in phase "in"; a caller that skips the fade-in (plus/road/RoadGate's seamless hand-off sets
-- ev.phase = nil) left ev.black67 set for ever - Field skips the floor's scripts while it is set, so the room's main
-- loop never ran: no arrival scene, native 31 never polled, the pad closed. A hold with no fade running is stale: dropped.
M.stats.stale = 0 -- cpflow1
function M.stale(ev) -- cpflow1
  if not (ev and ev.black67) or ev.phase then return false end
  ev.black67 = nil
  M.stats.stale = M.stats.stale + 1
  return true
end

-- right after the port's load (the fade out reached black)
function M.start(ev, archive)
  if not M.ON then return end
  local rec = ev.f and ev.f.rec
  if rec and rec.plusRoom then M.stats.plusSkipped = (M.stats.plusSkipped or 0) + 1; return end -- a COLOSSEUM+ room: not a disc floor (no archive to load)
  local s = M.seconds(ev.f, archive)
  if s <= 0 then return end
  ev.black67 = { left = s, total = s, to = archive }
  M.stats.holds = M.stats.holds + 1
  M.stats.last = { to = archive, s = s }
end

return M
