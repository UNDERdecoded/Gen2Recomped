-- Round 112: the NPC talk natives no round had ported.  Found in play: the Minish Village's Forest Minish
-- (r18_village), SmallTownMinish under Hyrule Town (r56_g_yellow, Minish Link) and the Wind Tribe tower's people
-- (r77_h_tower) all took the A / R press and said nothing -- their scripts' Call went to a native the port did not
-- have (Script.missing: $0806021C, $0806E2DC, $0806C90C).  A scan of every script's `Call sub_xxxxxxxx` against the
-- port's natives (scratch) listed the rest of these NPCs' gaps.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/npc/forestMinish.c, smallTownMinish.c, townMinish.c, windTribespeople.c,
-- gregal.c, goron.c, castorWildsStatue.c; npcUtils.c ShowNPCDialogue):
--   forestMinish.c
--     sub_08060208 / sub_0806025C: ShowNPCDialogue(gUnk_08109DC8[type2][0]).
--     sub_0806021C: column 0, 1 with ITEM_JABBERNUT, 2 with ITEM_EARTH_ELEMENT, 3 with ITEM_MOLE_MITTS (the last
--       one had wins) -> ShowNPCDialogue(gUnk_08109DC8[type2][column]).
--     sub_080602BC (the Bomb Minish): ITEM_SKILL_SPIN_ATTACK -> (Random() & 1) + 2, else bombs below the bag's size
--       -> 1, else 0 -> MessageNoOverlap(gUnk_0810A362[i]).
--     script_ModBombs ($0806030C): ModBombs(intVariable).  sub_08060318: three times FindEntityByID(PLAYER_ITEM,
--       PLAYER_ITEM_BOMB, 2) -> CreateDeathFx, DeleteEntity.
--   smallTownMinish.c sub_0806E2DC: ShowNPCDialogue(gUnk_08114308[type2][max(global_progress - 2, 0)]) (8 a row).
--   townMinish.c sub_0806AED8: timer 0, then sub_0806AEE4 (the look; Natives40.lua).
--   windTribespeople.c sub_0806C90C: condition 0, then typeScriptFuncs[type2] (the pointer table at $08113A8C,
--     read from the ROM and dispatched by address): $0806C928 ShowNPCDialogue(gUnk_08113ABC[global_progress]);
--     $0806C944 messages $08113B0C[WARP_EVENT_END clear 0, else local $63 ? 1 : 2]; $0806C978 $08113B12[WARP_EVENT_END];
--     $0806C99C $08113B16[(WARP_EVENT_END ? 2 : 0) + SORA_ELDER_RECOVER]; $0806C9D0 $08113B1E[local $64 clear];
--     $0806C9F8 $08113B22[WARP_EVENT_END]; $0806CA1C / $0806CA2C TEXT_FESTIVAL $1B / $27; $0806CA3C / $0806CA4C
--     ShowNPCDialogue($08113B28 / $08113B30).  sub_0806CA5C: wait = $08113B38[unk_18++] (SFX_WIND2 for type2 10),
--     the command repeats while the wait is not 0.
--   gregal.c: sub_0806CCB4 condition = ANIM_DONE; sub_0806CCD0: frameSpriteSettings & $3F -> that animation +
--     animationState / 2, condition 1 (else 0); sub_0806CCF8 .. sub_0806CD4C: ChangeObjPalette($10A .. $110) (the
--     sick Gregal's colour coming back; healed, script_GregalSick runs $0806CD4C at once).
--   goron.c sub_080694D8: ShowNPCDialogue(gUnk_08111A94[type]); sub_0806948C: condition =
--     CheckKinstoneFused(GetFusionToOffer(this)).
--   castorWildsStatue.c sub_08067534: two FX_DEATH at x -+8, y + $1C (gUnk_08110E64), SFX_14C, InitScreenShake(40, 4);
--     sub_080676E0: up to 16 px over 32 frames (z = unk_19 / 2 - 16), 36 frames held, then GravityUpdate(24/256)
--     until down; the command repeats until then.
--   script.c sub_0807FC24 (the Oracles moved in, USA): SetLocalFlag(room 1 ? $CF : $D1); sub_0807FBA0: the entity at
--     scroll + (120, 80).
-- The dialogue tables are read from the player's ROM: the npcData range (Layout.MENU_DATA) and, for gUnk_08109DC8
-- (below that range), RomTablesCat "NpcTalk112.FOREST_DIALOG" (address + checksum only).  Listed in R27A.MODULES.
local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = {}

local N = require("src.zelda.tmc.Native").N
local function reg(addr, fn) if not N[addr] then N[addr] = fn end end
local function npcT(f) return require("src.zelda.tmc.Ppu").table({ A = f.assets }, "npcData") end
local function S27() return require("src.zelda.tmc.Story27Town") end
local function type2(e) return e.type2 or band(e.param or 0, 0xFF) end
local function inv(f, item) return (f:inventory(item) or 0) ~= 0 end
local function keepGoing(a) if a then a.flags = bor(a.flags or 0, 1) end end
local function stay(a) if a then a.commandSize = 0 end end

M.FOREST_DIALOG = require("src.zelda.tmc.RomTables").t("NpcTalk112.FOREST_DIALOG") -- gUnk_08109DC8[type2 * 4 + column]
M.A_BOMB_MSG = 0x0810A362                                -- gUnk_0810A362
M.A_SMALL_TOWN = 0x08114308                              -- gUnk_08114308[type2][8]
M.A_WIND_FUNCS = 0x08113A8C                              -- typeScriptFuncs
M.A_WIND_DIALOG, M.A_WIND_C944, M.A_WIND_C978 = 0x08113ABC, 0x08113B0C, 0x08113B12
M.A_WIND_C99C, M.A_WIND_C9D0, M.A_WIND_C9F8 = 0x08113B16, 0x08113B1E, 0x08113B22
M.A_WIND_CA3C, M.A_WIND_CA4C, M.A_WIND_WAITS = 0x08113B28, 0x08113B30, 0x08113B38
M.A_GORON_DIALOG = 0x08111A94                            -- gUnk_08111A94[type]
M.A_STATUE_DX = 0x08110E64                               -- gUnk_08110E64 (s8)
M.ITEM_MOLE_MITTS, M.ITEM_EARTH_ELEMENT, M.ITEM_SKILL_SPIN_ATTACK, M.ITEM_JABBERNUT = 0x13, 0x40, 0x48, 0x5B
M.WARP_EVENT_END, M.SORA_ELDER_RECOVER, M.LOCAL_64 = 0x58, 0x63, 0x64
M.TEXT_FESTIVAL_1B, M.TEXT_FESTIVAL_27 = 0x251B, 0x2527
M.SFX_WIND2, M.SFX_14C = 0xE8, 0x14C
M.FX_DEATH = 0x02
M.GREGAL_PALS = { [0x0806CCF8] = 0x10A, [0x0806CD04] = 0x10B, [0x0806CD14] = 0x10C, [0x0806CD20] = 0x10D,
                  [0x0806CD30] = 0x10E, [0x0806CD3C] = 0x10F, [0x0806CD4C] = 0x110 }

local function say(f, e, text) if text and text ~= 0 then f:message(text, e) end end
local function dialogueAt(f, e, addr)
  local t = npcT(f)
  if not t then return end
  return S27().dialogueAt(f, e, t, addr)
end

-- ---------------------------------------------------------------------- forestMinish.c
function M.forestRow(f, e, col)
  local d = M.FOREST_DIALOG[type2(e) * 4 + (col or 0)]
  if not d then return nil end
  local fn
  if band(rshift(d.w, 16), 0xF) == 5 then -- DIALOG_CALL_FUNC: data.func (sub_080601D4, Story54.lua)
    local port = N[band(d.a + d.b * 65536, 0xFFFFFFFE)]
    if port then fn = function(ff, ee) port(ff, ee, {}, nil) end end
  end
  return S27().dialogue(f, e, d.w, d.a, d.b, fn)
end
function M.forestColumn(f)
  local c = 0
  if inv(f, M.ITEM_JABBERNUT) then c = 1 end
  if inv(f, M.ITEM_EARTH_ELEMENT) then c = 2 end
  if inv(f, M.ITEM_MOLE_MITTS) then c = 3 end
  return c
end
function M.bombIndex(f, r)
  if inv(f, M.ITEM_SKILL_SPIN_ATTACK) then return band(r or S27().rand(f), 1) + 2 end
  local B = require("src.zelda.tmc.Bombs")
  if (f.save.stats.bombCount or 0) < B.bagSize(f) then return 1 end
  return 0
end
reg(0x08060208, function(f, e) M.forestRow(f, e, 0) end)
reg(0x0806025C, function(f, e) M.forestRow(f, e, 0) end)
reg(0x0806021C, function(f, e) M.forestRow(f, e, M.forestColumn(f)) end)
reg(0x080602BC, function(f, e)
  local t = npcT(f)
  if t then say(f, e, t.u16(M.A_BOMB_MSG + 2 * M.bombIndex(f))) end
end)
reg(0x0806030C, function(f, e, ctx) require("src.zelda.tmc.Bombs").mod(f, ctx.intVariable or 0) end) -- script_ModBombs
reg(0x08060318, function(f)
  local n = 0
  for _, b in ipairs(f.entities or {}) do
    if n >= 3 then break end
    if b.bomb and not b.deleted then
      f:addFx(b.x, b.y, 0x0F, M.FX_DEATH)
      b.deleted = true
      n = n + 1
    end
  end
end)

-- ---------------------------------------------------------------------- smallTownMinish.c / townMinish.c
function M.smallTownAddr(f, e)
  local d = math.max((f.save.progress or 1) - 2, 0)
  return M.A_SMALL_TOWN + type2(e) * 64 + d * 8
end
reg(0x0806E2DC, function(f, e) dialogueAt(f, e, M.smallTownAddr(f, e)) end)
reg(0x0806AED8, function(f, e)
  e.lookTimer = 0
  local look = N[0x0806AEE4]
  if look then look(f, e) end
end)

-- ---------------------------------------------------------------------- windTribespeople.c
local function warpEnd(f) return f:flag("global", M.WARP_EVENT_END) end
local function u16at(f, addr, i) local t = npcT(f) return t and t.u16(addr + 2 * i) or 0 end
M.WIND = {
  [0x0806C928] = function(f, e) dialogueAt(f, e, M.A_WIND_DIALOG + 8 * (f.save.progress or 1)) end,
  [0x0806C944] = function(f, e)
    local i = 0
    if warpEnd(f) then i = f:flag("local", M.SORA_ELDER_RECOVER) and 1 or 2 end
    say(f, e, u16at(f, M.A_WIND_C944, i))
  end,
  [0x0806C978] = function(f, e) say(f, e, u16at(f, M.A_WIND_C978, warpEnd(f) and 1 or 0)) end,
  [0x0806C99C] = function(f, e)
    local i = warpEnd(f) and 2 or 0
    if f:flag("local", M.SORA_ELDER_RECOVER) then i = i + 1 end
    say(f, e, u16at(f, M.A_WIND_C99C, i))
  end,
  [0x0806C9D0] = function(f, e) say(f, e, u16at(f, M.A_WIND_C9D0, f:flag("local", M.LOCAL_64) and 0 or 1)) end,
  [0x0806C9F8] = function(f, e) say(f, e, u16at(f, M.A_WIND_C9F8, warpEnd(f) and 1 or 0)) end,
  [0x0806CA1C] = function(f, e) say(f, e, M.TEXT_FESTIVAL_1B) end,
  [0x0806CA2C] = function(f, e) say(f, e, M.TEXT_FESTIVAL_27) end,
  [0x0806CA3C] = function(f, e) dialogueAt(f, e, M.A_WIND_CA3C) end,
  [0x0806CA4C] = function(f, e) dialogueAt(f, e, M.A_WIND_CA4C) end,
}
function M.windFunc(f, e)
  local t = npcT(f)
  if not t then return nil end
  return band(t.u32(M.A_WIND_FUNCS + 4 * type2(e)), 0xFFFFFFFE)
end
reg(0x0806C90C, function(f, e, ctx)
  ctx.condition = 0
  local fn = M.WIND[M.windFunc(f, e) or 0]
  if fn then fn(f, e, ctx) end
end)
reg(0x0806CA5C, function(f, e, ctx, a)
  local t = npcT(f)
  local i = ctx.unk18 or 0
  ctx.unk18 = i + 1
  ctx.wait = t and t.u8(M.A_WIND_WAITS + i) or 0
  if type2(e) == 10 and f.sound then f:sound(M.SFX_WIND2) end
  if ctx.wait ~= 0 then stay(a) end
end)

-- ---------------------------------------------------------------------- gregal.c
local function animDone(e) local an = e.anim return an and (an.done or band(an.flags or 0, 0x80) ~= 0) end
reg(0x0806CCB4, function(f, e, ctx) ctx.condition = animDone(e) and 1 or 0 end)
reg(0x0806CCD0, function(f, e, ctx)
  local t = band(e.anim and e.anim.flip or 0, 0x3F)
  if t ~= 0 then
    e.staticFrame = nil
    e.field80 = t + rshift(e.animationState or 4, 1)
    ctx.condition = 1
  else
    ctx.condition = 0
  end
end)
function M.setPalette(f, e, pal) -- ChangeObjPalette
  if e.palId112 == pal then return end
  e.palId112 = pal
  local A = f.assets
  if A and A.objPalette then e.palette = A:objPalette(pal, f.room and f.room.atlas and f.room.atlas.palettes) end
  e.def = setmetatable({ palette = pal }, { __index = e.baseDef112 or e.def })
end
for addr, pal in pairs(M.GREGAL_PALS) do
  reg(addr, function(f, e) e.baseDef112 = e.baseDef112 or e.def; M.setPalette(f, e, pal) end)
end

-- ---------------------------------------------------------------------- goron.c
reg(0x080694D8, function(f, e) dialogueAt(f, e, M.A_GORON_DIALOG + 8 * (e.form or 0)) end)
reg(0x0806948C, function(f, e, ctx, a)
  local k = e.fuser
  ctx.condition = (k and k >= 1 and k <= 100 and f:kinstoneFused(k)) and 1 or 0
  keepGoing(a)
end)

-- ---------------------------------------------------------------------- script.c
-- sub_0807FC24 (script_DinMovedIn / FaroreMovedIn / NayruMovedIn, USA): SetLocalFlag(room 1 ? $CF : $D1)
reg(0x0807FC24, function(f) f:setFlag("local", (f.room and f.room.room == 1) and 0xCF or 0xD1, true) end)
-- sub_0807FBA0 (script_Npc4EFirstCloud): the entity at the screen's centre (scroll + 120, + 80)
reg(0x0807FBA0, function(f, e) e.x, e.y = (f.camX or 0) + 120, (f.camY or 0) + 80 end)

-- ---------------------------------------------------------------------- castorWildsStatue.c
reg(0x08067534, function(f, e)
  local t = npcT(f)
  for i = 0, 1 do
    local dx = 0
    if t then dx = t.u8(M.A_STATUE_DX + i); if dx >= 128 then dx = dx - 256 end end
    f:addFx(e.x + dx, e.y + 0x1C, 0x0F, M.FX_DEATH)
  end
  if f.sound then f:sound(M.SFX_14C) end
  if f.shake then f:shake(40, 4) end
end)
reg(0x080676E0, function(f, e, ctx, a)
  local s = ctx.unk18 or 0
  if s == 0 then ctx.unk18, ctx.unk19 = 1, 0x20
  elseif s == 1 then
    e.z = 16 - rshift(ctx.unk19 or 0, 1)
    ctx.unk19 = (ctx.unk19 or 1) - 1
    if ctx.unk19 == 0 then ctx.unk18, ctx.unk19 = 2, 0x24 end
  elseif s == 2 then
    ctx.unk19 = (ctx.unk19 or 1) - 1
    if ctx.unk19 == 0 then ctx.unk18 = 3; e.zv = 0 end
  else
    local nz = (e.z or 0) + (e.zv or 0)
    e.zv = (e.zv or 0) - 24 / 256
    if nz <= 0 then e.z, e.zv = 0, 0 return end -- GravityUpdate 0: down, the script goes on
    e.z = nz
  end
  stay(a)
end)

return M
