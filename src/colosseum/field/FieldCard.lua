-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TRAINER CARD'S STATE (round 13), for the P*DA's card panel (window 0x97,
-- field/FieldPdaScreen): the player's trainer ID and the play time.
--
-- The rest of the card comes from the field state the port already keeps
-- (FieldShop: money, coupons; FieldNames: the player's name). The game draws
-- the ID as five digits ("IDNo." + the number) and the time as hours:minutes
-- (message 14049's control code 0x4C); both are kept here in a small file of
-- their own (the field's save file is FieldShop's), written when the P*DA
-- opens or closes and whenever the field saves.
--
-- Reconstructed: the ID is drawn at random once (the game draws its own at
-- the new game; the port's saves have none), the play time counts the
-- field's frames while the port runs (the game's clock counts the same way:
-- it is not read).

local C = {}
C.__index = C

C.FILE = "colosseum_card.lua"
C.MAX_SECONDS = 999 * 3600 + 59 * 60 -- the card's 999:59 cap (reconstructed)

local function ser(t)
  return ("return { version = 1, tid = %d, seconds = %.2f }\n"):format(t.tid, t.seconds)
end

-- the field's card (made / loaded once)
function C.get(field)
  if not field then return nil end
  if field.card then return field.card end
  local self = setmetatable({ f = field, tid = nil, seconds = 0, writes = 0 }, C)
  self:load()
  if not self.tid then
    local rnd = (love and love.math and love.math.random) or math.random -- (LOVE seeds its own)
    self.tid = rnd(0, 65535)
    self:save()
  end
  field.card = self
  return self
end

function C:load()
  if not (love and love.filesystem) then return false end
  local ok, src = pcall(love.filesystem.read, C.FILE)
  if not ok or type(src) ~= "string" then return false end
  local chunk = loadstring(src)
  if not chunk then return false end
  setfenv(chunk, {})
  local ok2, doc = pcall(chunk)
  if not ok2 or type(doc) ~= "table" then return false end
  if type(doc.tid) == "number" and doc.tid >= 0 and doc.tid <= 65535 then self.tid = math.floor(doc.tid) end
  if type(doc.seconds) == "number" and doc.seconds >= 0 then self.seconds = math.min(C.MAX_SECONDS, doc.seconds) end
  return true
end

function C:save()
  if not (love and love.filesystem) or not self.tid then return false end
  local ok = pcall(love.filesystem.write, C.FILE, ser(self))
  if ok then self.writes = self.writes + 1 end
  return ok
end

-- the field's clock (called once a drawn frame)
function C:tick(dt)
  if dt and dt > 0 and dt < 1 then self.seconds = math.min(C.MAX_SECONDS, self.seconds + dt) end
end

-- the card's strings
function C:idText() return ("%05d"):format(self.tid or 0) end
function C.timeText(seconds)
  local m = math.floor((seconds or 0) / 60)
  return ("%02d:%02d"):format(math.floor(m / 60), m % 60)
end
function C:time() return C.timeText(self.seconds) end
-- 10740 -> "10,740" (the card's money, as the reference shows it)
function C.grouped(n)
  local s = tostring(math.floor(n or 0))
  local neg = s:sub(1, 1) == "-"
  if neg then s = s:sub(2) end
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  if out:sub(1, 1) == "," then out = out:sub(2) end
  return (neg and "-" or "") .. out
end

return C
