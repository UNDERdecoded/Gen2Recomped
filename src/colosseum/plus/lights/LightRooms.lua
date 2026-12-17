-- COLOSSEUM+ NIGHT LIGHTS (lights round 1): per-ROOM overrides of the night lights (COLOSSEUM_PLUS.md 20.3).
-- Keyed by the + room's name ("plus:<id>"). Data only, original:
--   off = { ["<piece ref or prop id>"] = true }   -- these pieces / props give no light in this room
--   add = { { x, y, z, kind = "lamp" | "lantern" | "fire" | ..., r = u?, col = { r, g, b }?, i = n?, gy = ground y? } }
--         -- extra lights where the room has a light no piece carries (a lit doorway, a hidden fire)
-- Everything else comes from the pieces themselves (lights/LightTable + lights/LightPieces).
return {
}
