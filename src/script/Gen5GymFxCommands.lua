-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- BLACK / WHITE'S GYM ANIMATION COMMANDS (src/world/Gen5GymFx.lua draws
-- them). Gen5ScriptLink names these `bwgymop` with their one operand; the
-- handlers (ov10's table at +0x1B4CC, READ FROM CODE) hand the operand to
-- the loaded gym overlay, which starts a task and -- for 0x185 / 0x187 /
-- 0x188 / 0x189 -- parks the script on it (0x215897C) until it ends:
--   0x185 <n>       Nacrene's bookcase (ov40 0x21F37EC)
--   0x187 <switch>  Striaton's switch down (ov42 0x21F3834, mode 1)
--   0x189 <switch>  ...and back up (the same, mode 0)
--   0x188 <row>     Striaton's curtain (ov42 0x21F3888)
-- Nothing else changes: the scripts' own vars and movements carry the gyms'
-- rules as before.

local okCommands, Commands = pcall(require, "src.script.Commands")

local M = {}

function M.install(L)
  local function emit(s, row) s.out[#s.out + 1] = row end
  L.bwgymop = L.bwgymop or function(ins, s) emit(s, { "g5_gym_fx_op", ins.op, ins.args[1] }) end
  -- Driftveil's 0x190 <lift>: the lift is drawn moving (Gen5GymFx) and the
  -- script waits for it; the rule (Gen5DriftveilGym.move) runs unchanged as
  -- it arrives
  pcall(require, "src.script.Gen4Commands")
  local move = okCommands and Commands and Commands.g4_bw_lift_move
  if move and not M.wrappedLift then
    M.wrappedLift = true
    Commands.g4_bw_lift_move = function(ctx, n, ...)
      local frames = 0
      local ow = ctx and ctx.overworld
      if ow then
        local okV, G4 = pcall(require, "src.script.Gen4Commands")
        local v = math.floor((okV and G4.valueOf and G4.valueOf(ctx, n)) or tonumber(n) or 0)
        local okF, f = pcall(require("src.world.Gen5GymFx").liftMoving, ow, ctx.save, v)
        if okF then frames = f or 0 end
      end
      -- the ride first, then the rule's level change, as the lift arrives
      if frames > 0 and ctx and ctx.runner and ctx.runner.yield then
        Commands.wait(ctx, frames * require("src.world.Gen5GymFx").TICKS_PER_FRAME)
      end
      move(ctx, n, ...)
      if ow then pcall(require("src.world.Gen5GymFx").liftLanded, ow) end
    end
  end
  -- THE SHAFT RIDE between Driftveil's lobby and mine (Gen5GymFx.shaftRide;
  -- -- bwlifts1): 0x192 (the lobby car) / 0x191 (the mine's arrival lift)
  -- are linked as `noop` -- in an old cache without their operand -- so the
  -- op says whose row it is; 0x18A / 0x18B (unnamed, `bw_18A` / `bw_18B`)
  -- put the car where the ride in starts. Zones other than 97 / 98 are
  -- left as they were.
  -- THE ELITE FOUR'S RIDE (0x1A2 <n>, Gen5GymFx.e4Ride; -- bwlifts2): the
  -- ride model plays its frames with the room's sound cues while the script
  -- waits, then the player stands on the member's floor. A cache without the
  -- ride model keeps the old lift up the column (Gen4Commands.g4_bw_e4_lift).
  local e4lift = okCommands and Commands and Commands.g4_bw_e4_lift
  if e4lift and not M.wrappedE4 then  -- bwlifts2
    M.wrappedE4 = true
    Commands.g4_bw_e4_lift = function(ctx, n, ...)
      local ow = ctx and ctx.overworld
      local Fx = require("src.world.Gen5GymFx")
      local okV, G4 = pcall(require, "src.script.Gen4Commands")
      local v = math.floor((okV and G4.valueOf and G4.valueOf(ctx, n)) or tonumber(n) or 0)
      local okF, frames = false, 0
      if ow and ctx.runner and ctx.runner.yield then okF, frames = pcall(Fx.e4Ride, ow, ctx.save, v) end
      if not (okF and frames and frames > 0) then return e4lift(ctx, n, ...) end
      local tpf, at = Fx.TICKS_PER_FRAME, 0
      for _, cue in ipairs(Fx.e4Cues(v - 1)) do
        if cue[1] >= frames then break end  -- bwlifts2
        if cue[1] > at then Commands.wait(ctx, (cue[1] - at) * tpf); at = cue[1] end
        local name = cue[3] and "g4_stop_sound" or "g4_play_sound"
        if Commands[name] then pcall(Commands[name], ctx, cue[2]) end
      end
      if frames > at then Commands.wait(ctx, (frames - at) * tpf) end
      pcall(Fx.e4Land, ow)
    end
  end
  -- THE LEAGUE'S STATUE (0x1BB, Gen5GymFx.stairRide; -- bwlifts2): the
  -- platform sinks with the player, then the warp to zone 138 (30, 83) that
  -- Gen4ScriptVM's bw_1BB already made
  L.bw_1BB = function(_, s) emit(s, { "g5_league_stair" }) end  -- bwlifts2
  L.bw_18A = L.bw_18A or function(_, s) emit(s, { "g5_shaft_place" }) end  -- bwlifts1
  L.bw_18B = L.bw_18B or function(_, s) emit(s, { "g5_shaft_place" }) end  -- bwlifts1
  local noop = L.noop
  if noop and not M.wrappedNoop then  -- bwlifts1
    M.wrappedNoop = true
    L.noop = function(ins, s, ...)
      if ins and (ins.op == 0x191 or ins.op == 0x192) and require("src.core.GameVersion").isGen5() then
        return emit(s, { "g5_shaft_ride", ins.op })
      end
      return noop(ins, s, ...)
    end
  end
end

if okCommands and Commands then
  function Commands.g5_gym_fx_op(ctx, op, n)
    local value = n
    local okV, G4 = pcall(require, "src.script.Gen4Commands")
    if okV and G4 and G4.valueOf then value = G4.valueOf(ctx, n) end
    local frames = require("src.world.Gen5GymFx").op(ctx, tonumber(op), value)
    -- the script waits the task out, a field frame being two ticks
    if frames and frames > 0 and ctx and ctx.runner and ctx.runner.yield then
      Commands.wait(ctx, frames * require("src.world.Gen5GymFx").TICKS_PER_FRAME)
    end
  end
  -- -- bwlifts1: the shaft ride's two commands (see M.install)
  function Commands.g5_shaft_place(ctx)
    local ow = ctx and ctx.overworld
    if ow then pcall(require("src.world.Gen5GymFx").shaftPlace, ow) end
  end
  function Commands.g5_shaft_ride(ctx)
    local ow = ctx and ctx.overworld
    if not ow then return end
    local okF, frames = pcall(require("src.world.Gen5GymFx").shaftRide, ow)
    if okF and frames and frames > 0 and ctx.runner and ctx.runner.yield then
      Commands.wait(ctx, frames * require("src.world.Gen5GymFx").TICKS_PER_FRAME)
    end
  end
  Commands.meta = Commands.meta or {}
  Commands.meta.g5_gym_fx_op = { blocking = true }
  Commands.meta.g5_shaft_ride = { blocking = true }  -- bwlifts1
  -- -- bwlifts2: 0x1BB, the statue's platform down, then zone 138
  function Commands.g5_league_stair(ctx)
    local ow = ctx and ctx.overworld
    local Fx = require("src.world.Gen5GymFx")
    local okF, frames = false, 0
    if ow and ctx.runner and ctx.runner.yield then okF, frames = pcall(Fx.stairRide, ow) end
    if okF and frames and frames > 0 then
      if Commands.g4_play_sound then pcall(Commands.g4_play_sound, ctx, Fx.STAIR_SE) end
      Commands.wait(ctx, frames * Fx.TICKS_PER_FRAME)
      pcall(Fx.stairDone, ow)
    end
    return Commands.g4_warp(ctx, 138, 30, 83)
  end
  Commands.meta.g5_league_stair = { foreground = true, blocking = true }  -- bwlifts2
end

return M
