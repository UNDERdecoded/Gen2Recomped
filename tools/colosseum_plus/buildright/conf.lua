-- polishwrap1: the BUILD-RIGHT audit app's conf - the repo's own conf, then its own save identity (BR_IDENTITY, default
-- "colosseum_r9" = the agents' kits) so the audit reads the save dir that holds the Colosseum cache + a COLOSSEUM+ slot.
local here = (love.filesystem and love.filesystem.getSource and love.filesystem.getSource()) or "."
local REPO = os.getenv("BR_REPO") or (here:gsub("[/\\]tools[/\\]colosseum_plus[/\\]buildright[/\\]?$", ""))
_G.BR_REPO = REPO
local chunk = assert(loadfile(REPO .. "/conf.lua"))
chunk()
local orig = love.conf
function love.conf(t)
  orig(t)
  t.identity = os.getenv("BR_IDENTITY") or "colosseum_r9"
  t.window.width = tonumber(os.getenv("W") or "") or t.window.width
  t.window.height = tonumber(os.getenv("H") or "") or t.window.height
end
