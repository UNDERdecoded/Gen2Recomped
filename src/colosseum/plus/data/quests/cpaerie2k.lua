-- COLOSSEUM+ CPLUS-AERIE2-1 (cpaerie2): THE AERIE II's MANIFEST (+ row 0x7E7A; the carrier's cargo list - sixteen pods, sixteen
-- drop-off points). Not a tracked quest: it carries the key item (plus/legends/LegendKeys' item pattern; a legendKey beside
-- quests/cpaerie2.lua's roadMark would give the tether the key's HAVE condition - the way in would wait for the item it leads
-- to, as quests/r15.lua notes) and DR. ISCA's talk on the RESEARCH DECK (rooms/aerie2_deck.lua): her welcome, the MANIFEST,
-- the deck stores (FULL RESTORE x3, MAX REVIVE x2, RARE CANDY), then how many of the sixteen are back in safe hands.
local LQ = { "lq04", "lq05", "lq06", "lq07", "lq08", "lq01", "lq02", "lq03", "lq10", "lq11", "lq12", "lq09", "lq13", "lq14", "lq15", "lq16" }
local function recovered(p)
  local n = 0
  for _, lq in ipairs(LQ) do if p.flag(lq .. ".done") or p.flag(lq .. ".snagged") then n = n + 1 end end
  return n
end
return {
  kind = "quest",
  id = "cpaerie2k",
  title = "The Manifest",
  placeholder = true,
  flags = { "key", "met", "stores", "lab_told" },   -- cpaerie2b: lab_told
  legendKey = { item = "aerie2_manifest", row = 0x7E7A, quest = "cpaerie2k", keep = { "cpaerie2.done" } },
  speakers = { isca = { name = "cpaerie2.isca_name", npc = "a2_isca" } },
  scripts = {
    talk_isca = function(p)
      p.speaker("isca")
      if not p.flag("met") then p.say("cpaerie2.isca_hello"); p.setFlag("met") end
      if not p.flag("key") then
        p.say("cpaerie2.isca_gift")
        p.setFlag("key")   -- THE MANIFEST (KEY ITEMS)
        p.speaker(nil); p.say("items.got_row", { item = "THE AERIE II MANIFEST" })
        if p.sound then pcall(p.sound, 0x3CA) end
        p.speaker("isca")
      end
      if not p.flag("stores") then
        p.say("cpaerie2.isca_gift_items")
        p.speaker(nil)
        local a = p.giveItem(19, 3)   -- FULL RESTORE x3
        local b = p.giveItem(25, 2)   -- MAX REVIVE x2
        local c = p.giveItem(68, 1)   -- RARE CANDY
        if a or b or c then p.setFlag("stores") end
        p.speaker("isca")
      end
      if not p.flag("lab_told") and not p.flag("cpaerie2l.done") then p.say("cpaerie2.isca_lab"); p.setFlag("lab_told") end   -- cpaerie2b: RIMEWATCH STATION
      local n = recovered(p)
      if n >= 16 then p.say("cpaerie2.isca_all") else p.say("cpaerie2.isca_again"); p.say("cpaerie2.isca_count", { n = n }) end
    end,
  },
}
