-- Round 110: world event type 19 (KINSTONE_E: the Biggoron rises at the Veil Falls top) and the other script-driven
-- world events (13 / 16 / 20 / 21 / 22) as the cartridge plays them, and the KINSTONE_SPARK that sub_08055B70 drops into
-- every world-event room (also in Fusion32's view, where WorldEvent_n_1 now waits for its room flag $FF).
--
-- Before this round Fusion32 showed types 12 .. 23 as the room for 120 frames (no Biggoron, no NPC, no scripts) and
-- made every change as soon as the fade-in ended (no spark, ~5 s early).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/subtask/subtaskWorldEvent.c, src/worldEvent/worldEvent19.c,
-- src/worldEvent/worldEvent25.c sub_08055B70, src/object/kinstoneSpark.c, src/npc/bigGoron.c):
--   * Subtask_WorldEvent_Init: sub_08054974(id, 1) = LoadAuxiliaryRoom(area, room), the scroll at the room's origin +
--     (offsetX, offsetY); ClearRoomFlag($FF).  Subtask_WorldEvent_Update runs the event function, then
--     UpdateEntities / DrawEntities / UpdateScroll every frame (the field itself is not running).
--   * WorldEvent_19_0: sub_0804B0B0(area, room) (the room's property 1 list), LoadRoomEntityList(gUnk_080FEED4: BIG_GORON
--     types 0 / 5 / 10 with script_BigGoronKinstone1 / 2 / 3, types 1 / 2), LoadStaticBackground(2),
--     sub_0806D0B0(NULL) (BG1 = the Biggoron's layer), sub_08055B70(id, 0, 0, 0), SetFade(FADE_INSTANT, $10);
--     WorldEvent_19_1 does nothing: the scripts run the scene (read from the player's ROM: the spark falls, sets room
--     flag $FF; the body shakes, Link is spoken to, the hands come up onto the ledge with puffs, the body rises) and
--     the last one calls sub_08054968 (menuType = 2: Subtask_WorldEvent_End).
--   * Subtask_WorldEvent_End: no map marker -> SetFade(FADE_IN_OUT | FADE_BLACK_WHITE | FADE_INSTANT, $10), then
--     Subtask_FadeOut (back to the field).
--   * sub_08055B70(id, n, dx, dy): LoadRoomEntity(&gUnk_080FF378[n]) (a KINSTONE_SPARK with its script) at the world
--     event's (x + dx, y + dy) + the room's origin.
--   * KINSTONE_SPARK type 0 with flags & 2: action 0 runs the script's first frame, action 1 the script every frame,
--     GetNextFrame, deleted once animation 5 is done; ChangeObjPalette(gKinstoneWorldEvents[id].objPalette).
--     sub_080A0B28: LookAt(its own x, y), y -= $B0, not drawn (DoPostScriptAction 7 draws it again).
--   * The other script-driven events follow the same shape (WorldEvent_n_0 loads a list whose script waits for room flag
--     $FF, speaks, and ends with sub_08054968; WorldEvent_n_1 is empty): 13 (sub_0804B0B0, gUnk_080FF154: MUTOH),
--     16 (gUnk_080FF128: the GORON_MERCHANT arriving, spark 2), 20 (sub_0804B0B0, gUnk_080FF308: SYRUP), 21
--     (sub_0804B0B0, gUnk_080FF264: CARLOV), 22 (sub_0804B0B0, gUnk_080FF400: STAMP).
--   * Subtask_WorldEvent_End with a map marker: SUBTASK_LOCALMAPHINT (Fusion32's hint).
-- PORT: the aux room through Aux107 (a second Field: the scripts, BIG_GORON (Biggoron109), the BG1 body and the fades
-- run there); the world-event view (Fusion32) is not used for these types.  12 / 14 (sub_08018C58, HOUSE_DOOR_EXT),
-- 17 (the Gorons' natives) and 23 (FOREST_MINISH's own code ends it) keep Fusion32's view.
local M = {}

M.TYPE = 19
M.LIST = 0x080FEED4      -- gUnk_080FEED4 (worldEvent19.c)
-- WorldEvent_n_0 per type: prop1 = sub_0804B0B0, list = LoadRoomEntityList, spark = sub_08055B70's n
M.EVENTS = {
  [13] = { prop1 = true, list = 0x080FF154, spark = 0 },
  [16] = { list = 0x080FF128, spark = 2 },
  [19] = { prop1 = true, list = M.LIST, spark = 0, staticBg = 2, biggoron = true },
  [20] = { prop1 = true, list = 0x080FF308, spark = 0 },
  [21] = { prop1 = true, list = 0x080FF264, spark = 0 },
  [22] = { prop1 = true, list = 0x080FF400, spark = 0 },
}
M.SPARKS = 0x080FF378    -- gUnk_080FF378 (worldEvent25.c)
M.STATIC_BG = 2          -- LoadStaticBackground(2)
M.FLAG_SPARK = 0xFF      -- the spark's SetRoomFlag
M.KINSTONE_SPARK = nil   -- the object id is the list's (read from the ROM)
M.SPARK_RISE = 0xB0      -- sub_080A0B28
M.SPARK_LAST_ANIM = 5
M.FADE_SPEED = 0x10

local function log(f, s) if f and f.game and f.game.log then f.game:log(s) end end

-- sub_08055B70(id, n, dx, dy) in the aux field: the spark, or nil
function M.spark(aux, we, ev, n, dx, dy)
  local l = aux:entityListAt(M.SPARKS)
  local d = l and l[(n or 0) + 1]
  if not d then return nil end
  local c = {}
  for k, v in pairs(d) do c[k] = v end
  c.x, c.y = (we.x or 0) + (dx or 0), (we.y or 0) + (dy or 0)
  local n0 = #aux.entities
  local e = aux:spawn(c)
  e = e or aux.entities[n0 + 1]
  if e then
    e.spark110 = true
    e.oamPrio, e.spritePriority = 1, 0 -- spriteRendering.b3 = 1, spritePriority.b0 = 0
    if ev and ev.objPalette then e.palette = aux.assets:objPalette(ev.objPalette) end -- ChangeObjPalette
  end
  return e
end

-- WorldEvent_n_0 on the aux field
local function initEvent(c, cfg)
  return function(aux)
    local r = aux.room
    aux:setFlag("room", M.FLAG_SPARK, false) -- Subtask_WorldEvent_Init: ClearRoomFlag($FF)
    aux.we110 = c
    if cfg.prop1 then aux:loadEntityList(nil, r.entities and r.entities[1]) end -- sub_0804B0B0
    aux:loadEntityList(cfg.listOf and cfg.listOf(aux, c) or cfg.list) -- round 111: 17 / 18 pick the list by the event's entity (WorldEvent111.lua)
    if cfg.init then cfg.init(aux, c) end -- round 111: the rest of WorldEvent_n_0 (WorldEvent111.lua)
    if cfg.staticBg and not r.bg3 then
      local Bg3 = require("src.zelda.tmc.Bg3")
      pcall(Bg3.spawn, aux, { id = Bg3.STATIC, type = cfg.staticBg })
    end
    if cfg.biggoron then require("src.zelda.tmc.Biggoron109").bg1(aux) end -- sub_0806D0B0(NULL)
    M.spark(aux, c.we, c.ev, cfg.sparkOf and cfg.sparkOf(c) or cfg.spark, 0, 0) -- round 111: 17 / 18's n by the entity
    aux.fadeLevel, aux.fadeWhite = 1, false -- SetFade(FADE_INSTANT, $10): in from black
    aux:fade("in", false, M.FADE_SPEED)
    log(aux, "r110 world event " .. tostring(c.we.type) .. " started")
  end
end

-- Subtask_WorldEvent_End with a map marker: the local map hint (Fusion32's), then the fade back
local function hint(f, c, aux)
  local F32 = require("src.zelda.tmc.Fusion32")
  local v = { we = c.we, ev = c.ev, id = c.id, weId = c.weId, room = aux.room, phase = 2, t = 0, black = 0, white = 0,
              whiteDir = 0, out = 0, ents = {}, timer = 1, camX = aux.camX, camY = aux.camY }
  local ok, h = pcall(F32._hintStart, f, v)
  if not (ok and h) then return false end
  v.hint = h
  f.fusion32 = v
  return true
end

-- Fusion32.start: true when type `we.type` is played here
function M.start(f, id, ev, we, weId)
  local cfg = we and M.EVENTS[we.type]
  if not cfg then return false end
  if f.aux107 or f.isAux107 then return false end
  local Aux = require("src.zelda.tmc.Aux107")
  local c = { id = id, ev = ev, we = we, weId = weId, phase = 0 }
  local marker = ev and (ev.marker or 0) ~= 0
  local ok = Aux.open(f, {
    area = we.area, room = we.room, x = we.scrollX or 0, y = we.scrollY or 0, init = initEvent(c, cfg),
    done = function(aux)
      if not aux.we110done then return false end
      if marker then return true end
      -- Subtask_WorldEvent_End (no map marker): out to white, then back to the field
      if c.phase == 1 then return not aux:fadeActive() end
      c.phase = 1
      aux:fade("out", true, M.FADE_SPEED)
      return false
    end,
    close = function(ff, aux)
      if not (marker and hint(ff, c, aux)) then
        ff.fadeLevel, ff.fadeWhite = 1, true
        ff:fade("in", true, M.FADE_SPEED) -- Subtask_FadeOut
      end
      ff.we110Done = (ff.we110Done or 0) + 1
      log(ff, "r110 world event " .. tostring(we.type) .. " done")
    end,
  })
  if ok then f.we110 = c end
  return ok
end

-- ------------------------------------------------------------------ the spark in Fusion32's view
-- sub_08055B70 in the other world events (1 .. 15, 24, 25): the spark falls on the event's spot and its script sets room
-- flag $FF; WorldEvent_n_1 waits for that flag (and the fade) before the change (not type 25).  n per type: 12 uses the
-- spark from the bottom (1); 17's n is computed by its code (not modelled: no spark).
M.VIEW_SPARK = { [12] = 1, [17] = false, [18] = false, [0] = false }
M.NO_WAIT = { [25] = true }

-- the view's script host: room flags of the view, the rest from the field
local function viewHost(c, f)
  c.roomFlags = c.roomFlags or {}
  local h = { player = f.player, save = f.save, room = c.room }
  function h:flag(kind, idx, bank) if kind == "room" then return c.roomFlags[idx] == true end return f:flag(kind, idx, bank) end
  function h:setFlag(kind, idx, v, bank) if kind == "room" then c.roomFlags[idx] = v and true or nil return end return f:setFlag(kind, idx, v, bank) end
  function h:sound(id) if f.sound then f:sound(id) end end
  function h:callNative(fn, e, ctx)
    local Script = require("src.zelda.tmc.Script")
    return require("src.zelda.tmc.Native").call(f, fn, e, ctx, Script.active)
  end
  return h
end

local function viewSparkUpdate(c, f, e)
  local Script = require("src.zelda.tmc.Script")
  if e.ctx110 and not e.ctx110.stopped then
    local sync = Script.active.syncFlags
    e.ctx110:run(e, c.host110)
    Script.active.syncFlags = sync
    e.ctx110:postActions(e)
  end
  if e.objAnim ~= e.shownAnim then e.shownAnim = e.objAnim e.anim:set(e.spr, e.objAnim, true) else e.anim:update(1) end
  if e.objAnim == M.SPARK_LAST_ANIM and e.anim.done then e.deleted = true end
end

-- Fusion32.start: the spark of world event `c` in the view (c.spark110 = the entity); nil when none
function M.viewSpark(c, f, newEnt)
  local t = c.we and c.we.type
  local n = M.VIEW_SPARK[t]
  if n == false or t == nil or M.EVENTS[t] then return nil end
  n = n or 0
  local l = f.entityListAt and f:entityListAt(M.SPARKS)
  local d = l and l[n + 1]
  if not (d and f.mem and f.mem:valid(d.paramC or 0)) then return nil end
  local e = newEnt(c, f, d.id, d.paramA or 0, 0, c.we.x or 0, c.we.y or 0)
  if not e then return nil end
  if c.ev and c.ev.objPalette then e.pal = f.assets:objPalette(c.ev.objPalette) end -- ChangeObjPalette
  e.prio = 0 -- spritePriority.b0 = 0
  e.overTop = true -- spriteRendering.b3 = 1: over BG1 (priority 1)
  e.literalAnim, e.objAnim, e.shownAnim = true, 0, 0
  e.speed, e.animationState, e.field80, e.field82, e.interactType = 0x100, 4, 0, 0, 0
  e.ctx110 = require("src.zelda.tmc.Script").new(f.mem, d.paramC)
  e.viewUpdate = viewSparkUpdate
  c.host110 = viewHost(c, f)
  c.spark110 = e
  return e
end

-- Fusion32's WorldEvent_n_1 test: the fade is done and (with a spark) room flag $FF is set
function M.viewReady(c)
  if not c.spark110 or M.NO_WAIT[c.we.type] then return true end
  return c.roomFlags ~= nil and c.roomFlags[M.FLAG_SPARK] == true
end

-- the spark's own code each frame (KinstoneSpark sub_080A0AF0: deleted once animation 5 is done)
function M.frame(f)
  if not f.isAux107 or not f.entities then return nil end
  for _, e in ipairs(f.entities) do
    if e.spark110 and not e.deleted and e.objAnim == M.SPARK_LAST_ANIM and e.anim and e.anim.done then e.deleted = true end
  end
  return nil
end

do
  local N = require("src.zelda.tmc.Native").N
  local Script = require("src.zelda.tmc.Script")
  -- sub_080A0B28: LookAt(x, y); y -= $B0; spriteSettings.draw = 0
  N[0x080A0B28] = function(f, e, ctx)
    if ctx then
      ctx.unk19 = 8
      ctx.condition = 0
      ctx.tx, ctx.ty = e.x, e.y
    end
    e.angle = Script.angleTo(0, 0)
    e.y = e.y - M.SPARK_RISE
    e.hidden = true
  end
  -- sub_08054968: gMenu.menuType = 2 (Subtask_WorldEvent_End)
  N[0x08054968] = function(f)
    if f.isAux107 and f.we110 then f.we110done = true end
  end
end

return M
