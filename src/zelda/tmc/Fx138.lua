-- Round 138: SpecialFx_Init's own sound (specialFx.c) for every SPECIAL_FX.
--
-- PORT GAP: the port's special effects were silent; each caller played a sound of its own choosing (often the
-- cartridge's separate SoundReq, sometimes a stand-in).  On the cartridge SpecialFx_Init does
--   if (gUnk_0811F960[type].sfx != SFX_NONE && !(type2 & 0x40)) EnqueueSFX(gUnk_0811F960[type].sfx);
-- after the random variant of FX_BUSH / FX_GRASS_CUT is picked (the variant's own row).  A caller that passes type2
-- $40 creates the effect silently: the Pegasus Boots' and the sword's FX_DASH, the Keaton's dash, the Spear Moblin's
-- FX_DEATH puffs, the Mulldozer's dust (type 2), Vaati's Wrath eye / the V3 ball's FX_REFLECT2, the prologue Business
-- Scrub's FX_DEATH / FX_BIG_EXPLOSION2, the button's / boss door's / ice block's FX_DASH (quietFx below; the port draws
-- only some of those).
-- PORT: Fx137.init is wrapped at require time (no Field change): after its variant pick, the row's sfx is played
-- unless the effect was made through quietFx.  A sound the caller plays in the same frame with the same id is played
-- once (the cartridge's sound engine restarts one track for a doubled request; Carry95 already plays the row's
-- sound itself).  The sfx column is the import's existing Carry95.FX_SFX rows (gUnk_0811F960 .sfx) -- no import or
-- cache change.  Code constants only: SPECIAL_FX $0F, FX_DASH $11 (include/effects.h).
-- Also: DoTileInteraction (asm/src/player.s) plays no sound; the port's cut played SFX_14C (the wall bump's sound,
-- player.c) -- Objects:cut / SwordSkills.tileCut skip it while this module is on (the cut's sound is the bush /
-- grass effect's row).
local M = {}

M.OFF = false -- tests / harness before-after runs: true = silent effects (the round-137 path)
M.SPECIAL_FX = 0x0F
M.FX_DASH = 0x11
M.stats = { played = 0, quiet = 0, dedup = 0, none = 0 }

local quiet = 0

function M.on() return not M.OFF end

-- gUnk_0811F960[type].sfx (0 = SFX_NONE, also before a cache is attached)
function M.sfx(t)
  if M.testSfx then return M.testSfx[t] or 0 end
  local ok, T = pcall(function() return require("src.zelda.tmc.RomTables").t("Carry95.FX_SFX") end)
  local row = ok and type(T) == "table" and T[t]
  return (row and row.sfx) or 0
end

-- the same id twice in one frame, one of them an effect's: played once
local function wrapSound(f)
  local mt = getmetatable(f)
  local cls = mt and mt.__index
  if type(cls) ~= "table" or type(cls.sound) ~= "function" or cls.sound138 then return end
  local s0 = cls.sound
  cls.sound138 = s0
  cls.sound = function(self, id)
    if not M.OFF and self.frame then
      if self._sfx138f ~= self.frame then self._sfx138, self._sfx138f = {}, self.frame end
      local m = self._sfx138
      if m[id] == "fx" then M.stats.dedup = M.stats.dedup + 1 return end
      m[id] = m[id] or "caller"
    end
    return s0(self, id)
  end
end

function M.play(f, id)
  if f.frame then
    if f._sfx138f ~= f.frame then f._sfx138, f._sfx138f = {}, f.frame end
    if f._sfx138[id] then M.stats.dedup = M.stats.dedup + 1; f._sfx138[id] = "fx" return end
  end
  M.stats.played = M.stats.played + 1
  if f.sound then f:sound(id) end
  if f.frame then f._sfx138[id] = "fx" end
end

-- after Fx137.init (the effect's final type)
function M.init(f, e, obj, objType)
  if M.OFF or obj ~= M.SPECIAL_FX or not objType then return end
  wrapSound(f)
  if quiet > 0 then M.stats.quiet = M.stats.quiet + 1 return end
  local t = e.fxType137 or objType
  local id = M.sfx(t)
  if id == 0 then M.stats.none = M.stats.none + 1 return end
  e.fxSfx138 = id
  M.play(f, id)
end

-- CreateFx(parent, type, $40): the effect without its sound
function M.quietFx(f, x, y, t)
  if not (f and f.addFx) then return end
  quiet = quiet + 1
  local ok, err = pcall(f.addFx, f, x, y, M.SPECIAL_FX, t)
  quiet = quiet - 1
  if not ok then error(err, 0) end
end

function M.install()
  local ok, FX = pcall(require, "src.zelda.tmc.Fx137")
  if not ok or type(FX) ~= "table" or FX.fx138Installed then return end
  FX.fx138Installed = true
  local init0 = FX.init
  FX.init = function(f, e, obj, objType)
    init0(f, e, obj, objType)
    M.init(f, e, obj, objType)
  end
end
M.install()

return M
