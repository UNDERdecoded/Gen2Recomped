-- towercoll1: the sandstone tower's fossils, ribs and broken columns are solid along their outline there, and as typed elsewhere. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local CF = require("src.colosseum.plus.assets.CollFit")
local fit = { { 0, 0, 14 }, { 20, 0, 12 }, { -22, 0, 12 } }
local function piece(ref) return { ref = ref, coll = { kind = "cyl", r = 14, fit = fit }, info = { bmin = { -38, 0, -22 }, bmax = { 32, 19, 22 } } } end
local ribs, sh = piece("fossil1.fossil_ribs"), { kind = "cyl", r = 14, fit = fit }
for i = 1, 7 do check(CF.prop("plus:st_f" .. i, { id = "r" }, sh, ribs, 0) == fit, "solid along its outline on floor " .. i) end
check(CF.prop("plus:fossil_lab", { id = "r" }, sh, ribs, 0) == fit, "and in the laboratory")
check(CF.prop("plus:st_f1", { id = "r" }, { kind = "box", w = 32, d = 18, fit = fit }, piece("fossil1.fossil_shell"), 0) == fit, "a typed box too")
check(CF.prop("plus:da_inn1", { id = "r" }, sh, ribs, 0) == nil, "elsewhere as typed")
check(CF.prop("plus:st_f1", { id = "r", solid = false }, sh, ribs, 0) == nil and CF.prop("plus:st_f1", { id = "r", coll = "none" }, sh, ribs, 0) == nil, "a record that says otherwise wins")
check(CF.road({ coll = { addCircle = function() error("added") end } }, { x = 0, z = 0 }, ribs, true) == false, "on a road as typed")
for _, r in ipairs({ "fossil1.fossil_horn", "original3.ruin_column" }) do check(CF.wants(r, { "cyl", r = 6 }), r .. " gets an outline") end
for _, r in ipairs({ "fossil1.stone_stair", "fossil1.sand_tower", "original3.ruin_column_b" }) do check(not CF.also(r), r .. " does not") end
print(("colosseum_towercoll1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
