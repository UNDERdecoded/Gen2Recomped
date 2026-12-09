-- Round 122: what the cartridge does to a save when a game starts, and where it keeps CONTINUE during the ending.
--
-- Found in play (round 122): the save written after the credits (r105) continued in Dark Hyrule Castle's garden with
-- ENDING still set: the outro's last lists ran again (the garden's Npc4E -> the Sanctuary entrance's
-- script_Npc4EFixedEverything -> the credits).  Two port gaps:
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/game.c GameTask_Transition, src/gameUtils.c ResetTmpFlags / ResetTimerFlags /
-- sub_08053144 / UpdatePlayerRoomStatus / CheckAreaDiscovery, src/roomInit.c
-- sub_StateChange_DarkHyruleCastleOutside_Garden; flag numbers from include/flags.h, USA build):
--   * GameTask_Transition (file select -> the game, every start / continue): FinalizeSave, the spawn from
--     gSave.saved_status, then ResetTmpFlags():
--       ResetTimerFlags(): darknut_timer = 0; LV6_ZELDA_DISCURSE set -> ZELDA_CHASE cleared; then cleared:
--         FLAG_BANK_10 LV6_GUFUU1_GISHIKI $77, LV6_GUFUU1_DEMO $78, LV6_ZELDA_DISCURSE $79, LV6_00_ESCAPE $7A,
--         LV6_GUFUU2_DEAD $7B, global ENDING $51, FLAG_BANK_10 LV6_KANE_START $7C, _1ST $7D, _2ND $7E,
--         LV6_SOTO_ENDING $7F;
--       cleared: FLAG_BANK_2 BILL00_SHICHOU_00 $1A, BILL0A_YADO_TAKARA_00 $28, BILL0C_SCHOOLR_00 $2A, FLAG_BANK_1
--         MACHI00_00 $C8, MACHI00_02 $C9, FLAG_BANK_2 MHOUSE06_00 $3C, MHOUSE14_00 $45, MHOUSE2_00_02 $49,
--         MHOUSE2_01_T0 $4B, MHOUSE2_02_KAME $4C, SHOP00_ITEM_01 $51, SHOP01_CAFE_01 $58 (the flipped Minish pots);
--       WATERBEAN_PUT $1B not set -> WATERBEAN_OUT $1A cleared; no Earth / Fire / Water Element ($40 / $41 / $42)
--         -> LV1_CLEAR $02 / LV2_CLEAR $03 / LV4_CLEAR $05 cleared.
--   * sub_08053144: ENDING set -> 0; else locationIndex != 0 and != gRoomTransition.location.  UpdatePlayerRoomStatus
--     copies the arrival status into gSave.saved_status only then, and CheckAreaDiscovery moves
--     gRoomTransition.location only then -- so during the ending nothing moves CONTINUE.
--   * sub_StateChange_DarkHyruleCastleOutside_Garden ($89:01) sets gArea.locationIndex = 0 (it runs before
--     UpdatePlayerRoomStatus): entering the garden never moves CONTINUE either.
-- PORT: M.run(game, save) is called from Game:startGame (after the save repairs) before Field.new; Field:enterRoom's
--   round-38 status rule (Field.lua) is wrapped here: with ENDING set, or in the garden, the status and the
--   field's current location are put back as they were.  SaveRepair106's flag restores are undone by M.run on every
--   start (the cartridge clears those flags on every start too), so its run is skipped once this module is loaded.
-- No game data here: the flag numbers are the decomp's enum values; the bank offsets come from the import
-- (Field.BANK_OFFSET).
local M = {}

M.G = { ENDING = 0x51, ZELDA_CHASE = 0x1C, WATERBEAN_OUT = 0x1A, WATERBEAN_PUT = 0x1B,
        LV1_CLEAR = 0x02, LV2_CLEAR = 0x03, LV4_CLEAR = 0x05 }
M.ITEM = { EARTH = 0x40, FIRE = 0x41, WATER = 0x42 }
M.ZELDA_DISCURSE = 0x79
-- ResetTimerFlags' list after ENDING: FLAG_BANK_10 entries
M.TIMER_BANK10 = { 0x77, 0x78, 0x79, 0x7A, 0x7B, 0x7C, 0x7D, 0x7E, 0x7F }
-- ResetTmpFlags' own list: { local bank, flag }
M.TMP = { { 2, 0x1A }, { 2, 0x28 }, { 2, 0x2A }, { 1, 0xC8 }, { 1, 0xC9 }, { 2, 0x3C }, { 2, 0x45 }, { 2, 0x49 },
          { 2, 0x4B }, { 2, 0x4C }, { 2, 0x51 }, { 2, 0x58 } }
M.GARDEN = { 0x89, 0x01 } -- AREA_DARK_HYRULE_CASTLE_OUTSIDE, the garden

local function bankBase(n)
  local ok, base = pcall(function() return require("src.zelda.tmc.Field").BANK_OFFSET[n + 1] end)
  return ok and base or nil
end
M.bankBase = bankBase

-- ResetTmpFlags on a save table; returns the list of flags it cleared (for the log / tests)
function M.reset(save, bases)
  if type(save) ~= "table" then return {} end
  save.flags = save.flags or {}
  save.flags.global = save.flags.global or {}
  save.flags.loc = save.flags.loc or {}
  local g, l, items = save.flags.global, save.flags.loc, save.items or {}
  local base = bases or { [1] = bankBase(1), [2] = bankBase(2), [10] = bankBase(10) }
  local done = {}
  local function clrG(i) if g[i] then g[i] = nil done[#done + 1] = string.format("global $%02X", i) end end
  local function clrL(bank, i)
    local b = base[bank]
    if b and l[b + i] then l[b + i] = nil done[#done + 1] = string.format("bank %d $%02X", bank, i) end
  end
  -- ResetTimerFlags
  save.darknutTimer = 0
  if base[10] and l[base[10] + M.ZELDA_DISCURSE] then clrG(M.G.ZELDA_CHASE) end
  for _, i in ipairs(M.TIMER_BANK10) do clrL(10, i) end
  clrG(M.G.ENDING)
  -- ResetTmpFlags' own list and rules
  for _, t in ipairs(M.TMP) do clrL(t[1], t[2]) end
  if not g[M.G.WATERBEAN_PUT] then clrG(M.G.WATERBEAN_OUT) end
  if (items[M.ITEM.EARTH] or 0) == 0 then clrG(M.G.LV1_CLEAR) end
  if (items[M.ITEM.FIRE] or 0) == 0 then clrG(M.G.LV2_CLEAR) end
  if (items[M.ITEM.WATER] or 0) == 0 then clrG(M.G.LV4_CLEAR) end
  return done
end

function M.run(game, save)
  local done = M.reset(save)
  if #done > 0 then
    local line = "start (ResetTmpFlags): cleared " .. table.concat(done, ", ")
    if game and game.log then pcall(game.log, game, line) end
  end
  return done
end

-- the status rule: true when entering (area, room) must not move CONTINUE
function M.keepStatus(save, area, room)
  local g = save and save.flags and save.flags.global
  if g and g[M.G.ENDING] then return true end
  return area == M.GARDEN[1] and room == M.GARDEN[2]
end

function M.install()
  local Field = require("src.zelda.tmc.Field")
  if not Field._load122 then
    Field._load122 = true
    local enter0 = Field.enterRoom
    M.enter0 = enter0
    Field.enterRoom = function(self, area, room, ...)
      local st, loc0 = self.save and self.save.status, self.curLocation
      local keep = st and loc0 ~= nil and M.keepStatus(self.save, area, room)
      local old
      if keep then old = { area = st.area, room = st.room, x = st.x, y = st.y, facing = st.facing, minish = st.minish, layer = st.layer } end
      local r = enter0(self, area, room, ...)
      if keep and self.save.status == st then
        for _, k in ipairs({ "area", "room", "x", "y", "facing", "minish", "layer" }) do st[k] = old[k] end
        self.curLocation = loc0
      end
      return r
    end
  end
  local okR, R106 = pcall(require, "src.zelda.tmc.SaveRepair106")
  if okR and type(R106) == "table" and not R106._load122 then
    R106._load122 = true
    M.repair106run = R106.run
    R106.run = function() return {} end -- its restores are cleared again by ResetTmpFlags on every start
  end
end
M.install()

return M
