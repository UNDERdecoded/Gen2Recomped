-- COLOSSEUM+ round 18 room "plus:p1_snag": the VAULT - the room the opening movie keeps the SNAG MACHINE in (COLOSSEUM_PLUS.md
-- 3.4 P1, chapter P1 "Last Job"'s CLIMAX). The disc's own machine room (S2_snatchroom_1: the movie's cage, its green
-- walls, the stair and the breach in its south wall the movie's Wes comes through in the smoke) BY REFERENCE; no collision
-- on the disc, so it is built from the room's own render triangles (`discColl`). Wes comes in through that breach (he
-- set the charge himself in the hall - the movie's own way in), walks to the cage, and takes the machine: the scene ends
-- at the opening movie's 22nd second (the machine on Wes's arm, the smoke) and the movie plays the escape and the
-- explosion (prologue/Prologue.seekOpening). The machine on its stand inside the cage is the + layer (a lamp stand and
-- the machine's red light; the movie's prop is pre-rendered, not on the disc).
--   entries: 1 inside the breach (south), facing the cage.
local TAKEN = { flag = "p1.machine" }
local NOT_TAKEN = { flag = "p1.machine", is = false }
return {
  kind = "room",
  id = "plus:p1_snag",
  base = "S2_building_1F_2",
  visual = "S2_snatchroom_1",
  discColl = { ceiling = 20, translucentFloors = true }, -- (the roof slab at 26 cut: Wes walks the floor at 0; the grates carry him)
  dirt = { x0 = -22, z0 = 56, x1 = 12, z1 = 68, u = { 0.82, 1.0 }, v = { 0.53, 0.70 }, mul = { 0.40, 0.42, 0.38 } }, -- smallbugs: the breach's bare plaster (prologue/Prologue.dirt)
  title = "SNAGEM HIDEOUT - THE VAULT",
  music = 0x3FA, musicNight = 0x3D1, -- cpprofix1: (only reached at night: the night shift's song, prologue/Prologue.roomMusic)
  backdrop = { kind = "none", around = "auto" }, -- polish13: the dark ground and ring round the building (audit e VOID; prologue/P1Backdrop `around`)
  entries = { { 0, 0, 50, 180 } },
  arrive = "p1.breach", -- round 18: the breach scene on arrival (prologue/Prologue.tick)
  props = {
    { id = "p1_stand", piece = "lights.lamp_stand", x = -12, y = 0, z = 24, f = 90, scale = 1.4, solid = false, when = NOT_TAKEN },
    { id = "p1_snagger", piece = "cipher_lab.machine_pipes", x = -12, y = 13, z = 24, f = 0, scale = 0.12, solid = false, when = NOT_TAKEN },
  },
  triggers = {
    { id = "p1_cage", x = 2, y = 0, z = 24, w = 10, d = 14, script = "p1.machine", when = NOT_TAKEN },
  },
  look = {
    glows = {
      { -12, 15, 24, 7, c = { 1.0, 0.2, 0.15 }, a = 0.55, pulse = 3, when = NOT_TAKEN },
      { 0, 10, 60, 26, c = { 0.85, 0.85, 0.8 }, a = 0.35, pulse = 0 },   -- the breach's smoke
      { 0, 18, 40, 18, c = { 0.7, 0.7, 0.68 }, a = 0.22, pulse = 0 },
    },
  },
}
