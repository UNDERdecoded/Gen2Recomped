-- COLOSSEUM+ POSTGAME round 2: SQ46 "Master Rematches" (side, E2 / E12; COLOSSEUM_PLUS.md 4). Once the RECOVERY SQUAD's
-- cells are cracked, three of its cell bosses turn up in the towns - not as Cipher any more, as trainers who want a straight
-- rematch: RUSK at the Outskirt Stand, VOSS in Pyrite's north yard, ESKER in Phenac. SABLE's board at the Stand lists them.
-- No Shadows (their old ones are in Wes's hands); a prize each and one for all three. (E12's Nine Masters build on it.)
local function rematch(p, id)
  p.speaker(id)
  if p.flag("beat_" .. id) then p.say(id .. "_after"); return end
  p.say(id .. "_intro")
  local r = p.trainer(id)
  if r ~= "won" then return end
  p.setFlag("beat_" .. id)
  p.speaker(id); p.say(id .. "_beaten")
  p.giveItem(id == "rusk" and 65 or id == "voss" and 64 or 66, 1) -- IRON / PROTEIN / CARBOS
  if p.flag("beat_rusk") and p.flag("beat_voss") and p.flag("beat_esker") then
    p.speaker(nil); p.say("all_three")
    p.giveItem(71, 1) -- PP MAX
    p.setFlag("done"); p.setQuest("done")
  end
end
return {
  kind = "quest",
  id = "sq46",
  title = "Master Rematches",
  type = "side",
  chapter = "E2",
  offer = { flag = "e2.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "S1_out", x = 130, z = 20, label = "sq46.where" },
  giver = "board",
  flags = { "asked", "beat_rusk", "beat_voss", "beat_esker", "done" },
  speakers = { rusk = { name = "rusk_name", npc = "sq46_rusk" }, voss = { name = "voss_name", npc = "sq46_voss" }, esker = { name = "esker_name", npc = "sq46_esker" } },
  steps = {
    { id = "board", text = "step_board", flag = "asked", where = { room = "S1_out", x = 130, z = 20 } },
    { id = "rusk", text = "step_rusk", flag = "beat_rusk", where = { room = "S1_out", x = 106, z = 30 } },
    { id = "voss", text = "step_voss", flag = "beat_voss", where = { room = "M2_out", x = 40, z = -240 } },
    { id = "esker", text = "step_esker", flag = "beat_esker", where = { room = "M1_out", x = 96, z = 318 } }, -- townfit2: follows ESKER (was 14,316)
  },
  scripts = {
    board = function(p)
      p.speaker(nil)
      p.say("board")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    end,
    talk_rusk = function(p) rematch(p, "rusk") end,
    talk_voss = function(p) rematch(p, "voss") end,
    talk_esker = function(p) rematch(p, "esker") end,
  },
}
