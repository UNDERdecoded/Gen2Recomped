-- ADVENTURE RED'S KEY ITEMS THAT DO SOMETHING OF THEIR OWN in the field.  In the patched ROM each has a field-use
-- function that closes the bag first (gItems + 0x1C -> SetUpItemUseOnFieldCallback) and then opens a screen or runs a
-- script; one door for the bag's USE and for the SELECT button.
local ArKeyItems = {}

ArKeyItems.SCREENS = { FASHION_BOX = "src.ui.ArFashionBox", LENS = "src.ui.ArLens" }
ArKeyItems.SCRIPTS = { EVOL_CORAL = "S071FBF8", SHINY_CHARM = "S07241CC" }

function ArKeyItems.handles(id)
  return (ArKeyItems.SCREENS[id] or ArKeyItems.SCRIPTS[id]) ~= nil
    and require("src.core.GameVersion").get() == "adventure_red"
end

--- Use `id` on the field.  `closeBag` takes the bag off the screen (nil from the SELECT button); `reopen` brings the
--- Start menu back for the screens that end on it.  Answers whether the item was one of these.
function ArKeyItems.use(game, id, closeBag, reopen)
  if not ArKeyItems.handles(id) then return false end
  if ArKeyItems.SCREENS[id] then
    if closeBag then closeBag() end
    game.stack:push(require(ArKeyItems.SCREENS[id]).new(game, { reopen = reopen }))
    return true
  end
  local rows = require("src.script.Gen3ScriptVM").compile(game.data, ArKeyItems.SCRIPTS[id])
  local ow = game.overworld
  if not rows then
    require("src.core.Logger").warn("%s: script %s is not in this import -- import the ROM again", id, ArKeyItems.SCRIPTS[id])
    return false
  end
  if not (ow and ow.runner) or ow.runner:isRunning() then return false end
  if closeBag then closeBag() end
  ow.runner:run(rows, { mapId = ow.map and ow.map.id })
  return true
end

return ArKeyItems
