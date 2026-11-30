-- A Gen 2 PC box's name for the box screens (round 115).
--
-- The save's own name first (a cartridge save import carries wBoxNames;
-- Polished Crystal's codec reads its storage names), else the name a new
-- game gets on that cartridge -- SetDefaultBoxNames' prefix and the number
-- (field.gen2BoxNames, src/import/Gen2BoxNames.lua).  nil off Gen 2, or
-- with neither, so the caller keeps its own "BOX n".
local M = {}

function M.name(game, i)
  if not require("src.core.GameVersion").isGen2() then return nil end
  i = tonumber(i)
  if not i then return nil end
  local save = game and game.save
  local nm = save and type(save.boxNames) == "table" and save.boxNames[i]
  if type(nm) == "string" and nm ~= "" then return nm end
  local field = game and game.data and game.data.field
  local prefix = field and type(field.gen2BoxNames) == "table" and field.gen2BoxNames.prefix
  if type(prefix) == "string" and prefix ~= "" then return prefix .. i end
  return nil
end

return M
