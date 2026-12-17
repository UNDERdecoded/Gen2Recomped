-- Crystal's front-pic frame animations.
--
-- Only Crystal has them.  Its front pics carry extra tiles past the body
-- (CYNDAQUIL decompresses to 49 tiles for a 5x5 pic), and four ROM tables
-- describe how to swap those tiles in over time.  The import side does all
-- the decoding -- see RomExtractorGen2:gen2PicAnimation -- and leaves one
-- record per species:
--
--   def.picAnim = {
--     sheet  = "assets/generated/battle/anim/<mon>.png",  -- frames 1..N
--     count  = N, width =, height =,
--     play   = { { frame =, dur = }, ... },   -- <Mon>Animation, flattened
--     idle   = { ... },                       -- <Mon>AnimationIdle
--   }
--
-- Frame 0 is the untouched front pic, so it is NOT in the sheet: callers
-- fall back to the still they already have.  Durations are plain 60Hz
-- frames -- PokeAnim_GetDuration folds in a speed scaler, but every entry in
-- the PokeAnims table (34:$4042) passes 0 for it.
--
-- Playback here is `play` once, then `idle` once, then a hold on frame 0 --
-- the still.  That is a real PokeAnims sequence (34:$405C is cry / setup /
-- play / setwait / wait / idle / play / finish); none of the nine loops
-- forever, and looping the idle script would leave CYNDAQUIL flaring its
-- back every second for the whole battle.  The animation therefore plays
-- when the mon appears and when the summary page opens, exactly like the
-- cartridge, and then the pic settles.

local PicAnim = {}
PicAnim.__index = PicAnim

-- One frame image sliced out of a species' strip, keyed "<sheet>@<index>".
-- Weak-valued: a species nothing is drawing right now can be collected.
local frames = setmetatable({}, { __mode = "v" })

local function invalidate() frames = setmetatable({}, { __mode = "v" }) end
require("src.render.Assets").register(invalidate)

-- The record for `species`, or nil on Gold/Silver and for anything the
-- import could not decode.
function PicAnim.record(data, species, mon)
  local def = data and data.pokemon and data.pokemon[species]
  local anim = def and def.picAnim
  local key=require('src.pokemon.Sprites').formIndex(def,mon)
  if key and type(key)=='string' then
    anim=def.forms[key].picAnim
    -- An old import may have only the normal form strip. Keep the shiny
    -- still rather than flashing normal colours or the wrong form in motion.
    if anim and not anim.shinySheet and require('src.pokemon.Pokemon').isShiny(mon) then return nil end
  end
  if type(anim) ~= "table" or not anim.sheet then return nil end
  if type(anim.play) ~= "table" and type(anim.idle) ~= "table" then
    return nil
  end
  return anim
end

-- WHICH STRIP, which is a question only Gen 3 has.
--
-- Reported from play: "shiny pokemon during their emerald battle sprite
-- animation are turning to their normal non shiny colors and then after their
-- animation appear as their normal shiny colors".  The still pic had a shiny
-- picture and the animation STRIP did not, so a shiny lost its colours for
-- exactly the frames it was moving.
--
-- The cartridge has no such seam: it loads ONE palette for the battler and
-- draws every frame of every sheet through it.  This port decodes each sheet
-- with its palette baked in, so the shiny half is a second strip -- and this
-- is the one place that chooses between them.  Crystal has no shiny sheet and
-- falls through to the only one it has.
function PicAnim.sheetFor(anim, mon)
  if not anim then return nil end
  if anim.shinySheet and mon
     and require("src.pokemon.Pokemon").isShiny(mon) then
    return anim.shinySheet
  end
  return anim.sheet
end

-- Frame `index` (1-based) of `anim` as a standalone image, or nil.
-- Plain: no palette mapping, which is right for every caller that draws the
-- still pic plainly too (the summary page).  BattleState wants its own
-- SGB-coloured build and slices the strip itself.
function PicAnim.frameImage(anim, index, mon)
  if not (anim and index and index >= 1 and index <= (anim.count or 0)) then
    return nil
  end
  local sheet = PicAnim.sheetFor(anim, mon)
  local key = sheet .. "@" .. index
  local hit = frames[key]
  if hit then return hit end
  local ok, image = pcall(function()
    local Assets = require("src.render.Assets")
    local strip = Assets.imageData(sheet)
    local w, h = anim.width, anim.height
    local cell = love.image.newImageData(w, h)
    cell:paste(strip, 0, 0, (index - 1) * w, 0, w, h)
    return love.graphics.newImage(cell)
  end)
  if not ok or not image then return nil end
  frames[key] = image
  return image
end

-- A live player, or nil when this species has no animation.
--
-- It starts PAUSED on frame 0.  In battle the pic is not on screen yet when
-- the battler is built -- the silhouette slide and the "wants to fight!" box
-- come first, and a free-running clock would have burned the whole `play`
-- script before the mon was ever visible.  BattleState starts it on the
-- first frame it actually draws the pic; the summary screen, which is up
-- the moment it is constructed, starts it straight away.
function PicAnim.new(data, species, mon, side)
 local def=data and data.pokemon and data.pokemon[species]
 if def and def.gen5Animation then
  return require("src.pokemon.Gen5MonAnimPlayer").new(data,species,mon,side)
 end
  local anim = PicAnim.record(data, species, mon)
  if not anim then return nil end
  -- A FEMALE WITH HER OWN ART animates her own strip (picAnim.femaleSheet /
  -- femaleShinySheet, gen4-female-sprites-v1: the female pokegra sheet's two
  -- frames in each palette). An import from before those strips holds her
  -- still rather than flicking to the male frames while it plays.
  if def and def.spriteFrontFemale and side ~= "back" and type(mon) == "table"
     and (mon.gender ~= nil or mon.personality ~= nil) then
    local okG, g = pcall(require("src.pokemon.Pokemon").genderOf, data, mon)
    if okG and g == "female" then
      local shiny = require("src.pokemon.Pokemon").isShiny(mon)
      if not anim.femaleSheet or (shiny and not anim.femaleShinySheet) then return nil end
      local copy = {}
      for k, v in pairs(anim) do copy[k] = v end
      copy.sheet, copy.shinySheet = anim.femaleSheet, anim.femaleShinySheet
      anim = copy
    end
  end
  local self = setmetatable({ anim = anim, paused = true }, PicAnim)
  self:restart("play")
  return self
end

-- ...and the same, remembering the Pokemon whose colours the strip should be
-- drawn in.  `species` alone cannot answer that: two ZIGZAGOON differ.
function PicAnim.forMon(data, mon, side)
  local self = PicAnim.new(data, mon and mon.species, mon, side)
  if self then self.mon = mon end
  return self
end

function PicAnim:start()
  if not self.paused then return end
  self.paused = false
  self:restart("play")
end

function PicAnim:restart(which)
  local steps = self.anim[which]
  if type(steps) ~= "table" or not steps[1] then
    -- no such script: settle on the still and stop
    self.steps, self.index, self.left, self.which = nil, 1, 0, which
    return
  end
  self.which = which
  self.steps = steps
  self.index = 1
  self.left = steps[1].dur or 1
  self.clock = 0
end

-- dt in seconds; the scripts count 60Hz frames.
function PicAnim:update(dt)
  if self.paused or not self.steps then return end
  self.clock = (self.clock or 0) + (dt or 0) * 60
  while self.clock >= 1 do
    self.clock = self.clock - 1
    self.left = self.left - 1
    if self.left <= 0 then
      self.index = self.index + 1
      if not self.steps[self.index] then
        -- `play` hands over to `idle`; after `idle` the pic settles on the
        -- still and stays there until something restarts it
        if self.which == "lead155" then
          self:restart("play")
          if not self.steps then return end
          self.left = (self.steps[self.index].dur or 1) + 1
          goto continue155
        end
        if self.which ~= "play" and self.which ~= "gap155" then
          self.steps = nil
          return
        end
        -- r155: a menu's PokeAnims script holds the still between the two
        -- (SetWait / Wait, then Extra): `gap` frames, set by the caller
        if self.which == "play" and (self.gap or 0) > 0 then
          self.which, self.steps, self.index = "gap155", { { frame = 0, dur = self.gap } }, 1
        else
          self:restart("idle")
        end
        if not self.steps then return end
      end
      self.left = self.steps[self.index].dur or 1
    end
    ::continue155::
  end
end

-- r155: hold the still for `n` frames before `play` starts (a menu script's
-- CryNoWait / Setup frames, src/ui/Gen2Stats155.lua)
function PicAnim:lead(n)
  if (n or 0) <= 0 or self.paused then return end
  self.which, self.steps, self.index, self.left, self.clock = "lead155", { { frame = 0, dur = n } }, 1, n, 0
end

-- 0 = the untouched front pic.
function PicAnim:frame()
  if self.paused then return 0 end
  local step = self.steps and self.steps[self.index]
  return (step and step.frame) or 0
end

-- The current frame as an image, or nil to keep drawing the still.
-- `mon` is optional and is only about COLOUR: a shiny Gen 3 Pokemon animates
-- from its own strip.  A caller that has the Pokemon should pass it; one that
-- does not gets the ordinary sheet, which is what every caller got before.
function PicAnim:image(mon)
  local index = self:frame()
  if index <= 0 then return nil end
  return PicAnim.frameImage(self.anim, index, mon or self.mon)
end

-- Remember the Pokemon this player belongs to, so a caller that builds it
-- once and draws it many times does not have to pass it every frame.
function PicAnim:setMon(mon)
  self.mon = mon
  return self
end

return PicAnim
