-- COLOSSEUM+ FIX-PLUS round 1 (user 2026-12-20): R8's lines for the time BEFORE Realgam Tower opens (disc flag 1117,
-- READ ONLY). At that point of the story the road's far end is only a CONSTRUCTION SITE; the ordinary lines (roads.lua)
-- speak of the finished tower and are used from 1117 on. Keys "<key>@pre1117": see plus/PlusStoryText.
return {
  kind = "text", lang = "en", ns = "roads",
  lines = {
    ["r8_guide_hello@pre1117"] = {
      "Welcome to the new highway! The tour bus stops here so guests can watch the big construction site out in the desert.",
      "You came on a bike? Then you've got the best view on the whole highway.",
    },
    ["r8_guide_bye@pre1117"] = "The highway ends at the construction site. They say it'll be a tower one day.",
  },
}
