-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CPLUS-SAVESPLIT-1 (-- cpsplit1): A SPLIT SAVE REPAIRED ON CONTINUE.
--
-- Until plus/PlusSaveRules' M.PAIR, + state (plus_state.lua) was written alone once the room was at rest, while the
-- game's field save (colosseum_field_state.lua) waits for its own events (room entry, after a battle ...). A quit in
-- between left a slot whose + half is AHEAD of its disc half: a + quest under way whose story gate (a disc flag) the
-- game save does not have yet (played: P2 "The Long Road" active, TESS's mail read, but the Stand's flag 986 not saved -
-- on CONTINUE Willie / 986 replay with P2 already active and TESS hidden until 986 is set again).
--
-- THE RULE (roll back, never give twice): disc flags only ever get set, so a quest whose offer needs a disc flag the game
-- save lacks was started AFTER that save - everything it handed out through the game's own state (items in the bag, a
-- POKeMON, money) rolled back with it. Such a quest is put back to "not started": its state, its own "<id>.*" flags and
-- vars. It is offered again when the story gets there (its giver / mail as before), and nothing is given twice.
--   * only quests UNDER WAY ("active" and other not-done states); a DONE quest is never rolled back (logged only);
--   * only POSITIVE disc requirements count (a disc flag, the credits rolled, a story point): a negated leaf, a + flag,
--     a visit, a badge count, the clock -> "can't tell" = holds (never a false repair); a + flag of a quest rolled back
--     in this pass is false (a chain: B offered by A's flag);
--   * the mails / "heard" marks (plus.*) stay: the notice arrived, it is not handed out twice;
--   * BACKUP once (plus_state.lua.cpsplit1bak, the first untouched copy), MARKER plus_cpsplit1.lua, one log line each;
--   * idempotent: a consistent save changes nothing (the sweep: scratch_claude/cplus/split1 NOTES).
-- No game data here.

local M = {}
M.ON = os.getenv("CPSPLIT1") ~= "0" -- (switch: ON - verified in the real app 2026-12-28; env CPSPLIT1=0 = off)
M.VERSION = 1
M.MARK = "plus_cpsplit1.lua"
M.BAK = "plus_state.lua.cpsplit1bak"
M.FIELD = "colosseum_field_state.lua"
M.CREDITS_FLAG = 1144
M.stats = { runs = 0, repairs = 0, rolled = 0, keptDone = 0 }
M.log = {}

local function note(line)
  M.log[#M.log + 1] = line
  pcall(function() require("src.core.Logger").info("colosseum+ save split: %s", line) end)
end

local function storyPoint(flags)
  local ok, SF = pcall(require, "src.colosseum.StoryFlags")
  if ok and SF and SF.new then local okN, s = pcall(SF.new, flags); if okN and s then return s:storyPoint() end end
  return 0
end

-- three-valued gate test, collapsed: false only when a POSITIVE disc requirement is clearly missing
-- env = { flags = {[id]=n}, rolled = {[ns]=true}, story = n|nil }
function M.gate(c, env)
  if type(c) ~= "table" then return true end
  if c.all then
    for _, s in ipairs(c.all) do if M.gate(s, env) == false then return false end end
    return true
  end
  if c.any then
    if #c.any == 0 then return true end
    for _, s in ipairs(c.any) do if M.gate(s, env) ~= false then return true end end
    return false
  end
  local fl = env.flags or {}
  local function has(id) local v = fl[id]; return v ~= nil and v ~= 0 end
  if c.credits ~= nil then
    if c.credits == true then return has(M.CREDITS_FLAG) end
    return true
  end
  if c.discFlag ~= nil then
    if c.is == false then return true end
    return has(c.discFlag)
  end
  if c.story ~= nil then
    if has(M.CREDITS_FLAG) then return true end -- (the post-game reset clears story milestones)
    env.story = env.story or storyPoint(fl)
    return env.story >= (tonumber(c.story) or 0)
  end
  if c.flag ~= nil then
    if c.is == false then return true end
    local ns = type(c.flag) == "string" and c.flag:match("^([^%.]+)%.") or nil
    if ns and env.rolled and env.rolled[ns] then return false end
    return true
  end
  return true
end

-- the quests to roll back: { ids = {...}, kept = {...} } (pure; doc = the + state, flags = the game save's flags)
function M.plan(doc, flags, quests)
  local out = { ids = {}, kept = {} }
  if type(doc) ~= "table" or type(doc.quests) ~= "table" or type(flags) ~= "table" or type(quests) ~= "table" then return out end
  local env = { flags = flags, rolled = {} }
  local ids = {}
  for id in pairs(doc.quests) do if type(id) == "string" then ids[#ids + 1] = id end end
  table.sort(ids)
  local changed = true
  while changed do
    changed = false
    for _, id in ipairs(ids) do
      local st, q = doc.quests[id], quests[id]
      if not env.rolled[id] and st ~= nil and type(q) == "table" and q.offer ~= nil and M.gate(q.offer, env) == false then
        if st == "done" then
          if not out.kept[id] then out.kept[id] = true; out.kept[#out.kept + 1] = id end
        else
          env.rolled[id] = true
          out.ids[#out.ids + 1] = id
          changed = true
        end
      end
    end
  end
  return out
end

-- roll one quest back in the + state (its state, its own flags / vars)
function M.rollback(doc, id)
  doc.quests[id] = nil
  local pre = id .. "."
  for _, k in ipairs({ "flags", "vars" }) do
    local t = doc[k]
    if type(t) == "table" then
      local drop = {}
      for key in pairs(t) do if type(key) == "string" and key:sub(1, #pre) == pre then drop[#drop + 1] = key end end
      for _, key in ipairs(drop) do t[key] = nil end
    end
  end
end

-- THE MAIL LIST (field/Mail27 saves colosseum_mail27.lua the moment a mail arrives; + state goes with the game's save):
-- a + mail id (PlusMail.isPlusId) in the list that no + mail ref names (doc.mailIds) arrived after the last + save - its
-- "sent" mark rolled back, so PlusMail sends it again at its story moment (a second row beside an orphan without text).
-- The orphan leaves the list (backup once); the mail itself comes again, once. Pure part: M.orphans(list, mailIds).
M.MAIL = "colosseum_mail27.lua"
M.MAIL_FIRST, M.MAIL_SPAN = 0xF000, 0x1000 -- (PlusMail.FIRST_ID / isPlusId)
function M.orphans(list, mailIds)
  local known, out = {}, {}
  for _, v in pairs(type(mailIds) == "table" and mailIds or {}) do if type(v) == "number" then known[v] = true end end
  for _, id in ipairs(type(list) == "table" and list or {}) do
    if type(id) == "number" and id >= M.MAIL_FIRST and id < M.MAIL_FIRST + M.MAIL_SPAN and not known[id] then out[#out + 1] = id end
  end
  return out
end
function M.mailOrphans(doc, dir, fs, write)
  local path = dir .. "/" .. M.MAIL
  local okR, src = pcall(fs.read, path)
  if not okR or type(src) ~= "string" then return false end
  local chunk = loadstring(src, "=" .. M.MAIL)
  if not chunk then return false end
  setfenv(chunk, {})
  local okC, st = pcall(chunk)
  if not okC or type(st) ~= "table" or type(st.list) ~= "table" then return false end
  local drop = M.orphans(st.list, doc.mailIds)
  if #drop == 0 then return false end
  local gone = {}
  for _, id in ipairs(drop) do gone[id] = true end
  local bak = path .. ".cpsplit1bak"
  if not (fs.getInfo and fs.getInfo(bak)) then write(bak, src) end
  local out = { "return { list = {" } -- (field/Mail27.save's format)
  for _, id in ipairs(st.list) do if not gone[id] then out[#out + 1] = tostring(id) .. "," end end
  out[#out + 1] = "}, unread = {"
  for id, v in pairs(type(st.unread) == "table" and st.unread or {}) do if v and not gone[id] and type(id) == "number" then out[#out + 1] = ("[%d]=true,"):format(id) end end
  out[#out + 1] = "} }\n"
  write(path, table.concat(out))
  M.stats.mailOrphans = (M.stats.mailOrphans or 0) + #drop
  note(("%d + mail(s) in the P*DA list arrived after the last + save (no + record): removed - each comes again at its story moment"):format(#drop))
  return true
end

-- PlusBoot.newSession (a CONTINUE, before the slot's paths are mapped): dir = the slot folder, store = the opened + state,
-- quests = the content's quests. fs = love.filesystem (tests pass a stand-in with read / getInfo / write).
function M.onBoot(store, quests, dir, fs, write)
  if not M.ON or not store or type(store.doc) ~= "table" then return false end
  fs = fs or (love and love.filesystem)
  if not fs then return false end
  M.stats.runs = M.stats.runs + 1
  local okR, src = pcall(fs.read, dir .. "/" .. M.FIELD)
  if not okR or type(src) ~= "string" then return false end
  local chunk = loadstring(src, "=" .. M.FIELD)
  if not chunk then return false end
  setfenv(chunk, {})
  local okC, game = pcall(chunk)
  if not okC or type(game) ~= "table" or type(game.flags) ~= "table" then return false end
  local p = M.plan(store.doc, game.flags, quests)
  for _, id in ipairs(p.kept) do M.stats.keptDone = M.stats.keptDone + 1; note(("quest %s is done in + state but its story gate is not in the game save - kept (never rolled back)"):format(id)) end
  write = write or function(name, data)
    local okW, SR1 = pcall(require, "src.colosseum.field.SceneRepair1")
    if okW and SR1 and SR1.write then return SR1.write(name, data) end
    return pcall(fs.write, name, data)
  end
  local mailFixed = M.mailOrphans(store.doc, dir, fs, write)
  if #p.ids == 0 and not mailFixed then return false end
  if #p.ids > 0 then
    -- backup once: the first, untouched + state
    local bak = dir .. "/" .. M.BAK
    if not (fs.getInfo and fs.getInfo(bak)) then
      local okP, orig = pcall(fs.read, store.path)
      if okP and type(orig) == "string" then write(bak, orig) end
    end
    for _, id in ipairs(p.ids) do
      M.rollback(store.doc, id)
      M.stats.rolled = M.stats.rolled + 1
      note(("quest %s rolled back to not started (its story gate is not in the game save: the + half was ahead)"):format(id))
    end
    store.dirty = true
    pcall(function() store:save() end)
  end
  M.stats.repairs = M.stats.repairs + 1
  local prev = 0
  do
    local okM, msrc = pcall(fs.read, dir .. "/" .. M.MARK)
    if okM and type(msrc) == "string" then prev = tonumber(msrc:match("fixes = (%d+)")) or 0 end
  end
  write(dir .. "/" .. M.MARK, ("return { version = %d, fixes = %d, last = %q }\n"):format(M.VERSION, prev + 1, M.log[#M.log] or ""))
  return true, p.ids
end

return M
