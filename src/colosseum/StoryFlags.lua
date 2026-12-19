-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY FLAGS (round 6): the game state the room scripts read and write.
--
-- No love.* here. One store of numbered flags; the scripts use them through
-- natives (ScriptNatives): 78 set, 79 clear, 81 test, 80 store a number,
-- 82 read the number. A flag set by 78 reads 1 through 82 and a value
-- stored by 80 tests true through 81 when not 0 (one store, two views).
--
-- STORY PROGRESS: the flags STORY_FIRST..STORY_LAST are the main story's
-- milestones. Each is set by exactly one script, in the order the story
-- visits the areas (round 6 survey: the Outskirt Stand at the low end,
-- Phenac, Pyrite, Phenac again, Agate, The Under, the hideouts ...), and
-- the NPCs' talk scripts test them newest first. So a STORY POINT is one
-- number p: every milestone <= p set, every later one clear. The debug
-- keys in the field step it; a save will keep the whole store.

local S = {}
S.__index = S

S.STORY_FIRST, S.STORY_LAST = 986, 1165
-- where Play starts: Wes and Rui have reached Phenac (the first Phenac
-- milestones set, nothing after)
S.START_POINT = 993

function S.new(t)
  local self = setmetatable({ v = {}, changes = 0 }, S)
  if type(t) == "table" then self:load(t) end
  return self
end

function S:get(id) return self.v[id] or 0 end
function S:test(id) return (self.v[id] or 0) ~= 0 end

function S:set(id, value)
  if type(id) ~= "number" then return end
  value = value == nil and 1 or value
  if value == 0 then value = nil end
  if self.v[id] ~= value then self.v[id] = value; self.changes = self.changes + 1 end
end

function S:clear(id) self:set(id, 0) end

-- the story point: every milestone up to p set, the later ones clear
function S:setStory(p)
  p = math.max(S.STORY_FIRST - 1, math.min(S.STORY_LAST, math.floor(p)))
  for id = S.STORY_FIRST, S.STORY_LAST do self:set(id, id <= p and 1 or 0) end
  self.story = p
  return p
end

-- the highest milestone with every earlier one set
function S:storyPoint()
  local p = S.STORY_FIRST - 1
  for id = S.STORY_FIRST, S.STORY_LAST do
    if self:test(id) then p = id elseif not (S.TEMP62 and S.TEMP62[id]) then break end -- story62: a temporary (area 1 / 2) milestone is zeroed by the game's floor start, not progress (field/FlagArea62)
  end
  return p
end

-- plain table for a save: { [id] = value }
function S:dump()
  local t = {}
  for k, v in pairs(self.v) do t[k] = v end
  return t
end

function S:load(t)
  self.v = {}
  for k, v in pairs(t) do if type(k) == "number" and type(v) == "number" and v ~= 0 then self.v[k] = v end end
end

function S:count()
  local n = 0
  for _ in pairs(self.v) do n = n + 1 end
  return n
end

return S
