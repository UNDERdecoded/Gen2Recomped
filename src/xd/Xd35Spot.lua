-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (round 35, -- xd35s): THE POKe SPOTS FROM THE GAME'S CODE. No game data here.
--
-- FROM CODE (start.dol; FORMATS "Round 35 (XD-STORY)"): native class 60 = 0x801B8500.
--   60.16 (spot)    0x802948EC  the snack picker: the spot holds at most 10; the player picks a count from 0 to
--                               min(spot + bag, 10) (0x8007CD64); the difference moves between the bag (item 0x1FF)
--                               and the spot; returns the difference (sound 0x576 when not 0). A spot left empty
--                               clears its two timers.
--   60.17 (spot)    0x80294D4C  the POKeMON at the spot (species, 0 = none)
--   60.18 (spot, n) 0x80294D80  the spot's snacks = n (0 clears the timers)
--   60.19 (spot)    0x80294DF0  the spot's snacks
--   60.20 (spot)    0x80294C48  1 when the spot's POKeMON is shiny (its personality vs the trainer id, xor < 8)
-- Each spot is a 0x1C row ([r13 - 0x7494], count [[r13 - 0x7498]]) of game-value ids: +0 snacks, +4 the wait
-- timer, +8 the second timer (wait checks / eating), +0xC species, +0x10 personality, +0x14 "closed", +0x18 its
-- encounter table (rows of 12 bytes: u8 min level, u8 max level, u16 species, u16 0, u16 percent, u32 eat time).
-- The timer callback 0x80294E1C (registered 0x80294C18 -> 0x8014F7BC) runs every spot that holds snacks:
--   * no POKeMON (0x80294EE0): skipped while the player is in the spot's own room (0x802FAE98) or the spot is
--     closed. wait += t; wait < K[1] (500): nothing; wait >= K[2] (3000): one comes; else check += t and when
--     check >= K[3] (500): random % K[4] (3) == 0 -> one comes, else check -= K[3].
--   * a POKeMON there (0x8029502C): eat += t; eat >= its eat time -> eat -= eat time, snacks - 1; no snacks left:
--     it leaves (species 0, wait 0).
--   * one comes (0x80295248): when the story (value 0x3C4) has passed the special row K[5]'s mark and value K[6]
--     equals K[7], the special roll (0x80295690): MUNCHLAX (special row 1) percent p1 if no spot has one, then
--     BONSLY (row 2) p2 (p1 + p2 when no MUNCHLAX anywhere), else the spot's table. Otherwise (0x802952CC):
--     BONSLY p2 if no spot has one, else the spot's table by its percents (random % 100 over the running sum).
--     The new one: species set, the second timer 0; its personality from the trainer (rows 413 / 414) or random.
-- The tables (the spots' encounter rows, the K constants, the special rows) live in common_rel: the cache does not
-- carry them yet (next import: `xd_r35.lua` spots35 = { n = count, k = { min, force, step, odds, storyMark, value,
-- valueIs }, special = { MUNCHLAX row, BONSLY row }, spots = { [0] = { rows }, ... } }; a row = { min, max, species,
-- pct, eat }).
-- The timer's unit: 7.0 units walked a tick (xd40s, M.walked; was seconds of field time). RECONSTRUCTED: the picker (the port takes the most it may).

local M = { ON = true }
M.SNACK_ITEM = 511 -- 0x1FF
M.CAP = 10 -- 0x80294968: a spot holds at most 10
M.TABLES = nil -- the spots35 table (cache, or a harness)
M.stats = { ticks = 0, comes = 0, eaten = 0, left = 0, last = nil }

-- (pure) a spot's state in the save
function M.spot(st, k)
  st.spots20 = st.spots20 or {}
  local sp = st.spots20[k]
  if not sp then sp = { snacks = 0 }; st.spots20[k] = sp end
  sp.wait, sp.check, sp.species, sp.pid = sp.wait or 0, sp.check or 0, sp.species or 0, sp.pid or 0
  return sp
end

-- (pure) 0x80294D80: snacks = n; 0 clears the timers
function M.setSnacks(sp, n)
  sp.snacks = n
  if n == 0 then sp.wait, sp.check = 0, 0 end
end

-- (pure) 60.16: the picker's count (the port: as many as it may), the bag and spot updated; returns the difference
function M.putSnacks(st, k, want)
  local sp = M.spot(st, k)
  st.items = st.items or {}
  local bag = st.items[M.SNACK_ITEM] or 0
  local max = math.min(sp.snacks + bag, M.CAP)
  local n = want and math.max(0, math.min(want, max)) or max
  local d = n - sp.snacks
  if d == 0 then return 0 end
  M.setSnacks(sp, n)
  local left = bag - d
  st.items[M.SNACK_ITEM] = left > 0 and left or nil
  st.dirty = true
  return d
end

-- (pure) the species of a table row picked by r in [0, 100)
function M.pickRow(rows, r)
  local sum = 0
  for i, row in ipairs(rows or {}) do
    sum = sum + (row.pct or 0)
    if r < sum then return row, i end
  end
  return nil
end

local function anyHas(st, species)
  for _, sp in pairs(st.spots20 or {}) do if sp.species == species then return true end end
  return false
end

-- (pure) 0x80295248 / 0x802952CC / 0x80295690: the species that comes to spot k
function M.roll(st, T, k, rnd, special)
  local spec = T.special or {}
  local m, b = spec[1], spec[2]
  if special and m then
    local r = rnd(100) -- one roll (0x802957D8; the same value at 0x80295914)
    local mFree = not anyHas(st, m.species)
    if mFree and r < m.pct then return m.species, m end
    local p2 = b and b.pct or 0
    if b and not anyHas(st, b.species) and r < (mFree and (m.pct + p2) or p2) then return b.species, b end
  elseif b and not anyHas(st, b.species) and rnd(100) < b.pct then
    return b.species, b
  end
  local rows = T.spots and T.spots[k] or {}
  local row = M.pickRow(rows, rnd(100))
  return row and row.species or 0, row
end

-- (pure) one timer tick of t units for every spot; ctx = { room = the spot the player is in (or nil), story = n,
-- vals = function(id) -> value, rnd = function(n) -> 0 .. n - 1, trainer = id }
function M.tick(st, T, t, ctx)
  if not T then return end
  local K = T.k or {}
  for k = 0, (T.n or 3) - 1 do -- the game's spot numbers (0 = esaba_A); T.spots[k]
    local sp = st.spots20 and st.spots20[k]
    if sp and (sp.snacks or 0) > 0 then
      M.spot(st, k)
      if sp.species ~= 0 then
        local row
        for _, r in ipairs(T.special or {}) do if r.species == sp.species then row = r end end
        if not row then for _, r in ipairs(T.spots[k] or {}) do if r.species == sp.species then row = r end end end
        local need = row and row.eat or 0
        sp.check = sp.check + t
        if need > 0 and sp.check >= need then
          sp.check = sp.check - need
          sp.snacks = sp.snacks - 1
          M.stats.eaten = M.stats.eaten + 1
          if sp.snacks <= 0 then sp.snacks, sp.species, sp.wait = 0, 0, 0; M.stats.left = M.stats.left + 1 end
        end
      elseif ctx.room ~= k and not sp.closed then
        local w = sp.wait + t
        local comes = false
        if w >= (K.force or 3000) then comes = true
        elseif w >= (K.min or 500) then
          sp.check = sp.check + t
          if sp.check >= (K.step or 500) then
            if ctx.rnd(K.odds or 3) == 0 then comes = true else sp.check = sp.check - (K.step or 500) end
          end
        end
        sp.wait = w
        if comes then
          local special = K.storyMark and (ctx.story or 0) >= K.storyMark and K.value and ctx.vals and ctx.vals(K.value) == K.valueIs
          local sp_, row = M.roll(st, T, k, ctx.rnd, special)
          if sp_ and sp_ ~= 0 then
            sp.species, sp.check = sp_, 0
            sp.level = row and row.min and row.max and (row.min + ctx.rnd(row.max - row.min + 1)) or nil
            sp.pid = ctx.rnd(65536) * 65536 + ctx.rnd(65536)
            M.stats.comes = M.stats.comes + 1
            M.stats.last = { spot = k, species = sp_, level = sp.level }
          end
        end
      end
    end
  end
  M.stats.ticks = M.stats.ticks + 1
  st.dirty = true
end

-- (pure) 60.20: shiny by the personality and the trainer id
function M.shiny(pid, tid)
  local x = bit and bit.bxor(math.floor(pid / 65536) % 65536, pid % 65536, math.floor(tid / 65536) % 65536, tid % 65536) or 8
  return x < 8 and 1 or 0
end

-- xd40s: THE TIMER'S UNIT IS DISTANCE WALKED (start.dol): the field's per-frame pass 0x80150D80 -> 0x80150D10 ->
-- 0x80150C00 returns the player's move this frame (|new - old position|, 0x800B35C0 / 0x800B365C; 0 while a
-- field mode bit holds him), 0x8014F918 adds it to an accumulator (+0x35C of 0x804379F0) and, for every 7.0 units
-- (sdata2 r2 - 0x61C4), calls the registered callbacks with t = 1 (0x8014F890 -> 0x80294E1C, the spots: +1 a
-- call). So K = 500 / 3000 ticks = 3500 / 21000 units walked; standing still, a spot never fills. The port: the
-- player's 3D move per update (a jump of more than WARP40 - a warp, a floor change - is not a walk).
M.WALK40, M.STEP40, M.WARP40 = true, 7.0, 40
function M.walked(s)
  local p = s and s.f and s.f.player
  if not p then return 0 end
  local last = s._spot40
  local x, y, z = p.x or 0, p.y or 0, p.z or 0
  s._spot40 = { x, y, z, s.rec }
  if not last or last[4] ~= s.rec then return 0 end
  local dx, dy, dz = x - last[1], y - last[2], z - last[3]
  local d = math.sqrt(dx * dx + dy * dy + dz * dz)
  if d > M.WARP40 then return 0 end
  return d
end

-- the field: the spots' timer over field time (seconds) while a POKe SPOT table is known
M.ROOMS ={ esaba_A = 0, esaba_B = 1, esaba_C = 2 } -- 0x802FAE98: the spots' rooms (the natives' spot number)
function M.step(s, dt)
  local st = s and s.state
  if M.ON and not M.TABLES and not M._tried31 and s and s.f and s.f.cache then M._tried31 = true; M.TABLES = require("src.xd.Xd31Import").load(s.f.cache) end -- xd31c: cache 31's xd_r35.lua spots35
  if not (M.ON and st and st.spots20 and M.TABLES) then return end
  if M.WALK40 then s._spot35 = (s._spot35 or 0) + M.walked(s) * (M.RATE or 1) / M.STEP40 -- xd40s: one tick per STEP40 units WALKED (not field time)
  else s._spot35 = (s._spot35 or 0) + (dt or 0) * (M.RATE or 1) end
  if s._spot35 < 1 then return end
  local t = math.floor(s._spot35)
  s._spot35 = s._spot35 - t
  local room = s.rec and s.rec.archive and M.ROOMS[s.rec.archive]
  M.tick(st, M.TABLES, t, { room = room, story = st.vals and st.vals[964] or 0,
    vals = function(id) return st.vals and st.vals[id] or 0 end, rnd = function(n) return math.random(0, math.max(1, n) - 1) end })
end

-- xd40s: THE SPOT'S WILD BATTLE. esaba_A/B/C's wild_poke (the POKeMON at the spot, 60.17 /= 0) runs 42.16 with battle
-- 9 (the wild battle row; under_taker's trainer battle in the same script is 423). The port: battle WILD_BATTLE started
-- from a spot room with a POKeMON there is XdBattle's wild battle (opts.wild = { species, level }: the spot's species and
-- the level rolled when it came); the spot is left empty (species 0, snacks 0, timers 0) as the battle starts.
-- RECONSTRUCTED: the game's own copy of the spot's POKeMON into the battle and what it leaves at the spot after it.
M.WILD_BATTLE = 9

-- xd41s: THE SNACKS ON THE TRAY. esaba_*'s esa_draw reads 60.19 (the spot's snacks) and calls 45.19 (object, clip k, 0,
-- 0) with k = that count (0 .. 10): the room's tray set has a clip per count (clip k = k snacks), held (loop 0). The
-- port: the room's prop set with the most clips (>= TRAY_CLIPS) is that object; models/PropAnim.hold poses clip k at its
-- end. RECONSTRUCTED: the object handle (0x19A40000) -> set mapping is by clip count, not read.
M.TRAY_CLIPS = 11
function M.trayActor(props)
  local best, bn
  for _, a in ipairs(props and props.list or {}) do
    local n = a.m and a.m.anims and a.m.anims.clips and #a.m.anims.clips or 0
    if n >= M.TRAY_CLIPS and (not bn or n > bn) then best, bn = a, n end
  end
  return best, bn
end
-- xd42s: FROM CODE the handle is the room set (45.19 -> 0x801C960C -> 0x8029E360: the loaded model objects by id;
-- esa_draw's handle 0x19A41000 = room file << 16 | 0x1000 | 0 = SET 1, the doors' / SetClip11's rule). esaba_A's set 1
-- (kit probe tools/tray42.lua): 12 joints - j3 the one snack (DObj, HIDDEN 0x10) under j2, j4 .. j12 nine INSTANCES of
-- it (0x10001010) - and 11 clips of 1 - 2 frames holding only BRANCH (type 12) visibility keys: clip k shows j2 + the
-- first k - 1 instances (value 1 = shown). The import decodes no mesh from it (every joint hidden) and HsdAnim drops
-- type 12, so cache v31 has no such prop: the snacks need an import change (next XD cache bump; PLAN "Round 42").
-- The handle is resolved by set (SetClip11.setActor); the clip-count guess stays only as the fallback.
-- xd32c (XD cache 32): the import now decodes such sets (models/BranchVis32: the BRANCH-shown HIDDEN joints + their
-- instance copies; each BRANCH track -> 0 / rest-scale step scale tracks; rec.vis32 keeps models/ScenePose off the
-- "all shown" clip): esaba_A / B / C's tray = a 10-wedge snack cake, clip k = k wedges (kit xd/cache32 r32_tray_*).
function M.trayActorFor(props, handle)
  if handle then
    local ok, a = pcall(require("src.colosseum.models.SetClip11").setActor, props, handle)
    if ok and a then
      local n = a.m and a.m.anims and a.m.anims.clips and #a.m.anims.clips or 0
      return a, n
    end
  end
  return M.trayActor(props)
end
function M.tray(s, clip, handle)
  local archive = s and s.rec and s.rec.archive
  if not (archive and M.ROOMS[archive]) then return false end
  local a, n = M.trayActorFor(s.f and s.f.props, handle) -- xd42s: by the handle's set
  if not a then
    M.stats.trayMiss = (M.stats.trayMiss or 0) + 1
    M.stats.trayMissSet = handle and (handle % 0x10000 >= 0x1000 and handle % 0x10000 < 0x2000) and (handle % 0x10000 - 0x1000 + 1) or nil -- xd42s
    return false
  end
  local ok = pcall(require("src.colosseum.models.PropAnim").hold, a, clip, true)
  M.stats.tray = { clip = clip, clips = n, ok = ok }
  if s.log then pcall(s.log, s, ("xd41s: POKe SPOT tray: clip %d of %d (snacks)"):format(clip, n)) end
  return ok
end
function M.wildFor(st, archive, id, T, rnd) -- xd44s: + rnd (n -> 0 .. n - 1; default math.random)
  local k = archive and M.ROOMS[archive]
  if id ~= M.WILD_BATTLE or not k or not st then return nil end
  local sp = st.spots20 and st.spots20[k]
  if not (sp and (sp.species or 0) ~= 0) then return nil end
  local lv = sp.level
  do -- xd44s: FROM CODE, the level is rolled as the battle starts (0x801FB040: min + rnd() % (max - min + 1), the spot
    -- row's bytes); the arrival's roll (sp.level) is only kept when no row is known (no tables in this cache)
    local row
    for _, r in ipairs((T and T.spots and T.spots[k]) or {}) do if r.species == sp.species and not row then row = r end end
    for _, r in ipairs((T and T.special) or {}) do if r.species == sp.species and not row then row = r end end
    if row and row.min and row.max and row.max >= row.min then lv = row.min + (rnd or math.random)(row.max - row.min + 1) - (rnd and 0 or 1)
    elseif row and row.min and not lv then lv = row.min end
  end
  local w = { species = sp.species, level = lv or 10, spot = k, pid = sp.pid }
  sp.species, sp.snacks, sp.wait, sp.check, sp.level = 0, 0, 0, 0, nil
  st.dirty = true
  return w
end

function M.install(XS)
  if XS._xd35spot then return end
  XS._xd35spot = true
  do -- xd40s: the spot's wild battle (M.wildFor)
    local XB = require("src.xd.XdBattle")
    local oStart = XB.start
    XB.start = function(scripts, id, done, ...)
      if M.ON and scripts and not XB.nextWild then
        local ok, w = pcall(M.wildFor, scripts.state, scripts.rec and scripts.rec.archive, id, M.TABLES)
        if ok and w then
          XB.nextWild = w
          M.stats.battles = (M.stats.battles or 0) + 1
          M.stats.lastWild = w
          if scripts.log then pcall(scripts.log, scripts, ("xd40s: POKe SPOT %d wild battle: species %d level %d"):format(w.spot, w.species, w.level)) end
        end
      end
      return oStart(scripts, id, done, ...)
    end
  end
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    local r = oUpd(s, dt, ...)
    pcall(M.step, s, dt)
    return r
  end
end

return M
