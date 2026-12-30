-- data/adventure_red/gen3_palings.lua -- ADVENTURE RED'S PALING PROFILE.
--
-- Same schema as data/firered/gen3_palings.lua; every number below was
-- MEASURED off Adventure Red's own metatile art (patched ROM SHA-1
-- b787edeb95f8b606ff33caaab3b257f24db6825c), read at 4x from the game's 2D
-- frame of MAP_G03_N00.  Nothing is
-- copied from FireRed's or Emerald's profile.
--
-- THE PALLET POST FENCE (primary 02D4A94).  Unlike FireRed's rail fence it
-- has NO RAIL: free-standing round-topped wooden posts.
--   374  east-west run: two posts per cell, drawn columns 1..6 and 9..14,
--        rows 0..13 (lit head rows 0..3, body 4..12, foot 13); rows 14..15
--        are bare ground in front of the posts.
--   372  north-south run: one lane at columns 1..6; a post every 8 rows
--        (heads at rows 1..3 and 9..11), so two posts per cell.
--   367  the corner where the north-south run (column 1..6) meets the
--        east-west run (columns 9..14).
-- Depth is set equal to width (square post), as the FireRed profile also
-- does for a fence drawn only face-on.
return {
  version = 1,
  game = "adventure_red",
  rom_sha1 = "b787edeb95f8b606ff33caaab3b257f24db6825c",
  primaries = {
    ["02D4A94"] = {
      palings = {
        {
          name = "adventure red pallet post fence",
          post = { w = 6, d = 6, h = 14 },
          face = { meta = 374, x = 1, y0 = 0, y1 = 13 },
          top  = { meta = 374, x = 1, z = 0 },
          -- no `rails` key: a post-only fence (an empty list is rejected)
          pieces = {
            [374] = { posts = { { 1, 10 }, { 9, 10 } } },
            [372] = { posts = { { 1, 2 }, { 1, 10 } } },
            [367] = { posts = { { 1, 2 }, { 1, 10 }, { 9, 10 } } },
            -- PHASE 2 (2026-10-13): the rest of the fence family, measured the
            -- same way off the 20x tile sheet.  Lanes are
            -- columns 1..6 and 9..14; a lane that carries TWO heads (rows 0..3 and
            -- 9..11, no foot) is a north-south run, a lane with one head and a
            -- foot at row 13 is a single post.
            --   POSTS STAND AT DEPTH 2 AND 10 IN A RUN (feet at rows 5 and 13, a pitch
            --   of 8).  A post's CAP is drawn in the cell BEHIND it, so the depth-2 post
            --   of a cell is capped in the cell above: a column's TOP cell (364, 365,
            --   388) has no cell above and so no depth-2 post (it was a ghost behind the
            --   corner), and its BOTTOM cell (367, 366) does need one -- the cap above
            --   it is drawn, only its body is hidden behind the corner post.
            --   364, 365  west lane two heads: the post at depth 10 (cap row 0) and the
            --             cap of the NEXT cell's depth-2 post (row 9); east lane the
            --             row's footed post
            --   366       two footed posts (a 374 with a shaded north-east corner)
            --   373       east lane two heads: 372 mirrored
            --   388       west lane two heads: the same drawing as 372
            --   380, 381  two footed posts like 374, with a tree canopy drawn over
            --             the lower middle (the tree is a later phase's model)
            [364] = { posts = { { 1, 10 }, { 9, 10 } } },
            [365] = { posts = { { 1, 10 }, { 9, 10 } } },
            [366] = { posts = { { 9, 2 }, { 1, 10 }, { 9, 10 } } },
            [373] = { posts = { { 9, 2 }, { 9, 10 } } },
            [388] = { posts = { { 1, 10 } } },
            --   389, 399  east lane: 388 mirrored, and a run's last post; 398 the same on the west lane
            [389] = { posts = { { 9, 10 } } },
            [398] = { posts = { { 1, 2 }, { 1, 10 } } },
            [399] = { posts = { { 9, 2 }, { 9, 10 } } },
            [380] = { posts = { { 1, 10 }, { 9, 10 } } },
            [381] = { posts = { { 1, 10 }, { 9, 10 } } },
          },
        },
      },
    },
  },

  -- OVERHEAD FIGURES (same schema as data/firered/gen3_palings.lua): the
  -- wooden signpost is drawn over TWO cells -- metatile 15 (board body, post,
  -- shadow; MB_SIGNPOST, pinned `signpost`) and metatile 7 directly above it
  -- (the post's head and the board's top edge, on the above-player layer).
  -- Seen at MAP_G03_N19 (19,23)/(19,24) and Pallet's signs.  `under` must be
  -- metatile 7's own layer 1; Structures.overheadFor verifies that at runtime
  -- and DROPS a figure whose `under` does not match.  1 is the plain grass
  -- metatile metatile 7 is drawn over in the 2D frame.
  overhead = {
    ["TILESET_02D4A94_02D4AAC"] = {
      figures = {
        { name = "adventure red signpost head", meta = 7, under = 1, south = 1, round = false },
      },
    },
  },
}
